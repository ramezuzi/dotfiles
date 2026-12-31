# Local xterm changes

Base: upstream xterm 414 (`xterm-414.tgz`, sha256
`1c51b31fa05e07cc4d9f18d72b1ceb5cb7bebb6575118f99e6fe2539467ad2b4`).
`install.sh` and `build.sh` build it with Arch's xterm configure flags and
system app-defaults path, then install only the binary as
`~/.local/bin/xterm` (ahead of `/usr/bin/xterm` in the X11 sessions). The
distro package stays installed for its libraries, app-defaults and terminfo.

## Nerd Font icon overhang patch

`patches/xterm-nerd-font-overhang.diff` fixes the clipping of large single-cell
Nerd Font icons in xterm's Xft renderer:

- `~/.Xresources` uses the regular `JetBrainsMonoNL Nerd Font` (not the Mono
  variant) so icons are drawn large at the same 16 pt text cell. Regular bold
  icon ink is ~23x23 px while the cell is ~16 px wide, so the glyph overhangs
  the cell to the right.
- xterm fills each text run's background with `XftDrawRect` before drawing the
  run. eza/Neovim place an icon in its own colored highlight run followed by a
  space/name run; that next run's background rectangle erases the icon's
  overhanging pixels, leaving it clipped at the cell edge even with
  `useClipping: false`.
- The patch remembers a single-cell icon at the end of an Xft run and redraws
  it right after the adjacent run's background fill (before the next run's
  text). Everything else in the renderer is untouched.

## Build

```sh
x11/xterm/build.sh                      # installs ~/.local/bin/xterm
x11/xterm/build.sh /tmp/xterm-test      # or another destination
```

The script downloads the pinned tarball to
`${XDG_CACHE_HOME:-~/.cache}/xterm/` (or uses `XTERM_TARBALL=/path`), checks
its sha256, applies the patch in a temporary build directory and cleans up.
`./install.sh` calls it automatically.

To upgrade xterm, bump `VERSION`/`SHA256` and refresh the patch in `build.sh`;
if upstream fixes the overhang handling, remove the build step and use the
package binary again.

## SIXEL for the fastfetch photo

The built xterm already has `--enable-sixel-graphics`. `~/.Xresources` sets
`XTerm*decTerminalID: vt340` (while keeping `XTerm*termName: xterm-256color`)
so xterm advertises SIXEL in its Device Attributes; the fastfetch wrapper
then uses sixel both directly and through tmux (tmux lists `sixel` in the
client's terminal features).
