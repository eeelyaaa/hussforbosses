--!nonstrict
-- Moves/sig/z5_t6: Magma Hydra (m6-creatures-c.md s5), a rearing swayer on its coils (swayer.lua: the glide walk, the pad extras). Upper = the thick body rising from
-- the coils; Head = the MIDDLE head (red, the chief); FistL (orange, the hothead) and FistR (gold, the sneak) = the OUTER HEADS, riding Upper with the middle one
-- (Lib.expand makes them flat). The outer heads trail: they follow Upper's sway lagging 0.12 of a cycle, +-6 degrees of yaw. Personality: THE HEADS BICKER.
--   guard     the swayer's sway (Body +-6 on a 1.0 s Sine, a 0.02 H hop at each ring), Upper countering 2, the outer heads weaving (yaw +-6 lagging 0.12, pitch +-3).
--   idle      the swayer's bob and sway, plus THE BICKER twice a loop (every 3.6 s): the outer heads turn 25 in toward each other (0.06 s) and snap at each other twice
--             (pitch 8 down, 0.06 s), the gold one a beat late (the sneak); the middle head pitches 12 down at them (0.06 s) and they snap back out.
--   pad2      the bicker as a pad extra: three snaps, then the chief butts both apart (a 10 degree head shake).
--   attack    0.45 s "the middle head roars; the two outer heads strike one after the other": 0.00-0.15 Upper rears back 20, the middle head pitches up 20 (the roar), the
--             outer heads draw back (pitch +30); 0.15-0.21 a lunge of 0.2 H and FistR (gold) strikes 0.25 H to the player's chest (impact 0.21 s, strike part FistR,
--             pop 1.1: it carries a face); 0.33 s FistL (orange) strikes.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: all three heads up, roaring, the middle crest shaking (roll +-6).
local Swayer = require(script.Parent.Parent.swayer)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest, merge = Lib.K, Lib.rest, Lib.merge

local geo = Geo.creatures.z5_t6
local NEST = Swayer.nestOf(geo)

local function up(ux, hx, fl, fr)
	return { Upper = { r = { ux, 0, 0 } }, Head = { r = hx }, FistL = fl or rest(), FistR = fr or rest() }
end
local function hr(x, y, z)
	return { x or 0, y or 0, z or 0 }
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local t2 = ti + 0.12
	local back = { r = { 30, 0, 0 }, p = { 0, 0.02, 0.04 } }
	local lunge = { p = { 0, 0, -0.2 }, s = { 1.05, 0.95, 1.05 } }
	local keys = {
		K(0, "Quad", merge({ Body = rest() }, up(0, hr()))),
		K(windup - 0.05, "Quad", merge({ Body = { p = { 0, -0.02, 0.05 }, s = { 1.04, 0.96, 1.04 } } }, up(20, hr(20), back, back))),
		K(windup, "Quad", merge({ Body = { p = { 0, -0.02, 0.05 }, s = { 1.04, 0.96, 1.04 } } }, up(20, hr(22, 0, 3), back, back))),
		K(windup + 0.03, "Quad", merge({ Body = { p = { 0, 0.02, -0.1 } } }, up(4, hr(10), back, { r = { 0, 0, 0 } }))),
		-- the gold head strikes first, the orange one still drawn back
		K(ti, "Quad", merge({ Body = lunge }, up(-12, hr(-4), back, { r = { -15, 8, 0 }, p = { 0, -0.02, -0.25 }, s = 1.1 }))),
		K(th, "Quad", merge({ Body = lunge }, up(-12, hr(-4), { r = { 20, 0, 0 } }, { r = { -10, 6, 0 }, p = { 0, -0.01, -0.18 }, s = 1.05 }))),
		K(t2, "Quad", merge({ Body = lunge }, up(-12, hr(-6), { r = { -15, -8, 0 }, p = { 0, -0.02, -0.25 }, s = 1.1 }, { r = { 0, 0, 0 } }))),
		K(t2 + 0.05, "Quad", merge({ Body = lunge }, up(-10, hr(-4), { r = { -10, -6, 0 }, p = { 0, -0.01, -0.18 }, s = 1.05 }, rest()))),
		K(endT, "Back", merge({ Body = rest() }, up(0, hr()))),
	}
	return Lib.expand(Lib.sorted(keys), geo, NEST)
end

-- the gloat at t0: all three heads up and roaring, the crest shaking
local function gloat(t0)
	local outer = { r = { 35, 0, 0 } }
	return Lib.expand({
		K(t0, "Quad", merge({ Body = rest() }, up(0, hr()))),
		K(t0 + 0.07, "Quad", merge({ Body = { p = { 0, 0.02, 0 } } }, up(10, hr(25, 0, 6), outer, outer))),
		K(t0 + 0.13, "Quad", up(10, hr(28, 0, -6), outer, outer)),
		K(t0 + 0.19, "Quad", up(10, hr(25, 0, 6), { r = { 30, 0, -6 } }, { r = { 30, 0, 6 } })),
		K(t0 + 0.25, "Quad", up(10, hr(28, 0, -6), outer, outer)),
		K(t0 + 0.35, "Back", merge({ Body = rest() }, up(0, hr()))),
	}, geo, NEST)
end

local pair = Lib.attackPair(strike, gloat, { strike = "FistR", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat

-- THE BICKER at t0 (keys authored on top of the loop's own pose at that time: `on(t)` gives the loop's Body/Upper/Head pose, so the bob and sway carry on under it).
-- FistL (at -x) turns in to +x with a negative yaw, FistR the other way.
local function bicker(t0, snaps)
	local seq = {
		{ 0, hr(), 0, 0, 0, 0 },
		{ 0.06, hr(), -25, 0, 25, 0 },
		{ 0.12, hr(), -25, -8, 25, 0 },
		{ 0.15, hr(), -25, 0, 25, -8 },
		{ 0.21, hr(), -25, -8, 25, 0 },
		{ 0.24, hr(), -25, 0, 25, -8 },
	}
	local tEnd = 0.24
	if snaps == 3 then
		table.insert(seq, { 0.3, hr(), -25, -8, 25, 0 })
		table.insert(seq, { 0.33, hr(), -25, 0, 25, -8 })
		tEnd = 0.33
	end
	-- the chief: its head pitches 12 down at them in 0.06 s and they snap back out (past rest, then settle)
	table.insert(seq, { tEnd + 0.06, hr(-12, 0, snaps == 3 and 10 or 0), -10, 4, 10, 4 })
	table.insert(seq, { tEnd + 0.12, hr(-8, 0, snaps == 3 and -10 or 0), 12, 0, -12, 0 })
	table.insert(seq, { tEnd + 0.4, hr(), 0, 0, 0, 0 })
	local keys = {}
	for _, s in ipairs(seq) do
		table.insert(keys, K(t0 + s[1], "Quad", {
			Upper = rest(), Head = { r = s[2] }, FistL = { r = { s[4], s[3], 0 } }, FistR = { r = { s[6], s[5], 0 } },
		}))
	end
	return keys, t0 + tEnd + 0.4
end

-- the idle: the swayer's (built for this row), its Head keys carrying the bob, plus two bickers. The swayer's idle keys the Head only for the bob (p) and the fists
-- only for the jab triplets: inside a bicker window those are dropped and the bicker's keys carry the bob's Head p at their times.
do
	local set = Swayer.build(geo)
	local idle = Lib.copyMove(set.idle)
	for _, t0 in ipairs({ 0.8, 4.4 }) do
		local keys, t1 = bicker(t0, 2)
		for _, k in ipairs(keys) do
			local b = Lib.sampleAt(idle, "Head", k.t)
			k.pose.Head.p = b and b.p or { 0, 0, 0 }
		end
		for i = #idle.keys, 1, -1 do
			local k = idle.keys[i]
			if k.t > t0 - 1e-6 and k.t < t1 + 1e-6 then
				k.pose.Head, k.pose.FistL, k.pose.FistR, k.pose.Upper = nil, nil, nil, nil
				if next(k.pose) == nil then
					table.remove(idle.keys, i)
				end
			end
		end
		for _, k in ipairs(Lib.expand(keys, geo, NEST)) do
			table.insert(idle.keys, k)
		end
	end
	idle.keys = Lib.sorted(Lib.mergeSameTime(idle.keys))
	pair.idle = idle

	-- pad2 (an overlay on the half idle): the long bicker, three snaps, the chief shaking them apart
	local keys = bicker(0.2, 3)
	table.insert(keys, 1, K(0, "Quad", merge({ Body = rest() }, up(0, hr()))))
	table.insert(keys, K(1.4, "Quad", merge({ Body = rest() }, up(0, hr()))))
	pair.pad2 = { length = 1.4, keys = Lib.expand(Lib.sorted(keys), geo, NEST) }
end

-- the guard: the swayer's sway (Body r.z +6 -> -6 -> +6 on 1.0 s, a 0.02 H hop at 0.5), Upper countering 2, the outer heads weaving and lagging the sway 0.12 of a
-- cycle (yaw +-6), a little pitch with the hop. Sampled 12 times (Linear between), the heads made flat on Upper.
pair.guard = {
	length = 1.0, loop = true, blendIn = 0.12,
	keys = Lib.expand(Lib.cycle(12, function(ph)
		local c = Lib.cos(ph, 1)
		local lagS = Lib.sin(ph, 1, 0.12)
		local bob = 0.5 - 0.5 * c
		return {
			Body = { r = { 0, 0, 6 * c }, p = { 0, 0.02 * bob, 0 } },
			Upper = { r = { 0, 0, -2 * c } },
			Head = { r = { -2 * bob, 0, 0 } },
			FistL = { r = { 3 * Lib.sin(ph, 2, 0.12), 6 * lagS, 0 }, p = { 0, 0.02, -0.02 } },
			FistR = { r = { 3 * Lib.sin(ph, 2, 0.12), 6 * lagS, 0 }, p = { 0, 0.02, -0.02 } },
		}
	end), geo, NEST),
}
return pair
