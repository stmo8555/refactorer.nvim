local M = {}

local state = require("session").state

function M.setup()
    vim.api.nvim_create_user_command("Refactor", function() M.run() end, {})
    vim.keymap.set("n", "<leader>p", ":Refactor<cr>", {})
    vim.api.nvim_create_user_command("Debug", function() M.debug_lines() end, {})
end

M.setup()

local function save(snippet, line_nr)
    local data = { snippet = snippet, line_nr = line_nr }
    table.insert(state.undo_buffer, data)
end

local function insert(location, lines)
    save(lines, location)
    vim.api.nvim_buf_set_lines(state.state.refactor_buf, location, location, true, lines)
end

local function redo()
    vim.notify("Do not use!!! Impl details must be figured out")
    state.redo_buffer = {}
    if #state.redo_buffer == 0 then
        vim.notify("Nothing in redo buffer")
        return
    end

    local insert_at = state.redo_buffer[#state.redo_buffer].line_nr

    vim.api.nvim_buf_set_lines(state.state.refactor_buf, insert_at, insert_at, true, state.redo_buffer[#state.redo_buffer].snippet)
    table.remove(state.undo_buffer)

    M.run(state.state.refactor_buf)
end

local function undo()
    vim.notify("Do not use!!! Impl details must be figured out")
    state.undo_buffer = {}
    if #state.undo_buffer == 0 then
        vim.notify("Nothing in undo buffer")
        return
    end

    local insert_at = state.undo_buffer[#state.undo_buffer].line_nr
    vim.api.nvim_buf_set_lines(state.state.refactor_buf, insert_at, insert_at, true, state.undo_buffer[#state.undo_buffer].snippet)
    table.insert(state.redo_buffer, state.undo_buffer[#state.undo_buffer])
    table.remove(state.undo_buffer)
    M.run(state.state.refactor_buf)
end

local function cut(start_line, end_line)
    local lines = vim.api.nvim_buf_get_lines(state.state.refactor_buf, start_line, end_line + 1, true)
    save(lines, start_line)
    vim.api.nvim_buf_set_lines(state.state.refactor_buf, start_line, end_line + 1, true, {})
    return lines
end

local function cut_captures(first, last)
    if not state.captures[first] or not state.captures[last] then
        return
    end

    state.cut_snippet = cut(state.captures[first].position.line_start, state.captures[last].position.line_end)
    M.run(state.state.refactor_buf)
end

_G.RefactorerCutOperator = function()
    local first = vim.api.nvim_buf_get_mark(0, "[")[1]
    local last = vim.api.nvim_buf_get_mark(0, "]")[1]
    cut_captures(first, last)
end

local function render()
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

function insert_above()
    if not state.cut_snippet then
        vim.notify("Nothing to paste")
        return
    end

    local rowcol = vim.api.nvim_win_get_cursor(state.window)
    local insert_at = state.captures[rowcol[1]].position.line_start

    insert(insert_at, state.cut_snippet)
    state.cut_snippet = nil

    M.run(state.state.refactor_buf)
end

local function move(direction)
    local rowcol = vim.api.nvim_win_get_cursor(state.window)
    local pos = state.captures[rowcol[1]].position
    local start_row
    local end_row

    local lines = {}

    if direction == "up" then
        if rowcol[1] == 1 then
            return
        end

        local other_pos = state.captures[rowcol[1] - 1].position

        local snippet = vim.api.nvim_buf_get_lines(state.state.refactor_buf, pos.line_start, pos.line_end + 1, true)
        vim.list_extend(lines, snippet)
        snippet = vim.api.nvim_buf_get_lines(state.state.refactor_buf, other_pos.line_start, other_pos.line_end + 1, true)
        vim.list_extend(lines, snippet)

        start_row = other_pos.line_start
        end_row = pos.line_end

        rowcol[1] = rowcol[1] - 1
    elseif direction == "down" then
        if rowcol[1] == #state.captures then
            return
        end

        local other_pos = state.captures[rowcol[1] + 1].position

        local snippet = vim.api.nvim_buf_get_lines(state.state.refactor_buf, other_pos.line_start, other_pos.line_end + 1, true)
        vim.list_extend(lines, snippet)
        snippet = vim.api.nvim_buf_get_lines(state.state.refactor_buf, pos.line_start, pos.line_end + 1, true)
        vim.list_extend(lines, snippet)

        start_row = pos.line_start
        end_row = other_pos.line_end

        rowcol[1] = rowcol[1] + 1
    else
        assert(false, "Unreachable")
    end

    vim.api.nvim_buf_set_lines(state.state.refactor_buf, start_row, end_row + 1, true, lines)
    vim.api.nvim_win_set_cursor(state.window, rowcol)
    M.run(state.state.refactor_buf)
end

local function insert_below()
    if not state.cut_snippet then
        vim.notify("Nothing to paste")
        return
    end

    local rowcol = vim.api.nvim_win_get_cursor(state.window)
    local insert_at = state.captures[rowcol[1]].position.line_end + 1

    insert(insert_at, state.cut_snippet)
    state.cut_snippet = nil

    M.run(state.state.refactor_buf)
end

local function focus_snippet()
    local cursor = vim.api.nvim_win_get_cursor(state.window)
    local capture = state.captures[cursor[1]]
    if not capture then
        return
    end

    local position = capture.position
    local lines = vim.api.nvim_buf_get_lines(state.state.refactor_buf, position.line_start, position.line_end + 1, true)
    local focus_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_name(focus_buf, "snippet://" .. focus_buf)

    vim.api.nvim_buf_set_lines(focus_buf, 0, -1, false, lines)
    vim.bo[focus_buf].modified = false
    vim.bo[focus_buf].modifiable = true
    vim.bo[focus_buf].bufhidden = "hide"
    vim.bo[focus_buf].swapfile = false
    vim.bo[focus_buf].buftype = "acwrite"
    assert(state.lang)
    vim.bo[focus_buf].filetype = state.lang

    -- for _, client in ipairs(vim.lsp.get_clients({ bufnr = state.state.refactor_buf })) do
    --     vim.lsp.buf_attach_client(focus_buf, client.id)
    -- end

    local function return_to_list()
        vim.api.nvim_buf_delete(state.plugin_buf)
        M.run(state.state.refactor_buf)
        vim.api.nvim_win_set_cursor(state.window, cursor)
    end

    vim.api.nvim_create_autocmd("BufWriteCmd", {
        buffer = focus_buf,
        callback = function()
            local saved_lines = vim.api.nvim_buf_get_lines(focus_buf, 0, -1, false)
            vim.bo[focus_buf].modified = false
            vim.api.nvim_buf_set_lines(state.state.refactor_buf, position.line_start, position.line_end + 1, true, {})
            vim.api.nvim_buf_set_lines(state.state.refactor_buf, position.line_start, position.line_start, true,
                saved_lines)
            return_to_list()
        end,
    })

    vim.keymap.set("n", "q", return_to_list, { buffer = focus_buf, desc = "Return to snippet list" })
    vim.api.nvim_win_set_buf(state.window, focus_buf)
end

local function go_to_snippet()
    local cursor = vim.api.nvim_win_get_cursor(state.window)
    local capture = state.captures[cursor[1]]
    assert(capture, "Capture have no value")

    vim.api.nvim_win_set_cursor(state.refactor_win, { capture.position.line_start + 1, 0 })
    vim.api.nvim_set_current_win(state.refactor_win)
    vim.cmd(":norm zz<cr>")
end

function M.insert_space(line_number)
    insert(line_number, { "" })
end

local function move_many(direction)
    local start_line = vim.fn.line("v")
    local end_line = vim.fn.line(".")
    if start_line > end_line then
        start_line, end_line = end_line, start_line
    end
    if direction == "up" then
        vim.print(start_line .. "-" .. end_line)
    elseif direction == "down" then
        vim.print(start_line .. "-" .. end_line)
    else
        assert(false, "Unreachable")
    end
end

function M.run(bufnr)
    if not state.plugin_buf or not vim.api.nvim_buf_is_valid(state.plugin_buf) then
        state.plugin_buf = vim.api.nvim_create_buf(false, true)
        vim.bo[state.plugin_buf].modifiable = false

        vim.keymap.set({ "n", "v", "x" }, "d", function()
            vim.go.operatorfunc = "v:lua.RefactorerCutOperator"
            return "g@"
        end, { buffer = state.plugin_buf, expr = true, desc = "Cut snippets by motion" })
        vim.keymap.set("n", "dd", function()
            local first = vim.api.nvim_win_get_cursor(0)[1]
            local last = math.min(first + vim.v.count1 - 1, #state.captures)
            cut_captures(first, last)
        end, { buffer = state.plugin_buf, desc = "Cut snippets" })
        vim.keymap.set("n", "p", function() insert_below() end, { buffer = state.plugin_buf })
        vim.keymap.set("n", "P", function() insert_above() end, { buffer = state.plugin_buf })
        vim.keymap.set("n", "o", function()
            local capture = state.captures[vim.api.nvim_win_get_cursor(state.window)[1]]
            M.insert_space(capture.position.line_end + 1)
            M.run(state.state.refactor_buf)
        end, { buffer = state.plugin_buf })
        vim.keymap.set("n", "O", function()
            local capture = state.captures[vim.api.nvim_win_get_cursor(state.window)[1]]
            M.insert_space(capture.position.line_start)
            M.run(state.state.refactor_buf)
        end, { buffer = state.plugin_buf })
        vim.keymap.set("n", "f", focus_snippet, { buffer = state.plugin_buf, desc = "Focus snippet" })
        vim.keymap.set("n", "<CR>", go_to_snippet, { buffer = state.plugin_buf, desc = "Go to snippet" })

        vim.keymap.set("n", "<A-j>", function() move("down") end, { buffer = state.plugin_buf })
        vim.keymap.set("n", "<A-k>", function() move("up") end, { buffer = state.plugin_buf })
        vim.keymap.set("v", "<A-j>", function() move_many("down") end, { buffer = state.plugin_buf })
        vim.keymap.set("v", "<A-k>", function() move_many("up") end, { buffer = state.plugin_buf })

        vim.keymap.set("n", "u", function() undo() end, { buffer = state.plugin_buf })
        vim.keymap.set("n", "<c-r>", function() redo() end, { buffer = state.plugin_buf })
    end

    state.captures = {}

    bufnr = bufnr or vim.api.nvim_get_current_buf()
    state.refactor_win = vim.api.nvim_get_current_win()
    state.state.refactor_buf = bufnr

    local parser = vim.treesitter.get_parser(state.state.refactor_buf)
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


    for _, match, metadata in query:iter_matches(tree:root(), state.state.refactor_buf) do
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

        local name = vim.treesitter.get_node_text(snippet, state.state.refactor_buf)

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

    render()
end

function M.debug_lines()
    local ns = vim.api.nvim_create_namespace("refactorer.debug")
    vim.api.nvim_set_hl(0, "RefactorerDebug", { fg = "blue" })
    vim.api.nvim_buf_clear_namespace(state.state.refactor_buf, ns, 0, -1)

    for _, capture in ipairs(state.captures) do
        local pos = capture.position
        vim.api.nvim_buf_set_extmark(state.state.refactor_buf, ns, pos.line_start, 0, {
            end_row = pos.line_end + 1,
            end_col = 0,
            hl_group = "RefactorerDebug",
        })
    end
end

return M
