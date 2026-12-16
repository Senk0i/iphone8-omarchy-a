import QtQuick

// Claude usage from Omarchy's collector (your account's real limits).
// "pace" is computed here, not reported by Anthropic: weekly % used minus the
// share of the week already gone. Negative = under pace.
Box {
  id: root

  readonly property var u: p.svc.usage
  readonly property var limits: u && u.limits ? u.limits : []
  function find(word) {
    for (var i = 0; i < limits.length; i++)
      if (String(limits[i].label).toLowerCase().indexOf(word) !== -1) return limits[i]
    return null
  }
  readonly property var five: find("5-hour") || find("session")
  readonly property var week: find("7-day") || find("week")

  function untilText(iso) {
    if (!iso) return ""
    var ms = new Date(iso).getTime() - p.svc.now.getTime()
    if (ms <= 0) return "resets now"
    var m = Math.floor(ms / 60000), d = Math.floor(m / 1440), h = Math.floor(m % 1440 / 60)
    return "in " + (d ? d + "d " : "") + h + "h " + (m % 60) + "m"
  }
  function ago(at) {
    if (!at) return ""
    var m = Math.max(0, Math.round((p.svc.now.getTime() - at) / 60000))
    return m < 1 ? "just now" : m < 60 ? m + "m ago" : Math.floor(m / 60) + "h ago"
  }
  readonly property real weekGone: {
    if (!week || !week.resetsAt) return -1
    var end = new Date(week.resetsAt).getTime()
    return Math.max(0, Math.min(1, 1 - (end - p.svc.now.getTime()) / (7 * 86400000)))
  }
  readonly property real pace: week && weekGone >= 0 ? Number(week.percent) - weekGone * 100 : NaN

  component Meter: Column {
    property string label
    property real percent: NaN
    property string sub
    property color barColor: root.p.red
    property real marker: -1            // optional tick (0..1), for pace
    spacing: 3
    Item {
      width: parent.width; height: 11
      Text { text: label; color: root.p.cream; font.family: root.p.mono; font.pixelSize: 10 }
      Text {
        anchors.right: parent.right
        text: isNaN(percent) ? "--" : (label === "pace" ? (percent > 0 ? "+" : "") : "") + Math.round(percent) + "%"
        color: label === "pace" && percent > 0 ? root.p.red : root.p.cream
        font.family: root.p.mono; font.pixelSize: 10
      }
    }
    Rectangle {
      width: parent.width; height: 3; color: root.p.rule
      Rectangle {
        width: isNaN(percent) ? 0 : parent.width * Math.max(0, Math.min(1, (label === "pace" ? root.weekGone * 100 : percent) / 100))
        height: parent.height
        color: barColor
      }
      Rectangle {
        visible: marker >= 0
        x: parent.width * Math.max(0, Math.min(1, marker)) - 1
        y: -2; width: 2; height: 7; color: root.p.cream
      }
    }
    Text { text: sub; color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8 }
  }

  Column {
    anchors.fill: parent
    spacing: 6
    Item {
      width: parent.width; height: 12
      Text { text: "claude"; color: root.p.cream; font.family: root.p.mono; font.pixelSize: 10 }
      Text {
        anchors.right: parent.right
        text: root.u ? root.ago(root.p.svc.usageAt) + (root.u.limitsStale ? " \u00b7 stale" : "") : "\u2026"
        color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8
      }
    }
    Text {
      visible: root.p.svc.usageNote !== ""
      width: parent.width
      wrapMode: Text.WordWrap
      text: root.p.svc.usageNote
      color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 9
    }
    Row {
      visible: root.p.svc.usageNote === ""
      width: parent.width
      spacing: 14
      Meter {
        width: (parent.width - 14) / 2
        label: "5h"; percent: root.five ? Number(root.five.percent) : NaN
        sub: root.five ? root.untilText(root.five.resetsAt) : ""
      }
      Meter {
        width: (parent.width - 14) / 2
        label: "wk"; percent: root.week ? Number(root.week.percent) : NaN
        barColor: root.p.cream
        sub: root.week ? root.untilText(root.week.resetsAt) : ""
      }
    }
    Meter {
      visible: root.p.svc.usageNote === ""
      width: (parent.width - 14) / 2
      label: "pace"; percent: root.pace
      barColor: root.p.creamDim
      marker: root.week ? Number(root.week.percent) / 100 : -1
      sub: isNaN(root.pace) ? "" : (root.pace <= 0 ? "under pace" : "over pace") + " \u00b7 computed"
    }
  }
}
