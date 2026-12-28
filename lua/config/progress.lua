-- lua/config/progress.lua
-- LSP progress in the bottom-right corner, one line per task

local M = {}
local ns = vim.api.nvim_create_namespace("LspProgressView")
local frames = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
local tasks, order, wins = {}, {}, {}
local frame = 1
local timer = assert(vim.uv.new_timer())
local running = false

local function set_highlights()
	local set = vim.api.nvim_set_hl
	set(0, "ProgressText", { fg = "#6c7486" })
	set(0, "ProgressClient", { fg = "#ebcb8b", bold = true })
	set(0, "ProgressBar", { fg = "#d8dee9", bg = "#3b4252" })
	set(0, "ProgressBarDone", { fg = "#191c24", bg = "#8fb08c" })
end

local function close_from(i)
	for j = #wins, i, -1 do
		if vim.api.nvim_win_is_valid(wins[j].win) then
			vim.api.nvim_win_close(wins[j].win, true)
		end
		pcall(vim.api.nvim_buf_delete, wins[j].buf, { force = true })
		wins[j] = nil
	end
end

-- Build one line as { text, highlight } chunks
local function chunks(task)
	if task.done then
		return { { "✔  " .. task.title .. " ", "ProgressText" }, { task.client .. " ", "ProgressClient" } }
	end

	local out = {}
	if task.pct then
		-- The message sits on a bar that fills up with the percentage
		local msg = vim.fn.strcharpart(task.message or "", 0, 24)
		local text = string.rep(" ", 24 - vim.fn.strdisplaywidth(msg)) .. msg
		local filled = math.floor(vim.fn.strchars(text) * math.min(task.pct, 100) / 100)
		table.insert(out, { vim.fn.strcharpart(text, 0, filled), "ProgressBarDone" })
		table.insert(out, { vim.fn.strcharpart(text, filled), "ProgressBar" })
		table.insert(out, { (" (%d%%)"):format(task.pct), "ProgressText" })
	elseif task.message then
		table.insert(out, { vim.fn.strcharpart(task.message, 0, 40), "ProgressText" })
	end
	table.insert(out, { " " .. frames[frame] .. " " .. task.title .. " ", "ProgressText" })
	table.insert(out, { task.client .. " ", "ProgressClient" })
	return out
end

local function render()
	local bottom = vim.o.lines - vim.o.cmdheight - (vim.o.laststatus > 0 and 1 or 0)
	local shown = 0

	-- Newest task sits lowest
	for i = #order, 1, -1 do
		if shown >= math.min(10, bottom - 2) then
			break
		end
		local parts = chunks(tasks[order[i]])
		local line = ""
		for _, p in ipairs(parts) do
			line = line .. p[1]
		end
		local width = math.max(1, math.min(vim.fn.strdisplaywidth(line), vim.o.columns))

		shown = shown + 1
		local view = wins[shown]
		local config = {
			relative = "editor",
			anchor = "SE",
			row = bottom - shown + 1,
			col = vim.o.columns,
			width = width,
			height = 1,
			style = "minimal",
			border = "none",
			focusable = false,
			zindex = 45,
		}
		if view and vim.api.nvim_win_is_valid(view.win) then
			vim.api.nvim_win_set_config(view.win, config)
		else
			local buf = vim.api.nvim_create_buf(false, true)
			config.noautocmd = true
			view = { buf = buf, win = vim.api.nvim_open_win(buf, false, config) }
			vim.wo[view.win].winhighlight = "NormalFloat:Normal"
			wins[shown] = view
		end

		vim.api.nvim_buf_set_lines(view.buf, 0, -1, false, { line })
		local col = 0
		for _, p in ipairs(parts) do
			vim.api.nvim_buf_set_extmark(view.buf, ns, 0, col, { end_col = col + #p[1], hl_group = p[2] })
			col = col + #p[1]
		end
	end
	close_from(shown + 1)
end

local function remove(key)
	tasks[key] = nil
	for i, k in ipairs(order) do
		if k == key then
			table.remove(order, i)
			break
		end
	end
end

-- Drop tasks whose server stopped without reporting "end"
local function prune()
	for i = #order, 1, -1 do
		local client = vim.lsp.get_client_by_id(tasks[order[i]].id)
		if not client or client:is_stopped() then
			remove(order[i])
		end
	end
end

-- Animate only while there is something to show
local function animate()
	if running then
		return
	end
	running = true
	timer:start(
		0,
		100,
		vim.schedule_wrap(function()
			frame = frame % #frames + 1
			prune()
			pcall(render) -- windows can't be changed at some moments, so retry next tick
			if #order == 0 and #wins == 0 then
				timer:stop()
				running = false
			end
		end)
	)
end

set_highlights()
local group = vim.api.nvim_create_augroup("LspProgressView", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_highlights })

vim.api.nvim_create_autocmd("LspProgress", {
	group = group,
	callback = function(args)
		local id, params = args.data.client_id, args.data.params
		local value = params.value
		if type(value) ~= "table" then
			return
		end

		local key = id .. ":" .. tostring(params.token)
		local task = tasks[key]
		-- A "begin" always starts fresh, so an older removal timer can't hit it
		if not task or value.kind == "begin" then
			if not task then
				table.insert(order, key)
			end
			local client = vim.lsp.get_client_by_id(id)
			task = { id = id, client = client and client.name or "lsp", title = "" }
			tasks[key] = task
		end

		task.title = value.title or task.title
		task.message = (value.message or task.message or ""):gsub("%s+", " ")
		task.pct = value.percentage or task.pct
		task.done = value.kind == "end"

		if task.done then
			vim.defer_fn(function()
				if tasks[key] == task then
					remove(key)
					animate()
				end
			end, 3000)
		end
		animate()
	end,
})

return M
