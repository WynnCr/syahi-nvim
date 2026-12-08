-- Lua, tuned for editing this config.
return {
  filetypes = { "lua" },
  parsers = { "lua", "luadoc", "vim", "vimdoc", "query" },
  tools = { "lua-language-server", "stylua" },
  servers = {
    lua_ls = {
      settings = {
        Lua = {
          runtime = { version = "LuaJIT" },
          workspace = {
            checkThirdParty = false,
            library = { vim.env.VIMRUNTIME, "${3rd}/luv/library" },
          },
          diagnostics = { globals = { "vim", "Snacks", "MiniIcons", "MiniFiles", "MiniClue" } },
          telemetry = { enable = false },
        },
      },
    },
  },
  formatters = { lua = { "stylua" } },
  formatter_config = {
    stylua = {
      prepend_args = { "--indent-type", "Spaces", "--indent-width", "2", "--column-width", "110" },
    },
  },
  options = { lua = { shiftwidth = 2, tabstop = 2 } },
  run = { lua = { run = "nvim -l {file}" } },
}
