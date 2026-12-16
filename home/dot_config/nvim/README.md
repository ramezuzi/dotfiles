# Neovim config (Arch port)

Ported from `~/src/nvim-pack`, which is newer than the config in
`~/src/dotfiles/nvim`.

It uses Neovim 0.13 with the native `vim.pack` plugin manager (introduced in
0.12) instead of lazy.nvim:

- Plugins live in `~/.local/share/nvim/site/pack/core/opt`
- `:PackAdd`, `:PackUpdate`, `:PackDel`, `:PackCheck` manage plugins
- Mason installs LSP servers and tools into `~/.local/share/nvim/mason`
- Treesitter parsers are installed to `~/.local/share/nvim/site/parser`
- **`:LspGuide`** opens `LSP-GUIDE.md`, a simplified beginner/advanced guide
  to the automatic language servers, keymaps, and troubleshooting
- **`:Keymaps`** (or `<leader>?`) opens `KEYMAPS.md`, the complete searchable
  reference for every user, plugin, and buffer-local keymap
- Multicursor (Neovim 0.13): `Q` toggles a cursor, `zq{motion}` places
  cursors at every motion target, `q=` toggles follow mode, `]C`/`[C` jump
  between cursors, `gQ` restores the previous session, and `CTRL-L` clears
  cursors. `<C-LeftMouse>` toggles a cursor at the click position.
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

## Neovim 0.13 defaults and conflicts

The 0.13 defaults are kept unless a plugin or local preference would hide
them:

- `Q` is Neovim 0.13's multicursor toggle. The old `Q` → `<nop>` mapping was
  removed because it was only needed when `Q` replayed the last recorded
  macro (pre-0.13 behavior).
- `CTRL-L` is the 0.13 default that clears search highlighting, updates
  diffs, and removes multicursors. `vim-tmux-navigator` also wants
  `CTRL-L` for "navigate right"; `after/plugin/tmux-navigator.lua` combines
  them: with multicursors active `CTRL-L` clears them, otherwise it
  navigates right.
- Yank highlighting uses `vim.hl.hl_op()` instead of the deprecated
  `vim.hl.on_yank()`.
- `<C-c>` is still mapped to escape/clear-search for muscle memory. That is
  a deliberate local override; use `<Esc>` to finish a multicursor edit and
  `CTRL-L` to abandon the cursors.
- `:restart` now saves and restores the session (0.13). Use `:restart!` for
  the old behavior. `<leader>re` keeps using `:restart`.
