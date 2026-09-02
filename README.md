# Alt-Tab Window Preview

A Windows 11-style Alt-Tab window switcher for [Hyprland](https://hypr.land) on
[Omarchy](https://omarchy.org), built as a native Quickshell plugin for the
`omarchy-shell` process. No extra packages, no second daemon.

Hold `Alt`, get a centered overlay on the focused monitor with a grid of **live
window thumbnails**. `Tab` cycles in most-recently-used order, releasing `Alt`
focuses the selection. Each card shows the real window contents with the app
icon and title in a fade strip across the top, the way Windows 11 does it.

![Alt-Tab overlay with live window previews](docs/screenshot.png)

Stock Omarchy binds `Alt+Tab` to a blind `cycle_next` dispatcher — no visual
switcher at all. This replaces it.

## Features

- Live window previews via `ScreencopyView` (not static icons)
- MRU ordering, so `Alt+Tab` flicks between your last two windows
- Follows the active Omarchy theme (colors, radius, fonts)
- Grid-aware navigation: `Tab`/`Shift+Tab`, arrow keys, `Enter`, `Esc`
- Mouse: hover to select, click to switch, click the scrim to cancel
- Cards scale to the monitor, so they stay big on a 4K or ultrawide panel

## Requirements

- Omarchy 4.x (Quickshell 0.3+ `omarchy-shell`)
- Hyprland 0.5x with the native Lua config (`~/.config/hypr/bindings.lua`)

## Install

```bash
git clone https://github.com/d4vid87/alt-tab-window-preview
cd alt-tab-window-preview
./install.sh
```

`install.sh` copies the plugin to `~/.config/omarchy/plugins/dwm.alttab/`,
validates and enables it, then restarts the shell. It does **not** touch your
Hyprland config — add the binds yourself (next section).

Manual equivalent, if you would rather see each step:

```bash
mkdir -p ~/.config/omarchy/plugins/dwm.alttab
cp AltTab.qml manifest.json ~/.config/omarchy/plugins/dwm.alttab/
omarchy plugin validate ~/.config/omarchy/plugins/dwm.alttab
omarchy plugin enable dwm.alttab
omarchy restart shell
```

Check it loaded with `omarchy plugin list`, and try it without binds first:

```bash
omarchy-shell shell summon dwm.alttab '{"dir":"next"}'
```

### Binds

Append to `~/.config/hypr/bindings.lua`:

```lua
-- Windows-style Alt-Tab switcher (dwm.alttab shell plugin).
-- Defaults were: cycle_next + bring_to_top on ALT+TAB, reverse pair on ALT+SHIFT+TAB.
hl.unbind("ALT + TAB")            -- one call clears BOTH default binds on the combo
hl.unbind("ALT + SHIFT + TAB")
o.bind("ALT + TAB", "Window switcher",
  [[omarchy-shell shell summon dwm.alttab '{"dir":"next"}']], { ["repeat"] = true })
o.bind("ALT + SHIFT + TAB", "Window switcher (reverse)",
  [[omarchy-shell shell summon dwm.alttab '{"dir":"prev"}']], { ["repeat"] = true })
```

Then:

```bash
hyprctl reload && hyprctl configerrors
```

`summon`, not `toggle` — a second press has to advance the selection rather
than close the overlay. If `hyprctl configerrors` rejects `{ ["repeat"] = true }`,
drop that argument; discrete presses still cycle, you just lose key repeat when
you hold Tab down.

## Uninstall

```bash
./uninstall.sh
```

Or by hand:

```bash
omarchy plugin disable dwm.alttab
rm -rf ~/.config/omarchy/plugins/dwm.alttab
omarchy restart shell
```

Either way, finish by deleting the Alt-Tab block you added to
`~/.config/hypr/bindings.lua` and reloading:

```bash
hyprctl reload && hyprctl configerrors
```

Dropping the `hl.unbind` lines restores Omarchy's stock `cycle_next` binds — no
backup needed. If you leave the `o.bind` lines in place after removing the
plugin, `Alt+Tab` will do nothing at all.

## Keys

| Key | Action |
| --- | --- |
| `Alt+Tab` | Open, preselect the previous window; press again to advance |
| `Alt+Shift+Tab` | Reverse |
| Arrow keys | Move within the grid |
| `Enter` / `Space` | Switch to the selection |
| `Esc` | Cancel, keep the current window focused |
| Release `Alt` | Switch to the selection |

## How it works

`AltTab.qml` is a `keepLoaded` overlay plugin, so it stays alive between opens
and keeps its own MRU list: it seeds once from Hyprland's `focusHistoryID` and
then tracks `ToplevelManager.activeToplevel`. Opening the switcher never shells
out to `hyprctl`.

The overlay is a fullscreen `PanelWindow` on the Wayland overlay layer with
exclusive keyboard focus, so `Esc`, the arrows and the `Alt` release all reach
QML — while `Alt+Tab` itself still goes through the Hyprland bind and arrives
as a repeat `summon` IPC call, which is what advances the selection.

## Notes

- Editing `AltTab.qml` in place logs a hot-reload, but the already-instantiated
  overlay is not replaced. Run `omarchy restart shell` to see QML changes.
- Previews of windows on other workspaces show their last rendered frame.
  Windows 11 does the same thing.

## License

MIT
