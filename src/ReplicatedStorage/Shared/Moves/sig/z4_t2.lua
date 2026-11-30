--!nonstrict
-- Moves/sig/z4_t2: Tusk Walrus (m6-creatures-b.md s7), a squat stomper; Sig = the handlebar moustache and the tusks, riding the Head.
--   walk      the beetle's, slow and heavy: two bobs a cycle (0.015 H), a +-4 yaw, the blubber squashing to 0.95 on each contact, the flippers +-18 opposite,
--             the moustache twitching +-5 of pitch on every step (lag 0.12 of a cycle).
--   attack    0.45 s "rears up and drops tusks first": 0.00-0.15 the body pitches back 20 and stretches (0.9 wide, 1.1 tall), the head tips up, the tusks swing
--             forward; 0.15-0.21 it crashes forward half a step, the body pitching 25 forward and squashing to 0.88 tall, the tusks pitching a further 25 down so
--             their tips land at the player's chest (impact 0.21 s, strike part Sig); 0.33 s FistR slaps 0.25 H (pop 1.2).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: the moustache wiggles +-8 twice and the flippers clap.
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z4_t2

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	local rear = { Body = { p = { 0, 0.02, 0.04 }, r = { 20, 0, 0 }, s = { 0.9, 1.1, 0.9 } }, Head = { r = { 15, 0, 0 } }, Sig = { r = { -15, 0, 0 } } }
	return {
		K(0, "Quad", { Body = rest(), Head = rest(), Sig = rest(), FistR = rest(), FistL = rest() }),
		K(windup - 0.05, "Quad", rear),
		K(windup, "Quad", { Body = rear.Body, Head = rear.Head, Sig = rear.Sig }),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.02, -0.08 }, r = { 0, 0, 0 } } }),
		K(ti, "Quad", { Body = { p = { 0, 0, -0.15 }, r = { -25, 0, 0 }, s = { 1.1, 0.88, 1.1 } }, Head = { r = { -6, 0, 0 } }, Sig = { r = { -25, 0, 0 }, s = 1.1 } }),
		K(th, "Quad", { Body = { p = { 0, 0, -0.15 }, r = { -20, 0, 0 }, s = { 1.08, 0.9, 1.08 } }, Head = { r = { -6, 0, 0 } }, Sig = { r = { -25, 0, 0 }, s = 1.1 }, FistR = rest() }),
		K(tJ - 0.04, "Quad", { Body = { p = { 0, 0, -0.15 }, r = { -6, 0, 0 } }, FistR = { r = { 40, 0, 0 }, p = { 0, 0.04, 0.04 } } }),
		K(tJ, "Quad", { FistR = { p = { 0, 0, -0.25 }, s = 1.2 }, Sig = { r = { -6, 0, 0 } } }),
		K(endT, "Back", { Body = rest(), Head = rest(), Sig = rest(), FistR = rest(), FistL = rest() }),
	}
end

local function gloat(t0)
	local function k(t, ease, v, clap)
		return K(t, ease, {
			Sig = v == 0 and rest() or { r = { 0, 0, 8 * v } },
			FistL = clap and { r = { 20, -25, 0 } } or rest(), FistR = clap and { r = { 20, 25, 0 } } or rest(),
			Body = clap and { p = { 0, 0, 0 }, s = { 1.04, 0.96, 1.04 } } or rest(),
		})
	end
	return {
		k(t0, "Quad", 0, false),
		k(t0 + 0.06, "Quad", 1, true),
		k(t0 + 0.12, "Quad", -1, false),
		k(t0 + 0.18, "Quad", 1, true),
		k(t0 + 0.24, "Quad", -1, false),
		k(t0 + 0.35, "Back", 0, false),
	}
end

local pair = Lib.attackPair(strike, gloat, { strike = "Sig", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat

pair.walk = {
	length = 1.0, loop = true, blendIn = 0.2,
	keys = Lib.cycle(12, function(ph)
		local sn, cs, bob = Lib.sin(ph, 1), Lib.cos(ph, 1), Lib.bob2(ph)
		return {
			Body = { p = { 0, 0.015 * bob, 0 }, r = { 0, 4 * sn, 0 }, s = { 1 + 0.03 * (1 - bob), 1 - 0.05 * (1 - bob), 1 + 0.03 * (1 - bob) } },
			Head = { r = { -4, 0, 0 }, p = { 0, -0.01 * bob, 0 } },
			Sig = { r = { 5 * Lib.sin(ph, 2, 0.12), 0, 0 } },
			FistL = { r = { 18 * cs, 0, 0 } },
			FistR = { r = { -18 * cs, 0, 0 } },
		}
	end),
}

Lib.followAll(pair, geo, "Head", "Sig", true)
return pair
