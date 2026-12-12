local M = {}
local pack = require("ak.pack")

M.formatters_by_ft, M.linters_by_ft = {}, {}
M.formatters = {
  prettier = { require_cwd = true },
  yamlfmt = {
    require_cwd = true,
    cwd = function(_, ctx)
      return vim.fs.root(
        ctx.dirname,
        { ".yamlfmt", ".yamlfmt.yaml", ".yamlfmt.yml", "yamlfmt.yaml", "yamlfmt.yml" }
      )
    end,
  },
}
vim.g.autoformat = true

local function conform()
  pack.load("conform.nvim", function()
    require("conform").setup({
      formatters_by_ft = M.formatters_by_ft,
      formatters = M.formatters,
      default_format_opts = { lsp_format = "fallback" },
      format_on_save = function(buf)
        if not vim.g.autoformat or vim.b[buf].autoformat == false then
          return
        end
        return { timeout_ms = 1500 }
      end,
      notify_no_formatters = false,
    })
  end)
  return require("conform")
end

function M.conform()
  return conform()
end

function M.format()
  conform().format({ async = true, timeout_ms = 3000 })
end

function M.refresh()
  if package.loaded.conform then
    local c = require("conform")
    for ft, list in pairs(M.formatters_by_ft) do
      c.formatters_by_ft[ft] = list
    end
    for name, spec in pairs(M.formatters) do
      c.formatters[name] = spec
    end
  end
  if package.loaded.lint then
    for ft, list in pairs(M.linters_by_ft) do
      require("lint").linters_by_ft[ft] = list
    end
  end
end

function M.forget(spec)
  local c = package.loaded.conform and require("conform")
  local l = package.loaded.lint and require("lint")
  for ft in pairs(spec.formatters or {}) do
    M.formatters_by_ft[ft] = nil
    if c then
      c.formatters_by_ft[ft] = nil
    end
  end
  for name in pairs(spec.formatter_config or {}) do
    M.formatters[name] = nil
    if c then
      c.formatters[name] = nil
    end
  end
  for ft in pairs(spec.linters or {}) do
    M.linters_by_ft[ft] = nil
    if l then
      l.linters_by_ft[ft] = nil
    end
  end
end

pack.on({ "BufReadPre", "BufNewFile" }, conform)

local function lint()
  local list = M.linters_by_ft[vim.bo.filetype]
  if not list or vim.bo.buftype ~= "" then
    return
  end
  pack.load("nvim-lint", function()
    require("lint").linters_by_ft = vim.deepcopy(M.linters_by_ft)
  end)
  local l = require("lint")
  local ready = vim.tbl_filter(function(name)
    local linter = l.linters[name]
    if type(linter) == "function" then
      linter = linter()
    end
    if not linter then
      return false
    end
    local cmd = type(linter.cmd) == "function" and linter.cmd() or linter.cmd
    return vim.fn.executable(cmd) == 1
  end, list)
  if #ready > 0 then
    l.try_lint(ready)
  end
end

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
  group = vim.api.nvim_create_augroup("ak.lint", {}),
  callback = vim.schedule_wrap(lint),
})

return M
