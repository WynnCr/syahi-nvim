return {
  filetypes = { "yaml" },
  parsers = { "yaml" },
  tools = { "yaml-language-server", "yamlfmt" },
  servers = {
    yamlls = {
      before_init = function(_, config)
        -- Mutate in place: the client already holds a reference to this table.
        config.settings.yaml.schemas = require("schemastore").yaml.schemas()
      end,
      settings = { yaml = { schemaStore = { enable = false, url = "" } } },
    },
  },
  formatters = { yaml = { "yamlfmt" } },
  options = { yaml = { shiftwidth = 2, tabstop = 2 } },
}
