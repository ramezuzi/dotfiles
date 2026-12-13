#!/bin/sh
# Choose a wallpaper with Rofi and apply it with feh.

dir="$HOME/Pictures/Wallpapers"
choice=$(find "$dir" -maxdepth 1 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
    -printf '%f\n' | sort |
  rofi -dmenu -p 'Wallpaper')

[ -n "$choice" ] || exit 0
printf '%s\n' "$dir/$choice" > "$HOME/.config/dwm/wallpaper"
feh --no-fehbg --bg-fill "$dir/$choice"
