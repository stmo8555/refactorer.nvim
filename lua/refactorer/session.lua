---A snippet of source code represented as lines.
---@alias Snippet string[]

---@class Position
---@field line_start integer
---@field line_end integer

---@class Capture
---@field name string
---@field position Position

---@class Session
---@field captures Capture[]
---@field cut_snippet Snippet?
local M = {
    captures = {},
    cut_snippet = {},
    overview_buf = -1,
    overview_window = -1,
    refactor_win = -1,
    refactor_buf = -1,
    lang = "",
    changes = require("refactorer.changes")
}

---@overload fun() -- either both or no params
---@param bufnr integer
---@param win integer
function M.start(bufnr, win)
    M.refactor_buf = bufnr or vim.api.nvim_get_current_buf()
    M.refactor_win = win or vim.api.nvim_get_current_win()
end

return M
