import QtQuick
import QtQuick.Layouts

// Page 3: a rainy skyline with the clock and the weather, then agents and an
// eye, then a compact system card and Hacker News. The art is drawn by
// rice/art/city.py; only the rain moves (CitySky.qml), and only while live.
Item {
  id: page
  required property var p
  property bool live: false

  ColumnLayout {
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
      AgentsBox { p: page.p; Layout.fillWidth: true; Layout.fillHeight: true; pad: 9 }
      Box {
        p: page.p; pad: 0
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
      spacing: 7
      SysMini { p: page.p; Layout.preferredWidth: 132; Layout.fillHeight: true }
      HackerNews { p: page.p; live: page.live; Layout.fillWidth: true; Layout.fillHeight: true }
    }
  }
}
