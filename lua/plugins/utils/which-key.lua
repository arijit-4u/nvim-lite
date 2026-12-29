-- lua/plugins/which-key.lua
vim.pack.add({
	{ src = "https://github.com/folke/which-key.nvim" },
})

local wk = require("which-key")

wk.setup({
	preset = "classic", -- full-width panel at the bottom
	delay = 300,
	icons = { mappings = false, separator = "→" },
})

wk.add({
	{ "<leader>f", group = "find / format" },
	{ "<leader>g", group = "git" },
	{ "<leader>h", group = "git hunk" },
	{ "<leader>s", group = "split" },
	{ "<leader>t", group = "toggle" },
	{ "<leader>l", group = "lint" },
	{ "<leader>u", group = "ui" },
	{ "<leader>x", group = "trouble" },
})
