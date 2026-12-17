import QtQuick
import Quickshell.Io

// The net panel (in the place of a now-playing card): Wi-Fi signal, the local
// address (hidden until tapped, hidden again after 10 s), SSH sessions, the
// last login and listening ports. net.sh runs every 30 s, only while the
// panel is on screen.
Box {
  id: root
  property bool live: false

  property var net: null
  property real at: 0
  property bool reveal: false
  readonly property string script: String(Qt.resolvedUrl("net.sh")).replace(/^file:\/\//, "")

  Process {
    id: proc
    command: ["bash", root.script]
    stdout: StdioCollector {
      onStreamFinished: { try { root.net = JSON.parse(text); root.at = Date.now() } catch (e) { } }
    }
  }
  function refresh() { if (!proc.running) proc.running = true }
  Timer { interval: 30000; repeat: true; triggeredOnStart: true; running: root.live; onTriggered: root.refresh() }
  Timer { id: hide; interval: 10000; onTriggered: root.reveal = false }

  readonly property int bars: !net || net.signal === null ? 0
                              : net.signal >= -55 ? 4 : net.signal >= -65 ? 3 : net.signal >= -75 ? 2 : net.signal >= -85 ? 1 : 0
  // -90 dBm (nothing) .. -40 dBm (full), for the meter
  readonly property real strength: !net || net.signal === null ? 0 : Math.max(0, Math.min(1, (net.signal + 90) / 50))
  function masked(ip) { return ip ? ip.replace(/[0-9]/g, "\u2022") : "--" }
  function portsText() {
    if (!net || !net.ports || !net.ports.length) return "--"
    return net.ports.map(function(p) { return p.port + (p.name ? " " + p.name : "") }).join(" \u00b7 ")
  }
  function loginText() {
    if (!net || !net.login) return "none recorded"
    var parts = String(net.login.at).split(" ")          // e.g. Wed Dec 16 09:35:35
    return net.login.line + " \u00b7 " + parts.slice(1, 3).join(" ") + " " + String(parts[3] || "").slice(0, 5)
  }

  Row {
    anchors.fill: parent
    spacing: 12

    Image {
      id: disc
      width: 96; height: 96
      anchors.verticalCenter: parent.verticalCenter
      source: "assets/net-disc.png"
      sourceSize: Qt.size(192, 192)
      Rule { anchors.margins: -root.p.ruleWidth; color: root.p.cream; w: root.p.ruleWidth; r: root.p.corner }
    }

    Column {
      width: parent.width - disc.width - 12
      spacing: 3

      Text { text: "N E T"; color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8 }
      Row {
        spacing: 6
        Text {
          text: root.net && root.net.iface ? root.net.iface : "offline"
          color: root.p.cream; font.family: root.p.mono; font.pixelSize: 16; font.bold: true
        }
        // signal bars
        Row {
          spacing: 2
          anchors.bottom: parent.bottom; anchors.bottomMargin: 3
          Repeater {
            model: 4
            Rectangle {
              required property int index
              width: 4; height: 4 + index * 3
              anchors.bottom: parent.bottom
              color: index < root.bars ? (root.bars <= 1 ? root.p.red : root.p.cream) : root.p.rule
            }
          }
        }
        Text {
          anchors.bottom: parent.bottom; anchors.bottomMargin: 2
          text: root.net && root.net.signal !== null ? root.net.signal + " dBm" + (root.net.rate ? " \u00b7 " + Math.round(root.net.rate) + " Mb/s" : "") : ""
          color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 9
        }
      }

      Repeater {
        model: [
          ["ip", root.net ? (root.reveal ? (root.net.ip || "--") : root.masked(root.net.ip)) + (root.reveal ? "" : "  tap") : "--"],
          ["ssh", root.net ? root.net.ssh + (root.net.ssh === 1 ? " connection" : " connections") : "--"],
          ["login", root.loginText()],
          ["ports", root.portsText()]
        ]
        Row {
          required property var modelData
          required property int index
          spacing: 4
          Text { width: 38; text: modelData[0]; color: root.p.redDim; font.family: root.p.mono; font.pixelSize: 9 }
          Text {
            width: parent.parent.width - 42
            elide: Text.ElideRight
            text: modelData[1]
            color: index === 0 && !root.reveal ? root.p.creamDim : root.p.cream
            font.family: root.p.mono; font.pixelSize: 9
            TapHandler {
              enabled: index === 0
              onTapped: { root.reveal = !root.reveal; if (root.reveal) hide.restart() }
            }
          }
        }
      }

      // signal meter, in the place of a progress bar
      Rectangle {
        width: parent.width; height: 3
        color: root.p.rule
        Rectangle { width: parent.width * root.strength; height: parent.height; color: root.bars <= 1 ? root.p.red : root.p.cream }
      }
      Text {
        text: root.at ? "updated " + Qt.formatTime(new Date(root.at), "hh:mm:ss") : "\u2026"
        color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8
      }
    }
  }
}
