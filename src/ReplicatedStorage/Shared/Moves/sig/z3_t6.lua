--!nonstrict
-- Moves/sig/z3_t6: Tidal Kraken (m6-creatures-b.md s5), a tentacled floater (Moves/floater.lua) with FOUR fists: FistL2 / FistR2, the lower arms, move as the
-- upper pair with the opposite phase in every loop (the set does that); its skirt is heavy (legsLag 0.15). No Sig group (the crown is on Body).
--   attack    0.45 s "pummels with its four arms, one fist after another": 0.00-0.15 all four fists draw back (+40, back 0.05 H), the mantle leans back 8 (BossFx's
--             wind-up pulse); then a drum roll: FistR lands at 0.21 s (the heart breaks, pop 1.2), FistL2 at 0.27, FistL at 0.33 (the second beat), FistR2 at
--             0.39, each out 0.2 H at chest height; back by 0.45 (the last heart's roll is 0.05 s later throughout).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: it drums all four fists on its own mantle top, two rounds.
local Floater = require(script.Parent.Parent.floater)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z3_t6
local ORDER = { "FistR", "FistL2", "FistL", "FistR2" }

local function strike(windup, endT)
	local ti = windup + 0.06
	local back = { r = { 40, 0, 0 }, p = { 0, 0.02, 0.05 } }
	local out = { p = { 0, 0.02, -0.2 }, r = { -10, 0, 0 }, s = 1.2 }
	local keys = {}
	for i, f in ipairs(ORDER) do
		local t = ti + (i - 1) * 0.06
		table.insert(keys, K(0, "Quad", { [f] = rest() }))
		table.insert(keys, K(windup - 0.05, "Quad", { [f] = back }))
		table.insert(keys, K(windup, "Quad", { [f] = back }))
		if t - 0.03 > windup + 1e-6 then
			table.insert(keys, K(t - 0.03, "Quad", { [f] = { r = { 50, 0, 0 }, p = { 0, 0.03, 0.06 } } }))
		end
		table.insert(keys, K(t, "Quad", { [f] = out }))
		table.insert(keys, K(math.min(t + 0.04, endT - 0.01), "Quad", { [f] = { p = { 0, 0, -0.12 }, r = { 0, 0, 0 } } }))
		table.insert(keys, K(endT, "Back", { [f] = rest() }))
	end
	-- the body: leans back on the wind-up, rocks forward a little with each blow
	table.insert(keys, K(0, "Quad", { Body = rest(), Head = rest(), Legs = rest() }))
	table.insert(keys, K(windup - 0.05, "Quad", { Body = { p = { 0, 0.02, 0.03 }, r = { 8, 0, 0 } }, Head = { r = { 6, 0, 0 } }, Legs = Floater.legs(1) }))
	table.insert(keys, K(windup, "Quad", { Body = { p = { 0, 0.02, 0.03 }, r = { 8, 0, 0 } }, Head = { r = { 6, 0, 0 } }, Legs = Floater.legs(1) }))
	for i = 1, 4 do
		local t = ti + (i - 1) * 0.06
		local side = (i % 2 == 1) and 1 or -1
		table.insert(keys, K(t + 0.015, "Quad", { Body = { p = { 0, 0, -0.1 }, r = { -5, 4 * side, 0 } }, Head = { r = { -4, -3 * side, 0 } }, Legs = Floater.legs(-side) }))
	end
	table.insert(keys, K(endT, "Back", { Body = rest(), Head = rest(), Legs = rest() }))
	return keys
end

-- the gloat at t0 (0.35 s): all four fists drum on the mantle top, the pairs alternating, two rounds
local function gloat(t0)
	local up, drum = { r = { 150, 0, 0 }, p = { 0, 0.06, 0.04 } }, { r = { 120, 0, 0 }, p = { 0, 0.03, 0.04 } }
	local function k(t, ease, a, b, body)
		return K(t, ease, { FistL = a, FistR = a, FistL2 = b, FistR2 = b, Body = body })
	end
	return {
		k(t0, "Quad", rest(), rest(), rest()),
		k(t0 + 0.06, "Quad", drum, up, { p = { 0, 0.02, 0 } }),
		k(t0 + 0.12, "Quad", up, drum, rest()),
		k(t0 + 0.18, "Quad", drum, up, { p = { 0, 0.02, 0 } }),
		k(t0 + 0.24, "Quad", up, drum, rest()),
		k(t0 + 0.35, "Back", rest(), rest(), rest()),
	}
end

local pair = Lib.attackPair(strike, gloat, { strike = "FistR", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat
return pair
