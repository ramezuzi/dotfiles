#!/bin/sh
# Top-left hot corner: rest the pointer there for 500ms to open the window
# switcher (the X11 stand-in for Noctalia's overview-open action).

while sleep 0.2; do
  eval "$(xdotool getmouselocation --shell 2>/dev/null)"
  if [ "${X:-1}" -eq 0 ] && [ "${Y:-1}" -eq 0 ]; then
    if [ "${armed:-1}" -eq 1 ]; then
      sleep 0.5
      eval "$(xdotool getmouselocation --shell 2>/dev/null)"
      if [ "${X:-1}" -eq 0 ] && [ "${Y:-1}" -eq 0 ]; then
        "$HOME/.config/sxwm/scripts/menu.sh" windows
        armed=0
      fi
    fi
  else
    armed=1
  fi
done
