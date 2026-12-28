-- plugins/completion.lua
vim.pack.add({
	{ src = "https://github.com/rafamadriz/friendly-snippets" },
	{ src = "https://github.com/saghen/blink.cmp", version = vim.version.range("1.*") },
})

-- No autocmd needed: blink loads its sources as they are used.
-- Window borders follow `winborder` from config/options.lua.
require("blink.cmp").setup({
	-- <C-y> accept, <C-n>/<C-p> select, <C-Space> open menu or docs, <C-e> close
	keymap = { preset = "default" },

	completion = {
		documentation = {
			auto_show = true,
			auto_show_delay_ms = 200,
		},
		menu = {
			draw = {
				-- Use treesitter to highlight the label text for LSP items
				treesitter = { "lsp" },
				columns = {
					{ "kind_icon" },
					{ "label", "label_description", gap = 1 },
					{ "source_name" },
				},
				components = {
					source_name = {
						text = function(ctx)
							local labels = {
								lsp = "LSP",
								path = "Path",
								snippets = "Snip",
								buffer = "Buf",
							}
							return "[" .. (labels[ctx.source_id] or ctx.source_name) .. "]"
						end,
					},
				},
			},
		},
	},

	sources = {
		default = { "lsp", "path", "snippets", "buffer" },
	},

	fuzzy = { implementation = "prefer_rust_with_warning" },

	signature = {
		enabled = true,
	},
})
