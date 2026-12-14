local M = {}

local state = require("refactorer.session")
local actions = require("refactorer.actions")

function M.setup()
    vim.api.nvim_create_user_command("Refactor", function() M.run() end, {})
    vim.keymap.set("n", "<leader>p", ":Refactor<cr>", {})
    vim.api.nvim_create_user_command("Debug", function() M.debug_lines() end, {})
end

M.setup()

function M.parse()
    state.captures = {}
    if not vim.api.nvim_buf_is_valid(state.refactor_buf) then
        return
    end
    local parser = vim.treesitter.get_parser(state.refactor_buf)
    if not parser then
        vim.print("NO PARSER!!!")
        return
    end

    state.lang = parser:lang()
    vim.bo[state.plugin_buf].filetype = state.lang
    local tree = parser:parse()[1]
    local query = vim.treesitter.query.get(state.lang, "refactorer")
    if not query then
        vim.print("NO QUERY!!!")
        return
    end


    for _, match, metadata in query:iter_matches(tree:root(), state.refactor_buf) do
        local snippet
        local remove

        for id, nodes in pairs(match) do
            assert(#nodes == 1)

            local capture_name = query.captures[id]

            if capture_name == "remove" then
                remove = nodes[1]
            elseif capture_name == "snippet" then
                snippet = nodes[1]
            end
        end

        assert(snippet)

        local name = vim.treesitter.get_node_text(snippet, state.refactor_buf)

        if remove then
            local _, _, offset = snippet:start()
            local _, _, start_byte = remove:start()
            local _, _, end_byte = remove:end_()

            name = name:sub(1, start_byte - offset)
                .. (metadata.body or "")
                .. name:sub(end_byte - offset + 1)
        end

        name = vim.trim(name) .. (metadata.suffix or "")

        local start_row, _, end_row, _ = snippet:range()

        if #state.captures >= 1 then
            local prev = state.captures[#state.captures]
            for i = 1, start_row - prev.position.line_end - 1 do
                table.insert(state.captures, {
                    name = "",
                    position = {
                        line_start = prev.position.line_end + i,
                        line_end = prev.position.line_end + i,
                    },
                })
            end
        end

        table.insert(state.captures, {
            name = name,
            position = {
                line_start = start_row,
                line_end = end_row,
            },
        })
    end
end

function M.render()
    if not state.captures then
        vim.notify("no captures. Try call parse")
        return
    end

    local to_show = {}

    for _, v in ipairs(state.captures) do
        to_show[#to_show + 1] = v.name
    end

    vim.bo[state.plugin_buf].modifiable = true
    vim.api.nvim_buf_set_lines(state.plugin_buf, 0, -1, false, to_show)
    vim.bo[state.plugin_buf].modifiable = false

    if not state.window or not vim.api.nvim_win_is_valid(state.window) then
        state.window = vim.api.nvim_open_win(state.plugin_buf, true, { split = "right" })
    else
        vim.api.nvim_win_set_buf(state.window, state.plugin_buf)
    end
end

function M.run()
    if state.plugin_buf and vim.api.nvim_buf_is_valid(state.plugin_buf) then
        if not vim.api.nvim_win_is_valid(state.window) then
            M.render()
        end
        return
    end

    state.refactor_buf = vim.api.nvim_get_current_buf()
    state.refactor_win = vim.api.nvim_get_current_win()


    state.plugin_buf = vim.api.nvim_create_buf(false, true)
    vim.bo[state.plugin_buf].modifiable = false

    vim.keymap.set({ "n", "v", "x" }, "d", function()
        vim.go.operatorfunc = "v:lua.RefactorerCutOperator"
        return "g@"
    end, { buffer = state.plugin_buf, expr = true, desc = "Cut snippets by motion" })
    vim.keymap.set("n", "dd", function()
        local first = vim.api.nvim_win_get_cursor(0)[1]
        local last = math.min(first + vim.v.count1 - 1, #state.captures)
        actions.cut_captures(first, last)
    end, { buffer = state.plugin_buf, desc = "Cut snippets" })
    vim.keymap.set("n", "p", function() actions.insert_below() end, { buffer = state.plugin_buf })
    vim.keymap.set("n", "P", actions.insert_above, { buffer = state.plugin_buf })
    vim.keymap.set("n", "o", function()
        local capture = state.captures[vim.api.nvim_win_get_cursor(state.window)[1]]
        actions.insert_space(capture.position.line_end + 1)
    end, { buffer = state.plugin_buf })
    vim.keymap.set("n", "O", function()
        local capture = state.captures[vim.api.nvim_win_get_cursor(state.window)[1]]
        actions.insert_space(capture.position.line_start)
    end, { buffer = state.plugin_buf })
    vim.keymap.set("n", "f", actions.focus_snippet, { buffer = state.plugin_buf, desc = "Focus snippet" })
    vim.keymap.set("n", "<CR>", actions.go_to_snippet, { buffer = state.plugin_buf, desc = "Go to snippet" })

    vim.keymap.set("n", "<A-j>", function() actions.move("down") end, { buffer = state.plugin_buf })
    vim.keymap.set("n", "<A-k>", function() actions.move("up") end, { buffer = state.plugin_buf })
    vim.keymap.set("v", "<A-j>", function() actions.move_many("down") end, { buffer = state.plugin_buf })
    vim.keymap.set("v", "<A-k>", function() actions.move_many("up") end, { buffer = state.plugin_buf })

    vim.keymap.set("n", "u", function() actions.undo() end, { buffer = state.plugin_buf })
    vim.keymap.set("n", "<c-r>", function() actions.redo() end, { buffer = state.plugin_buf })

    vim.api.nvim_buf_attach(state.refactor_buf, false, {
        on_lines = function()
            vim.schedule(M.parse)
            vim.schedule(M.render)
        end
    })


    M.parse()
    M.render()
end

function M.debug_lines()
    local ns = vim.api.nvim_create_namespace("refactorer.debug")
    vim.api.nvim_set_hl(0, "RefactorerDebug", { fg = "blue" })
    vim.api.nvim_buf_clear_namespace(state.refactor_buf, ns, 0, -1)

    for _, capture in ipairs(state.captures) do
        local pos = capture.position
        vim.api.nvim_buf_set_extmark(state.refactor_buf, ns, pos.line_start, 0, {
            end_row = pos.line_end + 1,
            end_col = 0,
            hl_group = "RefactorerDebug",
        })
    end
end

return M
