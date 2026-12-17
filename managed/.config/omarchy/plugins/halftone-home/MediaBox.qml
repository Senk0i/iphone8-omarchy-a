import QtQuick
import Quickshell.Services.Mpris

// Now playing, from whichever MPRIS player is playing (Spotify, Firefox and
// YouTube, mpv, …): cover, source, title, artist, progress, prev/play/next.
// Without cover art it shows the halftone record (assets/net-disc.png).
// Quickshell does not tick `position` by itself: while the panel shows and
// something plays, a 1 s timer asks the player for it (a 1 fps redraw).
Box {
  id: root
  property bool live: false
  property var player: null

  readonly property real length: player && player.lengthSupported ? player.length : 0
  property real position: 0
  function sync() { if (player && player.positionSupported) { player.positionChanged(); position = player.position } }
  onPlayerChanged: sync()
  Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: root.live && !!root.player && root.player.isPlaying; onTriggered: root.sync() }

  function clock(s) {
    if (!(s >= 0)) return "--:--"
    s = Math.floor(s)
    var h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), sec = s % 60
    return (h ? h + ":" + (m < 10 ? "0" : "") : "") + m + ":" + (sec < 10 ? "0" : "") + sec
  }

  Row {
    id: top
    width: parent.width
    height: 80
    spacing: 12

    Item {
      width: 80; height: 80
      Image {
        id: art
        anchors.fill: parent
        anchors.margins: root.p.ruleWidth
        source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
        sourceSize: Qt.size(192, 192)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: status === Image.Ready
      }
      Image {
        anchors.fill: parent
        anchors.margins: root.p.ruleWidth
        visible: !art.visible
        source: "assets/net-disc.png"
        sourceSize: Qt.size(192, 192)
      }
      Rule { color: root.p.cream; w: root.p.ruleWidth; r: root.p.corner }
    }

    Column {
      width: parent.width - 92
      spacing: 3
      Text {
        width: parent.width; elide: Text.ElideRight
        text: String(root.player ? (root.player.identity || "player") : "").toUpperCase().split("").join(" ")
        color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8
      }
      Text {
        width: parent.width
        wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
        text: root.player && root.player.trackTitle ? root.player.trackTitle : "nothing playing"
        color: root.p.cream; font.family: root.p.mono; font.pixelSize: 14; font.bold: true
        lineHeight: 0.95
      }
      Text {
        width: parent.width; elide: Text.ElideRight
        text: root.player ? (root.player.trackArtist || root.player.trackAlbum || "") : ""
        color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 9
      }
      Text {
        text: root.clock(root.position) + (root.length > 0 ? " / " + root.clock(root.length) : "")
        color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 9
      }
    }
  }

  // progress
  Rectangle {
    id: bar
    anchors.top: top.bottom; anchors.topMargin: 6
    width: parent.width; height: 3
    color: root.p.rule
    Rectangle {
      height: parent.height
      width: root.length > 0 ? parent.width * Math.max(0, Math.min(1, root.position / root.length)) : 0
      color: root.p.red
    }
  }

  // prev / play-pause / next
  Row {
    anchors.top: bar.bottom; anchors.topMargin: 6
    width: parent.width
    spacing: 6
    Repeater {
      model: [
        { glyph: "\u23ee", ok: root.player && root.player.canGoPrevious, act: function() { root.player.previous() } },
        { glyph: root.player && root.player.isPlaying ? "\u23f8" : "\u25b6", ok: root.player && root.player.canTogglePlaying,
          act: function() { root.player.togglePlaying() } },
        { glyph: "\u23ed", ok: root.player && root.player.canGoNext, act: function() { root.player.next() } }
      ]
      Rectangle {
        required property var modelData
        width: (parent.width - 12) / 3; height: 24
        color: btn.pressed ? root.p.selection : "transparent"
        border.color: modelData.ok ? root.p.cream : root.p.rule; border.width: root.p.ruleWidth; radius: 3
        Text {
          anchors.centerIn: parent
          text: modelData.glyph
          color: modelData.ok ? root.p.cream : root.p.rule
          font.family: root.p.mono; font.pixelSize: 13
        }
        TapHandler { id: btn; enabled: !!modelData.ok; onTapped: modelData.act() }
      }
    }
  }
}
