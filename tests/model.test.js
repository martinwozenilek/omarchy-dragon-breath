const assert = require("assert")
const M = require("../Model.js")

// A Surface Laptop 8 sample (channels out of order, labels repeating)
const r = M.parse("fan\t0\nec\t10\tI_RTS2\t30200\nec\t1\tI_RTS1\t30500\nec\t9\tI_RTS1\t27300\nec\t2\tI_RTS2\t32500\ncpu\t36800\necprof\tlow-power\n")
assert.strictEqual(r.cpu, 36.8)
assert.strictEqual(r.fan, 0)
assert.strictEqual(r.ecProfile, "low-power")
assert.deepStrictEqual(r.ec.map(e => e.label), ["I_RTS1", "I_RTS2", "I_RTS1 (2)", "I_RTS2 (2)"])
assert.strictEqual(M.hottest(r.ec), 32.5)

// Other machines: no EC, no fan, no CPU sensor
const n = M.parse("cpu\t0\n")
assert.ok(isNaN(n.cpu) && isNaN(n.fan) && n.ec.length === 0 && n.ecProfile === "")
assert.ok(isNaN(M.hottest([])))

// Junk and markup-shaped input stays harmless
const j = M.parse("ec\t3\t<img src=x>\t41000\necprof\t<b>x</b>\ncpu\tabc\nfan\t-5\nec\t4\tA\t99999999\n")
assert.strictEqual(j.ec.length, 1)
assert.strictEqual(j.ec[0].label, "img srcx")
assert.strictEqual(j.ecProfile, "")
assert.ok(isNaN(j.cpu) && isNaN(j.fan))

// Levels
assert.strictEqual(M.level(79.9), "normal")
assert.strictEqual(M.level(80), "warm")
assert.strictEqual(M.level(90), "hot")
assert.strictEqual(M.level(NaN), "normal")
// Bar thermometer
assert.strictEqual(M.thermometer(37), "low")
assert.strictEqual(M.thermometer(50), "normal")
assert.strictEqual(M.thermometer(80), "high")
assert.strictEqual(M.thermometer(90), "alert")
assert.strictEqual(M.thermometer(NaN), "normal")
console.log("model tests passed")
