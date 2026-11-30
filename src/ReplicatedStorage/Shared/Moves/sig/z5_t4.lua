--!nonstrict
-- Moves/sig/z5_t4: Molten Gorilla (m6-creatures-c.md s4), a biped with no leg groups (Frost Byte's set). Its fists hang from the shoulder pivots (biped.lua: an arm
-- angle A is written A - 60, the guard's). Personality: THE VOLCANO CREST: BossFx puffs one ash cube from the crater every 2 s (Config.BossFx.LOOP_PUFF.z5_t4) and
-- ERUPTS (4 ember cubes up out of the crater) on every slam and in the gloat (Config.BossFx.ERUPT).
--   guard     fists up, a slow heavy bounce (0.02 H on 1.0 s, the fists lagging it 0.1 of a cycle).
--   walk      Frost Byte's, heavier: a 0.95 squash on each foot contact, the arms swinging +-18, the head low.
--   attack    0.45 s "slams both glowing knuckles into the ground in front of the player": 0.00-0.15 both arms raised over the head (arm 200), the body rises and
--             stretches 1.05 tall; 0.15-0.21 both fists hammer down in 0.06 s to the pad in front of the player (the corner rule stops them AT the pad: the body is
--             lifted where a knuckle would pass it), the body squashes 0.88, the crest erupts (impact 0.21 s, strike part FistR; BossFx's lava and ash cubes,
--             Effects creatureFx.z5_t4.puff); 0.33 s FistR uppercuts 0.25 H (pop 1.2).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: two chest thumps and a big eruption.
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local G = 60
local function arm(abs, yaw, p, s)
	return { r = { abs - G, yaw or 0, 0 }, p = p, s = s }
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tU = ti + 0.12
	local up = { p = { 0, 0.03, 0.03 }, r = { 4, 0, 0 }, s = { 0.98, 1.05, 0.98 } }
	local slam = { p = { 0, -0.04, -0.12 }, r = { -14, 0, 0 }, s = { 1.08, 0.88, 1.08 } }
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest() }),
		K(windup - 0.05, "Quad", { Body = up, Head = { r = { 8, 0, 0 } }, FistL = arm(200, 0, { 0, 0.06, 0.04 }), FistR = arm(200, 0, { 0, 0.06, 0.04 }) }),
		K(windup, "Quad", { Body = up, Head = { r = { 8, 0, 0 } }, FistL = arm(200, 0, { 0, 0.06, 0.04 }), FistR = arm(200, 0, { 0, 0.06, 0.04 }) }),
		-- the hammer: both fists down to the pad in front, together, in 0.06 s (QuadIn: they land, they do not ease in)
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.01, -0.06 }, s = 1 }, FistL = arm(110), FistR = arm(110) }),
		K(ti, "QuadIn", { Body = slam, Head = { r = { -6, 0, 0 } }, FistL = arm(28, -8, { 0, 0, -0.04 }, 1.2), FistR = arm(28, 8, { 0, 0, -0.04 }, 1.2) }),
		K(th, "Quad", { Body = slam, FistL = arm(30, -8, { 0, 0, -0.04 }, 1.1), FistR = arm(30, 8, { 0, 0, -0.04 }, 1.1) }),
		-- the uppercut: FistR drawn low, then up through 150 with a step in
		K(tU - 0.05, "Quad", { Body = { p = { 0, -0.02, -0.12 }, r = { -6, 0, 0 }, s = { 1.04, 0.95, 1.04 } }, FistR = arm(20, 10), FistL = arm(60) }),
		K(tU, "Quad", { Body = { p = { 0, 0.01, -0.16 }, r = { 4, -10, 0 }, s = 1 }, FistR = arm(150, 0, { 0, 0.05, -0.25 }, 1.2) }),
		K(endT, "Back", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest() }),
	}
	return Lib.sorted(keys)
end

-- the gloat at t0: two chest thumps (each fist swings in to the chest in turn) and a rise for the eruption
local function gloat(t0)
	local thumpL = arm(95, -45, { 0.04, 0, 0.02 })
	local thumpR = arm(95, 45, { -0.04, 0, 0.02 })
	return {
		K(t0, "Quad", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest() }),
		K(t0 + 0.06, "Quad", { FistL = thumpL, Body = { s = { 1.04, 0.97, 1.04 } }, Head = { r = { 10, 0, 0 } } }),
		K(t0 + 0.12, "Quad", { FistL = rest(), FistR = thumpR, Body = { s = { 1.04, 0.97, 1.04 } } }),
		K(t0 + 0.18, "Quad", { FistR = rest(), Body = rest() }),
		K(t0 + 0.26, "Quad", { Body = { p = { 0, 0.03, 0 }, s = { 0.98, 1.05, 0.98 } }, Head = { r = { 18, 0, 0 } }, FistL = arm(150, -20), FistR = arm(150, 20) }),
		K(t0 + 0.35, "Back", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest() }),
	}
end

local pair = Lib.attackPair(strike, gloat, { strike = "FistR", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat

-- guard: the biped's (arms at G = rest of the overlays), a slow heavy bounce of 0.02 H, the fists lagging it 0.1 of a cycle by a 0.01 H dip
pair.guard = {
	length = 1.0, loop = true, blendIn = 0.12,
	keys = {
		K(0, "Sine", { Body = rest(), Head = rest(), FistL = arm(G), FistR = arm(G) }),
		K(0.1, "Sine", { FistL = arm(G, 0, { 0, -0.01, 0 }), FistR = arm(G, 0, { 0, -0.01, 0 }) }),
		K(0.5, "Sine", { Body = { p = { 0, 0.02, 0 } }, Head = { p = { 0, -0.008, 0 } } }),
		K(0.6, "Sine", { FistL = arm(G, 0, { 0, 0.01, 0 }), FistR = arm(G, 0, { 0, 0.01, 0 }) }),
		K(1.0, "Sine", { Body = rest(), Head = rest(), FistL = arm(G), FistR = arm(G) }),
	},
}
-- walk: Frost Byte's (biped.lua) heavier: two contacts a cycle squash the body 0.95 tall, the arms swing +-18 from the hanging rest, the head low and bobbing late
pair.walk = {
	length = 1.0, loop = true, blendIn = 0.2,
	keys = Lib.cycle(12, function(ph)
		local sn, cs, bob = Lib.sin(ph, 1), Lib.cos(ph, 1), Lib.bob2(ph)
		local contact = 1 - bob -- 1 at a foot contact, 0 at the top of the step
		return {
			Body = { p = { 0, 0.02 * bob, 0 }, r = { -4, 5 * sn, 4 * sn }, s = { 1 + 0.03 * contact, 1 - 0.05 * contact, 1 + 0.03 * contact } },
			Head = { p = { 0, -0.012 * Lib.lagBob(ph, 0.1), 0 }, r = { -4, 0, 0 } },
			FistL = { r = { 18 * cs, 0, 0 }, p = { 0, 0.01 * bob, 0 } },
			FistR = { r = { -18 * cs, 0, 0 }, p = { 0, 0.01 * bob, 0 } },
		}
	end),
}
return pair
