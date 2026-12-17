import QtQuick
import QtQuick.Layouts

// Page 3: a rainy skyline with the clock and the weather, then agents and an
// eye, then a compact system card and Hacker News. The art is drawn by
// rice/art/city.py; only the rain moves (CitySky.qml), and only while live.
Item {
  id: page
  required property var p
  property bool live: false

  // The gutter between the middle and bottom rows is ruled at a slant, as in
  // a comic page: it rises `rise` points across the page, and is that thick.
  readonly property real rise: 10
  function slantAt(x) { return rise * x / Math.max(1, col.width) }

  ColumnLayout {
    id: col
    anchors.fill: parent
    anchors.rightMargin: 10           // room for the page dots
    spacing: 7

    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 225
      color: "transparent"
      CitySky { anchors.fill: parent; p: page.p; live: page.live }
      Rectangle { anchors.fill: parent; color: "transparent"; border.color: page.p.cream; border.width: 1 }
    }

    RowLayout {
      Layout.fillWidth: true
      Layout.preferredHeight: 134
      Layout.maximumHeight: 134
      Layout.fillHeight: false        // a row layout takes fillHeight from its children otherwise
      spacing: 7
      AgentsBox {
        id: agents
        p: page.p; Layout.fillWidth: true; Layout.fillHeight: true; pad: 9
        bl: page.slantAt(x); br: page.slantAt(x + width)
      }
      Box {
        p: page.p; pad: 0
        bl: page.slantAt(x); br: page.slantAt(x + width)
        Layout.preferredWidth: 144; Layout.fillHeight: true
        Image {
          anchors.fill: parent
          source: "assets/city-eye.png"
          sourceSize: Qt.size(300, 280)
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.topMargin: -col.spacing   // the slant itself is the gutter
      spacing: 7
      SysMini {
        p: page.p; Layout.preferredWidth: 132; Layout.fillHeight: true
        tl: page.rise - page.slantAt(x); tr: page.rise - page.slantAt(x + width)
      }
      HackerNews {
        p: page.p; live: page.live; Layout.fillWidth: true; Layout.fillHeight: true
        tl: page.rise - page.slantAt(x); tr: page.rise - page.slantAt(x + width)
      }
    }
  }
}
