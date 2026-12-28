-- lua/config/tabline.lua
-- Buffer tabs styled after the screenshots, no extra plugins

local M = {}

local c = {
  bar = "#191c24", active = "#242933", fg = "#d8dee9",
  dim = "#4c566a", red = "#bf616a", yellow = "#ebcb8b",
}

local function set_highlights()
  local set = vim.api.nvim_set_hl
  set(0, "TabLineFill", { fg = c.dim, bg = c.bar })
  set(0, "TblActive", { fg = c.fg, bg = c.active })
  set(0, "TblInactive", { fg = c.dim, bg = c.bar })
  set(0, "TblTree", { fg = c.yellow, bg = c.bar, bold = true })
end

-- Highlight group with a given text color on the tab's background
local function colored(fg, active)
  local group = ("TblIcon%06x%s"):format(fg, active and "A" or "I")
  vim.api.nvim_set_hl(0, group, { fg = fg, bg = active and c.active or c.bar })
  return group
end

local function icon_for(buf, name, active)
  local base = active and "TblActive" or "TblInactive"
  -- "signs" is just true until lsp.lua has run
  local signs = vim.diagnostic.config().signs
  if type(signs) == "table" and vim.diagnostic.is_enabled({ bufnr = buf })
      and #vim.diagnostic.get(buf, { severity = vim.diagnostic.severity.ERROR }) > 0 then
    return signs.text[vim.diagnostic.severity.ERROR], colored(tonumber(c.red:sub(2), 16), active)
  end

  local ok, devicons = pcall(require, "nvim-web-devicons")
  if not ok then
    return "\u{f15b}", base
  end
  local icon, hl = devicons.get_icon(name, vim.fn.fnamemodify(name, ":e"), { default = true })
  local fg = active and vim.api.nvim_get_hl(0, { name = hl, link = false }).fg
  return icon, fg and colored(fg, true) or base
end

local function tree_offset()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].filetype == "neo-tree" and vim.api.nvim_win_get_position(win)[2] == 0 then
      return vim.api.nvim_win_get_width(win) + 1
    end
  end
  return 0
end

local function listed_buffers()
  return vim.tbl_filter(function(buf)
    return vim.bo[buf].buflisted and vim.bo[buf].buftype ~= "quickfix"
  end, vim.api.nvim_list_bufs())
end

-- The window that tabs should act on (never the file tree or a float)
local function editor_window()
  local wins = { vim.api.nvim_get_current_win() }
  vim.list_extend(wins, vim.api.nvim_tabpage_list_wins(0))
  for _, win in ipairs(wins) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.api.nvim_win_get_config(win).relative == "" and vim.bo[buf].buftype == "" then
      return win
    end
  end
end

-- Click handlers have to be reachable as global functions
function _G.TablineSelect(buf)
  local win = editor_window()
  if win then
    vim.api.nvim_set_current_win(win)
    vim.api.nvim_set_current_buf(buf)
  end
end

function _G.TablineClose(buf)
  if vim.bo[buf].modified then
    vim.notify("Save the file before closing it", vim.log.levels.WARN)
    return
  end

  -- Show another buffer first so the split stays open
  local other
  for _, b in ipairs(listed_buffers()) do
    if b ~= buf then
      other = b
      break
    end
  end
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    other = other or vim.api.nvim_create_buf(true, false)
    vim.api.nvim_win_set_buf(win, other)
  end
  pcall(vim.api.nvim_buf_delete, buf, {})
  vim.cmd("redrawtabline")
end

function M.render()
  local offset = tree_offset()
  local out = ""
  if offset > 0 then
    local title = " \u{f0e8}  File Explorer"
    local pad = math.max(offset - vim.fn.strdisplaywidth(title), 0)
    out = "%#TblTree#" .. title .. string.rep(" ", pad)
  end

  local win = editor_window()
  local current = win and vim.api.nvim_win_get_buf(win)
  local tabs, selected = {}, 1

  -- File names that appear more than once need their folder too
  local seen = {}
  for _, buf in ipairs(listed_buffers()) do
    local name = vim.fs.basename(vim.api.nvim_buf_get_name(buf))
    seen[name] = (seen[name] or 0) + 1
  end

  for _, buf in ipairs(listed_buffers()) do
    local path = vim.api.nvim_buf_get_name(buf)
    local name = path == "" and "[No Name]" or vim.fs.basename(path)
    local active = buf == current
    if path ~= "" and seen[name] > 1 then
      name = vim.fs.basename(vim.fs.dirname(path)) .. "/" .. name
    end
    local base = active and "%#TblActive#" or "%#TblInactive#"
    local icon, hl = icon_for(buf, name, active)
    local close = vim.bo[buf].modified and "\u{f040}" or "\u{f00d}"

    table.insert(tabs, {
      width = vim.fn.strdisplaywidth(name) + 12,
      text = base .. "%" .. buf .. "@v:lua.TablineSelect@   "
        .. "%#" .. hl .. "#" .. icon .. base .. "  " .. (name:gsub("%%", "%%%%")) .. "  %X"
        .. "%" .. buf .. "@v:lua.TablineClose@" .. close .. "%X   ",
    })
    if active then
      selected = #tabs
    end
  end

  -- Scroll so the current tab is always on screen
  local room = vim.o.columns - offset
  local first, used = selected, 0
  while first >= 1 and tabs[first] and used + tabs[first].width <= room do
    used = used + tabs[first].width
    first = first - 1
  end
  first = math.min(first + 1, selected)

  used = 0
  for i = first, #tabs do
    used = used + tabs[i].width
    if used > room and i > selected then
      break
    end
    out = out .. tabs[i].text
  end

  return out .. "%#TabLineFill#"
end

set_highlights()

local group = vim.api.nvim_create_augroup("MyTabline", { clear = true })
local redraw = function()
  vim.schedule(function() vim.cmd("redrawtabline") end)
end

vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_highlights })
vim.api.nvim_create_autocmd("DiagnosticChanged", { group = group, callback = redraw })
vim.api.nvim_create_autocmd("OptionSet", {
  group = group,
  pattern = "modified",
  callback = redraw,
})

return M
