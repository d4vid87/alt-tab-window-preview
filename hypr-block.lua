-- >>> dwm.alttab >>>
-- Windows-style Alt-Tab switcher (dwm.alttab shell plugin). Managed by install.sh.
-- Defaults were: cycle_next + bring_to_top on ALT+TAB, reverse pair on ALT+SHIFT+TAB.
hl.unbind("ALT + TAB")
hl.unbind("ALT + SHIFT + TAB")
o.bind("ALT + TAB", "Window switcher", hl.dsp.global("dwm.alttab:next"), { repeating = true })
o.bind("ALT + SHIFT + TAB", "Window switcher (reverse)", hl.dsp.global("dwm.alttab:prev"), { repeating = true })
o.bind("CTRL + ALT + TAB", "Window switcher (sticky)", hl.dsp.global("dwm.alttab:sticky"))
-- Uncomment to add a switcher limited to the current workspace:
-- o.bind("ALT + GRAVE", "Window switcher (this workspace)", hl.dsp.global("dwm.alttab:next-workspace"), { repeating = true })

-- Releasing Alt commits the selection.
hl.bind("ALT + Alt_L", hl.dsp.global("dwm.alttab:alt"), { release = true })
hl.bind("ALT + Alt_R", hl.dsp.global("dwm.alttab:alt"), { release = true })

-- The overlay animates itself, so keep the compositor out of it, and frost
-- whatever is behind it. Delete these two lines if you do not want blur.
hl.layer_rule({ match = { namespace = "^dwm-alttab$" }, no_anim = true, blur = true })
hl.config({ decoration = { blur = { enabled = true, passes = 3 } } })
-- <<< dwm.alttab <<<
