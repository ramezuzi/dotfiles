#!/bin/sh
# Icon-only open application list, replacing the Noctalia taskbar widget.
# Each icon is clickable and activates that window.

export PATH="$HOME/.config/dwm/bin:$PATH"

wmctrl -l -x 2>/dev/null | while read -r id desktop class host title; do
  case "$class" in
    *polybar*|*rofi*|*dunst*|*Xephyr*) continue ;;
  esac

  case "$class" in
    *kitty*|*ghostty*|*Alacritty*|*alacritty*|*wezterm*|*xterm*|*XTerm*|*st-256color*|*st.st*) icon= ;;
    *luciole*|*Luciole*|*Nautilus*|*nautilus*)                                  icon=󰉋 ;;
    *zen*|*firefox*|*Firefox*)                            icon=󰈹 ;;
    *helium*|*chrom*|*Chrom*)                             icon= ;;
    *nvim*|*neovide*|*Neovide*)                           icon= ;;
    *zed*|*Zed*|*code*|*Code*)                            icon= ;;
    *mpv*|*mpv*)                                          icon=󰐊 ;;
    *)                                                    icon= ;;
  esac

  # Polybar action tags make each icon focus its own window.
  printf '%%{A1:xdotool windowactivate %s:}%%{T2}%s%%{T-}%%{A} ' "$id" "$icon"
done
printf '\n'
