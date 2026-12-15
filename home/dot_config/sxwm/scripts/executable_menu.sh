#!/bin/sh
# The Noctalia/DWM bar, without the bar.
#
# Every widget that used to live in Polybar (power, media, workspaces,
# window list, battery, Wi-Fi, volume, system info, notifications,
# weather, wallpaper, notes, clock) is a dmenu menu here.
#
# Usage: menu.sh [section]
#   main|windows|workspaces|session|media|volume|wifi|bluetooth|
#   battery|brightness|notifications|weather|wallpaper|system|clock|notes

export PATH="$HOME/.local/bin:$HOME/.config/sxwm/scripts:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin${PATH:+:$PATH}"

SELF="$HOME/.config/sxwm/scripts/menu.sh"
DMENU="$HOME/.config/sxwm/scripts/dmenu.sh"
OSD="$HOME/.config/sxwm/scripts/osd.sh"
WEATHER_FILE="$HOME/.cache/sxwm/weather"
WALLPAPER_FILE="$HOME/.config/sxwm/wallpaper"
section=${1:-main}

pick() {
  prompt=$1
  shift
  "$DMENU" -p "$prompt" "$@"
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
  feh --no-fehbg --bg-fill "$1" || return 1
  printf '%s\n' "$1" >"$WALLPAPER_FILE"
}

# ------------------------------------------------------------------- menus ---
main() {
  set -- \
    "󰀻 Apps" \
    "󰖲 Windows" \
    "󰧨 Workspaces" \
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
    "󰺿 Notes" \
    "󰋽 System" \
    "󰥔 Clock: $(date '+%-I:%M %p')"

  choice=$(printf '%s\n' "$@" | pick "Menu" -l 18)
  case "$choice" in
    *Apps*)      exec "$HOME/.config/sxwm/scripts/dmenu-run.sh" ;;
    *Windows*)   exec "$SELF" windows ;;
    *Workspaces*) exec "$SELF" workspaces ;;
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

  choice=$(awk -F'\t' '{
      if ($3 >= 0) printf "%d  %s  [ws %d]\n", $1, $4, $3 + 1
      else print $1 "  " $4 "  [all]"
    }' "$tmp" | pick "Windows")

  if [ -z "$choice" ]; then rm -f "$tmp"; return; fi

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

  choice=$(printf '%s\n' "$items" | pick "Workspaces")
  case "$choice" in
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
    "󰐥 Shutdown" |
    pick "Session")

  case "$choice" in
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
        *Back*|"") return ;;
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
      *Back*|"") return ;;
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
      *Back*|"") return ;;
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
      *Back*|"")      return ;;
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
      *Back*|"")             rm -f "$tmp"; return ;;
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
      *Back*|"") return ;;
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
      *Back*|"") return ;;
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
      *Back*|"") return ;;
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
      *Back*|"") return ;;
      *Refresh*) weather_refresh ;;
      *Forecast*) kitty -e sh -c 'curl -s "wttr.in/?0" | less -R' ;;
    esac
  done
}

wallpaper() {
  dir="$HOME/Pictures/Wallpapers"
  while :; do
    files=$(find "$dir" -maxdepth 1 -type f \
      \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
      -printf '%f\n' 2>/dev/null | sort)

    items="󰒲 Random
󰸉 Solid black"
    [ -n "$files" ] && items="${items}
${files}"
    items="${items}
Back"

    choice=$(printf '%s\n' "$items" | pick "Wallpaper" -l 16)

    case "$choice" in
      *Back*|"") return ;;
      *Random*)
        file=$(printf '%s\n' "$files" | shuf -n 1)
        [ -n "$file" ] && apply_wallpaper "$dir/$file"
        ;;
      *"Solid black"*)
        xsetroot -solid '#000000'
        rm -f "$WALLPAPER_FILE"
        ;;
      *)
        [ -f "$dir/$choice" ] && apply_wallpaper "$dir/$choice"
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
    "Open fastfetch" |
    pick "System" -l 10)

  case "$choice" in
    *htop*)      kitty -e htop ;;
    *fastfetch*) kitty -e sh -c 'fastfetch; printf "\nPress Enter to close"; read _' ;;
  esac
}

clock() {
  printf '%s\n' \
    "󰥔 $(date '+%H:%M:%S')" \
    "󰃭 $(date '+%A, %d %B %Y')" \
    "$(cal)" |
    pick "Clock" -l 12
}

case "$section" in
  main|"")      main ;;
  windows)      windows ;;
  workspaces)   workspaces ;;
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
  notes)        notes ;;
  system)       system ;;
  clock)        clock ;;
  refresh-weather) weather_refresh ;;
  *)
    printf 'menu.sh: unknown section %s\n' "$section" >&2
    exit 1
    ;;
esac
