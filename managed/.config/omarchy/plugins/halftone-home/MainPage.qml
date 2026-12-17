import QtQuick
import QtQuick.Layouts

// The Main page: date + weather | system · koi pond · claude usage · tiles · prompt.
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
      Layout.preferredHeight: 126
      running: page.live
    }
    // what's new in Claude Code | usage, as in the reference
    RowLayout {
      Layout.fillWidth: true
      Layout.preferredHeight: 119
      spacing: 7
      NewsBox { p: page.p; live: page.live; Layout.preferredWidth: 112; Layout.fillHeight: true }
      UsageBox { p: page.p; Layout.fillWidth: true; Layout.fillHeight: true }
    }
    Tiles { p: page.p; Layout.alignment: Qt.AlignHCenter }
    PromptBar { p: page.p; Layout.fillWidth: true }
  }
}
