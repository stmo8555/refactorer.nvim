local M = {}


local state = require("refactorer.session")
local actions = require("refactorer.actions")

---@return integer -- The capture index
local function current_index()
    return vim.api.nvim_win_get_cursor(state.overview_window)[1]
end


---@param step integer -- negative numbers to go up and positive to go down and 0 is no op.
---Clamps to 1 or row_count
local function move_cursor(step)
    local rowcol = vim.api.nvim_win_get_cursor(state.overview_window)
    if step < 0 then
        rowcol[1] = math.max(rowcol[1] + step, 1)
    elseif step > 0 then
        rowcol[1] = math.min(rowcol[1] + step, vim.api.nvim_buf_line_count(state.overview_buf))
    else
        return
    end
    vim.api.nvim_win_set_cursor(state.overview_window, rowcol)
end

---@param direction "up"|"down"
local function move_many(direction)
    local first = vim.fn.line("v")
    local last = vim.fn.line(".")

    if first > last then
        first, last = last, first
    end

    local step = direction == "up" and -1 or 1

    if first + step < 1 or last + step > #state.captures then
        return
    end

    actions.move({ first, last }, direction)

    move_cursor(step)
    vim.cmd("normal! o")
    move_cursor(step)
    vim.cmd("normal! o")
end

local function set_move_keymaps()
    vim.keymap.set("n", "<A-j>", function()
        actions.move({ current_index() }, "down")
        move_cursor(1)
    end, { buffer = state.overview_buf })
    vim.keymap.set("n", "<A-k>", function()
        actions.move({ current_index() }, "up")
        move_cursor(-1)
    end, { buffer = state.overview_buf })
    vim.keymap.set("v", "<A-j>", function()
        move_many("down")
    end, { buffer = state.overview_buf })
    vim.keymap.set("v", "<A-k>", function()
        move_many("up")
    end, { buffer = state.overview_buf })
end

local function set_cut_keymaps()
    vim.keymap.set({ "n", "v", "x" }, "d", function()
        vim.go.operatorfunc = "v:lua.RefactorerCutOperator"
        return "g@"
    end, { buffer = state.overview_buf, expr = true, desc = "Cut snippets by motion" })
    vim.keymap.set("n", "dd", function()
        local first = current_index()
        local last = math.min(first + vim.v.count1 - 1, #state.captures)
        actions.cut_captures(first, last)
    end, { buffer = state.overview_buf, desc = "Cut snippets" })
end

local function set_insert_keymaps()
    vim.keymap.set("n", "p", function()
        actions.paste_below(current_index())
        move_cursor(1)
    end, { buffer = state.overview_buf })
    vim.keymap.set("n", "P", function()
        actions.paste_above(current_index())
        move_cursor(-1)
    end, { buffer = state.overview_buf })
    vim.keymap.set("n", "o", function()
        actions.insert_space_below(current_index())
        move_cursor(0)
    end, { buffer = state.overview_buf })
    vim.keymap.set("n", "O", function()
        actions.insert_space_above(current_index())
        move_cursor(1)
    end, { buffer = state.overview_buf })
end

function M.attach()
    if not state.overview_buf or not vim.api.nvim_buf_is_valid(state.overview_buf) then
        vim.notify("Cannot attach keymaps before plugin buffer is created")
        return
    end
    set_move_keymaps()
    vim.api.nvim_win_get_cursor(state.overview_window)
    set_cut_keymaps()
    set_insert_keymaps()

    vim.keymap.set("n", "f", actions.focus_snippet, { buffer = state.overview_buf, desc = "Focus snippet" })
    vim.keymap.set("n", "<CR>", actions.go_to_snippet, { buffer = state.overview_buf, desc = "Go to snippet" })

    vim.keymap.set("n", "u", function() actions.undo() end, { buffer = state.overview_buf })
    vim.keymap.set("n", "<c-r>", function() actions.redo() end, { buffer = state.overview_buf })
end

return M
