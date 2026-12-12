local two = { shiftwidth = 2, tabstop = 2, expandtab = true }

return {
  filetypes = { "json", "jsonc", "json5" },
  parsers = { "json", "json5" },
  tools = { { "json-lsp", bin = "vscode-json-language-server" } },
  servers = {
    jsonls = {
      before_init = function(_, config)
        -- mutate in place
        config.settings.json.schemas = require("schemastore").json.schemas()
      end,
      settings = { json = { validate = { enable = true }, format = { enable = true } } },
    },
  },
  options = { json = two, jsonc = two, json5 = two },
}
