local M = {}

local state = require("refactorer.session")


-- i dont like that open always creates a new buffer
function M.open()
    state.refactor_buf = vim.api.nvim_get_current_buf()
    state.refactor_win = vim.api.nvim_get_current_win()

    state.plugin_buf = vim.api.nvim_create_buf(false, true)
    vim.bo[state.plugin_buf].modifiable = false

    vim.api.nvim_buf_attach(state.refactor_buf, false, {
        on_lines = function()
            vim.schedule(M.parse)
            vim.schedule(M.render)
        end
    })

    state.window = vim.api.nvim_open_win(state.plugin_buf, true, { split = "right" })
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
