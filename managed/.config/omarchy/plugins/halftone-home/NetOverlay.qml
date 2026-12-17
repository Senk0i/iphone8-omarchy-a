import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons

// The net panel, laid over the empty sheet under the control center's tiles
// on a phone. The control center has no slot for plugins, so this is a layer
// of its own: shown once the sheet has come all the way down (not while it is
// pulled, pushed or on one of its pages), faded in, and put away the moment it
// moves. Its input region is the panel alone: a tap on the rest of the sheet
// still reaches the control center (and closes it, as it always did).
// Where the sheet's content ends is read from the control center itself (its
// card's mainHeight under the status bar), never assumed; if that cannot be
// found the panel stays hidden.
//
// Note mode (the horizontal home screen, halftone-homescreen, hosts this with
// no control center object: a third-party plugin cannot reach it): the panel
// shows while Omarchy's open note exists ($XDG_RUNTIME_DIR/
// omarchy-control-center-open, written by the shell while the center is
// open), 0.3 s after it appears, under the tiles at the place measured on
// this phone. It cannot see a drag or a page, so it stays until the center
// has closed, and it also shows over the center's pages.
Scope {
  id: root
  property var host: null

  readonly property var center: host && host.shell && host.shell.controlCenter ? host.shell.controlCenter.item : null
  property bool noteMode: false
  // Where the tiles end, in logical px from the top of the screen: the last
  // row of tile border on the iPhone 8, measured on 2026-12-17 (y 461).
  property real tilesBottom: 462
  property real goX: 191.5
  property real goY: 379.5
  property real goSize: 81.5
  property bool noteOpen: false
  property bool noteSettled: false
  onNoteOpenChanged: {
    if (noteOpen) settleTimer.restart()
    else { settleTimer.stop(); noteSettled = false }
  }
  Timer { id: settleTimer; interval: 300; onTriggered: root.noteSettled = true }
  FileView {
    id: noteFile
    path: root.noteMode ? (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/omarchy-control-center-open" : ""
    printErrors: false
    onLoaded: root.noteOpen = text().trim() !== ""
    onLoadFailed: root.noteOpen = false
  }
  // Polled: the note is created and deleted, which a file watch can miss.
  Timer { interval: 150; repeat: true; running: root.noteMode; onTriggered: noteFile.reload() }
  // The Omarchy tile shows as soon as the center starts opening (it sits on a
  // tile of the center, so it need not wait for the sheet to settle).
  readonly property bool tileShown: root.noteMode && root.noteOpen
  readonly property bool settled: root.noteMode ? root.noteSettled
    : !!center && center.opened && center.phone && !center.page && !center.moving && center.reveal > 0.99
  property var card: null
  onCenterChanged: card = null
  onSettledChanged: {
    if (settled && !card) card = findCard()
  }
  onShownChanged: if (pal.note) pal.note("control center net panel: " + (shown ? "shown" : "hidden"))

  // The control center's card: the one item in its window with mainHeight.
  function findCard() {
    var data = center ? center.data : []
    for (var i = 0; i < data.length; i++) {
      var w = data[i]
      if (w && w.contentItem && w.shownLayer !== undefined) {
        var hit = search(w.contentItem, 0)
        if (hit) return hit
      }
    }
    return null
  }
  function search(item, depth) {
    if (!item || depth > 4) return null
    if (item.mainHeight !== undefined && item.follow !== undefined) return item
    var kids = item.children || []
    for (var i = 0; i < kids.length; i++) {
      var hit = search(kids[i], depth + 1)
      if (hit) return hit
    }
    return null
  }

  readonly property real top: root.noteMode ? root.tilesBottom + Style.space(12) + Style.space(8)
    : center && card ? center.barInset + card.mainHeight + center.gap : 0
  readonly property bool shown: settled && (root.noteMode || !!card) && top > 0

  HalftonePalette { id: pal }

  PanelWindow {
    id: win
    visible: root.shown || root.tileShown || fade.running
    color: "transparent"
    anchors { top: true; left: true; right: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "halftone-cc-net"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: box; Region { item: goTile } }

    NetBox {
      id: box
      p: pal
      live: root.shown
      x: root.noteMode ? Style.space(12) : root.center ? root.center.pad : 12; y: root.top
      width: win.width - 2 * x
      height: Math.min(139, win.height - y - 16)
      opacity: root.shown ? 1 : 0
      Behavior on opacity { NumberAnimation { id: fade; duration: 140 } }
    }

    // Note mode: the Omarchy menu (the "Omarchy" tile) on the control center's Night tile,
    // which has no backend yet and does nothing. Measured on the iPhone 8 on
    // 2026-12-17: the third tile of the second row, x 191.5-273, y 379.5-461.
    Rectangle {
      id: goTile
      visible: root.noteMode
      x: root.goX; y: root.goY; width: root.goSize; height: root.goSize
      radius: Style.cornerRadius
      color: goMouse.pressed ? pal.selection : "#1e1d1a"
      border.width: 1; border.color: Style.normalBorderColor
      scale: goMouse.pressed ? 0.96 : 1
      opacity: root.tileShown ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: 90 } }
      Column {
        anchors.centerIn: parent
        spacing: Style.space(4)
        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: "\ue900"; font.family: "omarchy"; font.pixelSize: Style.font.iconLarge
          color: pal.cream
        }
        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: "Omarchy"; font.family: Style.font.family; font.pixelSize: Style.font.caption
          color: pal.cream
        }
      }
      MouseArea {
        id: goMouse
        anchors.fill: parent
        enabled: root.tileShown
        onClicked: Quickshell.execDetached(["bash", "-c",
          "omarchy-shell omarchy.controlcenter close; omarchy-shell shell toggle omarchy.menu '{\"menu\":\"root\"}'"])
      }
    }
  }
}
