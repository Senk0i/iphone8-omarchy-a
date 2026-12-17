.pragma library
// WMO weather code -> [Nerd Font weather glyph, short label]; shared by the
// Main page's weather card and the City page's weather tag.
function sky(code, day) {
  var c = Number(code)
  if (c === 0) return [day ? "\ue30d" : "\ue32b", "clear"]
  if (c === 1) return [day ? "\ue30c" : "\ue37b", "mostly clear"]
  if (c === 2) return [day ? "\ue302" : "\ue37e", "partly cloudy"]
  if (c === 3) return ["\ue312", "overcast"]
  if (c === 45 || c === 48) return ["\ue313", "fog"]
  if (c >= 51 && c <= 57) return ["\ue319", "drizzle"]
  if (c >= 61 && c <= 67) return ["\ue318", "rain"]
  if (c >= 71 && c <= 77) return ["\ue31a", "snow"]
  if (c >= 80 && c <= 82) return ["\ue319", "showers"]
  if (c >= 85 && c <= 86) return ["\ue31a", "snow showers"]
  if (c >= 95) return ["\ue31d", "thunder"]
  return ["\ue312", "—"]
}

// The City sky's state from Open-Meteo's `current` block:
//   art      which skyline art: clear-day | clear-night | cloudy | storm | fog
//   precip   "" | "rain" | "snow";  level 0-3 (none, light, moderate, heavy)
//   wind     0 calm, 1 breezy, 2 windy, 3 gusty (sustained mph and gusts)
//   dir      +1 if the wind blows towards the east (rain leans right), else -1
//   thunder  lightning flashes
//   label    for the tag: "LIGHT RAIN", "GUSTY", "CLEAR"…
function condition(cur) {
  if (!cur) return { art: "cloudy", precip: "", level: 0, wind: 0, dir: 1, thunder: false, label: "" }
  var c = Number(cur.weather_code), day = !!cur.is_day
  var s = Number(cur.wind_speed_10m) || 0
  var g = cur.wind_gusts_10m !== undefined ? Number(cur.wind_gusts_10m) : s
  var wind = s >= 28 || g >= 40 ? 3 : s >= 18 || g >= 30 ? 2 : s >= 10 || g >= 20 ? 1 : 0
  // wind_direction is where it blows FROM: from the west (180-360) it blows east
  var from = Number(cur.wind_direction_10m)
  var dir = isNaN(from) ? 1 : (from > 180 && from < 360 ? 1 : -1)
  var lvl = function(light, mod) { return light.indexOf(c) >= 0 ? 1 : mod.indexOf(c) >= 0 ? 2 : 3 }

  var precip = "", level = 0, thunder = false, art, label
  if (c === 0 || c === 1) { art = day ? "clear-day" : "clear-night"; label = c ? "mostly clear" : "clear" }
  else if (c === 2) { art = "cloudy"; label = "partly cloudy" }
  else if (c === 3) { art = "cloudy"; label = "overcast" }
  else if (c === 45 || c === 48) { art = "fog"; label = "fog" }
  else if (c >= 51 && c <= 57) {
    precip = "rain"; level = Math.min(2, lvl([51, 56], [53])); art = "cloudy"
    label = level === 1 ? "light drizzle" : "drizzle"
  } else if ((c >= 61 && c <= 67) || (c >= 80 && c <= 82)) {
    precip = "rain"; level = lvl([61, 66, 80], [63, 81]); art = level === 3 ? "storm" : "cloudy"
    label = ["", "light rain", "rain", "heavy rain"][level]
  } else if ((c >= 71 && c <= 77) || c === 85 || c === 86) {
    precip = "snow"; level = lvl([71, 77, 85], [73]); art = "cloudy"
    label = ["", "light snow", "snow", "heavy snow"][level]
  } else if (c >= 95) {
    precip = "rain"; level = 3; thunder = true; art = "storm"; label = "thunderstorm"
  } else { art = "cloudy"; label = "\u2014" }

  // wind shows in the tag when nothing is falling
  if (!precip && art !== "fog" && wind > 0) label = ["", "breezy", "windy", "gusty"][wind]
  return { art: art, precip: precip, level: level, wind: wind, dir: dir, thunder: thunder,
           label: label.toUpperCase() }
}
