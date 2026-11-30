--!nonstrict
-- Moves/sig/z4_t5: Glacier Mammoth (m6-creatures-b.md s9), a biped with legs (Timber Bear's `legged` set: the compass walk, feet planted by their lowest corner,
-- M6-MO-FIX-1); Sig = the glowing ice tusks, riding the Head, heavy (sway +-4, lag 0.15: _geo.lua trail).
--   attack    0.45 s "sweeps its glowing ice tusks across the player": 0.00-0.15 the body yaws 45 to its right, the head turns 20 further and lifts 10 (BossFx
--             pulses the tusks' Neon on the wind-up); 0.15-0.21 it yaws back through to 25 the other way with half a step in, the head pitching 20 down so the
--             tusks sweep across at chest height (impact 0.21 s, strike part Sig; BossFx's 4 ice cubes, Effects creatureFx.z4_t5.puff); 0.33 s FistR hammers
--             down (pop 1.2).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: it rears back, trunk up (head pitch +15), the fists pumped.
local Legged = require(script.Parent.Parent.legged)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z4_t5

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	return {
		K(0, "Quad", { Body = rest(), Head = rest(), Sig = rest(), FistR = rest() }),
		K(windup - 0.05, "Quad", { Body = { p = { 0, -0.02, 0.03 }, r = { 0, -45, 0 } }, Head = { r = { 10, -20, 0 } }, Sig = { r = { 6, 0, 0 } } }),
		K(windup, "Quad", { Body = { p = { 0, -0.02, 0.03 }, r = { 0, -45, 0 } }, Head = { r = { 10, -20, 0 } }, Sig = { r = { 6, 0, 0 } } }),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.02, -0.06 }, r = { 0, -10, 0 } }, Head = { r = { -4, -10, 0 } } }),
		K(ti, "Quad", { Body = { p = { 0, 0, -0.15 }, r = { 0, 25, 0 } }, Head = { r = { -20, 10, 0 } }, Sig = { r = { -6, 0, 4 }, s = 1.1 } }),
		K(th, "Quad", { Body = { p = { 0, 0, -0.15 }, r = { 0, 25, 0 } }, Head = { r = { -16, 10, 0 } }, Sig = { r = { 4, 0, -3 } }, FistR = rest() }),
		K(tJ - 0.04, "Quad", { Body = { p = { 0, 0, -0.15 }, r = { 0, 8, 0 } }, FistR = { r = { 95, 0, 0 }, p = { 0, 0.06, 0.03 } } }),
		K(tJ, "Quad", { FistR = { r = { 10, 0, 0 }, p = { 0, -0.04, -0.15 }, s = 1.2 }, Head = { r = { -6, 0, 0 } } }),
		K(endT, "Back", { Body = rest(), Head = rest(), Sig = rest(), FistR = rest() }),
	}
end

local function gloat(t0)
	local keys = Legged.gloat(geo, t0)
	for _, k in ipairs(keys) do
		local last = math.abs(k.t - (t0 + 0.35)) < 1e-6 or math.abs(k.t - t0) < 1e-6
		k.pose.Head = last and rest() or { r = { 15, 0, 0 } }
		if not last and k.pose.Body then
			local p = k.pose.Body.p or { 0, 0, 0 }
			k.pose.Body = { p = p, r = { 6, 0, 0 }, s = k.pose.Body.s }
		end
	end
	return keys
end

local pair = Lib.attackPair(strike, gloat, { strike = "Sig", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat
Legged.finish(pair, geo)
-- the guard: the legged set's with HALF the bounce (the sheet's "slow heavy bounce"; a held wind-up rides on it and reads still, FightBackFx)
do
	local set = require(script.Parent.Parent).get(1, "z4_t5")
	local g = Lib.copyMove(set.guard)
	for _, k in ipairs(g.keys) do
		local b = k.pose.Body
		if b and b.p then
			k.pose.Body = { p = { b.p[1], b.p[2] * 0.5, b.p[3] }, r = b.r, s = b.s }
		end
	end
	pair.guard = g
end
return pair
