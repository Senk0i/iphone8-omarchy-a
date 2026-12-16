import QtQuick
import qs.Ui

// Today finds a card's Panel.qml next to the plugin's bar widget, so a bar
// widget has to exist. It draws nothing: this plugin lives on Today only.
BarWidget {
  id: root
  moduleName: "halftone.home"
  implicitWidth: 0
  implicitHeight: 0
  visible: false
}
