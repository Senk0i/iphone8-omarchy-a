import QtQuick
import Quickshell
import Quickshell.Io

// Everything the pages show that comes from outside QML: weather, system
// facts, Claude usage. Rules for this phone:
//  - nothing runs unless the card is on screen (`live`), except reading caches;
//  - network data is cached on disk and refreshed only when stale;
//  - no long-running helpers: each refresh is one short command.
Item {
  id: data
  visible: false

  property bool live: false

  readonly property string home: Quickshell.env("HOME")
  readonly property string cacheDir: home + "/.cache/halftone"

  // ---------------------------------------------------------------- weather
  // Riverside, CA in °F from Open-Meteo (free, no key).
  readonly property string place: "riverside"
  readonly property string weatherUrl: "https://api.open-meteo.com/v1/forecast"
    + "?latitude=33.9533&longitude=-117.3962"
    + "&current=temperature_2m,apparent_temperature,weather_code,is_day,relative_humidity_2m,wind_speed_10m"
    + "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_probability_max"
    + "&temperature_unit=fahrenheit&wind_speed_unit=mph&timezone=America%2FLos_Angeles&forecast_days=3"
  readonly property int weatherEvery: 30 * 60 * 1000
  property var weather: null
  property real weatherAt: 0          // when the cached copy was fetched (ms)

  // ----------------------------------------------------------------- system
  readonly property int sysEvery: 5 * 60 * 1000
  property var sys: ({})
  property real sysAt: 0

  // ----------------------------------------------------------- claude usage
  // Omarchy's own collector: it reads the signed-in account's limits from
  // Anthropic's OAuth usage endpoint (as Claude Code's /usage does), keeps
  // its own cache and backs off when rate-limited. We only run it and read
  // what it prints; no tokens pass through here.
  readonly property int usageEvery: 15 * 60 * 1000
  property var usage: null
  property real usageAt: 0
  property string usageNote: ""

  // A clock the pages can bind to (minute resolution is plenty).
  property date now: new Date()

  function stale(at, every) { return !at || Date.now() - at > every }

  function refresh(force) {
    data.now = new Date()
    if (!data.live && !force) return
    if ((force || stale(weatherAt, weatherEvery)) && !weatherProc.running) weatherProc.running = true
    if ((force || stale(sysAt, sysEvery)) && !sysProc.running) sysProc.running = true
    if ((force || stale(usageAt, usageEvery)) && !usageProc.running) usageProc.running = true
  }

  onLiveChanged: if (live) refresh(false)

  Timer {
    // One tick a minute, and only while the card shows.
    interval: 60 * 1000; repeat: true; running: data.live
    onTriggered: data.refresh(false)
  }

  Component.onCompleted: {
    mkdir.running = true
    weatherCache.reload()
    shellProc.running = true
  }

  // The user's login shell, read once (fastfetch's "Shell" is its own parent).
  property string shell: ""
  Process {
    id: shellProc
    command: ["sh", "-c", 's=$(getent passwd "$(id -un)" | cut -d: -f7); n=$(basename "$s"); '
      + 'v=$("$s" -c \'echo ${BASH_VERSION%%(*}\' 2>/dev/null); echo "$n $v"']
    stdout: StdioCollector { id: shellOut }
    onExited: data.shell = shellOut.text.trim()
  }

  Process {
    id: mkdir
    command: ["mkdir", "-p", data.cacheDir]
  }

  // Weather: curl writes the cache atomically; the FileView picks it up.
  FileView {
    id: weatherCache
    path: data.cacheDir + "/weather.json"
    printErrors: false
    onLoaded: {
      try {
        var w = JSON.parse(text())
        data.weather = w
        data.weatherAt = w.current && w.current.wind_speed_10m !== undefined ? (w._fetchedAt || 0) : 0
      } catch (e) { }
    }
  }
  Process {
    id: weatherProc
    command: ["sh", "-c",
      'f="$1/weather.json"; curl -fsS --max-time 20 -A "halftone-home (personal home-screen widget)" "$2" -o "$f.tmp" '
      + '&& sed -i "s/^{/{\\"_fetchedAt\\":$(date +%s)000,/" "$f.tmp" && mv "$f.tmp" "$f"',
      "sh", data.cacheDir, data.weatherUrl]
    onExited: function(code) { if (code === 0) weatherCache.reload() }
  }

  // System facts: fastfetch's JSON (17 ms on this phone).
  Process {
    id: sysProc
    command: ["fastfetch", "--format", "json", "--structure",
              "OS:Host:Kernel:Uptime:Packages:Shell:CPU:Memory:Disk:Battery"]
    stdout: StdioCollector { id: sysOut }
    onExited: function(code) {
      if (code !== 0) return
      try {
        var out = {}
        var list = JSON.parse(sysOut.text)
        for (var i = 0; i < list.length; i++) out[list[i].type] = list[i].result
        data.sys = out
        data.sysAt = Date.now()
      } catch (e) { }
    }
  }
  FileView {
    id: themeName
    path: data.home + "/.local/state/omarchy/current/theme.name"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
  }
  readonly property string theme: themeName.loaded ? themeName.text().trim() : ""

  Process {
    id: usageProc
    command: ["omarchy-agent-usage-claude", "--limits-only"]
    stdout: StdioCollector { id: usageOut }
    onExited: function(code) {
      try {
        var u = JSON.parse(usageOut.text)
        data.usage = u
        data.usageAt = Date.now()
        data.usageNote = (!u.limits || u.limits.length === 0) ? (u.authHelpText || "no usage data yet") : ""
      } catch (e) {
        data.usageNote = "usage collector failed (exit " + code + ")"
      }
    }
  }
}
