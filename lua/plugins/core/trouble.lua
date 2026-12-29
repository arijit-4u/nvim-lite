-- plugins/core/trouble.lua
vim.pack.add({
	{ src = "https://github.com/folke/trouble.nvim" },
})

require("trouble").setup({})

local function map(lhs, command, desc)
	vim.keymap.set("n", lhs, "<cmd>Trouble " .. command .. "<CR>", { desc = "Trouble: " .. desc })
end

map("<leader>xx", "diagnostics toggle focus=true filter.buf=0", "File diagnostics")
map("<leader>xX", "diagnostics toggle focus=true", "All diagnostics")
map("<leader>xs", "symbols toggle focus=false", "Symbols")
map("<leader>xr", "lsp toggle focus=false win.position=right", "References and definitions")
map("<leader>xl", "loclist toggle", "Location list")
map("<leader>xq", "qflist toggle", "Quickfix list")
