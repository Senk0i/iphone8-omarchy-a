import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io

// Hacker News' top 4: title, points, comments and age; a tap opens the story
// in Firefox. hn.sh fetches them (the public Firebase API, no key) into
// ~/.cache/halftone/hn.json at most every 30 minutes, and only while the City
// page is on screen; a failed fetch keeps the last stories, tagged stale.
Box {
  id: root
  property bool live: false
  pad: 0
  insetForSlant: false              // the cream band runs up to the slanted edge
  readonly property int every: 30 * 60 * 1000
  readonly property string cache: p.svc.cacheDir + "/hn.json"
  readonly property string script: String(Qt.resolvedUrl("hn.sh")).replace(/^file:\/\//, "")
  property var hn: null
  property real tried: 0

  FileView {
    id: file
    path: root.cache
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: { try { root.hn = JSON.parse(text()) } catch (e) { root.hn = null } }
  }
  Process {
    id: proc
    command: ["bash", root.script, root.cache]
    onExited: file.reload()
  }
  function refresh() {
    var now = Date.now()
    var at = hn && hn.fetchedAt ? hn.fetchedAt : 0
    if (proc.running || now - Math.max(at, tried) < every) return
    tried = now
    proc.running = true
  }
  onLiveChanged: if (live) refresh()
  Timer { interval: 60000; repeat: true; running: root.live; onTriggered: root.refresh() }

  function age(t) {
    var m = Math.max(0, Math.round((root.p.svc.now.getTime() / 1000 - t) / 60))
    return m < 60 ? m + "m" : (m < 1440 ? Math.round(m / 60) + "h" : Math.round(m / 1440) + "d")
  }

  // header: a cream band along the slanted top, its lower edge parallel, the
  // title and the red mark tilted with it, like a strip pasted on the page
  Item {
    id: head
    width: parent.width; height: band + Math.max(root.tl, root.tr)
    readonly property real band: 23
    readonly property real angle: Math.atan2(root.tr - root.tl, Math.max(1, width)) * 180 / Math.PI
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeWidth: -1
        fillColor: root.p.cream
        startX: 0; startY: 0
        PathLine { x: head.width; y: 0 }
        PathLine { x: head.width; y: root.tr + head.band }
        PathLine { x: 0; y: root.tl + head.band }
        PathLine { x: 0; y: 0 }
      }
    }
    Item {
      width: head.width; height: head.band
      y: (root.tl + root.tr) / 2
      rotation: head.angle
      Text {
        // centred in the band's room left of the Y mark
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -(mark.width + mark.anchors.rightMargin) / 2
        anchors.verticalCenter: parent.verticalCenter
        text: "HACKER NEWS"
        color: root.p.ink; font.family: root.p.display; font.pixelSize: 13; font.weight: Font.Black
        font.letterSpacing: 2.6
      }
      Text {
        anchors.right: mark.left; anchors.rightMargin: 5; anchors.verticalCenter: parent.verticalCenter
        visible: !!root.hn && root.hn.stale
        text: "stale"
        color: root.p.red; font.family: root.p.mono; font.pixelSize: 8
      }
      Rectangle {
        id: mark
        anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
        width: 15; height: 15
        color: root.p.red; border.color: root.p.ink; border.width: 1.5
        Text { anchors.centerIn: parent; text: "Y"; color: root.p.ink; font.family: root.p.display; font.pixelSize: 10; font.weight: Font.Black }
      }
    }
  }

  Column {
    anchors.top: head.bottom; anchors.topMargin: 4
    x: 6; width: parent.width - 12
    spacing: 3
    Text {
      visible: !root.hn
      text: "loading\u2026"
      color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 9
    }
    Repeater {
      model: root.hn ? root.hn.stories : []
      Item {
        required property var modelData
        required property int index
        width: parent.width
        height: story.height + 4
        Rectangle { anchors.fill: parent; color: tap.pressed ? root.p.selection : "transparent" }
        Text {
          id: num
          text: index + 1
          color: root.p.red; font.family: root.p.mono; font.pixelSize: 10; font.bold: true
        }
        Column {
          id: story
          x: 14; width: parent.width - 14
          spacing: 1
          Text {
            width: parent.width
            wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
            text: modelData.title
            color: root.p.cream; font.family: root.p.mono; font.pixelSize: 9
          }
          Text {
            text: "\u25b2" + modelData.score + " \u00b7 " + modelData.comments + " cmts \u00b7 " + root.age(modelData.time)
            color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 7
          }
        }
        TapHandler { id: tap; onTapped: Quickshell.execDetached(["firefox", modelData.url]) }
      }
    }
  }
}
