#!/bin/sh
# X11 replacement for the Noctalia session menu.

choice=$(printf '%s\n' Lock Logout Reboot Shutdown Cancel |
  rofi -dmenu -p 'Session')

case "$choice" in
  Lock)
    if command -v i3lock >/dev/null 2>&1; then
      i3lock -c 000000
    else
      slock
    fi
    ;;
  Logout)   pkill -TERM -x dwm ;;
  Reboot)   systemctl reboot ;;
  Shutdown) systemctl poweroff ;;
esac
