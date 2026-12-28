vim.pack.add({
	{ src = "https://github.com/mfussenegger/nvim-lint" },
})

local lint = require("lint")

lint.linters_by_ft = {
	css = { "stylelint" },
	scss = { "stylelint" },
	javascript = { "eslint" },
	javascriptreact = { "eslint" },
	typescript = { "eslint" },
	typescriptreact = { "eslint" },
}

-- Run only the linters that are installed, so a missing tool never raises an error
local function is_installed(name)
	local linter = lint.linters[name]
	if type(linter) == "function" then
		linter = linter()
	end
	local cmd = type(linter.cmd) == "function" and linter.cmd() or linter.cmd
	return vim.fn.executable(cmd) == 1
end

local function run_linters()
	local names = vim.tbl_filter(is_installed, lint.linters_by_ft[vim.bo.filetype] or {})
	if #names > 0 then
		lint.try_lint(names, { cwd = vim.fs.root(0, "package.json") })
	end
end

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
	group = vim.api.nvim_create_augroup("LintingConfig", { clear = true }),
	desc = "Lint the current buffer",
	callback = run_linters,
})

vim.keymap.set("n", "<leader>ln", run_linters, { desc = "Lint current buffer" })
