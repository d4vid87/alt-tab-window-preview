#!/usr/bin/env bash
# Install the dwm.alttab switcher into the running Omarchy shell.
set -euo pipefail

dest="$HOME/.config/omarchy/plugins/dwm.alttab"
src="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bindings="$HOME/.config/hypr/bindings.lua"
block="$(cat "$src/hypr-block.lua")"

mkdir -p "$dest"
cp "$src/AltTab.qml" "$src/manifest.json" "$dest/"

omarchy plugin validate "$dest"
omarchy plugin enable dwm.alttab
omarchy restart shell

reload_hypr() {
  hyprctl reload
  hyprctl configerrors
}

echo
if [[ -f $bindings ]] && grep -qF -- '-- >>> dwm.alttab >>>' "$bindings"; then
  # Our own block: replace it so an upgrade picks up new binds.
  sed -i '/^-- >>> dwm\.alttab >>>$/,/^-- <<< dwm\.alttab <<<$/d' "$bindings"
  printf '\n%s\n' "$block" >>"$bindings"
  echo "Updated the dwm.alttab block in $bindings"
  reload_hypr
elif [[ -f $bindings ]] && grep -q 'dwm\.alttab' "$bindings"; then
  echo "WARNING: $bindings already mentions dwm.alttab outside the managed markers."
  echo "That is probably an older hand-written block. Delete those lines and re-run"
  echo "this script, or replace them yourself with:"
  echo
  echo "$block"
else
  echo "The switcher needs these Hyprland binds and rules:"
  echo
  echo "$block"
  echo
  read -rp "Append this block to $bindings? [y/N] " answer
  if [[ ${answer,,} == y ]]; then
    printf '\n%s\n' "$block" >>"$bindings"
    reload_hypr
  else
    echo "Skipped. Add the block yourself, then run: hyprctl reload"
  fi
fi
