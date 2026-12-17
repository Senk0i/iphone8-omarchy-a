import QtQuick

// The weather moving over the City skyline, from the local forecast
// (Weather.condition): rain or snow by intensity (a light rain sprinkles, a
// heavy one pours), wind as drifting streaks (a few when breezy, many and fast
// when gusty), rain leaning the way the wind blows, and lightning flashes in a
// thunderstorm. A clear, calm sky doesn't move at all.
//
// No images: the first rain, two full-size mipmapped RGBA images moved every
// frame, faulted the A11 GPU over and over. These are thin plain Rectangles
// (vertex geometry, no textures), laid out once in tiles that repeat; each
// frame only a tile's x or y changes. It moves at 4 fps for 45 s when the page
// comes on screen or the sky is tapped, then rests, frozen mid-fall, so the
// sky still shows the weather. Each frame redraws the whole screen: ~1.9% CPU
// per fps measured on the phone, so it can't run on within the 2% budget.
Item {
  id: root
  required property var p
  property bool live: false
  property var cond: ({ precip: "", level: 0, wind: 0, dir: 1, thunder: false })
  property var note: null
  clip: true

  readonly property int level: cond.precip ? cond.level : 0
  readonly property bool snow: cond.precip === "snow"
  readonly property bool moves: level > 0 || cond.wind > 0 || cond.thunder

  // a seeded layout, so a condition always looks the same
  function scatter(n, seed, f) {
    var out = []
    function rnd() { seed = (seed * 16807) % 2147483647; return seed / 2147483647 }
    for (var i = 0; i < n; i++) out.push(f(rnd))
    return out
  }
  // rain/snow: [x, y, length, bright]
  readonly property var drops: {
    var n = snow ? [0, 18, 32, 50][level] : [0, 18, 32, 52][level]
    var len = [0, 7, 10, 14][level]
    return scatter(n, 7, function(r) { return [r() * (width + 40) - 20, r() * height, len + r() * len * 0.7, r() < 0.3] })
  }
  // wind: [x, y, length]
  readonly property var gusts: {
    var n = [0, 3, 7, 12][cond.wind]
    return scatter(n, 11, function(r) { return [r() * width, 8 + r() * (height - 16), 12 + r() * (10 + 10 * cond.wind)] })
  }
  // rain leans with the wind
  readonly property real lean: snow ? 0 : -cond.dir * (6 + 7 * cond.wind)
  readonly property real fall: snow ? [0, 3, 4, 6][level] : [0, 8, 14, 22][level]   // pt per frame
  readonly property real blow: [0, 9, 16, 28][cond.wind] * cond.dir

  property string mode: "active"
  property real idle: 0
  function wake() { idle = 0; nextFlash = 4; mode = "active" }
  onModeChanged: {
    if (note) note("weather " + mode)
    if (mode === "resting") flash.opacity = 0
  }
  onLiveChanged: if (live) wake()

  // rain or snow, repeating top to bottom
  Item {
    id: rainTile
    width: root.width; height: root.height * 2
    property real step: 0
    y: step - root.height
    Repeater {
      model: root.level > 0 ? 2 : 0
      Item {
        required property int index
        y: index * root.height
        width: root.width; height: root.height
        Repeater {
          model: root.drops
          Rectangle {
            required property var modelData
            x: modelData[0]; y: modelData[1]
            // flakes get a dark rim so they read over the lit windows
            width: root.snow ? 3.5 : (root.level === 3 ? 1.5 : 1)
            height: root.snow ? 3.5 : modelData[2]
            radius: root.snow ? 1.75 : 0
            border.color: root.p.ink; border.width: root.snow ? 0.75 : 0
            rotation: root.lean
            antialiasing: false
            color: modelData[3] || root.snow ? root.p.cream : root.p.creamDim
            opacity: root.snow ? 1 : (root.level === 1 ? 0.8 : 0.6)
          }
        }
      }
    }
  }

  // wind, repeating side to side
  Item {
    id: windTile
    width: root.width * 2; height: root.height
    property real step: 0
    x: step - root.width
    Repeater {
      model: root.cond.wind > 0 ? 2 : 0
      Item {
        required property int index
        x: index * root.width
        width: root.width; height: root.height
        Repeater {
          model: root.gusts
          Rectangle {
            required property var modelData
            x: modelData[0]; y: modelData[1]
            width: modelData[2]; height: 1
            antialiasing: false
            color: root.p.cream
            opacity: 0.45
          }
        }
      }
    }
  }

  // lightning: the sky lights up for one frame now and then
  Rectangle {
    id: flash
    anchors.fill: parent
    color: root.p.cream
    opacity: 0
  }
  property real nextFlash: 4

  Timer {
    interval: 250                                          // 4 fps
    repeat: true
    running: root.live && root.moves && root.mode !== "resting"
    onTriggered: {
      root.idle += interval / 1000
      if (root.idle > 45) root.mode = "resting"
      if (root.level > 0) {
        rainTile.step = (rainTile.step + root.fall) % root.height
        if (root.snow) rainTile.x = Math.sin(root.idle * 1.3) * 3    // a little sway
      }
      if (root.cond.wind > 0) windTile.step = ((windTile.step + root.blow) % root.width + root.width) % root.width
      if (root.cond.thunder) {
        flash.opacity = 0
        if (root.idle >= root.nextFlash) { flash.opacity = 0.3; root.nextFlash = root.idle + 5 + (root.idle * 7) % 6 }
      }
    }
  }
  TapHandler { onTapped: root.wake() }
}
