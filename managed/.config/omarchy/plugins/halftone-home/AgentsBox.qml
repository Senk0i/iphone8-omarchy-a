import QtQuick
import Quickshell

// Agents: a 2x2 grid of launch tiles. claude and terminal now; the two other
// cells stay empty (dashed) until more agents are added to `agents`.
Box {
  id: root
  readonly property var agents: [
    { label: "claude",   glyph: "\udb81\udea9", argv: ["foot", "-e", "claude"], accent: true },
    { label: "terminal", glyph: "\uf489",       argv: ["foot"] }
  ]

  Text {
    id: head
    text: "A G E N T S"
    color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8
  }

  Grid {
    anchors.top: head.bottom; anchors.topMargin: 8
    anchors.horizontalCenter: parent.horizontalCenter
    columns: 2
    columnSpacing: 14; rowSpacing: 6
    Repeater {
      model: 4
      Column {
        required property int index
        readonly property var a: index < root.agents.length ? root.agents[index] : null
        spacing: 3
        Rectangle {
          width: 40; height: 40
          color: !a ? "transparent" : (tap.pressed ? root.p.selection : (a.accent ? root.p.red : "transparent"))
          border.color: a ? (a.accent ? root.p.red : root.p.cream) : root.p.rule
          border.width: root.p.ruleWidth; radius: root.p.corner
          Text {
            anchors.centerIn: parent
            text: a ? a.glyph : "+"
            color: !a ? root.p.rule : (a.accent ? root.p.ink : root.p.cream)
            font.family: root.p.mono; font.pixelSize: a ? 20 : 14
          }
          TapHandler { id: tap; enabled: !!a; onTapped: Quickshell.execDetached(a.argv) }
        }
        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: a ? a.label : ""
          color: root.p.cream; font.family: root.p.mono; font.pixelSize: 9
        }
      }
    }
  }
}
