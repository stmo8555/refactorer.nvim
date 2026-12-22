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
