import QtQuick
import Quickshell

// "open an app or ask claude…": an app's exact name opens it, anything else
// starts Claude Code in a terminal with the text as its first prompt.
// The prompt goes to claude as one argv entry: no shell ever sees it.
Rectangle {
  id: bar
  required property var p
  height: 34
  color: input.activeFocus ? p.panel : "transparent"
  border.color: input.activeFocus ? p.red : p.cream
  border.width: 1

  function submit() {
    var text = input.text.trim()
    if (!text) return
    var apps = DesktopEntries.applications.values
    for (var i = 0; i < apps.length; i++) {
      if (!apps[i].noDisplay && String(apps[i].name).toLowerCase() === text.toLowerCase()) {
        apps[i].execute()
        done()
        return
      }
    }
    Quickshell.execDetached(["foot", "-e", "claude", text])
    done()
  }
  function done() {
    input.text = ""
    input.focus = false
  }

  Text {
    id: agent
    anchors.left: parent.left; anchors.leftMargin: 9
    anchors.verticalCenter: parent.verticalCenter
    text: "claude \u2304"
    color: bar.p.red; font.family: bar.p.mono; font.pixelSize: 10
  }
  TextInput {
    id: input
    anchors.left: agent.right; anchors.leftMargin: 8
    anchors.right: mic.left; anchors.rightMargin: 6
    anchors.verticalCenter: parent.verticalCenter
    color: bar.p.cream
    selectionColor: bar.p.selection
    font.family: bar.p.mono; font.pixelSize: 11
    clip: true
    inputMethodHints: Qt.ImhNoPredictiveText
    onAccepted: bar.submit()
    Text {
      visible: !input.text && !input.activeFocus
      text: "open an app or ask claude\u2026"
      color: bar.p.creamDim; font: input.font
    }
  }
  Text {
    id: mic
    // A send arrow (there is no microphone on this phone).
    anchors.right: parent.right; anchors.rightMargin: 9
    anchors.verticalCenter: parent.verticalCenter
    text: "\u21b5"
    color: input.text ? bar.p.red : bar.p.creamDim
    font.family: bar.p.mono; font.pixelSize: 13
    TapHandler { onTapped: bar.submit() }
  }
}
