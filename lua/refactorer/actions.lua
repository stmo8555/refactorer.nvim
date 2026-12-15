local M = {}
local state = require("refactorer.session")


---@param line_nr integer
---@param snippet Snippet
local function save(snippet, line_nr)
    local data = { snippet = snippet, line_nr = line_nr }
    table.insert(state.undo_buffer, data)
end

---@param location integer
---@param snippet Snippet
local function insert(location, snippet)
    save(snippet, location)
    vim.api.nvim_buf_set_lines(state.refactor_buf, location, location, true, snippet)
end

---@param start_line integer
---@param end_line integer
---@return Snippet
local function cut(start_line, end_line)
    local lines = vim.api.nvim_buf_get_lines(state.refactor_buf, start_line, end_line + 1, true)
    save(lines, start_line)
    vim.api.nvim_buf_set_lines(state.refactor_buf, start_line, end_line + 1, true, {})
    return lines
end

function M.redo()
    vim.notify("Do not use!!! Impl details must be figured out")
    state.redo_buffer = {}
    if #state.redo_buffer == 0 then
        vim.notify("Nothing in redo buffer")
        return
    end

    local insert_at = state.redo_buffer[#state.redo_buffer].line_nr

    vim.api.nvim_buf_set_lines(state.refactor_buf, insert_at, insert_at, true,
        state.redo_buffer[#state.redo_buffer].snippet)
    table.remove(state.undo_buffer)
end

function M.undo()
    vim.notify("Do not use!!! Impl details must be figured out")
    state.undo_buffer = {}
    if #state.undo_buffer == 0 then
        vim.notify("Nothing in undo buffer")
        return
    end

    local insert_at = state.undo_buffer[#state.undo_buffer].line_nr
    vim.api.nvim_buf_set_lines(state.refactor_buf, insert_at, insert_at, true,
        state.undo_buffer[#state.undo_buffer].snippet)
    table.insert(state.redo_buffer, state.undo_buffer[#state.undo_buffer])
    table.remove(state.undo_buffer)
end

---@param first integer The line number the snippets start with
---@param last integer The line number the snippets ends with
function M.cut_captures(first, last)
    if not state.captures[first] or not state.captures[last] then
        return
    end

    state.cut_snippet = cut(state.captures[first].position.line_start, state.captures[last].position.line_end)
end

_G.RefactorerCutOperator = function()
    local first = vim.api.nvim_buf_get_mark(0, "[")[1]
    local last = vim.api.nvim_buf_get_mark(0, "]")[1]
    M.cut_captures(first, last)
end

function M.insert_above()
    if not state.cut_snippet then
        vim.notify("Nothing to paste")
        return
    end

    local rowcol = vim.api.nvim_win_get_cursor(state.window)
    local insert_at = state.captures[rowcol[1]].position.line_start

    insert(insert_at, state.cut_snippet)
    state.cut_snippet = nil
end

---@alias Direction "up" | "down"
---@param direction Direction
function M.move(direction)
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

        local snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, pos.line_start, pos.line_end + 1, true)
        vim.list_extend(lines, snippet)
        snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, other_pos.line_start, other_pos.line_end + 1, true)
        vim.list_extend(lines, snippet)

        start_row = other_pos.line_start
        end_row = pos.line_end

        rowcol[1] = rowcol[1] - 1
    elseif direction == "down" then
        if rowcol[1] == #state.captures then
            return
        end

        local other_pos = state.captures[rowcol[1] + 1].position

        local snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, other_pos.line_start, other_pos.line_end + 1, true)
        vim.list_extend(lines, snippet)
        snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, pos.line_start, pos.line_end + 1, true)
        vim.list_extend(lines, snippet)

        start_row = pos.line_start
        end_row = other_pos.line_end

        rowcol[1] = rowcol[1] + 1
    else
        assert(false, "Unreachable")
    end

    vim.api.nvim_buf_set_lines(state.refactor_buf, start_row, end_row + 1, true, lines)
    vim.api.nvim_win_set_cursor(state.window, rowcol)
end

function M.insert_below()
    if not state.cut_snippet then
        vim.notify("Nothing to paste")
        return
    end

    local rowcol = vim.api.nvim_win_get_cursor(state.window)
    local insert_at = state.captures[rowcol[1]].position.line_end + 1

    insert(insert_at, state.cut_snippet)
    state.cut_snippet = nil
end

function M.focus_snippet()
    local cursor = vim.api.nvim_win_get_cursor(state.window)
    local capture = state.captures[cursor[1]]
    if not capture then
        return
    end

    local position = capture.position
    local lines = vim.api.nvim_buf_get_lines(state.refactor_buf, position.line_start, position.line_end + 1, true)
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

    -- for _, client in ipairs(vim.lsp.get_clients({ bufnr = state.refactor_buf })) do
    --     vim.lsp.buf_attach_client(focus_buf, client.id)
    -- end

    local function return_to_list()
        vim.api.nvim_buf_delete(state.plugin_buf)
        vim.api.nvim_win_set_cursor(state.window, cursor)
    end

    vim.api.nvim_create_autocmd("BufWriteCmd", {
        buffer = focus_buf,
        callback = function()
            local saved_lines = vim.api.nvim_buf_get_lines(focus_buf, 0, -1, false)
            vim.bo[focus_buf].modified = false
            vim.api.nvim_buf_set_lines(state.refactor_buf, position.line_start, position.line_end + 1, true, {})
            vim.api.nvim_buf_set_lines(state.refactor_buf, position.line_start, position.line_start, true,
                saved_lines)
            return_to_list()
        end,
    })

    vim.keymap.set("n", "q", return_to_list, { buffer = focus_buf, desc = "Return to snippet list" })
    vim.api.nvim_win_set_buf(state.window, focus_buf)
end

function M.go_to_snippet()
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

function M.move_many(direction)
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

return M
