import QtQuick
import QtQuick.Shapes
import Quickshell.Io

// Watchlist: the featured quote on top (big price, change, today's
// sparkline), the list below. Tap a row to feature it; the pick is kept in
// ~/.local/state/halftone/watch-featured across restarts. Quotes come from
// Yahoo once an hour (Data.qml / market.sh), shown with their own market time;
// values that could not be refreshed stay, tagged stale.
Box {
  id: root
  property bool live: false

  readonly property var stocks: p.svc.stocks
  readonly property var rows: {
    var out = [], syms = p.svc.symbols
    for (var i = 0; i < syms.length; i++) {
      var q = stocks && stocks.q ? stocks.q[syms[i]] : null
      out.push(q ? { sym: syms[i], price: q.price, change: q.prev ? (q.price - q.prev) / q.prev * 100 : 0,
                     spark: q.spark || [], time: q.time || 0 }
                 : { sym: syms[i], price: null, change: null, spark: [] })
    }
    return out
  }

  // the featured symbol, remembered on disk
  property string featured: ""
  FileView {
    id: pick
    path: root.p.svc.stateDir + "/watch-featured"
    printErrors: false
    onLoaded: { var s = text().trim(); if (s) root.featured = s }
  }
  function choose(sym) {
    featured = sym
    pick.setText(sym + "\n")
    if (p.note) p.note("watchlist featured " + sym)
  }
  readonly property var feat: {
    for (var i = 0; i < rows.length; i++) if (rows[i].sym === featured) return rows[i]
    return rows.length ? rows[0] : null
  }

  function price(v) { return v === null || v === undefined ? "--" : v.toFixed(2) }
  function pct(v) { return v === null || v === undefined ? "--" : (v >= 0 ? "+" : "") + v.toFixed(2) + "%" }
  function tone(v) { return v === null || v === undefined ? root.p.creamDim : v < 0 ? root.p.red : root.p.green }

  Column {
    anchors.fill: parent
    spacing: 0

    // featured
    Item {
      width: parent.width; height: 24
      Text {
        anchors.left: parent.left; anchors.baseline: big.baseline
        text: root.feat ? root.feat.sym : "--"
        color: root.p.red; font.family: root.p.mono; font.pixelSize: 16; font.bold: true
      }
      Text {
        id: big
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        text: root.feat ? root.price(root.feat.price) : "--"
        color: root.p.cream; font.family: root.p.mono; font.pixelSize: 20; font.bold: true
      }
    }
    Item {
      width: parent.width; height: 13
      Text {
        anchors.left: parent.left
        text: root.feat ? root.pct(root.feat.change) + " \u00b7 1d" : ""
        color: root.feat ? root.tone(root.feat.change) : root.p.creamDim
        font.family: root.p.mono; font.pixelSize: 9
      }
      Text {
        anchors.right: parent.right
        // the quote's own market time, as Yahoo stamps it
        text: root.feat && root.feat.time ? "as of " + Qt.formatTime(new Date(root.feat.time), "hh:mm") : ""
        color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8
      }
    }
    Item { width: 1; height: 3 }
    // today's sparkline, scaled to its own range
    Item {
      id: chart
      width: parent.width
      height: Math.max(24, parent.height - 24 - 13 - 3 - 4 - rowsCol.height - 12)
      readonly property var pts: root.feat ? root.feat.spark : []
      readonly property real lo: pts.length ? Math.min.apply(null, pts) : 0
      readonly property real hi: pts.length ? Math.max.apply(null, pts) : 1
      function yOf(v) { return height - 2 - (v - lo) / Math.max(1e-9, hi - lo) * (height - 4) }
      Shape {
        anchors.fill: parent
        visible: chart.pts.length > 1
        ShapePath {
          strokeColor: root.feat ? root.tone(root.feat.change) : root.p.cream
          strokeWidth: 1.2
          fillColor: "transparent"
          joinStyle: ShapePath.RoundJoin
          PathPolyline {
            path: {
              var out = [], n = chart.pts.length
              for (var i = 0; i < n; i++) out.push(Qt.point(i / (n - 1) * chart.width, chart.yOf(chart.pts[i])))
              return out
            }
          }
        }
      }
      Text {
        visible: chart.pts.length < 2
        anchors.centerIn: parent
        text: root.stocks ? "no intraday data" : "waiting for quotes\u2026"
        color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8
      }
    }
    Item { width: 1; height: 4 }

    // the list: big rows, tap one to feature it
    Column {
      id: rowsCol
      width: parent.width
      Rectangle { width: parent.width; height: 1; color: root.p.rule }
      Repeater {
        model: root.rows
        Rectangle {
          required property var modelData
          width: rowsCol.width; height: 22
          color: modelData.sym === (root.feat ? root.feat.sym : "") ? root.p.selection
               : tap.pressed ? root.p.panel : "transparent"
          Text {
            anchors.left: parent.left; anchors.leftMargin: 4; anchors.verticalCenter: parent.verticalCenter
            text: modelData.sym
            color: root.p.cream; font.family: root.p.mono; font.pixelSize: 11; font.bold: modelData.sym === root.featured
          }
          Text {
            anchors.right: chg.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
            text: root.price(modelData.price)
            color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 10
          }
          Text {
            id: chg
            anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter
            width: 52; horizontalAlignment: Text.AlignRight
            text: root.pct(modelData.change)
            color: root.tone(modelData.change); font.family: root.p.mono; font.pixelSize: 10
          }
          Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: root.p.rule }
          TapHandler { id: tap; onTapped: root.choose(modelData.sym) }
        }
      }
    }
    Item {
      width: parent.width; height: 12
      Text {
        anchors.left: parent.left; anchors.bottom: parent.bottom
        text: "WATCHLIST"
        color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 7; font.letterSpacing: 2
      }
      Text {
        visible: !!(root.stocks && root.stocks.stale)
        anchors.right: parent.right; anchors.bottom: parent.bottom
        text: root.stocks ? "stale \u00b7 from " + Qt.formatTime(new Date(root.stocks.at), "hh:mm") : ""
        color: root.p.red; font.family: root.p.mono; font.pixelSize: 7
      }
    }
  }
}
