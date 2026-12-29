-- lsp/tailwindcss.lua
-- Attach only to projects that really use Tailwind

local function uses_tailwind(package_json)
	local ok, pkg = pcall(function()
		return vim.json.decode(table.concat(vim.fn.readfile(package_json), "\n"))
	end)
	if not ok or type(pkg) ~= "table" then
		return false
	end
	for _, field in ipairs({ "dependencies", "devDependencies" }) do
		for name in pairs(type(pkg[field]) == "table" and pkg[field] or {}) do
			-- tailwindcss, or a v4 package such as @tailwindcss/vite
			if name == "tailwindcss" or name:find("^@tailwindcss/") then
				return true
			end
		end
	end
	return false
end

return {
	cmd = { "tailwindcss-language-server", "--stdio" },
	filetypes = {
		"html", "css", "scss", "javascript", "javascriptreact",
		"typescript", "typescriptreact", "vue", "svelte",
	},
	-- The server starts only when on_dir is called
	root_dir = function(bufnr, on_dir)
		local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))

		-- Tailwind v3 and earlier: a config file
		local config = vim.fs.find(function(name)
			return name:match("^tailwind%.config%.[cm]?[jt]s$") ~= nil
		end, { path = dir, upward = true })[1]
		if config then
			return on_dir(vim.fs.dirname(config))
		end

		-- Tailwind v4: listed in this or a parent package.json
		for _, file in ipairs(vim.fs.find("package.json", { path = dir, upward = true, limit = math.huge })) do
			if uses_tailwind(file) then
				return on_dir(vim.fs.dirname(file))
			end
		end
	end,
}
