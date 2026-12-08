# Git

| Keys | |
|---|---|
| `]h` `[h` · `<leader>gs` `gr` `gS` `gR` | hunks: move, stage, reset, stage / reset the buffer |
| `<leader>gp` `gb` `gB` `gd` `gw` `gq` | preview hunk, blame line, inline blame, diff, word diff, hunks to quickfix |
| `<leader>gc` · `gC` | commit · amend, in a floating editor (`:Commit [args]`) |
| `<leader>gl` `gt` `gk` `gz` | log, status, branches, stash |
| `<leader>gf` · `gL` | history of this file · of the selected lines |
| `<leader>gD` | diff against HEAD |
| `<leader>go` · `gy` | open on the remote · copy a permalink (works on a visual selection) |
| `<leader>gP` · `gF` | push · pull (fast-forward only) |
| `<leader>gg` | lazygit |
| `:Git <args>` | run any git command in the repository and show the result |

## Commit messages

`:Commit` runs `git commit -v` in a floating terminal. The message opens in a nested
Neovim with this config: spell checking, guides at 50 and 72 columns, and snippets
(`break`, `coauth`, plus friendly-snippets' `feat`, `fix`, ...). `:wq` commits,
`:cq` aborts.

## Merge conflicts

Files with conflict markers are highlighted (ours, base, theirs) and get
`]x` / `[x` to move between conflicts. With the cursor inside one:

| Keys | |
|---|---|
| `<leader>gxo` | keep ours |
| `<leader>gxt` | keep theirs |
| `<leader>gxb` | keep both |
| `<leader>gxB` | keep the base (diff3 style) |
| `<leader>gxn` | keep neither |

`<leader>gX` (`:Conflicts`) lists every unmerged file in the quickfix list.
