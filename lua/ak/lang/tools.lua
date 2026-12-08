-- External tools: use what is on PATH, fetch the rest with Mason.
local M = {}
local pack = require("ak.pack")

local queue, refreshed, refreshing = {}, false, false
local failed = {}

function M.normalize(tool)
  if type(tool) == "string" then
    return { tool, bin = tool }
  end
  tool.bin = tool.bin or tool[1]
  return tool
end

local probed = {}

--- Where a binary can be run from, or nil. rustup leaves a shim on PATH for
--- components that are not installed, so that one is probed and Mason's copy
--- is used instead when the shim is broken.
function M.resolve(bin)
  local path = vim.fn.exepath(bin)
  if path == "" then
    return nil
  end
  if bin == "rust-analyzer" and path:find("/.cargo/bin/", 1, true) then
    if probed[path] == nil then
      probed[path] = vim.system({ path, "--version" }):wait(3000).code == 0
    end
    if not probed[path] then
      local mason = vim.fn.stdpath("data") .. "/mason/bin/" .. bin
      return vim.fn.executable(mason) == 1 and mason or nil
    end
  end
  return bin
end

function M.present(tool)
  return M.resolve(M.normalize(tool).bin) ~= nil
end

function M.mason()
  pack.load("mason.nvim", function()
    require("mason").setup({
      PATH = "skip", -- already appended in init.lua
      registries = vim.g.mason_registries, -- optional: pin a registry version
      ui = {
        border = "rounded",
        icons = { package_installed = "●", package_pending = "◐", package_uninstalled = "○" },
      },
    })
  end)
  return require("mason-registry")
end

local function install(item)
  local registry = M.mason()
  local name = item.tool[1]
  local ok, pkg = pcall(registry.get_package, name)
  local function finish(success)
    if not success then
      failed[name] = true
    end
    for _, cb in ipairs(item.callbacks) do
      cb(success)
    end
    queue[name] = nil
  end
  if not ok then
    vim.notify(
      ("No Mason package '%s'; install %s with your system package manager"):format(name, item.tool.bin),
      vim.log.levels.WARN
    )
    return finish(false)
  end
  if pkg:is_installing() then
    return
  end
  if pkg:is_installed() then
    return finish(true)
  end
  vim.notify("Installing " .. name .. " …")
  pkg:install(
    {},
    vim.schedule_wrap(function(success, err)
      vim.notify(
        success and ("Installed " .. name)
          or ("Failed to install %s: %s (see :MasonLog)"):format(name, tostring(err)),
        success and vim.log.levels.INFO or vim.log.levels.ERROR
      )
      finish(success)
    end)
  )
end

local function flush()
  for _, item in pairs(queue) do
    if not item.started then
      item.started = true
      install(item)
    end
  end
end

--- Make sure every tool exists; `done` runs after each successful install.
function M.ensure(tools, done)
  local added = false
  for _, tool in ipairs(tools) do
    tool = M.normalize(tool)
    local name = tool[1]
    if tool.mason ~= false and not failed[name] and not M.present(tool) then
      queue[name] = queue[name] or { tool = tool, callbacks = {} }
      if done then
        table.insert(queue[name].callbacks, function(s)
          if s then
            done()
          end
        end)
      end
      added = true
    end
  end
  if not added then
    return
  end
  local registry = M.mason()
  if refreshed then
    return flush()
  end
  if refreshing then
    return
  end
  refreshing = true
  registry.refresh(vim.schedule_wrap(function(ok)
    refreshing = false
    if ok == false then
      -- Offline or rate limited. Say so once and try again on the next request.
      local names = vim.tbl_keys(queue)
      table.sort(names)
      queue = {}
      return vim.notify(
        "Mason registry unreachable. Still missing: "
          .. table.concat(names, ", ")
          .. " (retry with :LangSync)",
        vim.log.levels.WARN
      )
    end
    refreshed = true
    flush()
  end))
end

--- Allow retrying tools that failed earlier in this session.
function M.reset()
  failed = {}
end

for _, cmd in ipairs({ "Mason", "MasonLog" }) do
  vim.api.nvim_create_user_command(cmd, function()
    pcall(vim.api.nvim_del_user_command, cmd)
    M.mason()
    vim.cmd(cmd)
  end, {})
end

return M
