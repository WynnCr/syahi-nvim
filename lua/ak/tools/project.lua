-- Project-local settings: a `.syahi.lua` file in a project overrides the run,
-- build and test tasks and describes how to debug it. See docs/PROJECTS.md.
-- The file is executable Lua, so Neovim asks before trusting it (vim.secure).
local M = {}

local NAME = ".syahi.lua"

local template = [[
-- Project tasks for syahi. {root} is this folder; {file}, {dir} and {out}
-- refer to the current file. Delete what you don't need.
return {
  -- run = "cd {root} && make run",
  -- build = "cd {root} && make -j",
  -- test = "cd {root} && make test",

  -- env = { WAYLAND_DEBUG = "1" },   -- applies to tasks and the debugger

  -- debug = {
  --   program = "build/app",          -- relative to this folder
  --   args = { "--verbose" },
  --   env = {},                       -- added on top of `env`
  --   cwd = ".",
  -- },
}
]]

function M.find(file)
  file = file or vim.api.nvim_buf_get_name(0)
  local start = file ~= "" and vim.fs.dirname(file) or vim.fn.getcwd()
  return vim.fs.find(NAME, { upward = true, path = start, type = "file" })[1]
end

--- Load the project file that applies to `file`.
---@return table? project, string? root, boolean blocked  blocked: a file exists but may not be used
function M.load(file)
  local path = M.find(file)
  if not path then
    return nil, nil, false
  end
  -- Returns the content only if the user has trusted this exact version.
  local source = vim.secure.read(path)
  if type(source) ~= "string" then
    return nil, nil, true
  end
  local chunk, err = load(source, "@" .. path)
  local ok, result
  if chunk then
    ok, result = pcall(chunk)
  end
  if not ok or type(result) ~= "table" then
    vim.notify(("Broken %s: %s"):format(path, tostring(err or result)), vim.log.levels.ERROR)
    return nil, nil, true
  end
  return result, vim.fs.dirname(path), false
end

local function absolute(root, path)
  if path:sub(1, 1) == "/" then
    return path
  end
  return vim.fs.normalize(vim.fs.joinpath(root, path))
end

local adapters =
  { c = "codelldb", cpp = "codelldb", rust = "codelldb", zig = "codelldb", go = "delve", python = "python" }

--- Debug configurations offered to nvim-dap for a buffer.
function M.debug_configs(buf)
  local adapter = adapters[vim.bo[buf].filetype]
  if not adapter then
    return {}
  end
  local project, root = M.load(vim.api.nvim_buf_get_name(buf))
  local spec = project and project.debug
  if not spec or not spec.program then
    return {}
  end
  local env = vim.tbl_extend("force", project.env or {}, spec.env or {})
  return {
    {
      name = "Project: " .. spec.program,
      type = adapter,
      request = "launch",
      program = absolute(root, spec.program),
      args = spec.args or {},
      env = next(env) and env or nil,
      cwd = absolute(root, spec.cwd or "."),
    },
  }
end

--- Open the project file, creating it from the template first.
function M.edit()
  local path = M.find()
  if not path then
    local file = vim.api.nvim_buf_get_name(0)
    local root = vim.fs.root(file ~= "" and file or vim.fn.getcwd(), { ".git" }) or vim.fn.getcwd()
    path = vim.fs.joinpath(root, NAME)
    if vim.fn.writefile(vim.split(template, "\n", { trimempty = true }), path) ~= 0 then
      return vim.notify("Could not write " .. path, vim.log.levels.ERROR)
    end
  end
  vim.cmd.edit(vim.fn.fnameescape(path))
end

function M.setup()
  vim.api.nvim_create_user_command("Project", M.edit, { desc = "Create or edit the project's .syahi.lua" })
  vim.keymap.set("n", "<leader>rp", M.edit, { desc = "Project tasks file" })
end

return M
