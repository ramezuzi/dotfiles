#!/bin/sh
# Volume/brightness changes with a Dunst progress OSD.
# Same behaviour as the DWM script, plus absolute set/25-style values used
# by the sxwm volume and brightness menus.

notify() {
  tag=$1 title=$2 value=$3
  if command -v dunstify >/dev/null 2>&1; then
    dunstify -a "sxwm" -u low -h "string:x-dunst-stack-tag:$tag" \
      -h "int:value:$value" "$title" "$value%"
  fi
}

volume_percent() {
  wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null |
    awk '{ printf "%d", $2 * 100 }'
}

brightness_percent() {
  brightnessctl -m 2>/dev/null | awk -F, '{ gsub(/%/, "", $4); print $4 }'
}

case "$1" in
  volume-up)
    wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+
    notify volume "Volume" "$(volume_percent)"
    ;;
  volume-down)
    wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
    notify volume "Volume" "$(volume_percent)"
    ;;
  volume-mute)
    wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
    if wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | grep -q MUTED; then
      notify volume "Volume" 0
    else
      notify volume "Volume" "$(volume_percent)"
    fi
    ;;
  volume-set)
    [ -n "$2" ] || exit 1
    wpctl set-mute @DEFAULT_AUDIO_SINK@ 0
    wpctl set-volume @DEFAULT_AUDIO_SINK@ "$2%"
    notify volume "Volume" "$(volume_percent)"
    ;;
  brightness-up|brightness-down)
    if [ "$1" = brightness-up ]; then
      brightnessctl set 5%+ >/dev/null
    else
      brightnessctl set 5%- >/dev/null
    fi
    notify brightness "Brightness" "$(brightness_percent)"
    ;;
  brightness-set)
    [ -n "$2" ] || exit 1
    brightnessctl set "$2%" >/dev/null
    notify brightness "Brightness" "$(brightness_percent)"
    ;;
  *)
    printf 'usage: osd.sh volume-up|volume-down|volume-mute|volume-set N|brightness-up|brightness-down|brightness-set N\n' >&2
    exit 1
    ;;
esac
