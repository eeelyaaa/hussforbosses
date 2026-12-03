--!nonstrict
-- Moves/sig/z7_t1b: Munch Fern (M75-MOVES), a squat stomper (squat.lua's set). Head = the trap's lower jaw (hinge at the back of the trap, +0.4 studs behind the
-- stalk), Sig = the lid (the upper jaw, its own hinge 0.8 studs higher): the jaws are keyed APART here (squat.lua's `face` turns them together). Leaf fists, root-ball feet.
-- Personality: ROOTS PLANTED, THE CHOMP, hops on its root ball.
--   idle      6.0 s, the bob plus two hops on the root ball (1.4 s and 4.0 s: up 0.07 H and down in 0.35 s, squashed on landing) and the trap chattering (3 quick
--             half-opens) after each; halfIdle: one hop at 3.0 s.
--   attack    0.45 s "trap opens wide, CHOMP, leaf-fist double slap": 0.00-0.15 the roots plant (body squashes 0.05 H lower, wider), the trap opens wide (lid up 45,
--             lower jaw down 30); 0.15-0.21 the body lunges a step (0.12 H) and the jaws SNAP SHUT (impact 0.21 s, strike part Sig, BossFx puff, pop 1.2); 0.30 s the left leaf
--             slaps (0.20 H out), 0.36 s the right (impact 2 at 0.33 s is the first slap).
--   hitGood / hitPerfect  snaps shut and shivers: both jaws shut tight and the body shakes 4 degrees side to side.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat.
local Squat = require(script.Parent.Parent.squat)
local Geo = require(script.Parent.Parent._geo7)
local Lib = require(script.Parent.Parent._lib)
local Z = require(script.Parent.Parent._z7)
local K, rest, R = Lib.K, Lib.rest, Z.R

local geo = Geo.z7_t1b
local function jaws(open) -- open 0..1: lid up 45, lower jaw down 30
	return { Sig = R(45 * open), Head = R(-30 * open) }
end
local OPEN = jaws(1)

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local planted = { p = { 0, -0.05, 0.02 }, s = { 1.1, 0.9, 1.1 } }
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), Sig = rest(), FistL = rest(), FistR = rest() }),
		K(windup - 0.05, "Quad", { Body = planted, Head = OPEN.Head, Sig = OPEN.Sig, FistL = { p = { 0, 0.04, 0.03 } }, FistR = { p = { 0, 0.04, 0.03 } } }),
		K(windup, "Quad", { Body = planted, Head = OPEN.Head, Sig = OPEN.Sig, FistL = { p = { 0, 0.04, 0.03 } }, FistR = { p = { 0, 0.04, 0.03 } } }),
		-- the lunge, the jaws still wide
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.03, -0.08 }, s = { 0.98, 1.04, 0.98 } } }),
		-- CHOMP: shut tight (a few degrees past, so the teeth bite on the impact frame), the body stretched a step in
		K(ti, "Quad", { Body = { p = { 0, 0, -0.12 }, s = { 1.06, 0.94, 1.06 } }, Head = R(4), Sig = { r = { -6, 0, 0 }, s = 1.2 } }),
		K(th, "Quad", { Body = { p = { 0, 0, -0.12 }, s = { 1.04, 0.96, 1.04 } }, Head = R(2), Sig = { r = { -4, 0, 0 }, s = 1.1 } }),
		-- the double slap
		K(th + 0.03, "Quad", { FistL = { p = { 0, 0, -0.2 }, s = 1.2 } }),
		K(th + 0.07, "Quad", { FistL = { p = { 0, 0.02, -0.02 } } }),
		K(th + 0.09, "Quad", { FistR = { p = { 0, 0, -0.2 }, s = 1.2 } }),
		K(endT, "Back", { Body = rest(), Head = rest(), Sig = rest(), FistL = rest(), FistR = rest() }),
	}
	return Lib.sorted(keys)
end

local function gloat(t0)
	local out = {}
	for _, k in ipairs(Squat._gloat(t0)) do
		table.insert(out, k)
	end
	-- the trap chatters with the two pumps
	table.insert(out, K(t0 + 0.05, "Quad", { Head = R(-14), Sig = R(18) }))
	table.insert(out, K(t0 + 0.11, "Quad", { Head = rest(), Sig = rest() }))
	table.insert(out, K(t0 + 0.17, "Quad", { Head = R(-14), Sig = R(18) }))
	table.insert(out, K(t0 + 0.23, "Quad", { Head = rest(), Sig = rest() }))
	return out
end

local pair = Lib.attackPair(strike, gloat, { strike = "Sig", second = true })
pair.gloat = { length = 0.35, keys = Lib.sorted(Lib.mergeSameTime(gloat(0))) }
pair.cheer = pair.gloat

-- snaps shut and shivers (0.15 / 0.2 s hits)
local function shiver(length, squash)
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), Sig = rest() }),
		K(0.03, "Quad", { Body = { r = { 0, 0, 4 }, s = { 1.08 * squash, 0.92, 1.08 * squash } }, Head = R(5), Sig = R(-5) }),
		K(0.06, "Quad", { Body = { r = { 0, 0, -4 }, s = { 1.04, 0.96, 1.04 } } }),
		K(0.09, "Quad", { Body = { r = { 0, 0, 3 } } }),
		K(length, "Back", { Body = rest(), Head = rest(), Sig = rest() }),
	}
	if length > 0.15 then
		table.insert(keys, #keys, K(0.13, "Quad", { Body = { r = { 0, 0, -3 } } }))
	end
	return keys
end
pair.hitGood = { length = 0.15, flashAt = 0, impactAt = 0, keys = Lib.sorted(shiver(0.15, 1)) }
pair.hitPerfect = { length = 0.2, flashAt = 0, impactAt = 0, keys = Lib.sorted(shiver(0.2, 1.04)) }

-- ROOTS PLANTED, hops on its root ball: up 0.07 H in 0.15 s, down in 0.2, squashed on landing, the trap chattering after
local function hop(t)
	return {
		{ t, "Quad", { Body = { p = { 0, 0.07, 0 }, s = { 0.96, 1.05, 0.96 } } } },
		{ t + 0.2, "QuadIn", { Body = { p = { 0, 0, 0 }, s = { 1.08, 0.92, 1.08 } } } },
		{ t + 0.3, "Quad", { Body = rest() } },
		{ t + 0.4, "Quad", { Head = R(-14), Sig = R(18) } },
		{ t + 0.47, "Quad", { Head = rest(), Sig = rest() } },
		{ t + 0.54, "Quad", { Head = R(-14), Sig = R(18) } },
		{ t + 0.61, "Quad", { Head = rest(), Sig = rest() } },
		{ t + 0.68, "Quad", { Head = R(-14), Sig = R(18) } },
		{ t + 0.75, "Quad", { Head = rest(), Sig = rest() } },
	}
end
do
	local extra = hop(1.4)
	for _, e in ipairs(hop(4.0)) do
		table.insert(extra, e)
	end
	pair.idle = Z.idle(0.02, extra, { "Sig" })
	pair.halfIdle = Z.idle(0.01, hop(3.0), { "Sig" })
end
return pair
