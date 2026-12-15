local M = {}
local state = require("refactorer.session")


---@param line_nr integer
---@param snippet Snippet
local function insert(line_nr, snippet)
    local pos = { line_start = line_nr, line_end = line_nr + #snippet }
    state.changes.add_insert(snippet, pos)
    vim.api.nvim_buf_set_lines(state.refactor_buf, line_nr, line_nr, true, snippet)
end

---@param pos Position
---@return Snippet
local function cut(pos)
    local snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, pos.line_start, pos.line_end + 1, true)

    state.changes.add_delete(snippet, pos)
    vim.api.nvim_buf_set_lines(state.refactor_buf, pos.line_start, pos.line_end + 1, true, {})
    return snippet
end

---@param first integer Index of first capture
---@param last integer Index of last capture
function M.cut_captures(first, last)
    if not state.captures[first] or not state.captures[last] then
        return
    end

    local pos = {
        line_start = state.captures[first].position.line_start,
        line_end = state.captures[last].position.line_end
    }
    state.cut_snippet = cut(pos)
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

    local rowcol = vim.api.nvim_win_get_cursor(state.overview_window)
    local insert_at = state.captures[rowcol[1]].position.line_start

    insert(insert_at, state.cut_snippet)
end

---@alias Direction "up" | "down"
---@param direction Direction
function M.move(direction)
    ---@type Position
    local rowcol = vim.api.nvim_win_get_cursor(state.overview_window)
    local capture = state.captures[rowcol[1]]
    ---@type integer, integer
    local start_row, end_row
    local lines = {}
    local new_pos

    if direction == "up" then
        if rowcol[1] == 1 then
            return
        end

        local capture_above = state.captures[rowcol[1] - 1]

        start_row = capture_above.position.line_start
        end_row = capture.position.line_end

        ---@type Position
        local snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, capture.position.line_start,
            capture.position.line_end + 1, true)
        vim.list_extend(lines, snippet)
        new_pos = { line_start = start_row, line_end = start_row + #snippet }

        snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, capture_above.position.line_start,
            capture_above.position.line_end + 1, true)
        vim.list_extend(lines, snippet)

        rowcol[1] = rowcol[1] - 1
    elseif direction == "down" then
        if rowcol[1] == #state.captures then
            return
        end

        local capture_below = state.captures[rowcol[1] + 1]

        start_row = capture.position.line_start
        end_row = capture_below.position.line_end

        local snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, capture_below.position.line_start,
            capture_below.position.line_end + 1, true)
        vim.list_extend(lines, snippet)
        snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, capture.position.line_start,
            capture.position.line_end + 1, true)
        vim.list_extend(lines, snippet)
        new_pos = { line_start = end_row - #snippet, line_end = end_row }

        rowcol[1] = rowcol[1] + 1
    else
        assert(false, "Unreachable")
    end

    state.changes.add_move(capture.position, new_pos)
    vim.api.nvim_buf_set_lines(state.refactor_buf, start_row, end_row + 1, true, lines)
    vim.api.nvim_win_set_cursor(state.overview_window, rowcol)
end

function M.insert_below()
    if not state.cut_snippet then
        vim.notify("Nothing to paste")
        return
    end

    local rowcol = vim.api.nvim_win_get_cursor(state.overview_window)
    local insert_at = state.captures[rowcol[1]].position.line_end + 1

    insert(insert_at, state.cut_snippet)
end

function M.focus_snippet()
    local cursor = vim.api.nvim_win_get_cursor(state.overview_window)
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
        vim.api.nvim_buf_delete(focus_buf)
        vim.api.nvim_win_set_cursor(state.overview_window, cursor)
    end

    vim.api.nvim_create_autocmd("BufWriteCmd", {
        buffer = focus_buf,
        callback = function()
            local snippet = vim.api.nvim_buf_get_lines(focus_buf, 0, -1, false)
            vim.bo[focus_buf].modified = false
            vim.api.nvim_buf_set_lines(state.refactor_buf, position.line_start, position.line_end + 1, true, {})
            vim.api.nvim_buf_set_lines(state.refactor_buf, position.line_start, position.line_start, true,
                snippet)
            return_to_list()
        end,
    })

    vim.keymap.set("n", "q", return_to_list, { buffer = focus_buf, desc = "Return to snippet list" })
    vim.api.nvim_win_set_buf(state.overview_window, focus_buf)
end

function M.go_to_snippet()
    local cursor = vim.api.nvim_win_get_cursor(state.overview_window)
    local capture = state.captures[cursor[1]]
    assert(capture, "Capture have no value")

    vim.api.nvim_win_set_cursor(state.refactor_win, { capture.position.line_start + 1, 0 })
    vim.api.nvim_set_current_win(state.refactor_win)
    vim.cmd(":norm zz<cr>")
end

function M.insert_space(line_number)
    insert(line_number, { "" })
end

function M.undo()
    local snippet = state.changes.undo(state.refactor_buf)
    if snippet then
        state.cut_snippet = snippet
    end
end

function M.redo()
    local snippet = state.changes.redo(state.refactor_buf)
    if snippet then
        state.cut_snippet = snippet
    end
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
