-- Where am I? A winbar showing the symbols around the cursor
-- (namespace > class > function), taken from the language server.
local M = {}

local enabled = true
local symbols = {} ---@type table<integer, table[]>   buffer -> DocumentSymbol[]
local shown = {} ---@type table<integer, string>      buffer -> last rendered text
local timers = {} ---@type table<integer, uv.uv_timer_t>

local hidden_kinds = { [13] = true, [14] = true } -- Variable, Constant (locals in lua_ls)
-- The winbar does not know which window it is drawn for, so each window's
-- expression carries its own id.
local marker = "ak.ui.breadcrumbs"
local function expr_for(win)
  return ("%%{%%v:lua.require'ak.ui.breadcrumbs'.get(%d)%%}"):format(win)
end
local function has_crumbs(win)
  return vim.wo[win].winbar:find(marker, 1, true) ~= nil
end

local function esc(text)
  return (text:gsub("%%", "%%%%"))
end

local function contains(range, row, col)
  local s, e = range.start, range["end"]
  if row < s.line or row > e.line then
    return false
  end
  if row == s.line and col < s.character then
    return false
  end
  if row == e.line and col > e.character then
    return false
  end
  return true
end

--- Chain of symbols that enclose the position.
local function chain(list, row, col, out)
  for _, sym in ipairs(list or {}) do
    if sym.range and contains(sym.range, row, col) then
      if not hidden_kinds[sym.kind] then
        out[#out + 1] = sym
      end
      chain(sym.children, row, col, out)
      break
    end
  end
  return out
end

local function icon(kind)
  local name = vim.lsp.protocol.SymbolKind[kind] or "Text"
  local ok, glyph, hl = pcall(MiniIcons.get, "lsp", name)
  return ok and glyph or "", ok and hl or "WinBar"
end

local function render(buf, win)
  local pos = vim.api.nvim_win_get_cursor(win)
  local parts = chain(symbols[buf], pos[1] - 1, pos[2], {})
  local file = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
  local width = vim.api.nvim_win_get_width(win) - 4

  local items = {}
  for _, sym in ipairs(parts) do
    local glyph, hl = icon(sym.kind)
    items[#items + 1] = { text = glyph .. " " .. sym.name, hl = hl }
  end
  -- Drop the outer symbols first when the window is narrow.
  local function plain_width(from)
    local w = vim.fn.strdisplaywidth(file)
    for i = from, #items do
      w = w + 3 + vim.fn.strdisplaywidth(items[i].text)
    end
    return w
  end
  local from = 1
  while from < #items and plain_width(from) > width do
    from = from + 1
  end

  local sep = "%#WinBarSep# › "
  local out = { "%#WinBarFile# " .. esc(file) }
  if from > 1 then
    out[#out + 1] = sep .. "%#WinBarSep#…"
  end
  for i = from, #items do
    local last = i == #items
    out[#out + 1] = sep
      .. "%#"
      .. items[i].hl
      .. "#"
      .. esc(items[i].text):gsub("^(%S+) ", "%1%%#" .. (last and "WinBarCurrent" or "WinBar") .. "# ")
  end
  return table.concat(out) .. "%#WinBar#"
end

function M.get(win)
  if not win or not vim.api.nvim_win_is_valid(win) then
    return ""
  end
  local buf = vim.api.nvim_win_get_buf(win)
  if not enabled or not symbols[buf] then
    return ""
  end
  local ok, text = pcall(render, buf, win)
  if not ok then
    return "ERR " .. tostring(text):gsub("%%", "")
  end
  shown[buf] = text
  return text
end

local function request(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  local clients = vim.lsp.get_clients({ bufnr = buf, method = "textDocument/documentSymbol" })
  if #clients == 0 then
    return
  end
  local params = { textDocument = vim.lsp.util.make_text_document_params(buf) }
  clients[1]:request("textDocument/documentSymbol", params, function(err, result)
    if err or not result or not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    -- SymbolInformation (flat) has no ranges to nest by; use DocumentSymbol servers only.
    if result[1] and not result[1].range then
      result = {}
    end
    symbols[buf] = result
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      M.attach_window(win)
    end
    vim.cmd("redrawstatus!")
  end, buf)
end

--- Show the winbar in a window that displays a buffer with symbols.
function M.attach_window(win)
  if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_config(win).relative ~= "" then
    return
  end
  local buf = vim.api.nvim_win_get_buf(win)
  local want = enabled and symbols[buf] ~= nil and #symbols[buf] > 0 and vim.bo[buf].buftype == ""
  local has = has_crumbs(win)
  if want and not has and vim.wo[win].winbar == "" then
    vim.wo[win].winbar = expr_for(win)
  elseif not want and has then
    vim.wo[win].winbar = ""
  end
end

local function debounce(buf, ms, fn)
  local t = timers[buf]
  if not t then
    t = assert(vim.uv.new_timer())
    timers[buf] = t
  end
  t:stop()
  t:start(ms, 0, vim.schedule_wrap(fn))
end

function M.toggle()
  enabled = not enabled
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    M.attach_window(win)
  end
  vim.notify("Breadcrumbs " .. (enabled and "on" or "off"))
end

function M.setup()
  local group = vim.api.nvim_create_augroup("ak.breadcrumbs", {})
  vim.api.nvim_create_autocmd("LspAttach", {
    group = group,
    callback = function(ev)
      vim.defer_fn(function()
        request(ev.buf)
      end, 400)
    end,
  })
  vim.api.nvim_create_autocmd({ "BufWritePost", "TextChanged", "InsertLeave" }, {
    group = group,
    callback = function(ev)
      if symbols[ev.buf] then
        debounce(ev.buf, 500, function()
          request(ev.buf)
        end)
      end
    end,
  })
  -- Follow the cursor, redrawing only when the text would change.
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
    group = group,
    callback = function(ev)
      if not enabled or not symbols[ev.buf] then
        return
      end
      local win = vim.api.nvim_get_current_win()
      if not has_crumbs(win) then
        return
      end
      if render(ev.buf, win) ~= shown[ev.buf] then
        vim.cmd("redrawstatus")
      end
    end,
  })
  vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter" }, {
    group = group,
    callback = function()
      M.attach_window(vim.api.nvim_get_current_win())
    end,
  })
  vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
    group = group,
    callback = function(ev)
      symbols[ev.buf], shown[ev.buf] = nil, nil
      if timers[ev.buf] then
        timers[ev.buf]:stop()
        timers[ev.buf]:close()
        timers[ev.buf] = nil
      end
    end,
  })
  vim.keymap.set("n", "<leader>uc", M.toggle, { desc = "Breadcrumbs" })
end

return M
