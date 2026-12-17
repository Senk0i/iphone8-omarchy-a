import QtQuick

// Pixel-art koi circling a lily pad. Tap the water for a ripple: the nearer
// koi turns toward it.
//
// Cost: every frame redraws the whole home window (Qt Quick has no partial
// redraw), about 2% CPU per frame per second on this phone. So one Timer
// drives everything, and only while the card shows this page (`running`):
//   active  8 fps for 45 s after the page appears or a tap,
//   calm    2 fps, koi at half speed, until 3 minutes without a touch,
//   resting no frames at all: the koi sit still until the next tap.
// Sprite frames are separate Images shown in turn, never a changed `source`
// (which would decode and upload the image again).
//
// Every sprite sets `mipmap: true`. Not for the filtering (they are only ever
// scaled up, so it changes nothing there) but to keep each out of Qt's shared
// texture atlas. In the atlas, overlapping sprites are drawn in one draw call,
// and on this phone's GPU (Asahi, A11) the upper sprite's whole square then
// hides the one beneath, transparent corners included: a dark box around a
// koi crossing the lily pad. Separate textures mean separate draw calls,
// which blend correctly (tested on the phone, 2026-12-16).
Box {
  id: pond
  pad: 0

  property bool running: false
  readonly property real px: 2.5        // logical px per sprite pixel (5 physical)
  readonly property real minGap: 22 * px // centre to centre: side by side, never on top

  property string mode: "active"        // active | calm | resting
  readonly property int fps: mode === "active" ? 8 : 2
  property real t: 0                    // swim clock, seconds
  property real idle: 0                 // seconds since the page appeared or a tap

  function wake() { idle = 0; mode = "active" }
  onRunningChanged: if (running) wake()

  Image {
    anchors.fill: parent
    source: "assets/pond.png"
    fillMode: Image.PreserveAspectCrop
    sourceSize.width: 680
    asynchronous: true
  }

  // Lily pad, bobbing a pixel now and then. Drawn above the koi (z), so
  // they swim under it.
  Image {
    id: lily
    z: 2
    source: "assets/lily.png"
    smooth: false
    mipmap: true
    width: 16 * pond.px; height: width
    x: pond.width * 0.62
    y: pond.height * 0.30 + (Math.floor(pond.t * 0.8) % 2)
  }

  // Ripples: a short list of rings, grown by the same tick.
  property var ripples: []              // [{x, y, age}]
  function ripple(x, y) {
    var r = ripples.slice(-2)
    r.push({ x: x, y: y, age: 0 })
    ripples = r
  }
  Repeater {
    model: pond.ripples
    Rectangle {
      z: 1
      required property var modelData
      readonly property real size: 6 + modelData.age * 7
      x: modelData.x - size / 2; y: modelData.y - size / 4
      width: size; height: size / 2
      radius: height / 2
      color: "transparent"
      border.color: pond.p.cream
      border.width: pond.p.ruleWidth
      opacity: Math.max(0, 0.7 - modelData.age * 0.09)
    }
  }

  // A koi: three sprite frames, placed by the pond's tick.
  component Koi: Item {
    id: fish
    property string kind: "a"
    property int frame: 0
    width: 24 * pond.px; height: 11 * pond.px
    Repeater {
      model: 3
      Image {
        required property int index
        anchors.fill: parent
        source: "assets/koi-" + fish.kind + "-" + index + ".png"
        smooth: false
        mipmap: true
        visible: index === fish.frame
      }
    }
  }
  Koi { id: koiA; kind: "a" }
  Koi { id: koiB; kind: "b" }

  // Both koi swim the same closed loop a third of a lap apart, which keeps
  // them at least ~58 px apart (centre to centre) on their own, each with a
  // small sway of its own; a tap's lure can bring them closer, so minGap
  // pushes them apart if it must.
  readonly property var swims: [
    { phase: 0.0,   swayF: 0.37, swayX: 0,  swayY: 5 },
    { phase: 1.963, swayF: 0.29, swayX: 5,  swayY: 0 }
  ]
  readonly property real speed: 0.24
  property var lure: [null, null]       // per koi: {x, y, left} or null
  property real clockA: 0               // per-koi swim clocks (calm slows them)
  property real clockB: 0

  function loopAt(i, tt) {
    var s = swims[i], a = tt * speed + s.phase
    var x = width / 2 + Math.sin(a) * width * 0.36 + Math.sin(a * 3) * 10 + Math.sin(tt * s.swayF) * s.swayX
    var y = height / 2 + Math.sin(a * 2 + 0.6) * height * 0.30 + Math.sin(tt * s.swayF) * s.swayY
    var l = lure[i]
    if (l && l.left > 0) {
      var k = Math.min(1, l.left / 3)
      x += (l.x - x) * 0.5 * k
      y += (l.y - y) * 0.5 * k
    }
    return [x, y]
  }
  // Both koi at swim time tt, at least minGap apart, kept inside the pond.
  function bothAt(ta, tb) {
    var a = loopAt(0, ta), b = loopAt(1, tb)
    var dx = b[0] - a[0], dy = b[1] - a[1], d = Math.hypot(dx, dy)
    if (d < minGap) {
      if (d < 0.01) { dx = 1; dy = 0; d = 1 }
      var push = (minGap - d) / 2
      a = [a[0] - dx / d * push, a[1] - dy / d * push]
      b = [b[0] + dx / d * push, b[1] + dy / d * push]
    }
    function inside(p) {
      return [Math.max(koiA.width / 2, Math.min(width - koiA.width / 2, p[0])),
              Math.max(koiA.height, Math.min(height - koiA.height, p[1]))]
    }
    return [inside(a), inside(b)]
  }
  function place() {
    var now = bothAt(clockA, clockB), next = bothAt(clockA + 0.3, clockB + 0.3)
    var fish = [koiA, koiB]
    for (var i = 0; i < 2; i++) {
      var f = fish[i], h = now[i], n = next[i]
      f.x = h[0] - f.width / 2
      f.y = h[1] - f.height / 2
      if (Math.hypot(n[0] - h[0], n[1] - h[1]) > 0.5)
        f.rotation = Math.atan2(n[1] - h[1], n[0] - h[0]) * 180 / Math.PI
    }
  }
  // Logged once each time a koi swims in under the pad (for screenshots).
  property var under: [false, false]
  function checkUnder() {
    var fish = [koiA, koiB], u = under.slice(), changed = false
    for (var i = 0; i < 2; i++) {
      var f = fish[i]
      var hit = f.x < lily.x + lily.width * 0.8 && f.x + f.width > lily.x + lily.width * 0.2
             && f.y < lily.y + lily.height * 0.8 && f.y + f.height > lily.y + lily.height * 0.2
      if (hit !== u[i]) { u[i] = hit; changed = true; if (hit) p.note("koi " + "ab"[i] + " under the lily") }
    }
    if (changed) under = u
  }
  onWidthChanged: place()
  onHeightChanged: place()

  Timer {
    interval: 1000 / pond.fps
    repeat: true
    running: pond.running && pond.mode !== "resting"
    onTriggered: {
      var dt = 1 / pond.fps
      var pace = pond.mode === "active" ? 1 : 0.5
      pond.t += dt
      pond.clockA += dt * pace
      pond.clockB += dt * pace
      pond.idle += dt
      if (pond.mode === "active" && pond.idle > 45) pond.mode = "calm"
      else if (pond.mode === "calm" && pond.idle > 180) pond.mode = "resting"

      // A tail beat each tick.
      koiA.frame = (koiA.frame + 1) % 3
      koiB.frame = (koiB.frame + 1) % 3

      var l = pond.lure
      if ((l[0] && l[0].left > 0) || (l[1] && l[1].left > 0))
        pond.lure = l.map(function(it) { return it && it.left > 0 ? { x: it.x, y: it.y, left: Math.max(0, it.left - dt) } : null })

      if (pond.ripples.length) {
        var r = []
        for (var i = 0; i < pond.ripples.length; i++) {
          var it = pond.ripples[i]
          if (it.age < 7) r.push({ x: it.x, y: it.y, age: it.age + dt * 4 })
        }
        pond.ripples = r
      }
      // Now and then a koi breaks the surface.
      if (pond.mode === "active" && Math.random() < 0.02) {
        var f = Math.random() < 0.5 ? koiA : koiB
        pond.ripple(f.x + f.width / 2, f.y + f.height / 2)
      }
      pond.place()
      pond.checkUnder()
    }
  }

  TapHandler {
    onTapped: function(point) {
      var x = point.position.x, y = point.position.y
      pond.wake()
      pond.ripple(x, y)
      var da = Math.hypot(koiA.x + koiA.width / 2 - x, koiA.y + koiA.height / 2 - y)
      var db = Math.hypot(koiB.x + koiB.width / 2 - x, koiB.y + koiB.height / 2 - y)
      var l = pond.lure.slice()
      l[da < db ? 0 : 1] = { x: x, y: y, left: 3 }
      pond.lure = l
    }
  }
}
