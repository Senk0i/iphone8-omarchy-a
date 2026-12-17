import QtQuick
import Quickshell
import Quickshell.Io

// "open an app or ask claude…": an app's exact name opens it, anything else
// starts the picked agent in a terminal with the text as its first prompt.
// The prompt goes to the agent as one argv entry: no shell ever sees it.
// The agent is picked from a list above the bar (tap "claude ⌄"): Omarchy's
// catalog of agent CLIs, the installed ones selectable, remembered in
// ~/.local/state/halftone/agent; "agent accounts…" opens a terminal with
// omarchy-agent-account-list. Launched in foot directly, not through
// omarchy-agent, which starts agents with their permission prompts skipped.
Rectangle {
  id: bar
  required property var p
  height: 34

  // [name, command, how the first prompt is passed: "arg" | "flag" | ""]
  readonly property var catalog: [
    ["Claude Code", "claude", "arg"], ["OpenCode", "opencode", "flag"], ["Codex", "codex", "arg"],
    ["Grok", "grok", "arg"], ["GitHub Copilot", "copilot", ""], ["Cursor CLI", "cursor-agent", "arg"],
    ["Antigravity", "agy", ""], ["Hermes", "hermes", ""], ["Muse Code", "muse", ""],
    ["Qwen Code", "qwen", "arg"], ["Kimi", "kimi", ""], ["Devin", "devin", ""]
  ]
  property var installed: ({ claude: true })
  property string agent: "claude"
  readonly property var current: {
    for (var i = 0; i < catalog.length; i++) if (catalog[i][1] === agent) return catalog[i]
    return catalog[0]
  }
  property bool picking: false

  FileView {
    id: saved
    path: bar.p.svc.stateDir + "/agent"
    printErrors: false
    onLoaded: { var a = text().trim(); if (a) bar.agent = a }
  }
  // which of the catalog are on PATH: asked when the list opens
  Process {
    id: which
    command: ["sh", "-c", 'for c in "$@"; do command -v "$c" >/dev/null 2>&1 && echo "$c"; done', "sh"]
      .concat(bar.catalog.map(function(a) { return a[1] }))
    stdout: StdioCollector {
      onStreamFinished: {
        var m = {}
        text.split("\n").forEach(function(c) { if (c) m[c] = true })
        bar.installed = m
      }
    }
  }
  function openPicker() { picking = !picking; if (picking && !which.running) which.running = true }
  function pick(cmd) {
    agent = cmd
    saved.setText(cmd + "\n")
    picking = false
    if (p.note) p.note("prompt agent " + cmd)
  }
  function launchArgv(text) {
    var a = current, argv = ["foot", "-e", a[1]]
    if (text && a[2] === "arg") argv.push(text)
    else if (text && a[2] === "flag") argv.push("--prompt", text)
    return argv
  }
  color: input.activeFocus ? p.panel : p.ink
  border.color: input.activeFocus ? p.red : p.cream
  border.width: p.ruleWidth
  radius: p.corner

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
    Quickshell.execDetached(bar.launchArgv(text))
    done()
  }
  function done() {
    input.text = ""
    input.focus = false
  }

  Item {
    id: agentLabel
    anchors.left: parent.left
    width: label.width + 18; height: parent.height
    Text {
      id: label
      anchors.left: parent.left; anchors.leftMargin: 9
      anchors.verticalCenter: parent.verticalCenter
      text: bar.agent + (bar.picking ? " \u2303" : " \u2304")
      color: bar.p.red; font.family: bar.p.mono; font.pixelSize: 10
    }
    TapHandler { onTapped: bar.openPicker() }
  }
  TextInput {
    id: input
    anchors.left: agentLabel.right; anchors.leftMargin: -1
    anchors.right: mic.left; anchors.rightMargin: 6
    anchors.verticalCenter: parent.verticalCenter
    color: bar.p.cream
    selectionColor: bar.p.selection
    font.family: bar.p.mono; font.pixelSize: 11
    clip: true
    inputMethodHints: Qt.ImhNoPredictiveText
    onAccepted: bar.submit()
    onActiveFocusChanged: if (activeFocus) bar.picking = false
    Text {
      visible: !input.text && !input.activeFocus
      text: "open an app or ask " + bar.agent + "\u2026"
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

  // the agent list, opening upward over the page
  Rectangle {
    visible: bar.picking
    z: 100
    anchors.bottom: bar.top; anchors.bottomMargin: 6
    anchors.left: bar.left
    width: 196
    height: list.height + 2
    color: bar.p.ink
    border.color: bar.p.red; border.width: bar.p.ruleWidth; radius: bar.p.corner
    Column {
      id: list
      x: 1; y: 1
      width: parent.width - 2
      Repeater {
        model: bar.catalog
        Item {
          required property var modelData
          readonly property bool have: !!bar.installed[modelData[1]]
          readonly property bool chosen: modelData[1] === bar.agent
          width: list.width; height: 30
          Rectangle { anchors.fill: parent; color: row.pressed ? bar.p.selection : "transparent" }
          Rectangle {
            visible: parent.chosen
            x: 8; anchors.verticalCenter: parent.verticalCenter
            width: 5; height: 5; radius: 2.5; color: bar.p.red
          }
          Column {
            x: 20; anchors.verticalCenter: parent.verticalCenter
            Text {
              text: modelData[0]
              color: chosen ? bar.p.red : (have ? bar.p.cream : bar.p.rule)
              font.family: bar.p.mono; font.pixelSize: 10
            }
            Text {
              text: modelData[1] + (have ? "" : " \u00b7 not installed")
              color: have ? bar.p.creamDim : bar.p.rule
              font.family: bar.p.mono; font.pixelSize: 8
            }
          }
          TapHandler { id: row; enabled: have; onTapped: bar.pick(modelData[1]) }
        }
      }
      Rectangle { width: list.width; height: 1; color: bar.p.rule }
      Item {
        width: list.width; height: 30
        Rectangle { anchors.fill: parent; color: manage.pressed ? bar.p.selection : "transparent" }
        Text {
          x: 20; anchors.verticalCenter: parent.verticalCenter
          text: "agent accounts\u2026"
          color: bar.p.creamDim; font.family: bar.p.mono; font.pixelSize: 10
        }
        TapHandler {
          id: manage
          // Omarchy's Agents panel only takes IPC when it sits on the top bar,
          // which this one doesn't: show the accounts in a terminal instead.
          onTapped: {
            bar.picking = false
            Quickshell.execDetached(["foot", "-e", "bash", "-c",
              "omarchy-agent-account-list; echo; " +
              "echo 'sign in to another:  omarchy-agent-account-add claude|codex|grok'; " +
              "echo 'agents in the list grey out until installed.'; echo; exec bash -i"])
          }
        }
      }
    }
  }
}
