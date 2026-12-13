#!/bin/sh
# Show the notification bell only when Dunst has unread notifications.

count=$(dunstctl count waiting 2>/dev/null || printf '0')
case "$count" in
  ''|*[!0-9]*|0) exit 0 ;;
esac
printf ' %s\n' "$count"
