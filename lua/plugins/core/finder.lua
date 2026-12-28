-- core/finder.lua
vim.pack.add({
	{ src = "https://github.com/nvim-lua/plenary.nvim" }, -- required by telescope
	{ src = "https://github.com/nvim-telescope/telescope.nvim" },
	{ src = "https://github.com/nvim-telescope/telescope-ui-select.nvim" },
})

local telescope = require("telescope")
local builtin = require("telescope.builtin")

telescope.setup({
	defaults = {
		-- Prompt on top, best match first
		sorting_strategy = "ascending",
		layout_config = { prompt_position = "top" },
		file_ignore_patterns = { "%.git[/\\]", "node_modules[/\\]" },
	},
	pickers = {
		find_files = { hidden = true }, -- include dotfiles
	},
	extensions = {
		["ui-select"] = { require("telescope.themes").get_dropdown() },
	},
})

-- Use telescope for vim.ui.select (e.g. LSP code actions via `gra`)
telescope.load_extension("ui-select")

local function map(lhs, rhs, desc)
	vim.keymap.set("n", lhs, rhs, { desc = "Find: " .. desc })
end

-- Core file & text search
map("<leader>ff", builtin.find_files, "Files")
map("<leader>fg", builtin.live_grep, "Live grep (project)")
map("<leader>/", builtin.current_buffer_fuzzy_find, "Grep current buffer")
map("<leader>fb", builtin.buffers, "Open buffers")
map("<leader>fr", builtin.resume, "Resume last search")

-- Neovim & LSP helpers
map("<leader>fh", builtin.help_tags, "Help tags")
map("<leader>fk", builtin.keymaps, "Keymaps")
map("<leader>fd", builtin.diagnostics, "Workspace diagnostics")
map("<leader>fs", builtin.lsp_document_symbols, "Document symbols")
