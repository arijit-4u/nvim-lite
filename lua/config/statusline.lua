-- lua/config/statusline.lua
-- Pill-style statusline, no plugins needed (Nerd Font required)

local M = {}

local c = {
  bar    = "#191c24",
  salmon = "#d89079",
  dim    = "#4c566a",
  red    = "#bf616a",
  orange = "#d08770",
  yellow = "#ebcb8b",
  green  = "#a3be8c",
  purple = "#b48ead",
  cyan   = "#88c0d0",
  blue   = "#81a1c1",
}

local modes = {
  n       = { "NORMAL",  "Normal" },
  i       = { "INSERT",  "Insert" },
  v       = { "VISUAL",  "Visual" },
  V       = { "V-LINE",  "Visual" },
  ["\22"] = { "V-BLOCK", "Visual" },
  s       = { "SELECT",  "Visual" },
  c       = { "COMMAND", "Command" },
  R       = { "REPLACE", "Replace" },
  t       = { "TERM",    "Term" },
}

local mode_colors = {
  Normal = c.salmon, Insert = c.green, Visual = c.purple,
  Command = c.yellow, Replace = c.red, Term = c.blue,
}

local function set_highlights()
  local set = vim.api.nvim_set_hl
  set(0, "StatusLine", { fg = c.dim, bg = c.bar })

  -- Each pill needs a body group and a group for its rounded ends
  for name, color in pairs(mode_colors) do
    set(0, "StlPill" .. name, { fg = c.bar, bg = color, bold = true })
    set(0, "StlCap" .. name, { fg = color, bg = c.bar })
  end

  set(0, "StlError", { fg = c.red,    bg = c.bar })
  set(0, "StlWarn",  { fg = c.yellow, bg = c.bar })
  set(0, "StlInfo",  { fg = c.cyan,   bg = c.bar })
  set(0, "StlHint",  { fg = c.green,  bg = c.bar })
end

local function esc(s)
  return (s:gsub("%%", "%%%%"))
end

local function pill(kind, text)
  return "%#StlCap" .. kind .. "#\u{e0b6}"
    .. "%#StlPill" .. kind .. "#" .. text
    .. "%#StlCap" .. kind .. "#\u{e0b4}%#StatusLine#"
end

local function current_mode()
  return modes[vim.fn.mode():sub(1, 1)] or modes.n
end

local function file_component()
  local name = vim.fn.expand("%:.")
  if name == "" then
    name = "[No Name]"
  end
  -- Keep only the parent folder and the file name
  local parts = vim.split(name, "[/\\]", { trimempty = true })
  if #parts > 2 then
    name = parts[#parts - 1] .. "/" .. parts[#parts]
  end

  return "\u{f07c}  %<" .. esc(name) .. (vim.bo.modified and " \u{f040}" or "")
end

local function git_component()
  local branch = vim.b.git_branch or ""
  if branch == "" then
    return ""
  end

  local out = "   \u{f09b}  " .. esc(branch)
  local d = vim.b.git_diff or {}
  local parts = {}
  for _, item in ipairs({ { d.added, "\u{f0fe}" }, { d.changed, "\u{f14b}" }, { d.removed, "\u{f146}" } }) do
    if (item[1] or 0) > 0 then
      table.insert(parts, item[2] .. " " .. item[1])
    end
  end
  if #parts > 0 then
    out = out .. "   " .. table.concat(parts, " ")
  end
  return out
end

local function recording_component()
  local reg = vim.fn.reg_recording()
  return reg == "" and "" or "%#StlError#   \u{f111} @" .. reg .. "%#StatusLine#"
end

local function diagnostics_component()
  local S = vim.diagnostic.severity
  if not vim.diagnostic.is_enabled({ bufnr = 0 }) then
    return ""
  end

  local counts = vim.diagnostic.count(0)
  -- "signs" is just true until lsp.lua has run
  local signs = vim.diagnostic.config().signs
  local icons = type(signs) == "table" and signs.text or {}
  local out = ""
  for _, item in ipairs({
    { S.ERROR, "StlError" },
    { S.WARN,  "StlWarn" },
    { S.INFO,  "StlInfo" },
    { S.HINT,  "StlHint" },
  }) do
    local n = counts[item[1]]
    if n then
      local icon = icons[item[1]] or ""
      out = out .. "%#" .. item[2] .. "#" .. icon .. " " .. n .. " "
    end
  end
  return out .. "%#StatusLine#"
end

local function lsp_component()
  local names = {}
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
    table.insert(names, client.name)
  end
  if #names == 0 then
    return ""
  end
  return "  \u{f085}  " .. esc(table.concat(names, ", "))
end

-- Windows that get a plain label instead of file details
local special = {
  ["neo-tree"] = { icon = "\u{f07b}", label = "File Explorer" },
  diagpopup = { icon = "\u{f03a}", label = "Diagnostics" },
  TelescopePrompt = { icon = "\u{f002}", label = "Search", pill = "FIND" },
}

function M.render()
  local mode = current_mode()
  local view = special[vim.bo.filetype]
  if view then
    return " " .. pill(mode[2], " \u{e62b} " .. (view.pill or mode[1]) .. " ")
      .. "   " .. view.icon .. "  " .. view.label
  end

  return table.concat({
    " ",
    pill(mode[2], " \u{e62b} " .. mode[1] .. " "),
    "   ",
    file_component(),
    git_component(),
    recording_component(),
    "%=",
    diagnostics_component(),
    lsp_component(),
    "   ",
    pill(mode[2], " \u{f05b}  %4l:%-3c  \u{f036}  %3p%% "),
    " ",
  })
end

-- Git info is fetched in the background, never during a redraw
local function update_git()
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].buftype ~= "" or vim.fn.executable("git") == 0 then
    return
  end

  local name = vim.api.nvim_buf_get_name(buf)
  local dir = name ~= "" and vim.fs.dirname(name) or vim.fn.getcwd()
  if vim.fn.isdirectory(dir) == 0 then
    return
  end

  local function git(args, on_done)
    vim.system(vim.list_extend({ "git", "-C", dir }, args), { text = true },
      vim.schedule_wrap(function(out)
        if vim.api.nvim_buf_is_valid(buf) then
          on_done(out.code == 0 and out.stdout or "")
          vim.cmd("redrawstatus!")
        end
      end))
  end

  git({ "branch", "--show-current" }, function(stdout)
    local branch = vim.trim(stdout)
    if branch ~= "" then
      vim.b[buf].git_branch = branch
      return
    end

    -- Detached HEAD has no branch name, so show the short commit hash
    git({ "rev-parse", "--short", "HEAD" }, function(hash)
      vim.b[buf].git_branch = vim.trim(hash)
    end)
  end)

  if name == "" then
    return
  end

  -- Count added, changed and removed lines from the hunk headers
  git({ "diff", "-U0", "--no-color", "--no-ext-diff", "HEAD", "--", name }, function(stdout)
    local added, changed, removed = 0, 0, 0
    for old, new in ("\n" .. stdout):gmatch("\n@@ %-([%d,]+) %+([%d,]+) @@") do
      local o = tonumber(old:match(",(%d+)")) or 1
      local n = tonumber(new:match(",(%d+)")) or 1
      local both = math.min(o, n)
      changed = changed + both
      added = added + n - both
      removed = removed + o - both
    end
    vim.b[buf].git_diff = { added = added, changed = changed, removed = removed }
  end)
end

set_highlights()

local group = vim.api.nvim_create_augroup("MyStatusline", { clear = true })

vim.api.nvim_create_autocmd(
  { "ModeChanged", "DiagnosticChanged", "LspAttach", "LspDetach", "RecordingEnter", "RecordingLeave" },
  { group = group, callback = function() vim.schedule(function() vim.cmd("redrawstatus") end) end }
)

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "FocusGained", "DirChanged" }, {
  group = group,
  callback = update_git,
})

-- Refresh the line counts after staging, discarding or committing
vim.api.nvim_create_autocmd("User", {
  group = group,
  pattern = "GitSignsChanged",
  callback = update_git,
})

vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_highlights })

return M
