import QtQuick

// A box's rule: a rounded frame of width `w`, drawn over the content. Art
// that should fill the box sits `w` in from the edges (Pager.ruleWidth): at
// these sizes (r <= 3.4 w) the stroke then covers the art's square corners,
// so nothing needs clipping or masking.
Item {
  id: rule
  anchors.fill: parent
  property color color: "#e6dcc4"
  property real w: 1.5
  property real r: 4
  Rectangle {
    anchors.fill: parent
    radius: rule.r
    color: "transparent"
    border.color: rule.color
    border.width: rule.w
  }
}
