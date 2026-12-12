local pack = require("ak.pack")

local function file_dir(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  return name ~= "" and vim.fs.dirname(name) or vim.uv.cwd()
end

local function setup()
  pack.load({ "blink.cmp", "friendly-snippets" }, function()
    require("blink.cmp").setup({
      keymap = {
        preset = "default",
        ["<CR>"] = { "accept", "fallback" },
        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
        ["<C-b>"] = { "scroll_documentation_up", "fallback" },
        ["<C-f>"] = { "scroll_documentation_down", "fallback" },
      },
      appearance = { nerd_font_variant = "mono" },
      completion = {
        trigger = { show_in_snippet = false },
        list = { selection = { preselect = false, auto_insert = true } },
        accept = { auto_brackets = { enabled = true } },
        documentation = { auto_show = true, auto_show_delay_ms = 200, window = { border = "rounded" } },
        ghost_text = { enabled = false },
        menu = {
          border = "rounded",
          scrollbar = false,
          draw = {
            treesitter = { "lsp" },
            columns = { { "kind_icon" }, { "label", "label_description", gap = 1 }, { "source_name" } },
            components = {
              kind_icon = {
                text = function(ctx)
                  return (MiniIcons.get("lsp", ctx.kind))
                end,
                highlight = function(ctx)
                  return select(2, MiniIcons.get("lsp", ctx.kind))
                end,
              },
            },
          },
        },
      },
      signature = { enabled = true, window = { border = "rounded" } },
      sources = {
        default = { "lsp", "path", "rootpath", "snippets" },
        providers = {
          lsp = { fallbacks = { "buffer" } },
          buffer = { min_keyword_length = 3, score_offset = -5 },
          path = {
            score_offset = 20,
            opts = {
              get_cwd = function(ctx)
                return file_dir(ctx.bufnr)
              end,
              show_hidden_files_by_default = false,
              trailing_slash = false,
            },
          },
          rootpath = {
            name = "Root",
            module = "ak.plugins.rootpath",
            score_offset = 10,
          },
          snippets = {
            score_offset = -1,
            transform_items = function(_, items)
              local seen, out = {}, {}
              for _, item in ipairs(items) do
                if not seen[item.label] then
                  seen[item.label] = true
                  out[#out + 1] = item
                end
              end
              return out
            end,
            should_show_items = function(ctx)
              return ctx.trigger.initial_kind ~= "trigger_character"
            end,
          },
        },
      },
      cmdline = {
        keymap = { preset = "cmdline" },
        completion = {
          menu = {
            auto_show = function()
              return vim.fn.getcmdtype() == ":"
            end,
          },
        },
      },
      fuzzy = { implementation = "prefer_rust_with_warning" },
    })
  end)
end

pack.on({ "InsertEnter", "CmdlineEnter" }, setup)
pack.on("UIEnter", vim.schedule_wrap(setup))
vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile" }, { once = true, callback = setup })

vim.api.nvim_create_user_command("Snippet", function(opts)
  local ft = opts.args ~= "" and opts.args or vim.bo.filetype
  if ft == "" then
    return vim.notify("Open a file first, or pass a filetype: :Snippet cpp", vim.log.levels.WARN)
  end
  local dir = vim.fn.stdpath("config") .. "/snippets"
  local path = ("%s/%s.json"):format(dir, ft)
  vim.fn.mkdir(dir, "p")
  local existed = vim.uv.fs_stat(path) ~= nil
  if not existed then
    vim.fn.writefile({
      "{",
      '  "example": {',
      '    "prefix": "ex",',
      '    "description": "What it does",',
      '    "body": ["${1:name}(${2})", "\\t$0"]',
      "  }",
      "}",
    }, path)
  end
  vim.cmd.edit(vim.fn.fnameescape(path))
  vim.api.nvim_create_autocmd("BufWritePost", {
    buffer = 0,
    callback = function()
      if existed and package.loaded["blink.cmp"] then
        require("blink.cmp").reload("snippets")
      elseif not existed then
        vim.notify("A new snippet file is picked up after restarting Neovim", vim.log.levels.INFO)
        existed = true
      end
    end,
  })
end, {
  nargs = "?",
  complete = function()
    return vim.tbl_keys(require("ak.lang").by_ft)
  end,
  desc = "Edit personal snippets",
})
vim.keymap.set("n", "<leader>lE", "<cmd>Snippet<cr>", { desc = "Edit snippets" })
