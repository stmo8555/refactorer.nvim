-- comment

global_var_list = {
    0, --commment
    1,  --comment
    --comment
}

global_var_table = {
    name = "gurka", --commment
    age = 1,  --comment
    --comment
}

global_var_int = 123 --comment

global_var_string = "123" --comment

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

local lambda_func = function()  --comment
    local a;
    --comment
end

local lambda_func_oneline = function() return 123 end

local lambda_func_empty = function() end

function global_func()
    --comment
    lambda_func()
    --comment
end

function global_func_oneline() return 123 end

function global_func_empty() end

local function local_func()
    --comment
    local i
    --comment
end

local function local_func_oneline() return 123 end

local function local_func_empty() end

glob.func()

local_func()

