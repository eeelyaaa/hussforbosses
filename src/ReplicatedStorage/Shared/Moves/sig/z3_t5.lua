--!nonstrict
-- Moves/sig/z3_t5: Cannon Turtle (m6-creatures-b.md s4), a squat stomper; Sig = the cannon on its carriage, on its OWN pivot on the shell (it rides Body, so
-- it needs no follow). At rest the barrel points BACK over the tail.
--   walk      the beetle's, slower and heavier (bob 0.015 H, yaw +-4), the flippers +-18 opposite, the head counter-bobbing; the cannon lags the body's yaw by 0.12
--             of a cycle (+-6) and its muzzle nods with each bob.
--   attack    0.45 s "swings its back cannon round and fires a puff of smoke cubes": 0.00-0.15 the cannon yaws 180 in two snapped 90 degree steps to point
--             forward over the head and pitches 20 down at the player, the head pulls 0.05 H back into the shell, the body squashes to 0.88; at 0.21 s the
--             cannon kicks back 0.06 H and pitches up 10 (the recoil, pop 1.2; strike part Sig: the impact star and BossFx's 8 smoke cubes, Effects
--             creatureFx.z3_t5.puff, burst at the muzzle; nothing flies across the pad); 0.33 s FistR slaps 0.25 H; the cannon swings back to the rear by 0.45.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: the cannon points straight up and pops once, the flippers pumped.
-- The fuse cube's blink (Neon on 0.1 s every 1.5 s) is BossFx's (Config.BossFx.FUSE_BLINK).
local Squat = require(script.Parent.Parent.squat)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	local aim = { r = { -20, 180, 0 } }
	local keys = {
		-- the cannon first (its snaps are Quad; at a shared time the first key's ease wins)
		K(0, "Quad", { Sig = rest() }),
		K(0.05, "Quad", { Sig = { r = { 0, 90, 0 } } }),
		K(0.08, "Quad", { Sig = { r = { 0, 90, 0 } } }),
		K(windup - 0.02, "Quad", { Sig = aim }),
		K(windup, "Quad", { Sig = aim }),
		K(ti, "Quad", { Sig = { r = { -10, 180, 0 }, p = { 0, 0, 0.06 }, s = 1.2 } }),
		K(th, "Quad", { Sig = { r = { -14, 180, 0 }, p = { 0, 0, 0.03 } } }),
		K(endT - 0.08, "Quad", { Sig = { r = { 0, 90, 0 } } }),
		K(endT, "Quad", { Sig = rest() }),
		K(0, "Quad", { Body = rest(), Head = rest(), FistR = rest() }),
		K(windup - 0.05, "Quad", { Body = { p = { 0, -0.03, 0 }, s = { 1.08, 0.88, 1.08 } }, Head = { p = { 0, 0, 0.05 } } }),
		K(windup, "Quad", { Body = { p = { 0, -0.03, 0 }, s = { 1.08, 0.88, 1.08 } }, Head = { p = { 0, 0, 0.05 } } }),
		K(ti, "Quad", { Body = { p = { 0, 0, 0.03 }, s = { 1.04, 0.95, 1.04 } }, Head = { p = { 0, 0, 0.03 }, r = { 8, 0, 0 } } }),
		K(th, "Quad", { Body = { p = { 0, 0, 0 } }, Head = rest(), FistR = rest() }),
		K(tJ - 0.04, "Quad", { FistR = { r = { 30, 0, 0 }, p = { 0, 0.03, 0.04 } } }),
		K(tJ, "Quad", { FistR = { p = { 0, 0, -0.25 }, s = 1.2 }, Body = { p = { 0, 0, -0.06 } } }),
		K(endT, "Back", { Body = rest(), Head = rest(), FistR = rest() }),
	}
	return keys
end

local function gloat(t0)
	local keys = Squat._gloat(t0)
	table.insert(keys, K(t0, "Quad", { Sig = rest() }))
	table.insert(keys, K(t0 + 0.08, "Quad", { Sig = { r = { 75, 0, 0 } } }))
	table.insert(keys, K(t0 + 0.2, "Quad", { Sig = { r = { 75, 0, 0 }, s = 1.15 } }))
	table.insert(keys, K(t0 + 0.26, "Quad", { Sig = { r = { 75, 0, 0 } } }))
	table.insert(keys, K(t0 + 0.35, "Back", { Sig = rest() }))
	return keys
end

local pair = Lib.attackPair(strike, gloat, { strike = "Sig", second = true })
pair.gloat = { length = 0.35, keys = Lib.sorted(Lib.mergeSameTime(gloat(0))) }
pair.cheer = pair.gloat

pair.walk = {
	length = 1.0, loop = true, blendIn = 0.2,
	keys = Lib.cycle(12, function(ph)
		local sn, cs, bob = Lib.sin(ph, 1), Lib.cos(ph, 1), Lib.bob2(ph)
		return {
			Body = { p = { 0, 0.015 * bob, 0 }, r = { 0, 4 * sn, 0 } },
			Head = { r = { -4, 0, 0 }, p = { 0, -0.012 * bob, 0 } },
			Sig = { r = { 3 * (Lib.lagBob(ph, 0.12) - 0.5), -6 * Lib.sin(ph, 1, 0.12), 0 } },
			FistL = { r = { 18 * cs, 0, 0 } },
			FistR = { r = { -18 * cs, 0, 0 } },
		}
	end),
}

return pair
