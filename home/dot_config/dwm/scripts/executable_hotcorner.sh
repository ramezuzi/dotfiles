#!/bin/sh
# Top-left hot corner: hold the pointer there for 500ms to open window overview.

export PATH="$HOME/.config/dwm/bin:$PATH"
armed=1

while sleep 0.2; do
  eval "$(xdotool getmouselocation --shell 2>/dev/null)"
  if [ "${X:-1}" -eq 0 ] && [ "${Y:-1}" -eq 0 ]; then
    if [ "$armed" -eq 1 ]; then
      sleep 0.5
      eval "$(xdotool getmouselocation --shell 2>/dev/null)"
      if [ "${X:-1}" -eq 0 ] && [ "${Y:-1}" -eq 0 ]; then
        rofi -show window
        armed=0
      fi
    fi
  else
    armed=1
  fi
done
