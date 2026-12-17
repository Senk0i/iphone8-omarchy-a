import QtQuick
import "Weather.js" as Weather

// The City page's top: a rainy halftone skyline (assets/city-sky.png, drawn by
// rice/art/city.py, the rain drawn in), a big clock with the date in a
// bordered box, and the weather as a tag ("74° CLEAR") from the weather cache
// Data.qml keeps. Over the drawn-in rain, a light falling layer (CityRain.qml:
// plain shapes, no images; the first, image-based rain faulted the A11 GPU).
Item {
  id: root
  required property var p
  property bool live: false
  clip: true

  Image {
    anchors.fill: parent
    source: "assets/city-sky.png"
    sourceSize: Qt.size(658, 450)
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
  }

  CityRain { anchors.fill: parent; p: root.p; live: root.live; note: root.p.note }

  // the clock
  Rectangle {
    x: 10; y: 12
    width: clockCol.width + 20; height: clockCol.height + 12
    color: root.p.ink
    border.color: root.p.cream; border.width: 2
    Column {
      id: clockCol
      anchors.centerIn: parent
      spacing: -2
      Text {
        text: Qt.formatTime(root.p.svc.now, "hh:mm")
        color: root.p.cream; font.family: root.p.mono; font.pixelSize: 34; font.bold: true
      }
      Text {
        text: Qt.formatDate(root.p.svc.now, "ddd d MMM").toUpperCase().split("").join(" ").replace(/   /g, "  ")
        color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 9
      }
    }
  }

  // the weather tag
  readonly property var cur: p.svc.weather ? p.svc.weather.current : null
  Rectangle {
    visible: !!root.cur
    anchors.right: parent.right; anchors.bottom: parent.bottom
    anchors.margins: 10
    width: tag.width + 16; height: 22
    color: root.p.ink
    border.color: root.p.cream; border.width: 1
    Row {
      id: tag
      anchors.centerIn: parent
      spacing: 6
      Text {
        text: root.cur ? Math.round(root.cur.temperature_2m) + "\u00b0" : ""
        color: root.p.red; font.family: root.p.mono; font.pixelSize: 11; font.bold: true
      }
      Text {
        text: root.cur ? Weather.sky(root.cur.weather_code, root.cur.is_day)[1].toUpperCase() : ""
        color: root.p.cream; font.family: root.p.mono; font.pixelSize: 10; font.letterSpacing: 1.5
      }
    }
  }
}
