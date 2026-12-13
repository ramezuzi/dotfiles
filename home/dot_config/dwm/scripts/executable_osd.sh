#!/bin/sh
# Volume/brightness changes with a Dunst progress OSD.

notify() {
  tag=$1 title=$2 value=$3
  dunstify -a "dwm" -u low -h "string:x-dunst-stack-tag:$tag" \
    -h "int:value:$value" "$title" "$value%"
}

volume_percent() {
  wpctl get-volume @DEFAULT_AUDIO_SINK@ |
    awk '{ printf "%d", $2 * 100 }'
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
    if wpctl get-volume @DEFAULT_AUDIO_SINK@ | grep -q MUTED; then
      dunstify -a "dwm" -u low -h string:x-dunst-stack-tag:volume "Volume" "Muted"
    else
      notify volume "Volume" "$(volume_percent)"
    fi
    ;;
  brightness-up|brightness-down)
    [ "$1" = brightness-up ] && brightnessctl set +5% || brightnessctl set 5%-
    value=$(brightnessctl -m | awk -F, '{gsub(/%/, "", $4); print $4}')
    notify brightness "Brightness" "$value"
    ;;
esac
