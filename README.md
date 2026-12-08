# syahi

A Neovim 0.12 configuration on the built-in `vim.pack`, with its own colourscheme,
statusline, start screen and language engine.

## Install

```sh
mv ~/.config/nvim ~/.config/nvim.bak            # if you have one
mv ~/.local/share/nvim ~/.local/share/nvim.bak  # recommended when switching configs
mv ~/.local/state/nvim ~/.local/state/nvim.bak
unzip syahi-nvim.zip -d ~/.config                # creates ~/.config/nvim
nvim
```

The first launch clones the plugins at the pinned revisions. Language servers and
parsers install the first time you open a file of that language, or all at once with
`:LangSync`. Restart once afterwards (`:restart`).

### Requirements

| Needed | For |
|---|---|
| `git`, `curl`, `tar`, `unzip`, `gzip` | plugins and Mason |
| a C compiler | tree-sitter parsers |
| a Nerd Font set in your terminal | icons |
| `rg`, `fd` | search and file picker |
| `wl-clipboard` | system clipboard on Wayland |
| `node` | JSON language server (also bash, web, TypeScript) |
| `go` | gopls and Go tools |
| `zig` | Zig; ZLS must match its version |
| `rustup component add rust-analyzer rustfmt clippy` | Rust |
| `lazygit` (optional) | `<leader>gg` |

`tree-sitter` CLI is fetched by Mason if missing. Check everything with `:checkhealth ak`.

## Languages

| Language | Server | Format | Lint | Debug |
|---|---|---|---|---|
| C / C++ | clangd + clang-tidy | clang-format | clang-tidy | codelldb |
| Go | gopls | goimports, gofumpt | golangci-lint | delve |
| Rust | rust-analyzer + clippy | rustfmt | clippy | codelldb |
| Zig | zls | zig fmt | zls | codelldb |
| JSON | jsonls + SchemaStore | jsonls | | |
| TOML | tombi | tombi | tombi | |
| KDL | kdl-lsp (optional, `cargo install kdl-lsp`) | kdlfmt | `niri validate` | |
| Lua | lua_ls | stylua | | |
| Markdown / MDX | marksman, mdx-analyzer, typos-lsp | prettier* | | |
| Astro | astro-ls, typos-lsp | prettier* | | |
| TypeScript / JS | vtsls | prettier* | | |
| HTML / CSS | vscode-langservers | prettier* | | |
| YAML | yamlls + SchemaStore | yamlfmt* | | |

\* Only where the project configures it (a prettier config, a `.yamlfmt`), so other people's repositories are never rewritten. `typos-lsp` only runs in projects with a `typos.toml`. Projects with a `package.json` get `<leader>rr` / `rb` / `rt` from its scripts, using the package manager of the lockfile ([docs/WEB.md](docs/WEB.md)).

Ready to switch on with `:LangAdd <name>`: bash, cmake, docker, nix, python, qml, typst.
Anything else: `:LangAdd <filetype>`. See [docs/LANGUAGES.md](docs/LANGUAGES.md).

## Keys

Leader is `Space`. Press it and wait for the key guide.

| Keys | Action |
|---|---|
| `jk` / `jj` | leave insert mode |
| `<leader><space>`, `<leader>/`, `<leader>,` | smart find, grep, buffers |
| `<leader>e`, `-` | explorer tree, edit directory as text |
| `<CR>` | jump to any character on screen |
| `S-h` / `S-l` | previous / next buffer |
| `C-h/j/k/l` | move between windows |
| `C-/` | terminal |
| `gd` `grr` `gri` `grt` `K` | definition, references, implementations, type, hover |
| `<leader>la` `ln` `lf` `ls` | code action, rename, format, symbols |
| `<leader>lh` | C/C++ source ↔ header |
| `<leader>rr` `rb` `rt` `rl` | run, build, test, repeat |
| `<leader>rp` | create or edit the project tasks file ([docs/PROJECTS.md](docs/PROJECTS.md)) |
| `<leader>db` `dc` `do` `di` `dO` `du` | breakpoint, continue, step over/in/out, view |
| `<leader>g…` | git: hunks, blame, diff, history, commit, branches, remote links, conflicts ([docs/GIT.md](docs/GIT.md)) |
| `<leader>lE` | edit your snippets for this filetype (`:Snippet`) |
| `<leader>lb` | generate `compile_commands.json` for clangd (`:CompileDb`) |
| `<leader>uc` | breadcrumbs on/off |
| `<leader>fp` · `:Projects` | switch to another saved project session (also `p` on the dashboard) |
| `<leader>ub` `ut` `uf` `uh` `uv` `uz` `uu` | light/dark, transparency, format on save, inlay hints, diagnostic lines, zen, undo tree |
| `gsa` `gsd` `gsr` | add, delete, replace surrounding |
| `]f` `[f` · `]h` `[h` · `]d` `[d` | functions, git hunks, diagnostics |
| `af` `if` `ac` `ic` `aa` `ia` | function, class, argument text objects |

Completion: `<CR>` accepts a selected item, `Tab` / `S-Tab` move, `C-Space` opens.

## Completion

Sources, in order of weight: language server, file paths (`./`, `../`, `~/`, `/`),
project paths (`src/`, `assets/` as written in CMake, Cargo.toml, KDL), snippets,
then words from the buffer when nothing else answers. `<Tab>` / `<S-Tab>` select and
jump through snippet fields, `<CR>` accepts. Bundled snippets come from
friendly-snippets; yours live in `snippets/<filetype>.json` (VSCode format) and win
over a bundled snippet with the same trigger.

## Maintaining

| Command | Does |
|---|---|
| `:PackUpdate` | review plugin changes; `:w` applies, `:q` cancels |
| `:PackRestore` | go back to the lockfile (after `git checkout nvim-pack-lock.json`) |
| `:PackClean` | delete undeclared plugins |
| `:LangInfo` / `:LangSync` | status / install missing |
| `:SyahiCheck` | open a sample file per language and report parser, highlighting, server and formatter |
| `:Mason` | manage external tools |

Keep the folder in git, including `nvim-pack-lock.json`.
Machine-specific tweaks go in `lua/local.lua` (git-ignored).

## Layout

```
init.lua              load order
colors/syahi.lua       colourscheme entry
lua/ak/               options, keymaps, pack, LSP, UI, plugins, tools
lua/langs/            enabled languages, one file each
catalog/              languages ready for :LangAdd
```
