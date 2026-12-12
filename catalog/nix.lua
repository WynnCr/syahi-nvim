return {
  filetypes = { "nix" },
  parsers = { "nix" },
  tools = { { "nil", bin = "nil" }, "nixfmt" },
  servers = { nil_ls = {} },
  formatters = { nix = { "nixfmt" } },
  options = { nix = { shiftwidth = 2, tabstop = 2 } },
}
