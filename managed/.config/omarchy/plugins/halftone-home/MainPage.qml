import QtQuick
import QtQuick.Layouts

// Page 1: date + weather | system · koi pond · claude usage · tiles · prompt.
Item {
  id: page
  required property var p
  property bool live: false

  ColumnLayout {
    anchors.fill: parent
    anchors.rightMargin: page.p.strip ? 0 : 10   // room for the page dots (on the right only in the vertical card)
    spacing: 7

    RowLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.minimumHeight: 156
      spacing: 7
      WeatherBox { p: page.p; Layout.fillHeight: true; Layout.preferredWidth: 150 }
      SysBox { p: page.p; Layout.fillHeight: true; Layout.fillWidth: true }
    }
    KoiPond {
      p: page.p
      Layout.fillWidth: true
      Layout.fillHeight: false
      Layout.preferredHeight: 165
      running: page.live
    }
    UsageBox { p: page.p; Layout.fillWidth: true; Layout.preferredHeight: 104 }
    Tiles { p: page.p; Layout.alignment: Qt.AlignHCenter }
    PromptBar { p: page.p; Layout.fillWidth: true }
  }
}
