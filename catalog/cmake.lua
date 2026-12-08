return {
  filetypes = { "cmake" },
  parsers = { "cmake" },
  tools = { { "neocmakelsp", bin = "neocmakelsp" }, "gersemi" },
  servers = { neocmake = {} },
  formatters = { cmake = { "gersemi" } },
}
