local M = {
    captures = {},
    cut_snippet = {},
    window = -1,
    refactor_win = -1,
    refactor_buf = -1,
    plugin_buf = -1,
    lang = "",
    undo_buffer = {},
    redo_buffer = {},
}

function M.start()
    M.refactor_buf = vim.api.nvim_get_current_buf()
    M.refactor_win = vim.api.nvim_get_current_win()
end

return M
