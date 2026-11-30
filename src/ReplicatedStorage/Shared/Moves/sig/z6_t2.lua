--!nonstrict
-- Moves/sig/z6_t2: Orbit Jelly (m6-creatures-c.md s7), the third tentacled floater (floater.lua, CR-S2's set: the 0.08 H float, the fringe `Legs` curling in two
-- poses every 0.3 s, the fists weaving, the glide). Sig = the RING of 8 cubes: it rides the bell (Head) and ticks round its own tilted axis, 15 degrees at a time,
-- in every base loop (floater.lua F.ringLoop, _geo.lua `ring`): always going round. It is NOT a trailing part. Personality: THE SMUG LITTLE PLANET.
--   attack    0.45 s "spins its cube ring fast and slaps with both tentacle fists": 0.00-0.15 the ring ticks every 0.03 s (on top of its own ticks), both fists swing
--             back and up over the bell, the bell leans back 10 (the lash's wind-up, floater.lua); 0.21 s FistR slaps over and down to the player's chest (pop 1.2,
--             strike part FistR); 0.33 s FistL; the ring stays fast until the recover (12 fast ticks: 180 degrees, the same picture when it ends).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up (18 fast ticks), then the gloat.
--   gloat     0.35 s: the bell spins round once (Head yaw 360 in 45 degree steps every 0.04 s, the ring riding it), a little rise, the smirk back to the camera.
local Floater = require(script.Parent.Parent.floater)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z6_t2
local STEP = geo.ring.step

local function fastTicks(n, t0, every)
	local ticks = {}
	for i = 1, n do
		table.insert(ticks, { t0 + Floater.RING_OFFSET + (i - 1) * every, i * STEP })
	end
	return ticks
end

local function strike(windup, endT)
	local keys = Floater.lash(geo, windup, endT)
	-- 12 fast ticks (0.013..0.343 s) on the attack, 18 (0.013..0.523 s) on the last heart: a multiple of 6, so the picture is the rest one when the overlay ends
	return Floater.ringTicks(keys, geo, fastTicks(windup > 0.17 and 18 or 12, 0, 0.03), 0)
end

-- the gloat at t0: the bell (Head) turns 360 about its own axis in 8 steps of 45 (a hold and a step 2 ms apart), rising 0.03 H; the ring at rest picture on it
local function gloat(t0)
	local keys = {
		K(t0, "Quad", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest() }),
		K(t0 + 0.1, "Quad", { Body = { p = { 0, 0.03, 0 } }, FistL = { r = { 40, 0, 10 } }, FistR = { r = { 40, 0, -10 } } }),
		K(t0 + 0.35, "Back", { Body = rest(), FistL = rest(), FistR = rest() }),
	}
	local a = 0
	for i = 1, 8 do
		local t = t0 + 0.007 + i * 0.04
		table.insert(keys, K(t - 0.002, "Linear", { Head = { r = { 0, a, 0 } } }))
		a = a + 45
		table.insert(keys, K(t, "Linear", { Head = { r = { 0, a, 0 } } }))
	end
	table.insert(keys, K(t0 + 0.35 - 0.003, "Linear", { Head = { r = { 0, 360, 0 } } }))
	-- the ring's local pose on every key that poses the bell (its rest picture; the base loop's ticks carry on under it)
	return Floater.ringTicks(Lib.sorted(keys), geo, {}, 0)
end

local pair = Lib.attackPair(strike, gloat, { strike = "FistR", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat
-- the ring rides the bell: flat poses (every key that poses Head gives Sig the bell's turn)
return Floater.finish(pair, geo)
