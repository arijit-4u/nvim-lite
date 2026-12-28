-- config/diagpopup.lua
-- <leader>d: this file's diagnostics as a small tree. Enter jumps, q closes
local ns = vim.api.nvim_create_namespace("DiagPopup")
local groups = { "DiagnosticError", "DiagnosticWarn", "DiagnosticInfo", "DiagnosticHint" }

local function open()
	local source_win = vim.api.nvim_get_current_win()
	local source_buf = vim.api.nvim_get_current_buf()
	local list = vim.diagnostic.is_enabled({ bufnr = source_buf }) and vim.diagnostic.get(source_buf) or {}
	if #list == 0 then
		vim.notify("No diagnostics in this file")
		return
	end
	table.sort(list, function(a, b)
		if a.lnum ~= b.lnum then
			return a.lnum < b.lnum
		end
		return a.severity < b.severity
	end)

	local signs = vim.diagnostic.config().signs
	local icons = type(signs) == "table" and signs.text or {}
	local name = vim.fs.basename(vim.api.nvim_buf_get_name(source_buf))
	local lines, marks = { "\u{f146} " .. (name ~= "" and name or "[No Name]") }, {}

	-- Each row is built from { text, highlight } chunks
	for i, d in ipairs(list) do
		local parts = {
			{ i == #list and "└── " or "├── ", "Comment" },
			{ (icons[d.severity] or "-") .. " " .. d.message:gsub("%s+", " "), groups[d.severity] },
			{ (" %d:%d %s"):format(d.lnum + 1, d.col + 1, d.source or ""), "Comment" },
		}
		local text = ""
		for _, p in ipairs(parts) do
			table.insert(marks, { i, #text, #text + #p[1], p[2] })
			text = text .. p[1]
		end
		table.insert(lines, text)
	end

	local buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	for _, m in ipairs(marks) do
		vim.api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] })
	end
	vim.bo[buf].modifiable = false
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].filetype = "diagpopup"

	local width = 20
	for _, line in ipairs(lines) do
		width = math.max(width, vim.fn.strdisplaywidth(line) + 1)
	end
	local height = math.min(#lines, 12)
	-- Above the cursor when there is room, otherwise below it
	local above = vim.fn.winline() > height + 2

	vim.api.nvim_set_hl(0, "DiagPopup", { bg = "#1c1f28" })
	local win = vim.api.nvim_open_win(buf, true, {
		relative = "cursor",
		anchor = above and "SW" or "NW",
		row = above and 0 or 1,
		col = 0,
		width = math.min(width, vim.o.columns - 4),
		height = height,
		style = "minimal",
		border = "solid",
	})
	vim.wo[win].winhighlight = "NormalFloat:DiagPopup,FloatBorder:DiagPopup"
	vim.wo[win].cursorline = true
	vim.wo[win].wrap = false
	vim.api.nvim_win_set_cursor(win, { 2, 0 })

	local function close()
		if vim.api.nvim_win_is_valid(win) then
			vim.api.nvim_win_close(win, true)
		end
	end

	local function map(key, fn)
		vim.keymap.set("n", key, fn, { buffer = buf, nowait = true })
	end
	map("q", close)
	map("<Esc>", close)
	map("<CR>", function()
		local d = list[vim.api.nvim_win_get_cursor(win)[1] - 1]
		if not d then
			return
		end
		close()
		vim.api.nvim_set_current_win(source_win)
		-- The file may have changed since the list was made
		pcall(vim.api.nvim_win_set_cursor, source_win, { d.lnum + 1, d.col })
	end)

	vim.api.nvim_create_autocmd("WinLeave", { buffer = buf, once = true, callback = vim.schedule_wrap(close) })
end

vim.keymap.set("n", "<leader>d", open, { desc = "Diagnostics in this file" })
