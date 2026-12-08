return {
  filetypes = { "nix" },
  parsers = { "nix" },
  tools = { { "nil", bin = "nil" }, "nixfmt" }, -- nil is built with cargo
  servers = { nil_ls = {} },
  formatters = { nix = { "nixfmt" } },
  options = { nix = { shiftwidth = 2, tabstop = 2 } },
}
