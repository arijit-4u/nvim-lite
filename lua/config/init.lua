require("config.options")
require("config.keymaps")
require("config.autocmds")
require('config.lsp')
require("config.statuscolumn")
require("config.dashboard")
require("config.progress")
require("config.diagpopup")

require("config.statusline")
vim.o.statusline = "%!v:lua.require'config.statusline'.render()"

require("config.tabline")
vim.o.showtabline = 2
vim.o.tabline = "%!v:lua.require'config.tabline'.render()"
