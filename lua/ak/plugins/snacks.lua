require("snacks").setup({
  bigfile = { enabled = true },
  -- C++ is excluded so its first paint does not wait for the query compile
  -- (ak.plugins.treesitter switches it on just afterwards).
  quickfile = { enabled = true, exclude = { "latex", "cpp" } },
  input = { enabled = true },
  words = { enabled = true, debounce = 150 },
  scope = { enabled = true },
  indent = {
    enabled = true,
    indent = { char = "│" },
    scope = { char = "│" },
    animate = { enabled = false },
  },
  statuscolumn = { enabled = true, folds = { open = false, git_hl = true } },
  picker = {
    enabled = true,
    ui_select = true,
    layout = {
      cycle = true,
      preset = function()
        return vim.o.columns >= 120 and "default" or "vertical"
      end,
    },
    formatters = { file = { filename_first = true } },
    matcher = { frecency = true },
    sources = {
      files = { hidden = true },
      grep = { hidden = true },
      explorer = { hidden = true },
    },
  },
  explorer = { enabled = true, replace_netrw = true },
  lazygit = { enabled = true },
  terminal = { enabled = true },
  styles = { input = { relative = "cursor", row = 1, col = 0 } },
})
