import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import qs.Commons
import qs.Ui

Item {
  id: root

  property var shell: null
  property var manifest: null

  property bool opened: false
  property var windows: []
  property int selectedIndex: 0

  // Most-recently-used toplevels, newest first. Kept alive between opens by
  // keepLoaded, so opening the switcher never has to shell out to hyprctl.
  property var mru: []

  readonly property var appLibrary: root.shell ? root.shell.appLibrary : null

  // Cards fill the monitor instead of using a fixed size: the grid takes 92%
  // of the screen width and each card gets an even share of it.
  property int screenWidth: 1920
  property int screenHeight: 1080
  readonly property int labelHeight: 0
  readonly property int cardWidth: Math.max(240, Math.min(
    Math.floor((screenWidth * 0.96 - Style.space(2) * (columns - 1)) / columns),
    Math.floor((screenHeight * 0.92 / Math.ceil(windows.length / columns) - labelHeight) * 16 / 9)))
  readonly property int previewHeight: Math.round(cardWidth * 9 / 16)
  readonly property int cardHeight: previewHeight + labelHeight
  readonly property int columns: Math.max(1, Math.min(4, Math.ceil(Math.sqrt(Math.max(1, windows.length)))))

  Component.onCompleted: seedMru()

  // Seed from Hyprland's focus history once at load; afterwards the
  // activeToplevel signal keeps the list ordered.
  function seedMru() {
    var list = []
    for (var i = 0; i < Hyprland.toplevels.values.length; i++) {
      var t = Hyprland.toplevels.values[i]
      if (t && t.wayland) list.push(t)
    }
    list.sort(function(a, b) {
      var ai = a.lastIpcObject ? a.lastIpcObject.focusHistoryID : 999
      var bi = b.lastIpcObject ? b.lastIpcObject.focusHistoryID : 999
      return ai - bi
    })
    var out = []
    for (var j = 0; j < list.length; j++) out.push(list[j].wayland)
    root.mru = out
  }

  function promote(tl) {
    if (!tl) return
    var out = [tl]
    for (var i = 0; i < root.mru.length; i++)
      if (root.mru[i] !== tl) out.push(root.mru[i])
    root.mru = out
  }

  Connections {
    target: ToplevelManager
    function onActiveToplevelChanged() { root.promote(ToplevelManager.activeToplevel) }
  }

  // Plugin lifecycle. The host calls open(payloadJson) on every
  // `omarchy-shell shell summon dwm.alttab ...`, so a repeat press while the
  // overlay is up means "advance the selection", not "reopen".
  function open(payloadJson) {
    var payload = ({})
    try { payload = JSON.parse(payloadJson || "{}") } catch (e) { payload = ({}) }
    var step = payload.dir === "prev" ? -1 : 1

    if (root.opened) { root.cycle(step); return }

    var live = ToplevelManager.toplevels.values
    var list = []
    for (var i = 0; i < root.mru.length; i++)
      if (live.indexOf(root.mru[i]) >= 0) list.push(root.mru[i])
    for (var j = 0; j < live.length; j++)
      if (list.indexOf(live[j]) < 0) list.push(live[j])

    if (list.length === 0) return
    root.windows = list
    root.selectedIndex = list.length > 1 ? (step > 0 ? 1 : list.length - 1) : 0
    root.opened = true
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function cycle(step) {
    var n = root.windows.length
    if (n === 0) return
    root.selectedIndex = ((root.selectedIndex + step) % n + n) % n
  }

  function close() { root.opened = false }

  function commit() {
    if (!root.opened) return
    var tl = root.windows[root.selectedIndex]
    root.opened = false
    if (tl) tl.activate()
  }

  function iconFor(appId) {
    if (!root.appLibrary) return ""
    var entry = DesktopEntries.heuristicLookup(appId || "")
    return root.appLibrary.iconSource(entry ? entry.icon : (appId || ""))
  }

  PanelWindow {
    id: panel
    visible: root.opened
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "dwm-alttab"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    onWidthChanged: root.screenWidth = width
    onHeightChanged: root.screenHeight = height

    Rectangle {
      anchors.fill: parent
      color: Color.menu.scrim
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.close()
    }

    BorderSurface {
      anchors.centerIn: parent
      width: Math.min(parent.width - Style.gapsOut * 2,
                      grid.width + Style.space(2) * 2)
      height: grid.height + Style.space(2) * 2
      radius: Style.cornerRadius
      color: Util.alpha(Color.menu.background, 0.92)
      padding: Style.space(2)

      MouseArea { anchors.fill: parent; onClicked: {} }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.onPressed: function(event) {
          switch (event.key) {
          case Qt.Key_Escape:
            root.close(); event.accepted = true; break
          case Qt.Key_Tab:
          case Qt.Key_Right:
          case Qt.Key_Down:
            root.cycle(event.key === Qt.Key_Down ? root.columns : 1)
            event.accepted = true; break
          case Qt.Key_Backtab:
          case Qt.Key_Left:
          case Qt.Key_Up:
            root.cycle(event.key === Qt.Key_Up ? -root.columns : -1)
            event.accepted = true; break
          case Qt.Key_Return:
          case Qt.Key_Enter:
          case Qt.Key_Space:
            root.commit(); event.accepted = true; break
          }
        }

        // The Windows behaviour: releasing Alt commits the selection.
        Keys.onReleased: function(event) {
          if (event.key === Qt.Key_Alt || event.key === Qt.Key_Meta) {
            root.commit()
            event.accepted = true
          }
        }

        Grid {
          id: grid
          anchors.centerIn: parent
          columns: root.columns
          spacing: Style.space(2)

          Repeater {
            model: root.windows

            Rectangle {
              required property int index
              required property var modelData

              width: root.cardWidth
              height: root.cardHeight
              radius: Style.cornerRadius
              color: index === root.selectedIndex ? Color.menu.selectedBackground : "transparent"
              border.width: index === root.selectedIndex ? 2 : 0
              border.color: Color.accent

              MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.selectedIndex = index
                onClicked: { root.selectedIndex = index; root.commit() }
              }

              Item {
                id: previewBox
                anchors.fill: parent
                anchors.margins: Style.space(1)
                clip: true

                // ScreencopyView reports the toplevel's own size, so scale it
                // down into the card by hand instead of letting it paint at
                // full window resolution.
                ScreencopyView {
                  id: preview
                  anchors.centerIn: parent
                  captureSource: modelData
                  live: true
                  readonly property real fit: (sourceSize.width > 0 && sourceSize.height > 0)
                    ? Math.min(previewBox.width / sourceSize.width, previewBox.height / sourceSize.height)
                    : 0
                  width: fit > 0 ? sourceSize.width * fit : previewBox.width
                  height: fit > 0 ? sourceSize.height * fit : previewBox.height
                }

                // Windows 11 puts the icon and title in a strip over the top of
                // the thumbnail rather than below it, so the preview gets the
                // whole card.
                Rectangle {
                  anchors { top: parent.top; left: parent.left; right: parent.right }
                  height: 48
                  gradient: Gradient {
                    GradientStop { position: 0; color: Util.alpha(Color.menu.background, 0.85) }
                    GradientStop { position: 1; color: Util.alpha(Color.menu.background, 0) }
                  }

                  Row {
                    anchors.fill: parent
                    anchors.margins: Style.space(1)
                    spacing: Style.space(1)

                    IconImage {
                      width: 28; height: 28
                      anchors.verticalCenter: parent.verticalCenter
                      source: root.iconFor(modelData ? modelData.appId : "")
                    }

                    Text {
                      width: parent.width - 28 - Style.space(1)
                      anchors.verticalCenter: parent.verticalCenter
                      text: modelData ? modelData.title : ""
                      elide: Text.ElideRight
                      color: index === root.selectedIndex ? Color.menu.selectedText : Color.menu.text
                      font.family: Style.font.menuFamily
                      font.pixelSize: Style.font.subtitle
                    }
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
