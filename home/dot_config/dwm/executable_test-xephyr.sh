#!/bin/sh
# Run the whole DWM desktop inside a nested Xephyr window.
# Usage: ~/.config/dwm/test-xephyr.sh [:display] [WIDTHxHEIGHT]

set -eu
export PATH="$HOME/.config/dwm/bin:$PATH"
display=${1:-:12}
screen=${2:-1536x864}
logdir=/tmp/opencode/dwm-test
mkdir -p "$logdir"

Xephyr "$display" -ac -noreset -screen "$screen" -resizeable \
  >"$logdir/xephyr.log" 2>&1 &
xephyr_pid=$!

cleanup() {
  kill "$xephyr_pid" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

# Wait until the nested server accepts connections before starting clients.
ready=0
for _ in $(seq 1 50); do
  if DISPLAY="$display" xdotool getdisplaygeometry >/dev/null 2>&1; then
    ready=1
    break
  fi
  sleep 0.1
done
if [ "$ready" -ne 1 ]; then
  printf 'Xephyr did not become ready; see %s/xephyr.log\n' "$logdir" >&2
  exit 1
fi

DISPLAY="$display" dbus-run-session -- "$HOME/.config/dwm/xinitrc" \
  >"$logdir/session.log" 2>&1 &
session_pid=$!

printf 'Xephyr PID: %s\nDWM session PID: %s\nDisplay: %s\nLogs: %s\n' \
  "$xephyr_pid" "$session_pid" "$display" "$logdir"

wait "$session_pid"
