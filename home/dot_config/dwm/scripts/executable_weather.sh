#!/bin/sh
# Cached weather readout using Nerd Font condition glyphs.

cache="${TMPDIR:-/tmp}/dwm-weather-$USER"
now=$(date +%s)

if [ -f "$cache" ]; then
  modified=$(stat -c %Y "$cache" 2>/dev/null || printf '0')
  if [ $((now - modified)) -lt 900 ]; then
    cat "$cache"
    exit 0
  fi
fi

raw=$(curl -fsS --max-time 6 'https://wttr.in/?format=%C|%t' 2>/dev/null)
condition=${raw%%|*}
temperature=${raw##*|}

case "$condition" in
  *[Ss]unny*|*[Cc]lear*)       icon=󰖙 ;;
  *[Rr]ain*|*[Dd]rizzle*)      icon=󰖗 ;;
  *[Ss]now*)                   icon=󰖘 ;;
  *[Tt]hunder*)                icon=󰖓 ;;
  *[Cc]loud*|*[Oo]vercast*)    icon=󰖐 ;;
  *[Ff]og*|*[Mm]ist*)          icon=󰖑 ;;
  *)                           icon=󰖔 ;;
esac

[ -n "$temperature" ] && printf '%s %s\n' "%{T2}${icon}%{T-}" "$temperature" > "$cache"
[ -f "$cache" ] && cat "$cache"
