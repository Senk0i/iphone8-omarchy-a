import QtQuick
import Quickshell.Io
import "Weather.js" as Weather

// The City page's top: a halftone skyline that follows the local weather
// (Weather.condition on the forecast Data.qml keeps): clear by day or night,
// cloudy, storm or fog art (assets/city-sky-*.png, drawn by rice/art/city.py),
// with rain, snow, wind and lightning moving over it (CityWeather.qml); a big
// clock with the date in a bordered box; the weather as a tag ("62° LIGHT RAIN").
// To preview a condition, write Open-Meteo-style fields to
// ~/.local/state/halftone/weather-test, e.g. {"weather_code":61,"wind_gusts_10m":35};
// delete the file to go back to the real weather.
Item {
  id: root
  required property var p
  property bool live: false
  // keep the clock and the tag where they were when the sky bleeds past the page
  property real padSide: 0
  property real padTop: 0
  clip: true

  property var test: null
  FileView {
    id: testFile
    path: root.p.svc.stateDir + "/weather-test"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: { try { root.test = JSON.parse(text()) } catch (e) { root.test = null } }
    onLoadFailed: root.test = null
  }
  readonly property var real: p.svc.weather ? p.svc.weather.current : null
  readonly property var cur: {
    if (!test) return real
    var c = {}, k
    if (real) for (k in real) c[k] = real[k]
    for (k in test) c[k] = test[k]
    return c
  }
  readonly property var cond: Weather.condition(cur)
  onCondChanged: if (p.note) p.note("sky " + cond.art + " precip=" + cond.precip + cond.level + " wind=" + cond.wind + (test ? " (test)" : ""))

  Image {
    anchors.fill: parent
    source: "assets/city-sky-" + root.cond.art + ".png"
    sourceSize: Qt.size(750, 540)
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
  }

  CityWeather { anchors.fill: parent; p: root.p; live: root.live; cond: root.cond; note: root.p.note }

  // the clock
  Rectangle {
    x: 10 + root.padSide; y: 12 + root.padTop
    width: clockCol.width + 16; height: clockCol.height + 10
    color: root.p.ink
    border.color: root.p.cream; border.width: 2; radius: root.p.corner
    Column {
      id: clockCol
      anchors.centerIn: parent
      spacing: -2
      Text {
        text: Qt.formatTime(root.p.svc.now, "hh:mm")
        color: root.p.cream; font.family: root.p.display; font.pixelSize: 27; font.weight: Font.Black
      }
      Text {
        text: Qt.formatDate(root.p.svc.now, "ddd d MMM").toUpperCase().split("").join(" ").replace(/   /g, "  ")
        color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8
      }
    }
  }

  // the weather tag
  Rectangle {
    visible: !!root.cur
    anchors.right: parent.right; anchors.bottom: parent.bottom
    anchors.margins: 10; anchors.rightMargin: 10 + root.padSide
    width: tag.width + 16; height: 22
    color: root.p.ink
    border.color: root.p.cream; border.width: root.p.ruleWidth; radius: 3
    Row {
      id: tag
      anchors.centerIn: parent
      spacing: 6
      Text {
        text: root.cur ? Math.round(root.cur.temperature_2m) + "\u00b0" : ""
        color: root.p.red; font.family: root.p.mono; font.pixelSize: 11; font.bold: true
      }
      Text {
        text: root.cond.label
        color: root.p.cream; font.family: root.p.mono; font.pixelSize: 10; font.letterSpacing: 1.5
      }
    }
  }
}
