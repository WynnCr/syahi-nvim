# Project tasks

Put a `.syahi.lua` file in a project to change how it runs, builds, tests and
debugs. `:Project` (or `<leader>rp`) creates one at the git root.

```lua
return {
  run = "cd {root} && ./build/compositor --nested",
  build = "cd {root} && meson compile -C build",
  test = "cd {root} && meson test -C build",
  env = { WAYLAND_DEBUG = "1" },        -- tasks and debugger
  debug = {
    program = "build/compositor",       -- relative to this file
    args = { "--nested" },
    env = {},                           -- added on top of `env`
    cwd = ".",
  },
}
```

- Every field is optional. A missing task falls back to the language's default.
- A project task applies to every file below the folder.
- `{root}` is the folder holding `.syahi.lua`; `{file}`, `{dir}`, `{out}` refer
  to the current file. Values are escaped for the shell.
- For C, C++, Rust, Zig, Go and Python, `<leader>dc` lists
  `Project: <program>` among the choices. With a `build` task (yours,
  or the language's when the folder has a Cargo.toml, CMakeLists.txt, Makefile,
  meson.build or build.zig), a new session builds first and stops if the build
  fails, showing the compiler output. Set `vim.g.debug_build = false` to skip it.

## Trust

The file is code that runs on your machine. Neovim asks before using it, and
asks again whenever it changes, including after your own edits. Choose `view`,
read it, then run `:trust`. If it is not trusted, tasks do not run at all.
