return {
  filetypes = { "python" },
  parsers = { "python", "requirements" },
  tools = { "basedpyright", "ruff", "debugpy" },
  servers = {
    basedpyright = { settings = { basedpyright = { analysis = { typeCheckingMode = "standard" } } } },
    ruff = {},
  },
  formatters = { python = { "ruff_organize_imports", "ruff_format" } },
  run = { python = { run = "python3 {file}", test = "cd {root} && python3 -m pytest" } },
  dap = function(dap)
    dap.adapters.python = { type = "executable", command = "debugpy-adapter" }
    dap.configurations.python = {
      { type = "python", request = "launch", name = "Debug file", program = "${file}" },
    }
  end,
}
