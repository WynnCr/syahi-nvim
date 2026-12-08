-- <leader>r : run, build or test the current file/project using its lang pack.
local M = {}
local last, term
vim.g.debug_build = true -- build before <leader>dc starts a session

function M.context(file)
  file = file or vim.api.nvim_buf_get_name(0)
  local root = vim.fs.root(file, {
    "Cargo.toml",
    "go.mod",
    "build.zig",
    "CMakeLists.txt",
    "Makefile",
    "pyproject.toml",
    "package.json",
    ".git",
  }) or vim.fs.dirname(file)
  local cache = vim.fn.stdpath("cache") .. "/run"
  vim.fn.mkdir(cache, "p")
  local out = cache .. "/" .. vim.fn.sha256(file):sub(1, 16)
  return { file = file, dir = vim.fs.dirname(file), root = root, root_raw = root, out = out }
end

--- Replace {file}, {dir}, {root}, {out} with shell-escaped values.
function M.expand(template, ctx)
  return (
    template:gsub("{(%w+)}", function(key)
      if ctx[key] then
        return vim.fn.shellescape(ctx[key])
      end
    end)
  )
end

local function open(cmd, cwd, env)
  if term and term:buf_valid() then
    term:close()
  end
  term = Snacks.terminal.open({ "sh", "-c", cmd }, {
    cwd = cwd,
    env = env,
    interactive = false,
    auto_close = false,
    win = {
      position = "bottom",
      height = 0.35,
      keys = { q = "close" },
      wo = { winbar = " run · q closes · <leader>rl repeats" },
    },
  })
end

--- Work out what a task would run. Returns nil and a reason when there is none.
---@return table|nil spec { cmd, cwd, env, own }
---@return string? reason
function M.resolve(kind)
  local project, root, blocked = require("ak.tools.project").load()
  -- Never fall back silently when a project file exists but wasn't accepted.
  if blocked then
    return nil, "Task not run: .syahi.lua has an error, or is untrusted (open it, then :trust)"
  end
  local pack = require("ak.lang").by_ft[vim.bo.filetype]
  local own = project and project[kind]
  local task = own or vim.tbl_get(pack or {}, "run", vim.bo.filetype, kind)
  if not task then
    return nil, ("No '%s' task for %s (:Project or :LangEdit)"):format(kind, vim.bo.filetype)
  end
  local ctx = M.context()
  if root then
    ctx.root, ctx.root_raw = root, root
  end
  if type(task) == "function" then
    task = task(ctx)
  end
  if not task then
    return nil, ("No '%s' task for this project"):format(kind)
  end
  return {
    cmd = M.expand(task, ctx),
    -- A project's own task starts in the project folder, a language task beside the file.
    cwd = own and root or ctx.dir,
    env = project and project.env or nil,
    own = own ~= nil,
    root = ctx.root_raw,
  }
end

function M.run(kind)
  if kind == "last" then
    if last then
      return open(unpack(last, 1, 3))
    end
    return vim.notify("Nothing has been run yet")
  end
  if vim.api.nvim_buf_get_name(0) == "" then
    return vim.notify("Save the file first")
  end
  local spec, reason = M.resolve(kind)
  if not spec then
    return vim.notify(reason, vim.log.levels.WARN)
  end
  vim.cmd("silent! update")
  last = { spec.cmd, spec.cwd, spec.env }
  open(unpack(last, 1, 3))
end

--- Run a command in the background. On success call `on_ok`; on failure show the
--- same command in the run terminal so the compiler output is readable.
function M.exec(label, cmd, cwd, env, on_ok)
  vim.notify(label .. "…")
  vim.system({ "sh", "-c", cmd }, { cwd = cwd, env = env, text = true }, function(res)
    vim.schedule(function()
      if res.code == 0 then
        vim.notify(label .. ": done")
        if on_ok then
          on_ok()
        end
      else
        vim.notify(label .. " failed", vim.log.levels.ERROR)
        last = { cmd, cwd, env }
        open(cmd, cwd, env)
      end
    end)
  end)
end

local build_markers = { "Cargo.toml", "CMakeLists.txt", "Makefile", "build.zig", "meson.build" }

--- Build the project before debugging it, if there is something to build:
--- the project's own `build`, or the language's when the folder has a build file.
--- Calls `go` right away when there is nothing to do.
function M.build_then(go)
  if not vim.g.debug_build or vim.api.nvim_buf_get_name(0) == "" then
    return go()
  end
  local spec = M.resolve("build")
  if not spec then
    return go()
  end
  if not spec.own then
    local has = vim.iter(build_markers):any(function(name)
      return vim.uv.fs_stat(spec.root .. "/" .. name) ~= nil
    end)
    if not has then
      return go()
    end
  end
  vim.cmd("silent! update")
  M.exec("Building", spec.cmd, spec.cwd, spec.env, go)
end

function M.setup()
  for key, kind in pairs({ r = "run", b = "build", t = "test", l = "last" }) do
    vim.keymap.set("n", "<leader>r" .. key, function()
      M.run(kind)
    end, { desc = "Run: " .. kind })
  end
end

return M
