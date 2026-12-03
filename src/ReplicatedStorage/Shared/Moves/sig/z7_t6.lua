--!nonstrict
-- Moves/sig/z7_t6: Rumble Rex (M75-MOVES), a biped with legs (the `legged` set; 14 studs, the zone's Mythic: huge head and tail on the Body, tiny red-gloved arms). Personality: TRIES TO
-- JAB, CANNOT REACH, LOOKS AT ITS ARMS, HEADBUTTS; ON DEFEAT IT FALLS APART INTO A NEAT PILE OF BRICKS AND ONE GLOVE WAVES.
--   attack    0.45 s: 0.00-0.10 the right glove jabs (arm 90, 0.05 H out: it is too short: nothing is near), 0.10-0.15 the head drops and turns 15 to LOOK AT THE ARM; 0.15-0.21
--             the head rears back 18 (0.18 s) and then the HEADBUTT: a step in (0.14 H), the head drives down 40 (impact 0.21 s, strike part Head); held to 0.27, recovered by 0.45.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the legged set's gloat.
--   idle      the bob plus the jab-and-look (1.5 s: the glove jabs 0.05 H out, 2.0 s: the head tilts down and to the side for 0.7 s, the gloves wiggle).
--   defeat    0.8 s, held (final = hold), no hop (it stays where it fell): 0.06-0.18 it trembles (roll +-5); 0.22 the head pops up and off (up 0.1 H, turning); 0.30 the knees buckle and
--             the arms droop; 0.42 everything falls into the pile: the body drops 0.13 H to the floor, the head rolls forward (-80), the legs fold outward (+-80 about the hips) and the
--             gloves drop outward (+-55) onto the floor (the p values put each group's lowest corner at 0.012 H: measured from _geo7's boxes, M75-MOVES); from 0.5 the right glove
--             rises and WAVES (z 150 and 125, four waves) and holds up at 0.8 s.
local Legged = require(script.Parent.Parent.legged)
local Geo = require(script.Parent.Parent._geo7)
local Lib = require(script.Parent.Parent._lib)
local Z = require(script.Parent.Parent._z7)
local K, rest, R = Lib.K, Lib.rest, Z.R

local geo = Geo.z7_t6
local G = 60
local function arm(abs, p, s)
	return { r = { abs - G, 0, 0 }, p = p, s = s }
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local lookDown = { r = { -22, 15, 0 }, p = { 0, -0.01, 0 } }
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest(), LegL = rest(), LegR = rest() }),
		-- the jab that cannot reach
		K(0.06, "Quad", { FistR = arm(92, { 0, 0, -0.05 }) }),
		K(windup - 0.07, "Quad", { FistR = arm(92, { 0, 0, -0.05 }), Head = rest() }),
		-- looks at its arm
		K(windup - 0.03, "Quad", { FistR = arm(70), Head = lookDown, Body = { p = { 0, -0.01, 0.01 } } }),
		K(windup, "Quad", { FistR = arm(70), Head = lookDown, Body = { p = { 0, -0.01, 0.01 } } }),
		-- rears back to headbutt
		K(windup + 0.03, "Quad", { Head = { r = { 18, 0, 0 }, p = { 0, 0.01, 0.03 } }, Body = { p = { 0, 0, 0.04 }, r = { 6, 0, 0 } }, LegL = R(-10) }),
		K(ti, "Quad", {
			Body = { p = { 0, 0, -0.14 }, r = { -5, 0, 0 }, s = { 1.04, 0.96, 1.04 } }, Head = { r = { -40, 0, 0 }, p = { 0, -0.03, -0.1 } },
			FistR = rest(), LegL = R(20), LegR = R(-8),
		}),
		K(th, "Quad", { Head = { r = { -34, 0, 0 }, p = { 0, -0.03, -0.1 } } }),
		K(endT, "Back", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest(), LegL = rest(), LegR = rest() }),
	}
	return Lib.sorted(Lib.mergeSameTime(keys))
end

local pair = Lib.attackPair(strike, function(t0)
	return Legged.gloat(geo, t0)
end, { strike = "Head", second = false })
pair.gloat = { length = 0.35, keys = Legged.gloat(geo, 0) }
pair.cheer = pair.gloat

-- idle: the glove jab that falls short, then the look at the arms
local function wiggle(t0)
	return {
		{ t0, "Quad", { FistL = R(14), FistR = R(-10) } }, { t0 + 0.15, "Quad", { FistL = R(-10), FistR = R(14) } },
		{ t0 + 0.3, "Quad", { FistL = R(14), FistR = R(-10) } }, { t0 + 0.45, "Quad", { FistL = rest(), FistR = rest() } },
	}
end
local function personality(half)
	local extra = {
		{ 1.5, "Quad", { FistR = { r = { 95, 0, 0 }, p = { 0, 0, -0.05 } } } }, { 1.7, "Quad", { FistR = { r = { 95, 0, 0 }, p = { 0, 0, -0.05 } } } },
		{ 1.9, "Quad", { FistR = rest() } },
	}
	if not half then
		table.insert(extra, { 2.1, "Quad", { Head = { r = { -20, 14, 0 } } } })
		table.insert(extra, { 2.8, "Quad", { Head = rest() } })
		for _, e in ipairs(wiggle(2.2)) do
			table.insert(extra, e)
		end
	end
	return extra
end
pair.idle = Z.idle(0.03, personality(false), { "FistL", "FistR" })
pair.halfIdle = Z.idle(0.015, personality(true), { "FistR" })

-- the defeat (see the header). Body drops 0.13 H (its lowest point, the belly and tail, is 0.143 H up); the others' p.y put each lowest corner at 0.012 H.
do
	local fall = { p = { 0, -0.13, 0 }, r = { 0, 0, 0 } }
	local function trem(t, z)
		return K(t, "Quad", { Body = { r = { 0, 0, z } } })
	end
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest(), LegL = rest(), LegR = rest() }),
		trem(0.06, 5), trem(0.10, -5), trem(0.14, 5), trem(0.18, -4),
		-- the head pops up and off
		K(0.22, "Quad", { Body = rest(), Head = { p = { 0, 0.1, -0.05 }, r = { -25, 0, 15 } } }),
		-- the knees buckle, the arms droop
		K(0.30, "Quad", {
			Body = { p = { 0, -0.05, 0.02 } }, Head = { p = { 0, 0.04, -0.1 }, r = { -45, 0, 15 } }, LegL = { r = { 0, 0, -25 } }, LegR = { r = { 0, 0, 25 } },
			FistL = { r = { 0, 0, -20 } }, FistR = { r = { 0, 0, 20 } },
		}),
		-- the pile
		K(0.42, "Quad", {
			Body = fall, Head = { p = { 0, -0.018, -0.3 }, r = { -80, 0, 15 } },
			LegL = { p = { -0.06, -0.108, 0 }, r = { 0, 0, -80 } }, LegR = { p = { 0.06, -0.108, 0 }, r = { 0, 0, 80 } },
			FistL = { p = { -0.03, -0.279, 0 }, r = { 0, 0, -55 } }, FistR = { p = { 0.03, -0.279, 0 }, r = { 0, 0, 55 } },
		}),
		-- one glove waves
		K(0.5, "Quad", { FistR = { p = { 0.04, -0.05, 0 }, r = { 0, 0, 150 } } }),
		K(0.58, "Sine", { FistR = { p = { 0.04, -0.05, 0 }, r = { 0, 0, 125 } } }),
		K(0.66, "Sine", { FistR = { p = { 0.04, -0.05, 0 }, r = { 0, 0, 150 } } }),
		K(0.74, "Sine", { FistR = { p = { 0.04, -0.05, 0 }, r = { 0, 0, 125 } } }),
		K(0.80, "Sine", { FistR = { p = { 0.04, -0.05, 0 }, r = { 0, 0, 150 } } }),
	}
	pair.defeat = { length = 0.8, final = "hold", suppressBase = true, flashAt = 0.3, keys = Lib.sorted(keys) }
end
return pair
