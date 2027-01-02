# sxwm session

`sxwm` is the no-bar X11 session: the same Super-key layout as the DWM
session, but instead of Polybar every widget is a dmenu menu. It is
built from the vendored sources in `x11/sxwm/` by `./install.sh` and installed
to `~/.local/bin/sxwm`. `Super+Return` launches Ghostty, and
`Super+Shift+Return` launches st from `x11/st/`.

Start it from ly by choosing **sxwm** (installed as
`/usr/share/xsessions/sxwm.desktop`). The old **xinitrc** ly entry still starts
DWM. From a text console, `startx ~/.config/sxwm/xinitrc` works too.

Files:

| Path | Purpose |
| --- | --- |
| `~/.config/sxwmrc` | sxwm keybindings and window-manager options |
| `~/.config/sxwm/xinitrc` | session environment, keyboard, saved display settings, autostart |
| `~/.config/sxwm/autostart.sh` | picom, dunst, hot corner, tap-to-click, wallpaper |
| `~/.config/sxwm/scripts/menu.sh` | all bar replacements (dmenu menus) |
| `~/.config/sxwm/scripts/dmenu.sh` | themed dmenu wrapper |
| `~/.config/sxwm/scripts/osd.sh` | volume/brightness OSD |

The theme is the same flat black surface as the bar: `#000000` background,
`#c8c8c8` text, `#ffffff` on `#1a1a1a` selection, JetBrainsMonoNL Nerd Font
Mono Bold at 20px. dmenu 5.4 ignores X resources, so `scripts/dmenu.sh` owns
the theme and every menu goes through it.

## Keys

Everything from `x11/dwm/config.h` that sxwm can express, plus the control
center. `mod` is Super.

| Keys | Action |
| --- | --- |
| `Super+Return` | Ghostty |
| `Super+Shift+Return` | st |
| `Super+B` | nautilus |
| `Super+Space` | dmenu application launcher |
| `Super+Q` | close window |
| `Super+Shift+Space` | control center (the whole bar) |
| `Super+Escape` | session menu (lock/logout/reload/suspend/reboot/shutdown) |
| `Super+Shift+Escape` | quit sxwm |
| `Super+Shift+O` | window switcher |
| `Super+Shift+V` | volume menu |
| `Super+Shift+W` | Wi-Fi menu |
| `Super+Shift+N` | notification menu |
| `Super+H`, `Super+W` | toggle master-stack / monocle |
| `Super+Left`/`Up`, `Super+N`/`I`, `Super+Alt+Left` | focus previous window |
| `Super+Right`/`Down`, `Super+E`/`O`, `Super+F1`, `Super+Alt+Right` | focus next window |
| `Super+Shift+Left`/`Up` | move focused window earlier in the stack |
| `Super+Shift+Right`/`Down` | move focused window later in the stack |
| `Super+Comma`, `Super+Period` | move focused window in the stack |
| `Super+T`, `Super+Shift+T` | toggle floating |
| `Super+Ctrl+T` | float/unfloat every tiled window |
| `Super+P` | pin a floating window above others on this workspace |
| `Super+F`, `Super+Shift+F` | fullscreen |
| `Super+M`, `Super+Ctrl+F`, `Super+Alt+F` | fullscreen (DWM maximize keys) |
| `Super+C` | centre a floating window |
| `Super+Minus`/`Equal` | shrink/grow master area |
| `Super+Ctrl+Minus`/`Equal` | shrink/grow master area |
| `Super+R`, `Super+Shift+R` | grow/shrink master area (DWM mfact keys) |
| `Super+Ctrl+R` | reload `~/.config/sxwmrc` |
| `Super+1` … `Super+9` | switch workspace |
| `Super+Shift+1` … `Super+Shift+9` | move window to workspace |
| `Super+Tab`, `Super+Ctrl+Space` | previous workspace |
| volume/brightness/media Fn keys | OSD or playerctl |

## Pointer and typing

`warp_cursor : true` in `~/.config/sxwmrc` centers the pointer on the newly
focused window when focus changes: keyboard focus cycling, workspace switches,
new windows, closing a window, and choosing a window from the window menu.
While typing (within 500 ms of a key press or holding a non-modifier key),
focus changes from newly mapped or destroyed windows leave the pointer alone.
sxwm shortcuts count as commands rather than typing, so keyboard window
switching and shortcut-launched windows still move the pointer. Set
`warp_cursor : false` to turn all pointer warping off.

The pointer icon is hidden as soon as any key is pressed and stays hidden
until you move the mouse, touch the touchpad, click or tap. It is restored by
real pointer movement only, so the focus warps above (which move the pointer
in software) do not make it reappear. Hiding uses XFixes to suppress the X
server cursor sprite; the picom compositor does not draw its own cursor, so
the pointer disappears completely.

## Terminal selection and clipboard (st and xterm)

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

## Menus

`menu.sh` takes a section name; every submenu has **Back**. The menus go in
and out one level: **Back** or `Esc` inside a submenu returns to the main
menu, `windows`/`workspaces`/`session` also list **Back to menu**, and only
the main menu closes (its **󰗼 Exit** entry or `Esc`). The main menu is a
status dashboard as well: current media, volume, Wi-Fi SSID, Bluetooth power,
battery, brightness, notification count, weather, and clock.

| Section | Contents |
| --- | --- |
| `main` | dashboard plus links to every section |
| `windows` | every managed window, title and workspace, via wmctrl |
| `workspaces` | switch, move the focused window, previous workspace |
| `display` | output mode, refresh rate, DPI, rotation, reflection, position, auto/off |
| `session` | lock, logout, reload, suspend, reboot, shutdown |
| `media` | play/pause, next, previous, stop |
| `volume` | mute, ±5%, presets 25/50/75/100% |
| `wifi` | radio on/off, rescan, disconnect, connect (password prompt) |
| `bluetooth` | power, paired devices, connect/disconnect |
| `battery` | capacity, state, model |
| `brightness` | ±5%, presets |
| `notifications` | do-not-disturb, show last, clear all |
| `weather` | current conditions, feels-like, humidity, wind, forecast |
| `wallpaper` | photo browser over `~/Pictures/Wallpapers`: Fill (crop), Fit (borders), Stretch, Center, Tile, Next/Previous, Random, Solid black |
| `fastfetch` | photo browser over `~/Pictures/fastfetch`: Set as fastfetch photo, Next/Previous, Random, Cycle all photos |
| `notes` | `~/.local/share/notes.md` in Neovim |
| `system` | kernel, CPU, memory, disk, uptime, htop, fastfetch |
| `clock` | time, date, calendar |

Run any of them directly, e.g. `~/.config/sxwm/scripts/menu.sh wifi`.

### Fastfetch menu

Plain `fastfetch` runs the wrapper in `~/.local/bin/fastfetch`, which cycles
through every regular file in `~/Pictures/fastfetch` (with or without a file
extension) in sorted filename order, wrapping back to the first, and shows
each as the real photo via the terminal's native image protocol: kitty
graphics in kitty, WezTerm and Ghostty, iTerm2 inline images in iTerm2, sixel
in sixel-capable terminals, and tmux passthrough inside tmux (with a PTY
bridge for kitty graphics so it works without clearing the screen). Alacritty has no image protocol, so there the wrapper falls back to
fastfetch's truecolor sextant chafa rendering of the same photo; st and
xterm show it natively (the patched xterm defaults to VT340 SIXEL with 1024
colour registers, and `~/.Xresources` sets the same values explicitly). The photo
is fitted to the terminal cell aspect ratio and the fastfetch information
height, so the info stays beside the photo and the output ends with the info,
never with the logo below it. **Fastfetch** in the control center lists those
photos with the **Fastfetch** photo browser: **Set as fastfetch photo**,
**Next**, **Previous**, **Random photo**, **Cycle all photos** and **Back**.

Both photo menus open a visual browser straight away (no name list): each
photo is shown full-size in a borderless `feh` window while a dmenu offers
the actions, and **Next**/**Previous** keep flipping through the folder
(wrapping at the ends), so you can hold the picker and browse with repeated
presses. In the Wallpaper menu the set actions are **Fill (crop)**,
**Fit (borders)**, **Stretch**, **Center** and **Tile** (feh bg modes); the
chosen mode is remembered in `~/.config/sxwm/wallpaper-mode` and reused at
login by `autostart.sh` and by **Random photo**. In the Fastfetch menu,
**Set as fastfetch photo** pins the shown photo to
`~/.config/fastfetch/photo` and **Cycle all photos** removes the pin.
Choosing a photo pins it
immediately to `~/.config/fastfetch/photo` and reopens the picker so another
photo can be selected; **Cycle all photos** removes the pin. No preview window
is opened.

### Display menu

**Display** in the control center lists each connected output with its current
resolution, refresh rate and active layout. Choosing an output opens
resolution, refresh-rate, rotation, reflection, primary, position,
auto-configure and turn-off entries (turn off is offered only while another
output stays active). The main Display menu also has an **Auto configure all
displays** action and a **DPI** submenu with presets (96–192) and a custom
value; changing DPI sets `Xft.dpi` with `xrdb` and affects apps started
afterwards.

Output and DPI changes, including outputs that are turned off, are saved to
`~/.config/sxwm/display.conf`; `xinitrc` reapplies them at login. Remove that
file and log in again to return to the X server defaults and the `Xft.dpi`
value in `~/.Xresources`.

## Differences from DWM

sxwm 1.9 is deliberately smaller than DWM. These DWM features do not exist
and are approximated or dropped:

- **No bar.** Polybar is not started; use the menus above.
- **No scratchpads** (removed upstream). `Super+Tab` and `Super+Ctrl+Space`
  switch to the previous workspace instead, and `Super+Shift+Space` opens the
  control center instead of hiding a scratchpad.
- **Two layouts only**: master-stack and monocle. `Super+H` / `Super+W`
  toggle them. DWM's spiral, dwindle, floating-layout cycle and tabbed layout
  are unavailable.
- **No maximize state**: `Super+M`, `Super+Ctrl+F` and `Super+Alt+F` are
  fullscreen, the closest sxwm action.
- **No mfact presets** (`Super+R`): the keys resize the master area
  continuously instead.
- **No Title-based float rules**: `should_float` matches `WM_CLASS`, not the
  window title, so the picture-in-picture rules from DWM's `config.h` are
  replaced by dialog-style classes (`pavucontrol`, `nm-connection-editor`,
  `blueman-manager`, `lxappearance`, `gimp`).
- **No all-workspace sticky windows**: `Super+P` pins a floating window above
  the others on the current workspace, but does not show it on every
  workspace like DWM's sticky toggle.
- **No system tray and no overview grid**: the tray has no X11 counterpart
  without a bar; `Super+Shift+O` (and the top-left hot corner) opens the
  window list instead of an overview grid.
- **Mouse bindings are built in**, not configurable: Super+drag moves a
  floating window and Super+right-drag resizes it. DWM's Mod+Button2
  toggle-floating and button bindings are not available.

`sxwm` also adds one option DWM does not have: `Super+Ctrl+R` reloads
`~/.config/sxwmrc` without restarting the session.

## Troubleshooting

- Logs from the ly session go to `~/.local/state/ly-session.log` only for
  Wayland sessions; for X11, start from a console with
  `startx ~/.config/sxwm/xinitrc` to see output.
- If sxwm reports `No configuration file found`, run `chezmoi apply` so
  `~/.config/sxwmrc` exists.
- To test without logging out, use the DWM harness as a template:
  `Xephyr :12 -ac -noreset -screen 1536x864 & DISPLAY=:12 ~/.config/sxwm/xinitrc`.
