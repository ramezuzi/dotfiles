# Neovim config (Arch port)

Ported from `~/src/nvim-pack`, which is newer than the config in
`~/src/dotfiles/nvim`.

It uses Neovim 0.12's native `vim.pack` plugin manager instead of lazy.nvim:

- Plugins live in `~/.local/share/nvim/site/pack/core/opt`
- `:PackAdd`, `:PackUpdate`, `:PackDel`, `:PackCheck` manage plugins
- Mason installs LSP servers and tools into `~/.local/share/nvim/mason`
- Treesitter parsers are installed to `~/.local/share/nvim/site/parser`
- **`:LspGuide`** opens `LSP-GUIDE.md`, a simplified beginner/advanced guide
  to the automatic language servers, keymaps, and troubleshooting
- **`:Keymaps`** (or `<leader>?`) opens `KEYMAPS.md`, the complete searchable
  reference for every user, plugin, and buffer-local keymap
- Flash: `s` jumps by label, `S` selects Treesitter nodes, `<C-s>` toggles
  labeled matches during `/` or `?` search
- Neoscroll: smooth, Neovide-style scrolling for `<C-d>`, `<C-u>`, `<C-f>`,
  `<C-b>`, `<C-y>`, `<C-e>`, `zt`, `zz`, and `zb` (linear animation at about
  12ms per line, so a half page lands in roughly 140ms). Skipped inside
  Neovide, which animates scrolling itself.
- SnipRun: visual `<leader>sr` runs the selection; `<leader>sf` runs the file
- The installer builds the optional native helpers when missing: LuaSnip
  `jsregexp`, blink.cmp's Rust fuzzy matcher, and the SnipRun backend

Linux-specific changes:

- `~/Library` image path replaced with `~/Pictures`
- the `fff` "find in dir" keymap now uses `vim.fn.stdpath("config")`
- the `fff` build hook is scoped to the `fff.nvim` package and fails safely
