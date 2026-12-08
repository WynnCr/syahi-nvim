local function cargo_or(cargo, plain)
  return function(ctx)
    return vim.uv.fs_stat(ctx.root_raw .. "/Cargo.toml") and ("cd {root} && " .. cargo) or plain
  end
end

return {
  filetypes = { "rust" },
  parsers = { "rust", "ron" },
  -- `rustup component add rust-analyzer rustfmt clippy` is preferred;
  -- Mason supplies rust-analyzer only if none works.
  tools = { "rust-analyzer", "codelldb", { "rustfmt", mason = false } },
  servers = {
    rust_analyzer = {
      requires = "cargo",
      settings = {
        ["rust-analyzer"] = {
          cargo = { allFeatures = true, buildScripts = { enable = true } },
          check = { command = "clippy" },
          procMacro = { enable = true },
          inlayHints = {
            closureReturnTypeHints = { enable = "with_block" },
            lifetimeElisionHints = { enable = "skip_trivial" },
          },
        },
      },
    },
  },
  formatters = { rust = { "rustfmt" } },
  run = {
    rust = {
      run = cargo_or("cargo run", "rustc --edition 2024 -g {file} -o {out} && {out}"),
      build = cargo_or("cargo build", "rustc --edition 2024 {file} -o {out}"),
      test = cargo_or("cargo test", "rustc --edition 2024 --test {file} -o {out} && {out}"),
    },
  },
  dap = function(dap, helpers)
    helpers.codelldb(dap, { "rust" }, function()
      return vim.fn.getcwd() .. "/target/debug/"
    end)
  end,
}
