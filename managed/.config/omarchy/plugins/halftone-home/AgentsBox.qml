import QtQuick
import Quickshell

// Agents: a 2x2 grid of launch icons, borderless like app icons. claude and
// terminal now; the two other cells stay faint until more agents are added.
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

  // centred in what is left under the heading (the box keeps clear of its slant)
  Grid {
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: (head.height + 4) / 2
    columns: 2
    columnSpacing: 30; rowSpacing: 5
    Repeater {
      model: 4
      Column {
        required property int index
        readonly property var a: index < root.agents.length ? root.agents[index] : null
        spacing: 3
        Rectangle {
          width: 36; height: 36
          radius: 9
          color: !a ? "transparent" : (tap.pressed ? root.p.selection : (a.accent ? root.p.red : root.p.panel))
          border.color: root.p.rule; border.width: a ? 0 : 1
          Text {
            anchors.centerIn: parent
            text: a ? a.glyph : "+"
            color: !a ? root.p.rule : (a.accent ? root.p.cream : root.p.cream)
            font.family: root.p.mono; font.pixelSize: a ? 19 : 12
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
