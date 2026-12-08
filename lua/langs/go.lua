return {
  filetypes = { "go", "gomod", "gowork", "gotmpl" },
  parsers = { "go", "gomod", "gowork", "gosum", "gotmpl" },
  tools = {
    "gopls",
    "gofumpt",
    "goimports",
    "golangci-lint",
    { "delve", bin = "dlv" },
  },
  servers = {
    gopls = {
      requires = "go",
      settings = {
        gopls = {
          gofumpt = true,
          staticcheck = true,
          usePlaceholders = true,
          semanticTokens = true,
          directoryFilters = { "-.git", "-node_modules" },
          analyses = { nilness = true, unusedparams = true, unusedwrite = true, useany = true },
          hints = {
            assignVariableTypes = true,
            compositeLiteralFields = true,
            constantValues = true,
            functionTypeParameters = true,
            parameterNames = true,
            rangeVariableTypes = true,
          },
        },
      },
    },
  },
  formatters = { go = { "goimports", "gofumpt" } },
  linters = { go = { "golangcilint" } },
  options = { go = { expandtab = false, tabstop = 4, shiftwidth = 4 } },
  run = {
    go = { run = "go run {dir}", build = "cd {root} && go build ./...", test = "cd {root} && go test ./..." },
  },
  dap = function(dap)
    dap.adapters.delve = {
      type = "server",
      port = "${port}",
      executable = { command = "dlv", args = { "dap", "-l", "127.0.0.1:${port}" } },
    }
    dap.configurations.go = {
      { type = "delve", name = "Debug file", request = "launch", program = "${file}" },
      { type = "delve", name = "Debug package", request = "launch", program = "${fileDirname}" },
      { type = "delve", name = "Debug tests", request = "launch", mode = "test", program = "${fileDirname}" },
    }
  end,
}
