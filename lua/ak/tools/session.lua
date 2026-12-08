-- One session per working directory, saved on exit. `:Projects` lists them all.
local M = {}
local dir = vim.fn.stdpath("state") .. "/sessions/"
local index_file = dir .. "index.json"

local function file_for(cwd)
  return dir .. cwd:gsub("[^%w%-_.]", "%%") .. ".vim"
end

local function path()
  return file_for(vim.fn.getcwd())
end

local function read_index()
  local ok, data = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(index_file), "\n"))
  end)
  return ok and type(data) == "table" and data or {}
end

local function has_files()
  return vim.iter(vim.api.nvim_list_bufs()):any(function(b)
    return vim.bo[b].buflisted
      and vim.bo[b].buftype == ""
      and vim.api.nvim_buf_get_name(b) ~= ""
      and not vim.tbl_contains({ "gitcommit", "gitrebase" }, vim.bo[b].filetype)
  end)
end

function M.save()
  if not has_files() then
    return
  end
  vim.fn.mkdir(dir, "p")
  vim.cmd("silent! mksession! " .. vim.fn.fnameescape(path()))
  -- The file name cannot be decoded reliably, so remember the real folder.
  local index = read_index()
  index[vim.fn.getcwd()] = os.time()
  pcall(vim.fn.writefile, { vim.json.encode(index) }, index_file)
end

function M.load()
  if vim.fn.filereadable(path()) == 0 then
    return vim.notify("No session for this directory")
  end
  vim.cmd("silent! source " .. vim.fn.fnameescape(path()))
end

local function ago(time)
  local secs = os.time() - time
  if secs < 3600 then
    return math.max(1, math.floor(secs / 60)) .. "m ago"
  elseif secs < 86400 then
    return math.floor(secs / 3600) .. "h ago"
  end
  return math.floor(secs / 86400) .. "d ago"
end

--- Saved sessions, newest first. Only folders that still exist are listed.
---@return { cwd: string, time: integer }[]
function M.list()
  local index = read_index()
  local found = {}
  for cwd, time in pairs(index) do
    if vim.fn.isdirectory(cwd) == 1 and vim.fn.filereadable(file_for(cwd)) == 1 then
      found[#found + 1] = { cwd = cwd, time = time }
    end
  end
  table.sort(found, function(a, b)
    return a.time > b.time
  end)
  return found
end

--- Pick a project: go to its folder and restore its session.
function M.pick()
  local sessions = M.list()
  if #sessions == 0 then
    return vim.notify("No saved sessions yet. One is saved for each folder when you quit.")
  end
  vim.ui.select(sessions, {
    prompt = "Projects",
    format_item = function(item)
      local name = vim.fn.fnamemodify(item.cwd, ":t")
      return ("%s  %s  %s"):format(name, vim.fn.fnamemodify(item.cwd, ":~"), ago(item.time))
    end,
  }, function(item)
    if not item then
      return
    end
    vim.cmd.cd(vim.fn.fnameescape(item.cwd))
    M.load()
  end)
end

function M.setup()
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = vim.api.nvim_create_augroup("ak.session", {}),
    callback = function()
      -- `nvim somefile` should not overwrite the project session.
      if vim.fn.argc() == 0 then
        M.save()
      end
    end,
  })
  vim.api.nvim_create_user_command("Projects", M.pick, { desc = "Switch to a saved project session" })
end

return M
