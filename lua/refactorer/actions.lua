---@class RefactorerAction
local M = {}
local state = require("refactorer.session")


---@param line_nr integer
---@param snippet Snippet
local function insert(line_nr, snippet)
    state.changes.add_undo({}, line_nr, #snippet)
    vim.api.nvim_buf_set_lines(state.refactor_buf, line_nr, line_nr, true, snippet)
end

---@param pos Position
---@return Snippet
local function cut(pos)
    local snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, pos.line_start, pos.line_end + 1, true)

    -- Neovim keeps one empty line when the entire buffer is cut.
    local cuts_all = #snippet == vim.api.nvim_buf_line_count(state.refactor_buf)
    state.changes.add_undo(snippet, pos.line_start, cuts_all and 1 or 0)
    vim.api.nvim_buf_set_lines(state.refactor_buf, pos.line_start, pos.line_end + 1, true, {})
    return snippet
end

-- TODO: maybe a tuple instead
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

-- TODO: Move to keymaps
_G.RefactorerCutOperator = function()
    local first = vim.api.nvim_buf_get_mark(0, "[")[1]
    local last = vim.api.nvim_buf_get_mark(0, "]")[1]
    M.cut_captures(first, last)
end

---@param capture_index integer
function M.paste_above(capture_index)
    if not state.cut_snippet then
        -- vim.notify("Nothing to paste")
        return
    end

    local insert_at = state.captures[capture_index].position.line_start
    insert(insert_at, state.cut_snippet)
end

---@param capture_index integer
function M.paste_below(capture_index)
    if not state.cut_snippet then
        -- vim.notify("Nothing to paste")
        return
    end

    local insert_at = state.captures[capture_index].position.line_end + 1
    insert(insert_at, state.cut_snippet)
end

---@param list integer[]
---@return boolean
local function is_sorted(list)
    for i = 2, #list do
        if list[i] < list[i - 1] then
            return false
        end
    end
    return true
end

---@param capture_indices integer[]
---@param direction "up" | "down"
function M.move(capture_indices, direction)
    assert(#capture_indices > 0, "Must be atleast one capture index")
    assert(is_sorted(capture_indices), "capture indices must be sorted")

    ---@type integer, integer
    local start_row, end_row
    local lines = {}

    local first = capture_indices[1]
    local last = capture_indices[#capture_indices]
    if direction == "up" then
        if first == 1 then
            return
        end

        local capture_above = state.captures[first - 1]

        start_row = capture_above.position.line_start
        end_row = state.captures[last].position.line_end

        local snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, state.captures[first].position.line_start,
            state.captures[last].position.line_end + 1, true)
        vim.list_extend(lines, snippet)

        snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, capture_above.position.line_start,
            capture_above.position.line_end + 1, true)
        vim.list_extend(lines, snippet)
    elseif direction == "down" then
        if last == #state.captures then
            return
        end

        local capture_below = state.captures[last + 1]

        start_row = state.captures[first].position.line_start
        end_row = capture_below.position.line_end

        local snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, capture_below.position.line_start,
            capture_below.position.line_end + 1, true)
        vim.list_extend(lines, snippet)
        snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, state.captures[first].position.line_start,
            state.captures[last].position.line_end + 1, true)
        vim.list_extend(lines, snippet)
    else
        assert(false, "Unreachable")
    end

    local old_snippet = vim.api.nvim_buf_get_lines(state.refactor_buf, start_row, end_row + 1, true)

    state.changes.add_undo(old_snippet, start_row, #old_snippet)
    vim.api.nvim_buf_set_lines(state.refactor_buf, start_row, end_row + 1, true, lines)
end

-- TODO: should maybe be moved to another file
---@param capture_index integer
function M.focus_snippet(capture_index)
    local capture = state.captures[capture_index]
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

-- TODO: should it really be here? knows about windows
function M.go_to_snippet()
    local cursor = vim.api.nvim_win_get_cursor(state.overview_window)
    local capture = state.captures[cursor[1]]
    assert(capture, "Capture have no value")

    vim.api.nvim_win_set_cursor(state.refactor_win, { capture.position.line_start + 1, 0 })
    vim.api.nvim_set_current_win(state.refactor_win)
    vim.cmd(":norm zz<cr>")
end

---@param capture_index integer
function M.insert_space_above(capture_index)
    assert(capture_index > 0 and capture_index <= #state.captures, "capture index is not inside range of captures")
    insert(state.captures[capture_index].position.line_start, { "" })
end

---@param capture_index integer
function M.insert_space_below(capture_index)
    assert(capture_index > 0 and capture_index <= #state.captures, "capture index is not inside range of captures")
    insert(state.captures[capture_index].position.line_end + 1, { "" })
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

return M
