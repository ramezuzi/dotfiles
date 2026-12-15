#!/bin/sh
# Application launcher: the bar's app list, without the bar.

dmenu_path | "$HOME/.config/sxwm/scripts/dmenu.sh" -p "Run" -l 20
