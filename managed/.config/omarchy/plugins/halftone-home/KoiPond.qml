import QtQuick

// Pixel-art koi circling a lily pad. One Timer drives everything at 8 fps
// (no per-item animations), and it runs only while the card is on screen.
// Tap the water for a ripple; the nearest koi turns toward it.
Box {
  id: pond
  pad: 0

  property bool running: false
  readonly property int fps: 8
  property real t: 0                 // seconds of swimming
  readonly property real px: 2.5     // logical px per sprite pixel (5 physical)

  Image {
    anchors.fill: parent
    source: "assets/pond.png"
    fillMode: Image.PreserveAspectCrop
    sourceSize.width: 680
    asynchronous: true
  }

  // Lily pad, bobbing a pixel now and then.
  Image {
    id: lily
    source: "assets/lily.png"
    smooth: false
    width: 16 * pond.px; height: width
    x: pond.width * 0.62
    y: pond.height * 0.28 + (Math.floor(pond.t * 0.8) % 2)
  }

  // Ripples: a short list of rings, grown by the same tick.
  property var ripples: []           // [{x, y, age}]
  function ripple(x, y) {
    var r = ripples.slice(-2)
    r.push({ x: x, y: y, age: 0 })
    ripples = r
  }
  Repeater {
    model: pond.ripples
    Rectangle {
      required property var modelData
      readonly property real size: 6 + modelData.age * 7
      x: modelData.x - size / 2; y: modelData.y - size / 4
      width: size; height: size / 2
      radius: height / 2
      color: "transparent"
      border.color: pond.p.cream
      border.width: 1
      opacity: Math.max(0, 0.7 - modelData.age * 0.09)
    }
  }

  // Each koi swims a slow Lissajous loop; `lure` bends it toward a tap.
  component Koi: Image {
    id: fish
    property string kind: "a"
    property real phase: 0
    property real speed: 0.18
    property real lureX: -1
    property real lureY: -1
    property real lureLeft: 0         // seconds of attention left
    readonly property real cx: pond.width / 2
    readonly property real cy: pond.height / 2
    function at(tt) {
      var a = tt * speed + phase
      var x = cx + Math.sin(a) * (pond.width * 0.36) + Math.sin(a * 2.3) * 10
      var y = cy + Math.sin(a * 2 + 0.6) * (pond.height * 0.28)
      if (lureLeft > 0) {
        var k = Math.min(1, lureLeft / 3)
        x = x + (lureX - x) * 0.5 * k
        y = y + (lureY - y) * 0.5 * k
      }
      return [x, y]
    }
    readonly property var here: at(pond.t)
    readonly property var ahead: at(pond.t + 0.25)
    source: "assets/koi-" + kind + "-" + (Math.floor(pond.t * 6 + phase * 3) % 3) + ".png"
    smooth: false
    width: 24 * pond.px; height: 11 * pond.px
    x: here[0] - width / 2
    y: here[1] - height / 2
    rotation: Math.atan2(ahead[1] - here[1], ahead[0] - here[0]) * 180 / Math.PI
  }
  Koi { id: koiA; kind: "a"; phase: 0 }
  Koi { id: koiB; kind: "b"; phase: 2.6; speed: 0.15 }

  Timer {
    interval: 1000 / pond.fps
    repeat: true
    running: pond.running
    onTriggered: {
      pond.t += 1 / pond.fps
      for (var k of [koiA, koiB]) if (k.lureLeft > 0) k.lureLeft = Math.max(0, k.lureLeft - 1 / pond.fps)
      if (pond.ripples.length) {
        var r = []
        for (var i = 0; i < pond.ripples.length; i++) {
          var it = pond.ripples[i]
          if (it.age < 7) r.push({ x: it.x, y: it.y, age: it.age + 1 / pond.fps * 4 })
        }
        pond.ripples = r
      }
      // Now and then a koi breaks the surface.
      if (Math.random() < 0.02) {
        var f = Math.random() < 0.5 ? koiA : koiB
        pond.ripple(f.here[0], f.here[1])
      }
    }
  }

  TapHandler {
    onTapped: function(point) {
      var x = point.position.x, y = point.position.y
      pond.ripple(x, y)
      var a = koiA.here, b = koiB.here
      var near = Math.hypot(a[0] - x, a[1] - y) < Math.hypot(b[0] - x, b[1] - y) ? koiA : koiB
      near.lureX = x; near.lureY = y; near.lureLeft = 3
    }
  }
}
