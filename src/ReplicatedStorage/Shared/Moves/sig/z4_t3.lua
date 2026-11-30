--!nonstrict
-- Moves/sig/z4_t3: Flurry Fox (m6-creatures-b.md s8), the scorpion's rig (tailed.lua's guard, walk and pad extras; its _geo.lua row carries the scorpion's
-- guard and the fox's own pivots, which are the scorpion's x 26/28 within 0.02 H). The brush (TailB) rides the tail root (TailA).
--   attack    0.45 s "twirls and swats with its fluffy tail in a puff of snow cubes": the gecko's spin (sig/z2_t3) with its own values plus a hop: 0.00-0.15 the
--             body dips and turns 60 away while the tail drops behind; 0.15-0.21 a hop of 0.05 H as it spins 360 + 60 so the brush sweeps round and lands at
--             the player's chest on the impact frame (impact 0.21 s, strike part TailB; BossFx's 6 snow cubes, Effects creatureFx.z4_t3.puff); 0.33 s FistR
--             jabs 0.25 H (pop 1.2). The spin ends at -360 (the same heading), so nothing unwinds.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: it sits back, the brush curls round its front, the head tilts 10 (the smirk).
local Tailed = require(script.Parent.Parent.tailed)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z4_t3
local OPTS = {
	windA = { 55, 0, 0 }, windB = { 40, 0, 0 }, hitA = { -40, 0, 0 }, hitB = { 30, 0, 0 }, stab = 8,
	yawWind = 60, yawHit = -360, yawPunch = -360,
}

-- every Body key from the impact on carries the heading -360 (= 0); the keys inside the spin hop 0.05 H
local function finishSpin(keys, windup)
	local ti = windup + 0.06
	for _, k in ipairs(keys) do
		local b = k.pose.Body
		if b then
			local r = b.r or { 0, 0, 0 }
			local p = b.p or { 0, 0, 0 }
			if k.t >= ti - 1e-6 then
				r = { r[1], -360, r[3] }
			end
			if k.t > windup + 1e-6 and k.t < ti - 1e-6 then
				p = { p[1], p[2] + 0.05, p[3] }
			end
			k.pose.Body = { p = p, r = r, s = b.s }
		end
	end
	return keys
end

-- the gloat at t0: sits back, the brush curls round the front, the head tilts (absolute tail angles less the guard, as tailed.lua keys them)
local function gloat(t0)
	local gA, gB = geo.guard.A, geo.guard.B
	local function tail(a, b)
		return { TailA = { r = { a - gA[1], 0, 0 } }, TailB = { r = { b - gB[1], 0, 0 } } }
	end
	local function k(t, ease, on)
		local pose = on and tail(-20, 40) or tail(gA[1], gB[1])
		pose.Body = on and { p = { 0, 0.02, 0.02 }, r = { 8, 0, 0 } } or rest()
		pose.Head = on and { r = { -4, 0, 10 } } or rest()
		return K(t, ease, pose)
	end
	local keys = {
		k(t0, "Quad", false),
		k(t0 + 0.1, "Quad", true),
		K(t0 + 0.2, "Quad", Lib.merge(tail(-24, 46), { Head = { r = { -4, 0, 12 } } })),
		k(t0 + 0.27, "Quad", true),
		k(t0 + 0.35, "Back", false),
	}
	return Lib.expand(keys, geo, { parent = "TailA", children = { "TailB" } })
end

local attackKeys = finishSpin(Tailed.strike(geo, 0.15, 0.45, OPTS), 0.15)
local attack = { length = 0.45, impactAt = 0.21, strike = "TailB", impact2At = 0.33, keys = attackKeys }

local lastKeys = Tailed.strike(geo, 0.2, 0.65, OPTS)
for _, key in ipairs(gloat(0.65)) do
	table.insert(lastKeys, key)
end
-- the gloat's keys get the -360 heading too (after the merge), or the body would spin back a whole turn into the gloat
local lastHeart = { length = 1.0, impactAt = 0.26, strike = "TailB", impact2At = 0.38, keys = finishSpin(Lib.sorted(Lib.mergeSameTime(lastKeys)), 0.2) }

local g = { length = 0.35, keys = gloat(0) }
return { attack = attack, lastHeart = lastHeart, gloat = g, cheer = g }
