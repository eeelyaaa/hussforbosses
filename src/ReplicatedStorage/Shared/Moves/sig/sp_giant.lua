--!nonstrict
-- Moves/sig/sp_giant: the giant (M7 part one; m7-spec 1.6 / 1.7; look A "Grumble Hill", requirements/m7-giant-look.md, PROVISIONAL).
-- animator-vfx M7 W1 (anim-m7w1). Body type 1 (biped), groups Body (the three steps, the legs and the face), FistL / FistR (arm and slate fist,
-- pivot at the shoulder, the arm HANGS from it: rest = hanging, +x swings it forward and up, 180 = straight up), Sig (the tree on top, pivot at
-- its trunk's foot). No Head (the face is on the Body); a move keys only these four. Every pose is fractions of H (the room giant: H 28).
-- Big and slow on purpose: a phone player has to read every blow. The fight's timing is the server's (the hard band's wind-up, 1.0 s): the
-- derived `windup` (Moves/init) reaches the raised pose two thirds in and shakes for the last third, so the readable part is the raised pose
-- itself: both fists straight up over the hill, the body stretched tall and leaning back, the tree bent back.
--   guard      1.6 s: fists forward at GA (25), a slow breath (0.012 H up, 1.02 tall), the tree nods.
--   attack     0.45 s, THE TWO-FIST GROUND SLAM (spec 1.7): raised by 0.10 (both fists at 175, body leaning back 10, stretched), held to 0.15
--              (= the wind-up's end), slammed down QuadIn: impact 0.21 (fists at 55 and 1.15 big, body pitched 14 forward and squashed), held to
--              0.30, back to guard (Back) by 0.45. The tree whips forward 0.03 after the impact. strike = FistR (BossFx's impact spot);
--              Controllers/Giant puts the ground ring between the two fists.
--   lastHeart  1.0 s: the same slam with a 0.2 s wind-up (impact 0.26), then the gloat (two chest pounds) from 0.65.
--   hitGood / hitPerfect / hitBig / staggered / gloat: the biped's reactions at about two thirds the amplitude (a hill does not flinch much).
--   defeat     0.8 s, final hold: wobbles, lurches forward, TOPPLES BACKWARD (82 degrees, QuadIn, onto its back) at 0.55 (impactAt: the cube
--              scatter), one bounce, lies there. Ends lying: `getUp` starts on exactly that pose.
--   getUp      2.6 s: pushes up with both fists (0.5), sits (1.0), stands (1.3), dizzy sway to 2.4, rest at 2.6 (the stars: Controllers/Giant).
--   arrive     2.5 s (spec ARRIVE_S): starts 0.95 H BEHIND and 0.5 H up, leaning over the wall, hauls itself over hand over hand, tops out at 1.15,
--              DROPS (QuadIn) and lands at 1.6 (impactAt: the shockwave), fists slam the ground, settles by 2.05, the tree stops by 2.5.
--   leave      2.5 s, final hold (spec giantLeave): a big yawn (stretched tall, fists up) to 1.2, crouch 1.5, leaps up and back 1.9, falls away
--              behind (out over the far wall) by 2.5. Controllers/Giant fades it from 1.9; the server removes the roamer.
--   walk       1.0 s cycle (BossMoves stretches it to 2.0 s at 3 studs/s, Settings.T_MAX): a heavy rock side to side (roll 6), a squash on each
--              contact, fists swinging 18, the tree swaying behind the body.
--   idle / halfIdle 6 s: breathing, a slow look left (body yaw 10), a knuckle drum of the right fist, the tree sways. halfIdle (on a plot
--              spot) at 60 percent.   cheer 0.5 s (a placed giant on a collect): a little hop, both fists up.
-- Cost: walk 17 keys x 4 groups, idle 13 keys; nothing per frame beyond BossMoves' own sampling.
local Lib = require(script.Parent.Parent._lib)
local K, rest, sorted = Lib.K, Lib.rest, Lib.sorted

local GA = 25 -- the guard's arm angle (fists forward); fight overlays are written as deviations from it (an absolute angle A is A - GA)
local LIE = 0.26 -- lying on its back: the rear (0.25 H behind the feet) x sin 82, + 0.01
local FALL = 82

local function arm(abs, p, s)
	return { r = { abs - GA, 0, 0 }, p = p, s = s }
end
local function absArm(a, p, s)
	return { r = { a, 0, 0 }, p = p, s = s }
end
local function both(t, ease, a, extra)
	local pose = { FistL = a, FistR = a }
	if extra then
		for g, v in pairs(extra) do
			pose[g] = v
		end
	end
	return K(t, ease, pose)
end

-- guard ------------------------------------------------------------------------------------------------------------------
local guard = {
	length = 1.6, loop = true, blendIn = 0.2,
	keys = {
		K(0, "Sine", { Body = rest(), FistL = absArm(GA), FistR = absArm(GA), Sig = rest() }),
		K(0.8, "Sine", { Body = { p = { 0, 0.012, 0 }, s = { 1, 1.02, 1 } }, FistL = absArm(GA + 6), FistR = absArm(GA + 6), Sig = { r = { 3, 0, 0 } } }),
		K(1.6, "Sine", { Body = rest(), FistL = absArm(GA), FistR = absArm(GA), Sig = rest() }),
	},
}

-- the slam ---------------------------------------------------------------------------------------------------------------
-- windup: 0.15 or 0.2 (the raised pose is reached 0.05 before and held); impact at windup + 0.06; endT back at guard.
local function slam(windup, endT)
	local ti, th = windup + 0.06, windup + 0.15
	local raised = arm(175, { 0, 0.04, 0.03 })
	local down = arm(55, { 0, -0.02, 0 }, 1.15)
	local keys = {
		K(0, "Quad", { Body = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
		-- wind-up: stretched tall, leaning back, the tree bent back
		K(windup - 0.05, "Quad", { Body = { p = { 0, 0.02, 0.04 }, r = { 10, 0, 0 }, s = { 0.96, 1.06, 0.96 } }, FistL = raised, FistR = raised, Sig = { r = { 14, 0, 0 } } }),
		K(windup, "Quad", { Body = { p = { 0, 0.02, 0.04 }, r = { 10, 0, 0 }, s = { 0.96, 1.06, 0.96 } }, FistL = raised, FistR = raised, Sig = { r = { 14, 0, 0 } } }),
		-- the slam: accelerating into the ground
		K(ti, "QuadIn", { Body = { p = { 0, -0.03, -0.08 }, r = { -14, 0, 0 }, s = { 1.1, 0.9, 1.1 } }, FistL = down, FistR = down }),
		K(ti + 0.03, "Quad", { Sig = { r = { -24, 0, 0 } } }), -- the tree whips forward just after the fists land
		K(th, "Quad", { Body = { p = { 0, -0.03, -0.08 }, r = { -14, 0, 0 }, s = { 1.1, 0.9, 1.1 } }, FistL = down, FistR = down, Sig = { r = { 8, 0, 0 } } }),
		K(endT, "Back", { Body = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
	}
	return keys, ti
end

local attackKeys, attackImpact = slam(0.15, 0.45)
local attack = { length = 0.45, impactAt = attackImpact, strike = "FistR", slam = true, keys = sorted(attackKeys) }

-- the gloat: two chest pounds (fists up to 110 and down), a small hop each, the tree shaking
local function gloatKeys(t0)
	local up = arm(110)
	local hop = { p = { 0, 0.015, 0 } }
	return {
		both(t0, "Quad", rest(), { Body = rest(), Sig = rest() }),
		both(t0 + 0.06, "Quad", up, { Body = hop, Sig = { r = { 0, 0, 10 } } }),
		both(t0 + 0.13, "Quad", rest(), { Body = rest(), Sig = { r = { 0, 0, -8 } } }),
		both(t0 + 0.2, "Quad", up, { Body = hop, Sig = { r = { 0, 0, 8 } } }),
		both(t0 + 0.27, "Quad", rest(), { Body = rest(), Sig = { r = { 0, 0, -5 } } }),
		both(t0 + 0.35, "Back", rest(), { Body = rest(), Sig = rest() }),
	}
end

local lastKeys, lastImpact = slam(0.2, 0.65)
for _, k in ipairs(gloatKeys(0.65)) do
	table.insert(lastKeys, k)
end
local lastHeart = { length = 1.0, impactAt = lastImpact, strike = "FistR", slam = true, keys = sorted(Lib.mergeSameTime(lastKeys)) }

-- reactions --------------------------------------------------------------------------------------------------------------
local function bodyRest()
	return { Body = rest(), Sig = rest() }
end
local hitGood = {
	length = 0.15, flashAt = 0, impactAt = 0,
	keys = sorted({
		K(0, "Quad", bodyRest()),
		K(0.05, "Quad", { Body = { r = { 4, 0, 0 }, s = { 1.05, 0.95, 1.05 } }, Sig = { r = { 6, 0, 0 } } }),
		K(0.15, "Back", bodyRest()),
	}),
}
local hitPerfect = {
	length = 0.2, flashAt = 0, impactAt = 0,
	keys = sorted({
		K(0, "Quad", bodyRest()),
		K(0.05, "Quad", { Body = { p = { 0, 0, 0.04 }, r = { 7, 0, 0 }, s = { 1.08, 0.92, 1.08 } }, Sig = { r = { 10, 0, 0 } } }),
		K(0.2, "Back", bodyRest()),
	}),
}
local LIFT = 0.25 * math.sin(math.rad(12.5)) -- hitBig's 10 degree tilt x perfectScale 1.25 must not sink the rear (0.25 H behind the feet)
local hitBig = {
	length = 0.3, flashAt = 0, impactAt = 0, perfectScale = 1.25,
	keys = sorted({
		K(0, "Quad", { Body = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
		K(0.06, "Quad", {
			Body = { p = { 0, LIFT, 0.08 }, r = { 10, 0, 0 }, s = { 1.08, 0.92, 1.08 } },
			FistL = { p = { 0, -0.06, 0 } }, FistR = { p = { 0, -0.06, 0 } }, Sig = { r = { 16, 0, 0 } },
		}),
		K(0.15, "Quad", { Body = { p = { 0, 0, 0.08 }, r = { -4, 0, 0 }, s = 1 }, Sig = { r = { -6, 0, 0 } } }),
		K(0.16, "Quad", { FistL = { p = { 0, -0.06, 0 } }, FistR = { p = { 0, -0.06, 0 } } }),
		K(0.3, "Back", { Body = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
	}),
}
local staggered = Lib.stagger(hitBig)
local gloat = { length = 0.35, keys = sorted(gloatKeys(0)) }

-- defeat: wobble, lurch, topple backward, bounce, lie (final hold) ----------------------------------------------------------
local LYING = { Body = { p = { 0, LIE, 0.02 }, r = { FALL, 0, 0 } }, FistL = absArm(30), FistR = absArm(30), Sig = { r = { 10, 0, 0 } } }
local defeat = {
	length = 0.8, final = "hold", suppressBase = true, flashAt = 0.45, impactAt = 0.55,
	keys = sorted({
		K(0, "Quad", { Body = rest(), FistL = absArm(GA), FistR = absArm(GA), Sig = rest() }),
		K(0.08, "Quad", { Body = { r = { 0, 0, 8 } }, Sig = { r = { 0, 0, -12 } } }),
		K(0.16, "Quad", { Body = { r = { 0, 0, -8 } }, Sig = { r = { 0, 0, 12 } } }),
		K(0.24, "Quad", { Body = { r = { 0, 0, 6 } }, Sig = { r = { 0, 0, -8 } } }),
		K(0.32, "Quad", { Body = { r = { -6, 0, 0 } }, FistL = absArm(0, { 0, -0.03, 0 }), FistR = absArm(0, { 0, -0.03, 0 }), Sig = rest() }),
		K(0.55, "QuadIn", { Body = { p = { 0, LIE, 0.02 }, r = { FALL, 0, 0 } }, FistL = absArm(40), FistR = absArm(40), Sig = { r = { 30, 0, 0 } } }),
		K(0.65, "Quad", { Body = { p = { 0, LIE + 0.03, 0.02 }, r = { FALL - 4, 0, 0 } }, Sig = { r = { 0, 0, 0 } } }),
		K(0.8, "Quad", LYING),
	}),
}

-- getUp: from the defeat's last pose to rest, dizzy in the middle ------------------------------------------------------------
local getUp
do
	local keys = {
		K(0, "Linear", LYING),
		K(0.5, "Quad", { Body = { p = { 0, LIE, 0.02 }, r = { 70, 0, 0 } }, FistL = absArm(-40), FistR = absArm(-40), Sig = { r = { 14, 0, 0 } } }),
		K(1.0, "Quad", { Body = { p = { 0, 0.06, 0 }, r = { 20, 0, 0 } }, FistL = absArm(-20), FistR = absArm(-20), Sig = { r = { -10, 0, 0 } } }),
		K(1.3, "Back", { Body = { r = { -4, 0, 0 }, s = { 1.05, 0.95, 1.05 } }, FistL = rest(), FistR = rest(), Sig = { r = { 6, 0, 0 } } }),
	}
	-- dizzy: the body sways and turns a little each way, the tree the other way
	local t, sgn = 1.3, 1
	while t + 0.28 <= 2.4 + 1e-6 do
		t += 0.28
		table.insert(keys, K(t, "Sine", { Body = { r = { 0, 6 * sgn, 5 * sgn } }, Sig = { r = { 0, 0, -10 * sgn } } }))
		sgn = -sgn
	end
	table.insert(keys, K(2.6, "Quad", { Body = rest(), FistL = rest(), FistR = rest(), Sig = rest() }))
	getUp = { length = 2.6, suppressBase = true, dizzyFrom = 1.0, keys = sorted(keys) }
end

-- arrive: over the far wall and down (2.5 s, spec ARRIVE_S) ------------------------------------------------------------------
local arrive = {
	length = 2.5, suppressBase = true, impactAt = 1.6, landAt = 1.6,
	keys = sorted({
		K(0, "Linear", { Body = { p = { 0, 0.5, 0.95 }, r = { -30, 0, 0 } }, FistL = absArm(150), FistR = absArm(150), Sig = { r = { -10, 0, 0 } } }),
		K(0.45, "Sine", { Body = { p = { 0, 0.62, 0.8 }, r = { -38, 0, 0 } }, FistL = absArm(110, { 0, -0.04, 0 }), FistR = absArm(150) }),
		K(0.8, "Sine", { Body = { p = { 0, 0.7, 0.6 }, r = { -20, 0, 0 } }, FistL = absArm(160), FistR = absArm(110, { 0, -0.04, 0 }), Sig = { r = { 8, 0, 0 } } }),
		K(1.15, "Quad", { Body = { p = { 0, 0.85, 0.25 }, r = { -8, 0, 0 }, s = { 0.95, 1.08, 0.95 } }, FistL = absArm(170), FistR = absArm(170), Sig = { r = { -15, 0, 0 } } }),
		K(1.6, "QuadIn", { Body = { p = { 0, 0, 0 }, r = { -6, 0, 0 }, s = { 1.13, 0.86, 1.13 } }, FistL = absArm(40, nil, 1.15), FistR = absArm(40, nil, 1.15), Sig = { r = { -28, 0, 0 } } }),
		K(1.8, "Quad", { Body = { r = { 2, 0, 0 }, s = { 0.97, 1.04, 0.97 } }, FistL = absArm(25, nil, 1), FistR = absArm(25, nil, 1), Sig = { r = { 14, 0, 0 } } }),
		K(2.05, "Back", { Body = rest(), FistL = rest(), FistR = rest(), Sig = { r = { -6, 0, 0 } } }),
		K(2.5, "Sine", { Body = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
	}),
}

-- leave: yawn, crouch, leap away over the wall behind (final hold until the roamer is removed) --------------------------------
local leave = {
	length = 2.5, suppressBase = true, final = "hold", leapAt = 1.9,
	keys = sorted({
		K(0, "Quad", { Body = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
		K(0.7, "Sine", { Body = { r = { 8, 0, 0 }, s = { 0.94, 1.1, 0.94 } }, FistL = absArm(165), FistR = absArm(165), Sig = { r = { 10, 0, 0 } } }),
		K(1.2, "Sine", { Body = { r = { 6, 0, 0 }, s = { 0.97, 1.05, 0.97 } }, FistL = absArm(160), FistR = absArm(160), Sig = { r = { 6, 0, 0 } } }),
		K(1.5, "Quad", { Body = { p = { 0, -0.03, 0 }, r = { -6, 0, 0 }, s = { 1.12, 0.88, 1.12 } }, FistL = absArm(-30), FistR = absArm(-30), Sig = { r = { -6, 0, 0 } } }),
		K(1.9, "Quad", { Body = { p = { 0, 0.9, 0.5 }, r = { -10, 0, 0 }, s = { 0.93, 1.1, 0.93 } }, FistL = absArm(170), FistR = absArm(170), Sig = { r = { -20, 0, 0 } } }),
		K(2.5, "QuadIn", { Body = { p = { 0, 0.6, 1.3 }, r = { -30, 0, 0 }, s = 1 }, FistL = absArm(150), FistR = absArm(150), Sig = { r = { -10, 0, 0 } } }),
	}),
}

-- walk -----------------------------------------------------------------------------------------------------------------------
local walk = {
	length = 1.0, loop = true, blendIn = 0.3,
	keys = Lib.cycle(16, function(ph)
		local sn, cs, bob = Lib.sin(ph, 1), Lib.cos(ph, 1), Lib.bob2(ph)
		local c = 1 - bob -- 1 at a contact
		return {
			Body = { p = { 0, 0.018 * bob, 0 }, r = { -4, 4 * sn, 6 * sn }, s = { 1 + 0.02 * c, 1 - 0.03 * c, 1 + 0.02 * c } },
			FistL = { r = { 18 * cs, 0, 0 }, p = { 0, 0.008 * bob, 0 } },
			FistR = { r = { -18 * cs, 0, 0 }, p = { 0, 0.008 * bob, 0 } },
			Sig = { r = { 3, 0, -8 * Lib.sin(ph, 1, 0.15) } },
		}
	end),
}

-- idle and the plot's half idle --------------------------------------------------------------------------------------------
local function idle(a)
	local keys = {
		K(0, "Sine", { Body = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
		K(1.5, "Sine", { Body = { p = { 0, 0.005 * a, 0 }, s = { 1, 1 + 0.025 * a, 1 } }, Sig = { r = { 0, 0, 4 * a } } }),
		K(2.0, "Quad", { FistR = { r = { 12 * a, 0, 0 } } }),
		K(2.3, "Quad", { FistR = rest() }),
		K(2.5, "Quad", { FistR = { r = { 12 * a, 0, 0 } } }),
		K(2.8, "Quad", { FistR = rest() }),
		K(3.0, "Sine", { Body = rest(), Sig = { r = { 0, 0, -3 * a } } }),
		K(3.6, "Quad", { Body = { r = { 0, 10 * a, 0 } } }),
		K(4.4, "Sine", { Body = { r = { 0, 10 * a, 0 }, s = { 1, 1 + 0.02 * a, 1 } } }),
		K(5.2, "Quad", { Body = rest() }),
		K(6.0, "Sine", { Body = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
	}
	return { length = 6.0, loop = true, keys = sorted(keys) }
end

local cheer = {
	length = 0.5,
	keys = sorted({
		K(0, "Quad", { Body = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
		K(0.08, "Quad", { FistL = absArm(120), FistR = absArm(120) }),
		K(0.17, "Quad", { Body = { p = { 0, 0.04, 0 }, s = { 0.97, 1.04, 0.97 } }, Sig = { r = { 0, 0, 8 } } }),
		K(0.33, "QuadIn", { Body = { p = { 0, 0, 0 }, s = { 1.05, 0.94, 1.05 } }, Sig = { r = { 0, 0, -6 } } }),
		K(0.4, "Quad", { FistL = absArm(120), FistR = absArm(120) }),
		K(0.5, "Back", { Body = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
	}),
}

return {
	guard = guard, attack = attack, lastHeart = lastHeart, hitGood = hitGood, hitPerfect = hitPerfect, hitBig = hitBig, staggered = staggered,
	gloat = gloat, defeat = defeat, getUp = getUp, arrive = arrive, leave = leave, walk = walk, idle = idle(1), halfIdle = idle(0.6),
	cheer = cheer, pad4 = cheer,
	GA = GA, LIE = LIE, -- for checks/GiantFeel
}
