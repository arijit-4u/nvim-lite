-- lua/config/dashboard.lua
-- Start screen: weekday banner, clock, shortcuts, recent projects and files

local M = {}
local ns = vim.api.nvim_create_namespace("Dashboard")

-- 5-row block letters for the weekday names
local font = {
  A = { " #### ", "##  ##", "######", "##  ##", "##  ##" },
  D = { "##### ", "##  ##", "##  ##", "##  ##", "##### " },
  E = { "######", "##    ", "##### ", "##    ", "######" },
  F = { "######", "##    ", "##### ", "##    ", "##    " },
  H = { "##  ##", "##  ##", "######", "##  ##", "##  ##" },
  I = { "######", "  ##  ", "  ##  ", "  ##  ", "######" },
  M = { "##   ##", "### ###", "## # ##", "##   ##", "##   ##" },
  N = { "##  ##", "### ##", "######", "## ###", "##  ##" },
  O = { " #### ", "##  ##", "##  ##", "##  ##", " #### " },
  R = { "##### ", "##  ##", "##### ", "## ## ", "##  ##" },
  S = { " #####", "##    ", " #### ", "    ##", "##### " },
  T = { "######", "  ##  ", "  ##  ", "  ##  ", "  ##  " },
  U = { "##  ##", "##  ##", "##  ##", "##  ##", " #### " },
  W = { "##   ##", "##   ##", "## # ##", "### ###", "##   ##" },
  Y = { "##  ##", "##  ##", " #### ", "  ##  ", "  ##  " },
}

local tips = {
  "Small steps still ship.",
  "Read the error message twice.",
  "Save often, commit often.",
  "<leader>fk lists every keymap.",
}

local days = { "SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY" }

-- Draw the word with a double-line drop shadow
local function banner(word)
  local rows = { "", "", "", "", "" }
  for letter in word:gmatch(".") do
    for r = 1, 5 do
      rows[r] = rows[r] .. font[letter][r] .. " "
    end
  end

  local function on(r, col)
    return rows[r] ~= nil and rows[r]:sub(col, col) == "#" and col > 0
  end

  local out = {}
  for r = 1, 6 do
    local line = ""
    for col = 1, #rows[1] + 1 do
      local left, up = col > 1 and on(r, col - 1), on(r - 1, col)
      local ch = " "
      if on(r, col) then
        ch = "█"
      elseif left and up then
        ch = "╔"
      elseif left then
        ch = "║"
      elseif up then
        ch = "═"
      elseif col > 1 and on(r - 1, col - 1) then
        ch = "╝"
      end
      line = line .. ch
    end
    out[r] = line
  end
  return out
end

local function set_highlights()
  local colors = {
    DashBanner = "#ebcb8b", DashButton = "#a3be8c", DashQuit = "#bf616a",
    DashHeading = "#d08770", DashProject = "#b48ead", DashFile = "#81a1c1",
    DashDim = "#4c566a", DashText = "#d8dee9", DashTip = "#8fbcbb",
  }
  for name, fg in pairs(colors) do
    vim.api.nvim_set_hl(0, name, { fg = fg })
  end
end

local function recent()
  local files, projects, seen = {}, {}, {}
  for _, path in ipairs(vim.v.oldfiles) do
    if vim.fn.filereadable(path) == 1 and not path:find("COMMIT_EDITMSG", 1, true) then
      if #files < 5 then
        table.insert(files, path)
      end
      local root = vim.fs.root(path, ".git")
      if root and not seen[root] and #projects < 5 then
        seen[root] = true
        table.insert(projects, root)
      end
    end
    if #files == 5 and #projects == 5 then
      break
    end
  end
  return projects, files
end

local function open_project(dir)
  vim.cmd.cd(vim.fn.fnameescape(dir))
  require("telescope.builtin").find_files()
end

local function open_file(path)
  vim.cmd.edit(vim.fn.fnameescape(path))
end

local function draw(buf, win, projects, files, tip, count)
  local width = vim.api.nvim_win_get_width(win)
  local block = math.min(84, width - 4)
  local margin = math.max(math.floor((width - block) / 2), 0)
  local lines, marks, actions = {}, {}, {}

  -- A line is a list of { text, highlight } chunks
  local function add(chunks, centered)
    local text = ""
    for _, chunk in ipairs(chunks) do
      text = text .. chunk[1]
    end
    local pad = centered and math.max(math.floor((width - vim.fn.strdisplaywidth(text)) / 2), 0) or margin
    local col = pad
    for _, chunk in ipairs(chunks) do
      table.insert(marks, { #lines, col, col + #chunk[1], chunk[2] })
      col = col + #chunk[1]
    end
    table.insert(lines, string.rep(" ", pad) .. text)
  end

  local function blank()
    table.insert(lines, "")
  end

  local art = banner(days[tonumber(os.date("%w")) + 1])
  local top = math.max(math.floor((vim.api.nvim_win_get_height(win) - 32) / 2), 1)
  for _ = 1, top do
    blank()
  end
  for _, row in ipairs(art) do
    add({ { row, "DashBanner" } }, true)
  end
  blank()
  add({ { os.date("%Y-%m-%d %H:%M:%S"), "DashBanner" } }, true)
  local clock_row = #lines - 1
  blank()
  add({
    { "\u{f067}  New file [n]   ", "DashButton" },
    { "\u{f0ed}  Update [u]   ", "DashButton" },
    { "\u{f002}  File/path [f]   ", "DashButton" },
    { "\u{f057}  Quit [q]", "DashQuit" },
  }, true)
  blank()
  add({ { "neovim loaded " .. count .. " packages", "DashDim" } }, true)
  blank()

  local function section(title, icon, items, keys, hl, action)
    add({ { icon .. "  " .. title, "DashHeading" } })
    for i, path in ipairs(items) do
      local key = keys:sub(i, i)
      local label = vim.fn.fnamemodify(path, ":~")
      local room = block - 10
      if vim.fn.strchars(label) > room then
        label = "…" .. vim.fn.strcharpart(label, vim.fn.strchars(label) - room + 1)
      end
      local gap = math.max(block - vim.fn.strdisplaywidth(label) - 7, 1)
      add({
        { "   " .. (action == open_project and "\u{f401}" or "\u{f15b}") .. " ", hl },
        { label, "DashText" },
        { string.rep(" ", gap) .. key, "DashDim" },
      })
      local function run()
        action(path)
      end
      actions[#lines] = run
      vim.keymap.set("n", key, run, { buffer = buf, nowait = true })
    end
    blank()
  end

  section("Recent Projects:", "\u{f187}", projects, "apzhb", "DashProject", open_project)
  section("Most Recent Files:", "\u{f1da}", files, "xcsdm", "DashFile", open_file)
  add({ { "\u{f0eb}  " .. tip, "DashTip" } }, true)

  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].modified = false

  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, m in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] })
  end
  return actions, clock_row
end

function M.open()
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_create_buf(false, true)
  local empty = vim.api.nvim_win_get_buf(win)
  vim.api.nvim_win_set_buf(win, buf)
  pcall(vim.api.nvim_buf_delete, empty, {})
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "startpage"

  for opt, value in pairs({
    number = false, relativenumber = false, signcolumn = "no", cursorline = false,
    wrap = false, list = false, spell = false, foldcolumn = "0",
  }) do
    vim.wo[win][0][opt] = value
  end

  -- Hide both bars while the dashboard is up
  local saved = { showtabline = vim.o.showtabline, laststatus = vim.o.laststatus }
  vim.o.showtabline, vim.o.laststatus = 0, 0

  local projects, files = recent()
  local tip = tips[os.time() % #tips + 1]
  -- Count once. info = false skips the slow git queries
  local count = #vim.pack.get(nil, { info = false })
  local actions, clock_row = {}, nil
  local function refresh()
    if vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_win_is_valid(win)
        and vim.api.nvim_win_get_buf(win) == buf then
      local cursor = vim.api.nvim_win_get_cursor(win)
      actions, clock_row = draw(buf, win, projects, files, tip, count)
      pcall(vim.api.nvim_win_set_cursor, win, cursor)
    end
  end

  local function map(key, fn)
    vim.keymap.set("n", key, fn, { buffer = buf, nowait = true })
  end
  map("n", function() vim.cmd("enew") end)
  map("u", function() vim.pack.update() end)
  map("f", function() require("telescope.builtin").find_files() end)
  map("q", function() vim.cmd("qa") end)
  map("<CR>", function()
    local run = actions[vim.api.nvim_win_get_cursor(0)[1]]
    if run then
      run()
    end
  end)

  refresh()
  -- Start on the first entry
  local rows = vim.tbl_keys(actions)
  table.sort(rows)
  if rows[1] then
    vim.api.nvim_win_set_cursor(win, { rows[1], 0 })
    vim.cmd("normal! ^")
  end

  local timer = assert(vim.uv.new_timer())
  -- Each tick rewrites only the digits of the clock, not the whole screen
  local function tick()
    if not (clock_row and vim.api.nvim_buf_is_valid(buf)) then
      return
    end
    local line = vim.api.nvim_buf_get_lines(buf, clock_row, clock_row + 1, false)[1]
    local col = line and line:find("%d%d%d%d%-")
    if col then
      vim.bo[buf].modifiable = true
      vim.api.nvim_buf_set_text(buf, clock_row, col - 1, clock_row, #line, { tostring(os.date("%Y-%m-%d %H:%M:%S")) })
      vim.api.nvim_buf_set_extmark(buf, ns, clock_row, col - 1, { end_col = #line, hl_group = "DashBanner" })
      vim.bo[buf].modifiable = false
      vim.bo[buf].modified = false
    end
  end
  timer:start(1000, 1000, vim.schedule_wrap(tick))

  local group = vim.api.nvim_create_augroup("DashboardBuffer", { clear = true })
  vim.api.nvim_create_autocmd({ "VimResized", "WinResized" }, { group = group, callback = refresh })
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    buffer = buf,
    once = true,
    callback = function()
      timer:stop()
      timer:close()
      vim.o.showtabline, vim.o.laststatus = saved.showtabline, saved.laststatus
      vim.api.nvim_del_augroup_by_id(group)
    end,
  })
end

set_highlights()
vim.api.nvim_create_autocmd("ColorScheme", { callback = set_highlights })

-- Only when Neovim starts with nothing to edit
vim.api.nvim_create_autocmd("StdinReadPre", {
  callback = function() vim.g.read_stdin = true end,
})
vim.api.nvim_create_autocmd("VimEnter", {
  callback = function()
    if vim.fn.argc() == 0 and not vim.g.read_stdin and vim.api.nvim_buf_get_name(0) == ""
        and not vim.bo.modified and vim.api.nvim_buf_line_count(0) == 1
        and vim.api.nvim_get_current_line() == "" then
      M.open()
    end
  end,
})

return M
