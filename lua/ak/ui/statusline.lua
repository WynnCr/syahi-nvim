-- Hand-written statusline: no plugin, cheap to redraw.
local M = {}

local modes = {
  n = { "NORMAL", "SlNormal" },
  i = { "INSERT", "SlInsert" },
  v = { "VISUAL", "SlVisual" },
  V = { "V-LINE", "SlVisual" },
  ["\22"] = { "V-BLOCK", "SlVisual" },
  s = { "SELECT", "SlVisual" },
  S = { "S-LINE", "SlVisual" },
  R = { "REPLACE", "SlReplace" },
  c = { "COMMAND", "SlCommand" },
  t = { "TERMINAL", "SlTerminal" },
}

local progress = ""

local function hl(group, text)
  return "%#" .. group .. "#" .. text
end
local function esc(text)
  return (text:gsub("%%", "%%%%"))
end

local function git(buf)
  local s = vim.b[buf].gitsigns_status_dict
  if not s or not s.head or s.head == "" then
    return ""
  end
  local out = { hl("SlGit", "  \u{e0a0} " .. esc(s.head)) }
  for _, item in ipairs({
    { "added", "SlAdd", "+" },
    { "changed", "SlChange", "~" },
    { "removed", "SlDelete", "-" },
  }) do
    local n = s[item[1]]
    if n and n > 0 then
      out[#out + 1] = hl(item[2], " " .. item[3] .. n)
    end
  end
  return table.concat(out)
end

local function diagnostics(buf)
  local counts = vim.diagnostic.count(buf)
  local out = {}
  for severity, item in ipairs({
    { "SlError", "\u{f057}" },
    { "SlWarn", "\u{f071}" },
    { "SlInfo", "\u{f05a}" },
    { "SlHint", "\u{f0335}" },
  }) do
    if counts[severity] then
      out[#out + 1] = hl(item[1], item[2] .. " " .. counts[severity] .. " ")
    end
  end
  return table.concat(out)
end

local function servers(buf)
  local names = vim.tbl_map(function(c)
    return c.name
  end, vim.lsp.get_clients({ bufnr = buf }))
  if #names == 0 then
    return ""
  end
  return hl("SlLsp", "\u{f085} " .. table.concat(names, " ") .. "  ")
end

function M.render()
  local win = vim.g.statusline_winid or vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_win_get_buf(win)
  -- Nothing to report on the start screen.
  if require("ak.ui.dashboard").alone() then
    return "%#Normal#"
  end
  local mode = modes[vim.fn.mode():sub(1, 1)] or modes.n
  local ft = vim.bo[buf].filetype
  local icon = ""
  if _G.MiniIcons and ft ~= "" then
    icon = MiniIcons.get("filetype", ft) .. " "
  end

  local name = vim.api.nvim_buf_get_name(buf)
  name = name == "" and "[scratch]" or vim.fn.fnamemodify(name, ":~:.")
  if vim.bo[buf].buftype == "terminal" then
    name = "terminal"
  end

  if vim.fn.strdisplaywidth(name) > vim.o.columns / 3 then
    name = vim.fn.pathshorten(name, 2)
  end

  local recording = vim.fn.reg_recording()
  local width = vim.o.columns

  return table.concat({
    hl(mode[2], " " .. mode[1] .. " "),
    width > 80 and git(buf) or "",
    hl("SlFile", "  %<" .. esc(name)),
    vim.bo[buf].modified and hl("SlWarn", " ●") or "",
    (vim.bo[buf].readonly or not vim.bo[buf].modifiable) and hl("SlDim", " \u{f023}") or "",
    recording ~= "" and hl("SlError", "  recording @" .. recording) or "",
    hl("SlDim", "%="),
    width > 110 and hl("SlDim", esc(progress) .. "  ") or "",
    diagnostics(buf),
    width > 100 and servers(buf) or "",
    hl("SlDim", icon .. ft .. "  "),
    hl("SlDim", "%l:%c "),
    hl(mode[2], " %P "),
  })
end

function M.setup()
  vim.o.statusline = "%!v:lua.require'ak.ui.statusline'.render()"
  local group = vim.api.nvim_create_augroup("ak.statusline", {})
  vim.api.nvim_create_autocmd("LspProgress", {
    group = group,
    callback = function(ev)
      local value = ev.data.params.value
      if value.kind == "end" then
        progress = ""
      else
        progress = ("%s %s"):format(value.title or "", value.percentage and (value.percentage .. "%") or "")
      end
      vim.cmd.redrawstatus()
    end,
  })
  vim.api.nvim_create_autocmd(
    { "DiagnosticChanged", "RecordingEnter", "RecordingLeave", "LspAttach", "LspDetach", "ModeChanged" },
    {
      group = group,
      callback = vim.schedule_wrap(function()
        vim.cmd.redrawstatus()
      end),
    }
  )
end

return M
