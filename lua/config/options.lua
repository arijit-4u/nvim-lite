-- options.lua
local opt = vim.opt

-- Line numbers & visual guides
opt.number = true -- absolute line numbers
opt.relativenumber = true -- relative line numbers
-- signcolumn and statuscolumn are set in config/statuscolumn.lua
-- opt.cursorline = true -- highlight the current line
opt.showmatch = true -- highlight matching brackets
opt.scrolloff = 8 -- keep 8 lines visible above/below cursor
opt.sidescrolloff = 8 -- keep 8 columns visible left/right of cursor

-- Tabs & indentation
opt.expandtab = true -- expand tabs to spaces
opt.tabstop = 2 -- 1 tab = 2 spaces
opt.softtabstop = 2 -- soft tabstop width
opt.shiftwidth = 2 -- auto-indent width
opt.smartindent = true -- smart auto-indenting on new lines

-- Search behavior
opt.ignorecase = true -- case-insensitive search by default
opt.smartcase = true -- case-sensitive when uppercase letters are used

-- Splits & floating windows
opt.splitbelow = true -- horizontal splits open below
opt.splitright = true -- vertical splits open to the right
opt.winborder = "rounded" -- rounded border for floating windows

-- UI & responsiveness
opt.laststatus = 3 -- one global statusline
opt.showmode = false -- hide -- INSERT -- (shown by statusline)
opt.termguicolors = true -- 24-bit RGB colors
opt.updatetime = 250 -- faster CursorHold & swap write
opt.timeoutlen = 500 -- faster mapped sequence completion

-- Editing, undo & clipboard
opt.undofile = true -- persist undo history across sessions
opt.completeopt = "menuone,noinsert,noselect"
opt.mouse = "a" -- enable mouse support
opt.clipboard:append("unnamedplus") -- sync with system clipboard
