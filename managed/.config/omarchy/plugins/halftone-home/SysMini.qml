import QtQuick
import Quickshell

// The City page's compact system card: the logo, user@host, the palette, six
// facts, then memory and disk as bars. Data from fastfetch's JSON (Data.qml).
Box {
  id: root
  readonly property var s: p.svc.sys || ({})
  function gib(b) { return (b / 1073741824).toFixed(1) + "G" }
  readonly property var root_: (s.Disk || []).filter(function(x) { return x.mountpoint === "/" })[0]
  readonly property real memShare: s.Memory && s.Memory.total ? s.Memory.used / s.Memory.total : -1
  readonly property real diskShare: root_ && root_.bytes && root_.bytes.total
                                    ? (root_.bytes.total - root_.bytes.free) / root_.bytes.total : -1
  readonly property var rows: [
    ["os", "Omarchy"],
    ["host", s.Host ? String(s.Host.name).replace(/^Apple /, "").replace(/ \(.*\)$/, "") : "--"],
    ["kernel", s.Kernel ? String(s.Kernel.release).replace(/-orchard.*$/, "") : "--"],
    ["uptime", s.Uptime ? Math.floor(s.Uptime.uptime / 3600000) + "h " + Math.floor(s.Uptime.uptime / 60000) % 60 + "m" : "--"],
    ["pkgs", s.Packages ? String(s.Packages.all) : "--"],
    ["shell", p.svc.shell || "--"]
  ]

  Column {
    width: parent.width
    spacing: 2
    Row {
      spacing: 6
      Text { text: "\uf303"; color: root.p.red; font.family: root.p.mono; font.pixelSize: 18 }
      Column {
        spacing: 2
        Text {
          text: (Quickshell.env("USER") || "tablet") + "@omarchy-a"
          color: root.p.red; font.family: root.p.mono; font.pixelSize: 8
        }
        Row {
          spacing: 1
          Repeater {
            model: ["#c4473a", "#8c8474", "#c9a85c", "#8ea36b", "#6f8b96", "#7d6a8a", "#a5554a", "#e6dcc4"]
            Rectangle { required property var modelData; width: 9; height: 3; color: modelData }
          }
        }
      }
    }
    Item { width: 1; height: 3 }
    Repeater {
      model: root.rows
      Row {
        required property var modelData
        Text { width: 42; text: modelData[0]; color: root.p.redDim; font.family: root.p.mono; font.pixelSize: 9 }
        Text {
          width: root.width - root.pad * 2 - 42; elide: Text.ElideRight
          text: modelData[1]; color: root.p.cream; font.family: root.p.mono; font.pixelSize: 9
        }
      }
    }
  }

  // memory and disk, at the bottom
  Column {
    anchors.bottom: parent.bottom
    width: parent.width
    spacing: 3
    Rectangle { width: parent.width; height: 1; color: root.p.rule }
    Repeater {
      model: [
        ["mem", root.memShare, root.memShare >= 0 ? Math.round(root.memShare * 100) + "%" : "--"],
        ["disk", root.diskShare, root.root_ && root.root_.bytes ? root.gib(root.root_.bytes.free) + " free" : "--"]
      ]
      Column {
        required property var modelData
        width: parent.width
        spacing: 2
        Item {
          width: parent.width; height: 11
          Text { text: modelData[0]; color: root.p.redDim; font.family: root.p.mono; font.pixelSize: 8 }
          Text { anchors.right: parent.right; text: modelData[2]; color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8 }
        }
        // a thin frame of small blocks: lit up to the share, the rest dim
        Rectangle {
          width: parent.width; height: 8
          color: "transparent"; border.color: root.p.cream; border.width: 1; radius: 1.5
          Row {
            id: cells
            readonly property int n: 24
            readonly property int lit: modelData[1] >= 0 ? Math.round(modelData[1] * n) : 0
            x: 2; y: 2; width: parent.width - 4; height: 4
            spacing: 1
            Repeater {
              model: cells.n
              Rectangle {
                required property int index
                width: (cells.width - cells.spacing * (cells.n - 1)) / cells.n; height: cells.height
                color: index < cells.lit ? root.p.cream : root.p.rule
              }
            }
          }
        }
      }
    }
  }
}
