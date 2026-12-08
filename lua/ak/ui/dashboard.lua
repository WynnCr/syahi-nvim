-- Start screen: a centred menu with a selection bar and no editor chrome.
local M = {}
local ns = vim.api.nvim_create_namespace("ak.dashboard")

-- The wordmark is drawn in pixels and packed two to a cell with half blocks, so
-- it is easy to redraw: "#" is ink, "o" the red dot on the i, "~" the brush
-- stroke. Keep one kind of pixel in each pair of rows within a column.
local large = {
  "                                    ###         ooo",
  "                                    ###         ooo",
  "                                    ###         ooo",
  "                                    ###            ",
  " #######    ###   ###    #######    ### ####    ###",
  "#########   ###   ###   #########   #########   ###",
  "###         ###   ###         ###   ###   ###   ###",
  "###         ###   ###         ###   ###   ###   ###",
  "########    ###   ###    ########   ###   ###   ###",
  " ########   ###   ###   #########   ###   ###   ###",
  "      ###   #########   ###   ###   ###   ###   ###",
  "      ###   #########   ###   ###   ###   ###   ###",
  "#########         ###   #########   ###   ###   ###",
  " #######          ###    ########   ###   ###   ###",
  "                  ###                              ",
  "                  ###                              ",
  "            #########                              ",
  "             #######                               ",
  "  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ ~~ ~     ",
  "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~  ~~  ~         ",
}

-- Used when the window is too small for the large one.
local small = {
  "▄▀▀▀▀  █   █  ▄▀▀▀▄  █   █  ▀█▀",
  " ▀▀▀▄  ▀▄ ▄▀  █▀▀▀█  █▀▀▀█   █ ",
  "▄▄▄▄▀    █    █   █  █   █  ▄█▄",
}

--- Turn pixel rows into text lines plus the highlight spans of each line.
local function render(pixels)
  -- Ink is heaviest at the top of the letters and thins towards the baseline.
  local ink = {
    "DashArt1",
    "DashArt1",
    "DashArt1",
    "DashArt1",
    "DashArt2",
    "DashArt2",
    "DashArt2",
    "DashArt3",
    "DashArt3",
  }
  local lines = {}
  for y = 1, #pixels, 2 do
    local upper, lower = pixels[y], pixels[y + 1] or ""
    local text, spans = {}, {}
    local byte = 0
    for x = 1, #upper do
      local a, b = upper:sub(x, x), lower:sub(x, x)
      if b == "" then
        b = " "
      end
      local char = " "
      if a ~= " " and b ~= " " then
        char = "█"
      elseif a ~= " " then
        char = "▀"
      elseif b ~= " " then
        char = "▄"
      end
      local kind = a ~= " " and a or b
      local group = kind == "o" and "DashSeal"
        or kind == "~" and "DashStroke"
        or kind == "#" and ink[(y + 1) / 2]
        or nil
      if group then
        local last = spans[#spans]
        if last and last[3] == group and last[2] == byte then
          last[2] = byte + #char
        else
          spans[#spans + 1] = { byte, byte + #char, group }
        end
      end
      text[#text + 1] = char
      byte = byte + #char
    end
    lines[#lines + 1] = { table.concat(text), spans }
  end
  return lines
end

local function plain(art)
  local groups = { "DashArt1", "DashArt2", "DashArt3" }
  return vim
    .iter(ipairs(art))
    :map(function(i, text)
      return { text, { { 0, #text, groups[i] } } }
    end)
    :totable()
end

local wordmarks = { large = render(large), small = plain(small) }

local actions = {
  {
    "f",
    "\u{f002}",
    "Find file",
    function()
      Snacks.picker.files()
    end,
  },
  {
    "w",
    "\u{f15c}",
    "Grep project",
    function()
      Snacks.picker.grep()
    end,
  },
  {
    "r",
    "\u{f1da}",
    "Recent files",
    function()
      Snacks.picker.recent()
    end,
  },
  {
    "s",
    "\u{f0e2}",
    "Restore session",
    function()
      require("ak.tools.session").load()
    end,
  },
  {
    "p",
    "\u{f07b}",
    "Projects",
    function()
      require("ak.tools.session").pick()
    end,
  },
  {
    "n",
    "\u{f15b}",
    "New file",
    function()
      vim.cmd("enew")
    end,
  },
  {
    "l",
    "\u{f121}",
    "Languages",
    function()
      vim.cmd("LangInfo")
    end,
  },
  {
    "c",
    "\u{f013}",
    "Edit config",
    function()
      Snacks.picker.files({ cwd = vim.fn.stdpath("config") })
    end,
  },
  {
    "u",
    "\u{f021}",
    "Update plugins",
    function()
      vim.cmd("PackUpdate")
    end,
  },
  {
    "q",
    "\u{f011}",
    "Quit",
    function()
      vim.cmd("confirm qall")
    end,
  },
}

local MENU_WIDTH = 40

local function centre(width, content)
  return math.max(0, math.floor((width - content) / 2))
end

--- Paint the selection bar and park the (hidden) cursor on it.
local function select_row(buf, state, index)
  state.index = (index - 1) % #actions + 1
  vim.api.nvim_buf_clear_namespace(buf, state.selection_ns, 0, -1)
  local row = state.rows[state.index]
  if not row then
    return
  end
  vim.api.nvim_buf_set_extmark(buf, state.selection_ns, row.line, row.from, {
    end_col = row.to,
    hl_group = "DashSelected",
    priority = 150,
  })
  local win = vim.fn.bufwinid(buf)
  if win ~= -1 then
    pcall(vim.api.nvim_win_set_cursor, win, { row.line + 1, row.from })
  end
end

local function draw(buf, state)
  local win = vim.fn.bufwinid(buf)
  if win == -1 then
    return
  end
  local width, height = vim.api.nvim_win_get_width(win), vim.api.nvim_win_get_height(win)
  local lines, marks, rows = {}, {}, {}

  -- As the window shrinks: tighten the menu, then use the small wordmark, then none.
  local art, gap = nil, false
  for _, choice in ipairs({ { "large", true }, { "large", false }, { "small", true }, { "small", false } }) do
    local mark = wordmarks[choice[1]]
    local needed = #mark + 1 + 3 + #actions * (choice[2] and 2 or 1) + 3
    if height >= needed and width >= vim.fn.strdisplaywidth(mark[1][1]) + 4 then
      art, gap = mark, choice[2]
      break
    end
  end
  if not art then
    gap = height >= #actions * 2 + 6
  end

  local function add(text, group)
    local pad = centre(width, vim.fn.strdisplaywidth(text))
    lines[#lines + 1] = string.rep(" ", pad) .. text
    if group then
      marks[#marks + 1] = { #lines - 1, pad, #lines[#lines], group }
    end
  end

  if art then
    for _, line in ipairs(art) do
      local text, spans = line[1], line[2]
      local indent = centre(width, vim.fn.strdisplaywidth(text))
      lines[#lines + 1] = string.rep(" ", indent) .. text
      for _, span in ipairs(spans) do
        marks[#marks + 1] = { #lines - 1, indent + span[1], indent + span[2], span[3] }
      end
    end
    add("")
  end
  local cwd = vim.fn.fnamemodify(vim.fn.getcwd(), ":~")
  if vim.fn.strdisplaywidth(cwd) > width - 4 then
    cwd = vim.fn.pathshorten(cwd)
  end
  add(cwd, "DashDim")
  add("")
  add("")

  local menu = math.max(24, math.min(MENU_WIDTH, width - 4))
  local pad = string.rep(" ", centre(width, menu))
  for i, action in ipairs(actions) do
    local key, icon, label = action[1], action[2], action[3]
    local left = "  " .. icon .. "   " .. label
    local fill = math.max(1, menu - vim.fn.strdisplaywidth(left) - 3)
    local line = pad .. left .. string.rep(" ", fill) .. key .. "  "
    lines[#lines + 1] = line
    local n = #lines - 1
    rows[i] = { line = n, from = #pad, to = #line }
    marks[#marks + 1] = { n, #pad, #line, "DashText" }
    marks[#marks + 1] = { n, #pad + 2, #pad + 2 + #icon, "DashIcon", 200 }
    marks[#marks + 1] = { n, #line - 3, #line - 2, "DashKey", 200 }
    if gap and i < #actions then
      lines[#lines + 1] = ""
    end
  end

  add("")
  add("")
  local footer = ("%d plugins"):format(#vim.pack.get(nil, { info = false }))
  local ms = vim.g.ak_startup_ms
  -- A first launch includes plugin installs, which is not a startup time.
  if ms and ms < 1000 then
    footer = footer .. ("  ·  %.0f ms"):format(ms)
  end
  add(footer, "DashDim")

  local top = math.max(0, math.floor((height - #lines) / 2))
  for _ = 1, top do
    table.insert(lines, 1, "")
  end

  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, m in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, ns, m[1] + top, m[2], {
      end_col = m[3],
      hl_group = m[4],
      priority = m[5] or 100,
    })
  end
  for _, row in ipairs(rows) do
    row.line = row.line + top
  end
  state.rows = rows
  vim.api.nvim_win_call(win, function()
    vim.fn.winrestview({ topline = 1, leftcol = 0 })
  end)
  select_row(buf, state, state.index)
end

--- Hide the terminal cursor while the dashboard has focus.
local saved_cursor
local function cursor(hidden)
  if hidden and not saved_cursor then
    saved_cursor = vim.o.guicursor
    vim.o.guicursor = "a:DashCursor/DashCursor"
  elseif not hidden and saved_cursor then
    -- Setting an empty value first makes the TUI redraw the cursor shape.
    vim.o.guicursor = "a:"
    vim.o.guicursor = saved_cursor
    saved_cursor = nil
  end
end

--- True when the dashboard is the only thing on screen besides floats.
function M.alone()
  local found = false
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_config(win).relative == "" then
      if vim.bo[vim.api.nvim_win_get_buf(win)].filetype ~= "dashboard" then
        return false
      end
      found = true
    end
  end
  return found
end

function M.open()
  if vim.bo.filetype == "dashboard" then
    return
  end
  local buf = vim.api.nvim_create_buf(false, true)
  local win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(win, buf)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "dashboard"
  vim.b[buf].miniindentscope_disable = true
  vim.b[buf].minicursorword_disable = true

  -- Scoped to this buffer in this window, so files opened here are unaffected.
  for option, value in pairs({
    number = false,
    relativenumber = false,
    signcolumn = "no",
    cursorline = false,
    cursorcolumn = false,
    list = false,
    wrap = false,
    spell = false,
    foldcolumn = "0",
    colorcolumn = "",
    statuscolumn = "",
  }) do
    vim.wo[win][0][option] = value
  end

  local state = { index = 1, rows = {}, selection_ns = vim.api.nvim_create_namespace("ak.dashboard.sel") }
  local function map(lhs, fn, desc)
    vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, silent = true, desc = desc })
  end
  for _, action in ipairs(actions) do
    map(action[1], action[4], action[3])
  end
  for _, lhs in ipairs({ "j", "<Down>", "<Tab>", "<C-n>", "<ScrollWheelDown>" }) do
    map(lhs, function()
      select_row(buf, state, state.index + 1)
    end, "Next item")
  end
  for _, lhs in ipairs({ "k", "<Up>", "<S-Tab>", "<C-p>", "<ScrollWheelUp>" }) do
    map(lhs, function()
      select_row(buf, state, state.index - 1)
    end, "Previous item")
  end
  map("<CR>", function()
    actions[state.index][4]()
  end, "Open item")
  map("<LeftRelease>", function()
    local mouse = vim.fn.getmousepos()
    for i, row in ipairs(state.rows) do
      if mouse.winid == vim.api.nvim_get_current_win() and mouse.line == row.line + 1 then
        select_row(buf, state, i)
        return actions[i][4]()
      end
    end
  end, "Open clicked item")
  for _, lhs in ipairs({
    "h",
    "<Left>",
    "<Right>",
    "gg",
    "G",
    "<C-d>",
    "<C-u>",
    "<ScrollWheelLeft>",
    "<ScrollWheelRight>",
  }) do
    map(lhs, "<Nop>", "")
  end

  local group = vim.api.nvim_create_augroup("ak.dashboard.buffer", {})
  vim.api.nvim_create_autocmd({ "VimResized", "WinResized" }, {
    group = group,
    callback = function()
      if vim.api.nvim_buf_is_valid(buf) then
        draw(buf, state)
      end
    end,
  })
  vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter", "CmdlineLeave", "TermLeave" }, {
    group = group,
    callback = vim.schedule_wrap(function()
      cursor(vim.api.nvim_get_current_buf() == buf and vim.fn.mode() ~= "c")
    end),
  })
  vim.api.nvim_create_autocmd({ "BufLeave", "WinLeave", "CmdlineEnter", "VimLeavePre" }, {
    group = group,
    callback = function()
      cursor(false)
    end,
  })
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    buffer = buf,
    callback = function()
      cursor(false)
      vim.api.nvim_clear_autocmds({ group = group })
      vim.schedule(function()
        vim.cmd.redrawstatus()
      end)
    end,
  })

  draw(buf, state)
  cursor(true)
  -- Leader hints work here too (clue skips unlisted buffers by default).
  vim.schedule(function()
    if _G.MiniClue and vim.api.nvim_buf_is_valid(buf) then
      MiniClue.ensure_buf_triggers(buf)
    end
  end)
end

function M.setup()
  local group = vim.api.nvim_create_augroup("ak.dashboard", {})
  vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    callback = function()
      vim.g.ak_startup_ms = (vim.uv.hrtime() - vim.g.ak_start) / 1e6
      local empty = vim.fn.argc() == 0
        and vim.api.nvim_buf_get_name(0) == ""
        and vim.api.nvim_buf_line_count(0) == 1
        and vim.api.nvim_get_current_line() == ""
        and not vim.g.ak_stdin
      if empty and #vim.api.nvim_list_uis() > 0 then
        M.open()
      end
    end,
  })
  vim.api.nvim_create_autocmd("StdinReadPre", {
    group = group,
    callback = function()
      vim.g.ak_stdin = true
    end,
  })
  vim.api.nvim_create_user_command("Dashboard", M.open, {})
end

return M
