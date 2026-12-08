return {
  filetypes = { "sh", "bash" },
  parsers = { "bash" },
  tools = { "bash-language-server", "shfmt", "shellcheck" }, -- server needs node
  servers = { bashls = {} },
  formatters = { sh = { "shfmt" }, bash = { "shfmt" } },
  run = { sh = { run = "sh {file}" }, bash = { run = "bash {file}" } },
}
