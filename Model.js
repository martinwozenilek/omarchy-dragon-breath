// Pure logic for Dragon Breath; no QML, tested with node (tests/model.test.js).

// Thresholds for the bar icon, in °C: below COOL the low thermometer, from WARM the high one (warning colour),
// from HOT the alert one (urgent colour).
var COOL = 50
var WARM = 80
var HOT = 90

// Parses the sampler's output: tab-separated lines
//   cpu <millidegrees>            hottest CPU sensor (0 = none found)
//   ec <channel> <label> <millidegrees>   one per Surface EC board sensor
//   fan <rpm>
//   ecprof <profile>              the Surface EC's platform profile
// Unknown or malformed lines are ignored; values are bounded.
function parse(text) {
  var r = { cpu: NaN, ec: [], fan: NaN, ecProfile: "" }
  var seen = {}
  var lines = String(text || "").split("\n")
  for (var i = 0; i < lines.length && i < 200; i++) {
    var f = lines[i].split("\t")
    if (f[0] === "cpu" && f.length === 2) {
      var c = milli(f[1])
      if (c > 0) r.cpu = c
    } else if (f[0] === "ec" && f.length === 4 && r.ec.length < 32) {
      var ch = parseInt(f[1], 10)
      var v = milli(f[3])
      if (ch >= 0 && ch < 1000 && !isNaN(v)) r.ec.push({ channel: ch, label: cleanLabel(f[2]), value: v })
    } else if (f[0] === "fan" && f.length === 2) {
      var rpm = parseInt(f[1], 10)
      if (rpm >= 0 && rpm < 100000) r.fan = rpm
    } else if (f[0] === "ecprof" && f.length === 2 && /^[a-z-]{1,32}$/.test(f[1])) {
      r.ecProfile = f[1]
    }
  }
  // Channel order; a label that repeats (the EC has two groups of I_RTS sensors) gets "(2)", "(3)".
  r.ec.sort(function(a, b) { return a.channel - b.channel })
  for (var j = 0; j < r.ec.length; j++) {
    var l = r.ec[j].label
    seen[l] = (seen[l] || 0) + 1
    if (seen[l] > 1) r.ec[j].label = l + " (" + seen[l] + ")"
  }
  return r
}

function milli(s) {
  if (!/^-?[0-9]{1,7}$/.test(String(s))) return NaN
  var v = parseInt(s, 10) / 1000
  return v > -100 && v < 250 ? v : NaN
}

function cleanLabel(s) {
  var t = String(s).replace(/[^A-Za-z0-9 _.:+-]/g, "").slice(0, 24)
  return t || "?"
}

function hottest(list) {
  var m = NaN
  for (var i = 0; i < list.length; i++) if (isNaN(m) || list[i].value > m) m = list[i].value
  return m
}

// Which thermometer the bar shows: "low", "normal", "high" or "alert".
function thermometer(t) {
  if (isNaN(t)) return "normal"
  return t >= HOT ? "alert" : t >= WARM ? "high" : t >= COOL ? "normal" : "low"
}

// "normal", "warm" or "hot" for a temperature in °C.
function level(t) {
  if (isNaN(t)) return "normal"
  return t >= HOT ? "hot" : t >= WARM ? "warm" : "normal"
}

if (typeof module !== "undefined") {
  module.exports = { COOL: COOL, WARM: WARM, HOT: HOT, parse: parse, hottest: hottest, level: level, thermometer: thermometer }
}
