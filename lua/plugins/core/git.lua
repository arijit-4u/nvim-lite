-- lua/plugins/git.lua
vim.pack.add({
	{ src = "https://github.com/lewis6991/gitsigns.nvim" },
})

local gitsigns = require("gitsigns")
local builtin = require("telescope.builtin")

gitsigns.setup({
	on_attach = function(buf)
		local function map(mode, lhs, rhs, desc)
			vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = "Git: " .. desc })
		end

		-- Jump between changes (keeps the built-in ]c / [c in diff mode)
		for lhs, dir in pairs({ ["]c"] = "next", ["[c"] = "prev" }) do
			map("n", lhs, function()
				if vim.wo.diff then
					vim.cmd.normal({ lhs, bang = true })
				else
					gitsigns.nav_hunk(dir)
				end
			end, dir .. " change")
		end

		-- A hunk is one block of changed lines
		map("n", "<leader>hs", gitsigns.stage_hunk, "Stage / unstage hunk")
		map("n", "<leader>hr", gitsigns.reset_hunk, "Discard hunk")
		map("v", "<leader>hs", function()
			gitsigns.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
		end, "Stage selection")
		map("v", "<leader>hr", function()
			gitsigns.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
		end, "Discard selection")
		map("n", "<leader>hS", gitsigns.stage_buffer, "Stage file")
		map("n", "<leader>hp", gitsigns.preview_hunk, "Preview hunk")
		map("n", "<leader>hb", function()
			gitsigns.blame_line({ full = true })
		end, "Blame line")
		map("n", "<leader>hd", gitsigns.diffthis, "Diff file")
		map("n", "<leader>tb", gitsigns.toggle_current_line_blame, "Toggle inline blame")
	end,
})

-- Repository-wide actions
local function map(lhs, rhs, desc)
	vim.keymap.set("n", lhs, rhs, { desc = "Git: " .. desc })
end
map("<leader>gs", builtin.git_status, "Status")
map("<leader>gc", builtin.git_commits, "Commits")
map("<leader>gf", builtin.git_bcommits, "File history")
map("<leader>gb", builtin.git_branches, "Branches")

-- lazygit handles commit, push and pull, if it is installed
if vim.fn.executable("lazygit") == 1 then
	map("<leader>gg", function()
		vim.cmd("tabnew")
		vim.fn.jobstart({ "lazygit" }, {
			term = true,
			on_exit = function()
				vim.cmd("bwipeout!")
				vim.cmd("checktime")
			end,
		})
		vim.cmd("startinsert")
	end, "Open lazygit")
end
