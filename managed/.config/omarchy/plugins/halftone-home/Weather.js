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
