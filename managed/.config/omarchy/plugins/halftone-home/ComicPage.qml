import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris

// Page 2: two comic panels (pool | palms and a sign), now playing, the
// watchlist and a cat under the stars. All the art is static images drawn
// by rice/art/comic.py: the page costs nothing between data refreshes.
Item {
  id: page
  required property var p
  property bool live: false

  // Now playing: the player that is playing, else the last one seen (paused),
  // else an empty panel. Any MPRIS player counts: Spotify, Firefox/YouTube, mpv.
  readonly property var players: Mpris.players ? Mpris.players.values : []
  readonly property var shown: {
    for (var i = 0; i < players.length; i++) if (players[i].isPlaying) return players[i]
    return players.length ? players[0] : null
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.rightMargin: page.p.strip ? 0 : 10   // room for the page dots (on the right only in the vertical card)
    spacing: 7

    Item {
      Layout.fillWidth: true
      Layout.preferredHeight: 228                 // the art is 240 tall: a little off the sky
      Image {
        anchors.fill: parent
        anchors.margins: page.p.ruleWidth
        source: "assets/comic-top.png"
        sourceSize.width: 658
        fillMode: Image.PreserveAspectCrop
        verticalAlignment: Image.AlignBottom
        asynchronous: true
      }
      Rule { color: page.p.cream; w: page.p.ruleWidth; r: page.p.corner }
    }
    Item {
      Layout.fillWidth: true
      Layout.preferredHeight: 139
      MediaBox { anchors.fill: parent; p: page.p; player: page.shown; live: page.live }
    }
    RowLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      spacing: 7
      Watchlist { p: page.p; live: page.live; Layout.fillWidth: true; Layout.fillHeight: true }
      CatPanel {
        p: page.p
        running: page.live
        Layout.preferredWidth: 112
        Layout.fillHeight: true
      }
    }
  }
}
