local T = MiniTest.new_set({
    hooks = {
        pre_case = function()
        end,
        post_case = function()
        end
    },
})

local no_eq = MiniTest.expect.no_equality
T["unique state"] = function()
    local state1 = require("refactorer.session").new()
    local state2 = require("refactorer.session").new()
    state1.captures = { name = "123", position = { line_start = 1, line_end = 2 } }
    state1.cut_snippet = { "cut" }
    state1.overview_buf = 1
    state1.overview_window = 2
    state1.refactor_win = 3
    state1.refactor_buf = 4
    state1.lang = "python"
    state1.changes.add_undo({ "asdf2" }, 1, 2)

    no_eq(state1, state2, { fail_reason = "states are not unique" })
end

return T
