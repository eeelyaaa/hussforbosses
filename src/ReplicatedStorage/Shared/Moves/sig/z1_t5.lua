--!nonstrict
-- Moves/sig/z1_t5: Timber Bear's signature, "raises both log forearms and hammers them down together" (m6-creatures-a.md s4). One beat, both arms.
--   attack    0.45 s: 0.00 to 0.15 both logs are raised over the head (100 degrees past the guard) and the body leans back 6 and dips; the mantle (Sig) squashes
--             to 0.95; 0.15 to 0.21 both logs slam down to 0.3 H in front (80 degrees below the guard, pop 1.2 wide) as the body slides a step in; the mantle jumps
--             0.05 H on the impact frame (0.21 s); held to 0.27, back to guard by 0.45.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up (impact 0.26), then the 0.35 s gloat (the logs pumped, the mantle flopping).
-- A log is scaled wide and deep, never tall (a taller arm would reach the pad). The mantle rides the Body, so it is keyed on its own.
local Legged = require(script.Parent.Parent.legged)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z1_t5

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local keys = Lib.strikeBody(windup)
	local raised = { r = { 100, 0, 0 }, p = { 0, 0.06, 0.05 } }
	local slam = { r = { -80, 0, 0 }, s = { 1.2, 1, 1.2 } }
	for _, f in ipairs({ "FistL", "FistR" }) do
		table.insert(keys, K(0, "Quad", { [f] = rest() }))
		table.insert(keys, K(windup - 0.05, "Quad", { [f] = raised }))
		table.insert(keys, K(windup, "Quad", { [f] = raised }))
		table.insert(keys, K(ti, "Quad", { [f] = slam }))
		table.insert(keys, K(th, "Quad", { [f] = slam }))
		table.insert(keys, K(endT, "Back", { [f] = rest() }))
	end
	table.insert(keys, K(0, "Quad", { Sig = rest() }))
	table.insert(keys, K(windup - 0.05, "Quad", { Sig = { s = { 1, 0.95, 1 } } }))
	table.insert(keys, K(windup, "Quad", { Sig = { s = { 1, 0.95, 1 } } }))
	table.insert(keys, K(ti, "Quad", { Sig = { p = { 0, 0.05, 0 }, s = 1 } }))
	table.insert(keys, K(th, "Quad", { Sig = { p = { 0, 0.05, 0 } } }))
	table.insert(keys, K(th + 0.08, "Quad", { Sig = { p = { 0, -0.01, 0 }, s = { 1.04, 0.95, 1.04 } } }))
	table.insert(keys, K(endT, "Back", { Sig = rest(), Body = rest(), Head = rest() }))
	return keys
end

local pair = Lib.attackPair(strike, function(t0)
	return Legged.gloat(geo, t0)
end, { strike = "FistR" })
return Legged.finish(pair, geo)
