# Local st changes

Base: st 0.9.3 with the reference patches in `patches/` already applied
(scrollback, mouse scrollback, alpha, ligature/HarfBuzz shaping, font2,
anysize, clipboard and desktop entry). `config.h` carries the desktop's
font, palette and key bindings.

In addition to those patches, this tree contains a scrollback-aware
selection implementation in `st.c`, `x.c` and `st.h`:

- Selection rows are kept in `TLINE()` coordinates instead of being
  cleared as soon as they leave the window, so a selection survives
  scrolling the view and new output, and can cover more than one screen.
- Using the mouse wheel or `Shift+PageUp`/`Shift+PageDown` in the middle
  of a drag keeps the selection end under the pointer.
- Dragging past the top or bottom edge auto-scrolls; it repeats every
  50 ms while the pointer is held outside the window, like kitty,
  Alacritty and Ghostty.
- A selection is trimmed, or cleared, only when its lines fall out of the
  10,000-line history ring. The alternate screen has no history.

Clipboard behavior (also see `~/.Xresources` for xterm):

- Mouse selection copies to both `PRIMARY` and `CLIPBOARD`.
- `Ctrl+Shift+C` copies, `Ctrl+Shift+V` pastes `CLIPBOARD`.
- `Shift+Insert` pastes `PRIMARY`; middle-click does the same.
- Backspace sends `DEL` (`^?`), and `Ctrl` + `+`/`-`/`0` zooms.

## SIXEL graphics

`st.c`, `x.c` and `sixel.c` add DEC SIXEL support so `fastfetch` shows the
rotating photo directly (no block-art fallback):

- DCS sequences with a SIXEL payload are decoded into a 24-bit image and
  drawn at the cursor cell on st's backing pixmap; stored images are
  re-applied after every cell redraw, so the photo is not erased by the
  info text drawn beside it.
- A stored image is dropped when the grid scrolls, the alternate screen is
  swapped, the window is resized, or any cell inside the image rectangle is
  written or erased. That covers `clear`, full-screen apps and tmux pane
  repaints, so a photo can never stay stuck over later command output.
- The cursor advances by the image's text rows, matching the cursor-up
  fastfetch uses to place the information beside the photo.
- `vtiden` advertises VT340 + SIXEL (`ESC[?62;4c`), so tmux's
  `client_termfeatures` lists `sixel` and the fastfetch wrapper picks the
  sixel protocol inside tmux too.
- Queries and modes tmux sends while probing a terminal (DA2 `ESC[>c`,
  XTVERSION `ESC[>q`, DECRQM `ESC[?2026$p`, SIXEL geometry `ESC[?996n`,
  synchronized output mode 2026 and theme mode 2031) are ignored quietly
  instead of emitting `erresc: unknown ...` warnings.

Black-box behavior, small limitation: images stay at their screen position
and are cleared on the first scroll instead of scrolling with the text grid.
