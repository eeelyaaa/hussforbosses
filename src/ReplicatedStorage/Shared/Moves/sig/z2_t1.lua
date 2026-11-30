--!nonstrict
-- Moves/sig/z2_t1: Roll Beetle's walk and signature (m6-creatures-a.md s6). A squat body, but its WALK is the scorpion's recipe without the tail (the walk
-- the manager praised): two bobs a cycle (0.02 H), the body yaws +-6, the head counter-bobs and leans 6 forward, the fists swing +-18 against each other and
-- the shell (Sig, hinged at the front) rattles +-3 degrees of pitch twice a cycle, lagging a tenth.
--   attack    0.45 s: "tucks into its shell, rolls into the player and pops up fists first", drawn WITHOUT a full roll (M6-CA1-6: a 360 pitch would sink the
--             shell into the pad). 0.00 to 0.15 the shell hinges down 18 over the head, the fists pull in, the body squashes to 0.88 tall; 0.15 to 0.21 a leap of
--             one step (0.2 H) with the body pitched 14 forward and rolled 8, lifted 0.25 H so the leaning front never meets the pad; impact at 0.21 s: the shell
--             springs open (-30) and both fists pop up and forward 0.2 H (pop 1.2, wide not tall); it rolls out of it with two decaying wobbles (+-8, -5, 3) and
--             is back at guard by 0.45.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up (impact 0.26), then the squat's 0.35 s gloat (the shell flaps twice).
local Squat = require(script.Parent.Parent.squat)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), Sig = rest(), FistL = rest(), FistR = rest() }),
		K(windup - 0.05, "Quad", {
			Body = { p = { 0, -0.04, 0 }, s = { 1.08, 0.88, 1.08 } }, Head = { r = { 8, 0, 0 } }, Sig = { r = { 18, 0, 0 } },
			FistL = { p = { 0.06, -0.03, 0.06 } }, FistR = { p = { -0.06, -0.03, 0.06 } },
		}),
		K(windup, "Quad", {
			Body = { p = { 0, -0.04, 0 }, s = { 1.08, 0.88, 1.08 } }, Head = { r = { 8, 0, 0 } }, Sig = { r = { 18, 0, 0 } },
			FistL = { p = { 0.06, -0.03, 0.06 } }, FistR = { p = { -0.06, -0.03, 0.06 } },
		}),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.25, -0.1 }, r = { -14, 0, 8 }, s = { 0.98, 1.04, 0.98 } } }),
		K(ti, "Quad", {
			Body = { p = { 0, 0.1, -0.2 }, r = { -6, 0, -8 }, s = { 1.05, 0.95, 1.05 } }, Head = { r = { -8, 0, 0 } }, Sig = { r = { -30, 0, 0 } },
			FistL = { p = { 0, 0.1, -0.2 }, s = { 1.2, 1, 1.2 } }, FistR = { p = { 0, 0.1, -0.2 }, s = { 1.2, 1, 1.2 } },
		}),
		K(th, "Quad", { Body = { p = { 0, 0.06, -0.2 }, r = { -3, 0, 8 } }, Sig = { r = { -30, 0, 0 } } }),
		K(th + 0.06, "Quad", { Body = { p = { 0, 0.03, -0.2 }, r = { 0, 0, -5 } } }),
		K(th + 0.12, "Quad", { Body = { p = { 0, 0, -0.2 }, r = { 0, 0, 3 } }, Sig = { r = { -8, 0, 0 } } }),
		K(endT, "Back", { Body = rest(), Head = rest(), Sig = rest(), FistL = rest(), FistR = rest() }),
	}
	return keys
end

local pair = Lib.attackPair(strike, Squat._gloat, { strike = "FistR" })

-- Walk: the scorpion's, tail off, the shell rattling. 12 segments of one second.
pair.walk = {
	length = 1.0, loop = true, blendIn = 0.2,
	keys = Lib.cycle(12, function(ph)
		local sn, cs, bob = Lib.sin(ph, 1), Lib.cos(ph, 1), Lib.bob2(ph)
		return {
			Body = { p = { 0, 0.02 * bob, 0 }, r = { 0, 6 * sn, 0 } },
			Head = { r = { -6, 0, 0 }, p = { 0, -0.01 * bob, 0 } },
			Sig = { r = { 3 * Lib.sin(ph, 2, 0.1), 0, 0 } },
			FistL = { r = { 18 * cs, 0, 0 } },
			FistR = { r = { -18 * cs, 0, 0 } },
		}
	end),
}

return pair
