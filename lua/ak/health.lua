-- :checkhealth ak
local M = {}

function M.check()
  local health = vim.health
  health.start("ak: requirements")
  if vim.fn.has("nvim-0.12") == 1 then
    health.ok("Neovim " .. tostring(vim.version()))
  end
  local needed = {
    { "git", "plugins" },
    { "cc", "treesitter parsers" },
    { "tree-sitter", "treesitter parsers (Mason can fetch it)" },
    { "curl", "downloads" },
    { "tar", "downloads" },
    { "unzip", "Mason packages" },
    { "rg", "grep picker" },
  }
  for _, item in ipairs(needed) do
    if vim.fn.executable(item[1]) == 1 then
      health.ok(item[1])
    else
      health.warn(item[1] .. " not found: " .. item[2])
    end
  end
  health.start("ak: core parsers")
  for _, lang in ipairs({ "c", "lua", "vim", "vimdoc", "query", "markdown", "markdown_inline" }) do
    if vim.treesitter.language.add(lang) then
      health.ok(lang)
    else
      health.warn(lang .. " parser missing: run :TSInstall " .. lang)
    end
  end
  health.start("ak: optional")
  local optional = {
    { "fd", "faster file picker" },
    { "lazygit", "<leader>gg" },
    { "wl-copy", "system clipboard" },
    { "node", "JSON server and other npm tools" },
    { "go", "gopls, gofumpt, delve" },
    { "zig", "Zig" },
    { "cargo", "Rust" },
    { "niri", "niri config validation" },
  }
  for _, item in ipairs(optional) do
    if vim.fn.executable(item[1]) == 1 then
      health.ok(item[1])
    else
      health.info(item[1] .. " not found: " .. item[2])
    end
  end
  health.info("Icons need a Nerd Font in your terminal")
  health.info("Language status: :LangInfo")
end

return M
