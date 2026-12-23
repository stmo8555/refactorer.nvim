global_var_list = {
    0, --commment
    1, --comment
    --comment
}
global_var_table = {
    name = "gurka", --commment
    age = 1,        --comment
    --comment
}
global_var_int = 123      --comment
global_var_string = "123" --comment
global_var_true = true    --comment
global_var_false = false  --comment
global_var_nil = nil      --comment
global_a, global_b = a, b
global_bracket, global_c = {
    --comment
    a,b
}, true
M.prev = lazy("navigation", "prev", true)
Module.func = function()
    --comment
    do_setup()
    local util = require("aerial.util")
    local bufnr = util.get_buffers(0) or 0
    local filetype = vim.bo[bufnr].filetype
    local ignored, message = util.is_ignored_win()
    return {
        ignore = {
            ignored = ignored,
            message = message,
        },
        filetype = filetype,
        filter_kind_map = require("aerial.config").get_filter_kind_map(bufnr),
        backends = require("aerial.backends").get_status(bufnr),
        --comment
    }
    --comment
end
Module.empty_func = function() end
