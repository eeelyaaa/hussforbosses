--!nonstrict
-- Moves/sig/z3_t2: Plunder Parrot (m6-creatures-b.md s2), a flyer (Bumble Brute's set) whose tail (Sig, riding Body) trails: the set's `trail` (_geo.lua) sways
-- it +-10 of yaw, lagging 0.12 of a cycle, in the guard, the idles and the walk.
--   idle      the set's, plus the PARROT HEAD-BOB: the head pushes 0.04 H forward and back twice (0.08 s each), twice an idle loop (about every 2 s). Not in the
--             fight guard (TEAM CALL CRS2-10: the guard stays still under a held wind-up, FightBackFx).
--   attack    0.45 s "swoops and pecks with its square beak": 0.00-0.15 it rises 0.1 H, the head pulls back 20, the wings go up and beat; 0.15-0.21 a dive a
--             step forward and 0.06 H down, the head pitching 35 down and pushing 0.1 H forward so the beak lands at the player's chest (impact 0.21 s,
--             strike part Head); 0.33 s FistR jabs 0.25 H (pop 1.2).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: the wings spread, two head-bobs.
local Moves = require(script.Parent.Parent)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local function wings(v, a)
	return { WingL = { r = { 0, 0, -a * v } }, WingR = { r = { 0, 0, a * v } } }
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), FistR = rest() }),
		K(windup - 0.05, "Quad", { Body = { p = { 0, 0.1, 0.04 }, r = { 8, 0, 0 }, s = { 0.97, 1.04, 0.97 } }, Head = { r = { 20, 0, 0 }, p = { 0, 0, 0.03 } } }),
		K(windup, "Quad", { Body = { p = { 0, 0.1, 0.04 }, r = { 8, 0, 0 }, s = { 0.97, 1.04, 0.97 } }, Head = { r = { 20, 0, 0 }, p = { 0, 0, 0.03 } } }),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.03, -0.12 }, r = { -4, 0, 0 } } }),
		K(ti, "Quad", { Body = { p = { 0, -0.06, -0.25 }, r = { -12, 0, 0 } }, Head = { r = { -35, 0, 0 }, p = { 0, 0, -0.1 } } }),
		K(th, "Quad", { Body = { p = { 0, -0.06, -0.25 }, r = { -12, 0, 0 } }, Head = { r = { -30, 0, 0 }, p = { 0, 0, -0.08 } }, FistR = rest() }),
		K(tJ - 0.04, "Quad", { FistR = { r = { 30, 0, 0 }, p = { 0, 0.02, 0.04 } }, Head = { r = { -10, 0, 0 } } }),
		K(tJ, "Quad", { FistR = { p = { 0, 0, -0.25 }, s = 1.2 } }),
		K(endT, "Back", { Body = rest(), Head = rest(), FistR = rest() }),
		K(0, "Quad", wings(0, 0)),
		K(windup, "Quad", wings(1, 50)),
		K(ti, "Quad", wings(-1, 20)),
		K(endT, "Back", wings(0, 0)),
	}
	Lib.flap(keys, 0.03, windup - 0.03, 0.06, function(v)
		return wings(v, 45)
	end)
	return keys
end

local function gloat(t0)
	local function k(t, ease, b, spread)
		local pose = wings(spread and 1 or 0, 70)
		pose.Head = { p = { 0, 0, -0.04 * b } }
		pose.Body = b == 1 and { p = { 0, 0.03, 0 } } or rest()
		return K(t, ease, pose)
	end
	return {
		k(t0, "Quad", 0, false),
		k(t0 + 0.06, "Quad", 1, true),
		k(t0 + 0.12, "Quad", 0, true),
		k(t0 + 0.18, "Quad", 1, true),
		k(t0 + 0.24, "Quad", 0, true),
		k(t0 + 0.35, "Back", 0, false),
	}
end

local pair = Lib.attackPair(strike, gloat, { strike = "Head", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat

-- the head-bob inserted into a copy of a base loop at t0: two pushes, each key on top of the head's own bob at that time
local function headBob(mv, t0)
	for i, dz in ipairs({ -0.04, 0, -0.04, 0 }) do
		local t = t0 + i * 0.08
		local base = Lib.sampleAt(mv, "Head", t) or rest()
		local p = base.p or { 0, 0, 0 }
		table.insert(mv.keys, K(t, "Quad", { Head = { p = { p[1], p[2], p[3] + dz }, r = base.r } }))
	end
	Lib.sorted(mv.keys)
	return mv
end
do
	local set = Moves.get(6, "z3_t2")
	pair.idle = headBob(headBob(Lib.copyMove(set.idle), 0.31), 2.11)
end
return pair
