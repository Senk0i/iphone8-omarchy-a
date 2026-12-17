import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// The Sec page: radios (and whether any can do monitor mode), nearby Wi-Fi,
// the LAN, capture files in ~/caps and the security tools. sec.sh gathers it
// all from local commands every 30 s, only while the page is on screen.
// SCAN asks NetworkManager for a fresh scan; SWEEP pings the /24 (or runs
// nmap -sn) so the LAN list fills in. Tiles and capture rows open foot with
// sec-tool.sh: a cheat sheet, then a shell in ~/caps.
Item {
  id: page
  required property var p
  property bool live: false

  property var sec: null
  property real at: 0
  property bool reveal: false
  function path(f) { return String(Qt.resolvedUrl(f)).replace(/^file:\/\//, "") }

  Process {
    id: proc
    property bool rescan: false
    command: ["bash", page.path("sec.sh")].concat(rescan ? ["rescan"] : [])
    stdout: StdioCollector {
      onStreamFinished: { try { page.sec = JSON.parse(text); page.at = Date.now() } catch (e) { } }
    }
    onRunningChanged: if (!running) rescan = false
  }
  function refresh(rescan) {
    if (proc.running) return
    proc.rescan = !!rescan
    proc.running = true
  }
  // a fresh scan each time the page comes on screen, the cache after that
  property bool scanned: false
  onLiveChanged: if (!live) scanned = false
  Timer {
    interval: 30000; repeat: true; triggeredOnStart: true; running: page.live
    onTriggered: { page.refresh(!page.scanned); page.scanned = true }
  }

  Process {
    id: sweep
    command: ["bash", page.path("sec-sweep.sh")]
    onRunningChanged: if (!running) page.refresh(false)
  }
  Timer { id: hide; interval: 10000; onTriggered: page.reveal = false }

  function tool(args) {
    Quickshell.execDetached(["foot", "--title", "sec", "-e", "bash", page.path("sec-tool.sh")].concat(args))
    if (p.note) p.note("sec tool " + args.join(" "))
  }
  function has(t) { return !!(sec && sec.tools && sec.tools.indexOf(t) >= 0) }
  readonly property var monRadio: {
    var r = sec && sec.radios ? sec.radios : []
    for (var i = 0; i < r.length; i++) if (r[i].monitor) return r[i]
    return null
  }
  // IPs, MACs and BSSIDs stay dotted until a tap on any of them (10 s)
  function masked(ip) { return ip ? ip.replace(/[0-9]/g, "\u2022") : "--" }
  function maskedMac(mac) { return mac ? mac.replace(/[0-9a-fA-F]/g, "\u2022") : "--" }
  function toggleReveal() { reveal = !reveal; if (reveal) hide.restart() }
  // a locally administered MAC: almost always a phone's private address
  function randomMac(mac) { return mac && (parseInt(mac.substr(0, 2), 16) & 2) !== 0 }
  function size(n) { return n >= 1048576 ? (n / 1048576).toFixed(1) + "M" : Math.max(1, Math.round(n / 1024)) + "K" }

  component Label: Text { color: page.p.creamDim; font.family: page.p.mono; font.pixelSize: 8; font.letterSpacing: 2 }
  component Small: Text { color: page.p.cream; font.family: page.p.mono; font.pixelSize: 9; elide: Text.ElideRight }
  // a ruled text button, at least 44 px wide for a thumb
  component Btn: Rectangle {
    id: btn
    property string label
    property bool busy: false
    property bool hot: false
    signal tapped()
    width: Math.max(44, t.implicitWidth + 14); height: 20
    color: tapH.pressed ? page.p.selection : hot ? page.p.red : "transparent"
    border.color: hot ? page.p.red : page.p.cream; border.width: 1; radius: 3
    Text {
      id: t
      anchors.centerIn: parent
      text: btn.busy ? "\u2026" : btn.label
      color: btn.hot ? page.p.ink : page.p.cream
      font.family: page.p.mono; font.pixelSize: 9; font.bold: true; font.letterSpacing: 1
    }
    TapHandler { id: tapH; margin: 10; onTapped: if (!btn.busy) btn.tapped() }
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.rightMargin: page.p.strip ? 0 : 10
    spacing: 7

    // ---------------------------------------------------------- the band
    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 30
      color: page.p.red; radius: page.p.corner
      Text {
        anchors.left: parent.left; anchors.leftMargin: 9; anchors.verticalCenter: parent.verticalCenter
        text: "SECURITY"
        color: page.p.ink; font.family: page.p.display; font.pixelSize: 15; font.weight: Font.Black
        font.letterSpacing: 3
      }
      Text {
        anchors.right: parent.right; anchors.rightMargin: 9; anchors.verticalCenter: parent.verticalCenter
        text: page.at ? Qt.formatTime(new Date(page.at), "hh:mm:ss") : "\u2026"
        color: page.p.ink; font.family: page.p.mono; font.pixelSize: 9; font.bold: true
      }
    }

    // ---------------------------------------------------------- radios
    Box {
      p: page.p
      Layout.fillWidth: true
      Layout.preferredHeight: radioCol.implicitHeight + 16
      Column {
        id: radioCol
        width: parent.width
        spacing: 3
        Item {
          width: parent.width; height: 20
          Label { anchors.verticalCenter: parent.verticalCenter; text: "RADIO" }
          Btn {
            anchors.right: parent.right
            visible: !!page.monRadio
            hot: true
            label: "CAPTURE"
            onTapped: page.tool(["capture", page.monRadio.name])
          }
        }
        Repeater {
          model: page.sec ? page.sec.radios : []
          Row {
            required property var modelData
            spacing: 8
            Small { text: modelData.name; font.bold: true; width: 52 }
            Small { text: modelData.phy + " \u00b7 " + modelData.mode; color: page.p.creamDim; width: 120 }
            Small {
              text: modelData.monitor ? "monitor \u2713" : "no monitor"
              color: modelData.monitor ? page.p.green : page.p.redDim
            }
          }
        }
        Small {
          visible: !page.monRadio
          width: parent.width
          wrapMode: Text.WordWrap; elide: Text.ElideNone
          text: "the built-in chip can't sniff: aircrack works offline on captures from another device"
          color: page.p.creamDim; font.pixelSize: 8
        }
      }
    }

    // ---------------------------------------------------------- nearby Wi-Fi
    Box {
      p: page.p
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.minimumHeight: 120
      Item {
        id: airHead
        width: parent.width; height: 22
        Label {
          anchors.verticalCenter: parent.verticalCenter
          text: "AIR \u00b7 " + (page.sec ? page.sec.wifi.length : 0)
        }
        Btn {
          anchors.right: parent.right
          label: "SCAN"; busy: proc.running && proc.rescan
          onTapped: page.refresh(true)
        }
      }
      ListView {
        anchors.top: airHead.bottom; anchors.topMargin: 2
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: page.sec ? page.sec.wifi : []
        delegate: Item {
          required property var modelData
          width: ListView.view.width; height: 27
          readonly property var w: modelData
          readonly property bool weak: /^$|WEP|--/.test(w.security)
          Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            // signal, four bars
            Row {
              spacing: 1.5
              anchors.bottom: parent.bottom; anchors.bottomMargin: 2
              Repeater {
                model: 4
                Rectangle {
                  required property int index
                  width: 3; height: 3 + index * 2.5
                  anchors.bottom: parent.bottom
                  color: w.signal > index * 25 ? page.p.cream : page.p.rule
                }
              }
            }
            Column {
              width: parent.parent.width - 17 - 6 * 3 - 30 - 56 - 4
              Small {
                width: parent.width
                text: (w.inUse ? "\u25b8 " : "") + (w.ssid || "\u2039hidden\u203a")
                color: w.ssid ? page.p.cream : page.p.creamDim
                font.bold: w.inUse
              }
              Small {
                width: parent.width
                text: page.reveal ? w.bssid.toLowerCase() : page.maskedMac(w.bssid) + " tap"
                color: page.p.creamDim; font.pixelSize: 7
              }
            }
            Small { width: 30; text: "ch" + w.chan; color: page.p.creamDim; font.pixelSize: 8 }
            Small {
              width: 56; horizontalAlignment: Text.AlignRight
              text: w.security && w.security !== "--" ? w.security.split(" ").pop() : "OPEN"
              color: weak ? page.p.red : page.p.creamDim; font.pixelSize: 8; font.bold: weak
            }
          }
          Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: page.p.rule }
          TapHandler { onTapped: page.toggleReveal() }
        }
      }
    }

    // ---------------------------------------------------------- the LAN
    Box {
      p: page.p
      Layout.fillWidth: true
      Layout.preferredHeight: 146
      Item {
        id: lanHead
        width: parent.width; height: 22
        Label {
          anchors.verticalCenter: parent.verticalCenter
          text: "LAN \u00b7 " + (page.sec ? page.sec.lan.hosts.length + " seen" : "--")
        }
        Btn {
          anchors.right: parent.right
          label: "SWEEP"; busy: sweep.running
          onTapped: sweep.running = true
        }
      }
      Row {
        id: lanMe
        anchors.top: lanHead.bottom
        spacing: 10
        Small {
          text: "me " + (page.sec ? (page.reveal ? page.sec.lan.ip : page.masked(page.sec.lan.ip) + " tap") : "--")
          color: page.reveal ? page.p.cream : page.p.creamDim
          TapHandler { onTapped: page.toggleReveal() }
        }
        Small {
          text: "gw " + (page.sec ? (page.reveal ? page.sec.lan.gw : page.masked(page.sec.lan.gw)) : "--")
          color: page.p.creamDim
        }
      }
      ListView {
        anchors.top: lanMe.bottom; anchors.topMargin: 3
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: page.sec ? page.sec.lan.hosts : []
        delegate: Row {
          required property var modelData
          height: 14
          TapHandler { onTapped: page.toggleReveal() }
          spacing: 8
          Small {
            width: 92
            text: page.reveal ? modelData.ip : page.masked(modelData.ip)
            color: modelData.ip === (page.sec ? page.sec.lan.gw : "") ? page.p.red : page.p.cream
          }
          Small { width: 118; text: page.reveal ? modelData.mac : page.maskedMac(modelData.mac); color: page.p.creamDim; font.pixelSize: 8 }
          Small {
            text: page.randomMac(modelData.mac) ? "rand" : modelData.state.toLowerCase()
            color: page.p.redDim; font.pixelSize: 8
          }
        }
      }
    }

    // ---------------------------------------------------------- captures
    Box {
      p: page.p
      Layout.fillWidth: true
      Layout.preferredHeight: 60
      Label { id: capHead; text: "CAPS \u00b7 ~/caps" }
      Column {
        anchors.top: capHead.bottom; anchors.topMargin: 3
        width: parent.width
        Small {
          visible: !page.sec || !page.sec.caps.length
          text: "no captures yet: copy .cap / .pcap files here"
          color: page.p.creamDim; font.pixelSize: 8
        }
        Repeater {
          model: page.sec ? page.sec.caps.slice(0, 2) : []
          Rectangle {
            required property var modelData
            width: parent.width; height: 17
            color: capTap.pressed ? page.p.selection : "transparent"
            Small {
              anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
              width: parent.width - 110
              text: "\u25b8 " + modelData.name
            }
            Small {
              anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
              text: page.size(modelData.size) + " \u00b7 " + Qt.formatDate(new Date(modelData.at * 1000), "d MMM") + " \u00b7 crack"
              color: page.p.creamDim; font.pixelSize: 8
            }
            TapHandler { id: capTap; onTapped: page.tool(["crack", page.sec.capsDir + "/" + modelData.name]) }
          }
        }
      }
    }

    // ---------------------------------------------------------- tools
    Row {
      Layout.alignment: Qt.AlignHCenter
      spacing: 8
      Repeater {
        model: [
          { label: "aircrack", glyph: "\uf1eb", arg: "aircrack", bin: "aircrack-ng" },
          { label: "nmap",     glyph: "\uf0e8", arg: "nmap",     bin: "nmap" },
          { label: "tcpdump",  glyph: "\uf0ec", arg: "tcpdump",  bin: "tcpdump" },
          { label: "caps",     glyph: "\uf07b", arg: "caps",     bin: "" }
        ]
        Column {
          required property var modelData
          readonly property bool ok: !modelData.bin || page.has(modelData.bin)
          spacing: 3
          Rectangle {
            width: 46; height: 46
            color: tileTap.pressed ? page.p.selection : page.p.ink
            border.color: ok ? page.p.cream : page.p.rule; border.width: page.p.ruleWidth; radius: page.p.corner
            Text {
              anchors.centerIn: parent
              text: modelData.glyph
              color: !ok ? page.p.rule : modelData.arg === "aircrack" ? page.p.red : page.p.cream
              font.family: page.p.mono; font.pixelSize: 20
            }
            TapHandler { id: tileTap; onTapped: page.tool([modelData.arg]) }
          }
          // on a small ink pill, so the label reads over the wallpaper (as Tiles.qml)
          Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: tileLabel.implicitWidth + 8; height: tileLabel.implicitHeight + 2
            radius: height / 2
            color: page.p.ink
            Text {
              id: tileLabel
              anchors.centerIn: parent
              text: modelData.label
              color: ok ? page.p.cream : page.p.creamDim; font.family: page.p.mono; font.pixelSize: 8
            }
          }
        }
      }
    }
  }
}
