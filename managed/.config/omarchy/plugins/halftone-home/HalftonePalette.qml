import QtQuick

// The halftone palette, for the plugin's windows outside the Today card (the
// control center's net panel). Keep in step with Pager.qml's colours.
QtObject {
  readonly property color ink: "#161513"
  readonly property color panel: "#211f1c"
  readonly property color cream: "#e6dcc4"
  readonly property color creamDim: "#8c8474"
  readonly property color rule: "#3a3631"
  readonly property color red: "#c4473a"
  readonly property color redDim: "#a5554a"
  readonly property color green: "#8ea36b"
  readonly property color selection: "#3a2723"
  readonly property string mono: "JetBrainsMono Nerd Font"
  // heavy titles (the Hacker News band, the City clock): a black-weight sans
  readonly property string display: "Adwaita Sans"
  // box rules: a little heavier than a hairline, with soft corners
  readonly property real ruleWidth: 1.5
  readonly property real corner: 4
  function note(msg) { console.log("halftone[cc]: " + msg) }
}
