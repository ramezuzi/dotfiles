#!/usr/bin/env bash
# Switch the default PipeWire/PulseAudio input source with fzf.
# Bound to a Herdr quick action; also runnable directly.
set -euo pipefail

command -v wpctl >/dev/null 2>&1 || { echo "wpctl not found (install pipewire)" >&2; exit 1; }
command -v fzf >/dev/null 2>&1 || { echo "fzf not found" >&2; exit 1; }

list_devices() {
    wpctl status | awk -v target="$1:" '
        index($0, target) { found=1; next }
        found && /^[[:space:]]*[├└]─/ { exit }
        found && /[0-9]+\./ { print }
    ' | sed 's/^[│ ]*[* ]*//'
}

selected=$(list_devices Sources | fzf --height=50% --border --prompt='🎙  input > ')
[ -z "${selected:-}" ] && exit 0

id=$(printf '%s\n' "$selected" | grep -oE '^[0-9]+')
[ -n "$id" ] && wpctl set-default "$id"
