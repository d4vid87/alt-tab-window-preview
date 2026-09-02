#!/usr/bin/env bash
# Remove the dwm.alttab switcher from the running Omarchy shell.
set -euo pipefail

dest="$HOME/.config/omarchy/plugins/dwm.alttab"

omarchy plugin disable dwm.alttab || true
rm -rf "$dest"
omarchy restart shell

cat <<'MSG'

Removed. Now delete the Alt-Tab block from ~/.config/hypr/bindings.lua
(the hl.unbind + o.bind lines), then run:

  hyprctl reload && hyprctl configerrors

Removing the hl.unbind calls restores Omarchy's default cycle_next binds.
MSG
