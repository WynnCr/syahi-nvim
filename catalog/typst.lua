return {
  filetypes = { "typst" },
  parsers = { "typst" },
  tools = { "tinymist", "typstyle" },
  servers = { tinymist = {} },
  formatters = { typst = { "typstyle" } },
  run = { typst = { run = "typst compile {file}" } },
}
