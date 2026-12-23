#!/bin/sh
# dmenu with the bar's look: flat black, #c8c8c8 text, white selection.
# dmenu 5.4 reads no X resources, so the theme lives here and every sxwm
# menu calls this wrapper.
#
# The menu scripts pass -l N; 12 lines is the default for anything that
# does not ask for a specific height.

FONT="JetBrainsMonoNL Nerd Font Mono:style=Bold:pixelsize=37"

has_lines=0
for arg in "$@"; do
  case "$arg" in
    -l|-l*) has_lines=1 ;;
  esac
done
[ "$has_lines" -eq 1 ] || set -- -l 12 "$@"

exec dmenu \
  -fn "$FONT" \
  -nb '#000000' -nf '#c8c8c8' \
  -sb '#1a1a1a' -sf '#ffffff' \
  -i "$@"
