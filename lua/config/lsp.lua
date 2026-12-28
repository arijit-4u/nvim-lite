vim.lsp.enable({
	"lua_ls",
	"html",
	"cssls",
	"tailwindcss",
	"ts_ls",
})

vim.diagnostic.config({
	severity_sort = true,
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = "\u{f057}",
			[vim.diagnostic.severity.WARN] = "\u{f071}",
			[vim.diagnostic.severity.HINT] = "\u{f032a}",
			[vim.diagnostic.severity.INFO] = "\u{f05a}",
		},
	},
})

-- Neovim already maps K, grn, gra, grr, gri, ]d and [d; only these are extra
vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
	callback = function(args)
		vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = args.buf, desc = "LSP: Go to definition" })
	end,
})

vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open diagnostic location list" })
