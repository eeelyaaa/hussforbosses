--!nonstrict
-- Moves/sig/z3_t1: Pinch Crab (m6-creatures-b.md s1), a squat stomper whose eye stalks (Sig) ride the face plate (Head). FistR (+x) is the BIG claw.
--   walk      SIDEWAYS: the beetle's walk (two bobs a cycle of 0.02 H, the head counter-bobbing, the claws swinging +-18 opposite) with the Body held yawed 90
--             degrees to the way it travels, so it scuttles big claw first; a quick +-4 roll on every step; the stalks sway +-12 of pitch, lagging 0.12 of a cycle.
--   attack    0.45 s "scuttles sideways and pinches with both big claws": 0.00-0.15 the body slides 0.1 H to its +x side and squashes to 0.88 tall, both claws
--             swing out wide (yaw +-30) and up 10, the stalks lean back; 0.15-0.21 it slides back and half a step in (0.15 H) and both claws snap in together
--             (yaw 25 inward each, pop 1.2) to meet at the player's chest (impact 0.21 s, strike part FistR, the big claw); 0.33 s the big claw punches 0.25 H.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: the big claw raised high and clacked twice (two 10 degree taps), the stalks wobbling.
-- The corner rule (Moves: _geo.lua boxes) lifts any key that would put a corner in the pad.
local Squat = require(script.Parent.Parent.squat)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z3_t1

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	local out = { FistR = { r = { 10, -30, 0 } }, FistL = { r = { 10, 30, 0 } } }
	local snap = { FistR = { r = { 0, 25, 0 }, s = 1.2 }, FistL = { r = { 0, -25, 0 }, s = 1.2 } }
	return {
		K(0, "Quad", { FistR = rest(), FistL = rest(), Body = rest(), Head = rest(), Sig = rest() }),
		K(windup - 0.05, "Quad", Lib.merge({ Body = { p = { 0.1, -0.03, 0 }, s = { 1.08, 0.88, 1.08 } }, Head = { r = { 6, 0, 0 } }, Sig = { r = { 14, 0, 0 } } }, out)),
		K(windup, "Quad", Lib.merge({ Body = { p = { 0.1, -0.03, 0 }, s = { 1.08, 0.88, 1.08 } }, Head = { r = { 6, 0, 0 } }, Sig = { r = { 14, 0, 0 } } }, out)),
		K(windup + 0.03, "Quad", { Body = { p = { 0.04, 0.03, -0.08 }, s = { 0.98, 1.04, 0.98 } } }),
		K(ti, "Quad", Lib.merge({ Body = { p = { 0, 0, -0.15 }, s = { 1.06, 0.94, 1.06 } }, Head = { r = { -4, 0, 0 } }, Sig = { r = { -12, 0, 0 } } }, snap)),
		K(th, "Quad", Lib.merge({ Body = { p = { 0, 0, -0.15 } }, Sig = { r = { 6, 0, 0 } } }, snap)),
		K(tJ - 0.04, "Quad", { FistR = { p = { 0, 0, 0.05 } }, FistL = { r = { 0, -10, 0 } } }),
		K(tJ, "Quad", { FistR = { p = { 0, 0, -0.25 }, s = 1.2 }, Sig = { r = { -8, 0, 0 } } }),
		K(endT, "Back", { FistR = rest(), FistL = rest(), Body = rest(), Head = rest(), Sig = rest() }),
	}
end

-- the gloat at t0 (0.35 s): the big claw high, two clacks, the stalks wobbling, a little hop
local function gloat(t0)
	local high = { r = { 75, 0, 0 }, p = { 0, 0.12, 0 } }
	local clack = { r = { 85, 0, 0 }, p = { 0, 0.12, 0 } }
	return {
		K(t0, "Quad", { FistR = rest(), Body = rest(), Sig = rest() }),
		K(t0 + 0.06, "Quad", { FistR = high, Body = { p = { 0, 0.03, 0 } }, Sig = { r = { 0, 0, 10 } } }),
		K(t0 + 0.12, "Quad", { FistR = clack, Body = rest(), Sig = { r = { 0, 0, -10 } } }),
		K(t0 + 0.18, "Quad", { FistR = high, Sig = { r = { 0, 0, 10 } } }),
		K(t0 + 0.24, "Quad", { FistR = clack, Sig = { r = { 0, 0, -8 } } }),
		K(t0 + 0.35, "Back", { FistR = rest(), Body = rest(), Sig = rest() }),
	}
end

local pair = Lib.attackPair(strike, gloat, { strike = "FistR", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat

-- Walk: sideways, big claw first (Body yaw +90 turns the model's +x side to the front)
pair.walk = {
	length = 1.0, loop = true, blendIn = 0.2,
	keys = Lib.cycle(12, function(ph)
		local sn, cs, bob = Lib.sin(ph, 1), Lib.cos(ph, 1), Lib.bob2(ph)
		return {
			Body = { p = { 0, 0.02 * bob, 0 }, r = { 0, 90 + 6 * sn, 4 * Lib.sin(ph, 2) } },
			Head = { r = { -6, 0, 0 }, p = { 0, -0.01 * bob, 0 } },
			Sig = { r = { -6 + 12 * Lib.sin(ph, 2, 0.12), 0, 0 } },
			FistL = { r = { 18 * cs, 0, 0 } },
			FistR = { r = { -18 * cs, 0, 0 } },
		}
	end),
}

-- the stalks ride the face plate: keyed in its frame, made flat
Lib.followAll(pair, geo, "Head", "Sig", true)
return pair
