local node = require("ak.lang.node")

return {
  filetypes = { "astro" },
  parsers = { "astro", "html", "css", "typescript", "tsx", "javascript" },
  tools = { "astro-language-server", "vtsls", "typos-lsp", "prettier" },
  servers = { astro = { bin = "astro-ls", before_init = node.before_init } },
  formatters = { astro = { "prettier" } },
  run = { astro = node.tasks() },
  options = { astro = { shiftwidth = 2, tabstop = 2 } },
  sample = "---\nconst title = 'Hi';\n---\n<h1>{title}</h1>\n",
}
