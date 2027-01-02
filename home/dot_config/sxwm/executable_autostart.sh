#!/bin/sh
# Background services for the sxwm session. Safe to re-run.
# There is deliberately no bar here: Polybar is not started, and every bar
# widget is a dmenu menu in ~/.config/sxwm/scripts/menu.sh.
# Checks are per-DISPLAY so a nested test session cannot make a real login
# session skip starting its own compositor/notifications.

export PATH="$HOME/.config/sxwm/bin:$HOME/.local/bin:$PATH"
SXWM_DIR="$HOME/.config/sxwm"

# Same subpixel/hinting profile xinitrc exports. Keeps a manual run of this
# script consistent with a real login.
export FONTCONFIG_FILE="${FONTCONFIG_FILE:-$SXWM_DIR/fontconfig.conf}"

running_on_display() {
  pattern=$1
  for pid in $(pgrep -f "$pattern" 2>/dev/null); do
    [ "$pid" = "$$" ] && continue
    tr '\0' '\n' <"/proc/$pid/environ" 2>/dev/null |
      grep -qx "DISPLAY=$DISPLAY" && return 0
  done
  return 1
}

running_on_display "picom.*sxwm/picom.conf" || \
  picom --config "$SXWM_DIR/picom.conf" -b
running_on_display "dunst.*sxwm/dunstrc" || \
  dunst -conf "$SXWM_DIR/dunstrc" &
running_on_display "sxwm/scripts/hotcorner.sh" || \
  "$SXWM_DIR/scripts/hotcorner.sh" &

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

# Use the last wallpaper chosen in the sxwm menu (with its set mode: fill,
# fit, stretch, center or tile), else the first image in
# ~/Pictures/Wallpapers, else a solid black root window.
wallpaper=
[ -f "$SXWM_DIR/wallpaper" ] && wallpaper=$(cat "$SXWM_DIR/wallpaper")
if [ -z "$wallpaper" ] || [ ! -f "$wallpaper" ]; then
  wallpaper=$(find "$HOME/Pictures/Wallpapers" -maxdepth 1 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
    2>/dev/null | sort | head -n 1)
fi
mode=fill
[ -f "$SXWM_DIR/wallpaper-mode" ] && read -r mode <"$SXWM_DIR/wallpaper-mode"
case "$mode" in
  fill)    flag=--bg-fill ;;
  fit)     flag=--bg-max ;;
  stretch) flag=--bg-scale ;;
  center)  flag=--bg-center ;;
  tile)    flag=--bg-tile ;;
  *)       flag=--bg-fill ;;
esac
if [ -n "$wallpaper" ] && [ -f "$wallpaper" ]; then
  feh --no-fehbg "$flag" "$wallpaper"
else
  xsetroot -solid '#000000'
fi
