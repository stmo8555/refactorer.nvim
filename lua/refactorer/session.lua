local M = {}


M.state = {
    captures = {},
    cut_snippet,
    window,
    refactor_win,
    refactor_buf,
    plugin_buf,
    lang,
    undo_buffer = {},
    redo_buffer = {},
}

return M
