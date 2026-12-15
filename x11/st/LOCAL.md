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
