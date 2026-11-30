--!nonstrict
-- Moves/sig/z6_t5: Void Mantis (m6-creatures-c.md s10), a biped with legs (Timber Bear's `legged` set: the compass walk, feet planted by their lowest corner,
-- M6-MO-FIX-1); Sig = the segmented abdomen, riding the Body, trailing (pitch +-5, lag 0.15: _geo.lua trail). The fists are the folded blade forearms (biped.lua's
-- arm angle: A is written A - 60, the guard's). Personality: THE HEAD TILT.
--   guard     1.5 s, the praying stance (the blades folded up at the chest, the biped's guard), a light bounce (0.012 H, twice a loop), and THE TILT: the triangular
--             head snaps 20 to one side in 0.06 s, holds 0.69 s, snaps to the other side: once each way a loop (stepped). The abdomen settles late after each bounce.
--   attack    0.45 s "crosses both blade forearms in an X slash, ending in its fists": 0.00-0.15 both arms raised high and out (arm 200, yaw 30 out), the head tilts
--             20; 0.15-0.21 half a step in and both arms slash down and across in 0.06 s, FistR passing in front of FistL, crossing in an X at the player's chest
--             (impact 0.21 s, strike part FistR, both pop 1.2); 0.33 s both fists punch out of the X.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: blades folded, a slow full head tilt both ways, the abdomen twitching.
local Legged = require(script.Parent.Parent.legged)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z6_t5
local G = 60
local function arm(abs, yaw, p, s)
	return { r = { abs - G, yaw or 0, 0 }, p = p, s = s }
end
local function tilt(z, x)
	return { r = { x or 0, 0, z } }
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	local raisedL, raisedR = arm(200, -30, { 0, 0.06, 0.03 }), arm(200, 30, { 0, 0.06, 0.03 })
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest() }),
		K(windup - 0.05, "Quad", { Body = { p = { 0, 0.01, 0.03 }, r = { 4, 0, 0 } }, Head = tilt(20, 4), FistL = raisedL, FistR = raisedR }),
		K(windup, "Quad", { Body = { p = { 0, 0.01, 0.03 }, r = { 4, 0, 0 } }, Head = tilt(20, 4), FistL = raisedL, FistR = raisedR }),
		-- the X: both blades slash down and across; FistR crosses in front of FistL (0.04 H further forward)
		K(ti, "Quad", {
			Body = { p = { 0, -0.01, -0.12 }, r = { -6, 0, 0 } }, Head = tilt(6, -6),
			FistL = arm(78, -32, { 0.02, 0, -0.03 }, 1.2), FistR = arm(78, 32, { -0.02, 0, -0.07 }, 1.2),
		}),
		K(th, "Quad", { Body = { p = { 0, -0.01, -0.12 }, r = { -6, 0, 0 } }, FistL = arm(80, -30, { 0.02, 0, -0.03 }, 1.1), FistR = arm(80, 30, { -0.02, 0, -0.07 }, 1.1) }),
		-- the punch out of the X: both straight out
		K(tJ - 0.04, "Quad", { FistL = arm(70, -20, { 0, 0, 0.02 }), FistR = arm(70, 20, { 0, 0, 0.02 }), Head = tilt(0) }),
		K(tJ, "Quad", { FistL = arm(92, 0, { 0, 0, -0.2 }, 1.2), FistR = arm(92, 0, { 0, 0, -0.2 }, 1.2) }),
		K(endT, "Back", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest() }),
	}
	-- the abdomen swings up behind on the wind-up and drops with the slash
	table.insert(keys, K(0, "Quad", { Sig = rest() }))
	table.insert(keys, K(windup, "Quad", { Sig = { r = { 8, 0, 0 } } }))
	table.insert(keys, K(ti + 0.03, "Quad", { Sig = { r = { -6, 0, 0 } } }))
	table.insert(keys, K(endT, "Back", { Sig = rest() }))
	return Lib.sorted(keys)
end

-- the gloat at t0: the blades folded tighter, a slow full tilt to one side and to the other, the abdomen twitching
local function gloat(t0)
	local folded = arm(75, 0, { 0, 0.02, 0 })
	return {
		K(t0, "Quad", { Head = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
		K(t0 + 0.12, "Sine", { Head = tilt(24, 4), FistL = folded, FistR = folded, Sig = { r = { 6, 0, 0 } } }),
		K(t0 + 0.16, "Quad", { Sig = { r = { -3, 0, 0 } } }),
		K(t0 + 0.27, "Sine", { Head = tilt(-24, 4), Sig = { r = { 6, 0, 0 } } }),
		K(t0 + 0.35, "Back", { Head = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
	}
end

local pair = Lib.attackPair(strike, gloat, { strike = "FistR", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat
Legged.finish(pair, geo) -- the abdomen rides the Body: nothing to flatten (finish only acts on a Head-riding trail)

-- the guard: 1.5 s, the biped's praying guard (arms at G = the overlays' rest), a light bounce at 0.375 s and 1.125 s, the head snapping to +20 and -20, the abdomen loose
do
	local keys = {
		K(0, "Sine", { Body = rest(), FistL = arm(G), FistR = arm(G), Sig = rest() }),
		K(0.375, "Sine", { Body = { p = { 0, 0.012, 0 } }, Sig = { r = { -2.5, 0, 0 } } }),
		K(0.75, "Sine", { Body = rest(), Sig = { r = { 1.5, 0, 0 } } }),
		K(1.125, "Sine", { Body = { p = { 0, 0.012, 0 } }, Sig = { r = { -2.5, 0, 0 } } }),
		K(1.5, "Sine", { Body = rest(), FistL = arm(G), FistR = arm(G), Sig = rest() }),
		-- the tilt: snap (0.06 s), hold, snap
		K(0, "Linear", { Head = tilt(20) }),
		K(0.69, "Linear", { Head = tilt(20) }),
		K(0.75, "Quad", { Head = tilt(-20) }),
		K(1.44, "Linear", { Head = tilt(-20) }),
		K(1.5, "Quad", { Head = tilt(20) }),
	}
	pair.guard = { length = 1.5, loop = true, blendIn = 0.12, keys = Lib.sorted(Lib.mergeSameTime(keys)) }
end
return pair
