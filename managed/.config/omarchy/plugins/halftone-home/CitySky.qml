import QtQuick
import "Weather.js" as Weather

// The City page's top: a rainy halftone skyline (assets/city-sky.png, drawn by
// rice/art/city.py), a big clock with the date in a bordered box, and the
// weather as a tag ("74° CLEAR") from the weather cache Data.qml keeps.
// The rain is one transparent tile, two copies stacked, stepped down a fixed
// distance per frame: moving an image, nothing re-drawn. Like the koi it runs
// at 6 fps for 45 s, then 2 fps, and rests (stopped) after 3 min untouched; a
// tap wakes it. Off screen it stops.
Item {
  id: root
  required property var p
  property bool live: false
  clip: true
  // Off: two moving full-size mipmapped images faulted the A11 GPU over and
  // over (kernel "GPU MMU fault", resets) from 14:00 to 14:03 on 2026-12-16,
  // the rain's 3 minutes. Kept off until a safe way is tested.
  readonly property bool rainOn: false

  property string mode: "active"
  property real idle: 0
  function wake() { idle = 0; mode = "active" }
  onLiveChanged: if (live) wake()

  Image {
    anchors.fill: parent
    source: "assets/city-sky.png"
    sourceSize: Qt.size(658, 450)
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
  }

  // rain
  Item {
    id: rain
    visible: root.rainOn
    width: parent.width; height: parent.height
    property real step: 0
    y: step - height
    Repeater {
      model: 2
      Image {
        required property int index
        y: index * rain.height
        width: rain.width; height: rain.height
        source: "assets/city-rain.png"
        sourceSize: Qt.size(658, 450)
        mipmap: true                       // keeps it out of the shared atlas (the A11 overlap bug)
      }
    }
  }
  Timer {
    interval: root.mode === "active" ? 167 : 500          // 6 fps, then 2
    repeat: true
    running: root.rainOn && root.live && root.mode !== "resting"
    onTriggered: {
      root.idle += interval / 1000
      if (root.mode === "active" && root.idle > 45) root.mode = "calm"
      else if (root.mode === "calm" && root.idle > 180) root.mode = "resting"
      // the same fall speed in either mode: ~60 pt/s
      rain.step = (rain.step + (root.mode === "active" ? 10 : 30)) % rain.height
    }
  }
  TapHandler { onTapped: root.wake() }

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
