--!nonstrict
-- Moves/sig/z4_t1: Waddle Penguin (m6-creatures-b.md s6), a squat stomper; Sig = the cowlick, riding the Head.
--   walk      THE WADDLE: the beetle's walk with the yaw replaced by a roll: the Body rolls +-10 onto each foot as it lands (two contacts a cycle), the head
--             counter-rolls 4, the flippers swing +-18 opposite, the cowlick flicks +-15 of pitch lagging 0.12 of a cycle.
--   attack    0.45 s "belly-slides into the player and slaps with a flipper fist": 0.00-0.15 a small hop and the body tips forward 50 onto its belly, the
--             flippers swept back; 0.15-0.21 it slides one step (0.25 H) on its belly, the head landing first at the player's shins (impact 0.21 s, strike part
--             Head); 0.33 s it has popped upright and FistR slaps 0.25 H (pop 1.2). The corner rule lifts the tipped body by what its front needs (the
--             sheet's "radius x sin 50"), measured on the mesh boxes.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: both flippers flapped twice fast, the cowlick flicking.
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z4_t1

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	local back = { r = { -55, 0, 0 } }
	return {
		K(0, "Quad", { Body = rest(), Head = rest(), Sig = rest(), FistL = rest(), FistR = rest() }),
		K(windup - 0.09, "Quad", { Body = { p = { 0, 0.06, 0 }, r = { -15, 0, 0 } }, FistL = back, FistR = back, Sig = { r = { 15, 0, 0 } } }),
		K(windup, "Quad", { Body = { p = { 0, 0.02, -0.03 }, r = { -50, 0, 0 } }, Head = { r = { 10, 0, 0 } }, FistL = back, FistR = back, Sig = { r = { 10, 0, 0 } } }),
		K(ti, "Quad", { Body = { p = { 0, 0, -0.25 }, r = { -50, 0, 0 } }, Head = { r = { 4, 0, 0 } }, Sig = { r = { -15, 0, 0 } } }),
		K(th, "Quad", { Body = { p = { 0, 0, -0.27 }, r = { -50, 0, 0 } }, Sig = { r = { 10, 0, 0 } }, FistR = { r = { 20, 0, 0 } } }),
		K(tJ - 0.03, "Quad", { Body = { p = { 0, 0.04, -0.25 }, r = { -5, 0, 0 } }, Head = rest(), FistR = { r = { 70, 0, 0 } }, FistL = rest() }),
		K(tJ, "Quad", { Body = { p = { 0, 0, -0.25 }, s = { 1.06, 0.94, 1.06 } }, FistR = { p = { 0, 0, -0.25 }, s = 1.2 }, Sig = { r = { -12, 0, 0 } } }),
		K(endT, "Back", { Body = rest(), Head = rest(), Sig = rest(), FistL = rest(), FistR = rest() }),
	}
end

local function gloat(t0)
	local function k(t, ease, v, body)
		local f = v == 0 and rest() or { r = { 30, 0, 0 } }
		return K(t, ease, {
			FistL = v == 0 and rest() or { r = { 30, 0, -40 * v } }, FistR = v == 0 and rest() or { r = { 30, 0, 40 * v } },
			Body = body, Sig = v == 0 and rest() or { r = { -15 * v, 0, 0 } },
		})
	end
	local hop = { p = { 0, 0.03, 0 } }
	return {
		k(t0, "Quad", 0, rest()),
		k(t0 + 0.05, "Quad", 1, hop),
		k(t0 + 0.1, "Quad", -1, rest()),
		k(t0 + 0.15, "Quad", 1, hop),
		k(t0 + 0.2, "Quad", -1, rest()),
		k(t0 + 0.35, "Back", 0, rest()),
	}
end

local pair = Lib.attackPair(strike, gloat, { strike = "Head", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat

-- Walk: the waddle (roll on each foot contact: contacts at phase 0 and 0.5)
pair.walk = {
	length = 1.0, loop = true, blendIn = 0.2,
	keys = Lib.cycle(12, function(ph)
		local cs, bob = Lib.cos(ph, 1), Lib.bob2(ph)
		return {
			Body = { p = { 0, 0.02 * bob, 0 }, r = { 0, 0, 10 * cs } },
			Head = { r = { -4, 0, -4 * cs }, p = { 0, -0.01 * bob, 0 } },
			Sig = { r = { 15 * Lib.sin(ph, 2, 0.12), 0, 0 } },
			FistL = { r = { 18 * cs, 0, 0 } },
			FistR = { r = { -18 * cs, 0, 0 } },
		}
	end),
}

Lib.followAll(pair, geo, "Head", "Sig", true)
return pair
