local M = {}


local state = require("refactorer.session")
local actions = require("refactorer.actions")

local function set_move_keymaps()
    vim.keymap.set("n", "<A-j>", function() actions.move("down") end, { buffer = state.overview_buf })
    vim.keymap.set("n", "<A-k>", function() actions.move("up") end, { buffer = state.overview_buf })
    vim.keymap.set("v", "<A-j>", function() actions.move_many("down") end, { buffer = state.overview_buf })
    vim.keymap.set("v", "<A-k>", function() actions.move_many("up") end, { buffer = state.overview_buf })
end

local function set_cut_keymaps()
    vim.keymap.set({ "n", "v", "x" }, "d", function()
        vim.go.operatorfunc = "v:lua.RefactorerCutOperator"
        return "g@"
    end, { buffer = state.overview_buf, expr = true, desc = "Cut snippets by motion" })
    vim.keymap.set("n", "dd", function()
        local first = vim.api.nvim_win_get_cursor(0)[1]
        local last = math.min(first + vim.v.count1 - 1, #state.captures)
        actions.cut_captures(first, last)
    end, { buffer = state.overview_buf, desc = "Cut snippets" })
end

local function set_insert_keymaps()
    vim.keymap.set("n", "p", function() actions.insert_below() end, { buffer = state.overview_buf })
    vim.keymap.set("n", "P", actions.insert_above, { buffer = state.overview_buf })
    vim.keymap.set("n", "o", function()
        local capture = state.captures[vim.api.nvim_win_get_cursor(state.overview_window)[1]]
        actions.insert_space(capture.position.line_end + 1)
    end, { buffer = state.overview_buf })
    vim.keymap.set("n", "O", function()
        local capture = state.captures[vim.api.nvim_win_get_cursor(state.overview_window)[1]]
        actions.insert_space(capture.position.line_start)
    end, { buffer = state.overview_buf })
end

function M.attach()
    if not state.overview_buf or not vim.api.nvim_buf_is_valid(state.overview_buf) then
        vim.notify("Cannot attach keymaps before plugin buffer is created")
        return
    end
    set_move_keymaps()
    set_cut_keymaps()
    set_insert_keymaps()

    vim.keymap.set("n", "f", actions.focus_snippet, { buffer = state.overview_buf, desc = "Focus snippet" })
    vim.keymap.set("n", "<CR>", actions.go_to_snippet, { buffer = state.overview_buf, desc = "Go to snippet" })

    vim.keymap.set("n", "u", function() actions.undo() end, { buffer = state.overview_buf })
    vim.keymap.set("n", "<c-r>", function() actions.redo() end, { buffer = state.overview_buf })
end

return M
