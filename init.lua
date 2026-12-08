--  syahi: a Neovim 0.12 configuration built on vim.pack
--  Layout:  lua/ak/*  core · lua/langs/*  one file per language · colors/syahi.lua

if vim.fn.has("nvim-0.12") == 0 then
  vim.api.nvim_echo({ { "This config needs Neovim 0.12 or newer", "ErrorMsg" } }, true, {})
  return
end

vim.g.ak_start = vim.uv.hrtime()
vim.loader.enable() -- byte-compiled module cache

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Mason binaries go on PATH early, so servers are found without loading Mason.
-- Appended, not prepended: your system / rustup / zig toolchains win.
vim.env.PATH = vim.env.PATH .. ":" .. vim.fn.stdpath("data") .. "/mason/bin"

-- Skip runtime plugins that are never used.
for _, name in ipairs({
  "gzip",
  "tar",
  "tarPlugin",
  "zip",
  "zipPlugin",
  "netrw",
  "netrwPlugin",
  "tutor_mode_plugin",
  "2html_plugin",
  "matchit",
}) do
  vim.g["loaded_" .. name] = 1
end
for _, provider in ipairs({ "node", "perl", "python3", "ruby" }) do
  vim.g["loaded_" .. provider .. "_provider"] = 0
end

require("ak.options")
require("ak.pack")
require("ak.ui.theme").setup()
require("ak.ui.messages") -- ui2
require("ak.plugins.mini")
require("ak.plugins.snacks")
require("ak.plugins.treesitter")
require("ak.plugins.completion")
require("ak.plugins.format")
require("ak.plugins.git")
require("ak.plugins.debug")
require("ak.lsp")
require("ak.lang").setup()
require("ak.ui.statusline").setup()
require("ak.ui.breadcrumbs").setup()
require("ak.ui.dashboard").setup()
require("ak.tools.run").setup()
require("ak.tools.project").setup()
require("ak.tools.session").setup()
require("ak.tools.git").setup()
require("ak.tools.compiledb").setup()
require("ak.tools.check").setup()
require("ak.keymaps")
require("ak.autocmds")

-- Machine-local overrides: create lua/local.lua (never required to exist).
if vim.api.nvim_get_runtime_file("lua/local.lua", false)[1] then
  require("local")
end
