local M = {}

local state = require("refactorer.session")
local parser = require("refactorer.parser")


function M.open()
    if not vim.api.nvim_buf_is_valid(state.plugin_buf) then
        state.plugin_buf = vim.api.nvim_create_buf(false, true)
        vim.bo[state.plugin_buf].filetype = state.lang
        vim.bo[state.plugin_buf].modifiable = false
        vim.bo[state.plugin_buf].bufhidden = "wipe"

        vim.api.nvim_buf_attach(state.refactor_buf, false, {
            on_lines = function()
                if not vim.api.nvim_buf_is_valid(state.plugin_buf) then
                    return true
                end
                vim.schedule(function()
                    parser.parse()
                    M.render()
                end)
            end
        })
    end

    if not vim.api.nvim_win_is_valid(state.window) then
        state.window = vim.api.nvim_open_win(state.plugin_buf, true, { split = "right" })
    end
end

function M.render()
    if not state.captures then
        vim.notify("no captures. Try call parse")
        return
    end

    local to_show = {}

    for _, v in ipairs(state.captures) do
        to_show[#to_show + 1] = v.name
    end

    vim.bo[state.plugin_buf].modifiable = true
    vim.api.nvim_buf_set_lines(state.plugin_buf, 0, -1, false, to_show)
    vim.bo[state.plugin_buf].modifiable = false
end

return M
