#!/bin/sh
# Application launcher: the bar's app list, without the bar.
# dmenu only prints the chosen command; hand it to the shell in the
# background, exactly like dmenu_run does, so sxwm is never blocked.

dmenu_path |
  "$HOME/.config/sxwm/scripts/dmenu.sh" -p "Run" -l 20 |
  ${SHELL:-"/bin/sh"} &
