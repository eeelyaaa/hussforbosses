--!nonstrict
-- Moves/sig/z1_t0: the Bag Brute's moves (M5-B-2; look sheet requirements/m5-bag-boss-look.md section 5, m5-design.md section 3). The punching-bag
-- boss is a rearing swayer (body type 5) that stands on a weighted base and rocks from it; the base never tilts, so no pose sinks it into the pad.
-- Groups: Body (the base, the root), Upper (the lower bag, pivot on the base's top), Head (the upper bag with the face, rides Upper), FistL / FistR
-- (the gloves, ride Upper), Sig (the snapped chain and hook, rides Head). Angles are about each group's pivot, degrees, +x leans back (the swayer's
-- convention); fractions of H = 4.05. Pivots and the measured `lie` / `back` are in Moves/_geo.lua z1_t0.
--
--   Swing Slam, `attack` 0.45 s (`lastHeart` 1.0 s is the same with the 0.2 s wind-up, then the swayer's gloat):
--     0.00 to 0.10  Upper rocks back 25 degrees, Head 6 more, the gloves pull back 0.08 H and out 0.03 H, the hook whips FORWARD 40 degrees;
--                   the base squashes 4 percent (no dip: the base is on the pad, a dip is a sink)
--     0.10 to 0.15  the shudder: Upper alternates 25 +- 2 degrees every 0.0125 s, the hook rattles 40 +- 8 degrees against it (the chain rattle the
--                   sound hangs on); held to 0.15 = the wind-up's end (Moves.windupEnd), so `windup` (derived) is exactly this
--     0.15 to 0.21  the base hops forward 0.25 H, Upper swings through to 15 degrees FORWARD, Head nods 12, FistL lands at 0.21 (impact, the heart
--                   breaks), the hook lashes back 25 degrees
--     0.21 to 0.27  FistR lands 0.06 s later (impact2: the one-two), the hook settles; held to 0.33; back to guard by 0.45
--   guard (loop 1.0 s): the bag rocks 6 degrees side to side on a Sine, on the rim of its base (lifted so the low side only touches the pad), the hook swings 10 degrees the other way, the gloves bob 0.03 H twice a swing.
--   idle (loop 2.4 s): the same pendulum, slow, like a bag that was just hit. halfIdle: half of it.
--   defeat 0.8 s: Upper wobbles, the gloves flop out to the sides, the hook comes off (it swings out and falls 0.25 H, returns with the rest pose
--   for the carry), the bag tips back 85 degrees and thuds (lifted by the measured `lie`), then hops onto the player's head.
-- Every pose is a rest key at its ends so a loop closes and a move ends in rest. No mesh scales beyond Body's 0.85 .. 1.15.
local Swayer = require(script.Parent.Parent.swayer)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local rest, K, sorted, merge = Lib.rest, Lib.K, Lib.sorted, Lib.merge

local geo = Geo.creatures.z1_t0
local NEST = { parent = "Upper", children = { "Head", "FistL", "FistR" } }

-- The Upper rim dips into the base when the bag leans; this lifts it by half the rim's drop (a tenth of a stud at 15 degrees) so the bag reads as
-- rocking ON the base, not through it. Half the base radius over H x sin of the lean (the base is 1.08 studs across, H 4.05).
local RIM = 0.5 * 1.08 / 4.05
local function lift(deg)
	return RIM * math.abs(math.sin(math.rad(deg)))
end

-- The upper body's pose: Upper turns ux back (and uz sideways), Head hx more (local), the gloves fl / fr shifted (p), the hook sx about x and sz about z
-- (local to the Head), sp the hook's own shift.
local function up(ux, hx, fl, fr, sx, uz, sp, sz)
	return {
		Upper = { r = { ux, 0, uz or 0 }, p = { 0, math.max(lift(ux), lift(uz or 0)), 0 } },
		Head = { r = { hx, 0, 0 } },
		FistL = { p = fl },
		FistR = { p = fr },
		Sig = { r = { sx or 0, 0, sz or 0 }, p = sp or { 0, 0, 0 } },
	}
end
local function upRest()
	return { Upper = rest(), Head = rest(), FistL = rest(), FistR = rest(), Sig = rest() }
end

local PULL_L, PULL_R = { -0.03, 0, 0.08 }, { 0.03, 0, 0.08 } -- the gloves drawn back and out (the swayer's fists are x = -0.2667 / +0.2667)
local HIT = { 0, 0, -0.10 } -- a glove thrown forward

-- The Swing Slam. windup: 0.15 (0.2 for lastHeart); endT: back at guard.
local function swingSlam(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local wind = function(shudder, hook)
		return merge({ Body = { p = { 0, 0, 0.04 }, s = { 1.04, 0.96, 1.04 } } }, up(25 + shudder, 6, PULL_L, PULL_R, hook))
	end
	local keys = {
		K(0, "Quad", merge({ Body = rest() }, upRest())),
		K(windup - 0.05, "Quad", wind(0, -40)),
	}
	-- the shudder: three alternating 2 degree turns of the bag and 8 degree rattles of the hook, ending on the held pose
	for i = 1, 3 do
		local sign = (i % 2 == 1) and 1 or -1
		table.insert(keys, K(windup - 0.05 + i * 0.0125, "Sine", up(25 + sign * 2, 6, PULL_L, PULL_R, -40 - sign * 8)))
	end
	table.insert(keys, K(windup, "Quad", wind(0, -40)))
	table.insert(keys, K(windup + 0.03, "Quad", { Body = { p = { 0, 0.03, -0.1 }, s = { 0.98, 1.03, 0.98 } } }))
	table.insert(keys, K(ti, "Back", { Body = { p = { 0, 0, -0.25 }, s = { 1.06, 0.94, 1.06 } } }))
	-- the swing through: FistL lands at ti, FistR 0.06 s later; the hook lashes back as the bag goes forward
	table.insert(keys, K(ti, "Quad", up(-15, -12, HIT, PULL_R, 25)))
	table.insert(keys, K(th, "Quad", merge({ Body = { p = { 0, 0, -0.25 }, s = { 1.06, 0.94, 1.06 } } }, up(-15, -12, HIT, HIT, 8))))
	table.insert(keys, K(th + 0.06, "Quad", up(-15, -12, HIT, HIT, -6)))
	table.insert(keys, K(endT, "Back", merge({ Body = rest() }, upRest())))
	return Lib.expand(sorted(keys), geo, NEST), ti, th
end

-- A sampled swing: n segments, Linear; amp the bag's lean (the whole bag on its base's rim) (degrees), `hook` the hook's counter-swing, `bob` the gloves' bob. length seconds.
local function pendulum(length, n, amp, hook, bob)
	local keys = {}
	for i = 0, n do
		local ph = i / n
		local lean = amp * math.sin(2 * math.pi * ph)
		local counter = -hook * math.sin(2 * math.pi * (ph - 0.1)) -- the hook lags the bag a tenth of a swing, the other way
		local b = bob * (0.5 - 0.5 * math.cos(4 * math.pi * ph)) -- two bobs a swing
		-- the whole bag rocks on the rim of its weighted base (a rocking toy): the base is lifted by the rim's drop, 1.08 studs x sin(lean) / H, so the low
		-- side just touches the pad and nothing sinks; Upper stays square on the base so the wind-up poses added on top of this loop read the same
		local rim = 1.08 / 4.05 * math.abs(math.sin(math.rad(lean)))
		table.insert(keys, K(ph * length, "Linear", merge({ Body = { r = { 0, 0, lean }, p = { 0, rim, 0 } } }, up(0, 0, { 0, b, 0 }, { 0, b, 0 }, 0, 0, nil, counter))))
	end
	return Lib.expand(sorted(keys), geo, NEST)
end

local function pendulumMove(length, n, amp, hook, bob)
	return { length = length, loop = true, blendIn = 0.12, keys = pendulum(length, n, amp, hook, bob) }
end

-- attack and lastHeart
local attackKeys, ti, th = swingSlam(0.15, 0.45)
local attack = { length = 0.45, impactAt = ti, impact2At = th, strike = "FistL", windupStill = true, keys = attackKeys } -- windupStill: M5 G2

local lastKeys, ti2, th2 = swingSlam(0.2, 0.65)
for _, k in ipairs(Swayer.gloat(geo, 0.65)) do
	table.insert(lastKeys, k)
end
local lastHeart = { length = 1.0, impactAt = ti2, impact2At = th2, strike = "FistL", keys = sorted(lastKeys) }

-- defeat, 0.8 s. Upper wobbles side to side (the base stays down: a Body wobble would put the base's rim 0.19 studs into the pad), the gloves
-- flop out to the sides and the hook comes off; then the whole bag tips back 85 degrees, lifted by the measured lie, and hops.
local OUT_L, OUT_R = { -0.10, -0.10, 0 }, { 0.10, -0.10, 0 }
local FLOP_L, FLOP_R = { -0.12, -0.05, 0 }, { 0.12, -0.05, 0 }
local defeatKeys = Lib.expand(sorted({
	K(0, "Quad", merge({ Body = rest() }, upRest())),
	K(0.05, "Quad", up(0, 0, { 0, 0, 0 }, { 0, 0, 0 }, 0, 10, nil, -14)),
	K(0.10, "Quad", up(0, 0, { 0, 0, 0 }, { 0, 0, 0 }, 0, -10, nil, 14)),
	K(0.15, "Quad", up(0, 0, { 0, 0, 0 }, { 0, 0, 0 }, 0, 10, nil, -14)),
	K(0.20, "Quad", up(0, 0, { 0, 0, 0 }, { 0, 0, 0 }, 0, -10, nil, 14)),
	K(0.30, "Quad", merge({ Body = rest() }, up(10, 6, OUT_L, OUT_R, 50, 0, { 0, -0.10, 0 }))),
	-- the flop is keyed in steps: the rear's depth grows as sin(angle), the lift only linearly, so one 85 degree key would sink the base mid-fall
	-- (measured 0.16 studs at 47 degrees). Each key's lift = 1.08 studs x sin(angle) / H + 0.02 (the rear reaches 1.08 studs behind the feet).
	K(0.34, "Quad", { Body = { r = { 30, 0, 0 }, p = { 0, 0.155, 0 } } }),
	K(0.38, "Quad", { Body = { r = { 55, 0, 0 }, p = { 0, 0.238, 0 } } }),
	K(0.42, "Quad", { Body = { r = { 75, 0, 0 }, p = { 0, 0.278, 0 } } }),
	K(0.45, "Quad", merge({ Body = { r = { 85, 0, 0 }, p = { 0, geo.lie, 0 } } }, up(-12, -6, FLOP_L, FLOP_R, 60, 0, { 0, -0.25, 0 }))),
	K(0.50, "Quad", merge({ Body = { r = { 85, 0, 0 }, p = { 0, geo.lie, 0 } } }, up(-12, -6, FLOP_L, FLOP_R, 60, 0, { 0, -0.25, 0 }))),
	K(0.65, "Quad", merge({ Body = { r = { 40, 0, 0 }, p = { 0, 0.6, 0 } } }, up(8, 4, { 0, 0, 0 }, { 0, 0, 0 }, 0))),
	K(0.80, "Back", upRest()),
	K(0.80, "Quad", { Body = rest() }), -- the base comes down without the Back ease's overshoot (it would dip under the pad)
}), geo, NEST)
local defeat = { length = 0.8, final = "hold", suppressBase = true, flashAt = 0.45, hopWindow = { 0.5, 0.8 }, keys = defeatKeys }

-- hitBig (the big hit's reel, and the base of the counter's `staggered`): the swayer's, but the gloves drop 0.10 H, not 0.20 H. The bag's gloves hang at
-- 0.2 H above the pad, so the swayer's 0.20 H drop plus the forward rock put a glove corner 0.28 studs into the pad (measured in play mode); the lift
-- under the 12 degree tilt is the measured `back` x sin 12 (_geo), and the 6 degree forward rock after it lifts 0.03 H (its front rim was 0.11 studs under).
local lift12 = geo.back * math.sin(math.rad(12))
local DROP = { 0, -0.10, 0 }
local function allRest()
	return merge({ Body = rest() }, upRest())
end
local hitBig = {
	length = 0.3, flashAt = 0, impactAt = 0, perfectScale = 1.25,
	keys = Lib.expand(sorted({
		K(0, "Quad", allRest()),
		K(0.06, "Quad", merge({ Body = { p = { 0, lift12, 0.2 }, r = { 12, 0, 0 }, s = { 1.1, 0.9, 1.1 } } }, up(12, 8, DROP, DROP, 0))),
		K(0.15, "Quad", merge({ Body = { p = { 0, 0.03, 0.2 }, r = { -6, 0, 0 }, s = 1 } }, up(-4, -2, DROP, DROP, 0))),
		K(0.3, "Back", allRest()),
	}), geo, NEST),
}

local set = {
	hitBig = hitBig,
	staggered = Lib.stagger(hitBig),
	attack = attack,
	lastHeart = lastHeart,
	guard = pendulumMove(1.0, 12, 6, 10, 0.03),
	idle = pendulumMove(2.4, 16, 6, 10, 0.03),
	halfIdle = pendulumMove(2.4, 16, 3, 5, 0.015),
	defeat = defeat,
}
-- the hook rides the Head (which rides Upper): once per move table, after the Head is flat
Lib.followAll(set, geo, "Head", "Sig")
return set
