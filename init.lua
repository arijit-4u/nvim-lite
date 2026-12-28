-- Enable Neovim's built-in Lua bytecode cache for faster startup
if vim.loader then
	vim.loader.enable()
end

-- Some plugins (e.g. nvim-treesitter) require a C compiler; prefer gcc over cl.exe
if vim.fn.executable("gcc") == 1 then
	vim.env.CC = "gcc"
end

-- Set leader keys before loading keymaps or plugins
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Core configuration
require("config")

-- Plugins
require("plugins")
