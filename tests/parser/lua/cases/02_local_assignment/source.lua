local local_var_list = {
    0, --commment
    1, --comment
    --comment
}
local local_var_table = {
    name = "gurka", --commment
    age = 1,        --comment
    --comment
}
local local_var_int = 123      --comment
local local_var_string = "123" --comment
local local_var_true = true
local local_var_false = false
local local_var_id = id
local was_closed = nil
local a
local a, b
local a, b = 1, 2
local a, b = {
    name = "gurk"
}, 2
local nav_up = lazy("navigation", "up", true)
local lambda_func = function() --comment
    local a;
    --comment
end
local lambda_func_oneline = function() return 123 end
local lambda_func_empty = function() end
local no_eq = MiniTest.expect.no_equality
