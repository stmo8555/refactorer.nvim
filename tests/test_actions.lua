---@type RefactorerAction
local actions
---@type RefactorerSession
local session

local T = MiniTest.new_set({
    hooks = {
        pre_case = function()
            package.loaded["refactorer.session"] = nil
            package.loaded["refactorer.changes"] = nil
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

local function get_lines()
    return vim.api.nvim_buf_get_lines(session.refactor_buf, 0, -1, false)
end

local function reset_buffer(lines)
    -- Each scenario starts with its own undo and redo history.
    package.loaded["refactorer.changes"] = nil
    session.changes = require("refactorer.changes")
    vim.api.nvim_buf_set_lines(session.refactor_buf, 0, -1, false, lines)
end

local function verify_undo_redo(original, expected)
    eq(get_lines(), expected)

    actions.undo()
    eq(get_lines(), original)

    actions.redo()
    eq(get_lines(), expected)
end

T["move up"] = function()
    local snippet = { "hello", "world", }
    vim.api.nvim_buf_set_lines(session.refactor_buf, 0, -1, false, snippet)

    vim.list_extend(session.captures, {
        { name = "hello", position = { line_start = 0, line_end = 0 } },
        { name = "world", position = { line_start = 1, line_end = 1 } },
    })

    actions.move({ 1 }, "up")
    local expected = { "hello", "world", }
    verify_undo_redo(snippet, expected)
    actions.move({ 2 }, "up")
    expected = { "world", "hello", }
    verify_undo_redo(snippet, expected)
end

T["move down"] = function()
    local snippet = { "hello", "world", }
    vim.api.nvim_buf_set_lines(session.refactor_buf, 0, -1, false, snippet)

    vim.list_extend(session.captures, {
        { name = "hello", position = { line_start = 0, line_end = 0 } },
        { name = "world", position = { line_start = 1, line_end = 1 } },
    })

    actions.move({ 2 }, "down")
    local expected = { "hello", "world", }
    verify_undo_redo(snippet, expected)
    actions.move({ 1 }, "down")
    expected = { "world", "hello", }
    verify_undo_redo(snippet, expected)
end

T["move up multiline"] = function()
    local snippet = {
        "hello",
        "world",
        "gurka",
        "banan",
    }

    vim.api.nvim_buf_set_lines(session.refactor_buf, 0, -1, false, snippet)

    vim.list_extend(session.captures, {
        { name = "hello world", position = { line_start = 0, line_end = 1 } },
        { name = "gurka banan", position = { line_start = 2, line_end = 3 } },
    })

    actions.move({ 1 }, "up")
    local expected = { "hello", "world", "gurka", "banan", }
    verify_undo_redo(snippet, expected)
    actions.move({ 2 }, "up")
    expected = { "gurka", "banan", "hello", "world", }
    verify_undo_redo(snippet, expected)
end

T["move down multiline"] = function()
    local snippet = { "hello", "world", "gurka", "banan" }
    local function setup()
        reset_buffer(snippet)

        session.captures = {}
        vim.list_extend(session.captures, {
            { name = "hello world", position = { line_start = 0, line_end = 1 } },
            { name = "gurka banan", position = { line_start = 2, line_end = 3 } },
        })
    end

    setup()
    actions.move({ 1 }, "down")
    verify_undo_redo(snippet, { "gurka", "banan", "hello", "world", })

    setup()
    actions.move({ 2 }, "down")
    verify_undo_redo(snippet, { "hello", "world", "gurka", "banan", })
end

T["multimove up"] = function()
    local snippet = { "hello", "world", "gurka", "banan" }
    local function setup()
        reset_buffer(snippet)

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
    verify_undo_redo(snippet, { "hello", "world", "gurka", "banan", })
    setup()
    actions.move({ 1, 2, 3 }, "up")
    verify_undo_redo(snippet, { "hello", "world", "gurka", "banan", })

    setup()
    actions.move({ 1, 2, 3, 4 }, "up")
    verify_undo_redo(snippet, { "hello", "world", "gurka", "banan", })

    setup()
    actions.move({ 2, 3 }, "up")
    verify_undo_redo(snippet, { "world", "gurka", "hello", "banan", })
    setup()
    actions.move({ 2, 3, 4 }, "up")
    verify_undo_redo(snippet, { "world", "gurka", "banan", "hello", })

    setup()
    actions.move({ 3, 4 }, "up")
    verify_undo_redo(snippet, { "hello", "gurka", "banan", "world", })
end

T["multimove down"] = function()
    local snippet = { "hello", "world", "gurka", "banan" }
    local function setup()
        reset_buffer(snippet)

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
    verify_undo_redo(snippet, { "gurka", "hello", "world", "banan", })
    setup()
    actions.move({ 1, 2, 3 }, "down")
    verify_undo_redo(snippet, { "banan", "hello", "world", "gurka", })
    setup()
    actions.move({ 1, 2, 3, 4 }, "down")
    verify_undo_redo(snippet, { "hello", "world", "gurka", "banan", })

    setup()
    actions.move({ 2, 3 }, "down")
    verify_undo_redo(snippet, { "hello", "banan", "world", "gurka", })
    setup()
    actions.move({ 2, 3, 4 }, "down")
    verify_undo_redo(snippet, { "hello", "world", "gurka", "banan", })

    setup()
    actions.move({ 3, 4 }, "down")
    verify_undo_redo(snippet, { "hello", "world", "gurka", "banan", })
end

T["multimove up multiline"] = function()
    local snippet = { "hello", "world", "gurka", "banan" }
    local function setup()
        reset_buffer(snippet)

        session.captures = {}
        vim.list_extend(session.captures, {
            { name = "hello",       position = { line_start = 0, line_end = 0 } },
            { name = "world",       position = { line_start = 1, line_end = 1 } },
            { name = "gurka banan", position = { line_start = 2, line_end = 3 } },
        })
    end

    setup()
    actions.move({ 1, 2 }, "up")
    verify_undo_redo(snippet, { "hello", "world", "gurka", "banan", })
    setup()
    actions.move({ 1, 2, 3 }, "up")
    verify_undo_redo(snippet, { "hello", "world", "gurka", "banan", })
    setup()
    actions.move({ 2, 3 }, "up")
    verify_undo_redo(snippet, { "world", "gurka", "banan", "hello", })
end

T["multimove down multiline"] = function()
    local snippet = { "hello", "world", "gurka", "banan" }
    local function setup()
        reset_buffer(snippet)

        session.captures = {}
        vim.list_extend(session.captures, {
            { name = "hello",       position = { line_start = 0, line_end = 0 } },
            { name = "world",       position = { line_start = 1, line_end = 1 } },
            { name = "gurka banan", position = { line_start = 2, line_end = 3 } },
        })
    end

    setup()
    actions.move({ 1, 2 }, "down")
    verify_undo_redo(snippet, { "gurka", "banan", "hello", "world", })
    setup()
    actions.move({ 1, 2, 3 }, "down")
    verify_undo_redo(snippet, { "hello", "world", "gurka", "banan", })
    setup()
    actions.move({ 2, 3 }, "down")
    verify_undo_redo(snippet, { "hello", "world", "gurka", "banan", })
end

T["cut"] = function()
    local snippet = { "hello", "world", "gurka", "banan" }
    local function setup()
        reset_buffer(snippet)

        session.captures = {}
        session.cut_snippet = nil
        vim.list_extend(session.captures, {
            { name = "hello world", position = { line_start = 0, line_end = 1 } },
            { name = "gurka",       position = { line_start = 2, line_end = 2 } },
            { name = "banan",       position = { line_start = 3, line_end = 3 } },
        })
    end

    setup()
    actions.cut_captures(1, 1)
    verify_undo_redo(snippet, { "gurka", "banan", })
    eq(session.cut_snippet, { "hello", "world" })
    setup()
    actions.cut_captures(1, 2)
    verify_undo_redo(snippet, { "banan", })
    eq(session.cut_snippet, { "hello", "world", "gurka", })
    setup()
    actions.cut_captures(1, 3)
    verify_undo_redo(snippet, { "" })
    eq(session.cut_snippet, { "hello", "world", "gurka", "banan", })
    setup()
    actions.cut_captures(2, 2)
    verify_undo_redo(snippet, { "hello", "world", "banan", })
    eq(session.cut_snippet, { "gurka", })
    setup()
    actions.cut_captures(2, 3)
    verify_undo_redo(snippet, { "hello", "world", })
    eq(session.cut_snippet, { "gurka", "banan", })
    setup()
    actions.cut_captures(3, 3)
    verify_undo_redo(snippet, { "hello", "world", "gurka", })
    eq(session.cut_snippet, { "banan", })
end

T["empty paste"] = function() --buffers will always have one space. Make sure parser give space capture when empty
    local snippet = { "" }
    local function setup()
        reset_buffer(snippet)

        session.captures = { {
            name = "",
            position = {
                line_start = 0,
                line_end = 0
            }
        } }

        session.cut_snippet = nil
    end

    setup()
    session.cut_snippet = { "hello" }
    actions.paste_above(1)
    verify_undo_redo(snippet, { "hello", "", })

    setup()
    session.cut_snippet = { "hello", "world" }
    actions.paste_above(1)
    verify_undo_redo(snippet, { "hello", "world", "", })

    setup()
    session.cut_snippet = { "hello" }
    actions.paste_below(1)
    verify_undo_redo(snippet, { "", "hello" })

    setup()
    session.cut_snippet = { "hello", "world" }
    actions.paste_below(1)
    verify_undo_redo(snippet, { "", "hello", "world" })
end

T["multiline paste"] = function()
    local snippet = { "hello", "world" }
    local function setup()
        reset_buffer(snippet)

        session.captures = { {
            name = "hello world",
            position = {
                line_start = 0,
                line_end = 1
            }
        } }

        session.cut_snippet = nil
    end

    setup()
    session.cut_snippet = { "1" }
    actions.paste_above(1)
    verify_undo_redo(snippet, { "1", "hello", "world", })

    setup()
    session.cut_snippet = { "1", "2" }
    actions.paste_above(1)
    verify_undo_redo(snippet, { "1", "2", "hello", "world", })

    setup()
    session.cut_snippet = { "1" }
    actions.paste_below(1)
    verify_undo_redo(snippet, { "hello", "world", "1", })

    setup()
    session.cut_snippet = { "1", "2" }
    actions.paste_below(1)
    verify_undo_redo(snippet, { "hello", "world", "1", "2", })
end

T["empty clipboard paste"] = function()
    local snippet = { "hello", "world" }
    local function setup()
        reset_buffer(snippet)

        session.captures = { {
            name = "hello world",
            position = {
                line_start = 0,
                line_end = 1
            }
        } }

        session.cut_snippet = nil
    end

    setup()
    actions.paste_above(1)
    verify_undo_redo(snippet, { "hello", "world", })
    actions.paste_below(1)
    verify_undo_redo(snippet, { "hello", "world", })
end

return T
