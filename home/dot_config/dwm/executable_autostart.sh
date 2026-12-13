#!/bin/sh
# Background services for the DWM session. Safe to re-run.
# Checks are per-DISPLAY so a nested test session cannot make a real login
# session skip starting its own bar/compositor/notifications.

export PATH="$HOME/.config/dwm/bin:$PATH"
DWM_DIR="$HOME/.config/dwm"

# Same subpixel/hinting profile xinitrc exports. Keeps a manual run of this
# script consistent with a real login.
export FONTCONFIG_FILE="${FONTCONFIG_FILE:-$DWM_DIR/fontconfig.conf}"

running_on_display() {
  pattern=$1
  for pid in $(pgrep -f "$pattern" 2>/dev/null); do
    [ "$pid" = "$$" ] && continue
    tr '\0' '\n' <"/proc/$pid/environ" 2>/dev/null |
      grep -qx "DISPLAY=$DISPLAY" && return 0
  done
  return 1
}

# Noctalia is Wayland-only. These are the X11 equivalents.
running_on_display "picom.*dwm/picom.conf" || \
  picom --config "$DWM_DIR/picom.conf" -b
running_on_display "dunst.*dwm/dunstrc" || \
  dunst -conf "$DWM_DIR/dunstrc" &
running_on_display "polybar.*dwm/polybar.ini" || \
  polybar -c "$DWM_DIR/polybar.ini" dwm &
running_on_display "dwm/scripts/hotcorner.sh" || \
  "$DWM_DIR/scripts/hotcorner.sh" &

# Tap-to-click on the touchpad (libinput defaults to off under X11). The
# ELAN touchpad registers as several devices; enable it on whichever one
# exposes the Tapping property.
if command -v xinput >/dev/null 2>&1; then
  for id in $(xinput list --id-only 2>/dev/null); do
    if xinput list-props "$id" 2>/dev/null | grep -q "libinput Tapping Enabled"; then
      xinput set-prop "$id" "libinput Tapping Enabled" 1 2>/dev/null || true
    fi
  done
fi

# Use the last wallpaper chosen in the bar menu, else the first image in
# ~/Pictures/Wallpapers, else a solid black root window.
wallpaper=
[ -f "$DWM_DIR/wallpaper" ] && wallpaper=$(cat "$DWM_DIR/wallpaper")
if [ -z "$wallpaper" ] || [ ! -f "$wallpaper" ]; then
  wallpaper=$(find "$HOME/Pictures/Wallpapers" -maxdepth 1 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
    2>/dev/null | sort | head -n 1)
fi
if [ -n "$wallpaper" ] && [ -f "$wallpaper" ]; then
  feh --no-fehbg --bg-fill "$wallpaper"
else
  xsetroot -solid '#000000'
fi
