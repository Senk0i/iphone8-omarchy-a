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
  readonly property string stateDir: home + "/.local/state/halftone"     // choices kept across restarts

  // ---------------------------------------------------------------- weather
  // Where the weather is for: ~/.config/halftone/weather.json, a local file
  // kept out of the repo (the repo has weather.example.json). Open-Meteo,
  // free, no key. Without the file, no weather is fetched.
  //   { "place": "springfield", "latitude": 39.80, "longitude": -89.64,
  //     "timezone": "auto", "temperature_unit": "fahrenheit", "wind_speed_unit": "mph" }
  property var location: null
  readonly property string place: location && location.place ? String(location.place) : "set location"
  readonly property string weatherUrl: !location || location.latitude === undefined || location.longitude === undefined ? ""
    : "https://api.open-meteo.com/v1/forecast"
    + "?latitude=" + Number(location.latitude) + "&longitude=" + Number(location.longitude)
    + "&current=temperature_2m,apparent_temperature,weather_code,is_day,relative_humidity_2m,wind_speed_10m,wind_gusts_10m,wind_direction_10m"
    + "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_probability_max"
    + "&temperature_unit=" + encodeURIComponent(location.temperature_unit || "fahrenheit")
    + "&wind_speed_unit=" + encodeURIComponent(location.wind_speed_unit || "mph")
    + "&timezone=" + encodeURIComponent(location.timezone || "auto") + "&forecast_days=3"
  FileView {
    path: data.home + "/.config/halftone/weather.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        var next = JSON.parse(text())
        // Edited while running (a new place): fetch now. At startup the cache stands.
        var moved = !!data.location && (data.location.latitude !== next.latitude || data.location.longitude !== next.longitude)
        data.location = next
        if (moved) { data.weatherAt = 0; data.refresh(true) }
      } catch (e) { console.warn("halftone: ~/.config/halftone/weather.json: " + e) }
    }
  }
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
  // Run when the card comes on screen and every 5 minutes while it shows,
  // never more often (the 60 s tick only runs it once 5 minutes have passed).
  readonly property int usageEvery: 5 * 60 * 1000
  property var usage: null
  property real usageAt: 0
  property string usageNote: ""

  // ----------------------------------------------------------- watchlist
  // market.sh: Yahoo's chart endpoint, once an hour (and when the card comes
  // on screen if the last fetch is older than that). When a fetch fails the
  // last values stay, marked stale. Timed from the last attempt, so a failing
  // source is retried hourly, not every minute. A cache
  // holding another symbol list (the list was changed) is refetched at once.
  readonly property var symbols: ["SCHD", "VOO", "NVDA", "AAPL", "TSM"]
  readonly property int marketEvery: 60 * 60 * 1000
  readonly property string marketScript: String(Qt.resolvedUrl("market.sh")).replace(/^file:\/\//, "")
  property var market: null
  property real marketAt: 0             // last attempt
  readonly property var stocks: market ? market.stocks : null

  // A clock the pages can bind to (minute resolution is plenty).
  property date now: new Date()

  function stale(at, every) { return !at || Date.now() - at > every }

  function refresh(force) {
    data.now = new Date()
    if (!data.live && !force) return
    if (data.weatherUrl && (force || stale(weatherAt, weatherEvery)) && !weatherProc.running) weatherProc.running = true
    if ((force || stale(sysAt, sysEvery)) && !sysProc.running) sysProc.running = true
    if ((force || stale(usageAt, usageEvery)) && !usageProc.running) usageProc.running = true
    if ((force || stale(marketAt, marketEvery)) && !marketProc.running) marketProc.running = true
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
    marketCache.reload()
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
    command: ["mkdir", "-p", data.cacheDir, data.stateDir]
  }

  FileView {
    id: marketCache
    path: data.cacheDir + "/market.json"
    printErrors: false
    onLoaded: {
      try {
        var m = JSON.parse(text())
        var same = m.symbols && m.symbols.join(" ") === data.symbols.join(" ")
        data.market = same ? m : null
        data.marketAt = same ? (m.fetchedAt || 0) : 0
      } catch (e) { }
    }
  }
  Process {
    id: marketProc
    command: ["bash", data.marketScript, data.cacheDir + "/market.json"].concat(data.symbols)
    onExited: marketCache.reload()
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
        data.weatherAt = w.current && w.current.wind_gusts_10m !== undefined ? (w._fetchedAt || 0) : 0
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
