// Halftone home screen. Modified from Omarchy A's home screen
// (desktop/shell/shell/plugins/home/Home.qml), MIT, Copyright (c) David
// Heinemeier Hansson: see LICENSE and NOTICE in this folder.
//
// The pages, left to right: the halftone plugin's Main, Comic and City pages,
// then every app on one scrolling page, with the dock under it. Main is the
// home page (where Home returns). Off unless scripts/homescreen.sh on; "off"
// puts Omarchy's own home screen back.
//
// A third-party plugin gets Omarchy's narrow plugin API, not the shell: no
// plugin registry, shell config, app library, search or settings. So this
// file finds what it needs itself:
//  - the halftone pages: halftone-home/Pager.qml next to this plugin's
//    folder, made in strip mode (one pager: one data service for all pages);
//  - the apps: Quickshell's desktop entries, by name, launched as Omarchy's
//    app library launches them (uwsm-app);
//  - the dock: home.dock in shell.json, read from the file;
//  - the lock screen: `omarchy-shell lock status`, asked every few seconds
//    while a page would animate. If that call fails, animations pause after
//    30 s without a touch instead.
// Omarchy's own notes on the home screen follow, where they still apply.
//
// A phone's home screen: the page behind the apps where they are found and
// started. Drawn on the Bottom layer just above the wallpaper, so app windows
// cover it. One full-screen surface, so a swipe can start anywhere and pages
// follow the finger.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "HomeModel.js" as HomeModel
import "GridModel.js" as LauncherModel

Item {
  id: root

  property var shell: null
  property var manifest: null

  readonly property bool touchMode: Quickshell.env("OMARCHY_TOUCH_MODE") === "1"
  readonly property var screens: {
    var out = []
    var all = Quickshell.screens
    for (var i = 0; i < all.length; i++)
      if (HomeModel.shownOn(root.touchMode, all[i].width, all[i].height)) out.push(all[i])
    return out
  }
  // Whether a home screen shows anywhere: the Home button goes home only then.
  readonly property bool active: root.screens.length > 0

  // A light theme (a light background): the labels take its text colour.
  readonly property bool lightTheme: {
    var c = Commons.Color.background
    return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b > 0.5
  }

  // ------------------------------------------------------------ config
  // shell.json's home: subtree (the dock), read from the files themselves.
  readonly property string home: Quickshell.env("HOME")
  // Set by the shell when it makes this service (so not readonly: a failed
  // assignment there aborts the setup, and the service never gets its shell).
  property string omarchyPath: Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy"
  property var userConfig: null
  property var defaultsConfig: null
  FileView {
    path: root.home + "/.config/omarchy-ipad/shell.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: { try { root.userConfig = JSON.parse(text()) } catch (e) { console.warn("halftone home: shell.json: " + e) } }
  }
  FileView {
    path: root.omarchyPath + "/config/omarchy/shell.json"
    printErrors: false
    onLoaded: { try { root.defaultsConfig = JSON.parse(text()) } catch (e) {} }
  }
  readonly property var config: HomeModel.homeConfig(root.userConfig, root.defaultsConfig)

  // The grid is the launcher's: its columns, side margin and icon size.
  readonly property int rowSpacing: Style.space(18)
  readonly property int pageTopMargin: Style.space(20)
  function columnsOn(screen) {
    return screen ? LauncherModel.columnsFor(screen.width, screen.height, LauncherModel.isPhone(screen.width, screen.height)) : 4
  }
  function iconSizeOn(screen) {
    return screen ? LauncherModel.iconSize(screen.width, screen.height, Style) : Style.space(56)
  }
  readonly property int dockColumns: 5
  readonly property var dockIds: HomeModel.dockIds(root.config, root.dockColumns)
  readonly property var dockEntries: {
    var revision = DesktopEntries.applications.values.length
    var out = []
    for (var i = 0; i < root.dockIds.length; i++) {
      var entry = DesktopEntries.byId(root.dockIds[i])
      if (entry) out.push(entry)
    }
    return out
  }

  // Every app a launcher should show, by name.
  readonly property var allEntries: {
    var values = DesktopEntries.applications.values
    var out = []
    for (var i = 0; i < values.length; i++)
      if (!values[i].noDisplay) out.push(values[i])
    out.sort(function(a, b) {
      return String(a.name || a.id).toLowerCase().localeCompare(String(b.name || b.id).toLowerCase())
    })
    return out
  }

  // App icons: Omarchy's app library looks names up in an index of the icon
  // folders (apps/ and devices/ in each XDG icon dir), because the themed
  // lookup misses icons installed after the shell started and those outside
  // the icon theme (the papercraft set). Built once, as it does.
  property var iconIndex: ({})
  Process {
    running: root.active
    command: ["bash", "-c",
      'dirs="$HOME/.icons ${XDG_DATA_HOME:-$HOME/.local/share}/icons"; '
      + 'IFS=":"; for d in ${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do dirs="$dirs $d/icons"; done; unset IFS; '
      + '{ for base in $dirs; do [[ -d $base ]] && find "$base" \\( -path "*/apps/*" -o -path "*/devices/*" \\) \\( -name "*.svg" -o -name "*.png" \\) 2>/dev/null; echo; done; '
      + 'find /usr/share/pixmaps -maxdepth 1 \\( -name "*.svg" -o -name "*.png" \\) 2>/dev/null; } '
      + '| awk -v OFS="\\t" \'!length { dir++; next } /\\.svg$/ { print 0, 0, 0, $0; next } { print 1, dir, (match($0, /\\/[0-9]+x[0-9]+[@\\/]/) ? substr($0, RSTART + 1) + 0 : 0), $0 }\' '
      + '| sort -s -t $\'\\t\' -k1,1n -k2,2n -k3,3nr | cut -f 4-']
    stdout: StdioCollector {
      onStreamFinished: {
        var next = ({})
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
          var path = lines[i].trim()
          if (!path) continue
          var file = path.slice(path.lastIndexOf("/") + 1)
          var dot = file.lastIndexOf(".")
          var name = dot > 0 ? file.slice(0, dot) : file
          if (name && next[name] === undefined) next[name] = path
        }
        root.iconIndex = next
      }
    }
  }
  function iconFor(entry) {
    var value = String(entry && entry.icon || "")
    if (!value) return Quickshell.iconPath("application-x-executable", true)
    if (value.indexOf("file://") === 0 || value.indexOf("image://") === 0) return value
    if (value.charAt(0) === "/") return "file://" + value
    var found = root.iconIndex[value]
    if (found) return "file://" + found
    var themed = Quickshell.iconPath(value, true)
    return themed.length > 0 ? themed : Quickshell.iconPath("application-x-executable", true)
  }

  // ------------------------------------------------------- halftone pages
  // halftone-home sits beside this plugin in ~/.config/omarchy/plugins.
  readonly property string halftoneDir: root.manifest && root.manifest.__sourceDir
    ? String(root.manifest.__sourceDir).replace(/\/+$/, "").replace(/\/[^\/]*$/, "") + "/halftone-home" : ""
  property var halftone: null
  property var netOverlay: null
  readonly property int stripCount: root.halftone ? root.halftone.count : 0
  function loadHalftone() {
    if (root.halftone || !root.halftoneDir || !root.active) return
    var component = Qt.createComponent("file://" + root.halftoneDir + "/Pager.qml", Component.PreferSynchronous)
    if (component.status !== Component.Ready) {
      console.warn("halftone home: the halftone pages did not load: " + component.errorString())
      return
    }
    root.halftone = component.createObject(root, { strip: true })
    // The control center's net panel, which Omarchy's Today page used to host
    // (NetOverlay.qml, in note mode: no control center object here).
    var overlay = Qt.createComponent("file://" + root.halftoneDir + "/NetOverlay.qml", Component.PreferSynchronous)
    if (overlay.status === Component.Ready) root.netOverlay = overlay.createObject(root, { noteMode: true })
    else console.warn("halftone home: the net panel did not load: " + overlay.errorString())
    console.log("halftone home: pages loaded from " + root.halftoneDir)
  }
  onHalftoneDirChanged: loadHalftone()
  onActiveChanged: loadHalftone()
  Component.onCompleted: loadHalftone()

  // ------------------------------------------------- lock and idle pause
  // Asked while a page would animate, and while locked (to see the unlock).
  property bool locked: false
  property bool lockProbeWorks: true
  property real lastInput: Date.now()
  property bool idle: false
  readonly property bool wouldAnimate: !!root.halftone && root.halftone.onToday
    && !root.halftone.appInFront && root.halftone.screenOn
  Process {
    id: lockProbe
    command: ["omarchy-shell", "lock", "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var s = JSON.parse(text)
          root.locked = !!(s.locked || s.pending || s.requested)
          if (!root.lockProbeWorks) console.log("halftone home: lock status answers again")
          root.lockProbeWorks = true
        } catch (e) {
          if (root.lockProbeWorks) console.warn("halftone home: no lock status (" + text.trim().slice(0, 80) + "); pausing after 30 s idle instead")
          root.lockProbeWorks = false
          root.locked = false
        }
      }
    }
  }
  Timer {
    interval: 3000; repeat: true; triggeredOnStart: true
    running: root.wouldAnimate || root.locked
    onTriggered: if (!lockProbe.running) lockProbe.running = true
  }
  // The fallback: no answer from the lock screen, so rest after 30 s untouched.
  Timer {
    interval: 1000; repeat: true
    running: !root.lockProbeWorks && root.wouldAnimate
    onTriggered: root.idle = Date.now() - root.lastInput > 30000
  }
  function touched() { root.lastInput = Date.now(); root.idle = false }
  onLockedChanged: console.log("halftone home: locked=" + root.locked)
  onIdleChanged: console.log("halftone home: idle pause=" + root.idle)
  Binding {
    target: root.halftone; when: !!root.halftone; property: "stripLocked"
    value: root.locked || (!root.lockProbeWorks && root.idle)
  }

  // ------------------------------------------------------------- actions

  // Home, as on a phone: every app window is minimised (through labwc's
  // overview) and each home screen returns to its home page (Main). The shell
  // closes its own centers before it calls this.
  signal homeRequested()
  signal dockMoveRequested(string id, int index)
  // The top bar: empty on the City page (the first), so its sky runs up to the
  // top of the screen; its widgets back, clear, on the others (bar.sh).
  property string barWanted: ""
  property string barSet: ""
  property var pagesView: null
  readonly property string barScript: root.manifest && root.manifest.__sourceDir
    ? String(root.manifest.__sourceDir).replace(/\/+$/, "") + "/bar.sh" : ""
  function syncBar() {
    if (!pagesView || !barScript) return
    barWanted = pagesView.currentIndex === 0 ? "city" : "other"
    if (barWanted === barSet || barProc.running) return
    barSet = barWanted
    barProc.command = ["bash", root.barScript, barWanted]
    barProc.running = true
  }
  Process {
    id: barProc
    // a page settled while it ran: catch up
    onExited: if (root.barWanted !== root.barSet) root.syncBar()
  }

  function goHome() {
    if (!root.active) return "inactive"
    Quickshell.execDetached(["labwc", "--home"])
    root.homeRequested()
    return "ok"
  }

  // What Power held offers (PowerMenu.qml).
  PowerMenu { id: powerSheet }

  ShellIpc {
    target: "omarchy.home"
    function goHome(): string { return root.goHome() }
    function active(): string { return root.active ? "true" : "false" }
    function powerMenu(): string { powerSheet.toggle(); return "ok" }
    // No search in this home screen yet (Super+Space): just go home.
    function closeSearch(): string { return "ok" }
    function toggleSearch(): string { return root.goHome() }
    // Start an app by desktop id, as a tap on its icon does.
    function launch(desktopId: string): string {
      var entry = DesktopEntries.byId(HomeModel.normalizeId(desktopId))
      if (!entry) return "unknown app"
      root.launch(entry)
      return "ok"
    }
    // Move a dock app to a place, as a long press and drag does.
    function dockMove(desktopId: string, index: string): string {
      root.dockMoveRequested(HomeModel.normalizeId(desktopId), Number(index))
      return "ok"
    }
  }

  // An app that already has a window is brought back to it, not started
  // again: the window whose app id is the entry's id or its StartupWMClass.
  function windowFor(entry) {
    var ids = [HomeModel.normalizeId(entry.id), String(entry.startupClass || "")]
      .filter(function(id) { return id }).map(function(id) { return id.toLowerCase() })
    var windows = ToplevelManager.toplevels.values
    for (var i = windows.length - 1; i >= 0; i--)
      if (ids.indexOf(String(windows[i].appId || "").toLowerCase()) >= 0) return windows[i]
    return null
  }

  // Started as Omarchy's app library starts apps: uwsm-app runs the entry's
  // command in the app's own systemd user scope; terminal entries and ones
  // without a command stay with Quickshell's runner.
  function launch(entry) {
    if (!entry) return
    var open = root.windowFor(entry)
    if (open) {
      open.minimized = false
      open.activate()
      return
    }
    var id = HomeModel.normalizeId(entry.id)
    var command = (entry.command || []).map(String).filter(function(word) { return !/^%[a-zA-Z]$/.test(word) })
    if (entry.runInTerminal || command.length === 0) { entry.execute(); return }
    var argv = ["uwsm-app", "-a", id, "--"].concat(command)
    var directory = String(entry.workingDirectory || "")
    if (directory) Quickshell.execDetached({ command: argv, workingDirectory: directory })
    else Quickshell.execDetached(argv)
  }

  // ----------------------------------------------------------------- window

  Variants {
    model: root.screens

    PanelWindow {
      id: home
      required property var modelData

      readonly property int columns: root.columnsOn(modelData)
      readonly property bool phone: LauncherModel.isPhone(modelData.width, modelData.height)
      readonly property int iconSize: root.iconSizeOn(modelData)
      readonly property int sideMargin: LauncherModel.sideMargin(modelData.width, modelData.height, Style)
      readonly property real cellWidth: Math.floor((width - 2 * sideMargin) / columns)
      readonly property int cellHeight: iconSize + Style.space(34)
      // App icons keep to the room above the dots and dock.
      readonly property real appAreaHeight: Math.max(0, dots.y - pages.y)
      // 1 on the halftone pages, 0 on the apps page: the dock fades with the
      // swipe, and the dots drop to the bottom edge, under the card.
      readonly property real stripAmount: root.stripCount > 0 && pages.width > 0
        ? Math.max(0, Math.min(1, root.stripCount - (pages.contentX - pages.originX) / pages.width)) : 0

      screen: modelData
      color: "transparent"
      anchors { top: true; bottom: true; left: true; right: true }
      // Ignores every exclusive zone and leaves room for the (top) bar itself:
      // respecting zones also obeyed the on-screen keyboard's, so the dock
      // jumped up with it and the full-screen surface was resized each time.
      exclusionMode: ExclusionMode.Ignore
      readonly property real topInset: {
        var bar = root.shell ? root.shell.bar : null
        if (!bar) return Style.bar.sizeHorizontal
        if (bar.barHidden) return 0
        var size = typeof bar.barSizeFor === "function" ? bar.barSizeFor(modelData.name) : 0
        return size > 0 ? size : (bar.barSize || Style.bar.sizeHorizontal)
      }
      WlrLayershell.namespace: "omarchy-home"
      WlrLayershell.layer: WlrLayer.Bottom
      // The Main page's prompt bar is a text field, and a field gets no typing
      // unless the surface has the keyboard. Only Exclusive gives it (labwc
      // moves focus to a layer surface on a pointer press, not on a touch),
      // so it is held only while a field on a halftone page has focus and no
      // window is in front of the home screen.
      readonly property Item focusItem: pages.Window.activeFocusItem
      readonly property bool typing: pages.currentIndex < root.stripCount
        && !!focusItem && focusItem.cursorPosition !== undefined && !focusItem.readOnly
        && !ToplevelManager.toplevels.values.some(function(window) { return !window.minimized })
      WlrLayershell.keyboardFocus: typing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

      // Any touch counts as use, for the idle pause (passive: takes nothing).
      PointHandler {
        onActiveChanged: root.touched()
      }

      ListView {
        id: pages
        anchors.top: parent.top
        anchors.topMargin: home.topInset
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        orientation: ListView.Horizontal
        // The halftone pages come in above the fading dock; on the apps page
        // the dock stays on top, where it is tapped.
        z: home.stripAmount > 0 ? 1 : 0
        interactive: dock.dragId === ""
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 250
        // Every page kept built, so a swipe follows the finger from its first
        // frame (the halftone pages build their content when one page away).
        cacheBuffer: Math.max(0, width * (pageCount - 1))
        // Not clipped: the City sky reaches up past the list's top inset to the
        // screen's top (the window's edges crop anything off screen anyway).
        // An int property, so a recount that comes to the same number is no
        // change: a new model value resets the view to the first page.
        property int pageCount: root.stripCount + 1
        model: pageCount
        onMovingChanged: { root.touched(); if (!moving) root.syncBar() }
        onCurrentIndexChanged: if (!moving) root.syncBar()
        Component.onCompleted: { root.pagesView = pages; root.syncBar() }
        function goHome() {
          pages.currentIndex = 0
          pages.positionViewAtIndex(0, ListView.Beginning)
        }
        Connections {
          target: root
          function onHomeRequested() { pages.currentIndex = 0 }
        }
        // The pager learns which page shows; its goto file turns the page.
        Binding {
          target: root.halftone; when: !!root.halftone; property: "stripShown"
          value: pages.currentIndex < root.stripCount
        }
        Binding {
          target: root.halftone; when: !!root.halftone; property: "stripPage"
          value: pages.currentIndex
        }
        Connections {
          target: root.halftone
          ignoreUnknownSignals: true
          function onGotoRequested(n) { pages.currentIndex = n }
        }
        // Start on Main once the view has its pages (it has no size until the
        // surface is configured).
        Timer {
          running: true
          interval: 300
          onTriggered: pages.goHome()
        }

        delegate: Item {
          id: page
          required property int index
          readonly property bool strip: index < root.stripCount
          readonly property bool apps: index === root.stripCount
          width: pages.width
          height: pages.height

          // A halftone page: the boxes straight on the wallpaper, no card or frame.
          Item {
            visible: page.strip
            anchors.fill: parent
            anchors.margins: 10
            // Clear of the bottom edge, where labwc's swipe starts.
            anchors.bottomMargin: 18
            // not clipped: the City sky reaches past it to the screen's edges
            // Built while on screen or one page away, as the vertical pager did.
            Loader {
              anchors.fill: parent
              anchors.margins: 8
              active: page.strip && !!root.halftone && Math.abs(page.index - pages.currentIndex) <= 1
              sourceComponent: active ? root.halftone.pageComponents[page.index] : null
              onLoaded: item.live = Qt.binding(function() {
                return !!root.halftone && root.halftone.live && page.index === pages.currentIndex && !pages.moving
              })
            }
          }

          // The pages' full-bleed pieces reach the screen's sides (page and
          // loader margins) and its top (those, the list's top inset).
          Binding {
            target: root.halftone; when: !!root.halftone && page.index === 0
            property: "bleedSide"; value: 10 + 8
          }
          Binding {
            target: root.halftone; when: !!root.halftone && page.index === 0
            property: "bleedTop"; value: home.topInset + 10 + 8
          }

          // Every app, on one page that scrolls.
          GridView {
            id: appGrid
            visible: page.apps
            x: home.sideMargin
            y: root.pageTopMargin
            width: home.cellWidth * home.columns
            height: Math.max(0, home.appAreaHeight - root.pageTopMargin)
            cellWidth: home.cellWidth
            cellHeight: home.cellHeight + root.rowSpacing
            model: page.apps ? root.allEntries : []
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            delegate: AppIcon {
              required property var modelData
              entry: modelData
              width: home.cellWidth
              height: home.cellHeight
              iconSize: home.iconSize
              showLabel: true
            }
          }
        }
      }

      Row {
        id: dots
        visible: pages.count > 1
        z: 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: dock.top
        anchors.bottomMargin: 10
        transform: Translate { y: home.stripAmount * (dock.height + 22) }
        height: Style.space(6)
        spacing: Style.space(6)
        // The page you are on is a short accent pill, the others dots.
        Repeater {
          model: pages.count
          delegate: Rectangle {
            required property int index
            readonly property bool current: index === pages.currentIndex
            width: current ? Style.space(18) : Style.space(6)
            height: Style.space(6)
            radius: height / 2
            color: current ? Commons.Color.accent : Commons.Color.muted
          }
        }
      }

      Rectangle {
        id: dock
        visible: root.dockEntries.length > 0 && opacity > 0
        opacity: 1 - home.stripAmount
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        // Clear of the bottom edge, where labwc's swipe starts.
        anchors.bottomMargin: 18
        height: root.dockEntries.length > 0 ? home.iconSize + Style.space(24) : 0
        color: "transparent"

        // Reordering: a long press lifts the icon, which then follows the
        // finger along the dock while the others make room. Letting go keeps
        // the order (omarchy-home-dock writes home.dock). Until the config
        // comes back with it, the new order is held here, so nothing jumps back.
        readonly property real slotWidth: (dock.width - 8) / Math.max(home.columns, root.dockEntries.length)
        property string dragId: ""
        property real dragX: 0
        property real grabOffset: 0
        property var dragOrder: []
        property var pendingOrder: null
        readonly property var order: dragId !== "" ? dragOrder : (pendingOrder || root.dockIds)
        Connections {
          target: root
          function onDockIdsChanged() { dock.pendingOrder = null }
          // The drag's own steps, for the IPC call (a finger's path, in slots).
          function onDockMoveRequested(id, index) {
            if (dock.order.indexOf(id) < 0) return
            var x = dock.order.indexOf(id) * dock.slotWidth
            dock.startDrag(id, x)
            dock.moveDrag(x + (index - dock.order.indexOf(id)) * dock.slotWidth)
            dock.endDrag()
          }
        }
        function startDrag(id, fingerX) {
          dock.dragOrder = dock.order.slice()
          dock.grabOffset = fingerX - dock.dragOrder.indexOf(id) * dock.slotWidth
          dock.dragX = fingerX - dock.grabOffset
          dock.dragId = id
        }
        function moveDrag(fingerX) {
          var count = dock.dragOrder.length
          dock.dragX = Math.max(0, Math.min((count - 1) * dock.slotWidth, fingerX - dock.grabOffset))
          var target = Math.round(dock.dragX / dock.slotWidth)
          var from = dock.dragOrder.indexOf(dock.dragId)
          if (target === from) return
          var next = dock.dragOrder.slice()
          next.splice(from, 1)
          next.splice(target, 0, dock.dragId)
          dock.dragOrder = next
        }
        function endDrag() {
          var changed = dock.dragOrder.join(" ") !== root.dockIds.join(" ")
          if (changed) {
            dock.pendingOrder = dock.dragOrder
            Quickshell.execDetached(["omarchy-home-dock"].concat(dock.dragOrder))
          }
          dock.dragId = ""
        }

        Item {
          anchors.centerIn: parent
          width: dock.slotWidth * root.dockEntries.length
          height: dock.height
          Repeater {
            model: root.dockEntries
            delegate: AppIcon {
              id: dockIcon
              required property var modelData
              readonly property string key: HomeModel.normalizeId(modelData.id)
              readonly property bool lifted: dock.dragId === key
              entry: modelData
              width: dock.slotWidth
              height: dock.height
              iconSize: home.iconSize
              showLabel: false
              reorderable: true
              z: lifted ? 1 : 0
              x: lifted ? dock.dragX : Math.max(0, dock.order.indexOf(key)) * dock.slotWidth
              property bool placed: false
              Component.onCompleted: Qt.callLater(function() { dockIcon.placed = true })
              Behavior on x {
                enabled: dockIcon.placed && !dockIcon.lifted
                NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic }
              }
              onDragStarted: function(fingerX) { dock.startDrag(dockIcon.key, fingerX) }
              onDragMoved: function(fingerX) { dock.moveDrag(fingerX) }
              onDragEnded: dock.endDrag()
            }
          }
        }
      }
    }
  }

  component AppIcon: Item {
    id: cell
    property var entry: null
    property bool showLabel: true
    property int iconSize: Style.space(56)
    // A long press, then a move, drags it (the dock reorders its icons);
    // the finger's x is in the icon's parent.
    property bool reorderable: false
    property bool dragging: false
    signal dragStarted(real fingerX)
    signal dragMoved(real fingerX)
    signal dragEnded()

    Image {
      id: icon
      anchors.horizontalCenter: parent.horizontalCenter
      y: cell.showLabel ? 0 : (cell.height - height) / 2
      width: cell.iconSize
      height: cell.iconSize
      sourceSize: Qt.size(cell.iconSize * 2, cell.iconSize * 2)
      source: root.iconFor(cell.entry)
      fillMode: Image.PreserveAspectFit
      smooth: true
      mipmap: true
      scale: tap.pressed || (reorder.pressed && !cell.dragging) ? 0.88 : 1
      Behavior on scale { NumberAnimation { duration: Style.duration(90) } }
    }

    Text {
      visible: cell.showLabel
      anchors.top: icon.bottom
      anchors.topMargin: Style.space(10)
      anchors.horizontalCenter: parent.horizontalCenter
      width: parent.width - 6
      text: cell.entry ? String(cell.entry.name || "") : ""
      textFormat: Text.PlainText
      // White and a soft dark shadow, so a label reads on any wallpaper
      // without a panel behind the icons; on a light theme the theme's own
      // text colour and a light shadow instead. The software renderer cannot
      // draw the shadow; a label there stays plain.
      color: root.lightTheme ? Commons.Color.foreground : "white"
      font.family: Style.font.menuFamily
      font.weight: Font.Medium
      font.pixelSize: Math.max(12, Style.font.body)
      layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
      layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: root.lightTheme ? Qt.rgba(1, 1, 1, 0.7) : Qt.rgba(0, 0, 0, 0.6)
        shadowVerticalOffset: 1
        shadowHorizontalOffset: 0
        shadowBlur: 0.25
      }
      horizontalAlignment: Text.AlignHCenter
      elide: Text.ElideRight
      maximumLineCount: 1
    }

    // A press that turns into a swipe never launches; the page takes it.
    TapHandler {
      id: tap
      enabled: !cell.reorderable
      gesturePolicy: TapHandler.DragThreshold
      onTapped: root.launch(cell.entry)
    }

    // The dock's icons: a tap opens; a long press, then a move, drags.
    MouseArea {
      id: reorder
      enabled: cell.reorderable
      anchors.fill: parent
      property point pressedAt
      property bool held: false
      property bool moved: false
      // Once held, the finger is the icon's: the pages must not take it.
      preventStealing: held
      pressAndHoldInterval: 400
      onPressed: function(event) {
        pressedAt = Qt.point(event.x, event.y)
        held = false
        moved = false
        cell.dragging = false
      }
      onPressAndHold: if (!moved && cell.entry) held = true
      onPositionChanged: function(event) {
        var distance = Math.hypot(event.x - pressedAt.x, event.y - pressedAt.y)
        if (!held) {
          if (distance > Qt.styleHints.startDragDistance) moved = true
          return
        }
        var fingerX = cell.mapToItem(cell.parent, event.x, event.y).x
        if (!cell.dragging && distance > Qt.styleHints.startDragDistance) {
          cell.dragging = true
          cell.dragStarted(fingerX)
        }
        if (cell.dragging) cell.dragMoved(fingerX)
      }
      onReleased: {
        if (cell.dragging) { cell.dragging = false; cell.dragEnded() }
      }
      onCanceled: {
        if (cell.dragging) { cell.dragging = false; cell.dragEnded() }
      }
      onClicked: if (!held && !moved) root.launch(cell.entry)
    }
  }
}
