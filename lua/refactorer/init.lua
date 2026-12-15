local M = {}

local state = require("refactorer.session")
local keymaps = require("refactorer.keymaps")
local parser = require("refactorer.parser")
local ui = require("refactorer.ui")

function M.setup()
    vim.api.nvim_create_user_command("Refactor", function() M.run() end, {})
    vim.keymap.set("n", "<leader>p", ":Refactor<cr>", {})
    vim.api.nvim_create_user_command("Debug", function() M.debug_lines() end, {})
end

M.setup()

function M.run()
    state.start()
    parser.parse()
    vim.print(state.captures)
    ui.open()
    ui.render()
    keymaps.attach()
end

function M.debug_lines()
    local ns = vim.api.nvim_create_namespace("refactorer.debug")
    vim.api.nvim_set_hl(0, "RefactorerDebug", { fg = "blue" })
    vim.api.nvim_buf_clear_namespace(state.refactor_buf, ns, 0, -1)

    for _, capture in ipairs(state.captures) do
        local pos = capture.position
        vim.api.nvim_buf_set_extmark(state.refactor_buf, ns, pos.line_start, 0, {
            end_row = pos.line_end + 1,
            end_col = 0,
            hl_group = "RefactorerDebug",
        })
    end
end

return M
