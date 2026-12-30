# Arch Linux dotfiles (chezmoi)

Arch Linux dotfiles managed with **chezmoi**. This repository targets Arch
Linux only; there is no macOS configuration in it.

- The source state lives in `home/`; `.chezmoiroot` points chezmoi at it.
- The desktop stack is **Umbriel** (Wayland compositor), **Noctalia** (shell,
  bar and panels) and **Luciole** (file manager), installed and configured here.
- A **Hyprland** Wayland session uses **Impasto**
  (https://github.com/andreumassanet/impasto) for its bar, dynamic island,
  panels and notifications. Its compositor config is modular
  (`~/.config/hypr/hyprland.lua` + `modules/*.lua`), like Umbriel's.
- An optional **DWM/X11** session mirrors the same desktop with Polybar, Rofi,
  Dunst, Picom, Nautilus, st and xterm. A second, **sxwm/X11** session keeps the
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
- installs the desktop sessions: Noctalia shell, the ly login manager, portals,
  brightness tools, and the Hyprland/Quickshell packages for Impasto
- clones Impasto to `~/.local/share/impasto-src` and links its shell,
  wallpapers, CLI, greeting font/icon and zsh completion into place (skip with
  `--no-impasto`)
- builds and installs the optional X11 sessions from `x11/`: dwm, patched
  st, patched xterm, and sxwm, with the matching Polybar/Rofi/Dunst/Picom
  setup for DWM and a dmenu-only, no-bar setup for sxwm
- bootstraps `paru` from `paru-bin` if no AUR helper exists (no `yay` needed)
- installs the AUR packages the configs use, including the Umbriel compositor
  and Luciole file manager
- points chezmoi at this checkout and applies every dotfile
- installs Oh My Zsh, tpm and tmux plugins, Neovim plugins/LSP servers, Mermaid
  support, and the tldr cache
- creates runtime dirs, enables MPD and `ly@tty1.service`, and finishes with
  next steps

The exact package lists live in `packages.txt`. Base-system packages (kernel,
firmware, bootloader, NetworkManager, hardware drivers) are deliberately not
installed; the Arch install handles those. The Wayland desktop stack, the
optional DWM/X11 session and the login manager are installed by this repo.

Useful flags:

```bash
./install.sh --no-packages   # only apply dotfiles (packages already installed)
./install.sh --no-dotfiles   # only install packages
./install.sh --no-aur        # skip paru and AUR packages
./install.sh --no-impasto    # skip the Impasto Hyprland shell clone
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
| `home/dot_config/nvim` | `~/.config/nvim` | `neovim`, `ripgrep`, `fd`, `nodejs`, `python`, `go`, `rust`, `tree-sitter`, `unzip`, `tectonic` | Native `vim.pack` (Neovim 0.13); automatic Mason LSPs for common languages; built-in multicursor enabled, Oil/devicons, Flash, SnipRun, Neoscroll, and quiet one-time LSP-ready notifications. `:LspGuide` explains the setup. `tectonic` renders LaTeX math in markdown. |
| `home/dot_config/tmux` | `~/.config/tmux` | `tmux`, `fzf`, `gum`, `sesh-bin` (AUR), `yazi`, `lazygit`, `rmpc` | tpm plugins moved to `~/.local/share/tmux/plugins` so they do not pollute the repo. |
| `home/dot_config/starship` | `~/.config/starship` | `starship` | Unchanged. |
| `home/dot_config/fastfetch` | `~/.config/fastfetch` | `fastfetch`, `chafa`, `imagemagick`, `python` | Crisp photo logo: kitty graphics protocol in kitty, high-resolution block art from `fastfetch-art` everywhere else (including tmux). Module formats are compacted to 44 columns; the logo box is fitted to each image's aspect ratio. |
| `home/dot_local/bin/executable_fastfetch` | `~/.local/bin/fastfetch` | `fastfetch`, `imagemagick`, `python` | Wrapper around `/usr/bin/fastfetch`: plain `fastfetch` cycles through every file in `~/Pictures/fastfetch` (extension or not) in sorted order, wrapping around at the end, and sizes the logo to the terminal and photo aspect ratio (capped at 56x28 cells). In kitty it uses the kitty graphics protocol; elsewhere (including tmux) it prints `fastfetch-art` output via `command-raw`. The sxwm **Fastfetch** dmenu pins one photo in `~/.config/fastfetch/photo`; **Cycle all photos** removes the pin. Explicit `--logo`/`-l` overrides and informational flags pass straight through. |
| `home/dot_local/bin/executable_fastfetch-art` | `~/.local/bin/fastfetch-art` | `python`, `imagemagick` | Renders a photo as high-resolution block art (`COLS ROWS IMAGE`) for fastfetch: each terminal cell is sampled on a 2x3 grid and drawn as the best-matching Unicode sextant block in two optimal colors, so the picture is six subpixels per cell. Inside tmux it picks colors from the fixed xterm-256 cube plus the Rose Pine ANSI palette (matching this repo's alacritty/kitty themes and tmux's 256-color config) and diffuses quantization error between cells (serpentine Floyd–Steinberg, strength `FASTFETCH_ART_DITHER`, default 0.75) so gradients stay smooth without truecolor; elsewhere it emits truecolor when `COLORTERM` advertises it. Needs `Adwaita Mono` (or any font with U+1FB00 sextants) as a fallback in the terminal font. |
| `home/dot_config/atuin` | `~/.config/atuin` | `atuin` | Unchanged. |
| `home/dot_config/alacritty` | `~/.config/alacritty` | `alacritty` | Added the missing Rosé Pine theme; `Command` keys became `Super`; macOS blur removed. |
| `home/dot_config/ghostty` | `~/.config/ghostty` | `ghostty` | macOS titlebar/blur/option-as-alt options removed; super keybind became ctrl. |
| `home/dot_config/kitty` | `~/.config/kitty` | `kitty` | Mirrors the Ghostty config: same Rosé Pine theme, font, padding, block cursor, ctrl+space leader, and split/tab keys. |
| `home/dot_config/wezterm` | `~/.config/wezterm` | `wezterm` | `/Library/Fonts`, macOS blur removed; Wayland enabled. |
| `home/dot_config/superfile` | `~/.config/superfile` | `superfile` | Editor changed from the `nvim-pack` appname to plain `nvim`. |
| `home/dot_config/mpd`, `home/dot_config/systemd/user/mpd.service` | `~/.config/mpd`, `~/.config/systemd/user/mpd.service` | `mpd`, `mpc`, `rmpc` | macOS CoreAudio output replaced with PulseAudio/PipeWire; DB/log/state moved to `~/.local/share/mpd`; user service added and enabled. |
| `home/dot_config/rmpc` | `~/.config/rmpc` | `rmpc` | Unchanged. |
| `home/scripts` | `~/scripts` | `fd`, `fzf`, `bat`, `zoxide`, `eza` | Sessionizer search paths changed to `~/src`, `~/Projects`, `~/dev`, `~/Documents`; added PipeWire audio/mic switchers. |
| `home/dot_config/zed` | `~/.config/zed` | `zed` | Unchanged. |
| `home/dot_config/workmux` | `~/.config/workmux` | `workmux-bin` (AUR) | Unchanged. |
| `home/dot_config/herdr` | `~/.config/herdr` | `herdr-bin` (AUR) | macOS paths removed; `open` became `xdg-open`; audio/mic quick actions rewritten for PipeWire; added `executable_status.sh`. |
| `home/dot_config/umbriel` | `~/.config/umbriel` | `umbriel-git` (AUR), `xdg-desktop-portal-umbriel-git` (AUR), `wlroots0.20`, `xorg-xwayland` | Modular compositor config: root `config.toml` only lists includes, and every area has its own file under `modules/`. Global numbered workspaces with create-on-demand; flat zero-radius look; starts Noctalia on login. |
| `home/dot_config/hypr` | `~/.config/hypr` | `hyprland`, `quickshell`, `awww`, `hypridle`, `hyprlock`, `hyprsunset`, `xdg-desktop-portal-hyprland`, `polkit-kde-agent`, `qt6ct`, `hyprpicker`, `hyprshutdown`, `grim`, `slurp`, `gtk3`, `libnotify`, `xdg-user-dirs`, `qt6-multimedia`, `qt6-multimedia-ffmpeg`, `papirus-icon-theme`, `breeze-icons`, `inter-font`, `adwaita-fonts`, `unicode-emoji`, `unicode-cldr-annotations`, `iso-codes`, `noto-fonts-cjk`; AUR: `bibata-cursor-theme-bin`, `whitesur-icon-theme` | Modular Hyprland Lua config: root `hyprland.lua` loads `modules/*.lua` in order, `custom/<module>.lua` overrides locally. Starts Impasto (`qs -d`) + awww; keeps colemak-dh, caps:escape, ghostty and dolphin. |
| Impasto (external clone) | `~/.local/share/impasto-src`; symlinks at `~/.config/quickshell`, `~/.local/share/wallpapers`, `~/.local/bin/impasto`, and its font/icon/completion; data copied to `~/.local/share/impasto` | (same as Hyprland row) | Impasto's Quickshell shell supplies the bar, dynamic island, panels, notifications and lock. `install.sh` clones/updates it and presets `themeTargets: []`; see `~/.config/hypr/README.md`. |
| `home/dot_config/noctalia` | `~/.config/noctalia` | `noctalia` | Monochrome i3/WinBars-style bar: flat black 28 px bar, Nerd Font glyphs, icon-only open-app taskbar, separators, 12-hour clock. `palettes/Black.json` is the custom palette. |
| `home/dot_config/luciole` | `~/.config/luciole` | `luciole-git` (AUR) | Base `config.toml` with active defaults and every option documented. `settings.toml` and `colors.toml` are runtime files; Noctalia's built-in Luciole template generates the palette. |
| `home/dot_config/dwm`, `home/dot_config/rofi` | `~/.config/dwm`, `~/.config/rofi` | `polybar` `picom` `rofi` `dunst` `feh` `nautilus` `i3lock` `xdotool` `wmctrl` | X11 session config: flat 28 px bar, Rofi theme, Dunst OSDs, Picom rules and helper scripts. `~/.config/dwm/wallpaper` is runtime state. |
| `home/dot_config/sxwmrc`, `home/dot_config/sxwm` | `~/.config/sxwmrc`, `~/.config/sxwm` | `dmenu` `picom` `dunst` `feh` `nautilus` `i3lock` `xdotool` `wmctrl` `playerctl` | No-bar X11 session: sxwm keymap, dmenu control center for every bar widget, Dunst/Picom configs and the DWM font/terminal setup. `~/.config/sxwm/wallpaper` is runtime state. |
| `home/dot_Xresources`, `home/executable_dot_xinitrc` | `~/.Xresources`, `~/.xinitrc` | `xterm`, `xorg-xrdb`, `xorg-xprop`, `xorg-xsetroot` | xterm profile (Rose Pine Main on #0E0B00 at full opacity, 16 pt Nerd Font, zoom keys) and the ly → DWM handoff. The session exports `FONTCONFIG_FILE` and `Xft.dpi=120` for X11 only. |
| `x11/dwm`, `x11/st`, `x11/sxwm`, `x11/xterm` | `~/.local/bin/dwm`, `~/.local/bin/st`, `~/.local/bin/sxwm`, `~/.local/bin/xterm` | `libx11` `libxi` `libxinerama` `libxcursor` `libxfixes` `libxft` `freetype2` `fontconfig` `harfbuzz` `libxaw` `libxmu` `libxpm` `libxt` `libutempter` `ncurses` `pkgconf` | Vendored dwm/st/sxwm sources plus xterm 414 with the local Nerd Font icon-overhang patch. `install.sh` builds and installs all four, plus st's terminfo/desktop entry and the ly session entry for sxwm. Patch files live under `x11/*/patches`; see `x11/xterm/LOCAL.md`. |

## Desktop session

The repo installs a complete Wayland desktop:

- **Umbriel** — compositor, started by the `umbriel` Wayland session from ly.
- **Noctalia** — shell: bar, launcher, control center, notifications, session menu.
- **Luciole** — file manager (`Super+B`); it also provides the file chooser portal.
- **ly** — login manager; `install.sh` enables `ly@tty1.service`.

At login pick the **Umbriel** session. Useful binds: `Super+Return` opens Kitty,
`Super+B` opens Luciole, `Super+Space` opens the Noctalia launcher, and
`Super+1`…`Super+9` switches to a numbered workspace, creating it on demand.

### Hyprland session (Impasto dynamic island)

Pick **Hyprland** in ly. The compositor config is split like Umbriel:
`~/.config/hypr/hyprland.lua` only loads the modules in order, and each area
lives in `~/.config/hypr/modules/` (`monitors`, `autostart`, `env`, `look`,
`animations`, `input`, `keybinds`, `windowrules`, plus `programs` data).
`~/.config/hypr/custom/<module>.lua` is loaded after its module if present,
so local changes survive `chezmoi apply`.

The shell is [Impasto](https://github.com/andreumassanet/impasto), a
Quickshell shell whose bar has a dynamic island at the centre. `qs -d` is
started by `autostart.lua`, and `~/.config/quickshell` is a symlink into the
external clone at `~/.local/share/impasto-src`. It replaces Ukishima as the
Hyprland shell; Ukishima is still installed at
`~/.local/share/quickshell/ukishima` if you want to switch back.

Input stays Colemak-DH ortholinear with Caps Lock as Escape, the terminal is
Ghostty and the file manager is Dolphin. The look is Impasto's (gaps, rounded
corners, blur, animations) at monitor scale 1.25. Key binds follow Impasto:
`Super+Space` launcher, `Super+A` control centre, `Super+Tab` overview,
`Super+,` settings, `Super+L` lock, `Super+Z` scratchpad, `Super+V` clipboard
history, `Super+Shift+Space` float, `Super+Shift+L` cycle layout, `Super+H` key
sheet. `Super+M` still exits Hyprland and `Super+R` still opens rofi. The full
module map, changed bindings and the Impasto update/switch-back notes are in
`~/.config/hypr/README.md`.

Impasto's palette push to other apps (kitty, GTK/Qt, Neovim, ...) starts with
no targets (`install.sh` presets `themeTargets: []`), so it is off until you
choose targets in its Settings → Appearance and Rose Pine and JetBrains Mono
are left alone.

### DWM/X11 session

The installer also builds DWM from `x11/dwm`, st from `x11/st`, and patched
xterm (pinned upstream 414 with the Nerd Font icon-overhang patch in
`x11/xterm/`) into `~/.local`, and installs Polybar, Rofi, Dunst, Picom, Feh,
Nautilus and i3lock. Choose **xinitrc** in ly: `~/.xinitrc` hands off to
`~/.config/dwm/xinitrc`.

The session recreates the Wayland look: flat black 28 px bar, numbered
workspaces, icon-only taskbar, 12-hour clock, app launcher, window overview,
session menu, volume/brightness OSDs and the same Super bindings. The full
binding table and terminal zoom keys are in `~/.config/dwm/README.md`.

X11 text is pinned to `Xft.dpi=120` and subpixel-RGB/full hinting so st and
xterm stay crisp at 16 pt Nerd Font. The fontconfig override is exported only
in the X11 sessions; Wayland is untouched.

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

### Umbriel modules

`~/.config/umbriel/config.toml` contains only `[include]`. Included files merge
in order and later files override earlier ones, so each area lives in its own
module:

- Input: `input.toml`, `keyboard.toml`, `mouse.toml`, `touchpad.toml`,
  `tablet.toml`, `touch.toml`, `devices.toml`, `cursor.toml`, `focus.toml`
- Look: `appearance.toml`, `blur.toml`, `shadow.toml`, `title-bar.toml`,
  `tab-bar.toml`, `colors.toml`, `animation.toml`, `effects.toml`
- Behavior: `layout.toml`, `keybinds.toml`, `global-shortcuts.toml`,
  `window-rules.toml`, `layer-rules.toml`, `scratchpads.toml`,
  `overview.toml`, `hot-corners.toml`, `security.toml`
- Session: `general.toml`, `environment.toml`, `drm.toml`, `events.toml`,
  `screencast.toml`, `workspace-options.toml`
- Output reference: `outputs-options.toml` documents every output key; live
  display values live in `outputs.toml`

Edit only the module you need; Umbriel hot-reloads the merged config. Check it
with `umbriel config validate`.

`workspaces.toml` is managed here; `outputs.toml` is runtime state. The
Noctalia “Umbriel Displays” plugin rewrites it when display settings change, so
`create_outputs.toml` makes chezmoi create an empty placeholder only when the
file does not exist and never overwrite it afterwards. Until the plugin writes
a layout, Umbriel uses each output's defaults. Keeping workspaces in their own
file means the plugin cannot overwrite the workspace mode.

### Noctalia and Luciole files

- `~/.config/noctalia/config.toml` holds the bar, widgets and enabled plugins.
  `palettes/Black.json` is the monochrome palette used by `custom_palette`.
- `~/.config/luciole/config.toml` is the base file managed here. Luciole’s
  Settings window writes `settings.toml` beside it; overrides there win over
  the base until reset. `colors.toml` is generated by Noctalia’s built-in
  Luciole template (enable it in Noctalia → Templates).
- Noctalia plugins are materialized at runtime under
  `~/.local/state/noctalia/plugins`.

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
  `bun-bin`, `wtp-bin`, `carapace-bin`, `umbriel-git`, `luciole-git`,
  `xdg-desktop-portal-umbriel-git`, `bibata-cursor-theme-bin`,
  `whitesur-icon-theme`. The installer bootstraps `paru` from
  `paru-bin` first, so no AUR helper or `yay` is required beforehand.
- Official-repo dependencies are complete for the shipped configs: audio
  (`pipewire`, `wireplumber`, `libpulse`), fonts/icons, `git-delta`, `less`,
  `xdg-utils`, `python-pip` for Mason, `tree-sitter-cli`, `neovide`,
  `opencode`, and the desktop session packages (`noctalia`, `ly`, portals).
  The X11 set is `xorg-server`, `xorg-xinput`, `polybar`, `picom`, `rofi`,
  `dmenu`, `dunst`, `feh`, `nautilus`, `xterm`, `xdotool`, `wmctrl` and the
  Xft/Xinerama/Xcursor/XInput2/XFixes build libraries. See `packages.txt`.
- Base-system packages are not installed; the Arch install handles the kernel,
  firmware, bootloader, NetworkManager and hardware drivers. The window
  managers/compositors this repo installs are Umbriel, Hyprland (with the
  Impasto shell), DWM and sxwm (the X11 sessions). Impasto itself is cloned
  outside the repo to `~/.local/share/impasto-src`, so the repo stays small;
  its Hyprland modules live here under `home/dot_config/hypr/`.
- `~/.local/bin` is first in `PATH`; `bootstrap-user.sh` can install the tools
  there without sudo, and the wrappers hand off to system packages later.
- Mermaid diagrams use `mmdc` (`@mermaid-js/mermaid-cli`), installed with
  `npm install -g --prefix ~/.local @mermaid-js/mermaid-cli`.
- The installer refreshes the `tldr` cache and installs tmux plugins automatically.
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
