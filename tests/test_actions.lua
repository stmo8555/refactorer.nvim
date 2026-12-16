---@type RefactorerAction
local actions

local T = MiniTest.new_set({
    hooks = {
        pre_case = function()
            package.loaded["refactorer.actions"] = nil
            actions = require("refactorer.actions")
            local session = reqire("refactorer.session")
            session.start()
        end,
        pre_case = function ()
            
        end
    },
})

local eq = MiniTest.expect.equality

T["undo insert"] = function()

    vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
        "hello",
        "world",
    })

    actions.insert_space(1)

    eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), {
        "hello",
        "",
        "world",
    })

    vim.api.nvim_buf_delete(buf, { force = true })
end


return T
