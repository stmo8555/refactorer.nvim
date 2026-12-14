local M = {}


M.state = {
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

return M
