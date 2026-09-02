#!/usr/bin/env bash
# Remove the dwm.alttab switcher.
set -euo pipefail

dest="$HOME/.config/omarchy/plugins/dwm.alttab"
bindings="$HOME/.config/hypr/bindings.lua"

omarchy plugin disable dwm.alttab || true
rm -rf "$dest"
omarchy restart shell

if [[ -f $bindings ]] && grep -qF -- '-- >>> dwm.alttab >>>' "$bindings"; then
  sed -i '/^-- >>> dwm\.alttab >>>$/,/^-- <<< dwm\.alttab <<<$/d' "$bindings"
  echo "Removed the dwm.alttab block from $bindings"
  hyprctl reload
  hyprctl configerrors
elif [[ -f $bindings ]] && grep -q 'dwm\.alttab' "$bindings"; then
  echo "NOTE: $bindings still mentions dwm.alttab outside the managed markers."
  echo "Delete those lines by hand, then run: hyprctl reload"
  echo "Until you do, Alt+Tab will do nothing at all."
fi
