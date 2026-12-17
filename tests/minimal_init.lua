vim.opt.runtimepath:prepend(vim.fn.getcwd())

vim.cmd("packadd! mini.nvim")

require("mini.test").setup()

local notify = vim.notify
vim.notify = function(message, level, opts)
    if (level or vim.log.levels.INFO) >= vim.log.levels.WARN then
        return notify(message, level, opts)
    end
end
