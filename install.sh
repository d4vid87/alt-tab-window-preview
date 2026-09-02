#!/usr/bin/env bash
# Install the dwm.alttab switcher into the running Omarchy shell.
set -euo pipefail

dest="$HOME/.config/omarchy/plugins/dwm.alttab"
src="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$dest"
cp "$src/AltTab.qml" "$src/manifest.json" "$dest/"

omarchy plugin validate "$dest"
omarchy plugin enable dwm.alttab
omarchy restart shell

echo
echo "Installed. Add the Alt+Tab binds from the README to ~/.config/hypr/bindings.lua,"
echo "then run: hyprctl reload && hyprctl configerrors"
