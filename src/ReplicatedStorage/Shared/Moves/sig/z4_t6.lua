--!nonstrict
-- Moves/sig/z4_t6: Aurora Owl (m6-creatures-b.md s10), a flyer (Bumble Brute's set; its wings beat slower: _geo.lua flapStep 0.1, two poses every 0.2 s).
--   THE HEAD SWIVEL (its personality): the Head yaws 90 in one 0.06 s snap, holds 0.5 s, snaps to -90, holds, snaps back. In the idle once a loop, as its
--             pad move (pad1, in place of the look-around), and in the gloat (a full 180 and back).
--   attack    0.45 s "spreads its colour-shifting wings and buffets the player": 0.00-0.15 it rises 0.1 H, the wings spread wide and up (+-80), the fists draw
--             back (BossFx: the six tip bands jump to one colour); 0.15-0.21 a dive a step forward and down, the wings sweeping forward and in, both fists buffet
--             the player's chest together (impact 0.21 s, pop 1.2, strike part FistR; BossFx's gust of 8 snow cubes, Effects creatureFx.z4_t6.puff); 0.33 s
--             FistR again.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: the head swivels 180 and back while the fists pump.
--   defeat    the flyer's: the wings stop and it drops onto its back (the corner rule lifts it clear).
-- The aurora colour step on the wing tips (green, pink, violet every 2 s, the three bands 0.67 s apart) is BossFx's (Effects creatureFx.z4_t6.aurora).
local Moves = require(script.Parent.Parent)
local Flyer = require(script.Parent.Parent.flyer)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local function wings(v, a)
	return { WingL = { r = { 0, 0, -a * v } }, WingR = { r = { 0, 0, a * v } } }
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	local back = { r = { -25, 0, 0 }, p = { 0, 0.02, 0.06 } }
	local hit = { p = { 0, 0, -0.25 }, r = { 10, 0, 0 }, s = 1.2 }
	return {
		K(0, "Quad", { FistL = rest(), FistR = rest(), Body = rest(), Head = rest() }),
		K(windup - 0.05, "Quad", { FistL = back, FistR = back, Body = { p = { 0, 0.1, 0.04 }, r = { 6, 0, 0 } }, Head = { r = { 8, 0, 0 } } }),
		K(windup, "Quad", { FistL = back, FistR = back, Body = { p = { 0, 0.1, 0.04 }, r = { 6, 0, 0 } }, Head = { r = { 8, 0, 0 } } }),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.04, -0.12 }, r = { -4, 0, 0 } } }),
		K(ti, "Quad", { FistL = hit, FistR = hit, Body = { p = { 0, -0.04, -0.25 }, r = { -10, 0, 0 } }, Head = { r = { -8, 0, 0 } } }),
		K(th, "Quad", { FistL = hit, FistR = { r = { 0, 0, 0 } }, Body = { p = { 0, -0.04, -0.25 }, r = { -10, 0, 0 } } }),
		K(tJ - 0.04, "Quad", { FistR = { r = { 30, 0, 0 }, p = { 0, 0.02, 0.04 } }, FistL = rest() }),
		K(tJ, "Quad", { FistR = { p = { 0, 0, -0.25 }, s = 1.2 } }),
		K(endT, "Back", { FistL = rest(), FistR = rest(), Body = rest(), Head = rest() }),
		-- the wings: spread wide and up, then swept forward and in for the buffet
		K(0, "Quad", wings(0, 0)),
		K(windup - 0.05, "Quad", wings(1, 80)),
		K(windup, "Quad", wings(1, 80)),
		K(ti, "Quad", { WingL = { r = { 0, 40, -20 } }, WingR = { r = { 0, -40, 20 } } }),
		K(th, "Quad", { WingL = { r = { 0, 35, -10 } }, WingR = { r = { 0, -35, 10 } } }),
		K(endT, "Back", wings(0, 0)),
	}
end

-- the swivel's head yaw at time t from t0 (deg): 0, snap to +y in 0.06, hold `hold`, snap to -y, hold, snap back
local function swivelYaw(t, t0, y, hold)
	local d = t - t0
	if d <= 0 then return 0 end
	if d < 0.06 then return y * d / 0.06 end
	if d <= 0.06 + hold then return y end
	if d < 0.12 + hold then return y - 2 * y * (d - 0.06 - hold) / 0.06 end
	if d <= 0.12 + 2 * hold then return -y end
	if d < 0.18 + 2 * hold then return -y + y * (d - 0.12 - 2 * hold) / 0.06 end
	return 0
end
-- put the swivel into a copy of a move at t0: snap keys added, and any Head key inside the swivel gets the held yaw on top of its own pose
local function swivel(mv, t0, y, hold)
	local ts = { t0, t0 + 0.06, t0 + 0.06 + hold, t0 + 0.12 + hold, t0 + 0.12 + 2 * hold, t0 + 0.18 + 2 * hold }
	local present = {}
	for _, k in ipairs(mv.keys) do
		if k.pose.Head then
			present[string.format("%.4f", k.t)] = k
		end
	end
	for _, k in ipairs(mv.keys) do
		local h = k.pose.Head
		if h and k.t > t0 and k.t < ts[6] then
			local r = h.r or { 0, 0, 0 }
			k.pose.Head = { p = h.p, r = { r[1], r[2] + swivelYaw(k.t, t0, y, hold), r[3] }, s = h.s }
		end
	end
	for _, t in ipairs(ts) do
		if not present[string.format("%.4f", t)] then
			local base = Lib.sampleAt(mv, "Head", t) or rest()
			local r = base.r or { 0, 0, 0 }
			table.insert(mv.keys, K(t, "Quad", { Head = { p = base.p, r = { r[1], r[2] + swivelYaw(t, t0, y, hold), r[3] } } }))
		end
	end
	Lib.sorted(mv.keys)
	return mv
end

local function gloat(t0)
	local keys = Flyer.gloatKeys(t0)
	table.insert(keys, K(t0 + 0.06, "Quad", { Head = { r = { 0, 180, 0 } } }))
	table.insert(keys, K(t0 + 0.26, "Quad", { Head = { r = { 0, 180, 0 } } }))
	table.insert(keys, K(t0 + 0.33, "Quad", { Head = rest() }))
	return keys
end

local pair = Lib.attackPair(strike, gloat, { strike = "FistR", second = true })
pair.gloat = { length = 0.35, keys = Lib.sorted(gloat(0)) }
pair.cheer = pair.gloat
do
	local set = Moves.get(6, "z4_t6")
	pair.idle = swivel(Lib.copyMove(set.idle), 2.0, 90, 0.5)
	local pad1 = { length = 2.4, keys = { K(0, "Quad", { Head = rest(), Body = rest() }), K(2.4, "Quad", { Head = rest(), Body = rest() }) } }
	pair.pad1 = swivel(pad1, 0.4, 90, 0.5)
end
return pair
