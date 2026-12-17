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
  readonly property real rise: 14
  function slantAt(x) { return rise * x / Math.max(1, col.width) }

  ColumnLayout {
    id: col
    anchors.fill: parent
    anchors.rightMargin: page.p.strip ? 0 : 10   // room for the page dots (on the right only in the vertical card)
    spacing: 7

    // On the horizontal home screen the sky runs edge to edge and up to the
    // top of the screen, with no frame; on the vertical card it is a box.
    Rectangle {
      readonly property bool bleed: page.p.strip && page.p.bleedSide > 0
      Layout.fillWidth: true
      Layout.leftMargin: bleed ? -page.p.bleedSide : 0
      Layout.rightMargin: bleed ? -page.p.bleedSide : 0
      Layout.topMargin: bleed ? -page.p.bleedTop : 0
      Layout.preferredHeight: 225 + (bleed ? page.p.bleedTop : 0)
      color: page.p.ink; radius: bleed ? 0 : page.p.corner
      CitySky {
        anchors.fill: parent; anchors.margins: parent.bleed ? 0 : page.p.ruleWidth
        p: page.p; live: page.live
        padSide: parent.bleed ? page.p.bleedSide : 0
        padTop: parent.bleed ? page.p.bleedTop : 0
      }
      Rule { visible: !parent.bleed; color: page.p.cream; w: page.p.ruleWidth; r: page.p.corner }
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
        insetForSlant: false            // the art runs down to the slanted edge; the mask cuts it
        bl: page.slantAt(x); br: page.slantAt(x + width)
        Layout.preferredWidth: 144; Layout.fillHeight: true
        Image {
          anchors.fill: parent
          anchors.margins: page.p.ruleWidth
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
