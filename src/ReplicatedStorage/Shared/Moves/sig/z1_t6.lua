--!nonstrict
-- Moves/sig/z1_t6: Bloom Stag's signature, "lowers its flowering antlers and shoves, then a gold hoof-fist jab" (m6-creatures-a.md s5).
--   attack    0.45 s: 0.00 to 0.15 the head and antlers pitch back 15 and the body dips (the antlers rock a further 8 and settle late); 0.15 to 0.21 the body
--             slides a step in as the head pitches 35 down, the antlers whipping 8 past it, so they land at the player's chest on the impact frame (0.21 s: the
--             impact star is at the antlers, the strike part is Sig); FistR jabs out 0.25 H 0.12 s later (0.33 s, pop 1.2); back to guard by 0.45.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up (impact 0.26, jab 0.38), then the 0.35 s gloat.
-- The antlers (Sig) ride the Head, keyed in its frame (Legged.finish makes them flat, interpolating the head between its own keys).
local Legged = require(script.Parent.Parent.legged)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z1_t6

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	local keys = Lib.strikeBody(windup)
	for _, k in ipairs(keys) do
		k.pose.Head = nil -- the head's own keys are below (pitched back 15, then 35 down)
	end
	table.insert(keys, K(0, "Quad", { Head = rest(), Sig = rest(), FistR = rest() }))
	table.insert(keys, K(windup - 0.05, "Quad", { Head = { r = { 15, 0, 0 } }, Sig = { r = { 8, 0, 0 } } }))
	table.insert(keys, K(windup, "Quad", { Head = { r = { 15, 0, 0 } }, Sig = { r = { 8, 0, 0 } } }))
	table.insert(keys, K(ti, "Quad", { Head = { r = { -35, 0, 0 } }, Sig = { r = { -8, 0, 0 } } }))
	table.insert(keys, K(th, "Quad", { Head = { r = { -35, 0, 0 } }, Sig = { r = { -8, 0, 0 } } }))
	table.insert(keys, K(th + 0.08, "Quad", { Sig = { r = { 4, 0, 3 } } }))
	local back = { r = { -25, 0, 0 }, p = { 0, 0, 0.05 } }
	local out = { p = { 0, 0, -0.25 }, s = 1.2 }
	table.insert(keys, K(th, "Quad", { FistR = rest() }))
	table.insert(keys, K(tJ - 0.04, "Quad", { FistR = back }))
	table.insert(keys, K(tJ, "Quad", { FistR = out }))
	table.insert(keys, K(endT, "Back", { Head = rest(), Sig = rest(), FistR = rest(), Body = rest() }))
	return keys
end

local pair = Lib.attackPair(strike, function(t0)
	return Legged.gloat(geo, t0)
end, { strike = "Sig", second = true })
return Legged.finish(pair, geo)
