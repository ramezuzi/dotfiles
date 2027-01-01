# Neovim Rose Pine Pmenu colors for hachikuji.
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
# Icons keep Rose Pine accents: foam #9ccfd8, iris #c4a7e7, gold #f6c177,
# rose #ebbcba.

_hk_draw() {
  emulate -L zsh
  local ghost=${POSTDISPLAY%"$_hk_popup"} e
  local -a s
  local -i base
  region_highlight=( ${region_highlight:#*memo=hachikuji} )
  _hk_popup=
  if (( _hk_open )) && [[ -n $_hk_text ]]; then
    base=$(( $#BUFFER + $#ghost ))
    # Opaque Pmenu panel behind the whole popup box (leading newline skipped).
    region_highlight+=( "$(( base + 1 )) $(( base + $#_hk_text )) fg=#8787af,bg=#262626 memo=hachikuji" )
    for e in $_hk_hl; do
      s=( ${=e} )
      case $s[3] in
        'fg=default,standout') s[3]='fg=#d7d7ff,bg=#303030' ;;
        fg=default,bg=*)       s[3]='fg=#d7d7ff,bg=#303030' ;;
        'fg=8')                s[3]='fg=#5f5f87,bg=#262626' ;;
        'fg=default')          s[3]='fg=#8787af,bg=#262626' ;;
        'fg=2')                s[3]='fg=#9ccfd8,bg=#262626' ;;
        'fg=4')                s[3]='fg=#c4a7e7,bg=#262626' ;;
        'fg=5')                s[3]='fg=#f6c177,bg=#262626' ;;
        'fg=6')                s[3]='fg=#ebbcba,bg=#262626' ;;
      esac
      region_highlight+=( "$(( base + s[1] )) $(( base + s[2] )) $s[3] memo=hachikuji" )
    done
    _hk_popup=$_hk_text
  fi
  POSTDISPLAY=$ghost$_hk_popup
}
