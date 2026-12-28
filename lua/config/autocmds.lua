-- autocmds.lua
local augroup = vim.api.nvim_create_augroup("UserConfig", { clear = true })

-- Highlight yanked text
vim.api.nvim_create_autocmd("TextYankPost", {
	group = augroup,
	desc = "Highlight text on yank",
	callback = function()
		vim.hl.hl_op()
	end,
})

-- Return to last cursor position (excluding diffs and git commit messages)
vim.api.nvim_create_autocmd("BufReadPost", {
	group = augroup,
	desc = "Restore last cursor position",
	callback = function(args)
		local exclude = { "gitcommit", "gitrebase" }
		if vim.o.diff or vim.list_contains(exclude, vim.bo[args.buf].filetype) then
			return
		end

		local last_pos = vim.api.nvim_buf_get_mark(args.buf, '"')
		local last_line = vim.api.nvim_buf_line_count(args.buf)

		if last_pos[1] >= 1 and last_pos[1] <= last_line then
			pcall(vim.api.nvim_win_set_cursor, 0, last_pos)
		end
	end,
})

-- Wrap, linebreak, and spellcheck on prose and git commit files
vim.api.nvim_create_autocmd("FileType", {
	group = augroup,
	desc = "Enable wrap and spellcheck for prose filetypes",
	pattern = { "markdown", "text", "gitcommit" },
	callback = function()
		vim.opt_local.wrap = true
		vim.opt_local.linebreak = true
		vim.opt_local.spell = true
	end,
})
