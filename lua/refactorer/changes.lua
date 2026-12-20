---@class Change
---@field snippet Snippet
---@field start_row integer
---@field line_count integer


---@class RefactorerChanges
local M = {}

local undo_buffer = {}
local redo_buffer = {}

---@param change Change
---@param bufnr integer
---@return Change
local function apply(change, bufnr)
    local start = change.start_row
    local finish = start + change.line_count

    local current = vim.api.nvim_buf_get_lines(bufnr, start, finish, true)

    vim.api.nvim_buf_set_lines(bufnr, start, finish, true, change.snippet)

    change.line_count = #change.snippet
    change.snippet = current
    return change
end

---@param snippet Snippet
---@param start_row integer
---@param line_count integer
function M.add_undo(snippet, start_row, line_count)
    local change = { snippet = snippet, start_row = start_row, line_count = line_count }
    table.insert(undo_buffer, change)
    redo_buffer = {}
end

---@param bufnr integer
function M.undo(bufnr)
    local change = undo_buffer[#undo_buffer]

    if not change then
        -- vim.notify("Nothing in undo buffer", vim.log.levels.INFO)
        return
    end

    table.remove(undo_buffer)
    apply(change, bufnr)
    table.insert(redo_buffer, change)
end

---@param bufnr integer
function M.redo(bufnr)
    local change = redo_buffer[#redo_buffer]
    if not change then
        -- vim.notify("Nothing in redo buffer", vim.log.levels.INFO)
        return
    end

    table.remove(redo_buffer)
    apply(change, bufnr)
    table.insert(undo_buffer, change)
end

return M
