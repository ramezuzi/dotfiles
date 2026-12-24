# DWM/X11 counterpart of the Umbriel + Noctalia desktop

An optional X11 session, installed alongside the Wayland desktop. Umbriel,
Noctalia and Luciole are Wayland-only, so this session recreates their look
and key bindings with X11 tools.

## Components

- DWM 6.8, built from the vendored sources in `x11/dwm` and installed as
  `~/.local/bin/dwm`. Includes EWMH workspaces, dynamic scratchpads,
  movestack, Fibonacci layouts and cycle-layouts.
- `~/.config/dwm/polybar.ini`: 28 px flat-black bar, gray text/icons,
  numbered workspaces, compact active-window title, clickable open-app icons,
  battery, Wi-Fi, volume, notifications, weather, wallpaper, notes and 12-hour
  clock. Bar text is 16 px and icons 18 px. Shell titles show only the last
  path component so the center label cannot collide with the right-hand
  modules.
- Rofi: application launcher, window overview and session menu. The monochrome
  theme lives at `~/.config/rofi/config.rasi`, so plain `rofi` invocations pick
  it up automatically.
- Dunst: notifications and volume/brightness OSDs.
- Picom: X11 compositor with no blur, shadows, animations or rounded corners.
- Feh: wallpaper (`~/.config/dwm/wallpaper` remembers the last choice).
  Nautilus: X11 file manager (`Super+B`).
- Terminals: kitty (`Super+Return`), st (`Super+Shift+Return`), xterm
  (`Super+Ctrl+Return`). All three use the same JetBrains Mono NL Nerd Font at
  an enlarged size for clearer icons — the X11 session pins `Xft.dpi` to 120
  and xterm/st default to 16 pt — with the Rose Pine Main palette on black,
  block cursor with no blink, 10 px padding and a 10,000-line scrollback. st is built from `x11/st` with
  scrollback, mouse scrollback, alpha, ligature/HarfBuzz shaping, font2,
  anysize, clipboard and desktop-entry patches, plus the scrollback-aware
  selection described in `x11/st/LOCAL.md`; xterm is a locally built xterm 414
  (`~/.local/bin/xterm`) with the Nerd Font icon-overhang patch described in
  `x11/xterm/LOCAL.md` and reads `~/.Xresources`.

### Terminal selection and clipboard (st and xterm)

- Select with the mouse to copy immediately to `PRIMARY` and `CLIPBOARD`.
- `Ctrl+Shift+C` copies and `Ctrl+Shift+V` pastes `CLIPBOARD`, like kitty,
  Ghostty and Alacritty. `Ctrl+Insert` also copies in xterm.
- `Shift+Insert` pastes (CLIPBOARD in xterm, PRIMARY in st); middle-click
  pastes `PRIMARY`.
- In st, selections extend through the 10,000-line scrollback: keep the
  button held and use the wheel/`Shift+PageUp`/`Shift+PageDown`, or hold
  the pointer above/below the window to auto-scroll. A selection is no
  longer cleared just because it scrolls out of view.
- Backspace sends `DEL` (`^?`) in both; `Ctrl` + `+`/`-`/`0` zooms.

Text rendering is subpixel-RGB with full hinting. `~/.Xresources` sets the Xft
defaults for Xft clients, and `~/.config/dwm/fontconfig.conf` is exported as
`FONTCONFIG_FILE` for cairo/fontconfig clients such as Polybar and Dunst. Both
are scoped to the DWM session, so Wayland is unaffected.

DWM's default monocle layout approximates Umbriel's full-width scrolling
columns; `Super+H` also cycles tile, floating, spiral and dwindle layouts.

## Build and install

`./install.sh` installs the X11 packages, builds DWM, st and patched xterm
from `x11/` and installs them into `~/.local` together with the st terminfo
entry and desktop file. To rebuild by hand:

```sh
cd ~/src/dotfiles-arch
make -C x11/dwm
install -Dm755 x11/dwm/dwm "$HOME/.local/bin/dwm"
make -C x11/st
install -Dm755 x11/st/st "$HOME/.local/bin/st"
install -Dm644 x11/st/st.desktop "$HOME/.local/share/applications/st.desktop"
( cd x11/st && tic -sx st.info )
x11/xterm/build.sh "$HOME/.local/bin/xterm"
make -C x11/dwm clean
make -C x11/st clean
```

The patched dwm/st sources are committed; their upstream patch files are kept
in `x11/dwm/patches` and `x11/st/patches` for reference only. xterm keeps its
local patch in `x11/xterm/patches/`; `x11/xterm/build.sh` downloads the pinned
upstream xterm 414 tarball to `~/.cache/xterm/`, verifies its sha256 and
applies the patch in a temporary build directory.

## Test without leaving the current session

```sh
~/.config/dwm/test-xephyr.sh :12 1536x864
```

This opens the whole desktop in a nested Xephyr window with an isolated D-Bus
session. Logs go to `/tmp/opencode/dwm-test/`.

For a real X11 session from a free TTY:

```sh
startx ~/.config/dwm/xinitrc -- -noreset
```

`-noreset` keeps the server's resource database (xterm's font/colors) from being
cleared while startup clients connect and disconnect.

## Log in from ly

ly's built-in `xinitrc` session runs `~/.xinitrc`; that file hands off to
`~/.config/dwm/xinitrc`. Log out and choose **xinitrc** in the ly session list.

`autostart.sh` checks for existing services per `DISPLAY`, so a nested test
session can never stop the logged-in session from starting Polybar, Picom or
Dunst.

## Main bindings

| Binding | Action |
| --- | --- |
| `Super+Return` | Kitty |
| `Super+Shift+Return` | st |
| `Super+Ctrl+Return` | xterm |
| `Super+B` | Nautilus |
| `Super+Space` | Rofi application launcher |
| `Super+Shift+O` | Window overview |
| `Super+Q` | Close window |
| `Super+Escape` | Lock/logout/reboot/shutdown menu |
| `Super+1` … `Super+9` | Switch workspace |
| `Super+Shift+1` … `Super+Shift+9` | Move window to workspace |
| `Super+Left/Up`, `Super+N/I` | Previous window |
| `Super+Right/Down`, `Super+E/O` | Next window |
| `Super+Shift+Arrows` | Move window in the stack |
| `Super+T` | Toggle floating |
| `Super+P` | Pin on all workspaces |
| `Super+M` | Maximize/restore |
| `Super+F` | True fullscreen |
| `Super+R`, `Super+Shift+R` | Cycle 0.333/0.5/0.667 master widths |
| `Super+-`, `Super+=` | Resize master by 2% |
| `Super+H` | Cycle layouts |
| `Super+Shift+Space` | Send window to scratchpad |
| `Super+C`, `Super+Tab` | Show/cycle scratchpads |
| `Super+Ctrl+Space` | Restore first scratchpad |
| Volume/media/brightness keys | WirePlumber, Playerctl, brightnessctl + OSD |

### Terminal zoom

| Binding | Action |
| --- | --- |
| `Ctrl+plus`, `Ctrl+=` | Zoom in (both st and xterm) |
| `Ctrl+minus`, `Ctrl+Shift+minus` | Zoom out (both st and xterm) |
| `Ctrl+0` | Back to the default 16 pt font (both st and xterm) |
| `Ctrl+Shift+PageUp/PageDown/Home` | st zoom in/out/reset (older st habit) |
| `Ctrl+wheel` | st zoom in/out |

xterm keeps `Ctrl+wheel` as half-page scroll, matching its defaults; use the
keys to zoom. st ignores `Ctrl+wheel` inside applications that capture the
mouse; hold `Shift` as well to force the terminal binding.

## Verified in Xephyr

Workspace switching and moving, EWMH/Polybar updates, true fullscreen,
scratchpad hide/show, sticky windows, launcher, window overview, session menu,
Nautilus, clickable taskbar icons, volume OSD, terminal zoom (`Ctrl+plus`,
`Ctrl+minus`, `Ctrl+0`, st `Ctrl+wheel`), and all three terminals (launch
bindings, Rose Pine Main palette, 16 pt font, Nerd Font glyphs, ANSI colors, keyboard
and wheel scrollback).

## Deliberate differences

- st and xterm are single-surface terminals; kitty/ghostty tabs and splits have
  no equivalent. st uses HarfBuzz shaping with ligatures disabled to match the
  kitty/ghostty font features.
- st/xterm scrollback is 10,000 lines; kitty and ghostty keep their own limits.
- DWM tags always exist; this is the X11 equivalent of create-on-demand.
- Umbriel's tabbed columns, compositor zoom and secondary-extent controls do
  not have exact DWM equivalents.
- Weather uses `wttr.in`; notes open `~/.local/share/notes.md` in Neovim.
