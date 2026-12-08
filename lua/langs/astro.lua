-- Astro (and Starlight) sites.
local node = require("ak.lang.node")

return {
  filetypes = { "astro" },
  parsers = { "astro", "html", "css", "typescript", "tsx", "javascript" },
  tools = { "astro-language-server", "vtsls", "typos-lsp", "prettier" }, -- vtsls: bundled TypeScript
  -- The language server checks .astro files, including their TypeScript.
  servers = { astro = { bin = "astro-ls", before_init = node.before_init } },
  -- Needs prettier-plugin-astro, so it only runs where the project has a prettier config.
  formatters = { astro = { "prettier" } },
  run = { astro = node.tasks() },
  options = { astro = { shiftwidth = 2, tabstop = 2 } },
  sample = "---\nconst title = 'Hi';\n---\n<h1>{title}</h1>\n",
}
