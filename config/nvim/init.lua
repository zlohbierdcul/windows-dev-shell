-- ~/AppData/Local/nvim/init.lua
-- Einstiegspunkt. Reihenfolge: Leader -> Optionen -> Plugins -> Keymaps -> Autocmds -> Theme

vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("config.options")
require("config.lazy")
require("config.keymaps")
require("config.autocmds")
require("config.theme").load()
