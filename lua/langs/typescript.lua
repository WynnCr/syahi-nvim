local node = require("ak.lang.node")

local fts = { "javascript", "javascriptreact", "typescript", "typescriptreact" }
local formatters, options = {}, {}
for _, ft in ipairs(fts) do
  formatters[ft] = { "prettier" }
  options[ft] = { shiftwidth = 2, tabstop = 2 }
end

return {
  filetypes = fts,
  parsers = { "javascript", "typescript", "tsx", "jsdoc" },
  tools = { "vtsls", "prettier" },
  servers = { vtsls = {} },
  formatters = formatters,
  options = options,
  run = {
    javascript = node.tasks("node {file}"),
    typescript = node.tasks("node {file}"),
    javascriptreact = node.tasks("node {file}"),
    typescriptreact = node.tasks("node {file}"),
  },
}
