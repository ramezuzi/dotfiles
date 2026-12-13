#!/bin/sh
# Compact active-window title for the Polybar center module.
# Shell titles are "user@host:~/long/path"; show only the last path component.
# Other window titles (browsers, editors) are kept but capped so they cannot
# collide with the right-hand modules.

export PATH="$HOME/.config/dwm/bin:$PATH"

title=$(xdotool getactivewindow getwindowname 2>/dev/null) || exit 0

case "$title" in
  *@*:*)
    rest=${title#*:}
    base=${rest##*/}
    [ -n "$base" ] && title=$base
    ;;
esac

if [ "${#title}" -gt 24 ]; then
  title=$(printf '%s' "$title" | cut -c1-23)…
fi

printf '%s\n' "$title"
