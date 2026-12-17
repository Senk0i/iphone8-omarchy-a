import QtQuick
import QtQuick.Shapes

// A comic panel: thin cream rule around whatever it holds.
// Optional slanted top/bottom edges, like a hand-ruled comic page: tl/tr push
// the top corners down, bl/br pull the bottom corners up (in points). The
// parts outside the slant are painted in the card's ink (the card behind is
// solid), so full-bleed content follows the edge too. Static: no cost per frame.
Rectangle {
  id: box
  required property var p          // the Pager: palette, fonts, data
  property int pad: 7
  property real tl: 0
  property real tr: 0
  property real bl: 0
  property real br: 0
  // keep content clear of the slant (off for full-bleed content that
  // handles its own spacing)
  property bool insetForSlant: true
  readonly property bool slanted: tl || tr || bl || br
  default property alias content: inner.data
  color: "transparent"
  clip: true
  Item {
    id: inner
    anchors.fill: parent
    anchors.margins: box.pad
    anchors.topMargin: box.pad + (box.insetForSlant ? Math.max(box.tl, box.tr) : 0)
    anchors.bottomMargin: box.pad + (box.insetForSlant ? Math.max(box.bl, box.br) : 0)
  }
  // The rule sits above the content, so full-bleed art keeps its frame.
  Rectangle {
    visible: !box.slanted
    anchors.fill: parent
    z: 10
    color: "transparent"
    border.color: box.p.cream
    border.width: 1
  }
  Shape {
    visible: box.slanted
    anchors.fill: parent
    z: 10
    // what lies outside the slanted edges
    ShapePath {
      strokeWidth: -1
      fillColor: box.p.ink
      startX: 0; startY: 0
      PathLine { x: box.width; y: 0 }
      PathLine { x: box.width; y: box.tr }
      PathLine { x: 0; y: box.tl }
      PathLine { x: 0; y: 0 }
    }
    ShapePath {
      strokeWidth: -1
      fillColor: box.p.ink
      startX: 0; startY: box.height
      PathLine { x: box.width; y: box.height }
      PathLine { x: box.width; y: box.height - box.br }
      PathLine { x: 0; y: box.height - box.bl }
      PathLine { x: 0; y: box.height }
    }
    // the rule, half a point in so it isn't clipped
    ShapePath {
      strokeColor: box.p.cream
      strokeWidth: 1
      fillColor: "transparent"
      joinStyle: ShapePath.MiterJoin
      startX: 0.5; startY: box.tl + 0.5
      PathLine { x: box.width - 0.5; y: box.tr + 0.5 }
      PathLine { x: box.width - 0.5; y: box.height - box.br - 0.5 }
      PathLine { x: 0.5; y: box.height - box.bl - 0.5 }
      PathLine { x: 0.5; y: box.tl + 0.5 }
    }
  }
}
