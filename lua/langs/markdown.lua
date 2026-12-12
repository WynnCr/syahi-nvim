local node = require("ak.lang.node")

local typos_files = { ".typos.toml", "typos.toml", "_typos.toml" }

return {
  filetypes = { "markdown", "mdx" },
  parsers = { "markdown", "markdown_inline", "yaml" },
  tools = { "marksman", "mdx-analyzer", "vtsls", "typos-lsp", "prettier" },
  servers = {
    marksman = {},
    mdx_analyzer = { bin = "mdx-language-server", before_init = node.before_init },
    typos_lsp = {
      filetypes = { "markdown", "mdx", "astro", "yaml", "typescript", "css" },
      root_dir = function(buf, on_dir)
        local root = vim.fs.root(buf, typos_files)
        if root then
          on_dir(root)
        end
      end,
    },
  },
  formatters = { markdown = { "prettier" }, mdx = { "prettier" } },
  run = { markdown = node.tasks(), mdx = node.tasks() },
  options = { markdown = { shiftwidth = 2 }, mdx = { shiftwidth = 2 } },
  setup = function()
    vim.filetype.add({ extension = { mdx = "mdx" } })
    vim.treesitter.language.register("markdown", "mdx")
  end,
  sample = "# Title\n\nSome *text*.\n",
}
