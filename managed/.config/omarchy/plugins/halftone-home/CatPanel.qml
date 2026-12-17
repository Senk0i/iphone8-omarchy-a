import QtQuick
import QtQuick.Shapes

// A cat on a rooftop ledge under the stars (assets/comic-cat.png, from
// rice/art/comic.py), with the big four-point twinkles drawn here so they
// can twinkle. Each frame redraws the whole home window (~2% CPU per frame
// per second on this phone), so, as with the koi:
//   active  2 fps for 45 s after the page appears or a tap,
//   calm    one twinkle every 2 s until 3 minutes without a touch,
//   resting no frames until the next tap; nothing at all off screen.
// The twinkles are vector shapes, not small images: overlapping images can
// share a draw call, which this phone's GPU gets wrong (see KoiPond.qml).
Item {
  id: root
  property var p
  property bool running: false

  property string mode: "active"
  property real idle: 0
  function wake() { idle = 0; mode = "active" }
  onRunningChanged: if (running) wake()

  Image {
    anchors.fill: parent
    anchors.margins: root.p ? root.p.ruleWidth : 1.5
    source: "assets/comic-cat.png"
    sourceSize: Qt.size(224, 380)
    fillMode: Image.PreserveAspectCrop
    verticalAlignment: Image.AlignBottom
    asynchronous: true
  }

  // [x, y, half-length] in logical points: CAT_SPARKLES in rice/art/comic.py
  // (three large, five medium; the many small dot stars are in the image)
  readonly property var spots: [[30, 26, 8], [80, 50, 7], [56, 66, 6.5],
                                [88, 14, 4], [14, 62, 4], [96, 86, 3.5], [12, 104, 3.5], [100, 116, 3]]
  property var level: [1, 0.55, 1, 0.3, 1, 0.55, 0.3, 1]   // brightness of each, 0..1

  Repeater {
    model: root.spots
    Shape {
      id: star
      required property var modelData
      required property int index
      // The outline never changes (a changed path is re-triangulated on the
      // CPU): a twinkle only changes scale and opacity, which are free.
      readonly property real s: modelData[2] * 1.35     // longer rays, thin as hairlines
      scale: 0.75 + 0.35 * root.level[index]
      readonly property real c: s + 1                 // the centre, in the shape's own box
      x: modelData[0] - c; y: modelData[1] - c
      width: 2 * c; height: 2 * c
      opacity: 0.35 + 0.65 * root.level[index]
      preferredRendererType: Shape.CurveRenderer       // antialiased hairlines
      // a skinny four-point glint: two hairline rays crossing, a little
      // wider where they meet
      ShapePath {
        readonly property real w: 0.55
        strokeColor: "transparent"
        fillColor: root.p ? root.p.cream : "#e6dcc4"
        startX: star.c; startY: star.c - star.s
        PathLine { x: star.c + 0.55; y: star.c - 0.55 }
        PathLine { x: star.c + star.s; y: star.c }
        PathLine { x: star.c + 0.55; y: star.c + 0.55 }
        PathLine { x: star.c; y: star.c + star.s }
        PathLine { x: star.c - 0.55; y: star.c + 0.55 }
        PathLine { x: star.c - star.s; y: star.c }
        PathLine { x: star.c - 0.55; y: star.c - 0.55 }
        PathLine { x: star.c; y: star.c - star.s }
      }
    }
  }

  Timer {
    interval: root.mode === "active" ? 500 : 2000
    repeat: true
    running: root.running && root.mode !== "resting"
    onTriggered: {
      root.idle += interval / 1000
      if (root.mode === "active" && root.idle > 45) root.mode = "calm"
      else if (root.mode === "calm" && root.idle > 180) root.mode = "resting"
      var l = root.level.slice()
      var n = root.mode === "active" ? 2 : 1
      for (var k = 0; k < n; k++) {
        var i = Math.floor(Math.random() * l.length)
        l[i] = [0.2, 0.55, 1][Math.floor(Math.random() * 3)]
      }
      root.level = l
    }
  }

  TapHandler { onTapped: root.wake() }

  Rule { visible: !!root.p; color: root.p ? root.p.cream : "#e6dcc4"; w: root.p ? root.p.ruleWidth : 1.5; r: root.p ? root.p.corner : 4 }
}
