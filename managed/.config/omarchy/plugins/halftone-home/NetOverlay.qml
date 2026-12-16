import QtQuick
import Quickshell
import Quickshell.Wayland

// The net panel, laid over the empty sheet under the control center's tiles
// on a phone. The control center has no slot for plugins, so this is a layer
// of its own: shown once the sheet has come all the way down (not while it is
// pulled, pushed or on one of its pages), faded in, and put away the moment it
// moves. Its input region is the panel alone: a tap on the rest of the sheet
// still reaches the control center (and closes it, as it always did).
// Where the sheet's content ends is read from the control center itself (its
// card's mainHeight under the status bar), never assumed; if that cannot be
// found the panel stays hidden.
Scope {
  id: root
  property var host: null

  readonly property var center: host && host.shell && host.shell.controlCenter ? host.shell.controlCenter.item : null
  readonly property bool settled: !!center && center.opened && center.phone && !center.page
                                  && !center.moving && center.reveal > 0.99
  property var card: null
  onCenterChanged: card = null
  onSettledChanged: {
    if (settled && !card) card = findCard()
    if (pal.note) pal.note("control center net panel: " + (settled && card ? "shown" : "hidden"))
  }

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

  readonly property real top: center && card ? center.barInset + card.mainHeight + center.gap : 0
  readonly property bool shown: settled && !!card && top > 0

  HalftonePalette { id: pal }

  PanelWindow {
    id: win
    visible: root.shown || fade.running
    color: "transparent"
    anchors { top: true; left: true; right: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "halftone-cc-net"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: box }

    NetBox {
      id: box
      p: pal
      live: root.shown
      x: root.center ? root.center.pad : 12; y: root.top
      width: win.width - 2 * x
      height: Math.min(139, win.height - y - 16)
      opacity: root.shown ? 1 : 0
      Behavior on opacity { NumberAnimation { id: fade; duration: 140 } }
    }
  }
}
