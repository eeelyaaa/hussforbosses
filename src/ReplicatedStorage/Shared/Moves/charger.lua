--!nonstrict
-- Moves/charger: body type 4, the charger quadruped (M6-MO-1; m6-creatures-a.md s3 and s10: Headbutt Ram is the type's reference, Sun Sphinx shares
-- it). Groups: Body (the barrel; pivot at the feet), FistL / FistR = the FRONT legs (pivot at the shoulder; hoof-fists), LegL / LegR = the HIND legs
-- (pivot at the hip), Head (the striking part, with the horns), optional Sig (the sphinx's sun disc).
-- Style guide section 5, the brief's charger: guard = head down 15, a front hoof paws; attack = a step back, then a rush that lands the head;
-- the second beat is a front-hoof punch. A leg turns about its pivot: +x swings a hanging leg forward (and so lifts the hoof): a hoof never goes
-- below the pad on any move here (legs are only turned, never dropped), the body is lifted where it tilts (geo.back, geo.hind).
-- Sig (the sphinx's sun disc) is DETACHED: keyed in the Body's frame, it ticks 45 degrees a step and lags the nod by never following it.
-- Geo row needs: FistL/FistR/LegL/LegR/Head (+ Sig), lie (a roll onto its side: the half width), back, hind (the hind hip's z, fraction of H).
-- Walk: the diagonal pairs (FistL with LegR, FistR with LegL), two bobs a cycle, the head nods against the bob lagging a tenth of a cycle; the leg
-- angles come from the leg lengths so no planted hoof skates (swingDeg; Moves/Settings STRIDE_H[4]).
local Lib = require(script.Parent._lib)
local rest, K, sorted, merge = Lib.rest, Lib.K, Lib.sorted, Lib.merge
local C = {}

C.GUARD_HEAD = -15 -- the guard holds the head this far down (+x tips the face up, so down is negative)

local function head(r, p)
	return { r = { r, 0, 0 }, p = p }
end
local function leg(r)
	return { r = { r, 0, 0 } }
end

-- The swing of a leg of length `len` (fractions of H) for a body dip of DIP: the planted foot stays on the pad when the body dips len (1 - cos A) (the compass walk,
-- as legged.lua).
C.DIP = 0.03
local function swingDeg(len)
	return math.clamp(math.deg(math.acos(math.max(0, 1 - C.DIP / math.max(len, 0.1)))), 10, 40)
end

-- The wind-up and strike of the head-butt. windup 0.15 (0.2 for lastHeart), endT: back at guard. Everything is the deviation from the guard.
function C.strike(geo, windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tBop = ti + 0.12
	local keys = {
		-- the body: half a step back (0.1 H) and a crouch, then the rush of one step (0.2 H) landing on the impact frame
		K(0, "Quad", { Body = rest(), Head = rest() }),
		K(windup - 0.05, "Quad", { Body = { p = { 0, -0.02, 0.1 }, s = { 1.06, 0.94, 1.06 } }, Head = head(-10) }),
		K(windup, "Quad", { Body = { p = { 0, -0.02, 0.1 }, s = { 1.06, 0.94, 1.06 } }, Head = head(-10) }),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.02, -0.05 }, s = { 0.98, 1.03, 0.98 } } }),
		K(ti, "Back", { Body = { p = { 0, 0, -0.2 }, s = { 1.06, 0.94, 1.06 } } }),
		K(ti, "Quad", { Head = head(-30, { 0, -0.02, -0.15 }) }),
		K(th, "Quad", { Body = { p = { 0, 0, -0.2 }, s = { 1.06, 0.94, 1.06 } }, Head = head(-30, { 0, -0.02, -0.15 }) }),
		K(endT, "Back", { Body = rest(), Head = rest() }),
	}
	-- the right front hoof paws twice as the wind-up builds (turned about the shoulder: the hoof lifts, never sinks)
	table.insert(keys, K(0, "Quad", { FistR = rest() }))
	for _, t in ipairs({ 0.03, 0.09 }) do
		table.insert(keys, K(t, "Quad", { FistR = leg(30) }))
		table.insert(keys, K(t + 0.03, "Quad", { FistR = rest() }))
	end
	table.insert(keys, K(windup, "Quad", { FistR = rest() }))
	-- the second beat: the front hoof stomp-punches out and pops
	table.insert(keys, K(tBop - 0.06, "Quad", { FistR = rest() }))
	-- scaled wide, never tall: a taller leg would put the hoof through the pad
	table.insert(keys, K(tBop, "Quad", { FistR = { r = { 48, 0, 0 }, p = { 0, 0, -0.04 }, s = { 1.2, 1, 1.2 } } }))
	table.insert(keys, K(endT, "Back", { FistR = rest() }))
	-- the hind legs push off through the rush
	table.insert(keys, K(0, "Quad", { LegL = rest(), LegR = rest() }))
	table.insert(keys, K(windup, "Quad", { LegL = leg(-12), LegR = leg(-12) }))
	table.insert(keys, K(ti, "Quad", { LegL = leg(16), LegR = leg(16) }))
	table.insert(keys, K(endT, "Back", { LegL = rest(), LegR = rest() }))
	return sorted(keys), tBop
end

-- Rears up: the body tips back about its hind hooves (so they stay on the pad: the lift and the slide are the hooves' own arc), both front hooves up.
local function rearPose(geo, deg)
	local hz = geo.hind or 0.3
	local a = math.rad(deg)
	return { p = { 0, hz * math.sin(a), hz * (1 - math.cos(a)) }, r = { deg, 0, 0 } }
end

local function gloatKeys(geo, t0)
	local up = rearPose(geo, 24)
	local hoof = leg(75)
	local function k(t, ease, body, h)
		return K(t, ease, merge({ Body = body, FistL = h, FistR = h, Head = head(14) }, {}))
	end
	-- rears and the hooves paw the air twice
	return {
		k(t0, "Quad", rest(), rest()),
		k(t0 + 0.05, "Quad", up, hoof),
		k(t0 + 0.11, "Quad", rearPose(geo, 18), leg(55)),
		k(t0 + 0.17, "Quad", up, hoof),
		k(t0 + 0.23, "Quad", rearPose(geo, 18), leg(55)),
		k(t0 + 0.35, "Back", rest(), rest()),
	}
end
C.gloatKeys = gloatKeys

function C.build(geo)
	local S = {}
	local lie = geo.lie or 0.4
	local lift = ((geo and geo.back) or 0.4) * math.sin(math.rad(12)) -- the 12 degree tilt of the big hit must not sink the rear
	-- M6-CR-S3: a Sig with a `trail` (Coal Boar's mane, riding Body) is a trailing part, not the sphinx's ticking disc
	local trail = (geo.Sig ~= nil and geo.trail) or nil
	local hasSig = geo.Sig ~= nil and trail == nil
	local Af = swingDeg((geo.FistL and geo.FistL[2]) or 0.5)
	local Ah = swingDeg((geo.LegL and geo.LegL[2]) or 0.4)

	-- Guard: head down 15, the right front hoof paws once a ring (0.03 H of a tap), a 0.02 H hop at each ring (1.0 s).
	S.guard = {
		length = 1.0, loop = true, blendIn = 0.12,
		keys = {
			K(0, "Sine", { Body = rest(), Head = head(C.GUARD_HEAD), FistR = rest() }),
			K(0.15, "Quad", { FistR = leg(28) }),
			K(0.3, "Quad", { FistR = rest() }),
			K(0.5, "Sine", { Body = { p = { 0, 0.02, 0 } }, Head = head(C.GUARD_HEAD, { 0, -0.01, 0 }) }),
			K(1.0, "Sine", { Body = rest(), Head = head(C.GUARD_HEAD), FistR = rest() }),
		},
	}

	-- Idle (6.0 s, five 1.2 s bobs of 0.03 H): the head dips to graze for a while, the front hoof paws twice at 1.5 and 4.5. The sphinx's disc
	-- ticks 45 degrees every 0.75 s, a full turn per loop (its head does not graze, so the disc's turn never mixes with a head turn).
	local function loop(amp, length, paws, graze, disc)
		local keys = {}
		for c = 0, math.floor(length / 1.2 + 0.5) - 1 do
			local t = c * 1.2
			local gr = function(tt)
				return (graze and tt >= 2.9 and tt <= 3.7) and -28 or 0
			end
			table.insert(keys, K(t + 0.6, "Sine", { Body = { p = { 0, amp, 0 } }, Head = { p = { 0, -amp * 0.5, 0 }, r = { gr(t + 0.6), 0, 0 } } }))
			table.insert(keys, K(t + 1.2, "Sine", { Body = rest(), Head = { p = { 0, 0, 0 }, r = { gr(t + 1.2), 0, 0 } } }))
		end
		for _, t in ipairs(paws) do
			table.insert(keys, K(t - 0.1, "Quad", { FistR = rest() }))
			table.insert(keys, K(t, "Quad", { FistR = leg(28) }))
			table.insert(keys, K(t + 0.15, "Quad", { FistR = rest() }))
			table.insert(keys, K(t + 0.3, "Quad", { FistR = leg(28) }))
			table.insert(keys, K(t + 0.45, "Quad", { FistR = rest() }))
		end
		if disc then
			for i = 1, 8 do
				local t = i * length / 8
				table.insert(keys, K(t - 0.12, "Quad", { Sig = { r = { 0, 0, 45 * (i - 1) } } }))
				table.insert(keys, K(t, "Quad", { Sig = { r = { 0, 0, 45 * i } } }))
			end
		end
		return { length = length, loop = true, keys = sorted(keys) }
	end
	S.idle = loop(0.03, 6.0, { 1.5, 4.5 }, not hasSig, hasSig)
	S.halfIdle = loop(0.015, 6.0, { 3.0 }, false, hasSig)
	S.carryRock = Lib.carryRock()

	local function allRest()
		return { Body = rest(), Head = rest() }
	end
	S.hitGood = {
		length = 0.15, flashAt = 0, impactAt = 0,
		keys = sorted({
			K(0, "Quad", allRest()),
			K(0.05, "Quad", { Body = { s = { 1.1, 0.9, 1.1 } }, Head = head(15) }),
			K(0.15, "Back", allRest()),
		}),
	}
	S.hitPerfect = {
		length = 0.2, flashAt = 0, impactAt = 0,
		keys = sorted({
			K(0, "Quad", allRest()),
			K(0.05, "Quad", { Body = { p = { 0, 0, 0.1 }, s = { 1.15, 0.85, 1.15 } }, Head = head(30) }),
			K(0.2, "Back", allRest()),
		}),
	}
	-- hitBig: knocked back and tilted, the front hooves flung up (turned, never dropped)
	S.hitBig = {
		length = 0.3, flashAt = 0, impactAt = 0, perfectScale = 1.25,
		keys = sorted({
			K(0, "Quad", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest() }),
			K(0.06, "Quad", {
				Body = { p = { 0, lift, 0.2 }, r = { 12, 0, 0 }, s = { 1.1, 0.9, 1.1 } },
				FistL = leg(35), FistR = leg(35), Head = head(20),
			}),
			K(0.15, "Quad", { Body = { p = { 0, 0, 0.2 }, r = { -6, 0, 0 }, s = 1 }, Head = rest() }),
			K(0.16, "Quad", { FistL = leg(35), FistR = leg(35) }),
			K(0.3, "Back", { Body = rest(), FistL = rest(), FistR = rest() }),
		}),
	}
	S.staggered = Lib.stagger(S.hitBig)
	S.gloat = { length = 0.35, keys = gloatKeys(geo, 0) }

	-- Attack template (the ram's signature is this): the head-butt then the hoof punch. Impact 0.21 s, the second beat 0.33 s.
	do
		local k = C.strike(geo, 0.15, 0.45)
		S.attack = { length = 0.45, impactAt = 0.21, impact2At = 0.33, strike = "Head", keys = k }
	end
	do
		local k = C.strike(geo, 0.2, 0.65)
		for _, key in ipairs(gloatKeys(geo, 0.65)) do
			table.insert(k, key)
		end
		S.lastHeart = { length = 1.0, impactAt = 0.26, impact2At = 0.38, strike = "Head", keys = sorted(Lib.mergeSameTime(k)) } -- M6-G1: the gloat starts where the strike ends
	end

	-- Walk (the scorpion's recipe, M6-CA1 s0.5, on four legs): diagonal pairs (FistL with LegR, FistR with LegL), the body dipping with the legs (the compass walk:
	-- the planted hooves stay on the pad), the body yawing 4, the head nodding 4 against the bob lagging a tenth of a cycle, a swinging hoof lifting 0.025 H, the
	-- disc (if any) swaying 3 and lagging 0.12.
	local Lf = (geo.FistL and geo.FistL[2]) or 0.5
	S.walk = {
		length = 1.0, loop = true, blendIn = 0.2,
		keys = Lib.cycle(12, function(ph)
			local sn, cs = Lib.sin(ph, 1), Lib.cos(ph, 1)
			local dip = -Lf * (1 - math.cos(math.rad(Af * sn)))
			local up = { 0.025 * math.max(0, cs), 0.025 * math.max(0, -cs) } -- the swinging hoof of each diagonal pair
			local pose = {
				Body = { p = { 0, dip, 0 }, r = { 0, 4 * sn, 0 } },
				Head = { r = { -10 - 4 * Lib.lagBob(ph, 0.1), 0, 0 }, p = { 0, -0.01 * Lib.lagBob(ph, 0.1), 0 } },
				FistL = { r = { Af * sn, 0, 0 }, p = { 0, up[1], 0 } }, LegR = { r = { Ah * sn, 0, 0 }, p = { 0, up[1], 0 } },
				FistR = { r = { -Af * sn, 0, 0 }, p = { 0, up[2], 0 } }, LegL = { r = { -Ah * sn, 0, 0 }, p = { 0, up[2], 0 } },
			}
			-- M6-MO-FIX-1 (TEAM CALL, no clipping into the floor): the lowest CORNER of each hoof box stays on the pad (Lib.plantFeet), not its centre
			local f = geo.feet
			if f and f.FistL and f.FistR and f.LegL and f.LegR then
				Lib.plantFeet(geo, pose, { "FistL", "FistR", "LegL", "LegR" }, { FistL = up[1], LegR = up[1], FistR = up[2], LegL = up[2] })
			end
			if hasSig then
				pose.Sig = { r = { 0, 0, 3 * Lib.sin(ph, 1, 0.12) } }
			elseif trail then -- the mane pitches against the body's two bobs a cycle and lags them
				local r = { 0, 0, 0 }
				r[trail.axis] = trail.amp * Lib.sin(ph, 2, trail.lag)
				pose.Sig = { r = r }
			end
			return pose
		end),
	}

	-- Pad extras (overlays on the half idle, each ending in rest).
	S.pad1 = { length = 2.4, keys = sorted(Lib.lookKeys({ "Head" })) }
	do -- paws the ground: left, right, left, right, each with a 0.02 H lean; the beats are the hoof landings
		local keys = { K(0, "Quad", { FistL = rest(), FistR = rest(), Head = rest() }) }
		local t = 0.2
		local beats = {}
		for i = 1, 4 do
			local f = (i % 2 == 1) and "FistL" or "FistR"
			table.insert(keys, K(t, "Quad", { [f] = leg(32), Head = head(-8) }))
			table.insert(keys, K(t + 0.2, "QuadIn", { [f] = rest() }))
			table.insert(beats, t + 0.2)
			t = t + 0.4
		end
		table.insert(keys, K(2.0, "Back", { FistL = rest(), FistR = rest(), Head = rest() }))
		S.pad2 = { length = 2.0, beatsAt = beats, keys = sorted(keys) }
	end
	S.pad3 = {
		length = 1.4,
		keys = sorted({
			K(0, "Quad", { Body = rest() }),
			K(0.2, "Quad", { Body = { p = { 0, -0.02, 0 }, s = { 1.06, 0.9, 1.06 } } }),
			K(0.45, "Quad", { Body = { p = { 0, 0.12, 0 } }, FistL = leg(40), FistR = leg(40) }),
			K(0.7, "QuadIn", { Body = { s = { 1.08, 0.9, 1.08 } }, FistL = rest(), FistR = rest() }),
			K(1.0, "Back", { Body = rest() }),
			K(1.4, "Quad", { Body = rest() }),
		}),
	}
	S.pad4 = { -- tosses the head: up 25, down 20, up again, settles
		length = 2.0,
		keys = sorted({
			K(0, "Quad", { Head = rest() }),
			K(0.3, "Quad", { Head = head(25) }),
			K(0.6, "Quad", { Head = head(-20) }),
			K(1.0, "Quad", { Head = head(25) }),
			K(1.3, "Quad", { Head = head(-20) }),
			K(2.0, "Back", { Head = rest() }),
		}),
	}
	S.notice = { length = 1.7, keys = sorted(Lib.noticeKeys({ "Head" })) }
	S.cheer = S.gloat
	do
		local keys = Lib.roarKeys()
		for _, f in ipairs({ "FistL", "FistR" }) do
			table.insert(keys, K(0, "Quad", { [f] = rest() }))
			table.insert(keys, K(0.1, "Quad", { [f] = leg(40) }))
			table.insert(keys, K(0.45, "Quad", { [f] = leg(40) }))
			table.insert(keys, K(0.5, "Back", { [f] = rest() }))
		end
		S.enrageRoar = { length = 0.5, keys = sorted(keys) }
	end

	-- Defeat, 0.8 s: wobbles 10 degrees each way twice, the front legs go slack, then it topples onto its SIDE (a long body does not lie on its back:
	-- the rear would be a body length under the pad), lifted by `lie` (the half width) so no mesh goes under the pad, flashes, then rolls up onto the
	-- player's head. The roll is about the forward axis (r.z).
	S.defeat = {
		length = 0.8, final = "hold", suppressBase = true, flashAt = 0.45, hopWindow = { 0.5, 0.8 },
		keys = sorted({
			K(0, "Quad", { Body = rest(), FistL = rest(), FistR = rest(), Head = head(C.GUARD_HEAD) }),
			K(0.05, "Quad", { Body = { r = { 0, 0, 10 } } }),
			K(0.10, "Quad", { Body = { r = { 0, 0, -10 } } }),
			K(0.15, "Quad", { Body = { r = { 0, 0, 10 } } }),
			K(0.20, "Quad", { Body = { r = { 0, 0, -10 } } }),
			K(0.30, "Quad", { Body = rest(), FistL = leg(18), FistR = leg(18), Head = head(5) }),
			K(0.45, "Quad", { Body = { r = { 0, 0, 85 }, p = { 0, lie + 0.02, 0 } } }),
			K(0.50, "Quad", { Body = { r = { 0, 0, 85 }, p = { 0, lie + 0.02, 0 } } }),
			K(0.65, "Quad", { Body = { r = { 0, 0, 40 }, p = { 0, 0.6, 0 } } }),
			K(0.80, "Back", { Body = rest(), FistL = rest(), FistR = rest(), Head = rest() }),
		}),
	}
	-- The sphinx's disc is detached (nothing touches the head): it is keyed in the Body's frame and ticks on its own, never following the head's nod.
	-- M6-CR-S3: a trailing mane settles late after each bounce of the guard and the idles (pitched against the bob at the bounce's peak, at rest on the loop's ends)
	if trail then
		for _, n in ipairs({ "guard", "idle", "halfIdle" }) do
			local mv = S[n]
			local i = 0
			for _, key in ipairs(mv.keys) do
				local b = key.pose.Body
				if b and b.p and b.p[2] > 0 and key.t < mv.length - 1e-6 then
					i = i + 1
					local r = { 0, 0, 0 }
					r[trail.axis] = -trail.amp * ((i % 2 == 1) and 0.6 or 0.4)
					key.pose.Sig = { r = r }
				elseif b and key.t >= mv.length - 1e-6 then
					key.pose.Sig = rest()
				end
			end
		end
	end
	return S
end

return C
