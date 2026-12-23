local local_var_list = {...}
local local_var_table = {...}
local local_var_int = 123
local local_var_string = "123"
local local_var_true = true
local local_var_false = false
local local_var_id = id
local was_closed = nil
local a
local a, b
local a, b = 1, 2
local a, b = {...}, 2
local nav_up = lazy(...)
local lambda_func = function() ... end
local lambda_func_oneline = function() ... end
local lambda_func_empty = function() end
local no_eq = MiniTest.expect.no_equality
