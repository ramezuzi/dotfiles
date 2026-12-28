# sxwm (vendored)

Upstream: https://github.com/uint23/sxwm
Commit: f121814 (sxwm 1.9)
License: GPL-3.0 (see LICENSE)

Built by `./install.sh` and installed as `~/.local/bin/sxwm`. The session
configuration lives in the dotfiles at `home/dot_config/sxwmrc` (installed to
`~/.config/sxwmrc`, which is where sxwm looks for its config) and
`~/.config/sxwm/`.

Local patch on top of upstream f121814:

- `warp_cursor` warps the pointer to the center of a newly focused window,
  including `_NET_ACTIVE_WINDOW` activation from the window list menu.
- New-window and focus-fallback warps are skipped while typing: within
  500 ms of a raw key press or while a non-modifier key is held. sxwm
  keybindings are treated as commands, so keyboard focus switching and
  shortcut-launched windows still warp.
- The pointer is hidden on any raw key press and restored on real pointer
  movement, clicks or touches, using XFixes (`-lXfixes`) to hide/show the
  server cursor sprite. Compositors such as picom do not paint their own
  cursor, so hiding the sprite removes it from the screen. Synthetic focus
  warps do not generate raw motion, so they leave the pointer hidden.
- XInput2 (`-lXi`) watches raw key presses (typing state and cursor hiding)
  and raw motion/button/touch events (cursor restoring).

Upgrade by replacing these files with a newer upstream checkout and
reapplying the local patch above.
