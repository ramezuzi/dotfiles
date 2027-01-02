# Arch Linux dotfiles (chezmoi)

Arch Linux dotfiles managed with **chezmoi**. This repository targets Arch
Linux only; there is no macOS configuration in it.

- The source state lives in `home/`; `.chezmoiroot` points chezmoi at it.
- The desktop is the **DWM/X11** session: Polybar, Rofi, Dunst, Picom,
  Nautilus, st and xterm. A second, **sxwm/X11** session keeps the
  same keymap but drops the bar entirely: every bar widget becomes a dmenu
  menu. Both sets of sources live in `x11/`.

## Install

On a new Arch machine, clone this repo and run the installer:

```bash
git clone <your-repo-url> ~/src/dotfiles-arch
cd ~/src/dotfiles-arch
chmod +x install.sh
./install.sh
```

`install.sh` must be run as your normal user (it calls `sudo` itself, so do not
run it with `sudo`). It:

- installs every official-repo package the dotfiles need (shell, terminals,
  Neovim, tmux, MPD, audio stack, fonts, language runtimes, build tools)
- installs the ly login manager, portals and brightness tools
- builds and installs the X11 sessions from `x11/`: dwm, patched
  st, patched xterm, and sxwm, with the matching Polybar/Rofi/Dunst/Picom
  setup for DWM and a dmenu-only, no-bar setup for sxwm
- bootstraps `paru` from `paru-bin` if no AUR helper exists (no `yay` needed)
- installs the AUR packages the configs use
- configures Zathura as the default PDF reader
- points chezmoi at this checkout and applies every dotfile
- installs Oh My Zsh, tpm and tmux plugins, Neovim plugins/LSP servers, Mermaid
  support, and the tldr cache
- creates runtime dirs, enables MPD and `ly@tty1.service`, and finishes with
  next steps

The exact package lists live in `packages.txt`. Base-system packages (kernel,
firmware, bootloader, NetworkManager, hardware drivers) are deliberately not
installed; the Arch install handles those. The DWM/X11 session and the login
manager are installed by this repo.

Useful flags:

```bash
./install.sh --no-packages   # only apply dotfiles (packages already installed)
./install.sh --no-dotfiles   # only install packages
./install.sh --no-aur        # skip paru and AUR packages
```

On the first run, pre-existing files that this repo manages (for example a
skeleton `~/.zshrc`) are moved to `<path>.pre-dotfiles.<timestamp>`. Re-running
the installer does not re-back them up.

### No sudo?

Run the user-space bootstrap first:

```bash
./bootstrap-user.sh
```

It installs the same CLI tools (including `chezmoi`) into a private pacman root
at `~/.local/archroot`, puts wrappers in `~/.local/bin`, and fetches the AUR-only
tools from their upstream releases. The wrappers automatically defer to the real
`/usr/bin/<tool>` once `install.sh` installs the system package, so you can run
both in either order.

## Daily use with chezmoi

The installer writes `~/.config/chezmoi/chezmoi.toml` with:

```toml
sourceDir = "/home/<you>/src/dotfiles-arch"
```

That means plain `chezmoi` commands work from anywhere. The source of truth is
always `home/` in this repo; the files under `$HOME` are copies written by
chezmoi.

| Task | Command |
| --- | --- |
| Preview differences | `chezmoi diff` |
| Apply source to `$HOME` | `chezmoi apply` |
| See what is managed | `chezmoi managed` |
| Status of managed files | `chezmoi status` |
| Edit a file in the source | `chezmoi edit ~/.zshrc` |
| Add a new file to the source | `chezmoi add ~/.config/foo` |
| Shell in the source directory | `chezmoi cd` |
| Re-read an edited live file | `chezmoi re-add ~/.zshrc` |

Editing `~/.config/nvim/init.lua` directly edits the applied copy, not the
repo. Use `chezmoi edit ~/.config/nvim/init.lua`, or `chezmoi cd` and edit the
file in `home/dot_config/nvim/`, then run `chezmoi apply`.

## Source layout

Chezmoi encodes file names in the source tree:

- `home/dot_zshrc` is applied as `~/.zshrc`
- `home/dot_config/nvim/` is applied as `~/.config/nvim/`
- `home/dot_config/nvim/dot_luarc.json` is applied as `~/.config/nvim/.luarc.json`
- `home/scripts/executable_fzf-git.sh` is applied as an executable `~/scripts/fzf-git.sh`

Rules used here:

| Attribute | Meaning |
| --- | --- |
| `dot_` | The target name starts with a dot |
| `executable_` | The target file gets executable permissions |
| `.chezmoiroot` | Tells chezmoi the source tree is `home/` |

`install.sh`, `bootstrap-user.sh`, `packages.txt`, and this README sit
outside the source tree, so chezmoi ignores them.

## What maps to what

| Source | Target | Arch package(s) | Notes |
| --- | --- | --- | --- |
| `home/dot_zshrc`, `home/dot_zprofile`, `home/dot_config/zsh` | `~/.zshrc`, `~/.zprofile`, `~/.config/zsh` | `zsh`, `zsh-autosuggestions`, `zsh-syntax-highlighting`, `zsh-vi-mode` (AUR), `carapace-bin` (AUR), `fnm`, `starship`, `zoxide`, `atuin`, `fzf`, `eza` | Homebrew paths removed; Carapace completions enabled; block cursor in all vi modes; eza aliases include icons, octal permissions, and Git status. |
| `home/dot_config/nvim` | `~/.config/nvim` | `neovim`, `ripgrep`, `fd`, `nodejs`, `python`, `go`, `rust`, `tree-sitter`, `unzip`, `tectonic`, `zathura`, `zathura-pdf-poppler` | Native `vim.pack` (Neovim 0.13); automatic Mason LSPs for common languages; built-in multicursor enabled, Oil/devicons, Flash, SnipRun, Neoscroll, and quiet one-time LSP-ready notifications. `:LspGuide` explains the setup. `tectonic` renders LaTeX math in markdown and compiles TeX for Zathura (`<leader>zc`), `<leader>zf` SyncTeX forward search, `<leader>zo` opens PDFs in Zathura. |
| `home/dot_config/zathura`, `home/dot_local/bin/executable_zathura-nvim-edit` | `~/.config/zathura`, `~/.local/bin/zathura-nvim-edit` | `zathura`, `zathura-pdf-poppler`, `libsynctex`, `poppler` | Rose Pine PDF reader (recolored dark pages, love/gold search highlights, vim-style visual mode and clipboard); Ctrl+Click in a synced PDF jumps back to the matching line in the running Neovim via the inverse-SyncTeX helper. `install.sh` sets Zathura as the default PDF handler. |
| `home/dot_config/tmux` | `~/.config/tmux` | `tmux`, `fzf`, `gum`, `sesh-bin` (AUR), `yazi`, `lazygit`, `rmpc` | tpm plugins moved to `~/.local/share/tmux/plugins` so they do not pollute the repo. |
| `home/dot_config/starship` | `~/.config/starship` | `starship` | Unchanged. |
| `home/dot_config/fastfetch` | `~/.config/fastfetch` | `fastfetch`, `chafa`, `imagemagick`, `python` | Rotating real-photo logo. Module formats are compacted to 44 columns so the photo sits beside the info; the wrapper fits the photo to the terminal and image aspect ratio. |
| `home/dot_local/bin/executable_fastfetch` | `~/.local/bin/fastfetch` | `fastfetch`, `imagemagick`, `python` | Wrapper around `/usr/bin/fastfetch`: plain `fastfetch` cycles through every regular file in `~/Pictures/fastfetch` (extension or not) in sorted order, wrapping around at the end. It shows the real photo with the terminal's native image protocol — kitty graphics in kitty/WezTerm/Ghostty, iTerm2 inline images in iTerm2, sixel in sixel-capable terminals, and tmux passthrough (including a PTY bridge for kitty graphics/kitty clients so the photo is not cleared) inside tmux — fitted to the terminal cell aspect and the fastfetch info height so the info stays beside the photo and the output ends with the info. Alacritty has no image protocol of its own, so there the wrapper falls back to fastfetch's truecolor sextant/chafa rendering of the same photo (st and xterm render it natively via SIXEL). The sxwm **Fastfetch** dmenu pins one photo in `~/.config/fastfetch/photo`; **Cycle all photos** removes the pin. Explicit `--logo`/`-l` overrides and informational flags pass straight through. |
| `home/dot_config/atuin` | `~/.config/atuin` | `atuin` | Unchanged. |
| `home/dot_config/alacritty` | `~/.config/alacritty` | `alacritty` | Added the missing Rosé Pine theme; `Command` keys became `Super`; macOS blur removed. |
| `home/dot_config/ghostty` | `~/.config/ghostty` | `ghostty` | macOS titlebar/blur/option-as-alt options removed; super keybind became ctrl. |
| `home/dot_config/kitty` | `~/.config/kitty` | `kitty` | Mirrors the Ghostty config: same Rosé Pine theme, font, padding, block cursor, ctrl+space leader, and split/tab keys. |
| `home/dot_config/wezterm` | `~/.config/wezterm` | `wezterm` | `/Library/Fonts`, macOS blur removed; Wayland enabled. |
| `home/dot_config/superfile` | `~/.config/superfile` | `superfile` | Editor changed from the `nvim-pack` appname to plain `nvim`. |
| `home/dot_config/lazyfile`, `home/dot_config/eza` | `~/.config/lazyfile`, `~/.config/eza` | `eza`; lazyfile binary installed by `install.sh` (upstream release; no AUR package) | lazyfile uses the Oil key scheme (Enter edits files in nvim) and the `lf` alias; eza carries the icon theme. |
| `home/dot_config/mpd`, `home/dot_config/systemd/user/mpd.service` | `~/.config/mpd`, `~/.config/systemd/user/mpd.service` | `mpd`, `mpc`, `rmpc` | macOS CoreAudio output replaced with PulseAudio/PipeWire; DB/log/state moved to `~/.local/share/mpd`; user service added and enabled. |
| `home/dot_config/rmpc` | `~/.config/rmpc` | `rmpc` | Unchanged. |
| `home/scripts` | `~/scripts` | `fd`, `fzf`, `bat`, `zoxide`, `eza` | Sessionizer search paths changed to `~/src`, `~/Projects`, `~/dev`, `~/Documents`; added PipeWire audio/mic switchers. |
| `home/dot_config/zed` | `~/.config/zed` | `zed` | Unchanged. |
| `home/dot_config/workmux` | `~/.config/workmux` | `workmux-bin` (AUR) | Unchanged. |
| `home/dot_config/herdr` | `~/.config/herdr` | `herdr-bin` (AUR) | macOS paths removed; `open` became `xdg-open`; audio/mic quick actions rewritten for PipeWire; added `executable_status.sh`. |
| `home/dot_config/dwm`, `home/dot_config/rofi` | `~/.config/dwm`, `~/.config/rofi` | `polybar` `picom` `rofi` `dunst` `feh` `nautilus` `i3lock` `xdotool` `wmctrl` | X11 session config: flat 28 px bar, Rofi theme, Dunst OSDs, Picom rules and helper scripts. `~/.config/dwm/wallpaper` is runtime state. |
| `home/dot_config/sxwmrc`, `home/dot_config/sxwm` | `~/.config/sxwmrc`, `~/.config/sxwm` | `dmenu` `picom` `dunst` `feh` `nsxiv` `nautilus` `i3lock` `xdotool` `wmctrl` `playerctl` | No-bar X11 session: sxwm keymap (`Super+Return` opens Ghostty, `Super+Shift+Return` st), dmenu control center for every bar widget (Back/Esc walks back out to the main menu; the Wallpaper and Fastfetch menus open a thumbnail grid of every photo via `imgpick.sh`/nsxiv — arrows to move, Enter to pick, then fill/fit/stretch/center/tile set options), Dunst/Picom configs. `~/.config/sxwm/wallpaper` and `wallpaper-mode` are runtime state. |
| `home/dot_config/nsxiv` | `~/.config/nsxiv` | `nsxiv` | nsxiv key-handler: Enter in thumbnail mode picks the selected photo in the sxwm Wallpaper/Fastfetch menus. |
| `home/dot_config/paru` | `~/.config/paru` | `paru` (bootstrapped by `install.sh`) | AUR helper options: BottomUp, RemoveMake, SudoLoop, CleanAfter, UpgradeMenu, NewsOnUpgrade, SkipReview. |
| `home/dot_config/ratspace` | `~/.config/ratspace` | `ratspace` (installed by `install.sh` from upstream releases) + `libseat`, `xorg-xwayland`, `xwayland-satellite` | Programmable Wayland desktop (orhun/ratspace). Config is the v0.6.0 default retuned to this setup: Iosevka Nerd Font, Rose Pine borders, detach-on-close sessions, and the same Colemak/`caps:escape`/repeat-rate keyboard as the X11 sessions. Run `ratspace` in a terminal (nested) or from a TTY as a full desktop; `ratspace open`/`attach`/`detach`/`reload`. |
| `home/dot_Xresources`, `home/executable_dot_xinitrc` | `~/.Xresources`, `~/.xinitrc` | `xterm`, `xorg-xrdb`, `xorg-xprop`, `xorg-xsetroot` | xterm profile (Rose Pine Main on #0E0B00 at full opacity, 16 pt Nerd Font, zoom keys) and the ly → DWM handoff. The session exports `FONTCONFIG_FILE` and `Xft.dpi=120` for X11 only. |
| `x11/dwm`, `x11/st`, `x11/sxwm`, `x11/xterm` | `~/.local/bin/dwm`, `~/.local/bin/st`, `~/.local/bin/sxwm`, `~/.local/bin/xterm` | `libx11` `libxi` `libxinerama` `libxcursor` `libxfixes` `libxft` `freetype2` `fontconfig` `harfbuzz` `libxaw` `libxmu` `libxpm` `libxt` `libutempter` `ncurses` `pkgconf` | Vendored dwm/st/sxwm sources plus xterm 414 with the local Nerd Font icon-overhang patch. `install.sh` builds and installs all four, plus st's terminfo/desktop entry and the ly session entry for sxwm. Patch files live under `x11/*/patches`; see `x11/xterm/LOCAL.md`. |

## Desktop session

The repo installs the X11 desktop sessions:

- **ly** — login manager; `install.sh` enables `ly@tty1.service`.
- **DWM** — the desktop session: Polybar bar, Rofi launcher, Dunst
  notifications, Picom and Nautilus.
- **sxwm** — the same Super keymap with no bar: every widget is a dmenu menu.

At login pick **xinitrc** (DWM) or **sxwm**. The binding tables are in
`~/.config/dwm/README.md` and `~/.config/sxwm/README.md`.

### DWM/X11 session

The installer also builds DWM from `x11/dwm`, st from `x11/st`, and patched
xterm (pinned upstream 414 with the Nerd Font icon-overhang patch in
`x11/xterm/`) into `~/.local`, and installs Polybar, Rofi, Dunst, Picom, Feh,
Nautilus and i3lock. Choose **xinitrc** in ly: `~/.xinitrc` hands off to
`~/.config/dwm/xinitrc`.

The session's look: flat black 28 px bar, numbered workspaces, icon-only
taskbar, 12-hour clock, app launcher, window overview, session menu,
volume/brightness OSDs and Super bindings. The full binding table and
terminal zoom keys are in `~/.config/dwm/README.md`.

X11 text is pinned to `Xft.dpi=120` and subpixel-RGB/full hinting so st and
xterm stay crisp at 16 pt Nerd Font. The fontconfig override is exported only
in the X11 sessions.

### sxwm/X11 session (no bar)

`install.sh` also builds [sxwm](https://github.com/uint23/sxwm) from
`x11/sxwm` and installs an **sxwm** entry in ly. It uses the same Super keymap
as DWM but starts no bar and no Rofi: Polybar's power/media/workspaces/window/
battery/Wi-Fi/volume/sysinfo/notifications/weather/wallpaper/notes/clock
widgets all become dmenu menus, plus a **Fastfetch** photo picker for the
rotating photo logo. Press `Super+Shift+Space` for the control
center, or `Super+Shift+O/V/W/N` for windows, volume, Wi-Fi and notifications.

The menus use the bar's surface (`#000000` background, `#c8c8c8` text,
JetBrainsMonoNL Nerd Font Mono Bold 20 px). sxwm has no scratchpads and only
master-stack/monocle layouts, so a few DWM actions are approximated; the full
keymap and differences are in `~/.config/sxwm/README.md`.

## Arch-specific changes

- No Homebrew, `/Users/personal`, `/opt/homebrew`, `/Applications`, or `/Library` paths.
- No `brew`/`gdircolors`/`xcode-select` assumptions; GNU coreutils are native on Arch.
- `dircolors -b` with a `gdircolors` fallback.
- `fnm`, `wtp`, `but`, `sesh`, `starship`, `zoxide`, `fzf`, `atuin` are only
  initialized when installed, so a partial install still gives a usable shell.
- Clipboard works through `wl-clipboard` (`unnamedplus` in Neovim).
- Terminal configs target Wayland first (Ghostty and Kitty native;
  Alacritty/WezTerm work through their Wayland/X11 backends). The X11 session
  adds st (built from `x11/st`), patched xterm (built from `x11/xterm`), and
  an xterm profile that match the same font, palette, padding and zoom keys.
- DWM, st and sxwm are built from the vendored sources in `x11/` and
  installed into `~/.local` by `install.sh`. `xterm` is rebuilt by
  `x11/xterm/build.sh` from the pinned upstream 414 tarball (cached under
  `~/.cache/xterm/`, sha256-checked) with the local icon-overhang patch.
  Upstream patch files for dwm/st are kept for reference.
- AUR packages: `sesh-bin`, `workmux-bin`, `herdr-bin`, `zsh-vi-mode`,
  `bun-bin`, `wtp-bin`, `carapace-bin`. The installer
  bootstraps `paru` from `paru-bin` first, so no AUR helper or `yay` is
  required beforehand.
- Official-repo dependencies are complete for the shipped configs: audio
  (`pipewire`, `wireplumber`, `libpulse`), fonts/icons, `git-delta`, `less`,
  `xdg-utils`, `python-pip` for Mason, `tree-sitter-cli`, `neovide`,
  `opencode`, and the desktop session packages (`ly`, portals).
  The X11 set is `xorg-server`, `xorg-xinput`, `polybar`, `picom`, `rofi`,
  `dmenu`, `dunst`, `feh`, `nautilus`, `xterm`, `xdotool`, `wmctrl` and the
  Xft/Xinerama/Xcursor/XInput2/XFixes build libraries. See `packages.txt`.
- Base-system packages are not installed; the Arch install handles the kernel,
  firmware, bootloader, NetworkManager and hardware drivers. The window
  managers this repo installs are DWM and sxwm (the X11 sessions).
- `~/.local/bin` is first in `PATH`; `bootstrap-user.sh` can install the tools
  there without sudo, and the wrappers hand off to system packages later.
- Mermaid diagrams use `mmdc` (`@mermaid-js/mermaid-cli`), installed with
  `npm install -g --prefix ~/.local @mermaid-js/mermaid-cli`.
- The installer refreshes the `tldr` cache and installs tmux plugins automatically.
- Zathura PDFs match the Rose Pine palette and integrate with Neovim:
  `<leader>zo` opens a PDF (or the current TeX file's PDF), `<leader>zc`
  compiles TeX with SyncTeX via `tectonic`, `<leader>zf` forward-searches to
  Zathura, and Ctrl+Click in Zathura jumps back to the source line through
  `zathura-nvim-edit`. SyncTeX is built into the Arch `zathura` package
  (`libsynctex`); Ctrl+Click uses the `synctex-editor-command` in
  `~/.config/zathura/zathurarc`.
- Neovim extras: Flash (`s`/`S`), SnipRun (`<leader>sr` selection,
  `<leader>sf` whole file), Neoscroll smooth scrolling (disabled inside
  Neovide), and `:LspGuide` for the simplified LSP guide.
- Dotfiles are applied with chezmoi; `~/.config` entries are real files rather
  than symlinks into the repo.

## Troubleshooting

```bash
chezmoi doctor        # environment and config checks
chezmoi status        # what differs between source and $HOME
chezmoi diff          # full diff before applying
chezmoi apply -v      # verbose apply
```

If `chezmoi` complains that it does not know the source directory, re-run
`./install.sh --no-packages` or set `sourceDir` in
`~/.config/chezmoi/chezmoi.toml` to this checkout.
