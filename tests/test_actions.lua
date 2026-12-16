---@type RefactorerAction
local actions
---@type Session
local session


local T = MiniTest.new_set({
    hooks = {
        pre_case = function()
            package.loaded["refactorer.session"] = nil
            package.loaded["refactorer.actions"] = nil
            actions = require("refactorer.actions")

            session = require("refactorer.session")
            session.refactor_buf = vim.api.nvim_create_buf(false, true)
        end,
        post_case = function()
            vim.api.nvim_buf_delete(session.refactor_buf, { force = true })
        end
    },
})

local eq = MiniTest.expect.equality

T["move up"] = function()
    vim.api.nvim_buf_set_lines(session.refactor_buf, 0, -1, false, {
        "hello",
        "world",
    })

    vim.list_extend(session.captures, {
        { name = "hello", position = { line_start = 0, line_end = 0 } },
        { name = "world", position = { line_start = 1, line_end = 1 } },
    })

    actions.move({ 1 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", })
    actions.move({ 2 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "world", "hello", })
end

T["move down"] = function()
    vim.api.nvim_buf_set_lines(session.refactor_buf, 0, -1, false, {
        "hello",
        "world",
    })

    vim.list_extend(session.captures, {
        { name = "hello", position = { line_start = 0, line_end = 0 } },
        { name = "world", position = { line_start = 1, line_end = 1 } },
    })

    actions.move({ 2 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", })
    actions.move({ 1 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "world", "hello", })
end

T["move up multiline"] = function()
    vim.api.nvim_buf_set_lines(session.refactor_buf, 0, -1, false, {
        "hello",
        "world",
        "gurka",
        "banan",
    })

    vim.list_extend(session.captures, {
        { name = "hello world", position = { line_start = 0, line_end = 1 } },
        { name = "gurka banan", position = { line_start = 2, line_end = 3 } },
    })

    actions.move({ 1 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", "gurka", "banan", })
    actions.move({ 2 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "gurka", "banan", "hello", "world", })
end

T["move down multiline"] = function()
    local function setup()
        vim.api.nvim_buf_set_lines(session.refactor_buf, 0, -1, false, {
            "hello",
            "world",
            "gurka",
            "banan",
        })

        session.captures = {}
        vim.list_extend(session.captures, {
            { name = "hello world", position = { line_start = 0, line_end = 1 } },
            { name = "gurka banan", position = { line_start = 2, line_end = 3 } },
        })
    end

    setup()
    actions.move({ 1 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "gurka", "banan", "hello", "world", })

    setup()
    actions.move({ 2 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", "gurka", "banan", })
end

T["multimove up"] = function()
    local function setup()
        vim.api.nvim_buf_set_lines(session.refactor_buf, 0, -1, false, {
            "hello",
            "world",
            "gurka",
            "banan",
        })

        session.captures = {}
        vim.list_extend(session.captures, {
            { name = "hello", position = { line_start = 0, line_end = 0 } },
            { name = "world", position = { line_start = 1, line_end = 1 } },
            { name = "gurka", position = { line_start = 2, line_end = 2 } },
            { name = "banan", position = { line_start = 3, line_end = 3 } },
        })
    end

    setup()
    actions.move({ 1, 2 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", "gurka", "banan", })
    setup()
    actions.move({ 1, 2, 3 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", "gurka", "banan", })

    actions.move({ 1, 2, 3, 4 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", "gurka", "banan", })

    setup()
    actions.move({ 2, 3 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "world", "gurka", "hello", "banan", })
    setup()
    actions.move({ 2, 3, 4 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "world", "gurka", "banan", "hello", })

    setup()
    actions.move({ 3, 4 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "gurka", "banan", "world", })
end

T["multimove down"] = function()
    local function setup()
        vim.api.nvim_buf_set_lines(session.refactor_buf, 0, -1, false, {
            "hello",
            "world",
            "gurka",
            "banan",
        })

        session.captures = {}
        vim.list_extend(session.captures, {
            { name = "hello", position = { line_start = 0, line_end = 0 } },
            { name = "world", position = { line_start = 1, line_end = 1 } },
            { name = "gurka", position = { line_start = 2, line_end = 2 } },
            { name = "banan", position = { line_start = 3, line_end = 3 } },
        })
    end

    setup()
    actions.move({ 1, 2 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "gurka", "hello", "world", "banan", })
    setup()
    actions.move({ 1, 2, 3 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "banan", "hello", "world", "gurka", })
    setup()
    actions.move({ 1, 2, 3, 4 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", "gurka", "banan", })

    setup()
    actions.move({ 2, 3 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "banan", "world", "gurka", })
    setup()
    actions.move({ 2, 3, 4 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", "gurka", "banan", })

    setup()
    actions.move({ 3, 4 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", "gurka", "banan", })
end

T["multimove up multiline"] = function()
    local function setup()
        vim.api.nvim_buf_set_lines(session.refactor_buf, 0, -1, false, {
            "hello",
            "world",
            "gurka",
            "banan",
        })

        session.captures = {}
        vim.list_extend(session.captures, {
            { name = "hello",       position = { line_start = 0, line_end = 0 } },
            { name = "world",       position = { line_start = 1, line_end = 1 } },
            { name = "gurka banan", position = { line_start = 2, line_end = 3 } },
        })
    end

    setup()
    actions.move({ 1, 2 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", "gurka", "banan", })
    setup()
    actions.move({ 1, 2, 3 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", "gurka", "banan", })
    setup()
    actions.move({ 2, 3 }, "up")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "world", "gurka", "banan", "hello", })
end

T["multimove down multiline"] = function()
    local function setup()
        vim.api.nvim_buf_set_lines(session.refactor_buf, 0, -1, false, {
            "hello",
            "world",
            "gurka",
            "banan",
        })

        session.captures = {}
        vim.list_extend(session.captures, {
            { name = "hello",       position = { line_start = 0, line_end = 0 } },
            { name = "world",       position = { line_start = 1, line_end = 1 } },
            { name = "gurka banan", position = { line_start = 2, line_end = 3 } },
        })
    end

    setup()
    actions.move({ 1, 2 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "gurka", "banan", "hello", "world", })
    setup()
    actions.move({ 1, 2, 3 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", "gurka", "banan", })
    setup()
    actions.move({ 2, 3 }, "down")
    eq(vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false), { "hello", "world", "gurka", "banan", })
end

return T
