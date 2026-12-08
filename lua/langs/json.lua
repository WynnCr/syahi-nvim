local two = { shiftwidth = 2, tabstop = 2, expandtab = true }

return {
  filetypes = { "json", "jsonc", "json5" },
  parsers = { "json", "json5" },
  tools = { { "json-lsp", bin = "vscode-json-language-server" } }, -- needs node
  servers = {
    jsonls = {
      -- SchemaStore is only loaded when the server actually starts.
      before_init = function(_, config)
        -- Mutate in place: the client already holds a reference to this table.
        config.settings.json.schemas = require("schemastore").json.schemas()
      end,
      settings = { json = { validate = { enable = true }, format = { enable = true } } },
    },
  },
  options = { json = two, jsonc = two, json5 = two },
}
