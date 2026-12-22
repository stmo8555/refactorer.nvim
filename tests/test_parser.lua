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

---Run a fixture-based parser test.
---@param lang string filetype to set on the buffer
---@param dir string path to directory containing source, expected, pos
local function run_fixture(lang, dir)
    local lines = vim.fn.readfile(dir .. '/source.' .. lang)
    local expected_lines = vim.fn.readfile(dir .. '/expected.' .. lang)
    local pos = vim.fn.readfile(dir .. '/pos')
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].filetype = lang
    parser.parse()

    eq(#expected_lines, #state.captures, { fail_reason = 'capture count mismatch' })
    eq(#pos, #state.captures, { fail_reason = 'pos count mismatch' })

    for i, capture in ipairs(state.captures) do
        eq(expected_lines[i], capture.name, { fail_reason = 'capture ' .. i .. ' name mismatch' })
        local splitted = vim.split(pos[i], '-')
        assert(#splitted == 2, 'pos file wrong format. Needs to be "num1-num2"')
        local first, last = tonumber(splitted[1]), tonumber(splitted[2])

        eq(first, capture.position.line_start, { fail_reason = 'capture ' .. i .. ' line_start mismatch' })
        eq(last, capture.position.line_end, { fail_reason = 'capture ' .. i .. ' line_end mismatch' })
    end
end

-- Lua fixtures: auto-discover each subdirectory under cases/
local cases_dir = 'tests/parser/lua/cases'
local case_dirs = vim.fn.globpath(cases_dir, '*', 0, 1)
table.sort(case_dirs)

for _, case_dir in ipairs(case_dirs) do
    local name = case_dir:match('[^/]+$')
    T['Parse lua: ' .. name] = function()
        run_fixture('lua', case_dir)
    end
end
return T
