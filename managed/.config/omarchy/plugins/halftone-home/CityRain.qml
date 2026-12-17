import QtQuick

// Falling rain over the City skyline, without images: the earlier rain, two
// full-size mipmapped RGBA images moved every frame, faulted the A11 GPU over
// and over. This is ~40 thin plain Rectangles (vertex geometry, no textures,
// nothing in the shared atlas), laid out once in a tile that repeats top to
// bottom; each frame only the tile's y changes (a transform, nothing re-drawn
// or re-uploaded). It falls at 4 fps for 45 s when the page comes on screen
// or the sky is tapped, then rests (the rain drawn into the art stays). Each
// frame redraws the whole screen: ~1.9% CPU per fps measured on the phone, so
// any rate that reads as rain is over the 2% idle budget if it runs on.
Item {
  id: root
  required property var p
  property bool live: false
  clip: true

  // streaks as [x, y, length, bright]: fixed, so the pattern is the same
  // every time (a seeded pseudo-random layout, computed once)
  readonly property var streaks: {
    var out = [], seed = 7
    function rnd() { seed = (seed * 16807) % 2147483647; return seed / 2147483647 }
    for (var i = 0; i < 40; i++) out.push([rnd() * (width + 20), rnd() * height, 7 + rnd() * 9, rnd() < 0.3])
    return out
  }

  property string mode: "active"
  property real idle: 0
  property var note: null
  function wake() { idle = 0; mode = "active" }
  onModeChanged: if (note) note("rain " + mode)
  onLiveChanged: if (live) wake()

  Item {
    id: tile
    width: root.width; height: root.height * 2
    property real step: 0
    y: step - root.height
    Repeater {
      model: 2
      Item {
        id: copy
        required property int index
        y: index * root.height
        width: root.width; height: root.height
        Repeater {
          model: root.streaks
          Rectangle {
            required property var modelData
            x: modelData[0]; y: modelData[1]
            width: 1; height: modelData[2]
            rotation: 16
            antialiasing: false
            color: modelData[3] ? root.p.cream : root.p.creamDim
            opacity: 0.6
          }
        }
      }
    }
  }

  Timer {
    interval: 250                                          // 4 fps
    repeat: true
    running: root.live && root.mode !== "resting"
    onTriggered: {
      root.idle += interval / 1000
      if (root.idle > 45) root.mode = "resting"
      tile.step = (tile.step + 14) % root.height             // ~56 pt/s
    }
  }
  TapHandler { onTapped: root.wake() }
}
