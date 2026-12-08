-- Run, build and test tasks for projects driven by package.json (Astro, Vite, ...).
-- The package manager is taken from the lockfile, the commands from "scripts".
local M = {}

local lockfiles = {
  { "pnpm-lock.yaml", "pnpm" },
  { "bun.lock", "bun" },
  { "bun.lockb", "bun" },
  { "yarn.lock", "yarn" },
  { "package-lock.json", "npm" },
}

local function exists(path)
  return vim.uv.fs_stat(path) ~= nil
end

function M.manager(root)
  for _, entry in ipairs(lockfiles) do
    if exists(root .. "/" .. entry[1]) then
      return entry[2]
    end
  end
  return "npm"
end

local function scripts(root)
  local ok, json = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(root .. "/package.json"), "\n"))
  end)
  return ok and type(json) == "table" and json.scripts or {}
end

--- `pnpm dev`, `npm run dev`, ...
local function invoke(manager, script)
  if manager == "pnpm" or manager == "yarn" then
    return manager .. " " .. script
  end
  return manager .. " run " .. script
end

local function in_root(cmd)
  return "cd {root} && " .. cmd
end

--- The TypeScript library language servers load: the project's own, else the copy
--- that ships with vtsls, so servers work in folders without node_modules too.
---@return string
function M.tsdk(root)
  local own =
    vim.fs.find("node_modules/typescript/lib", { path = root, upward = true, type = "directory" })[1]
  if own then
    return own
  end
  local bundled = vim.fn.stdpath("data") .. "/mason/packages/vtsls/node_modules/typescript/lib"
  if vim.fn.isdirectory(bundled) == 1 then
    return bundled
  end
  local global = vim.fn.system({ "npm", "root", "-g" }):gsub("%s+$", "") .. "/typescript/lib"
  return vim.v.shell_error == 0 and vim.fn.isdirectory(global) == 1 and global or ""
end

--- before_init for servers that need `init_options.typescript.tsdk`.
function M.before_init(_, config)
  config.init_options = config.init_options or {}
  config.init_options.typescript = config.init_options.typescript or {}
  config.init_options.typescript.tsdk = M.tsdk(config.root_dir or vim.uv.cwd())
end

--- Task table for a lang pack: `run = { astro = node.tasks() }`.
--- Outside a package.json project the tasks do not exist, or `single` runs the file.
function M.tasks(single)
  local function pick(fallback, ...)
    local names = { ... }
    return function(ctx)
      local root = ctx.root_raw
      if not exists(root .. "/package.json") then
        return fallback
      end
      local defined = scripts(root)
      for _, name in ipairs(names) do
        if defined[name] then
          return in_root(invoke(M.manager(root), name))
        end
      end
      -- Astro projects always have the checker, whether or not a script wraps it.
      local astro = exists(root .. "/astro.config.mjs") or exists(root .. "/astro.config.ts")
      if names[1] == "test" and astro then
        local manager = M.manager(root)
        return in_root((manager == "npm" and "npx" or manager) .. " astro check")
      end
    end
  end
  return { run = pick(single, "dev", "start"), build = pick(nil, "build"), test = pick(nil, "test") }
end

return M
