import QtQuick
import Quickshell
import Quickshell.Io

// App and agent shortcuts. Icons are the installed apps' own (or a Nerd Font
// glyph for the terminal agents), nothing copied from elsewhere.
Row {
  id: tiles
  required property var p
  spacing: 8

  // [label, glyph or "" , icon name or "", command (argv) or desktop id]
  readonly property var items: [
    { label: "claude",   glyph: "\udb81\udea9", argv: ["foot", "-e", "claude"] },
    { label: "terminal", glyph: "\uf489",   argv: ["foot"] },
    { label: "firefox",  icon: "firefox",   desktop: "firefox" },
    { label: "activity", icon: "omactivity", desktop: "omactivity", tint: true }
  ]

  function launch(item) {
    if (item.argv) { Quickshell.execDetached(item.argv); return }
    var entry = DesktopEntries.byId(item.desktop)
    if (entry) entry.execute()
  }

  Repeater {
    model: tiles.items
    Column {
      required property var modelData
      spacing: 3
      Rectangle {
        id: tile
        width: 46; height: 46
        color: tap.pressed ? tiles.p.selection : tiles.p.ink
        border.color: tiles.p.cream; border.width: tiles.p.ruleWidth; radius: tiles.p.corner
        Text {
          visible: !!modelData.glyph
          anchors.centerIn: parent
          text: modelData.glyph || ""
          color: modelData.label === "claude" ? tiles.p.red : tiles.p.cream
          font.family: tiles.p.mono; font.pixelSize: 22
        }
        Image {
          id: icon
          visible: !!modelData.icon && status === Image.Ready && !modelData.tint
          anchors.centerIn: parent
          width: 28; height: 28
          sourceSize: Qt.size(56, 56)
          asynchronous: true
          // The icon theme first; if it can't resolve the name, the apps'
          // own hicolor files.
          readonly property var entry: modelData.desktop ? DesktopEntries.byId(modelData.desktop) : null
          readonly property string name: entry && entry.icon ? String(entry.icon) : (modelData.icon || "")
          readonly property var candidates: !name ? [] : name.startsWith("/") ? ["file://" + name] : [
            Quickshell.iconPath(name, true),
            "file:///usr/share/icons/hicolor/scalable/apps/" + name + ".svg",
            "file:///usr/share/icons/hicolor/128x128/apps/" + name + ".png",
            "file:///usr/share/icons/hicolor/64x64/apps/" + name + ".png"
          ].filter(function(u) { return !!u })
          property int attempt: 0
          source: attempt < candidates.length ? candidates[attempt] : ""
          onStatusChanged: if (status === Image.Error) attempt++
        }
        // Omarchy's activity icon is a blue line on a navy tile: draw the
        // installed SVG with its colours swapped for the palette's (fills to
        // ink, strokes to cream). Read at runtime; nothing is copied.
        FileView {
          id: svgFile
          path: modelData.tint ? "/usr/share/icons/hicolor/scalable/apps/" + modelData.icon + ".svg" : ""
          printErrors: false
          onLoaded: tinted.raw = text()
        }
        Image {
          id: tinted
          property string raw: ""
          visible: !!modelData.tint && status === Image.Ready
          anchors.centerIn: parent
          width: 28; height: 28
          sourceSize: Qt.size(56, 56)
          readonly property string svg: raw ? raw
            .replace(/fill="#[0-9a-fA-F]{3,8}"/g, 'fill="' + tiles.p.ink + '"')
            .replace(/stroke="#[0-9a-fA-F]{3,8}"/g, 'stroke="' + tiles.p.cream + '"') : ""
          source: svg ? "data:image/svg+xml;charset=utf-8," + encodeURIComponent(svg) : ""
        }
        TapHandler { id: tap; onTapped: tiles.launch(modelData) }
      }
      // on a small ink pill, so the label reads over the wallpaper
      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: label.implicitWidth + 8; height: label.implicitHeight + 2
        radius: height / 2
        color: tiles.p.ink
        Text {
          id: label
          anchors.centerIn: parent
          text: modelData.label
          color: tiles.p.cream; font.family: tiles.p.mono; font.pixelSize: 8
        }
      }
    }
  }
}
