import QtQuick
import "Weather.js" as Weather

// Date + weather for the place in ~/.config/halftone/weather.json (Open-Meteo).
Box {
  id: root

  readonly property var w: p.svc.weather
  readonly property var cur: w && w.current ? w.current : null
  readonly property var daily: w && w.daily ? w.daily : null
  readonly property var days: ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
  readonly property var months: ["january", "february", "march", "april", "may", "june", "july",
                                 "august", "september", "october", "november", "december"]

  function sky(code, day) { return Weather.sky(code, day) }
  function hhmm(iso) { return iso ? String(iso).slice(11, 16) : "--:--" }
  function deg(v) { return v === undefined || v === null ? "--" : Math.round(v) + "°" }

  Column {
    anchors.fill: parent
    spacing: 5

    // 16  wednesday          december
    Item {
      width: parent.width; height: 18
      Text {
        id: dayNum
        text: root.p.svc.now.getDate()
        color: root.p.cream; font.family: root.p.mono; font.pixelSize: 16
      }
      Text {
        anchors.left: dayNum.right; anchors.leftMargin: 6; anchors.baseline: dayNum.baseline
        text: root.days[root.p.svc.now.getDay()]
        color: root.p.red; font.family: root.p.mono; font.pixelSize: 9
      }
      Text {
        anchors.right: parent.right; anchors.baseline: dayNum.baseline
        text: root.months[root.p.svc.now.getMonth()]
        color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 9
      }
    }
    Rectangle { width: parent.width; height: 1; color: root.p.rule }

    // icon  62°        light rain
    Item {
      width: parent.width; height: 30
      Text {
        id: icon
        anchors.verticalCenter: parent.verticalCenter
        text: root.cur ? root.sky(root.cur.weather_code, root.cur.is_day)[0] : "\ue312"
        color: root.p.cream; font.family: root.p.mono; font.pixelSize: 20
      }
      Text {
        id: temp
        anchors.left: icon.right; anchors.leftMargin: 6; anchors.verticalCenter: parent.verticalCenter
        text: root.cur ? root.deg(root.cur.temperature_2m) : "--°"
        color: root.p.cream; font.family: root.p.mono; font.pixelSize: 22
      }
      Column {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        Text {
          anchors.right: parent.right
          width: Math.min(implicitWidth, root.width - temp.x - temp.width - 22)
          elide: Text.ElideRight
          text: root.cur ? root.sky(root.cur.weather_code, root.cur.is_day)[1] : "no data"
          color: root.p.cream; font.family: root.p.mono; font.pixelSize: 9
        }
        Text {
          anchors.right: parent.right
          text: root.daily ? "\u2191" + root.deg(root.daily.temperature_2m_max[0]) + " \u2193" + root.deg(root.daily.temperature_2m_min[0]) : ""
          color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8
        }
      }
    }
    Text {
      text: (root.cur ? "feels " + root.deg(root.cur.apparent_temperature) : "feels --") + " \u00b7 " + root.p.svc.place
      color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 9
    }
    Rectangle { width: parent.width; height: 1; color: root.p.rule }

    // tomorrow, the day after, sunrise/sunset
    Row {
      width: parent.width
      spacing: 0
      Repeater {
        model: 2
        Column {
          required property int index
          width: (parent.width - sun.width) / 2
          spacing: 1
          readonly property int di: index + 1
          readonly property date when: new Date(root.p.svc.now.getTime() + di * 86400000)
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.days[parent.when.getDay()].slice(0, 3)
            color: root.p.creamDim; font.family: root.p.mono; font.pixelSize: 8
          }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.daily ? root.sky(root.daily.weather_code[parent.di], true)[0] : "\ue312"
            color: root.p.cream; font.family: root.p.mono; font.pixelSize: 12
          }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.daily ? root.deg(root.daily.temperature_2m_max[parent.di]) + " " + root.deg(root.daily.temperature_2m_min[parent.di]) : "-- --"
            color: root.p.cream; font.family: root.p.mono; font.pixelSize: 8
          }
        }
      }
      Column {
        id: sun
        width: 52
        spacing: 3
        anchors.verticalCenter: parent.verticalCenter
        Text { text: "\ue34c " + root.hhmm(root.daily ? root.daily.sunrise[0] : ""); color: root.p.cream; font.family: root.p.mono; font.pixelSize: 9 }
        Text { text: "\ue34d " + root.hhmm(root.daily ? root.daily.sunset[0] : ""); color: root.p.cream; font.family: root.p.mono; font.pixelSize: 9 }
      }
    }
    Rectangle { width: parent.width; height: 1; color: root.p.rule }

    // wind · humidity · chance of rain today
    Repeater {
      model: [
        ["wind", root.cur && root.cur.wind_speed_10m !== undefined ? Math.round(root.cur.wind_speed_10m) + " mph" : "--"],
        ["humidity", root.cur && root.cur.relative_humidity_2m !== undefined ? root.cur.relative_humidity_2m + "%" : "--"],
        ["rain", root.daily && root.daily.precipitation_probability_max ? root.daily.precipitation_probability_max[0] + "%" : "--"]
      ]
      Row {
        required property var modelData
        width: parent.width
        Text { width: parent.width - val.width; text: modelData[0]; color: root.p.redDim; font.family: root.p.mono; font.pixelSize: 9 }
        Text { id: val; text: modelData[1]; color: root.p.cream; font.family: root.p.mono; font.pixelSize: 9 }
      }
    }
  }
}
