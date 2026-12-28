-- plugins/file-explorer.lua
-- Disable built-in netrw
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

vim.pack.add({
	{
		src = "https://github.com/nvim-neo-tree/neo-tree.nvim",
		version = vim.version.range("3"),
	},
	-- dependencies
	"https://github.com/nvim-lua/plenary.nvim",
	"https://github.com/MunifTanjim/nui.nvim",
	-- optional, but recommended
	"https://github.com/nvim-tree/nvim-web-devicons",
})

-- Pencil marker for unsaved, changed and new files
local pencil = "\u{f040}"

require("neo-tree").setup({
	default_component_configs = {
		modified = { symbol = pencil .. " " },
		git_status = {
			symbols = {
				added = pencil,
				modified = pencil,
				untracked = pencil,
				staged = "",
				unstaged = "",
			},
		},
	},
})

vim.keymap.set("n", "<leader>e", "<cmd>Neotree toggle<CR>", { desc = "Toggle file explorer" })
