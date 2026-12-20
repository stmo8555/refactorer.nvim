---@type RefactorerSession
local state

---@type RefacoterParser
local parser

---@type integer
local buf

local T = MiniTest.new_set({
    hooks = {
        pre_case = function()
            package.loaded["refactorer.session"] = nil
            package.loaded["refactorer.parser"] = nil
            state = require("refactorer.session")
            parser = require("refactorer.parser")
            buf = vim.api.nvim_create_buf(true, false)
            state.refactor_buf = buf
        end,
        post_case = function()
            vim.api.nvim_buf_delete(buf, { force = true })
        end
    },
})

local eq = MiniTest.expect.equality

T["Parse c"] = function()
    local lines = vim.fn.readfile('tests/parser/c/source.c')
    local expected_lines = vim.fn.readfile('tests/parser/c/expected.c')
    local pos = vim.fn.readfile('tests/parser/c/pos')
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].filetype = "c"
    parser.parse()



    vim.print(state.captures)
    for i, capture in ipairs(state.captures) do
        eq(expected_lines[i], capture.name)
        local splitted = vim.split(pos[i], "-")
        assert(#splitted, "test file have wrong format. Needs to be \"num1-num2\"")
        local first, last = tonumber(splitted[1]), tonumber(splitted[2])

        eq(first, capture.position.line_start)
        eq(last, capture.position.line_end)
    end
    eq(#expected_lines, #state.captures)
end

T["Parse c with spaces"] = function()
    local lines = vim.fn.readfile('tests/parser/c/source2.c')
    local expected_lines = vim.fn.readfile('tests/parser/c/expected2.c')
    local pos = vim.fn.readfile('tests/parser/c/pos2')
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].filetype = "c"
    parser.parse()


    for i, capture in ipairs(state.captures) do
        eq(expected_lines[i], capture.name)
        local splitted = vim.split(pos[i], "-")
        assert(#splitted == 2, "test file have wrong format. Needs to be \"num1-num2\"")
        local first, last = tonumber(splitted[1]), tonumber(splitted[2])

        eq(first, capture.position.line_start)
        eq(last, capture.position.line_end)
    end
    eq(#expected_lines, #state.captures)
end

T["Parse lua"] = function()
    local lines = vim.fn.readfile('tests/parser/lua/source.lua')
    local expected_lines = vim.fn.readfile('tests/parser/lua/expected.lua')
    local pos = vim.fn.readfile('tests/parser/lua/pos')
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].filetype = "lua"
    parser.parse()

    -- vim.print(state.captures)

    for i, capture in ipairs(state.captures) do
        eq(expected_lines[i], capture.name)
        local splitted = vim.split(pos[i], "-")
        assert(#splitted, "test file have wrong format. Needs to be \"num1-num2\"")
        local first, last = tonumber(splitted[1]), tonumber(splitted[2])


        eq(first, capture.position.line_start, {fail_reason = "Line start differs from expected for capture: " .. i})
        eq(last, capture.position.line_end, {fail_reason = "Line end differs from expected for capture: " .. i})
    end

    eq(#expected_lines, #state.captures)
    eq(#pos, #state.captures)
end
return T
