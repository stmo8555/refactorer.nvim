---@class Delete
---@field kind "delete"
---@field snippet Snippet
---@field pos Position

---@class Insert
---@field kind "insert"
---@field snippet Snippet
---@field pos Position

---@class Move
---@field kind "move"
---@field old_pos Position
---@field new_pos Position

---@alias Change Delete | Insert | Move

local M = {}

local undo_buffer = {}
local redo_buffer = {}

---@param change Change
local function add_undo(change)
    table.insert(undo_buffer, change)
    redo_buffer = {}
end


---@param snippet Snippet
---@param pos Position
function M.add_insert(snippet, pos)
    local change = { kind = "insert", snippet = snippet, pos = pos }
    add_undo(change)
end

---@param snippet Snippet
---@param pos Position
function M.add_delete(snippet, pos)
    local change = { kind = "delete", snippet = snippet, pos = pos }
    add_undo(change)
end

---@param old_pos Position
---@param new_pos Position
function M.add_move(old_pos, new_pos)
    local change = { kind = "move", old_pos = old_pos, new_pos = new_pos }
    add_undo(change)
end

---@param bufnr integer
function M.undo(bufnr)
    if #undo_buffer == 0 then
        vim.notify("Nothing in undo buffer")
        return
    end

    local change = undo_buffer[#undo_buffer]
    table.remove(undo_buffer)
    table.insert(redo_buffer, change)

    if change.kind == "delete" then
        vim.api.nvim_buf_set_lines(bufnr, change.pos.line_start, change.pos.line_start, true, change.snippet)
    elseif change.kind == "insert" then
        vim.api.nvim_buf_set_lines(bufnr, change.pos.line_start, change.pos.line_end + 1, true, {})
    elseif change.kind == "move" then
        local snippet = vim.api.nvim_buf_get_lines(bufnr, change.new_pos.line_start,
            change.new_pos.line_end + 1, true)
        vim.api.nvim_buf_set_lines(bufnr, change.new_pos.line_start, change.new_pos.line_end + 1, true, {})
        vim.api.nvim_buf_set_lines(bufnr, change.old_pos.line_start, change.old_pos.line_start, true, snippet)
    elseif change.kind == "space" then
        vim.api.nvim_buf_set_lines(bufnr, change.line_nr, change.line_nr + 1, true, {})
    else
        assert(false, "Unreachable")
    end
end

---@param bufnr integer
function M.redo(bufnr)
    if #redo_buffer == 0 then
        vim.notify("Nothing in redo buffer")
        return
    end

    local change = redo_buffer[#redo_buffer]
    table.remove(redo_buffer)
    table.insert(undo_buffer, change)

    if change.kind == "delete" then
        vim.api.nvim_buf_set_lines(bufnr, change.pos.line_start, change.pos.line_end + 1, true, {})
    elseif change.kind == "insert" then
        vim.api.nvim_buf_set_lines(bufnr, change.pos.line_start, change.pos.line_start, true, change.snippet)
    elseif change.kind == "move" then
        local snippet = vim.api.nvim_buf_get_lines(bufnr, change.new_pos.line_start,
            change.new_pos.line_end + 1, true)
        vim.api.nvim_buf_set_lines(bufnr, change.new_pos.line_start, change.new_pos.line_end + 1, true, {})
        vim.api.nvim_buf_set_lines(bufnr, change.old_pos.line_start, change.old_pos.line_start, true,
            snippet)
    else
        assert(false, "Unreachable")
    end
end

return M
