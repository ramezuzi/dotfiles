#!/bin/sh
# Notes panel: ~/.local/share/notes.md in the editor.

mkdir -p "$HOME/.local/share"
touch "$HOME/.local/share/notes.md"
exec kitty -e nvim "$HOME/.local/share/notes.md"
