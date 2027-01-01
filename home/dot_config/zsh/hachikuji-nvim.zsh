# Neovim Rose Pine Pmenu colors for hachikuji + footer timing.
#
# hachikuji renders the popup itself and only knows the 16 terminal palette
# colors, so we override its _hk_draw (loaded right after the plugin) to emit
# truecolor region_highlight specs copied from Neovim's effective highlights
# in ~/.config/nvim (rose-pine with the no_rgb xterm quantization):
#
#   Pmenu       bg #262626  fg #8787af   (panel + item text)
#   PmenuSel    bg #303030  fg #d7d7ff   (selected row)
#   FloatBorder fg #5f5f87               (frame)
#
# Icons keep Rose Pine accents: love #eb6f92, foam #9ccfd8, iris #c4a7e7,
# gold #f6c177, rose #ebbcba (helper palette indices 1/2/4/5/6).
#
# The bottom border also gets the reference popup's footer: current/total and
# the completion round-trip time, e.g. `╰─ 1/29: 3.9ms ─────╯`.

typeset -gF _hk_ms=0.0

# Time each helper response from request write to frame arrival.
functions -c _hk_frame _hk_frame_upstream
_hk_frame() {
  emulate -L zsh
  local -i before=$_hk_inflight rc
  local -F now=$EPOCHREALTIME sent=$_hk_sent
  _hk_frame_upstream "$@"
  rc=$?
  if (( before && _hk_inflight != before )); then
    _hk_ms=$(( (now - sent) * 1000 ))
  fi
  return rc
}

_hk_draw() {
  emulate -L zsh
  local ghost=${POSTDISPLAY%"$_hk_popup"} e shown
  local -a s
  local -i base
  region_highlight=( ${region_highlight:#*memo=hachikuji} )
  _hk_popup=
  if (( _hk_open )) && [[ -n $_hk_text ]]; then
    # Replace the bottom border's position label with `N/M: X.Xms`.
    shown=$_hk_text
    local bottom=${shown##*$'\n'} raw=${shown%$'\n'*} ms label
    local -i inner pad
    if [[ $bottom == [╰└]*[╯┘] ]]; then
      printf -v ms '%.1f' $_hk_ms
      label=" $(( _hk_sel + 1 ))/${_hk_count}: ${ms}ms "
      inner=$(( $#bottom - 2 ))
      if (( inner > $#label + 1 )); then
        pad=$(( inner - 1 - $#label ))
        bottom="${bottom[1]}─${label}${(l:pad::─:)}${bottom[-1]}"
        shown="$raw"$'\n'"$bottom"
      fi
    fi
    base=$(( $#BUFFER + $#ghost ))
    # Opaque Pmenu panel behind the whole popup box (leading newline skipped).
    region_highlight+=( "$(( base + 1 )) $(( base + $#shown )) fg=#8787af,bg=#262626 memo=hachikuji" )
    for e in $_hk_hl; do
      s=( ${=e} )
      case $s[3] in
        'fg=default,standout') s[3]='fg=#d7d7ff,bg=#303030' ;;
        fg=default,bg=*)       s[3]='fg=#d7d7ff,bg=#303030' ;;
        'fg=8')                s[3]='fg=#5f5f87,bg=#262626' ;;
        'fg=default')          s[3]='fg=#8787af,bg=#262626' ;;
        'fg=1')                s[3]='fg=#eb6f92,bg=#262626' ;;
        'fg=2')                s[3]='fg=#9ccfd8,bg=#262626' ;;
        'fg=4')                s[3]='fg=#c4a7e7,bg=#262626' ;;
        'fg=5')                s[3]='fg=#f6c177,bg=#262626' ;;
        'fg=6')                s[3]='fg=#ebbcba,bg=#262626' ;;
      esac
      region_highlight+=( "$(( base + s[1] )) $(( base + s[2] )) $s[3] memo=hachikuji" )
    done
    _hk_popup=$shown
  fi
  POSTDISPLAY=$ghost$_hk_popup
}
