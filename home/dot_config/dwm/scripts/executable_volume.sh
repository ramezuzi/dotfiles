#!/bin/sh
# Polybar volume text: glyph plus percentage.

line=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
percent=$(printf '%s\n' "$line" | awk '{ printf "%d", $2 * 100 }')

case "$line" in
  *MUTED*) printf '󰖁 %s%%\n' "$percent" ;;
  *)       printf '󰕾 %s%%\n' "$percent" ;;
esac
