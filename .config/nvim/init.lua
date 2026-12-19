vim.loader.enable()

vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("settings")
require("remote_clipboard").setup()
require("dotfiles_help").setup()
require("pack")
require("lsp")
require("keymaps")
