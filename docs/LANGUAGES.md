# Languages

## Add one

| You want | Do |
|---|---|
| a catalog language | `:LangAdd python` (tab completes) |
| any other | `:LangAdd php`, using the **filetype** name (`:set ft?`) |
| to change one | `:LangEdit go`, edit, `:w` (applies at once) |
| to remove one | `:LangRemove go` (stops its servers, no restart) |
| to check them all | `:SyahiCheck` |

For a filetype outside the catalog, `:LangAdd` offers the language servers that
nvim-lspconfig knows for it and the formatters that both Mason and conform know,
then writes `lua/langs/<filetype>.lua`. It is a starting point: a server that Mason
does not package has to be installed by you. It also writes the indentation of the
buffer you ran it from and, for languages with a known interpreter (php, ruby,
node, ...), a `run` task. Debugging is for you to add.

Highlighting needs no pack: a parser is installed the first time you open any
filetype that tree-sitter supports.

## Pack format

Every field except `filetypes` is optional.

```lua
return {
  filetypes = { "foo" },
  parsers = { "foo" },                       -- tree-sitter parsers
  tools = {                                  -- fetched with Mason when missing
    "foo-formatter",                         -- package name = binary name
    { "foo-lsp-package", bin = "foo-lsp" },  -- names differ
    { "foo", mason = false },                -- report only, never install
  },
  servers = {                                -- names from nvim-lspconfig
    foo_ls = {
      requires = "foo",                      -- enable only if this runs
      settings = {},                         -- any vim.lsp.Config field
    },
  },
  formatters = { foo = { "foo-formatter" } },     -- conform names
  formatter_config = {},                          -- conform overrides
  linters = { foo = { "foolint" } },              -- nvim-lint names
  options = { foo = { shiftwidth = 2 } },         -- buffer options
  run = { foo = { run = "foo {file}", build = "...", test = "..." } },
  dap = function(dap, helpers) end,               -- runs on first debug key
  setup = function() end,                         -- runs at startup
  sample = "minimal valid file",                  -- used by :SyahiCheck (+ sample_ext)
}
```

Placeholders: `{file}` source path, `{dir}` its folder, `{root}` project root,
`{out}` a per-file output binary. `run` tasks are escaped for the shell; do not
quote them yourself. A task may also be a function receiving the context.
