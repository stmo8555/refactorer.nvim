---A snippet of source code represented as lines.
---@alias Snippet string[]

---@class Position
---@field line_start integer
---@field line_end integer

---@class Capture
---@field name string
---@field position Position

---@class RefactorerSession
---@field captures Capture[]
---@field cut_snippet Snippet?
---@field undo_buffer Change[]
---@field redo_buffer Change[]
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

function M.start()
    M.refactor_buf = vim.api.nvim_get_current_buf()
    M.refactor_win = vim.api.nvim_get_current_win()
end

return M
