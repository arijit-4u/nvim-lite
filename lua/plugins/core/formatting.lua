vim.pack.add({
	{ src = "https://github.com/stevearc/conform.nvim" },
})

-- 1. Formatting
local conform = require("conform")
local prettier = { "prettierd", "prettier", stop_after_first = true }

local formatters_by_ft = { lua = { "stylua" } }
for _, ft in ipairs({
	"html",
	"css",
	"scss",
	"javascript",
	"javascriptreact",
	"typescript",
	"typescriptreact",
	"json",
	"jsonc",
	"markdown",
}) do
	formatters_by_ft[ft] = prettier
end

conform.setup({
	formatters_by_ft = formatters_by_ft,
	default_format_opts = { lsp_format = "fallback" },
	format_on_save = function(buf)
		if vim.g.disable_autoformat or vim.b[buf].disable_autoformat then
			return
		end
		return { timeout_ms = 1000 }
	end,
})

-- Let `gq` use conform for range/motion formatting
vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"

vim.keymap.set({ "n", "v" }, "<leader>fm", function()
	conform.format({ async = true })
end, { desc = "Format buffer or range" })

vim.keymap.set("n", "<leader>tf", function()
	vim.g.disable_autoformat = not vim.g.disable_autoformat
	vim.notify("Format on save: " .. (vim.g.disable_autoformat and "off" or "on"))
end, { desc = "Toggle format on save" })
