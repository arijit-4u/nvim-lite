local cache_dir = vim.fn.stdpath("cache") .. "/lua_ls"

return {
	cmd = {
		"lua-language-server",
		"--logpath=" .. cache_dir .. "/log",
		"--metapath=" .. cache_dir .. "/meta",
	},
	filetypes = { "lua" },
	root_markers = { ".luarc.json", ".luarc.jsonc", ".luacheckrc", ".stylua.toml", "stylua.toml", ".git" },
	settings = {
		Lua = {
			runtime = { version = "LuaJIT" },
			diagnostics = { globals = { "vim" } },
			workspace = {
				library = { vim.env.VIMRUNTIME },
				checkThirdParty = false,
			},
		},
	},
}
