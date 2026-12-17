import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

// A comic panel: an ink box with a cream rule and soft corners, around
// whatever it holds. Between boxes the page is see-through.
// Optional slanted top/bottom edges, like a hand-ruled comic page: tl/tr push
// the top corners down, bl/br pull the bottom corners up (in points). A
// slanted box is masked to its outline, so full-bleed content follows the edge
// and the gutter beside it stays see-through. Static: no cost per frame.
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
  color: box.p.ink
  radius: slanted ? 0 : box.p.corner
  clip: true
  Item {
    id: inner
    anchors.fill: parent
    // at least the rule's width in, so the rule covers full-bleed art's corners
    anchors.margins: Math.max(box.pad, box.p.ruleWidth)
    anchors.topMargin: Math.max(box.pad, box.p.ruleWidth) + (box.insetForSlant ? Math.max(box.tl, box.tr) : 0)
    anchors.bottomMargin: Math.max(box.pad, box.p.ruleWidth) + (box.insetForSlant ? Math.max(box.bl, box.br) : 0)
  }
  // The rule sits above the content, so full-bleed art keeps its frame.
  Rule {
    visible: !box.slanted
    z: 10
    color: box.p.cream; w: box.p.ruleWidth; r: box.p.corner
  }

  // Slanted: the outline as a mask, and the rule along it.
  layer.enabled: box.slanted
  layer.effect: MultiEffect {
    maskEnabled: true
    maskSource: outline
    maskThresholdMin: 0.5
    maskSpreadAtMin: 1.0
  }
  Shape {
    id: outline
    visible: false
    layer.enabled: box.slanted
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeWidth: -1
      fillColor: "white"
      startX: 0; startY: box.tl
      PathLine { x: box.width; y: box.tr }
      PathLine { x: box.width; y: box.height - box.br }
      PathLine { x: 0; y: box.height - box.bl }
      PathLine { x: 0; y: box.tl }
    }
  }
  Shape {
    visible: box.slanted
    anchors.fill: parent
    z: 10
    preferredRendererType: Shape.CurveRenderer   // smooth, antialiased edges
    // the rule, half its width in so the mask keeps all of it
    ShapePath {
      id: edge
      readonly property real h: box.p.ruleWidth / 2
      strokeColor: box.p.cream
      strokeWidth: box.p.ruleWidth
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      startX: edge.h; startY: box.tl + edge.h
      PathLine { x: box.width - edge.h; y: box.tr + edge.h }
      PathLine { x: box.width - edge.h; y: box.height - box.br - edge.h }
      PathLine { x: edge.h; y: box.height - box.bl - edge.h }
      PathLine { x: edge.h; y: box.tl + edge.h }
    }
  }
}
