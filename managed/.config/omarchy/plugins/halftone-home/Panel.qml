import QtQuick
import qs.Ui

// Hosted by the home screen's Today page: its pageContent is the card.
Panel {
  id: root
  readonly property Component pageContent: Component {
    Pager { host: root.host }
  }
  // the net panel in the control center's empty space (NetOverlay.qml)
  NetOverlay { host: root.host }
}
