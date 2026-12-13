#!/bin/sh
# X11 replacement for the Noctalia notes panel.

mkdir -p "$HOME/.local/share"
touch "$HOME/.local/share/notes.md"
exec kitty -e nvim "$HOME/.local/share/notes.md"
