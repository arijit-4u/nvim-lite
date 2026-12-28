-- config/statuscolumn.lua
-- Gutter: git mark, worst diagnostic, line number
local M = {}

local function git_mark(buf, row)
	for name, ns in pairs(vim.api.nvim_get_namespaces()) do
		if name:find("^gitsigns_signs") then -- unstaged and staged
			local mark = vim.api.nvim_buf_get_extmarks(buf, ns, { row, 0 }, { row, -1 }, { details = true })[1]
			if mark and mark[4].sign_text then
				return "%#" .. mark[4].sign_hl_group .. "#" .. mark[4].sign_text .. "%*"
			end
		end
	end
	return "  "
end

local function diagnostic_mark(buf, row)
	if not vim.diagnostic.is_enabled({ bufnr = buf }) then
		return "  "
	end
	local worst
	for _, d in ipairs(vim.diagnostic.get(buf, { lnum = row })) do
		worst = math.min(worst or d.severity, d.severity)
	end
	if not worst then
		return "  "
	end
	local names = { "Error", "Warn", "Info", "Hint" }
	local signs = vim.diagnostic.config().signs
	local icon = type(signs) == "table" and signs.text[worst] or "?"
	return "%#DiagnosticSign" .. names[worst] .. "#" .. vim.trim(icon) .. " %*"
end

function M.render()
	local win = vim.g.statusline_winid -- the window being drawn, not the focused one
	if not (vim.wo[win].number or vim.wo[win].relativenumber) then
		return "" -- file tree, dashboard, terminals
	end
	if vim.v.virtnum ~= 0 then
		return "%=" -- wrapped and virtual lines stay empty
	end
	local buf, row = vim.api.nvim_win_get_buf(win), vim.v.lnum - 1
	return git_mark(buf, row) .. diagnostic_mark(buf, row) .. "%=%l "
end

vim.o.signcolumn = "no" -- the column above draws the signs itself
vim.o.statuscolumn = "%!v:lua.require'config.statuscolumn'.render()"

return M
