---@type RefactorerChanges
local changes

local T = MiniTest.new_set({
    hooks = {
        pre_case = function()
            package.loaded["refactorer.changes"] = nil
            changes = require("refactorer.changes")
        end,
    },
})
local eq = MiniTest.expect.equality

T["undo insert"] = function()
    local buf = vim.api.nvim_create_buf(false, true)

    vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
        "hello",
        "world",
    })

    changes.add_undo({}, 1, 1)
    changes.undo(buf)

    eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), {
        "hello",
    })

    vim.api.nvim_buf_delete(buf, { force = true })
end

T["redo insert"] = function()
    local buf = vim.api.nvim_create_buf(false, true)

    vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
        "hello",
        "world",
    })

    changes.add_undo({}, 1, 1)
    changes.undo(buf)
    changes.redo(buf)

    eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), {
        "hello",
        "world"
    })

    vim.api.nvim_buf_delete(buf, { force = true })
end

T["clear redo after new undo"] = function()
    local buf = vim.api.nvim_create_buf(false, true)

    vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
        "hello",
        "world",
    })

    changes.add_undo({}, 0, 1)
    changes.undo(buf)
    changes.add_undo({ "gurka" }, 0, 1)
    changes.redo(buf)

    eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), {
        "world",
    })

    vim.api.nvim_buf_delete(buf, { force = true })
end


T["different lengths"] = function()
    local buf = vim.api.nvim_create_buf(false, true)
    local orig_snippet = {
        "1",
        "2",
        "3",
        "4",
        "5",
    }
    local new_snippet = {
        "a",
        "b",
    }

    vim.api.nvim_buf_set_lines(buf, 0, -1, false, new_snippet)

    changes.add_undo(orig_snippet, 0, #new_snippet)
    changes.undo(buf)
    eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), orig_snippet)
    changes.redo(buf)
    eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), new_snippet)

    vim.api.nvim_buf_delete(buf, { force = true })
end

T["Multiple undos and redos"] = function()
    local buf = vim.api.nvim_create_buf(false, true)
    local expected_snippet = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", }

    vim.api.nvim_buf_set_lines(buf, 0, -1, false, {})


    for i = 1, 10, 1 do
        local replace_lines = 0
        if (i == 10) then
            replace_lines = 1 -- buffers always have one space therefore we replace the first line
        end
        changes.add_undo({ tostring(i) }, 0, replace_lines)
    end

    eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), { "" })

    for _ = 1, 10, 1 do
        changes.undo(buf)
    end
    eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), expected_snippet)

    for _ = 1, 10, 1 do
        changes.redo(buf)
    end

    eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), { "" })

    vim.api.nvim_buf_delete(buf, { force = true })
end

T["No history no change"] = function()
    local buf = vim.api.nvim_create_buf(false, true)

    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "gurka" })
    eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), { "gurka" })

    changes.undo(buf)
    eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), { "gurka" })

    changes.redo(buf)
    eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), { "gurka" })

    vim.api.nvim_buf_delete(buf, { force = true })
end

return T
