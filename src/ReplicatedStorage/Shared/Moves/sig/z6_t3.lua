--!nonstrict
-- Moves/sig/z6_t3: Comet Hound (m6-creatures-c.md s8), the scorpion's rig (tailed.lua's walk and pad extras; its _geo.lua row has the fox's pivots, which are the
-- scorpion's x 26/28, and the scorpion's guard). The comet streak (TailB) rides the tail root (TailA). Personality: THE SCRAPPY PUP.
--   guard     the scorpion's guard (body low, the hop of 0.02 H a ring, the tail raised in its S) plus THE WAG: TailA yaws +-10 at 4 Hz, stepped (0.125 s a side: it
--             holds, then flips in 0.04 s), the streak swinging with it. The loop is 1.0 s, so a held wind-up rides it in phase (FightBackFx reads it aligned).
--   attack    0.45 s "pounces with its comet tail streaking behind and swipes with a paw-fist": 0.00-0.15 the body dips 0.04 H and draws back, the tail sweeps back flat
--             (TailA -30, TailB -20 on the guard), the head lowers 10, FistR cocks out; 0.15-0.21 a pounce half a step forward and 0.06 H up, the tail streaming
--             straight back, FistR swipes across (yaw 40 inward, pitch -30) to the player's chest (impact 0.21 s, strike part FistR, pop 1.2; BossFx's 4 star cubes,
--             Effects creatureFx.z6_t3.puff); 0.33 s FistL jabs (pop 1.2).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: it sits back, the tail wags fast (every 0.05 s), the head tilts 10 with the tongue out.
local Tailed = require(script.Parent.Parent.tailed)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest, merge = Lib.K, Lib.rest, Lib.merge

local geo = Geo.creatures.z6_t3
local NEST = { parent = "TailA", children = { "TailB" } }
local gA, gB = geo.guard.A, geo.guard.B

-- the tail's deviation from its guard (a pitch about x and a yaw), as tailed.lua keys it
local function dev(a, b, yaw, s)
	return { TailA = { r = { a, yaw or 0, 0 } }, TailB = { r = { b, 0, 0 }, s = s } }
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	local keys = {
		K(0, "Quad", merge({ Body = rest(), Head = rest(), FistL = rest(), FistR = rest() }, dev(0, 0))),
		K(windup - 0.05, "Quad", merge({
			Body = { p = { 0, -0.04, 0.08 }, r = { -4, 0, 0 }, s = { 1.06, 0.92, 1.06 } }, Head = { r = { -10, 0, 0 } },
			FistR = { r = { 20, -30, 0 }, p = { 0.03, 0.03, 0.04 } }, FistL = { p = { 0, 0.02, 0.02 } },
		}, dev(-30, -20))),
		K(windup, "Quad", merge({
			Body = { p = { 0, -0.04, 0.08 }, r = { -4, 0, 0 }, s = { 1.06, 0.92, 1.06 } }, Head = { r = { -10, 0, 0 } },
			FistR = { r = { 20, -30, 0 }, p = { 0.03, 0.03, 0.04 } }, FistL = { p = { 0, 0.02, 0.02 } },
		}, dev(-30, -20))),
		-- the pounce: up and forward, the tail streaming straight back
		K(windup + 0.03, "Quad", merge({ Body = { p = { 0, 0.07, -0.08 }, r = { -6, 0, 0 }, s = { 0.97, 1.04, 0.97 } } }, dev(-24, -14))),
		K(ti, "Quad", merge({
			Body = { p = { 0, 0.03, -0.15 }, r = { -4, 0, 0 }, s = { 1.06, 0.94, 1.06 } }, Head = { r = { -4, 0, 0 } },
			FistR = { r = { -30, 40, 0 }, p = { -0.04, 0, -0.1 }, s = 1.2 },
		}, dev(-20, -10))),
		K(th, "Quad", merge({ Body = { p = { 0, 0, -0.15 }, s = { 1.04, 0.96, 1.04 } }, FistR = { r = { -24, 34, 0 }, p = { -0.03, 0, -0.08 }, s = 1.1 }, FistL = rest() }, dev(-10, -6))),
		K(tJ - 0.04, "Quad", { FistL = { r = { 15, 0, 0 }, p = { 0, 0.02, 0.04 } }, FistR = rest() }),
		K(tJ, "Quad", { FistL = { p = { 0, 0, -0.25 }, s = 1.2 } }),
		K(endT, "Back", merge({ Body = rest(), Head = rest(), FistL = rest(), FistR = rest() }, dev(0, 0))),
	}
	return Lib.expand(Lib.sorted(keys), geo, NEST)
end

-- the gloat at t0: sits back, the tail wagging fast (+-18 every 0.05 s), the head tilted 10 (the tongue out of the mesh's grin)
local function gloat(t0)
	local keys = {
		K(t0, "Quad", merge({ Body = rest(), Head = rest() }, dev(0, 0))),
		K(t0 + 0.08, "Quad", merge({ Body = { p = { 0, 0.01, 0.03 }, r = { 8, 0, 0 } }, Head = { r = { 4, 0, 10 } } }, dev(10, 6, 18))),
	}
	local w = 18
	for i = 1, 4 do
		w = -w
		table.insert(keys, K(t0 + 0.08 + i * 0.05, "Quad", dev(10, 6, w)))
	end
	table.insert(keys, K(t0 + 0.29, "Quad", merge({ Body = { p = { 0, 0.01, 0.03 }, r = { 8, 0, 0 } }, Head = { r = { 4, 0, 10 } } }, dev(10, 6, 0))))
	table.insert(keys, K(t0 + 0.35, "Back", merge({ Body = rest(), Head = rest() }, dev(0, 0))))
	return Lib.expand(Lib.sorted(keys), geo, NEST)
end

local pair = Lib.attackPair(strike, gloat, { strike = "FistR", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat

-- the guard with THE WAG: the scorpion's guard pose (tailed.lua: body 1.05 wide / 0.95 tall, hop 0.02 H at 0.5 s, claws forward, the tail in its S + a 3 / -2 sway) with
-- TailA yawing +-10, holding 0.085 s and flipping in 0.04 s, eight flips a loop (4 Hz). Absolute tail angles (the guard's own).
do
	local keys = {}
	local function at(t, w)
		local bob = 0.5 - 0.5 * math.cos(2 * math.pi * t)
		return K(t, "Linear", {
			Body = { p = { 0, 0.02 * bob, 0 }, s = { 1.05, 0.95, 1.05 } },
			FistL = { p = { 0, 0.02, -0.03 } }, FistR = { p = { 0, 0.02, -0.03 } },
			TailA = { r = { gA[1] + 3 * bob, w, 0 } }, TailB = { r = { gB[1] - 2 * bob, -0.4 * w, 0 } },
		})
	end
	local w = 10
	table.insert(keys, at(0, w))
	for i = 0, 7 do
		local t = i * 0.125
		table.insert(keys, at(t + 0.085, w))
		w = -w
		table.insert(keys, at(t + 0.125, w))
	end
	pair.guard = { length = 1.0, loop = true, blendIn = 0.12, keys = Lib.expand(keys, geo, NEST) }
end
-- The big hit and the stagger: the comet tail is flung UP (TailA -12, TailB -10) as the body tips back 12, never swung down (tailed.lua's 30 / 24 on top of the guard put
-- the streak 0.094 H under the pad; edit-mode sum of guard + stagger, 2026-11-30); the recovery eases with Quad (no Back overshoot), a 0.04 H hold lift (as the newt's).
do
	local lift = geo.back * math.sin(math.rad(12))
	local hitBig = {
		length = 0.3, flashAt = 0, impactAt = 0, perfectScale = 1.25,
		keys = Lib.expand(Lib.sorted({
			K(0, "Quad", merge({ FistL = rest(), FistR = rest(), Body = rest(), Head = rest() }, dev(0, 0))),
			K(0.06, "Quad", merge({
				Body = { p = { 0, lift, 0.2 }, r = { 12, 0, 0 }, s = { 1.1, 0.9, 1.1 } },
				FistL = { p = { 0, -0.1, 0 } }, FistR = { p = { 0, -0.1, 0 } }, Head = { r = { 20, 0, 0 } },
			}, dev(-12, -10))),
			K(0.15, "Quad", merge({ Body = { p = { 0, 0, 0.2 }, r = { -6, 0, 0 }, s = 1 }, Head = rest() }, dev(-6, -4))),
			K(0.16, "Quad", { FistL = { p = { 0, -0.1, 0 } }, FistR = { p = { 0, -0.1, 0 } } }),
			K(0.3, "Back", merge({ FistL = rest(), FistR = rest(), Body = rest() }, dev(0, 0))),
		}), geo, NEST),
	}
	pair.hitBig = hitBig
	pair.staggered = Lib.stagger(hitBig, { outEase = "Quad", holdLift = 0.04 })
end
return pair
