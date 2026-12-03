--!nonstrict
-- Moves/sig/sp_scrap: Rascal Ringtail, the red panda (M75-MOVES; m7.5-contract.md 5; spec 2.3), a plain biped (the biped set; no leg groups: the round body stands on its own feet) with
-- a ringed tail (TailA, TailB rides TailA: Lib.expand makes its flat poses). It is a special: it never fights, so no attack; its moves are the placed boss's.
--   idle / halfIdle  the bob (0.03 / 0.015 H) and the tail swaying (TailA yaw +-8 each 1.5 s, TailB lagging: the rings show from the front).
--   bigScary  1.7 s, an overlay on halfIdle (the client plays it every 14 s, Config.Feel.PANDA.SCARY_EVERY_S): 0.25 s REARS (body back 18, both mitts up over the head 165 and
--             swollen to 1.2), 0.55-1.0 WOBBLES (roll +-7, +-9 on a Sine, the tail whipping), 1.1 s TIPS OVER (roll 80, the mitts flopped), 1.28 s lies there, 1.45 s SPRINGS UP (Back).
--   dash      0.32 s loop (blendIn 0.06): the gallop on all fours: body pitched 50 forward, the mitts alternating (70 / 110) a half-cycle apart, a 0.03 H bob, the tail streaming.
--   slap      0.4 s overlay, impact at 0.18 s: the right mitt up over the head (170), then SLAPS down (20, pop 1.2, 0.15 H forward), the body lunging 8; strike part FistR.
--   shadowBox 2.4 s overlay: both mitts jabbing in turn (0.2 s a jab, 90 out), the body dodging (roll +-10), the head weaving, a victory pump at 2.0 s (both mitts up 160).
local Geo = require(script.Parent.Parent._geo7)
local Lib = require(script.Parent.Parent._lib)
local Z = require(script.Parent.Parent._z7)
local K, rest, R = Lib.K, Lib.rest, Z.R

local geo = Geo.sp_scrap
local NEST = { parent = "TailA", children = { "TailB" } }
local function tail(y, b)
	return { TailA = { r = { 0, y, 0 } }, TailB = { r = { 0, b or -y * 0.6, 0 } } }
end
local function tailRest()
	return { TailA = rest(), TailB = rest() }
end

local pair = {}

-- idle and halfIdle: the set's bob with the tail's sway (the 6.0 s loop: +8 at 1.5, -8 at 3.0 ... back at 6.0)
local function idleOf(amp)
	local extra = {}
	for i = 1, 3 do
		local y = ((i % 2 == 1) and 8 or -8)
		table.insert(extra, { i * 1.5, "Sine", tail(y) })
	end
	local mv = Z.idle(amp, extra, { "TailA", "TailB" })
	mv.keys = Lib.expand(mv.keys, geo, NEST)
	return mv
end
pair.idle = idleOf(0.03)
pair.halfIdle = idleOf(0.015)

-- Big Scary
do
	local mitts = { r = { 165, 0, 0 }, s = 1.2 }
	local down = { r = { 20, 0, 0 } }
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest(), TailA = rest(), TailB = rest() }),
		K(0.25, "Quad", { Body = { p = { 0, 0.02, 0 }, r = { 18, 0, 0 } }, Head = R(12), FistL = mitts, FistR = mitts }),
		K(0.55, "Sine", { Body = { p = { 0, 0.02, 0 }, r = { 18, 0, 7 } }, TailA = R(0, 15), TailB = R(0, -10) }),
		K(0.70, "Sine", { Body = { p = { 0, 0.02, 0 }, r = { 18, 0, -7 } }, TailA = R(0, -15), TailB = R(0, 10) }),
		K(0.85, "Sine", { Body = { p = { 0, 0.02, 0 }, r = { 18, 0, 9 } }, TailA = R(0, 18), TailB = R(0, -12) }),
		K(1.00, "Sine", { Body = { p = { 0, 0.02, 0 }, r = { 18, 0, -9 } }, TailA = R(0, -18), TailB = R(0, 12) }),
		-- tips over onto its side, the mitts flopping
		K(1.10, "QuadIn", { Body = { p = { 0, 0.02, 0 }, r = { 0, 0, 80 } }, FistL = down, FistR = down, Head = rest(), TailA = R(0, 10), TailB = R(0, -6) }),
		K(1.28, "Quad", { Body = { p = { 0, 0.02, 0 }, r = { 0, 0, 80 } } }),
		-- springs up
		K(1.45, "Back", { Body = rest(), FistL = rest(), FistR = rest(), TailA = rest(), TailB = rest() }),
		K(1.7, "Quad", { Body = rest() }),
	}
	pair.bigScary = { length = 1.7, keys = Lib.expand(Lib.sorted(keys), geo, NEST) }
end

-- the gallop
do
	local function pose(lo, hi, bob, tl)
		return {
			Body = { p = { 0, bob, 0 }, r = { -50, 0, 0 } }, Head = R(30),
			FistL = { r = { lo, 0, 0 } }, FistR = { r = { hi, 0, 0 } },
			TailA = { r = { 0, tl, 0 } }, TailB = { r = { 0, -tl * 0.6, 0 } },
		}
	end
	local keys = {
		K(0, "Sine", pose(70, 110, 0, 10)),
		K(0.08, "Sine", pose(90, 90, 0.03, 0)),
		K(0.16, "Sine", pose(110, 70, 0, -10)),
		K(0.24, "Sine", pose(90, 90, 0.03, 0)),
		K(0.32, "Sine", pose(70, 110, 0, 10)),
	}
	pair.dash = { length = 0.32, loop = true, blendIn = 0.06, keys = Lib.expand(keys, geo, NEST) }
end

-- the slap
pair.slap = {
	length = 0.4, impactAt = 0.18, strike = "FistR", flashAt = 0.18,
	keys = Lib.sorted({
		K(0, "Quad", { Body = rest(), FistR = rest(), Head = rest() }),
		K(0.1, "Quad", { FistR = { r = { 170, 0, 0 }, p = { 0, 0.04, 0.03 } }, Body = { r = { 6, 0, 0 } } }),
		K(0.18, "Quad", { FistR = { r = { 20, 0, 0 }, p = { 0, 0, -0.15 }, s = 1.2 }, Body = { p = { 0, 0, -0.06 }, r = { -8, 0, 0 } }, Head = R(-8) }),
		K(0.26, "Quad", { FistR = { r = { 20, 0, 0 }, p = { 0, 0, -0.12 }, s = 1.1 } }),
		K(0.4, "Back", { Body = rest(), FistR = rest(), Head = rest() }),
	}),
}

-- the shadow-box: jabs in turn with the body dodging, a pump at the end
do
	local keys = { K(0, "Quad", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest() }) }
	local t, side = 0.2, 1
	while t < 1.9 do
		local f = (side == 1) and "FistL" or "FistR"
		table.insert(keys, K(t, "Quad", { [f] = { r = { 90, 0, 0 }, p = { 0, 0, -0.1 }, s = 1.1 }, Body = { r = { 0, 0, 10 * side } }, Head = R(0, 0, -8 * side) }))
		table.insert(keys, K(t + 0.1, "Quad", { [f] = rest() }))
		t += 0.2
		side = -side
	end
	local up = { r = { 160, 0, 0 }, s = 1.2 }
	table.insert(keys, K(2.0, "Quad", { FistL = up, FistR = up, Body = { p = { 0, 0.03, 0 } }, Head = R(10) }))
	table.insert(keys, K(2.4, "Back", { FistL = rest(), FistR = rest(), Body = rest(), Head = rest() }))
	pair.shadowBox = { length = 2.4, keys = Lib.sorted(Lib.mergeSameTime(keys)) }
end
return pair
