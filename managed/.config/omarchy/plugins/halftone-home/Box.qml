import QtQuick

// A comic panel: thin cream rule around whatever it holds.
Rectangle {
  id: box
  required property var p          // the Pager: palette, fonts, data
  property int pad: 7
  default property alias content: inner.data
  color: "transparent"
  clip: true
  Item {
    id: inner
    anchors.fill: parent
    anchors.margins: box.pad
  }
  // The rule sits above the content, so full-bleed art keeps its frame.
  Rectangle {
    anchors.fill: parent
    z: 10
    color: "transparent"
    border.color: box.p.cream
    border.width: 1
  }
}
