return {
  filetypes = { "dockerfile" },
  parsers = { "dockerfile" },
  tools = { { "dockerfile-language-server", bin = "docker-langserver" } },
  servers = { dockerls = {} },
}
