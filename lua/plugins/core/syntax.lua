-- plugins/syntax.lua
local tsgroup = vim.api.nvim_create_augroup("TreesitterConfig", { clear = true })

vim.api.nvim_create_autocmd("PackChanged", {
	group = tsgroup,
	desc = "Run :TSUpdate when nvim-treesitter is installed or updated",
	callback = function(event)
		local data = event.data
		if data.spec.name == "nvim-treesitter" and (data.kind == "install" or data.kind == "update") then
			if not data.active then
				vim.cmd.packadd("nvim-treesitter")
			end
			vim.cmd("TSUpdate")
		end
	end,
})

vim.pack.add({
	{ src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
})

local treesitter = require("nvim-treesitter")
treesitter.setup({})

-- Pre-install core parsers so your primary languages work immediately
treesitter.install({
	"vim",
	"vimdoc",
	"query",
	"markdown",
	"markdown_inline",
	"lua",
	"html",
	"css",
	"javascript",
	"typescript",
	"tsx",
	"json",
})

-- Keep folds open by default when opening a file
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99

local function enable_treesitter(buf)
	if not pcall(vim.treesitter.start, buf) then
		return
	end

	-- Use Treesitter indentation only where indent rules exist,
	-- so languages such as Vim script keep their built-in indentation
	local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
	if lang and vim.treesitter.query.get(lang, "indents") then
		vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
	end

	-- Enable folding; [0] keeps the settings from carrying over to other files
	for _, win in ipairs(vim.fn.win_findbuf(buf)) do
		vim.wo[win][0].foldmethod = "expr"
		vim.wo[win][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
	end
end

vim.api.nvim_create_autocmd("FileType", {
	group = tsgroup,
	desc = "Auto-install missing parsers and enable Treesitter features",
	callback = function(args)
		local ft = vim.bo[args.buf].filetype
		local lang = vim.treesitter.language.get_lang(ft)
		if not lang then
			return
		end

		-- 1. If the parser is already installed (or bundled with Neovim), enable immediately
		if vim.treesitter.language.add(lang) then
			enable_treesitter(args.buf)
			return
		end

		-- 2. Otherwise, check if nvim-treesitter provides a parser for this language and install it
		local available = treesitter.get_available()
		if vim.list_contains(available, lang) then
			treesitter.install(lang):await(function()
				vim.schedule(function()
					if vim.api.nvim_buf_is_valid(args.buf) then
						enable_treesitter(args.buf)
					end
				end)
			end)
		end
	end,
})

