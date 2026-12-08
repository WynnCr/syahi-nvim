# Docs sites and web projects

Written with the aerynOS website (Astro + Starlight) in mind, and it works the same
for any Astro, Vite or plain Node project.

## What is on

| File | Support |
|---|---|
| `.astro` | astro-ls (TypeScript inside included), Tree-sitter for Astro, HTML, CSS and TS |
| `.md`, `.mdx` | marksman, mdx-analyzer, front matter highlighted as YAML, spell check on |
| `.ts`, `.js` | vtsls |
| `.css`, `.html` | css and html language servers |
| `.yaml` | yamlls with SchemaStore (GitHub workflows and so on) |
| `.json`, `.toml` | jsonls (`package.json`, `tsconfig.json`), tombi (`.typos.toml`) |

Servers and parsers install the first time you open a file of that kind, or all at
once with `:LangSync`. `:SyahiCheck` tests them.

## Spelling

`typos-lsp` runs when the project has a `typos.toml` (or `.typos.toml`), reading
that project's own settings, so what the editor flags matches CI. Elsewhere only
Neovim's own spell checker is active in prose.

## Formatting

prettier and yamlfmt run on save only when the project configures them. A repository
without a prettier config is left exactly as written. To format a project anyway,
add a config file. `<leader>lf` formats on demand.

## Tasks

In a folder with a `package.json`:

| Keys | Runs |
|---|---|
| `<leader>rr` | the `dev` (or `start`) script |
| `<leader>rb` | the `build` script |
| `<leader>rt` | the `test` script; `astro check` in Astro projects |

The package manager comes from the lockfile (pnpm, bun, yarn or npm). For something
else, put a `.syahi.lua` in the project ([PROJECTS.md](PROJECTS.md)).

## Snippets

For `markdown`, `mdx` and `astro` (`<leader>lE` edits them): `fm` (front matter as
the aerynOS docs use it), `note`, `tip`, `caution`, `danger` (Starlight asides),
`mermaid`, `card`, `cards`, `aside`, `kbd`, `imp` (imports) and more.
