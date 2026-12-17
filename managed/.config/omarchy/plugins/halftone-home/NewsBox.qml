import QtQuick
import Quickshell.Io

// What's new in Claude Code: the newest release with real changes (from Claude
// Code's own cached changelog, read by claude-news.py; no network), its
// first changes, and whether the installed version is the newest. Refreshed
// when the page shows, at most hourly.
Box {
  id: root
  property bool live: false
  property var news: null
  property real at: 0
  readonly property string script: String(Qt.resolvedUrl("claude-news.py")).replace(/^file:\/\//, "")
  Process {
    id: proc
    command: ["python3", root.script]
    stdout: StdioCollector {
      onStreamFinished: { try { root.news = JSON.parse(text); root.at = Date.now() } catch (e) { } }
    }
  }
  function refresh() { if (!proc.running && Date.now() - at > 3600000) proc.running = true }
  onLiveChanged: if (live) refresh()
  Component.onCompleted: refresh()

  readonly property bool behind: !!news && news.installed !== "" && news.latest !== "" && news.installed !== news.latest

  Column {
    anchors.fill: parent
    spacing: 3
    Text { text: "what's new"; color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 10 }
    Row {
      spacing: 6
      Text {
        text: root.news && root.news.version ? root.news.version : "\u2026"
        color: root.p.red; font.family: root.p.mono; font.pixelSize: 13
      }
      Text {
        anchors.baseline: parent.children[0].baseline
        text: root.news ? root.news.date : ""
        color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8
      }
    }
    Text {
      width: parent.width
      visible: !!root.news && root.news.installed !== ""
      text: root.behind ? "update: " + root.news.latest : "installed: " + (root.news ? root.news.installed : "")
      color: root.behind ? root.p.red : root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8
      elide: Text.ElideRight
    }
    Text {
      width: parent.width
      height: parent.height - y
      text: root.news ? root.news.notes.map(function(n) { return "\u2022 " + n }).join("\n") : ""
      color: root.p.cream; font.family: root.p.mono; font.pixelSize: 8
      wrapMode: Text.Wrap
      elide: Text.ElideRight
      clip: true
      lineHeight: 1.05
    }
  }
}
