#!/bin/sh
# Photo thumbnail picker for the sxwm dmenu menus (wallpapers, fastfetch).
#
# Usage: imgpick.sh DIR REGEX [GEOMETRY]
#   DIR      folder to browse (non-recursive)
#   REGEX    GNU find -iregex pattern for the files to show
#   GEOMETRY optional picker window size, default 1000x680
#
# Prints the chosen file path; exits non-zero when nothing is picked.
#
# With nsxiv installed this is a real thumbnail grid: one window, all photos
# visible at once, arrows/click to move, m marks, Enter picks the selected
# photo, q quits (marked photos print too). Without nsxiv it falls back to a
# feh full-size preview with Next/Previous browsing, so the photos are always
# visible before choosing.

DIR="$1"
REGEX="${2:-.*}"
GEOM="${3:-1000x680}"
DMENU="$HOME/.config/sxwm/scripts/dmenu.sh"

files=$(find "$DIR" -maxdepth 1 -type f -iregex "$REGEX" 2>/dev/null | LC_ALL=C sort)
[ -n "$files" ] || exit 1

if command -v nsxiv >/dev/null 2>&1; then
  pickfile=$(mktemp) || exit 1
  choice=$(printf '%s\n' "$files" |
    PICK_FILE="$pickfile" nsxiv -tqo -i - -g "$GEOM" 2>/dev/null | head -n 1)
  if [ -z "$choice" ] && [ -s "$pickfile" ]; then
    choice=$(head -n 1 "$pickfile")
  fi
  rm -f "$pickfile"
  [ -n "$choice" ] || exit 1
  printf '%s\n' "$choice"
  exit 0
fi

# ------------------------------------------------------ feh preview picker ---
# No nsxiv: show each photo in a borderless feh window and confirm in dmenu.
total=$(printf '%s\n' "$files" | wc -l)
i=1
while :; do
  file=$(printf '%s\n' "$files" | sed -n "${i}p")
  [ -n "$file" ] || break
  name=$(basename "$file")
  feh -x -g 980x640 --scale-down --image-bg black "$file" 2>/dev/null &
  fpid=$!
  choice=$(printf '%s\n' \
    "󰸉 Use this one" \
    "󰊕 Next" \
    "󰊔 Previous" \
    "Back" |
    "$DMENU" -p "Photo ${i}/${total}: ${name}")
  kill "$fpid" 2>/dev/null
  wait "$fpid" 2>/dev/null
  case "$choice" in
    *Use*)      printf '%s\n' "$file"; exit 0 ;;
    *Next*)     i=$(( i % total + 1 )) ;;
    *Previous*) i=$(( (i + total - 2) % total + 1 )) ;;
    *)          exit 1 ;;
  esac
done
exit 1
