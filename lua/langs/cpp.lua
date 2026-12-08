-- C and C++
local clang_format_style = "{BasedOnStyle: LLVM, IndentWidth: 4, ColumnLimit: 100, PointerAlignment: Left}"
local warn = "-Wall -Wextra -Wshadow"
local cmake =
  "cmake -S {root} -B {root}/build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && cmake --build {root}/build -j"

return {
  filetypes = { "c", "cpp" },
  parsers = { "c", "cpp", "cmake", "make", "doxygen" },
  tools = { "clangd", "clang-format", "codelldb" },
  servers = {
    clangd = {
      -- Used only for files with no compile_commands.json or compile_flags.txt.
      init_options = { fallbackFlags = { "-Wall", "-Wextra", "-Wshadow" } },
      cmd = {
        "clangd",
        "--background-index",
        "--clang-tidy",
        "--completion-style=detailed",
        "--header-insertion=iwyu",
        "--function-arg-placeholders=1",
        "--fallback-style=llvm",
      },
    },
  },
  formatters = { c = { "clang-format" }, cpp = { "clang-format" } },
  formatter_config = {
    ["clang-format"] = {
      -- A project's .clang-format always wins; otherwise use the style above.
      prepend_args = function(_, ctx)
        local found = vim.fs.find({ ".clang-format", "_clang-format" }, { upward = true, path = ctx.dirname })
        return found[1] and {} or { "--style=" .. clang_format_style }
      end,
    },
  },
  run = {
    c = {
      run = "cc -std=c23 -g " .. warn .. " {file} -o {out} -lm && {out}",
      build = function(ctx)
        return vim.uv.fs_stat(ctx.root_raw .. "/CMakeLists.txt") and cmake or "make -C {root}"
      end,
    },
    cpp = {
      run = "c++ -std=c++23 -g " .. warn .. " {file} -o {out} && {out}",
      build = function(ctx)
        return vim.uv.fs_stat(ctx.root_raw .. "/Makefile")
            and not vim.uv.fs_stat(ctx.root_raw .. "/CMakeLists.txt")
            and "make -C {root}"
          or cmake
      end,
      test = "ctest --test-dir {root}/build --output-on-failure",
    },
  },
  dap = function(dap, helpers)
    helpers.codelldb(dap, { "c", "cpp" }, function()
      return vim.fn.getcwd() .. "/build/"
    end)
  end,
}
