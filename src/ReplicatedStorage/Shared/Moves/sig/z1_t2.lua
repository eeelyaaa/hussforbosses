--!nonstrict
-- Moves/sig/z1_t2: Bop Bunny's signature, "a quick hop and a fast one-two jab, its bent ear flopping" (m6-creatures-a.md s1).
--   attack    0.45 s: 0.00 to 0.15 the body dips 0.05 H and the right fist draws back past the chin (-35 and 0.06 H back); the hop (0.15 to 0.21) lands on the
--             impact frame at 0.21 s with FistR out 0.25 H (pop 1.2); FistL follows 0.12 s later (0.33 s, the second beat). The bent ear whips up 40 degrees on
--             the hop and flops back with two decaying swings (+25, -10, +5, rest).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up (impact 0.26, FistL 0.38), then the 0.35 s gloat (both fists pumped, the ear flops).
-- The ear (Sig) rides the Head and is keyed in the Head's frame; Legged.finish makes it flat (the head's nod included).
local Legged = require(script.Parent.Parent.legged)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z1_t2

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tL = ti + 0.12
	local keys = Lib.strikeBody(windup)
	local back = { r = { -35, 0, 0 }, p = { 0, 0, 0.06 } }
	local out = { p = { 0, 0, -0.25 }, s = 1.2 }
	table.insert(keys, K(0, "Quad", { FistR = rest(), FistL = rest(), Sig = rest() }))
	table.insert(keys, K(windup - 0.05, "Quad", { FistR = back, Sig = { r = { 0, 0, -15 } } }))
	table.insert(keys, K(windup, "Quad", { FistR = back }))
	table.insert(keys, K(windup + 0.03, "Quad", { Sig = { r = { 0, 0, -40 } } }))
	table.insert(keys, K(ti, "Quad", { FistR = out }))
	table.insert(keys, K(th, "Quad", { FistR = out }))
	table.insert(keys, K(th + 0.02, "Quad", { FistR = rest() }))
	table.insert(keys, K(tL - 0.04, "Quad", { FistL = rest() }))
	table.insert(keys, K(tL, "Quad", { FistL = out }))
	table.insert(keys, K(ti + 0.05, "Quad", { Sig = { r = { 0, 0, 25 } } }))
	table.insert(keys, K(ti + 0.12 + 0.01, "Quad", { Sig = { r = { 0, 0, -10 } } }))
	table.insert(keys, K(ti + 0.2, "Quad", { Sig = { r = { 0, 0, 5 } } }))
	table.insert(keys, K(endT, "Back", { FistR = rest(), FistL = rest(), Sig = rest(), Body = rest(), Head = rest() }))
	return keys
end

local pair = Lib.attackPair(strike, function(t0)
	return Legged.gloat(geo, t0)
end, { strike = "FistR", second = true })
return Legged.finish(pair, geo)
