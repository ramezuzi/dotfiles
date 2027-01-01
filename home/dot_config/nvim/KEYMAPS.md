# Neovim Keymap Reference

Complete reference for every keymap in this Neovim config, including global
user maps, buffer-local maps, and the defaults of the active plugins.

- **Leader key:** `Space`
- **Open this file from Neovim:** `:Keymaps` or `<leader>?`
- **Config root:** `~/.config/nvim`
- **Neovim:** 0.13.x, native `vim.pack`
- **Plugin manager:** `:PackAdd`, `:PackUpdate`, `:PackDel`, `:PackCheck`

> In the tables below, `<leader>` means the space bar. So `<leader>pf` means
> `Space`, then `p`, then `f`.

## Modes used in this file

| Mode | Meaning |
| --- | --- |
| `n` | Normal |
| `i` | Insert |
| `v` | Visual and Select |
| `x` | Visual only |
| `o` | Operator-pending (after `d`, `y`, `c`, etc.) |
| `c` | Command-line |
| `t` | Terminal |
| `s` | Select / snippet jump |

## Search recipes

Inside this file, use Neovim search (`/`) or grep:

```vim
" find a key
/<leader>pf

" find everything about git
/git

" find picker-local keys
/picker

" find buffer-local maps
/buffer-local
```

From a shell:

```sh
rg -n '<leader>p' ~/.config/nvim/KEYMAPS.md
rg -n 'LSP|diagnostic' ~/.config/nvim/KEYMAPS.md
rg -n 'Oil|mini.files|fff|Telescope|Snacks' ~/.config/nvim/KEYMAPS.md
```

---

## 1. Leader prefix map

A quick overview of what each `Space` prefix is for.

| Prefix | Area |
| --- | --- |
| `<leader>?` | Open this keymap reference |
| `<leader>a` | Harpoon (plugin is currently disabled) |
| `<leader>c` | Whitespace cleanup |
| `<leader>d` | Delete without yanking / delete buffer |
| `<leader>e` | mini.files explorer |
| `<leader>f` | Format file / copy file path |
| `<leader>g` | Git (Fugitive, gitsigns, branches, lazygit log) |
| `<leader>i` | LSP inlay hints |
| `<leader>l` | Lazygit / LSP virtual text |
| `<leader>m` | Format buffer or selection |
| `<leader>p` | Pickers, grep, paste |
| `<leader>r` | Restart / rename |
| `<leader>s` | Substitute / splits / SnipRun |
| `<leader>t` | Tabs / themes / todos |
| `<leader>u` | Undo tree |
| `<leader>v` | Code actions / help pages |
| `<leader>w` | Worktrees / sessions |
| `<leader>x` | Trouble diagnostics / lists / todos |
| `<leader>z` | Zathura PDF reader / TeX compile / SyncTeX forward search |

---

## 2. Core editing maps

These are defined in `lua/sethy/core/keymaps.lua` and apply everywhere.

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>re` | n | Restart Neovim (`:restart`) |
| `<leader><leader>` | n | Source the current file (`:so`) |
| `<leader>Y` | n | Yank the current line to the system clipboard (`"+Y`) |
| `<leader>s` | n | Substitute the word under the cursor across the file |
| `<leader>X` | n | Make the current file executable (`chmod +x`) |
| `<leader>u` | n | Toggle the Undo Tree |
| `<leader>f` | n | Format the buffer through LSP |
| `<leader>fp` | n | Copy the current file path to the clipboard |
| `<leader>rN` | n | Fast-rename the current file (Snacks) |
| `<leader>dB` | n | Delete or close the current buffer, with confirmation (Snacks) |
| `<leader>cw` | n | Erase trailing whitespace (mini.trailspace) |
| `<leader>d` | n, v | Delete without yanking into a register (`"_d`) |
| `<leader>p` | x | Paste over a selection without losing the yanked text (`"_dP`) |
| `<leader>?` | n | Open this keymap reference |
| `Q` | n | Toggle a multicursor at the cursor (Neovim 0.13 default) |
| `zq{motion}` | n | Place cursors at every target of the motion (e.g. `zqw`) |
| `q=` | n | Toggle multicursor follow mode |
| `]C` / `[C` | n | Jump to the next / previous multicursor |
| `gQ` | n | Restore the previous multicursor session |
| `CTRL-L` | n | Clear multicursors and search highlight; with none, navigate right |
| `<C-LeftMouse>` | n | Toggle a multicursor at the mouse click |
| `g<C-a>` | n | Insert ascending numbers at each cursor |
| `x` | n | Delete a character without yanking (`"_x`) |
| `d` | n, v | Delete without yanking (`"_d`) |
| `Y` | n | Yank to end of line (`y$`) |
| `J` | n | Join lines and keep the cursor in place (`mzJ`z`) |
| `n` / `N` | n | Next / previous search result, centered (`zzzv`) |
| `<C-c>` | n | Clear search highlighting (`:nohl`) |
| `<C-c>` | i | Escape to Normal mode |
| `<C-u>` / `<C-w>` | i | Undo-friendly delete to start of line / word |
| `J` / `K` | v | Move selected lines down / up |
| `<` / `>` | v | Indent and keep the selection |
| `p` | v | Paste without overwriting the yank register |
| `gg` | n | Open Fugitive in a new full-screen tab |
| `-` | n | Open the parent directory in Oil |
| `<leader>-` | n | Open Oil in a floating window |

> `gg` is intentionally repurposed for Fugitive. Use `1G` or `:1` to jump to
> the top of a file.

Scrolling keys (`<C-d>`, `<C-u>`, `<C-f>`, `<C-b>`, `<C-y>`, `<C-e>`, `zt`,
`zz`, `zb`) are animated smoothly by Neoscroll; see section 12.

### Multicursor (Neovim 0.13)

The built-in multicursor is active with its default keys:

| Key | Mode | Action |
| --- | --- | --- |
| `Q` | n | Toggle a cursor at the current position. Use `1Q` to add, `2Q` to remove |
| `[count]Q` | n | Add/remove instead of toggling |
| `zq{motion}` | n | Place a cursor at every target of the motion (`zqw`, `zq*`, `zqgn`, …) |
| `v{motion}zq{motion}` | x | Same, limited to the Visual range |
| `Q` | x | Place a cursor on each line of the selection at the cursor column |
| `q=` | n | Toggle follow mode: motions replay at every cursor |
| `]C` / `[C` | n | Jump to the next / previous cursor; `]CQ` removes one |
| `gQ` | n | Restore the previous cursors and primary position |
| `CTRL-L` | n | Clear all cursors in the buffer |
| `g<C-a>` | n | Insert ascending numbers at each cursor |
| `<C-LeftMouse>` | n | Toggle a cursor at the click position |
| `CTRL-C` | i | Default interrupts a cascade; this config maps it to `<Esc>` (finish/apply) |

Examples:

- `zqw` places a cursor on every word; `cwnew<Esc>` changes each word.
- `zq*` places a cursor at every match of the word under the cursor.
- `:g/pattern/normal! nQ` places a cursor at every match.
- Visual `Q` places one cursor per selected line; `I`/`A` edits all of them.
- `u` undoes the aggregate edit from all cursors atomically.

`Q` is no longer mapped to `<nop>`: the old mapping only existed because
pre-0.13 `Q` replayed the last recorded macro. If you need that old behavior,
see `:help news` (breaking changes) for the opt-in mapping.

---

## 3. Tabs, splits, and windows

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>to` | n | New tab |
| `<leader>tx` | n | Close current tab |
| `<leader>tn` | n | Next tab |
| `<leader>tp` | n | Previous tab |
| `<leader>tf` | n | Open the current file in a new tab |
| `<leader>sv` | n | Split window vertically |
| `<leader>sh` | n | Split window horizontally |
| `<leader>se` | n | Equalize split sizes |
| `<leader>sx` | n | Close current split |
| `<C-h>` | n | Move to the pane/window on the left (tmux-aware) |
| `<C-j>` | n | Move to the pane/window below (tmux-aware) |
| `<C-k>` | n | Move to the pane/window above (tmux-aware) |
| `<C-l>` | n | Clear multicursors; otherwise move to the right pane/window (tmux-aware) |
| `<C-\>` | n | Move to the previous pane/window (tmux-aware) |

`<C-h/j/k/l>` and `<C-\>` come from `vim-tmux-navigator` and work across
Neovim splits and tmux panes. `CTRL-L` is shared with Neovim 0.13's default
multicursor clearing: if any cursors are placed, it clears them instead of
navigating; press it again to navigate right.

---

## 4. File explorers

### 4.1 Oil (`oil.nvim`)

Global entry points:

| Key | Mode | Action |
| --- | --- | --- |
| `-` | n | Open the parent directory in Oil |
| `<leader>-` | n | Open Oil in a floating window |

Inside an Oil buffer (`filetype=oil`):

| Key | Action |
| --- | --- |
| `g?` | Show Oil help |
| `<CR>` | Open the file or enter the directory |
| `<C-s>` | Open in a vertical split |
| `<C-t>` | Open in a new tab |
| `<C-p>` | Preview |
| `<C-r>` | Refresh the directory |
| `<M-h>` | Open in a split |
| `-` | Go to the parent directory |
| `_` | Open the current working directory |
| `` ` `` | Change directory to the entry under the cursor |
| `g~` | Change directory for the current tab |
| `gs` | Change sort order |
| `gx` | Open the entry with an external program |
| `g.` | Toggle hidden files |
| `g\` | Toggle trash |
| `q` | Close Oil |

> `<C-h>`, `<C-l>`, and `<C-c>` are deliberately disabled inside Oil so the
> tmux/nvim pane navigation and Escape behavior keep working.

### 4.2 mini.files

Global entry points:

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>ee` | n | Toggle the mini.files explorer |
| `<leader>ef` | n | Open mini.files at the current file |

Inside a mini.files buffer:

| Key | Action |
| --- | --- |
| `q` | Close the explorer |
| `<CR>` | Enter a directory or open a file |
| `L` | Open the entry and close the explorer |
| `-` | Go out of the current directory |
| `H` | Go out of the directory and close the explorer |
| `'` | Jump to a bookmark |
| `m` | Set a bookmark |
| `<BS>` | Reset the explorer |
| `@` | Reveal the current working directory |
| `g?` | Show mini.files help |
| `=` | Synchronize the explorer with the filesystem |
| `<` | Trim the branch on the left |
| `>` | Trim the branch on the right |
| `<CR>` (visual) | Enter all selected entries |

---

## 5. Pickers and search

### 5.1 Global picker entry points

| Key | Mode | Picker | Action |
| --- | --- | --- | --- |
| `<leader>pf` | n | fff | Find files |
| `<leader>ps` | n | fff | Live fuzzy grep |
| `<leader>pgf` | n | fff | Find files in the Git root |
| `<leader>pcf` | n | fff | Find files in the Neovim config directory |
| `<leader>pr` | n | Telescope | Recent files (`oldfiles`) |
| `<leader>pWs` | n | Telescope | Find the WORD under the cursor |
| `<leader>pws` | n, x | Snacks | Grep the visual selection or word under the cursor |
| `<leader>pk` | n | Snacks | Search all keymaps |
| `<leader>ths` | n | Telescope | Theme switcher |
| `<leader>th` | n | Snacks | Pick a colorscheme |
| `<leader>vh` | n | Snacks | Help pages |
| `<leader>pt` | n | Snacks | All todo comments |
| `<leader>pT` | n | Snacks | Main todo comments (`TODO`, `FIXME`, `!`, `FORGETNOT`) |
| `<leader>gbr` | n | Snacks | Pick and switch Git branches |

### 5.2 fff picker keys

Configured in `lua/sethy/plugins/fff.lua`:

| Key | Action |
| --- | --- |
| `<C-c>` / `<Esc>` | Close the picker |
| `<CR>` | Open the selected file |
| `<C-s>` | Open in a horizontal split |
| `<C-v>` | Open in a vertical split |
| `<C-t>` | Open in a new tab |
| `<Up>` / `<C-p>` / `<C-k>` | Move selection up |
| `<Down>` / `<C-n>` / `<C-j>` | Move selection down |
| `<C-u>` | Scroll the preview up |
| `<C-d>` | Scroll the preview down |

### 5.3 Telescope picker keys

Telescope's defaults, plus this config's overrides:

| Key | Mode | Action |
| --- | --- | --- |
| `<C-n>` / `<C-p>` | i | Next / previous result |
| `<C-j>` / `<C-k>` | i | Next / previous result (config override) |
| `<CR>` | i, n | Open the selected result |
| `<C-x>` | i, n | Open in a horizontal split |
| `<C-v>` | i, n | Open in a vertical split |
| `<C-t>` | i, n | Open in a new tab |
| `<C-c>` | i | Close the picker |
| `<Esc>` | n | Close the picker |
| `<C-u>` / `<C-d>` | i, n | Scroll the preview up / down |
| `<C-f>` / `<C-k>` | i, n | Scroll the preview left / right |
| `<Tab>` / `<S-Tab>` | i, n | Toggle selection and move down / up |
| `<C-q>` | i, n | Send results to the quickfix list and open it |
| `<M-q>` | i, n | Send selected results to the quickfix list |
| `<C-l>` | i | Complete the tag |
| `<C-/>` / `<C-_>` | i | Show Telescope's which-key help |
| `<C-w>` | i | Delete the previous word |
| `<C-r><C-w>` | i | Insert the original cword |
| `<C-r><C-a>` | i | Insert the original cWORD |
| `<C-r><C-f>` | i | Insert the original file path |
| `<C-r><C-l>` | i | Insert the original line |
| `j` / `k` | n | Next / previous result |
| `H` / `M` / `L` | n | Move to top / middle / bottom |
| `gg` / `G` | n | Move to top / bottom |
| `<Down>` / `<Up>` | n | Next / previous result |
| `?` | n | Show Telescope's which-key help |

> `<C-j>` is disabled by Telescope by default (to avoid inserting newlines),
> but this config maps it to "next result" in insert mode.

### 5.4 Snacks picker keys

The Snacks picker is also used for `vim.ui.select` (code actions,
diagnostics, and other prompts).

Common input-window keys:

| Key | Mode | Action |
| --- | --- | --- |
| `<CR>` | i, n | Confirm the selection |
| `<Esc>` / `<C-c>` | i, n | Cancel and close |
| `<Tab>` / `<S-Tab>` | i, n | Select next / previous |
| `<C-n>` / `<C-p>` | i, n | Move down / up |
| `<C-j>` / `<C-k>` | i, n | Move down / up |
| `<C-u>` / `<C-d>` | i, n | Scroll the list up / down |
| `<C-b>` / `<C-f>` | i, n | Scroll the preview up / down |
| `<C-s>` | i, n | Open in a split |
| `<C-v>` | i, n | Open in a vertical split |
| `<C-t>` | i, n | Open in a new tab |
| `<C-q>` | i, n | Send to the quickfix list |
| `<C-a>` | i, n | Select all |
| `<C-g>` | i, n | Toggle live search |
| `<a-p>` | i, n | Toggle preview |
| `<a-h>` | i, n | Toggle hidden files |
| `<a-i>` | i, n | Toggle ignored files |
| `<a-r>` | i, n | Toggle regex search |
| `<a-m>` | i, n | Toggle maximize |
| `<a-w>` | i, n | Cycle windows |
| `<a-d>` | i, n | Inspect the item |
| `/` | i, n | Toggle focus between input and list |
| `?` | i, n | Toggle help |
| `q` | n | Cancel |
| `gg` / `G` | n | Jump to top / bottom |
| `<C-r><C-w>` | i | Insert the cword |
| `<C-r><C-a>` | i | Insert the cWORD |
| `<C-r><C-f>` | i | Insert the file name |
| `<C-r><C-l>` | i | Insert the line |
| `<C-r>#` | i | Insert the alternate file |
| `<C-r>%` | i | Insert the current file name |

List-window keys:

| Key | Action |
| --- | --- |
| `<CR>` | Confirm |
| `<Esc>` / `q` | Cancel |
| `j` / `k` | Move down / up |
| `<C-d>` / `<C-u>` | Scroll down / up |
| `gg` / `G` | Top / bottom |
| `zb` / `zt` / `zz` | Scroll so the item is bottom / top / center |
| `i` | Focus the input |
| `<Tab>` / `<S-Tab>` | Select next / previous |
| `?` | Toggle help |

Preview-window keys:

| Key | Action |
| --- | --- |
| `<Esc>` / `q` | Cancel |
| `i` | Focus the input |
| `<a-w>` | Cycle windows |

Source-specific keys:

| Context | Key | Action |
| --- | --- | --- |
| Buffers | `dd` | Delete the buffer |
| Buffers | `<C-x>` | Delete the buffer |
| Explorer | `<BS>` | Go up a directory |
| Explorer | `l` | Confirm / enter |
| Explorer | `h` | Close the directory |
| Explorer | `a` | Add a file or directory |
| Explorer | `d` | Delete |
| Explorer | `r` | Rename |
| Explorer | `c` | Copy |
| Explorer | `m` | Move |
| Explorer | `o` | Open with the system application |
| Explorer | `y` / `p` | Yank / paste |
| Explorer | `u` | Refresh |
| Explorer | `<C-t>` | Open a terminal |

> Press `?` inside any Snacks picker to see the exact keys for that source.

---

## 6. Git

### 6.1 Global Git maps

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>gg` | n | Open Fugitive in a new full-screen tab |
| `<leader>wl` | n | List Git worktrees |
| `<leader>wc` | n | Create a Git worktree |
| `<leader>lg` | n | Open Lazygit (Snacks) |
| `<leader>gl` | n | Open Lazygit log (Snacks) |
| `<leader>gbr` | n | Pick and switch a Git branch (Snacks) |

### 6.2 gitsigns (buffer-local)

These maps exist only in buffers attached to `gitsigns` (normal files in a
Git repository).

| Key | Mode | Action |
| --- | --- | --- |
| `]h` | n | Next hunk |
| `[h` | n | Previous hunk |
| `<leader>gs` | n, v | Stage the hunk (or selected lines) |
| `<leader>gr` | n, v | Reset the hunk (or selected lines) |
| `<leader>gS` | n | Stage the whole buffer |
| `<leader>gR` | n | Reset the whole buffer |
| `<leader>gu` | n | Undo the last staged hunk |
| `<leader>gp` | n | Preview the hunk |
| `<leader>gbl` | n | Blame the current line (full) |
| `<leader>gB` | n | Toggle current-line blame |
| `<leader>gd` | n | Diff this file |
| `<leader>gD` | n | Diff this file against `HEAD~` |
| `ih` | o, x | Select the current hunk (text object) |

### 6.3 Fugitive (buffer-local)

Global:

| Key | Mode | Action |
| --- | --- | --- |
| `gg` | n | Open Fugitive in a full-screen tab |
| `y<C-G>` | n | Yank the path of the Fugitive object under the cursor |
| `<C-R><C-G>` | c | Recall the path of the current Fugitive object |

Inside a Fugitive buffer:

| Key | Action |
| --- | --- |
| `<leader>P` | `git push` |
| `<leader>p` | `git pull --rebase` |
| `<leader>t` | Start `git push -u origin ` (finish the branch name) |
| `g?` | Show Fugitive's full keymap help |
| `s` | Stage the file or hunk |
| `X` | Discard the change |
| `I` | Add/reset interactively |
| `gI` | Edit `.git/info/exclude` |
| `dp` | Diff the file |
| `dd` | Diff-split the file |
| `dv` | Vertical diff-split the file |
| `<CR>` | Open the file or object |
| `o` | Open the object in a split |
| `gv` | Open the object in a vertical split |
| `gu` | Jump to the next unstaged/untracked file |
| `gU` | Jump to the next unstaged file |
| `cc` | Create a commit |
| `ca` | Amend the last commit |
| `czz` | Push a stash |
| `czs` | Push a stash of the index |
| `[c` / `]c` | Previous / next change |
| `[m` / `]m` | Previous / next file in the status |
| `?` | Show help |

> Fugitive creates many more buffer-local maps depending on the buffer type
> (status, commit, diff, blame, log). Press `g?` in the buffer for the exact
> list.

### 6.4 Lazygit (Snacks)

`<leader>lg` and `<leader>gl` open Lazygit in a floating terminal. Inside
Lazygit, keys are Lazygit's own, not Neovim maps. The most useful ones:

| Key | Action |
| --- | --- |
| `?` | Show all Lazygit keybindings |
| `q` | Quit |
| `j` / `k` | Move down / up |
| `<Space>` | Stage / unstage the selected item |
| `a` | Stage / unstage everything |
| `c` | Commit |
| `P` | Push |
| `p` | Pull |
| `d` | Show the diff |
| `x` | Open the menu |
| `<Esc>` | Go back |

---

## 7. LSP

### 7.1 Buffer-local LSP maps

These are created when an LSP client attaches to a buffer.

| Key | Mode | Action |
| --- | --- | --- |
| `gR` | n | Show LSP references (Telescope) |
| `gD` | n | Go to declaration |
| `gd` | n | Show LSP definitions (Telescope) |
| `gi` | n | Show LSP implementations (Telescope) |
| `gt` | n | Show LSP type definitions (Telescope) |
| `<leader>vca` | n, v | Show available code actions |
| `<leader>rn` | n | Smart rename |
| `<leader>D` | n | Show buffer diagnostics (Telescope) |
| `<leader>d` | n | Show the diagnostic on the current line |
| `K` | n | Show hover documentation |
| `<leader>rs` | n | Restart the LSP client |
| `<C-h>` | i, s | Show / hide signature help |
| `<C-s>` | i | Show signature help (Neovim 0.12 default) |
| `[d` | n | Previous diagnostic (with float) |
| `]d` | n | Next diagnostic (with float) |
| `<leader>ih` | n | Toggle inline parameter/type hints |
| `<leader>lx` | n | Toggle LSP virtual text globally |

> In an LSP buffer, `<leader>d` shows the diagnostic on the current line
> instead of the global "delete without yanking" mapping.

### 7.2 Neovim 0.12+ built-in LSP defaults

These exist globally and are not all overridden by this config:

| Key | Mode | Action |
| --- | --- | --- |
| `grn` | n | Rename symbol |
| `gra` | n, x | Code action |
| `grr` | n | References |
| `gri` | n | Implementation |
| `grt` | n | Type definition |
| `grx` | n | Run codelens |
| `gO` | n | Document symbols |
| `K` | n | Hover (buffer-local config overrides this in LSP buffers) |

### 7.3 LSP commands

| Command | Action |
| --- | --- |
| `:LspGuide` | Open `LSP-GUIDE.md` |
| `:LspInfo` | Show LSP clients attached to the current buffer |
| `:Mason` | Open the Mason UI |
| `:MasonToolsInstallSync` | Install all configured Mason tools |

---

## 8. Completion, snippets, and pairs

### 8.1 blink.cmp (insert mode)

Default preset:

| Key | Action |
| --- | --- |
| `<C-space>` | Show completion menu, or show/hide documentation |
| `<C-e>` | Cancel and close the menu |
| `<C-y>` | Accept the selected item |
| `<Up>` / `<Down>` | Previous / next item |
| `<C-p>` / `<C-n>` | Previous / next item |
| `<C-b>` / `<C-f>` | Scroll documentation up / down |
| `<Tab>` | Jump forward in a snippet |
| `<S-Tab>` | Jump backward in a snippet |
| `<C-k>` | Show / hide the signature |

Command-line preset:

| Key | Action |
| --- | --- |
| `<C-space>` | Show the command-line menu |
| `<Tab>` | Show and insert or accept the single item, then select next |
| `<S-Tab>` | Show and insert or accept the single item, then select previous |
| `<C-p>` / `<C-n>` | Previous / next item |
| `<Left>` / `<Right>` | Previous / next item |
| `<C-y>` | Accept the selected item |
| `<C-e>` | Cancel and close the menu |
| `<End>` | Hide the menu |

Sources: `lsp`, `path`, `buffer`, `snippets`. The Rust fuzzy matcher is used
when built; otherwise Blink falls back to Lua.

### 8.2 LuaSnip

Snippet navigation is integrated through Neovim 0.12+'s snippet API and Blink:

| Key | Mode | Action |
| --- | --- | --- |
| `<Tab>` | i, s | Jump to the next snippet placeholder |
| `<S-Tab>` | i, s | Jump to the previous snippet placeholder |

LuaSnip also exposes these `<Plug>` maps (used internally and by Blink):

| Mapping | Action |
| --- | --- |
| `<Plug>luasnip-expand-or-jump` | Expand a snippet or jump into it |
| `<Plug>luasnip-jump-next` | Jump to the next node |
| `<Plug>luasnip-jump-prev` | Jump to the previous node |
| `<Plug>luasnip-expand-snippet` | Expand the current snippet |
| `<Plug>luasnip-next-choice` | Next choice in a choice node |
| `<Plug>luasnip-prev-choice` | Previous choice in a choice node |
| `<Plug>luasnip-delete-check` | Remove the current snippet from the jumplist |
| `<Plug>luasnip-expand-repeat` | Repeat the last node expansion |

Friendly Snippets are loaded with `require("luasnip.loaders.from_vscode").lazy_load()`.

### 8.3 nvim-autopairs

| Key | Mode | Action |
| --- | --- | --- |
| `<CR>` | i | Confirm completion or insert a newline and expand the pair |
| `<BS>` | i | Delete both characters of an empty pair |

`<C-w>` pair deletion is disabled (`map_c_w = false`).

---

## 9. Surround (MiniSurround)

MiniSurround owns all surround mappings. `nvim-surround` is not installed.

| Key | Mode | Action |
| --- | --- | --- |
| `sa` | n, x | Add a surrounding. Example: `saiw)` or `saw)` |
| `ds` | n | Delete a surrounding. Example: `ds"` |
| `sf` | n | Find the next surrounding to the right |
| `sF` | n | Find the previous surrounding to the left |
| `sh` | n | Highlight the surrounding |
| `ca` | n | Replace a surrounding. Example: `ca"'` |
| `sfl` / `sfn` | n | Find the previous / next right surrounding |
| `sFl` / `sFn` | n | Find the previous / next left surrounding |
| `shl` / `shn` | n | Highlight the previous / next surrounding |
| `cal` / `can` | n | Replace the previous / next surrounding |
| `dsl` / `dsn` | n | Delete the previous / next surrounding |
| `sj` | n, x | Join arguments (mini.splitjoin) |
| `sk` | n, x | Split arguments (mini.splitjoin) |

Notes:

- `sa` works in Visual mode and surrounds the selection.
- Counts work: `2sa` acts on the second surrounding.
- `saiw` adds a surrounding without extra whitespace; `saw` adds it with
  whitespace.
- `:lua MiniSurround.update_n_lines()` changes the search distance manually.
- mini.splitjoin's default `gS` toggle is disabled; use `sj` to join and `sk`
  to split instead.

---

## 10. Comments (Comment.nvim)

| Key | Mode | Action |
| --- | --- | --- |
| `gc` | n, v, o | Toggle a linewise comment (operator) |
| `gcc` | n | Toggle the current line |
| `gcA` | n | Add a comment at the end of the line |
| `gcO` | n | Add a comment above the current line |
| `gco` | n | Add a comment below the current line |
| `gb` | n, v, o | Toggle a blockwise comment (operator) |
| `gbc` | n | Toggle the current block |

Examples: `gcc`, `3gcc`, `gc3j`, `gcip`, and visual `gc`.

Context-aware comment strings are provided by
`nvim-ts-context-commentstring`, so JSX/TSX/Vue and similar files comment
correctly.

---

## 11. Flash

Flash provides labeled jumps and Treesitter selections.

| Key | Mode | Action |
| --- | --- | --- |
| `s` | n, x, o | Flash jump: type a few characters, then a label |
| `S` | n, x, o | Select a Treesitter node by label |
| `r` | o | Flash remote operation (for example `dr` then a label) |
| `R` | x, o | Flash Treesitter search |
| `<C-s>` | c | Toggle labeled matches while typing `/` or `?` |
| `f` / `F` | n, x, o | Character jump with labels when there are multiple matches |
| `t` / `T` | n, x, o | Character jump before/after with labels |
| `;` / `,` | n, x, o | Repeat the last `f`/`t` jump with labels |

`/` and `?` themselves are unchanged unless you press `<C-s>` in the
command line.

---

## 12. Smooth scrolling (Neoscroll)

Neoscroll animates scrolling with a steady linear rate of about 12ms per line:

| Scroll | Approximate duration |
| --- | --- |
| Half page (`<C-d>` / `<C-u>`) | 130-150ms |
| Full page (`<C-f>` / `<C-b>`) | 260-300ms |
| Line (`<C-y>` / `<C-e>`) | 60ms |
| `zt` / `zz` / `zb` | 90ms |

Linear easing is deliberate. Neoscroll's named easings (`quadratic`, `sine`,
etc.) are ease-out curves that put a long delay on the last line (up to ~90ms
for a half page), which looks like a stutter when a terminal can only move
whole lines. Constant speed is the smoothest result a terminal can produce.

**Neovide is excluded:** when `vim.g.neovide` is set, this module returns
before setup and the scrolling keys stay native, because Neovide animates every
scroll itself. Running both would animate the same motion twice.

| Key | Mode | Action |
| --- | --- | --- |
| `<C-d>` / `<C-u>` | n, v, x | Smooth half-page down / up |
| `<C-f>` / `<C-b>` | n, v, x | Smooth full-page down / up |
| `<C-y>` / `<C-e>` | n, v, x | Smooth scroll up / down by 10% of the window |
| `zt` / `zz` / `zb` | n, v, x | Smoothly scroll the cursor line to the top / center / bottom |

`<C-d>` and `<C-u>` no longer append `zz`. Press `zz` afterwards if you want
the cursor line centered. Cursor, `scrolloff`, and end-of-file behavior match
the native commands exactly; only the motion is animated. Mouse-wheel scrolling
stays native because terminal wheel events are discrete.

---

## 13. Folding (nvim-ufo)

| Key | Mode | Action |
| --- | --- | --- |
| `zR` | n | Open all folds |
| `zM` | n | Close all folds |
| `za` | n | Toggle the fold under the cursor |
| `zo` | n | Open the fold under the cursor |
| `zc` | n | Close the fold under the cursor |
| `zO` / `zC` | n | Open / close folds recursively |
| `zj` / `zk` | n | Move to the next / previous fold |
| `[z` / `]z` | n | Move to the start / end of the current fold |
| `zi` | n | Toggle folding entirely |

Folds are provided by Treesitter first, then indentation.

---

## 14. Diagnostics, lists, and todos

### 14.1 Trouble

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>xw` | n | Toggle workspace diagnostics |
| `<leader>xd` | n | Toggle document diagnostics for the current buffer |
| `<leader>xq` | n | Toggle the quickfix list |
| `<leader>xl` | n | Toggle the location list |
| `<leader>xt` | n | Toggle todos |

Inside a Trouble buffer:

| Key | Action |
| --- | --- |
| `?` | Show help |
| `r` | Refresh |
| `R` | Toggle auto-refresh |
| `q` | Close |
| `o` | Jump to the item and close Trouble |
| `<Esc>` | Cancel |
| `<CR>` | Jump to the item |
| `<2-LeftMouse>` | Jump to the item |
| `<C-s>` | Open in a split |
| `<C-v>` | Open in a vertical split |
| `}` / `]]` | Next item |
| `{` / `[[` | Previous item |
| `dd` | Delete the item |
| `d` | Delete the item (visual) |
| `i` | Inspect the item |
| `p` | Preview the item |
| `P` | Toggle preview |
| `zo` / `zO` | Open fold / open recursively |
| `zc` / `zC` | Close fold / close recursively |
| `za` / `zA` | Toggle fold / toggle recursively |
| `zm` / `zM` | Fold more / close all folds |
| `zr` / `zR` | Fold reduce / open all folds |
| `zx` / `zX` | Update folds / update all folds |

### 14.2 Todo comments

| Key | Mode | Action |
| --- | --- | --- |
| `]t` | n | Jump to the next todo comment |
| `[t` | n | Jump to the previous todo comment |

Recognized keywords include `TODO`, `FIX`, `FIXME`, `HACK`, `WARN`,
`PERF`, `NOTE`, `TEST`, and `FORGETNOT`, plus the aliases configured in
`lua/sethy/plugins/todo-comments.lua`.

---

## 15. Formatting, Emmet, and linting

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>mp` | n, v | Format the buffer, or the selected range in Visual mode |
| `<leader>xe` | n, v | Wrap with an Emmet abbreviation |
| `<leader>l` | n | Trigger linting (nvim-lint is currently not loaded) |

Formatters configured through Conform:

- JavaScript/TypeScript/JSX/TSX/CSS/JSON: `biome-check`
- HTML/Svelte/YAML/GraphQL/Liquid: `prettier`
- Lua: `stylua`
- Markdown: `mdformat`, `markdownlint-cli2`, `markdown-toc`

---

## 16. Undo tree

Global:

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>u` | n | Toggle the Undo Tree |

Inside the Undo Tree panel:

| Key | Action |
| --- | --- |
| `?` | Toggle quick help |
| `q` | Close the panel |
| `<Tab>` | Move focus back to the editor |
| `C` | Clear the undo history (with confirmation) |
| `T` | Toggle relative timestamps |
| `D` | Toggle the diff panel |
| `=` | Set the diff marker |
| `M` | Clear the diff marker |
| `K` / `J` | Move to the next / previous undo state |
| `>` / `<` | Move to the next / previous saved state |
| `<C-r>` | Redo |
| `u` | Undo |
| `<CR>` / `<2-LeftMouse>` | Move to the selected state |

---

## 17. tmux navigation

Provided by `vim-tmux-navigator`:

| Key | Action |
| --- | --- |
| `<C-h>` | Left pane/window |
| `<C-j>` | Down pane/window |
| `<C-k>` | Up pane/window |
| `<C-l>` | Right pane/window |
| `<C-\>` | Previous pane/window |

These work whether the target is a Neovim split or a tmux pane.

---

## 18. Neovim 0.13 built-in maps worth knowing

These are Neovim defaults (not plugin maps), included because they are easy
to forget. They are active unless this config overrides them. The multicursor
keys are listed in section 2.

| Key | Mode | Action |
| --- | --- | --- |
| `gx` | n, x | Open the file path or URI under the cursor with the system handler |
| `&` | n | Repeat the last `:substitute` |
| `[a` / `]a` | n | Previous / next argument in the argument list |
| `[A` / `]A` | n | First / last argument |
| `[b` / `]b` | n | Previous / next buffer |
| `[B` / `]B` | n | First / last buffer |
| `[q` / `]q` | n | Previous / next quickfix entry |
| `[Q` / `]Q` | n | First / last quickfix entry |
| `[l` / `]l` | n | Previous / next location-list entry |
| `[L` / `]L` | n | First / last location-list entry |
| `[t` / `]t` | n | Previous / next tag (note: `]t` is todo-comments here) |
| `[T` / `]T` | n | First / last tag |
| `[<C-L>` / `]<C-L>` | n | Previous / next file in the location list |
| `[<C-Q>` / `]<C-Q>` | n | Previous / next file in the quickfix list |
| `[<C-T>` / `]<C-T>` | n | Previous / next tag file |
| `[D` / `]D` | n | First / last diagnostic in the buffer |
| `<C-W>d` / `<C-W><C-D>` | n | Show the diagnostic under the cursor |
| `[ ` / `] ` | n | Add an empty line above / below |
| `g%` | n, x, o | Jump to the previous matching bracket (matchit) |
| `an` / `in` | x, o | Select the parent / child Treesitter node |
| `]n` / `[n` | x | Next / previous Treesitter node |
| `]N` / `[N` | x | Next / previous sibling node |
| `*` / `#` | x | Search for the selected text forward / backward |
| `%` | n, x, o | Jump to the matching bracket (matchit) |
| `[%` / `]%` | n, x, o | Jump to the previous / next matching bracket |
| `a%` | x | Select the matching bracket text object |

> `]t` is overridden by this config's todo-comments mapping. Use `:tnext` if
> you need the tag jump.

---

## 19. Commands cheat sheet

| Command | Action |
| --- | --- |
| `:Keymaps` | Open this keymap reference |
| `:PackAdd` | Add a plugin |
| `:PackUpdate` | Update installed plugins |
| `:PackDel` | Remove a plugin |
| `:PackCheck` | Check the plugin lockfile/state |
| `:LspGuide` | Open the LSP guide |
| `:LspInfo` | Show LSP clients for the current buffer |
| `:Mason` | Open Mason |
| `:MasonToolsInstallSync` | Install all Mason tools |
| `:Git` | Open Fugitive |
| `:UndotreeToggle` | Toggle the undo tree |
| `:Trouble` | Open Trouble |
| `:Oil` | Open Oil |
| `:SnipRun` | Run the current selection or file |
| `:Telescope` | Open Telescope |
| `:TSInstall` | Install Treesitter parsers |
| `:TSUpdate` | Update Treesitter parsers |
| `:checkhealth` | Run Neovim health checks |
| `:RenderMarkdown` | Toggle render-markdown |
| `:ColorizerToggle` | Toggle color highlighting |
| `:ZathuraOpen [file]` | Open a PDF (or the current TeX file's sibling PDF) in Zathura |
| `:ZathuraCompile` | Compile the current TeX file with SyncTeX (`tectonic --synctex`) |
| `:ZathuraForward` | Forward search from the current TeX line to Zathura |
| `:restart` | Restart Neovim and restore the session (0.13) |
| `:restart!` | Restart without restoring the session (old behavior) |
| `:packupdate` / `:packdel` | Neovim 0.13 built-in plugin update/remove (lowercase; the uppercase `:Pack*` commands above are config wrappers) |

---

## 20. Plugin defaults and special notes

### SnipRun

| Mapping | Mode | Action |
| --- | --- | --- |
| `<leader>sr` | v | Run the selected code |
| `<leader>sf` | n | Run the whole file |
| `<Plug>SnipRun` | n, v | Run the current selection/file |
| `<Plug>SnipRunOperator` | n | Run the text object that follows |
| `<Plug>SnipInfo` | n | Show SnipRun information |
| `<Plug>SnipReset` | n | Reset SnipRun |
| `<Plug>SnipClose` | n | Close SnipRun output |
| `<Plug>SnipReplMemoryClean` | n | Clear the REPL memory |

### Neoscroll

Scrolling runs at a steady linear rate of about 12ms per line (roughly 140ms
for a half page), so it is fast and has no slow tail. Neovide animates pixels
with a critically damped spring, but a terminal only scrolls whole lines;
Neoscroll's ease-out curves would spend up to ~90ms on the final line and look
like a stutter, so linear is the smoothest choice here.

Neoscroll is skipped when `vim.g.neovide` is set. Neovide has its own
pixel-level animation, so the scrolling keys stay native there to avoid
double-animating the same motion.

- `<C-d>`, `<C-u>`, `<C-b>`, `<C-f>` move the cursor as well as the window.
- `<C-y>` and `<C-e>` scroll without moving the cursor.
- `zt`, `zz`, `zb` animate the cursor line into place.
- Cursor, `scrolloff`, and end-of-file behavior match the native commands.
- Mouse wheel scrolling is unchanged; terminal wheel events are discrete.
- Neoscroll temporarily takes over the scrolling keys, so macros recorded with
  these keys replay more slowly. Use `:NeoscrollEnablePM` for a faster
  performance mode.

### Comment.nvim

`gc` and `gb` are operators, so they combine with motions and text objects:
`gcj`, `gcip`, `gb2j`, and so on.

### MiniSurround

The suffix letters are:

- `l` = search the previous surrounding
- `n` = search the next surrounding

So `dsl` deletes the previous surrounding and `sfn` finds the next right
surrounding.

### nvim-ufo

Folds are Treesitter-first and fall back to indentation. `zR` and `zM` are
the plugin's own maps; the rest are Neovim's standard fold commands.

### vim-tmux-navigator

The `<C-h/j/k/l>` maps are shared with tmux. The plugin detects whether the
next pane is a tmux pane or a Neovim split and moves accordingly.

### Other plugin maps

| Mapping | Mode | Action |
| --- | --- | --- |
| `<Plug>PlenaryTestFile` | n | Run the current file as a Plenary test |
| `<Plug>(fzf-normal)` | n | Leave fzf terminal insert mode |
| `<Plug>(fzf-insert)` | n, t | Enter fzf terminal insert mode |

These are low-level `<Plug>` mappings. Normal editing does not require them;
they are listed so a search for "every mapping" is complete.

---

## 21. Inactive or removed maps

These mappings exist in some plugin files but are **not active** because the
plugin is not loaded, or the feature was replaced.

| Key | Status | Reason |
| --- | --- | --- |
| `<leader>a` | Inactive | Harpoon is not loaded |
| `<C-e>` | Inactive | Harpoon quick menu is not loaded |
| `<C-y>`, `<C-i>`, `<C-n>`, `<C-s>` | Inactive | Harpoon file slots are not loaded |
| `<C-S-P>`, `<C-S-N>` | Inactive | Harpoon previous/next are not loaded |
| `<leader>wr`, `<leader>ws` | Inactive | auto-session is not loaded |
| `<leader>l` | Inactive | nvim-lint is not loaded |
| `sn` | Not mapped | MiniSurround's `update_n_lines` has no default mapping in this version |
| `ds` (nvim-surround) | Removed | MiniSurround owns `ds` |
| `sa` (nvim-surround) | Removed | MiniSurround owns `sa` |

> Harpoon is installed only as a commented-out entry in `pack.lua`. If you
> re-enable it, the Harpoon maps listed above become active again.

---

## 22. Key index by first key

| First key | Where to look |
| --- | --- |
| `Space` | Sections 1-6 (all `<leader>` maps) |
| `s` | Flash, MiniSurround, splitjoin, SnipRun |
| `S` | Flash Treesitter selection |
| `g` | Git, LSP, Comment, Fugitive, built-ins |
| `z` | Folding, smooth scrolling (`zt`/`zz`/`zb`) |
| `[` / `]` | Diagnostics, todos, hunks, built-in lists |
| `Q` | Multicursor toggle |
| `<C-h/j/k/l>` | tmux/window navigation (`<C-l>` clears cursors first) |
| `<C-\>` | Previous tmux/window pane |
| `<C-d>` / `<C-u>` | Smooth half-page scroll (Neoscroll); preview scrolling in pickers |
| `<C-f>` / `<C-b>` | Smooth full-page scroll (Neoscroll) |
| `<C-y>` / `<C-e>` | Smooth line scroll (Neoscroll) |
| `<C-s>` | Signature help in insert, Flash toggle in cmdline |
| `<C-c>` | Escape in insert, clear search in normal |
| `<Tab>` | Snippet jump / picker selection |
| `<CR>` | Confirm / autopairs / picker open |
| `<Esc>` | Picker close / mode change |

---

## 23. PDF reading and SyncTeX (Zathura)

Zathura uses `~/.config/zathura/zathurarc` (Rose Pine theme, dark recolored
pages, love/gold search highlights, Vim-style visual selection, clipboard
copy) and is the default PDF handler.

| Key / action | Mode | Action |
| --- | --- | --- |
| `<leader>zo` | n | Open the PDF under the cursor / beside the current TeX file in Zathura; falls back to a picker of PDFs under the cwd. Works from Oil too. |
| `<leader>zf` | n | SyncTeX forward search: save the TeX buffer, compile with `tectonic --synctex` if the PDF/synctex data is missing or stale, then jump Zathura to the current line/column. |
| `<leader>zc` | n | Compile the current TeX file with SyncTeX data only. |
| `Ctrl+Click` in Zathura | Zathura | Inverse SyncTeX: run `zathura-nvim-edit` to open the source file at the clicked position in the running Neovim instance. |
| `/` or `?` | Zathura | Search forward / backward (incremental); `n` / `N` jump between matches. |
| `x` | Zathura | Clear search highlights (`nohlsearch`). |
| `v` / `V` | Zathura | Vim-style visual text selection; `y` copies to clipboard. |
| `Shift+drag` | Zathura | Freehand highlighter region (highlight colour). |
| `s` / `a` | Zathura | Fit width / best fit. |
| `j`/`k`/`h`/`l`, `Ctrl-d`/`Ctrl-u`, `Ctrl-f`/`Ctrl-b`, `Space` | Zathura | Vim-style scrolling; `J`/`K` previous/next page. |
| `Tab` | Zathura | Toggle document index. |

Commands: `:ZathuraOpen [file]`, `:ZathuraCompile`, `:ZathuraForward`.
The inverse-search helper is `~/.local/bin/zathura-nvim-edit`; it finds the
running Neovim server automatically (preferring one that already has the
source file open). Zathura's `--find=TEXT` can also be used from the shell.

---

*Last updated for the Arch port in `~/src/dotfiles-arch`. If you add a map,
add it here too. `:Keymaps` opens this file at any time.*
