--!nonstrict
-- Moves/sig/z5_t3: Coal Boar (m6-creatures-c.md s3), a charger (Headbutt Ram's set: the diagonal-pair walk with the hooves planted by their lowest corner, the pad
-- extras); Sig = the bristle mane, riding the Body, a trailing part (charger.lua: pitch +-6 against the bob, lagging 0.12). Personality: THE HOTHEAD.
--   guard     3.0 s (three rings of the charger's 1.0 s hop): head down 15, and every 1.5 s THE SNORT: a front hoof paws (0.15 s), the head jerks up 6 as it lands
--             (0.30 s / 1.80 s: BossFx bursts 3 ash cubes from the snout there, Config.BossFx.LOOP_PUFF.z5_t3), the mane bristles to 1.15 for 0.15 s.
--   attack    0.45 s "snorts and gores upward with its curved tusks": 0.00-0.15 a snort (the mane bristles, BossFx's burst on the wind-up), the head drops 25, the body
--             sinks 0.03 H and draws back half a step; 0.15-0.21 the rush (0.25 H) and the head tosses up 35 so the tusk tips sweep up through the player's chest (impact
--             0.21 s, strike part Head); 0.33 s the front hoof (FistR) punches.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: two snorts (the head jerks, the mane bristles), the head tossing twice.
local Charger = require(script.Parent.Parent.charger)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local function head(r, p)
	return { r = { r, 0, 0 }, p = p }
end
local function leg(r)
	return { r = { r, 0, 0 } }
end
local BRISTLE = { s = { 1.15, 1.15, 1.15 } }

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tBop = ti + 0.12
	local crouch = { p = { 0, -0.03, 0.1 }, s = { 1.06, 0.94, 1.06 } }
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), Sig = rest() }),
		-- the snort: the head jerks up, the mane bristles, then the head drops 25
		K(0.04, "Quad", { Head = head(6), Sig = BRISTLE }),
		K(windup - 0.05, "Quad", { Body = crouch, Head = head(-25), Sig = BRISTLE }),
		K(windup, "Quad", { Body = crouch, Head = head(-25), Sig = { s = { 1.1, 1.1, 1.1 } } }),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.02, -0.08 }, s = { 0.98, 1.03, 0.98 } }, Head = head(-15) }),
		-- the rush lands and the head tosses up 35 from the guard (the tusk tips sweeping up through the chest)
		K(ti, "Quad", { Body = { p = { 0, 0, -0.25 }, s = { 1.06, 0.94, 1.06 } }, Head = head(35, { 0, 0.02, -0.08 }), Sig = { r = { -8, 0, 0 } } }),
		K(th, "Quad", { Body = { p = { 0, 0, -0.25 }, s = { 1.04, 0.96, 1.04 } }, Head = head(28, { 0, 0.01, -0.06 }), Sig = { r = { 4, 0, 0 } } }),
		K(endT, "Back", { Body = rest(), Head = rest(), Sig = rest() }),
	}
	-- the front hoof paws once in the wind-up (turned about the shoulder: the hoof lifts, never sinks), then punches as the second beat
	table.insert(keys, K(0, "Quad", { FistR = rest() }))
	table.insert(keys, K(0.05, "Quad", { FistR = leg(32) }))
	table.insert(keys, K(windup - 0.02, "Quad", { FistR = rest() }))
	table.insert(keys, K(tBop - 0.06, "Quad", { FistR = leg(10) }))
	table.insert(keys, K(tBop, "Quad", { FistR = { r = { 48, 0, 0 }, p = { 0, 0, -0.04 }, s = { 1.2, 1, 1.2 } } }))
	table.insert(keys, K(endT, "Back", { FistR = rest() }))
	-- the hind legs push off through the rush
	table.insert(keys, K(0, "Quad", { LegL = rest(), LegR = rest() }))
	table.insert(keys, K(windup, "Quad", { LegL = leg(-12), LegR = leg(-12) }))
	table.insert(keys, K(ti, "Quad", { LegL = leg(16), LegR = leg(16) }))
	table.insert(keys, K(endT, "Back", { LegL = rest(), LegR = rest() }))
	return Lib.sorted(keys)
end

-- the gloat at t0: snort (head jerk + bristle), toss, snort, toss
local function gloat(t0)
	return {
		K(t0, "Quad", { Head = rest(), Sig = rest(), Body = rest() }),
		K(t0 + 0.04, "Quad", { Head = head(8), Sig = BRISTLE, Body = { p = { 0, 0.01, 0 } } }),
		K(t0 + 0.1, "Quad", { Head = head(30), Sig = { s = { 1.08, 1.08, 1.08 } }, Body = rest() }),
		K(t0 + 0.16, "Quad", { Head = head(-10), Sig = rest() }),
		K(t0 + 0.2, "Quad", { Head = head(8), Sig = BRISTLE, Body = { p = { 0, 0.01, 0 } } }),
		K(t0 + 0.26, "Quad", { Head = head(30), Sig = { s = { 1.08, 1.08, 1.08 } }, Body = rest() }),
		K(t0 + 0.35, "Back", { Head = rest(), Sig = rest(), Body = rest() }),
	}
end

local pair = Lib.attackPair(strike, gloat, { strike = "Head", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat

-- the guard (3.0 s): the charger's head-down guard with a hop each ring, and two snorts
do
	local G = Charger.GUARD_HEAD
	local keys = {}
	for c = 0, 2 do
		local t = c * 1.0
		table.insert(keys, K(t + 0.5, "Sine", { Body = { p = { 0, 0.02, 0 } } }))
		table.insert(keys, K(t + 1.0, "Sine", { Body = rest() }))
	end
	table.insert(keys, K(0, "Sine", { Body = rest(), Head = head(G), FistR = rest(), Sig = rest() }))
	for _, t in ipairs({ 0, 1.5 }) do
		table.insert(keys, K(t + 0.15, "Quad", { FistR = leg(28), Head = head(G - 3) }))
		table.insert(keys, K(t + 0.3, "Quad", { FistR = rest(), Head = head(G + 6, { 0, 0.005, 0 }), Sig = BRISTLE }))
		table.insert(keys, K(t + 0.45, "Quad", { Head = head(G), Sig = { r = { -4, 0, 0 } } }))
		table.insert(keys, K(t + 0.75, "Sine", { Sig = rest() }))
	end
	table.insert(keys, K(3.0, "Sine", { Head = head(G), FistR = rest(), Sig = rest() }))
	pair.guard = { length = 3.0, loop = true, blendIn = 0.12, keys = Lib.sorted(Lib.mergeSameTime(keys)) }
end
return pair
