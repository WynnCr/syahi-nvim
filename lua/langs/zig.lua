return {
  filetypes = { "zig", "zon" },
  parsers = { "zig" },
  -- ZLS must match your Zig version. A system zls (or one you built) is used first.
  tools = { "zls", "codelldb", { "zig", mason = false } },
  servers = {
    zls = {
      requires = "zig",
      settings = {
        zls = {
          enable_build_on_save = true,
          semantic_tokens = "partial",
          inlay_hints_show_builtin = true,
        },
      },
    },
  },
  formatters = { zig = { "zigfmt" }, zon = { "zigfmt" } },
  setup = function()
    vim.g.zig_fmt_autosave = 0
  end, -- conform formats instead
  run = {
    zig = {
      run = function(ctx)
        return vim.uv.fs_stat(ctx.root_raw .. "/build.zig") and "cd {root} && zig build run"
          or "zig run {file}"
      end,
      build = "cd {root} && zig build",
      test = "zig test {file}",
    },
  },
  dap = function(dap, helpers)
    helpers.codelldb(dap, { "zig" }, function()
      return vim.fn.getcwd() .. "/zig-out/bin/"
    end)
  end,
}
