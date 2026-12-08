local node = require("ak.lang.node")

return {
  filetypes = { "html", "css", "scss" },
  parsers = { "html", "css", "scss" },
  tools = {
    { "html-lsp", bin = "vscode-html-language-server" },
    { "css-lsp", bin = "vscode-css-language-server" },
    "prettier",
  },
  servers = { html = {}, cssls = {} },
  formatters = { html = { "prettier" }, css = { "prettier" }, scss = { "prettier" } },
  run = { html = node.tasks(), css = node.tasks(), scss = node.tasks() },
  options = { html = { shiftwidth = 2 }, css = { shiftwidth = 2 }, scss = { shiftwidth = 2 } },
}
