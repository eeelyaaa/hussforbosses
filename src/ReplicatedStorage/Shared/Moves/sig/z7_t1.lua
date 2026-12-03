--!nonstrict
-- Moves/sig/z7_t1: Nip Raptor (m7-zone7-creatures.md; M75-MOVES), a biped with legs (Timber Bear's `legged` set: the compass walk, feet planted by their lowest
-- corner; _geo7.lua carries the real pivots and boxes). Personality: TWO SNAPS, THEN A FOOT-SCRATCH.
--   idle      6.0 s, the bob plus: at 1.0 s the head snaps down twice (0.07 s a snap), at 3.2 s the right foot comes up and scratches the head (4 quick scrapes, the
--             head tilting into it), the body leaning a little the other way, back at 4.4 s. halfIdle: the two snaps only (1.5 s and 4.5 s).
--   attack    0.45 s "snap-snap with the head, then a fist jab": 0.00-0.15 rears back (body leans 8, head cocked up 25, a foot back); 0.15-0.21 a half step in and the
--             head snaps down 35 (impact 0.21 s, strike part Head, BossFx puff); 0.24 s it draws back 5 and snaps again; 0.33 s the right fist jabs (impact 2, pop 1.2).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the biped's gloat (the legged set's two pumps).
local Legged = require(script.Parent.Parent.legged)
local Geo = require(script.Parent.Parent._geo7)
local Lib = require(script.Parent.Parent._lib)
local Z = require(script.Parent.Parent._z7)
local K, rest, R = Lib.K, Lib.rest, Z.R

local geo = Geo.z7_t1
local G = 60 -- the guard's arm angle (biped.lua): an overlay's arm angle is written abs - G
local function arm(abs, p, s)
	return { r = { abs - G, 0, 0 }, p = p, s = s }
end

local function strike(windup, endT)
	local ti, th, tJ = windup + 0.06, windup + 0.12, windup + 0.18
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest(), LegL = rest(), LegR = rest() }),
		-- rears back: weight on the heels, head cocked up, the left foot drawn back
		K(windup - 0.05, "Quad", {
			Body = { p = { 0, -0.02, 0.05 }, r = { 8, 0, 0 } }, Head = { r = { 25, 0, 0 } }, LegL = R(-18), FistR = arm(75, { 0, 0.03, 0.02 }),
		}),
		K(windup, "Quad", {
			Body = { p = { 0, -0.02, 0.05 }, r = { 8, 0, 0 } }, Head = { r = { 25, 0, 0 } }, LegL = R(-18), FistR = arm(75, { 0, 0.03, 0.02 }),
		}),
		-- the first snap: a half step in, the head down 35
		K(ti, "Quad", {
			Body = { p = { 0, 0, -0.14 }, r = { -6, 0, 0 }, s = { 1.04, 0.96, 1.04 } }, Head = { r = { -35, 0, 0 }, p = { 0, -0.02, -0.09 } },
			LegL = R(22), LegR = R(-8), FistR = arm(70, { 0, 0, -0.04 }),
		}),
		-- draws back 5, snaps again
		K(ti + 0.03, "Quad", { Head = { r = { 5, 0, 0 }, p = { 0, 0, -0.02 } } }),
		K(th, "Quad", { Head = { r = { -35, 0, 0 }, p = { 0, -0.02, -0.09 } } }),
		-- the fist jab, the second beat
		K(tJ - 0.04, "Quad", { FistR = arm(75, { 0, 0.02, 0.02 }), Head = { r = { -10, 0, 0 } } }),
		K(tJ, "Quad", { FistR = arm(92, { 0, 0, -0.2 }, 1.2) }),
		K(endT, "Back", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest(), LegL = rest(), LegR = rest() }),
	}
	return Lib.sorted(keys)
end

local pair = Lib.attackPair(strike, function(t0)
	return Legged.gloat(geo, t0)
end, { strike = "Head", second = true })
pair.gloat = { length = 0.35, keys = Legged.gloat(geo, 0) }
pair.cheer = pair.gloat

-- the two snaps (Head only): down 22 and back, twice, 0.07 s a half
local function snaps(t)
	return {
		{ t, "Quad", { Head = R(-22) } }, { t + 0.07, "Quad", { Head = R(4) } },
		{ t + 0.14, "Quad", { Head = R(-22) } }, { t + 0.21, "Quad", { Head = rest() } },
	}
end
do
	local extra = snaps(1.0)
	-- THE SCRATCH: the right foot comes up (the hanging leg swings forward 62), four scrapes, the head tilts into it, the body leans away
	table.insert(extra, { 3.2, "Quad", { LegR = R(62), Head = R(0, 0, 12), Body = R(0, 0, -3) } })
	for i = 0, 3 do
		table.insert(extra, { 3.45 + i * 0.2, "Quad", { LegR = R(50) } })
		table.insert(extra, { 3.55 + i * 0.2, "Quad", { LegR = R(64) } })
	end
	table.insert(extra, { 4.4, "Quad", { LegR = rest(), Head = rest(), Body = rest() } })
	pair.idle = Z.idle(0.03, extra, { "LegR" })
	local half = snaps(1.5)
	for _, e in ipairs(snaps(4.5)) do
		table.insert(half, e)
	end
	pair.halfIdle = Z.idle(0.015, half)
end
return pair
