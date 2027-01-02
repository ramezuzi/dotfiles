#!/bin/sh
# The DWM bar, without the bar.
#
# Every widget that used to live in Polybar (power, media, workspaces,
# window list, battery, Wi-Fi, volume, system info, notifications,
# weather, wallpaper, notes, clock) is a dmenu menu here.
#
# Usage: menu.sh [section]
#   main|windows|workspaces|display|session|media|volume|wifi|bluetooth|
#   battery|brightness|notifications|weather|wallpaper|fastfetch|system|clock|notes

export PATH="$HOME/.local/bin:$HOME/.config/sxwm/scripts:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin${PATH:+:$PATH}"

SELF="$HOME/.config/sxwm/scripts/menu.sh"
DMENU="$HOME/.config/sxwm/scripts/dmenu.sh"
OSD="$HOME/.config/sxwm/scripts/osd.sh"
IMG_PICK="$HOME/.config/sxwm/scripts/imgpick.sh"
WEATHER_FILE="$HOME/.cache/sxwm/weather"
WALLPAPER_FILE="$HOME/.config/sxwm/wallpaper"
WALLPAPER_MODE_FILE="$HOME/.config/sxwm/wallpaper-mode"
FASTFETCH_PHOTO_FILE="$HOME/.config/fastfetch/photo"
DISPLAY_CONF="$HOME/.config/sxwm/display.conf"
section=${1:-main}

pick() {
  prompt=$1
  shift
  "$DMENU" -p "$prompt" "$@"
}

# Back out of the current submenu into the main menu. The menus go in and
# out one level: main -> submenu, Back/Esc -> main, and the main menu only
# closes through its own Exit entry or Esc.
back_main() {
  exec "$SELF" main
}

notify() {
  if command -v dunstify >/dev/null 2>&1; then
    dunstify -a sxwm -u low "$1" "$2" 2>/dev/null && return 0
  fi
  command -v notify-send >/dev/null 2>&1 && notify-send "$1" "$2" 2>/dev/null
  return 0
}

# ------------------------------------------------------------------ status ---
volume_percent() {
  wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{ printf "%d", $2 * 100 }'
}

volume_muted() {
  wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | grep -q MUTED
}

wifi_ssid() {
  nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null |
    awk -F: '$1 == "yes" && $2 != "" { print $2; exit }'
}

wifi_radio() {
  nmcli radio wifi 2>/dev/null | head -n 1
}

wifi_device() {
  nmcli -t -f DEVICE,TYPE,STATE device 2>/dev/null |
    awk -F: '$2 == "wifi" && $3 ~ /^connected/ { print $1; exit }'
}

battery_path() {
  for path in /sys/class/power_supply/BAT*; do
    [ -d "$path" ] && { printf '%s\n' "$path"; return 0; }
  done
  return 1
}

brightness_percent() {
  brightnessctl -m 2>/dev/null | awk -F, '{ gsub(/%/, "", $4); print $4 }'
}

media_line() {
  status=$(playerctl status 2>/dev/null)
  [ -n "$status" ] || return 1
  meta=$(playerctl metadata --format '{{artist}} - {{title}}' 2>/dev/null | cut -c1-48)
  case "$meta" in
    ""|" - "|" - ") printf '%s' "$status" ;;
    *) printf '%s: %s' "$status" "$meta" ;;
  esac
}

current_workspace() {
  ws=$(xdotool get_desktop 2>/dev/null)
  case "$ws" in
    ''|*[!0-9]*) ws=0 ;;
  esac
  printf '%s' "$ws"
}

weather_icon() {
  case "$1" in
    *[Ss]unny*|*[Cc]lear*)     printf '󰖙' ;;
    *[Rr]ain*|*[Dd]rizzle*)    printf '󰖗' ;;
    *[Ss]now*)                 printf '󰖘' ;;
    *[Tt]hunder*)              printf '󰖓' ;;
    *[Cc]loud*|*[Oo]vercast*)  printf '󰖐' ;;
    *[Ff]og*|*[Mm]ist*)        printf '󰖑' ;;
    *)                         printf '󰖔' ;;
  esac
}

weather_refresh() {
  mkdir -p "$(dirname "$WEATHER_FILE")" 2>/dev/null
  raw=$(curl -fsS --max-time 8 'https://wttr.in/?format=%C|%t|%f|%h|%w' 2>/dev/null)
  [ -n "$raw" ] || return 0
  printf '%s\n' "$raw" >"$WEATHER_FILE.tmp" && mv "$WEATHER_FILE.tmp" "$WEATHER_FILE"
}

weather_read() {
  [ -f "$WEATHER_FILE" ] || return 1
  IFS='|' read -r w_condition w_temp w_feels w_humidity w_wind <"$WEATHER_FILE"
  [ -n "$w_condition" ] || return 1
}

weather_status() {
  if weather_read; then
    printf '%s %s' "$(weather_icon "$w_condition")" "$w_temp"
  else
    printf '󰖔 —'
  fi
}

apply_wallpaper() {
  apply_wallpaper_mode "$1" "$(wallpaper_mode)"
}

# mode: fill (crop), fit (borders), stretch, center or tile
wallpaper_mode() {
  if [ -f "$WALLPAPER_MODE_FILE" ]; then
    read -r mode <"$WALLPAPER_MODE_FILE"
  fi
  case "$mode" in
    fill|fit|stretch|center|tile) printf '%s' "$mode" ;;
    *) printf 'fill' ;;
  esac
}

apply_wallpaper_mode() {
  file=$1
  mode=$2
  case "$mode" in
    fill)    flag=--bg-fill ;;
    fit)     flag=--bg-max ;;
    stretch) flag=--bg-scale ;;
    center)  flag=--bg-center ;;
    tile)    flag=--bg-tile ;;
    *)       flag=--bg-fill ;;
  esac
  feh --no-fehbg "$flag" "$file" || return 1
  printf '%s\n' "$file" >"$WALLPAPER_FILE"
  printf '%s\n' "$mode" >"$WALLPAPER_MODE_FILE"
}

# ------------------------------------------------------------------ display ---
# X11 output settings via xrandr, plus Xft.dpi via xrdb. The current settings
# are saved to ~/.config/sxwm/display.conf and reapplied by xinitrc at login.

display_connected() {
  xrandr --query 2>/dev/null | awk '$2 == "connected" { print $1 }'
}

display_list_has() {
  case "
$1
" in
    *"
$2
"*) return 0 ;;
  esac
  return 1
}

display_state() {
  xrandr --query 2>/dev/null | awk -v out="$1" '
    $1 == out && $2 == "connected" {
      found = 1
      active = 0
      rot = "normal"
      refl = "normal"
      prim = "no"
      pos = "-"
      for (i = 3; i <= NF; i++) {
        if ($i ~ /^\(/) break
        if ($i == "primary") prim = "yes"
        else if ($i ~ /^[0-9]+x[0-9]+i?[+-][0-9]+[+-][0-9]+$/) {
          active = 1
          pos = $i
          sub(/^[0-9]+x[0-9]+i?/, "", pos)
        }
        else if ($i == "normal" || $i == "left" || $i == "inverted" || $i == "right") rot = $i
        else if ($i == "X" && $(i+1) == "and" && $(i+2) == "Y") { refl = "xy"; i += 3 }
        else if ($i == "X" && $(i+1) == "axis") { refl = "x"; i += 1 }
        else if ($i == "Y" && $(i+1) == "axis") { refl = "y"; i += 1 }
      }
    }
    END {
      if (!found) { active = 0; rot = "normal"; refl = "normal"; prim = "no"; pos = "-" }
      printf "%s %s %s %s %s\n", active, rot, refl, prim, pos
    }
  '
}

display_modes() {
  xrandr --query 2>/dev/null | awk -v out="$1" '
    $1 == out { inout = ($2 == "connected"); next }
    /^[^[:space:]]/ { inout = 0 }
    inout && $1 ~ /^[0-9]+x[0-9]+i?$/ && !seen[$1]++ { print $1 }
  '
}

display_current_mode() {
  xrandr --query 2>/dev/null | awk -v out="$1" '
    $1 == out { inout = ($2 == "connected"); next }
    /^[^[:space:]]/ { inout = 0 }
    inout && $1 ~ /^[0-9]+x[0-9]+i?$/ {
      for (i = 2; i <= NF; i++) {
        if (index($i, "*")) { print $1; exit }
      }
    }
  '
}

display_rates() {
  xrandr --query 2>/dev/null | awk -v out="$1" -v mode="$2" '
    $1 == out { inout = ($2 == "connected"); next }
    /^[^[:space:]]/ { inout = 0 }
    inout && $1 == mode {
      for (i = 2; i <= NF; i++) {
        r = $i
        gsub(/[*+]/, "", r)
        if (r ~ /^[0-9]+([.][0-9]+)?$/ && !seen[r]++) print r
      }
    }
  '
}

display_rate() {
  xrandr --query 2>/dev/null | awk -v out="$1" -v mode="$2" '
    $1 == out { inout = ($2 == "connected"); next }
    /^[^[:space:]]/ { inout = 0 }
    inout && $1 == mode {
      for (i = 2; i <= NF; i++) {
        if (index($i, "*")) {
          r = $i
          gsub(/[*+]/, "", r)
          print r
          exit
        }
      }
    }
  '
}

display_dpi_current() {
  xrdb -query 2>/dev/null | awk '$1 == "Xft.dpi:" { print $2; exit }'
}

display_summary() {
  sum_out=$1
  sum_state=$(display_state "$sum_out")
  set -- $sum_state
  sum_active=$1
  sum_rot=$2
  sum_refl=$3
  sum_prim=$4
  if [ "$sum_active" != 1 ]; then
    printf '%s — off' "$sum_out"
    return
  fi
  sum_mode=$(display_current_mode "$sum_out")
  sum_rate=$(display_rate "$sum_out" "$sum_mode")
  sum_text="$sum_out — $sum_mode"
  [ -n "$sum_rate" ] && sum_text="$sum_text @ $sum_rate Hz"
  [ "$sum_rot" != normal ] && sum_text="$sum_text, $sum_rot"
  [ "$sum_refl" != normal ] && sum_text="$sum_text, flip $sum_refl"
  [ "$sum_prim" = yes ] && sum_text="$sum_text, primary"
  printf '%s' "$sum_text"
}

display_active() {
  for active_out in $(display_connected); do
    active_state=$(display_state "$active_out")
    set -- $active_state
    [ "$1" = 1 ] && printf '%s\n' "$active_out"
  done
}

display_save_state() {
  save_dir=${DISPLAY_CONF%/*}
  mkdir -p "$save_dir" 2>/dev/null
  save_tmp="$DISPLAY_CONF.tmp.$$"
  {
    save_dpi=$(display_dpi_current)
    [ -n "$save_dpi" ] && printf 'dpi %s\n' "$save_dpi"
    for save_out in $(display_connected); do
      save_state=$(display_state "$save_out")
      set -- $save_state
      save_active=$1
      save_rot=$2
      save_refl=$3
      save_prim=$4
      save_pos=$5
      if [ "$save_active" != 1 ]; then
        printf 'off %s\n' "$save_out"
        continue
      fi
      save_mode=$(display_current_mode "$save_out")
      [ -n "$save_mode" ] || continue
      save_rate=$(display_rate "$save_out" "$save_mode")
      [ -n "$save_rate" ] || continue
      save_pos_arg=$(printf '%s' "$save_pos" | sed 's/^+//; s/+/x/g')
      printf 'output %s %s %s %s %s %s %s\n' \
        "$save_out" "$save_mode" "$save_rate" "$save_rot" "$save_refl" "$save_prim" "$save_pos_arg"
    done
  } >"$save_tmp" && mv -f "$save_tmp" "$DISPLAY_CONF"
}

display_apply_saved() {
  [ -f "$DISPLAY_CONF" ] || return 0
  saved_dpi=$(awk '$1 == "dpi" { print $2; exit }' "$DISPLAY_CONF")
  if [ -n "$saved_dpi" ] && command -v xrdb >/dev/null 2>&1; then
    case "$saved_dpi" in
      *[!0-9.]*) ;;
      *)
        printf 'Xft.dpi:\t%s\n' "$saved_dpi" | xrdb -merge >/dev/null 2>&1 || true
        ;;
    esac
  fi
  command -v xrandr >/dev/null 2>&1 || return 0

  saved_connected=$(display_connected)
  set --
  while read -r saved_tag saved_out saved_arg1 saved_arg2 saved_arg3 saved_arg4 saved_arg5 saved_arg6; do
    case "$saved_tag" in
      output)
        saved_mode=$saved_arg1
        saved_rate=$saved_arg2
        saved_rot=$saved_arg3
        saved_refl=$saved_arg4
        saved_prim=$saved_arg5
        saved_pos=$saved_arg6
        display_list_has "$saved_connected" "$saved_out" || continue
        display_list_has "$(display_modes "$saved_out")" "$saved_mode" || continue
        set -- "$@" --output "$saved_out" --mode "$saved_mode"
        if [ -n "$saved_rate" ] &&
          display_list_has "$(display_rates "$saved_out" "$saved_mode")" "$saved_rate"; then
          set -- "$@" --rate "$saved_rate"
        fi
        case "$saved_rot" in normal|left|inverted|right) set -- "$@" --rotate "$saved_rot" ;; esac
        case "$saved_refl" in normal|x|y|xy) set -- "$@" --reflect "$saved_refl" ;; esac
        case "$saved_pos" in
          *[!0-9x-]*|'') ;;
          *x*) set -- "$@" --pos "$saved_pos" ;;
        esac
        [ "$saved_prim" = yes ] && set -- "$@" --primary
        ;;
      off)
        display_list_has "$saved_connected" "$saved_out" || continue
        set -- "$@" --output "$saved_out" --off
        ;;
    esac
  done <"$DISPLAY_CONF"

  [ "$#" -gt 0 ] || return 0
  if ! xrandr "$@" >/dev/null 2>&1; then
    display_apply_saved_fallback
  fi
}

display_apply_saved_fallback() {
  saved_connected=$(display_connected)
  while read -r saved_tag saved_out saved_arg1 saved_arg2 saved_arg3 saved_arg4 saved_arg5 saved_arg6; do
    case "$saved_tag" in
      output)
        saved_mode=$saved_arg1
        saved_rate=$saved_arg2
        display_list_has "$saved_connected" "$saved_out" || continue
        display_list_has "$(display_modes "$saved_out")" "$saved_mode" || continue
        if [ -n "$saved_rate" ] &&
          display_list_has "$(display_rates "$saved_out" "$saved_mode")" "$saved_rate"; then
          xrandr --output "$saved_out" --mode "$saved_mode" --rate "$saved_rate" >/dev/null 2>&1 ||
            xrandr --output "$saved_out" --mode "$saved_mode" >/dev/null 2>&1 || true
        else
          xrandr --output "$saved_out" --mode "$saved_mode" >/dev/null 2>&1 || true
        fi
        ;;
      off)
        display_list_has "$saved_connected" "$saved_out" || continue
        xrandr --output "$saved_out" --off >/dev/null 2>&1 || true
        ;;
    esac
  done <"$DISPLAY_CONF"
}

display_resolution() {
  out=$1
  while :; do
    res_cur=$(display_current_mode "$out")
    res_items=""
    for res_mode in $(display_modes "$out"); do
      if [ "$res_mode" = "$res_cur" ]; then
        res_items="${res_items}● ${res_mode}
"
      else
        res_items="${res_items}  ${res_mode}
"
      fi
    done
    [ -n "$res_items" ] || { notify "Display" "No modes reported for $out"; return; }
    res_items="${res_items}Back"
    res_choice=$(printf '%s' "$res_items" | pick "Resolution: $out" -l 16)
    case "$res_choice" in
      *Back*|"") return ;;
    esac
    res_mode=$(printf '%s\n' "$res_choice" | awk '{ v = $1; if (v == "●") v = $2; print v }')
    case "$res_mode" in
      [0-9]*x[0-9]*) ;;
      *) continue ;;
    esac
    if xrandr --output "$out" --mode "$res_mode" 2>/dev/null; then
      display_save_state
    else
      notify "Display" "Could not set $res_mode on $out"
    fi
  done
}

display_refresh() {
  out=$1
  while :; do
    ref_mode=$(display_current_mode "$out")
    if [ -z "$ref_mode" ]; then
      notify "Display" "$out is off"
      return
    fi
    ref_cur=$(display_rate "$out" "$ref_mode")
    ref_items=""
    for ref_rate in $(display_rates "$out" "$ref_mode"); do
      if [ "$ref_rate" = "$ref_cur" ]; then
        ref_items="${ref_items}● ${ref_rate} Hz
"
      else
        ref_items="${ref_items}  ${ref_rate} Hz
"
      fi
    done
    [ -n "$ref_items" ] || { notify "Display" "No refresh rates reported for $ref_mode"; return; }
    ref_items="${ref_items}Back"
    ref_choice=$(printf '%s' "$ref_items" | pick "Refresh: $out ($ref_mode)" -l 12)
    case "$ref_choice" in
      *Back*|"") return ;;
    esac
    ref_rate=$(printf '%s\n' "$ref_choice" | awk '{ v = $1; if (v == "●") v = $2; print v }')
    case "$ref_rate" in
      ''|*[!0-9.]*) continue ;;
    esac
    if xrandr --output "$out" --mode "$ref_mode" --rate "$ref_rate" 2>/dev/null; then
      display_save_state
    else
      notify "Display" "Could not set ${ref_rate} Hz on $out"
    fi
  done
}

display_rotation() {
  out=$1
  while :; do
    rot_cur=$(display_state "$out" | awk '{ print $2 }')
    rot_items=""
    for rot_val in normal left inverted right; do
      if [ "$rot_val" = "$rot_cur" ]; then
        rot_items="${rot_items}● ${rot_val}
"
      else
        rot_items="${rot_items}  ${rot_val}
"
      fi
    done
    rot_items="${rot_items}Back"
    rot_choice=$(printf '%s' "$rot_items" | pick "Rotate: $out")
    case "$rot_choice" in
      *Back*|"") return ;;
    esac
    rot_val=$(printf '%s\n' "$rot_choice" | awk '{ v = $1; if (v == "●") v = $2; print v }')
    case "$rot_val" in normal|left|inverted|right) ;; *) continue ;; esac
    if xrandr --output "$out" --rotate "$rot_val" 2>/dev/null; then
      display_save_state
    else
      notify "Display" "Could not rotate $out"
    fi
  done
}

display_reflection() {
  out=$1
  while :; do
    refl_cur=$(display_state "$out" | awk '{ print $3 }')
    refl_items=""
    for refl_val in normal x y xy; do
      case "$refl_val" in
        normal) refl_label="normal" ;;
        x)      refl_label="x (mirror left-right)" ;;
        y)      refl_label="y (mirror top-bottom)" ;;
        xy)     refl_label="xy (mirror both)" ;;
      esac
      if [ "$refl_val" = "$refl_cur" ]; then
        refl_items="${refl_items}● ${refl_label}
"
      else
        refl_items="${refl_items}  ${refl_label}
"
      fi
    done
    refl_items="${refl_items}Back"
    refl_choice=$(printf '%s' "$refl_items" | pick "Reflect: $out")
    case "$refl_choice" in
      *Back*|"") return ;;
    esac
    refl_val=$(printf '%s\n' "$refl_choice" | awk '{ v = $1; if (v == "●") v = $2; print v }')
    case "$refl_val" in normal|x|y|xy) ;; *) continue ;; esac
    if xrandr --output "$out" --reflect "$refl_val" 2>/dev/null; then
      display_save_state
    else
      notify "Display" "Could not reflect $out"
    fi
  done
}

display_position() {
  out=$1
  while :; do
    pos_others=$(for pos_out in $(display_active); do
      [ "$pos_out" = "$out" ] || printf '%s\n' "$pos_out"
    done)
    if [ -z "$pos_others" ]; then
      notify "Display" "No other active display"
      return
    fi
    pos_items=""
    for pos_out in $pos_others; do
      pos_items="${pos_items}Left of ${pos_out}
Right of ${pos_out}
Above ${pos_out}
Below ${pos_out}
Mirror ${pos_out}
"
    done
    pos_items="${pos_items}Back"
    pos_choice=$(printf '%s' "$pos_items" | pick "Position: $out" -l 14)
    case "$pos_choice" in
      *Back*|"") return ;;
      "Left of "*)   pos_arg=--left-of; pos_ref=${pos_choice#Left of } ;;
      "Right of "*)  pos_arg=--right-of; pos_ref=${pos_choice#Right of } ;;
      "Above "*)     pos_arg=--above; pos_ref=${pos_choice#Above } ;;
      "Below "*)     pos_arg=--below; pos_ref=${pos_choice#Below } ;;
      "Mirror "*)    pos_arg=--same-as; pos_ref=${pos_choice#Mirror } ;;
      *) continue ;;
    esac
    display_list_has "$pos_others" "$pos_ref" || continue
    if xrandr --output "$out" "$pos_arg" "$pos_ref" 2>/dev/null; then
      display_save_state
    else
      notify "Display" "Could not move $out relative to $pos_ref"
    fi
  done
}

display_dpi_menu() {
  while :; do
    dpi_cur=$(display_dpi_current)
    [ -n "$dpi_cur" ] || dpi_cur="unset"
    dpi_items="Xft.dpi: $dpi_cur"
    for dpi_val in 96 108 120 132 144 168 192; do
      dpi_pct=$(awk -v v="$dpi_val" 'BEGIN { printf "%g%%", v * 100 / 96 }')
      if awk -v a="$dpi_cur" -v b="$dpi_val" 'BEGIN { exit !(a != "" && a + 0 == b + 0) }'; then
        dpi_mark="●"
      else
        dpi_mark=" "
      fi
      dpi_items="${dpi_items}
${dpi_mark} ${dpi_val} DPI (${dpi_pct})"
    done
    dpi_items="${dpi_items}
Custom DPI...
Back"
    dpi_choice=$(printf '%s\n' "$dpi_items" | pick "Display DPI" -l 12)
    case "$dpi_choice" in
      *Back*|"") return ;;
      "Xft.dpi:"*) continue ;;
      *Custom*)
        dpi_val=$(pick "DPI (48-384)" </dev/null)
        [ -n "$dpi_val" ] || continue
        ;;
      *)
        dpi_val=$(printf '%s\n' "$dpi_choice" | awk '{ v = $1; if (v == "●") v = $2; print v }')
        ;;
    esac
    if ! printf '%s\n' "$dpi_val" | grep -Eq '^[0-9]+([.][0-9]+)?$'; then
      notify "Display" "Invalid DPI: $dpi_val"
      continue
    fi
    if ! awk -v v="$dpi_val" 'BEGIN { exit !(v >= 48 && v <= 384) }'; then
      notify "Display" "DPI must be between 48 and 384"
      continue
    fi
    if printf 'Xft.dpi:\t%s\n' "$dpi_val" | xrdb -merge 2>/dev/null; then
      display_save_state
      notify "Display" "Xft.dpi set to ${dpi_val}. Restart apps to apply."
    else
      notify "Display" "Could not set Xft.dpi"
    fi
  done
}

display_output_menu() {
  out=$1
  while :; do
    out_state=$(display_state "$out")
    set -- $out_state
    out_active=$1
    out_rot=$2
    out_refl=$3
    out_prim=$4
    out_pos=$5
    out_others=""
    for out_other in $(display_active); do
      [ "$out_other" = "$out" ] || out_others="${out_others} ${out_other}"
    done
    out_items="$(display_summary "$out")"
    if [ "$out_active" = 1 ]; then
      out_mode=$(display_current_mode "$out")
      out_rate=$(display_rate "$out" "$out_mode")
      out_items="${out_items}
Resolution: ${out_mode}
Refresh rate: ${out_rate:-?} Hz
Rotation: ${out_rot}
Reflection: ${out_refl}"
      [ "$out_prim" != yes ] && out_items="${out_items}
Set as primary"
      [ -n "$out_others" ] && out_items="${out_items}
Position: ${out_pos}"
      out_items="${out_items}
Auto configure"
      [ -n "$out_others" ] && out_items="${out_items}
Turn off"
    else
      out_items="${out_items}
Auto configure / enable"
    fi
    out_items="${out_items}
Back"
    out_choice=$(printf '%s\n' "$out_items" | pick "Display: $out" -l 16)
    case "$out_choice" in
      *Back*|"") return ;;
      *"Resolution:"*)    display_resolution "$out" ;;
      *"Refresh rate:"*)  display_refresh "$out" ;;
      *"Rotation:"*)      display_rotation "$out" ;;
      *"Reflection:"*)    display_reflection "$out" ;;
      *"Set as primary"*)
        if xrandr --output "$out" --primary 2>/dev/null; then
          display_save_state
        else
          notify "Display" "Could not make $out primary"
        fi
        ;;
      *"Position:"*)      display_position "$out" ;;
      *"Auto configure"*)
        if xrandr --output "$out" --auto 2>/dev/null; then
          display_save_state
        else
          notify "Display" "Could not auto-configure $out"
        fi
        ;;
      *"Turn off"*)
        if xrandr --output "$out" --off 2>/dev/null; then
          display_save_state
        else
          notify "Display" "Could not turn off $out"
        fi
        ;;
    esac
  done
}

display() {
  if ! command -v xrandr >/dev/null 2>&1; then
    notify "Display" "xrandr is not installed"
    return
  fi
  while :; do
    disp_items=""
    for disp_out in $(display_connected); do
      [ -n "$disp_items" ] && disp_items="${disp_items}
"
      disp_items="${disp_items}󰍹 $(display_summary "$disp_out")"
    done
    [ -n "$disp_items" ] || disp_items="No connected displays"
    disp_dpi=$(display_dpi_current)
    [ -n "$disp_dpi" ] || disp_dpi="unset"
    disp_items="${disp_items}
DPI: ${disp_dpi}
Auto configure all displays
Back"
    disp_choice=$(printf '%s\n' "$disp_items" | pick "Display" -l 18)
    case "$disp_choice" in
*Back*|"") back_main ;;
      *"DPI:"*) display_dpi_menu ;;
      *"Auto configure all"*)
        if xrandr --auto 2>/dev/null; then
          display_save_state
          notify "Display" "Auto-configured all displays"
        else
          notify "Display" "Could not auto-configure displays"
        fi
        ;;
      *)
        disp_out=${disp_choice#* }
        disp_out=${disp_out%% *}
        if display_list_has "$(display_connected)" "$disp_out"; then
          display_output_menu "$disp_out"
        fi
        ;;
    esac
  done
}

# ------------------------------------------------------------------- menus ---
main() {
  set -- \
    "󰀻 Apps" \
    "󰖲 Windows" \
    "󰧨 Workspaces" \
    "󰍹 Display" \
    "󰐥 Session"

  media=$(media_line) || media="nothing playing"
  set -- "$@" "󰎆 Media: $media"

  if command -v wpctl >/dev/null 2>&1; then
    vol=$(volume_percent)
    if volume_muted; then vol_text="muted"; else vol_text="${vol}%"; fi
  else
    vol_text="unavailable"
  fi
  set -- "$@" "󰕾 Volume: $vol_text"

  if command -v nmcli >/dev/null 2>&1; then
    ssid=$(wifi_ssid)
    if [ -n "$ssid" ]; then
      set -- "$@" "󰤨 Wi-Fi: $ssid"
    else
      set -- "$@" "󰤨 Wi-Fi: $(wifi_radio)"
    fi
  fi

  if command -v bluetoothctl >/dev/null 2>&1; then
    bt=$(bluetoothctl show 2>/dev/null | sed -n 's/^[[:space:]]*Powered: //p')
    [ -n "$bt" ] && set -- "$@" "󰂯 Bluetooth: $bt"
  fi

  if bat_path=$(battery_path); then
    cap=$(cat "$bat_path/capacity" 2>/dev/null)
    state=$(cat "$bat_path/status" 2>/dev/null)
    set -- "$@" "󰁹 Battery: ${cap}% ($state)"
  fi

  bright=$(brightness_percent)
  [ -n "$bright" ] && set -- "$@" "󰃠 Brightness: ${bright}%"

  if command -v dunstctl >/dev/null 2>&1; then
    waiting=$(dunstctl count waiting 2>/dev/null)
    if [ "$(dunstctl is-paused 2>/dev/null)" = "true" ]; then
      set -- "$@" "󰂚 Notifications: paused"
    else
      set -- "$@" "󰂚 Notifications: ${waiting:-0}"
    fi
  fi

  set -- "$@" \
    "󰖐 Weather: $(weather_status)" \
    "󰸉 Wallpaper" \
    "󰋩 Fastfetch" \
    "󰺿 Notes" \
    "󰋽 System" \
    "󰥔 Clock: $(date '+%-I:%M %p')" \
    "󰗼 Exit"

  choice=$(printf '%s\n' "$@" | pick "Menu" -l 18)
  case "$choice" in
    *Exit*|"") exit 0 ;;
    *Apps*)      exec "$HOME/.config/sxwm/scripts/dmenu-run.sh" ;;
    *Windows*)   exec "$SELF" windows ;;
    *Workspaces*) exec "$SELF" workspaces ;;
    *Display*)   exec "$SELF" display ;;
    *Session*)   exec "$SELF" session ;;
    *Media*)     exec "$SELF" media ;;
    *Volume*)    exec "$SELF" volume ;;
    *Wi-Fi*)     exec "$SELF" wifi ;;
    *Bluetooth*) exec "$SELF" bluetooth ;;
    *Battery*)   exec "$SELF" battery ;;
    *Brightness*) exec "$SELF" brightness ;;
    *Notifications*) exec "$SELF" notifications ;;
    *Weather*)   exec "$SELF" weather ;;
    *Wallpaper*) exec "$SELF" wallpaper ;;
    *Fastfetch*) exec "$SELF" fastfetch ;;
    *Notes*)     exec "$SELF" notes ;;
    *System*)    exec "$SELF" system ;;
    *Clock*)     exec "$SELF" clock ;;
  esac
}

windows() {
  tmp=$(mktemp) || exit 1
  wmctrl -l 2>/dev/null |
    awk '{ printf "%d\t%s\t%s\t", NR, $1, $2; $1 = $2 = $3 = ""; sub(/^ +/, ""); print }' \
    >"$tmp"

  if [ ! -s "$tmp" ]; then
    rm -f "$tmp"
    notify "sxwm" "No windows"
    return
  fi

  choice=$({
      awk -F'\t' '{
        if ($3 >= 0) printf "%d  %s  [ws %d]\n", $1, $4, $3 + 1
        else print $1 "  " $4 "  [all]"
      }' "$tmp"
      printf '%s\n' "󰐦 Back to menu"
    } | pick "Windows")

  if [ -z "$choice" ]; then rm -f "$tmp"; return; fi
  case "$choice" in
    *Back*) rm -f "$tmp"; back_main ;;
  esac

  num=${choice%%  *}
  id=$(awk -F'\t' -v n="$num" '$1 == n { print $2 }' "$tmp")
  desk=$(awk -F'\t' -v n="$num" '$1 == n { print $3 }' "$tmp")
  rm -f "$tmp"

  case "$desk" in
    ''|-1) ;;
    *) xdotool key --clearmodifiers "super+$((desk + 1))"; sleep 0.2 ;;
  esac
  wmctrl -ia "$id" 2>/dev/null || xdotool windowactivate "$id" 2>/dev/null
}

workspaces() {
  cur=$(current_workspace)
  items=""
  add() {
    if [ -z "$items" ]; then items=$1; else items="$items
$1"; fi
  }

  n=1
  while [ "$n" -le 9 ]; do
    if [ "$n" -eq "$((cur + 1))" ]; then
      add "● ${n}"
    else
      add "  ${n}"
    fi
    n=$((n + 1))
  done
  n=1
  while [ "$n" -le 9 ]; do
    add "Move window -> ${n}"
    n=$((n + 1))
  done
  add "Previous workspace"
  add "󰐦 Back to menu"

  choice=$(printf '%s\n' "$items" | pick "Workspaces")
  case "$choice" in
    *Back*)     back_main ;;
    *Previous*) xdotool key --clearmodifiers super+Tab ;;
    *"Move window -> "*)
      n=${choice##*-> }
      xdotool key --clearmodifiers "super+shift+${n}"
      ;;
    *)
      n=$(printf '%s' "$choice" | tr -cd '0-9')
      if [ -n "$n" ]; then
        xdotool key --clearmodifiers "super+${n}"
      fi
      ;;
  esac
}

session() {
  choice=$(printf '%s\n' \
    "󰌾 Lock" \
    "󰍃 Logout" \
    "󰑐 Reload sxwm" \
    "󰒲 Suspend" \
    "󰜉 Reboot" \
    "󰐥 Shutdown" \
    "󰐦 Back to menu" |
    pick "Session")

  case "$choice" in
    *Back*) back_main ;;
    *Lock*)
      if command -v i3lock >/dev/null 2>&1; then
        i3lock -c 000000
      else
        slock
      fi
      ;;
    *Logout*)
      for pid in $(pgrep -x sxwm 2>/dev/null); do
        [ "$pid" = "$$" ] && continue
        tr '\0' '\n' <"/proc/$pid/environ" 2>/dev/null |
          grep -qx "DISPLAY=$DISPLAY" && kill -TERM "$pid"
      done
      ;;
    *Reload*)    xdotool key --clearmodifiers super+ctrl+r ;;
    *Suspend*)   systemctl suspend ;;
    *Reboot*)    systemctl reboot ;;
    *Shutdown*)  systemctl poweroff ;;
  esac
}

media() {
  if ! command -v playerctl >/dev/null 2>&1; then
    notify "Media" "playerctl is not installed"
    return
  fi

  while :; do
    status=$(playerctl status 2>/dev/null)
    if [ -z "$status" ]; then
      choice=$(printf '%s\n' "No active player" "Back" | pick "Media")
      case "$choice" in
        *Back*|"") back_main ;;
      esac
      continue
    fi

    meta=$(playerctl metadata --format '{{artist}} - {{title}}' 2>/dev/null | cut -c1-56)
    [ "$meta" = " - " ] && meta=""

    choice=$(printf '%s\n' \
      "󰎆 ${status}${meta:+: $meta}" \
      "Play/Pause" \
      "Next" \
      "Previous" \
      "Stop" \
      "Back" |
      pick "Media")

    case "$choice" in
      *Back*|"") back_main ;;
      *Play*)     playerctl play-pause ;;
      *Next*)     playerctl next ;;
      *Previous*) playerctl previous ;;
      *Stop*)     playerctl stop ;;
    esac
  done
}

volume() {
  if ! command -v wpctl >/dev/null 2>&1; then
    notify "Volume" "wpctl (pipewire) is not installed"
    return
  fi

  while :; do
    pct=$(volume_percent)
    if volume_muted; then state=" (muted)"; else state=""; fi

    choice=$(printf '%s\n' \
      "󰕾 Volume: ${pct}%${state}" \
      "󰝟 Mute/Unmute" \
      "Volume up 5%" \
      "Volume down 5%" \
      "Set 25%" \
      "Set 50%" \
      "Set 75%" \
      "Set 100%" \
      "Back" |
      pick "Volume")

    case "$choice" in
      *Back*|"") back_main ;;
      *Mute*)     "$OSD" volume-mute ;;
      *up*)       "$OSD" volume-up ;;
      *down*)     "$OSD" volume-down ;;
      *"25%"*)    "$OSD" volume-set 25 ;;
      *"50%"*)    "$OSD" volume-set 50 ;;
      *"75%"*)    "$OSD" volume-set 75 ;;
      *"100%"*)   "$OSD" volume-set 100 ;;
    esac
  done
}

wifi() {
  if ! command -v nmcli >/dev/null 2>&1; then
    notify "Wi-Fi" "NetworkManager (nmcli) is not installed"
    return
  fi

  while :; do
    radio=$(wifi_radio)
    ssid=$(wifi_ssid)
    if [ "$radio" = "disabled" ]; then
      state="off"
    elif [ -n "$ssid" ]; then
      state="$ssid"
    else
      state="on"
    fi

    nets=$(nmcli -t -f SSID,SIGNAL dev wifi list 2>/dev/null |
      awk -F: 'NF >= 2 && $1 != "" && !seen[$1]++ { printf "%s  %s%%\n", $1, $2 }')

    if [ "$radio" = "disabled" ]; then
      items="󰤨 Wi-Fi: off
󰤨 Turn Wi-Fi on"
    else
      items="󰤨 Wi-Fi: ${state}
󰤭 Turn Wi-Fi off
󰈀 Disconnect
󰑐 Rescan"
      [ -n "$nets" ] && items="${items}
${nets}"
    fi
    items="${items}
Back"

    choice=$(printf '%s\n' "$items" | pick "Wi-Fi" -l 14)

    case "$choice" in
      *Back*|"") back_main ;;
      *"Turn Wi-Fi on"*)  nmcli radio wifi on ;;
      *"Turn Wi-Fi off"*) nmcli radio wifi off ;;
      *Disconnect*)
        dev=$(wifi_device)
        [ -n "$dev" ] && nmcli device disconnect "$dev"
        ;;
      *Rescan*)
        nmcli dev wifi rescan >/dev/null 2>&1
        sleep 1
        ;;
      *"Wi-Fi:"*) : ;;
      *)
        ssid=$(printf '%s' "$choice" | sed 's/  [0-9][0-9]*%$//')
        [ -n "$ssid" ] || continue
        if nmcli dev wifi connect "$ssid" >/dev/null 2>&1; then
          notify "Wi-Fi" "Connected to $ssid"
        else
          kitty -e sh -c 'nmcli --ask dev wifi connect "$1"; printf "\nPress Enter to close"; read _' sh "$ssid"
        fi
        ;;
    esac
  done
}

bluetooth() {
  if ! command -v bluetoothctl >/dev/null 2>&1; then
    notify "Bluetooth" "bluez-utils is not installed"
    return
  fi

  while :; do
    powered=$(bluetoothctl show 2>/dev/null | sed -n 's/^[[:space:]]*Powered: //p')
    [ -n "$powered" ] || powered="unknown"

    tmp=$(mktemp) || exit 1
    bluetoothctl devices Paired 2>/dev/null |
      awk '{ mac = $2; $1 = $2 = ""; sub(/^ +/, ""); printf "%d\t%s\t%s\n", NR, mac, $0 }' \
      >"$tmp"

    items="󰂯 Bluetooth: ${powered}"
    if [ "$powered" = "yes" ]; then
      items="${items}
󰂲 Turn Bluetooth off"
    else
      items="${items}
󰂯 Turn Bluetooth on"
    fi

    if [ -s "$tmp" ]; then
      while IFS='	' read -r num mac name; do
        if bluetoothctl info "$mac" 2>/dev/null | grep -q 'Connected: yes'; then
          items="${items}
󰂱 ${name}  [connected]"
        else
          items="${items}
󰂯 ${name}"
        fi
      done <"$tmp"
    else
      items="${items}
No paired devices"
    fi
    items="${items}
Back"

    choice=$(printf '%s\n' "$items" | pick "Bluetooth" -l 14)

    case "$choice" in
      *Back*|"")             rm -f "$tmp"; back_main ;;
      *"Turn Bluetooth on"*) bluetoothctl power on >/dev/null 2>&1 ;;
      *"Turn Bluetooth off"*) bluetoothctl power off >/dev/null 2>&1 ;;
      *"Bluetooth:"*|*"No paired"*) : ;;
      *)
        name=$(printf '%s' "$choice" | sed 's/^󰂱 //; s/^󰂯 //; s/  \[connected\]$//')
        mac=$(awk -F'\t' -v n="$name" '$3 == n { print $2; exit }' "$tmp")
        if [ -n "$mac" ]; then
          if bluetoothctl info "$mac" 2>/dev/null | grep -q 'Connected: yes'; then
            bluetoothctl disconnect "$mac" >/dev/null 2>&1
          else
            bluetoothctl connect "$mac" >/dev/null 2>&1
          fi
        fi
        ;;
    esac
    rm -f "$tmp"
  done
}

battery() {
  path=$(battery_path) || { notify "Battery" "No battery found"; return; }

  while :; do
    cap=$(cat "$path/capacity" 2>/dev/null)
    state=$(cat "$path/status" 2>/dev/null)
    model=$(cat "$path/model_name" 2>/dev/null)

    choice=$(printf '%s\n' \
      "󰁹 Battery: ${cap}% (${state})" \
      "${model:-Battery}" \
      "Refresh" \
      "Back" |
      pick "Battery")

    case "$choice" in
      *Back*|"") back_main ;;
    esac
  done
}

brightness() {
  if ! command -v brightnessctl >/dev/null 2>&1; then
    notify "Brightness" "brightnessctl is not installed"
    return
  fi

  while :; do
    pct=$(brightness_percent)
    choice=$(printf '%s\n' \
      "󰃠 Brightness: ${pct}%" \
      "Brightness up 5%" \
      "Brightness down 5%" \
      "Set 25%" \
      "Set 50%" \
      "Set 75%" \
      "Set 100%" \
      "Back" |
      pick "Brightness")

    case "$choice" in
      *Back*|"") back_main ;;
      *up*)      "$OSD" brightness-up ;;
      *down*)    "$OSD" brightness-down ;;
      *"25%"*)   "$OSD" brightness-set 25 ;;
      *"50%"*)   "$OSD" brightness-set 50 ;;
      *"75%"*)   "$OSD" brightness-set 75 ;;
      *"100%"*)  "$OSD" brightness-set 100 ;;
    esac
  done
}

notifications() {
  if ! command -v dunstctl >/dev/null 2>&1; then
    notify "Notifications" "dunstctl is not installed"
    return
  fi

  while :; do
    waiting=$(dunstctl count waiting 2>/dev/null)
    if [ "$(dunstctl is-paused 2>/dev/null)" = "true" ]; then dnd="on"; else dnd="off"; fi

    choice=$(printf '%s\n' \
      "󰂚 Notifications: ${waiting:-0} waiting" \
      "Do not disturb: ${dnd}" \
      "Show last notification" \
      "Clear all" \
      "Back" |
      pick "Notifications")

    case "$choice" in
      *Back*|"") back_main ;;
      *"Do not disturb"*) dunstctl set-paused toggle ;;
      *"Show last"*)      dunstctl history-pop ;;
      *"Clear all"*)      dunstctl clear-all ;;
    esac
  done
}

weather_age() {
  [ -f "$WEATHER_FILE" ] || return 1
  modified=$(stat -c %Y "$WEATHER_FILE" 2>/dev/null || printf '0')
  printf '%s' "$(( $(date +%s) - modified ))"
}

weather() {
  if [ ! -f "$WEATHER_FILE" ]; then
    weather_refresh
  elif [ "$(weather_age)" -gt 900 ]; then
    # Keep the menu instant: show the cached reading and refresh for next time.
    (weather_refresh >/dev/null 2>&1 &)
  fi

  while :; do
    if weather_read; then
      icon=$(weather_icon "$w_condition")
      current="$icon ${w_condition} ${w_temp}"
      details="Feels like: ${w_feels}"
      hum="Humidity: ${w_humidity}"
      wind="Wind: ${w_wind}"
    else
      current="󰖔 no cached weather"
      details="Feels like: —"
      hum="Humidity: —"
      wind="Wind: —"
    fi

    choice=$(printf '%s\n' \
      "$current" \
      "$details" \
      "$hum" \
      "$wind" \
      "󰑐 Refresh" \
      "Full forecast in terminal" \
      "Back" |
      pick "Weather" -l 10)

    case "$choice" in
      *Back*|"") back_main ;;
      *Refresh*) weather_refresh ;;
      *Forecast*) kitty -e sh -c 'curl -s "wttr.in/?0" | less -R' ;;
    esac
  done
}

# Shared photo browser: shows each photo in a borderless feh window while a
# dmenu offers actions for it. Next/Previous keep flipping through photos.
# Emits "<choice>\t<file>" for every action that should be handled by the
# caller, and handles Next/Previous/Back internally. Exits when Back/Esc.
photo_browser() {
  dir=$1
  pattern=$2
  prompt=$3
  shift 3

  files=$(find "$dir" -maxdepth 1 -type f -iregex "$pattern" 2>/dev/null | LC_ALL=C sort)
  if [ -z "$files" ]; then
    notify "$prompt" "No photos in $dir"
    exit 0
  fi
  total=$(printf '%s\n' "$files" | wc -l)
  i=1
  while :; do
    file=$(printf '%s\n' "$files" | sed -n "${i}p")
    name=$(basename "$file")
    feh -x -g 1020x660 --scale-down --image-bg black "$file" 2>/dev/null &
    fpid=$!
    choice=$(printf '%s\n' "$@" |
      "$DMENU" -p "${prompt} ${i}/${total}: ${name}")
    kill "$fpid" 2>/dev/null
    wait "$fpid" 2>/dev/null
    case "$choice" in
      ""|Back)          exit 0 ;;
      *Next*)           i=$(( i % total + 1 )) ;;
      *Previous*)       i=$(( (i + total - 2) % total + 1 )) ;;
      *Random*)         i=$(( (RANDOM % total) + 1 )) ;;
      *)                printf '%s\t%s\n' "$choice" "$file" ;;
    esac
  done
}

wallpaper() {
  dir="$HOME/Pictures/Wallpapers"
  while :; do
    result=$(photo_browser "$dir" '.*\.\(jpe?g\|png\|webp\)' "Wallpaper" \
      "󰸉 Fill (crop)" \
      "󰹣 Fit (borders)" \
      "󰉬 Stretch" \
      "󰍟 Center" \
      "󰕮 Tile" \
      "󰊕 Next" \
      "󰊔 Previous" \
      "󰒲 Random photo" \
      "󰗼 Solid black" \
      "Back")
    if [ -z "$result" ]; then
      back_main
    fi
    action=${result%%	*}
    file=${result#*	}
    case "$action" in
      *"Fill (crop)"*)   apply_wallpaper_mode "$file" fill ;;
      *"Fit (borders)"*) apply_wallpaper_mode "$file" fit ;;
      *Stretch*)         apply_wallpaper_mode "$file" stretch ;;
      *Center*)          apply_wallpaper_mode "$file" center ;;
      *Tile*)            apply_wallpaper_mode "$file" tile ;;
      *"Solid black"*)
        xsetroot -solid '#000000'
        rm -f "$WALLPAPER_FILE"
        ;;
    esac
  done
}

fastfetch_photo() {
  dir="$HOME/Pictures/fastfetch"
  while :; do
    # Every regular file counts, including photos saved without an extension.
    result=$(photo_browser "$dir" '.*' "Fastfetch" \
      "󰋩 Set as fastfetch photo" \
      "󰊕 Next" \
      "󰊔 Previous" \
      "󰒲 Random photo" \
      "󰋩 Cycle all photos" \
      "Back")
    if [ -z "$result" ]; then
      back_main
    fi
    action=${result%%	*}
    file=${result#*	}
    case "$action" in
      *"Set as fastfetch photo"*)
        mkdir -p "$(dirname "$FASTFETCH_PHOTO_FILE")"
        printf '%s\n' "$file" >"$FASTFETCH_PHOTO_FILE"
        notify "Fastfetch" "Pinned $(basename "$file")"
        ;;
      *"Cycle all photos"*)
        rm -f "$FASTFETCH_PHOTO_FILE"
        notify "Fastfetch" "Cycling all photos"
        ;;
    esac
  done
}

notes() {
  mkdir -p "$HOME/.local/share"
  touch "$HOME/.local/share/notes.md"
  exec kitty -e nvim "$HOME/.local/share/notes.md"
}

system() {
  kernel=$(uname -r)
  cpu=$(awk -F: '/model name/ { sub(/^ +/, "", $2); print $2; exit }' /proc/cpuinfo)
  mem=$(free -h 2>/dev/null | awk '/^Mem:/ { print $3 " / " $2 }')
  disk=$(df -h / 2>/dev/null | awk 'NR == 2 { print $3 " / " $2 " (" $5 ")" }')
  up=$(uptime -p 2>/dev/null | sed 's/^up //')

  choice=$(printf '%s\n' \
    "󰋽 System" \
    "Kernel: $kernel" \
    "CPU: $cpu" \
    "Memory: $mem" \
    "Disk /: $disk" \
    "Uptime: $up" \
    "Open htop" \
    "Open fastfetch" \
    "Back" |
    pick "System" -l 10)

  case "$choice" in
    *Back*)      back_main ;;
    *htop*)      kitty -e htop ;;
    *fastfetch*) kitty -e sh -c 'fastfetch; printf "\nPress Enter to close"; read _' ;;
  esac
}

clock() {
  while :; do
    choice=$(printf '%s\n' \
      "󰥔 $(date '+%H:%M:%S')" \
      "󰃭 $(date '+%A, %d %B %Y')" \
      "$(cal)" \
      "Back" |
      pick "Clock" -l 12)
    case "$choice" in
      *Back*|"") back_main ;;
    esac
  done
}

case "$section" in
  main|"")      main ;;
  windows)      windows ;;
  workspaces)   workspaces ;;
  display)      display ;;
  display-apply) display_apply_saved ;;
  session)      session ;;
  media)        media ;;
  volume)       volume ;;
  wifi)         wifi ;;
  bluetooth)    bluetooth ;;
  battery)      battery ;;
  brightness)   brightness ;;
  notifications) notifications ;;
  weather)      weather ;;
  wallpaper)    wallpaper ;;
  fastfetch)    fastfetch_photo ;;
  notes)        notes ;;
  system)       system ;;
  clock)        clock ;;
  refresh-weather) weather_refresh ;;
  *)
    printf 'menu.sh: unknown section %s\n' "$section" >&2
    exit 1
    ;;
esac
