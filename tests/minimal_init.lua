vim.opt.runtimepath:prepend(vim.fn.getcwd())

vim.cmd("packadd! mini.nvim")

require("mini.test").setup()
