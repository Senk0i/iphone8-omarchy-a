import QtQuick

// The card: three full-height pages, paged vertically (left/right belongs to
// the home screen's own pages). Today caps a card at its viewport's height,
// so asking for more than that makes the card exactly one screen tall and
// leaves Today's own Flickable nothing to scroll: the vertical drag is ours.
//
// Paging is a paper fold, done with plain QML transforms (no shaders: there
// is no shader compiler on the phone). Swiping up lifts the page away about
// its top edge, revealing the next one; swiping down lays the previous page
// back down over this one. One page per swipe, whatever the flick speed.
Item {
  id: pager
  implicitWidth: 340
  implicitHeight: 100000

  // Palette (themes/halftone/colors.toml) and type.
  readonly property color ink: "#161513"
  readonly property color panel: "#211f1c"
  readonly property color cream: "#e6dcc4"
  readonly property color creamDim: "#8c8474"
  readonly property color rule: "#3a3631"
  readonly property color red: "#c4473a"
  readonly property color redDim: "#a5554a"
  readonly property color selection: "#3a2723"
  readonly property string mono: "JetBrainsMono Nerd Font"

  // Tags every log line, so a log (and rice/perf.sh) can tell which build of
  // the card the running shell actually loaded.
  readonly property string build: "main-3"
  function note(msg) { console.log("halftone[" + build + "]: " + msg) }

  readonly property alias svc: dataService
  Data { id: dataService; live: pager.live }

  // Whether the card is actually on screen: Today is a page of a horizontal
  // ListView, so its delegates stay alive (and "visible") while another page
  // shows. Animations and refreshes run only while `live` is true.
  property bool live: false
  Timer {
    interval: 1000; running: true; repeat: true; triggeredOnStart: true
    onTriggered: {
      var w = pager.Window.window
      if (!w || !w.visible || pager.width <= 0) { pager.live = false; return }
      var p = pager.mapToItem(null, 0, 0)
      pager.live = p.x > -pager.width / 2 && p.x < w.width - pager.width / 2
    }
  }
  onLiveChanged: note("live=" + live + " page=" + current + " size=" + width + "x" + height)
  Component.onCompleted: note("loaded")

  // ---------------------------------------------------------------- paging
  readonly property int count: 3
  property int current: 0
  property int dir: 0              // +1 towards the next page, -1 the previous
  property real fold: 0            // 0 flat .. 1 turned
  readonly property int target: current + dir

  function settle(commit) {
    settleAnim.to = commit ? 1 : 0
    settleAnim.restart()
  }
  NumberAnimation {
    id: settleAnim
    target: pager; property: "fold"
    duration: 220; easing.type: Easing.OutCubic
    onFinished: {
      var turned = pager.fold >= 1
      if (turned) pager.current = pager.target
      pager.dir = 0
      pager.fold = 0
      pager.note("turn " + (turned ? "done" : "cancelled") + " page=" + pager.current)
    }
  }

  DragHandler {
    id: drag
    target: null
    xAxis.enabled: false             // horizontal swipes stay the home screen's
    grabPermissions: PointerHandler.CanTakeOverFromItems | PointerHandler.CanTakeOverFromHandlersOfDifferentType
    onActiveChanged: {
      if (active) { settleAnim.stop(); return }
      if (pager.dir === 0) return
      var v = -centroid.velocity.y * pager.dir         // px/s towards the turn
      pager.settle(pager.fold > 0.3 || v > 600)
    }
    onTranslationChanged: {
      if (!active) return
      var dy = translation.y
      if (pager.dir === 0 && Math.abs(dy) > 4) {
        var d = dy < 0 ? 1 : -1
        if (pager.current + d >= 0 && pager.current + d < pager.count) pager.dir = d
      }
      if (pager.dir !== 0)
        pager.fold = Math.max(0, Math.min(1, -dy * pager.dir / (pager.height * 0.7)))
    }
  }

  // Pages: loaded when current or one away, so a turn never waits on a build.
  Repeater {
    id: pages
    model: [mainPage, comicPage, cityPage]
    delegate: Item {
      id: slot
      required property var modelData
      required property int index
      width: pager.width
      height: pager.height
      readonly property bool isCurrent: index === pager.current
      readonly property bool isTarget: pager.dir !== 0 && index === pager.target
      // Forward: the current page lifts away, above the next.
      // Backward: the previous page comes down, above the current.
      readonly property bool folding: (pager.dir > 0 && isCurrent) || (pager.dir < 0 && isTarget)
      readonly property real angle: !folding ? 0
                                    : pager.dir > 0 ? -88 * pager.fold
                                    : -88 * (1 - pager.fold)
      visible: isCurrent || isTarget
      z: folding ? 2 : 1

      // Solid paper behind every page, so a turning sheet never shows the
      // page beneath it through its gaps.
      Rectangle { anchors.fill: parent; color: pager.ink }
      Loader {
        anchors.fill: parent
        active: Math.abs(slot.index - pager.current) <= 1
        sourceComponent: slot.modelData
        onLoaded: item.live = Qt.binding(function() { return pager.live && slot.isCurrent && pager.dir === 0 })
      }
      // The page underneath darkens while the sheet above it is lifted.
      Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: slot.folding ? 0 : (pager.dir > 0 ? 0.55 * (1 - pager.fold) : pager.dir < 0 ? 0.55 * pager.fold : 0)
        visible: opacity > 0.01
      }
      // The turning sheet catches less light the further it turns.
      Rectangle {
        anchors.fill: parent
        visible: slot.folding
        gradient: Gradient {
          GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0) }
          GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.6 * Math.abs(slot.angle) / 88) }
        }
      }
      transform: Rotation {
        origin.x: slot.width / 2; origin.y: 0
        axis { x: 1; y: 0; z: 0 }
        angle: slot.angle
      }
    }
  }

  // Page dots, right edge.
  Column {
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    spacing: 6
    z: 3
    Repeater {
      model: pager.count
      Rectangle {
        required property int index
        width: 4; height: index === pager.current ? 14 : 4
        color: index === pager.current ? pager.red : pager.creamDim
        Behavior on height { NumberAnimation { duration: 160 } }
      }
    }
  }

  Component { id: mainPage; MainPage { p: pager } }
  Component { id: comicPage; Placeholder { title: "COMIC"; note: "next: comic page" } }
  Component { id: cityPage; Placeholder { title: "CITY"; note: "after that: city page" } }

  component Placeholder: Rectangle {
    property bool live: false
    property string title
    property string note
    color: pager.ink
    border.color: pager.cream
    border.width: 1
    anchors.rightMargin: 10
    Column {
      anchors.centerIn: parent
      spacing: 8
      Text { anchors.horizontalCenter: parent.horizontalCenter; text: title; color: pager.cream; font.family: pager.mono; font.pixelSize: 28; font.bold: true }
      Text { anchors.horizontalCenter: parent.horizontalCenter; text: note; color: pager.red; font.family: pager.mono; font.pixelSize: 11 }
    }
  }
}
