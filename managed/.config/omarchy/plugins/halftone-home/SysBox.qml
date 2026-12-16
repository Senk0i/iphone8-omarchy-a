import QtQuick

// fastfetch-style system card: logo glyph, user@host, palette swatches and
// label/value rows. Data from fastfetch's JSON (Data.qml).
Box {
  id: root

  property bool compact: false       // the City page's narrower variant
  readonly property var s: p.svc.sys || ({})

  function gib(b) { return (b / 1073741824).toFixed(1) + "G" }
  function uptime() {
    var u = s.Uptime ? s.Uptime.uptime : 0
    if (!u) return "--"
    u += p.svc.now.getTime() - p.svc.sysAt        // keep it ticking between refreshes
    var m = Math.floor(u / 60000), d = Math.floor(m / 1440), h = Math.floor(m % 1440 / 60)
    return (d ? d + "d " : "") + h + "h " + (m % 60) + "m"
  }
  readonly property var rows: [
    ["os", "Omarchy (Arch ARM)"],
    ["host", s.Host ? String(s.Host.name).replace(/^Apple /, "") : "--"],
    ["kernel", s.Kernel ? String(s.Kernel.release).replace("-orchard-apple-16k", " 16k") : "--"],
    ["uptime", uptime()],
    ["packages", s.Packages ? s.Packages.all + " (pacman)" : "--"],
    ["shell", p.svc.shell || "--"],
    ["theme", p.svc.theme || "--"],
    ["cpu", "A11 t8015 (" + (s.CPU && s.CPU.cores ? s.CPU.cores.logical : 6) + ")"],
    ["memory", s.Memory ? gib(s.Memory.used) + " / " + gib(s.Memory.total)
                          + " (" + Math.round(100 * s.Memory.used / s.Memory.total) + "%)" : "--"],
    ["disk", disk()],
    ["battery", battery()]
  ]
  function disk() {
    var d = (s.Disk || []).filter(function(x) { return x.mountpoint === "/" })[0]
    if (!d || !d.bytes || !d.bytes.total) return "--"
    var used = d.bytes.total - d.bytes.free           // fastfetch gives total and free
    return gib(used) + " / " + gib(d.bytes.total) + " (" + Math.round(100 * used / d.bytes.total) + "%)"
  }
  function battery() {
    var b = (s.Battery || [])[0]
    if (!b) return "--"
    var st = [].concat(b.status || []).join(" ").toLowerCase()   // an array, e.g. ["Discharging"]
    return Math.round(b.capacity) + "%" + (st ? " (" + st.replace("discharging", "on battery") + ")" : "")
  }

  Column {
    anchors.fill: parent
    spacing: 0

    Row {
      spacing: 6
      height: 22
      Text {
        text: "\uf303"                     // the Arch logo glyph, as fastfetch shows it
        color: root.p.red; font.family: root.p.mono; font.pixelSize: 19
      }
      Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Text { text: "tablet@omarchy-a"; color: root.p.red; font.family: root.p.mono; font.pixelSize: 9 }
        Row {
          spacing: 1
          Repeater {
            model: [root.p.red, root.p.creamDim, "#d6b26a", "#8fa06a", "#6f9893", "#7f8ea6", "#a77b8a", root.p.cream]
            Rectangle { required property var modelData; width: 9; height: 4; color: modelData }
          }
        }
      }
    }
    Item { width: 1; height: 4 }
    Repeater {
      model: root.compact ? root.rows.slice(0, 8) : root.rows
      Row {
        required property var modelData
        height: 12
        spacing: 4
        Text {
          width: 48
          text: modelData[0]
          color: root.p.redDim; font.family: root.p.mono; font.pixelSize: 9
        }
        Text {
          width: root.width - 2 * root.pad - 52
          elide: Text.ElideRight
          text: modelData[1]
          color: root.p.cream; font.family: root.p.mono; font.pixelSize: 9
        }
      }
    }
  }
}
