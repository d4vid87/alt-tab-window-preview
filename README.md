# Alt-Tab Window Preview

A Windows 11-style Alt-Tab window switcher for [Hyprland](https://hypr.land) on
[Omarchy](https://omarchy.org), built as a native Quickshell plugin for the
`omarchy-shell` process. No extra packages, no second daemon.

Hold `Alt`, get a centered overlay on the focused monitor with a grid of **live
window thumbnails**. `Tab` cycles in most-recently-used order, releasing `Alt`
focuses the selection. Cards take the aspect ratio of the window they show, an
accent ring springs between them as you cycle, and the whole sheet cascades in
over a frosted backdrop.

![Alt-Tab overlay with live window previews](docs/screenshot.png)

Stock Omarchy binds `Alt+Tab` to a blind `cycle_next` dispatcher — no visual
switcher at all. This replaces it.

## Features

- Live window previews via `ScreencopyView` (not static icons)
- Aspect-fit cards: a portrait terminal is a narrow card, an ultrawide browser
  is a wide one, and previews stay as large as the screen allows
- MRU ordering, so `Alt+Tab` flicks between your last two windows
- Springy selection ring with an accent glow, staggered card cascade, and a
  zoom-out on commit
- Frosted-glass backdrop through Hyprland's own layer blur
- Close windows without leaving the switcher, from the card or with `Delete`
- Workspace badges, plus an optional switcher limited to the current workspace
- Sticky mode for when you want to browse without holding `Alt`
- Follows the active Omarchy theme (colors, radius, fonts)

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
validates and enables it, restarts the shell, then **shows you the Hyprland
block from `hypr-block.lua` and asks before appending it** to
`~/.config/hypr/bindings.lua`. The block sits between `-- >>> dwm.alttab >>>`
markers, so re-running the installer updates it in place and `./uninstall.sh`
removes exactly those lines. If you already have hand-written `dwm.alttab`
lines in that file, the installer leaves them alone and prints the new block
for you to paste over them.

Manual equivalent, if you would rather see each step:

```bash
mkdir -p ~/.config/omarchy/plugins/dwm.alttab
cp AltTab.qml manifest.json ~/.config/omarchy/plugins/dwm.alttab/
omarchy plugin validate ~/.config/omarchy/plugins/dwm.alttab
omarchy plugin enable dwm.alttab
omarchy restart shell
cat hypr-block.lua >> ~/.config/hypr/bindings.lua
hyprctl reload && hyprctl configerrors
```

Check it loaded with `omarchy plugin list`, and try it without binds first:

```bash
omarchy-shell shell summon dwm.alttab '{"dir":"next"}'
```

### Frosted glass

The block ends with two lines that turn on blur:

```lua
hl.layer_rule({ match = { namespace = "^dwm-alttab$" }, no_anim = true, blur = true })
hl.config({ decoration = { blur = { enabled = true, passes = 3 } } })
```

`no_anim` hands the open and close animation to the plugin, which is where all
the motion lives. `blur` frosts whatever is behind the overlay. Note that
`decoration.blur` is a **global** switch: every translucent surface on every
monitor gets blurred, at a cost of three blur passes per frame. Delete both
lines if you would rather keep the flat scrim; the switcher looks fine without
them.

Omarchy loads `looknfeel.lua` *after* `bindings.lua`, so a `decoration.blur`
entry there wins. If the overlay is not frosted, look for
`blur = { enabled = false }` in `~/.config/hypr/looknfeel.lua`.

## Uninstall

```bash
./uninstall.sh
```

It disables the plugin, deletes it, removes the managed block from
`bindings.lua` and reloads Hyprland. Dropping the `hl.unbind` lines restores
Omarchy's stock `cycle_next` binds — no backup needed.

## Keys

| Key | Action |
| --- | --- |
| `Alt+Tab` | Open, preselect the previous window; press again to advance |
| `Alt+Shift+Tab` | Reverse |
| `Ctrl+Alt+Tab` | Sticky mode: stays open when you let go of `Alt` |
| Arrow keys | Move within the grid |
| `1`-`9` | Jump straight to that card and switch |
| Mouse wheel | Cycle the selection |
| `Enter` / `Space` | Switch to the selection |
| `Delete` | Close the selected window, stay in the switcher |
| Middle-click / the ✕ | Close that window, stay in the switcher |
| `Esc` | Cancel, keep the current window focused |
| Release `Alt` | Switch to the selection |

In sticky mode, let go of `Ctrl` before pressing `Delete`:
`Ctrl+Alt+Delete` is Omarchy's "close all windows".

## How it works

`AltTab.qml` is a `keepLoaded` overlay plugin, so it stays alive between opens
and keeps its own MRU list: it seeds once from Hyprland's `focusHistoryID` and
then tracks `ToplevelManager.activeToplevel`. Opening the switcher never shells
out to `hyprctl`.

Input arrives through Hyprland **global shortcuts**, not `exec` binds. That
matters for more than the ~45 ms a `omarchy-shell` call costs: a bind that
shells out cannot tell the plugin that you let go of `Alt`, so a quick tap used
to leave the overlay stranded on screen until you pressed `Esc`. The
`dwm.alttab:alt` release bind delivers it directly. The IPC entry point still
works (`omarchy-shell shell summon dwm.alttab ...`) for scripting and testing.

The overlay is a fullscreen `PanelWindow` on the Wayland overlay layer. It
takes exclusive keyboard focus only while it is open, so the moment you commit,
the keyboard goes to the window you picked while the overlay is still fading
out.

## Notes

- Editing `AltTab.qml` in place logs a hot-reload, but the already-instantiated
  overlay is not replaced. Run `omarchy restart shell` to see QML changes.
- Previews of windows on other workspaces show their last rendered frame.
  Windows 11 does the same thing.
- Cards show the app icon until the first captured frame arrives, so they are
  never blank.
- Closing a window from the switcher removes its card immediately; the
  survivors slide into the new layout.
- Every duration is scaled by one `motion` constant at the top of
  `AltTab.qml`. Set it to `0.5` for a snappier switcher, `0` to disable the
  animations.
- Versions before 1.1 documented `{ ["repeat"] = true }` on the binds. That is
  not a real Hyprland bind option and never did anything; the field is
  `repeating`.

## License

MIT
