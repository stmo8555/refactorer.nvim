local M = {}

local state = require("state").state

function M.setup()
    vim.api.nvim_create_user_command("Refactor", function() M.run() end, {})
    vim.keymap.set("n", "<leader>p", ":Refactor<cr>", {})
    vim.api.nvim_create_user_command("Debug", function() M.debug_lines() end, {})
end

M.setup()

local function save(snippet, line_nr)
    local data = { snippet = snippet, line_nr = line_nr }
    table.insert(undo_buffer, data)
end

local function insert(location, lines)
    save(lines, location)
    vim.api.nvim_buf_set_lines(refactor_buf, location, location, true, lines)
end

local function redo()
    vim.notify("Do not use!!! Impl details must be figured out")
    redo_buffer = {}
    if #redo_buffer == 0 then
        vim.notify("Nothing in redo buffer")
        return
    end

    local insert_at = redo_buffer[#redo_buffer].line_nr

    vim.api.nvim_buf_set_lines(refactor_buf, insert_at, insert_at, true, redo_buffer[#redo_buffer].snippet)
    table.remove(undo_buffer)

    M.run(refactor_buf)
end

local function undo()
    vim.notify("Do not use!!! Impl details must be figured out")
    undo_buffer = {}
    if #undo_buffer == 0 then
        vim.notify("Nothing in undo buffer")
        return
    end

    local insert_at = undo_buffer[#undo_buffer].line_nr
    vim.api.nvim_buf_set_lines(refactor_buf, insert_at, insert_at, true, undo_buffer[#undo_buffer].snippet)
    table.insert(redo_buffer, undo_buffer[#undo_buffer])
    table.remove(undo_buffer)
    M.run(refactor_buf)
end

local function cut(start_line, end_line)
    local lines = vim.api.nvim_buf_get_lines(refactor_buf, start_line, end_line + 1, true)
    save(lines, start_line)
    vim.api.nvim_buf_set_lines(refactor_buf, start_line, end_line + 1, true, {})
    return lines
end

local function cut_captures(first, last)
    if not captures[first] or not captures[last] then
        return
    end

    cut_snippet = cut(captures[first].position.line_start, captures[last].position.line_end)
    M.run(refactor_buf)
end

_G.RefactorerCutOperator = function()
    local first = vim.api.nvim_buf_get_mark(0, "[")[1]
    local last = vim.api.nvim_buf_get_mark(0, "]")[1]
    cut_captures(first, last)
end

local function render()
    local to_show = {}

    for _, v in ipairs(captures) do
        to_show[#to_show + 1] = v.name
    end

    vim.bo[plugin_buf].modifiable = true
    vim.api.nvim_buf_set_lines(plugin_buf, 0, -1, false, to_show)
    vim.bo[plugin_buf].modifiable = false

    if not window or not vim.api.nvim_win_is_valid(window) then
        window = vim.api.nvim_open_win(plugin_buf, true, { split = "right" })
    else
        vim.api.nvim_win_set_buf(window, plugin_buf)
    end
end

function insert_above()
    if not cut_snippet then
        vim.notify("Nothing to paste")
        return
    end

    local rowcol = vim.api.nvim_win_get_cursor(window)
    local insert_at = captures[rowcol[1]].position.line_start

    insert(insert_at, cut_snippet)
    cut_snippet = nil

    M.run(refactor_buf)
end

local function move(direction)
    local rowcol = vim.api.nvim_win_get_cursor(window)
    local pos = captures[rowcol[1]].position
    local start_row
    local end_row

    local lines = {}

    if direction == "up" then
        if rowcol[1] == 1 then
            return
        end

        local other_pos = captures[rowcol[1] - 1].position

        local snippet = vim.api.nvim_buf_get_lines(refactor_buf, pos.line_start, pos.line_end + 1, true)
        vim.list_extend(lines, snippet)
        snippet = vim.api.nvim_buf_get_lines(refactor_buf, other_pos.line_start, other_pos.line_end + 1, true)
        vim.list_extend(lines, snippet)

        start_row = other_pos.line_start
        end_row = pos.line_end

        rowcol[1] = rowcol[1] - 1
    elseif direction == "down" then
        if rowcol[1] == #captures then
            return
        end

        local other_pos = captures[rowcol[1] + 1].position

        local snippet = vim.api.nvim_buf_get_lines(refactor_buf, other_pos.line_start, other_pos.line_end + 1, true)
        vim.list_extend(lines, snippet)
        snippet = vim.api.nvim_buf_get_lines(refactor_buf, pos.line_start, pos.line_end + 1, true)
        vim.list_extend(lines, snippet)

        start_row = pos.line_start
        end_row = other_pos.line_end

        rowcol[1] = rowcol[1] + 1
    else
        assert(false, "Unreachable")
    end

    vim.api.nvim_buf_set_lines(refactor_buf, start_row, end_row + 1, true, lines)
    vim.api.nvim_win_set_cursor(window, rowcol)
    M.run(refactor_buf)
end

local function insert_below()
    if not cut_snippet then
        vim.notify("Nothing to paste")
        return
    end

    local rowcol = vim.api.nvim_win_get_cursor(window)
    local insert_at = captures[rowcol[1]].position.line_end + 1

    insert(insert_at, cut_snippet)
    cut_snippet = nil

    M.run(refactor_buf)
end

local function focus_snippet()
    local cursor = vim.api.nvim_win_get_cursor(window)
    local capture = captures[cursor[1]]
    if not capture then
        return
    end

    local position = capture.position
    local lines = vim.api.nvim_buf_get_lines(refactor_buf, position.line_start, position.line_end + 1, true)
    local focus_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_name(focus_buf, "snippet://" .. focus_buf)

    vim.api.nvim_buf_set_lines(focus_buf, 0, -1, false, lines)
    vim.bo[focus_buf].modified = false
    vim.bo[focus_buf].modifiable = true
    vim.bo[focus_buf].bufhidden = "hide"
    vim.bo[focus_buf].swapfile = false
    vim.bo[focus_buf].buftype = "acwrite"
    assert(lang)
    vim.bo[focus_buf].filetype = lang

    -- for _, client in ipairs(vim.lsp.get_clients({ bufnr = refactor_buf })) do
    --     vim.lsp.buf_attach_client(focus_buf, client.id)
    -- end

    local function return_to_list()
        vim.api.nvim_buf_delete(plugin_buf)
        M.run(refactor_buf)
        vim.api.nvim_win_set_cursor(window, cursor)
    end

    vim.api.nvim_create_autocmd("BufWriteCmd", {
        buffer = focus_buf,
        callback = function()
            local saved_lines = vim.api.nvim_buf_get_lines(focus_buf, 0, -1, false)
            vim.bo[focus_buf].modified = false
            vim.api.nvim_buf_set_lines(refactor_buf, position.line_start, position.line_end + 1, true, {})
            vim.api.nvim_buf_set_lines(refactor_buf, position.line_start, position.line_start, true,
                saved_lines)
            return_to_list()
        end,
    })

    vim.keymap.set("n", "q", return_to_list, { buffer = focus_buf, desc = "Return to snippet list" })
    vim.api.nvim_win_set_buf(window, focus_buf)
end

local function go_to_snippet()
    local cursor = vim.api.nvim_win_get_cursor(window)
    local capture = captures[cursor[1]]
    assert(capture, "Capture have no value")

    vim.api.nvim_win_set_cursor(refactor_win, { capture.position.line_start + 1, 0 })
    vim.api.nvim_set_current_win(refactor_win)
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
    if not plugin_buf or not vim.api.nvim_buf_is_valid(plugin_buf) then
        plugin_buf = vim.api.nvim_create_buf(false, true)
        vim.bo[plugin_buf].modifiable = false

        vim.keymap.set({ "n", "v", "x" }, "d", function()
            vim.go.operatorfunc = "v:lua.RefactorerCutOperator"
            return "g@"
        end, { buffer = plugin_buf, expr = true, desc = "Cut snippets by motion" })
        vim.keymap.set("n", "dd", function()
            local first = vim.api.nvim_win_get_cursor(0)[1]
            local last = math.min(first + vim.v.count1 - 1, #captures)
            cut_captures(first, last)
        end, { buffer = plugin_buf, desc = "Cut snippets" })
        vim.keymap.set("n", "p", function() insert_below() end, { buffer = plugin_buf })
        vim.keymap.set("n", "P", function() insert_above() end, { buffer = plugin_buf })
        vim.keymap.set("n", "o", function()
            local capture = captures[vim.api.nvim_win_get_cursor(window)[1]]
            M.insert_space(capture.position.line_end + 1)
            M.run(refactor_buf)
        end, { buffer = plugin_buf })
        vim.keymap.set("n", "O", function()
            local capture = captures[vim.api.nvim_win_get_cursor(window)[1]]
            M.insert_space(capture.position.line_start)
            M.run(refactor_buf)
        end, { buffer = plugin_buf })
        vim.keymap.set("n", "f", focus_snippet, { buffer = plugin_buf, desc = "Focus snippet" })
        vim.keymap.set("n", "<CR>", go_to_snippet, { buffer = plugin_buf, desc = "Go to snippet" })

        vim.keymap.set("n", "<A-j>", function() move("down") end, { buffer = plugin_buf })
        vim.keymap.set("n", "<A-k>", function() move("up") end, { buffer = plugin_buf })
        vim.keymap.set("v", "<A-j>", function() move_many("down") end, { buffer = plugin_buf })
        vim.keymap.set("v", "<A-k>", function() move_many("up") end, { buffer = plugin_buf })

        vim.keymap.set("n", "u", function() undo() end, { buffer = plugin_buf })
        vim.keymap.set("n", "<c-r>", function() redo() end, { buffer = plugin_buf })
    end

    captures = {}

    bufnr = bufnr or vim.api.nvim_get_current_buf()
    refactor_win = vim.api.nvim_get_current_win()
    refactor_buf = bufnr

    local parser = vim.treesitter.get_parser(refactor_buf)
    if not parser then
        vim.print("NO PARSER!!!")
        return
    end

    lang = parser:lang()
    vim.bo[plugin_buf].filetype = lang
    local tree = parser:parse()[1]
    local query = vim.treesitter.query.get(lang, "refactorer")
    if not query then
        vim.print("NO QUERY!!!")
        return
    end


    for _, match, metadata in query:iter_matches(tree:root(), refactor_buf) do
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

        local name = vim.treesitter.get_node_text(snippet, refactor_buf)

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

        if #captures >= 1 then
            local prev = captures[#captures]
            for i = 1, start_row - prev.position.line_end - 1 do
                table.insert(captures, {
                    name = "",
                    position = {
                        line_start = prev.position.line_end + i,
                        line_end = prev.position.line_end + i,
                    },
                })
            end
        end

        table.insert(captures, {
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
    vim.api.nvim_buf_clear_namespace(refactor_buf, ns, 0, -1)

    for _, capture in ipairs(captures) do
        local pos = capture.position
        vim.api.nvim_buf_set_extmark(refactor_buf, ns, pos.line_start, 0, {
            end_row = pos.line_end + 1,
            end_col = 0,
            hl_group = "RefactorerDebug",
        })
    end
end

return M
