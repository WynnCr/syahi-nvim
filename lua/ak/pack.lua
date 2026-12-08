-- Plugin management with the built-in vim.pack.
-- Revisions are pinned in nvim-pack-lock.json (commit it to git).

local M = {}

local function gh(repo)
  return "https://github.com/" .. repo
end

-- Loaded during startup.
local eager = {
  { src = gh("nvim-mini/mini.nvim") },
  { src = gh("folke/snacks.nvim") },
  { src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },
  { src = gh("nvim-treesitter/nvim-treesitter-textobjects"), version = "main" },
  { src = gh("neovim/nvim-lspconfig") }, -- only its lsp/*.lua data is used
  { src = gh("b0o/SchemaStore.nvim") },
}

-- Installed up front, loaded on first use through M.load().
local deferred = {
  { src = gh("saghen/blink.cmp"), version = vim.version.range("1.*") },
  { src = gh("rafamadriz/friendly-snippets") },
  { src = gh("mason-org/mason.nvim"), version = vim.version.range("2.*") },
  { src = gh("stevearc/conform.nvim") },
  { src = gh("mfussenegger/nvim-lint") },
  { src = gh("lewis6991/gitsigns.nvim") },
  { src = gh("mfussenegger/nvim-dap") },
  { src = gh("igorlfs/nvim-dap-view"), version = vim.version.range("1.*") },
}

-- Hooks must exist before the first vim.pack.add().
vim.api.nvim_create_autocmd("PackChanged", {
  group = vim.api.nvim_create_augroup("ak.pack", {}),
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == "nvim-treesitter" and kind == "update" then
      if not ev.data.active then
        vim.cmd.packadd(name)
      end
      vim.schedule(function()
        require("nvim-treesitter").update()
      end)
    end
  end,
})

vim.pack.add(eager, { confirm = false })
vim.pack.add(deferred, { confirm = false, load = function() end })

local loaded = {}

--- packadd once, then run `setup`.
---@param names string|string[]
---@param setup? fun()
function M.load(names, setup)
  names = type(names) == "table" and names or { names }
  if loaded[names[1]] then
    return
  end
  for _, name in ipairs(names) do
    vim.cmd.packadd(name)
    loaded[name] = true
  end
  if setup then
    setup()
  end
end

--- Run `fn` once on the first matching event.
function M.on(event, fn, pattern)
  vim.api.nvim_create_autocmd(event, {
    group = vim.api.nvim_create_augroup("ak.lazy", { clear = false }),
    pattern = pattern,
    once = true,
    callback = function()
      fn()
    end,
  })
end

vim.api.nvim_create_user_command("PackUpdate", function()
  vim.pack.update()
end, { desc = "Review and apply plugin updates (:w to confirm, :q to cancel)" })

vim.api.nvim_create_user_command("PackRestore", function()
  vim.pack.update(nil, { target = "lockfile" })
end, { desc = "Roll plugins back to the lockfile" })

vim.api.nvim_create_user_command("PackClean", function()
  local stale = vim
    .iter(vim.pack.get(nil, { info = false }))
    :filter(function(p)
      return not p.active
    end)
    :map(function(p)
      return p.spec.name
    end)
    :totable()
  if #stale == 0 then
    return vim.notify("Nothing to clean")
  end
  if vim.fn.confirm("Delete " .. table.concat(stale, ", ") .. "?", "&Yes\n&No", 2) == 1 then
    vim.pack.del(stale)
  end
end, { desc = "Delete plugins that are no longer declared" })

return M
