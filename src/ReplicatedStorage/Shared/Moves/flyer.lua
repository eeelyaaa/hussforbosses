--!nonstrict
-- Moves/flyer: body type 6, the flyer (M6-MO-1; m6-creatures-a.md s2: Bumble Brute is the type's reference, batch B and C flyers join it).
-- Groups: Body (the ball; pivot at the feet), Head (rides the top front), WingL / WingR (the tiny wings: pivot at the root on the upper back, they
-- flap about the forward axis, r.z), FistL / FistR (the dark gauntlets, pivot at the shoulder: +x swings a fist forward and up).
-- HOVER: every base loop (guard, idle, halfIdle, walk) holds the Body HOVER (0.1 H) above the pad; overlays are added to it. There is NO feet-plant check
-- for a flyer (the sheet): the check is the lowest point of the model, which must stay 0.08 to 0.12 H above the floor in a base loop. The strike dives
-- 0.06 H and pitches 14, so the lowest point stays above the pad (net 0.02 H or more), never through it.
-- Style: the guard's wings are two snapped poses every 0.12 s (+-35); a wind-up beats them every 0.06 s; the walk is the scorpion's (yaw +-6, two bobs
-- a cycle of 0.02 H, fists +-12) with the body pitched 8 forward and the head lagging the pitch by a tenth of a cycle.
local Lib = require(script.Parent._lib)
local rest, K, sorted, merge = Lib.rest, Lib.K, Lib.sorted, Lib.merge
local F = {}

F.HOVER = 0.1
local FLAP = 35

local function wings(v, amp)
	local a = amp or FLAP
	return { WingL = { r = { 0, 0, -a * v } }, WingR = { r = { 0, 0, a * v } } }
end
local function wingRest()
	return { WingL = rest(), WingR = rest() }
end
local function flapKeys(keys, t0, t1, step, amp)
	Lib.flap(keys, t0, t1, step, function(v)
		return wings(v, amp)
	end)
end
local function fists(r, p, s)
	local pose = { r = { r, 0, 0 }, p = p, s = s }
	return { FistL = pose, FistR = { r = { r, 0, 0 }, p = p, s = s } }
end
local function head(r)
	return { r = { r, 0, 0 } }
end

-- The dive and the double slam. windup 0.15 (0.2 last heart), endT: back at the hover. Deviations from the hover.
function F.strike(geo, windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local t2 = ti + 0.12
	local keys = {
		-- rises 0.1 H leaning back, then dives a step forward (0.25 H) and 0.06 H down, nose down 14, landing on the impact frame
		K(0, "Quad", { Body = rest(), Head = rest() }),
		K(windup - 0.05, "Quad", { Body = { p = { 0, 0.1, 0.04 }, r = { 8, 0, 0 }, s = { 0.97, 1.04, 0.97 } }, Head = head(10) }),
		K(windup, "Quad", { Body = { p = { 0, 0.1, 0.04 }, r = { 8, 0, 0 }, s = { 0.97, 1.04, 0.97 } }, Head = head(10) }),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.03, -0.12 }, r = { -4, 0, 0 } } }),
		K(ti, "Back", { Body = { p = { 0, -0.06, -0.25 }, r = { -14, 0, 0 }, s = { 1.04, 0.96, 1.04 } } }),
		K(ti, "Quad", { Head = head(-22) }),
		K(th, "Quad", { Body = { p = { 0, -0.06, -0.25 }, r = { -14, 0, 0 }, s = { 1.04, 0.96, 1.04 } }, Head = head(-22) }),
		K(endT, "Back", { Body = rest(), Head = rest() }),
	}
	-- both fists raised over the head (turned 85 and lifted), then hammered down together on the impact frame, drawn up a little and slammed again
	local raised = { r = { 85, 0, 0 }, p = { 0, 0.08, 0.05 } }
	for _, f in ipairs({ "FistL", "FistR" }) do
		table.insert(keys, K(0, "Quad", { [f] = rest() }))
		table.insert(keys, K(windup - 0.05, "Quad", { [f] = raised }))
		table.insert(keys, K(windup, "Quad", { [f] = raised }))
		table.insert(keys, K(ti, "Quad", { [f] = { r = { -22, 0, 0 }, s = 1.2 } }))
		table.insert(keys, K(th, "Quad", { [f] = { r = { -22, 0, 0 }, s = 1.2 } }))
		table.insert(keys, K(t2 - 0.05, "Quad", { [f] = { r = { 35, 0, 0 }, p = { 0, 0.04, 0 } } }))
		table.insert(keys, K(t2, "Quad", { [f] = { r = { -26, 0, 0 }, s = 1.2 } }))
		table.insert(keys, K(endT, "Back", { [f] = rest() }))
	end
	-- the wings blur through the wind-up (every 0.06 s, 45 degrees), then tuck down for the dive
	table.insert(keys, K(0, "Quad", wingRest()))
	flapKeys(keys, 0.03, windup, 0.06, 45)
	table.insert(keys, K(ti, "Quad", wings(-1, 20)))
	table.insert(keys, K(endT, "Back", wingRest()))
	return sorted(keys), t2
end

local function gloatKeys(t0)
	local up = { r = { 80, 0, 0 } }
	local hop = { p = { 0, 0.04, 0 } }
	local function k(t, ease, f, body, v)
		return K(t, ease, { FistL = f, FistR = f, Body = body, WingL = wings(v, 50).WingL, WingR = wings(v, 50).WingR })
	end
	-- the fists pump twice and the wings buzz with each pump
	return {
		k(t0, "Quad", rest(), rest(), 0),
		k(t0 + 0.05, "Quad", up, hop, 1),
		k(t0 + 0.11, "Quad", rest(), rest(), -1),
		k(t0 + 0.17, "Quad", up, hop, 1),
		k(t0 + 0.23, "Quad", rest(), rest(), -1),
		k(t0 + 0.35, "Back", rest(), rest(), 0),
	}
end
F.gloatKeys = gloatKeys

function F.build(geo)
	local S = {}
	local lie = geo.lie or 0.5
	local lift = ((geo and geo.back) or 0.5) * math.sin(math.rad(12)) -- the 12 degree tilt of the big hit must not sink the rear
	local H0 = F.HOVER
	-- M6-CR-S2: geo.flapStep (the owl's slower beat: seconds per wing pose in the guard; Bumble Brute's 0.0625), and a trailing Sig riding Body (the parrot's tail:
	-- geo.trail = { axis, amp, lag }, the legged set's recipe: it sways against the body and lags it)
	local guardStep = (geo and geo.flapStep) or 0.0625
	local gBob = (geo and geo.guardBob) or 0.02
	local idleStep = (geo and geo.flapStep) and math.max(geo.flapStep, 0.12) or 0.12
	local trail = geo and geo.Sig and geo.trail
	-- M6-CR-S3: geo.flapAmp, the base loops' wing beat (Ash Bat's long wings: 20, so a down-beat never takes a wing tip below its feet and the hover stays level)
	local flapA = (geo and geo.flapAmp) or FLAP
	-- M6-CR-S2: a flyer with measured boxes hovers by its lowest CORNER (Lib.settle: the walk's 8 degree pitch dropped the owl's front to 0.064 H); the others
	-- by the Body (Bumble Brute, as before)
	local function hover(mv)
		if geo and geo.boxes then
			return Lib.settle(mv, geo, H0)
		end
		return Lib.hoverBase(mv, H0)
	end
	local function trailR(v)
		local r = { 0, 0, 0 }
		r[trail.axis] = trail.amp * v
		return { r = r }
	end

	-- Guard (1.0 s): hovering, a 0.02 H bob, the wings snap between two poses every 0.125 s (+-35), the fists held forward.
	do
		local keys = {
			K(0, "Sine", { Body = rest(), Head = rest() }),
			K(0.5, "Sine", { Body = { p = { 0, gBob, 0 } }, Head = { p = { 0, -gBob / 2, 0 } } }), -- M6-CR-S2: geo.guardBob (the owl's heavier 0.01 H)
			K(1.0, "Sine", { Body = rest(), Head = rest() }),
		}
		flapKeys(keys, 0, 1.0, guardStep, flapA)
		if trail then -- the tail sways once a loop, behind the bob
			table.insert(keys, K(0, "Sine", { Sig = rest() }))
			table.insert(keys, K(0.25 + trail.lag, "Sine", { Sig = trailR(0.6) }))
			table.insert(keys, K(0.75 + trail.lag, "Sine", { Sig = trailR(-0.6) }))
			table.insert(keys, K(1.0, "Sine", { Sig = rest() }))
		end
		S.guard = hover({ length = 1.0, loop = true, blendIn = 0.12, keys = sorted(keys) })
	end
	-- Idle and half idle (3.6 s: three 1.2 s bobs): hover, the bob (0.03 H), the wings every 0.12 s, a fist triplet once a loop.
	local function idle(amp, wingAmp)
		local keys = { K(0, "Sine", { Body = rest(), Head = rest() }) }
		Lib.bob(keys, amp, 3)
		Lib.triplet(keys, 1.5)
		flapKeys(keys, 0, 3.6, idleStep, wingAmp)
		if trail then
			for i = 0, 2 do
				table.insert(keys, K(i * 1.2 + 0.6 + trail.lag, "Sine", { Sig = trailR((i % 2 == 0) and 0.5 or -0.5) }))
			end
			table.insert(keys, K(3.6, "Sine", { Sig = rest() }))
		end
		return hover({ length = 3.6, loop = true, keys = sorted(keys) })
	end
	S.idle = idle(0.03, flapA)
	S.halfIdle = idle(0.015, math.min(22, flapA))
	S.carryRock = Lib.carryRock()

	local function allRest()
		return { Body = rest(), Head = rest() }
	end
	S.hitGood = {
		length = 0.15, flashAt = 0, impactAt = 0,
		keys = sorted({
			K(0, "Quad", merge(allRest(), wingRest())),
			K(0.05, "Quad", merge({ Body = { s = { 1.1, 0.9, 1.1 } }, Head = head(15) }, wings(-1, 40))),
			K(0.15, "Back", merge(allRest(), wingRest())),
		}),
	}
	S.hitPerfect = {
		length = 0.2, flashAt = 0, impactAt = 0,
		keys = sorted({
			K(0, "Quad", merge(allRest(), wingRest())),
			K(0.05, "Quad", merge({ Body = { p = { 0, 0, 0.1 }, s = { 1.15, 0.85, 1.15 } }, Head = head(30) }, wings(-1, 60))),
			K(0.2, "Back", merge(allRest(), wingRest())),
		}),
	}
	S.hitBig = {
		length = 0.3, flashAt = 0, impactAt = 0, perfectScale = 1.25,
		keys = sorted({
			K(0, "Quad", merge({ Body = rest(), FistL = rest(), FistR = rest(), Head = rest() }, wingRest())),
			K(0.06, "Quad", merge({
				Body = { p = { 0, lift, 0.2 }, r = { 12, 0, 0 }, s = { 1.1, 0.9, 1.1 } },
				FistL = { p = { 0, -0.2, 0 } }, FistR = { p = { 0, -0.2, 0 } }, Head = head(20),
			}, wings(1, 70))),
			K(0.15, "Quad", { Body = { p = { 0, 0, 0.2 }, r = { -6, 0, 0 }, s = 1 }, Head = rest() }),
			K(0.16, "Quad", { FistL = { p = { 0, -0.2, 0 } }, FistR = { p = { 0, -0.2, 0 } } }),
			K(0.3, "Back", merge({ Body = rest(), FistL = rest(), FistR = rest() }, wingRest())),
		}),
	}
	S.staggered = Lib.stagger(S.hitBig)
	S.gloat = { length = 0.35, keys = gloatKeys(0) }

	-- Attack template (Bumble Brute's signature is this): the dive and the double slam. Impact 0.21 s, the second slam 0.33 s.
	do
		local k = F.strike(geo, 0.15, 0.45)
		S.attack = { length = 0.45, impactAt = 0.21, impact2At = 0.33, strike = "FistR", keys = k }
	end
	do
		local k = F.strike(geo, 0.2, 0.65)
		for _, key in ipairs(gloatKeys(0.65)) do
			table.insert(k, key)
		end
		S.lastHeart = { length = 1.0, impactAt = 0.26, impact2At = 0.38, strike = "FistR", keys = sorted(Lib.mergeSameTime(k)) } -- M6-G1: the gloat starts where the strike ends
	end

	-- Walk (roam): the hover with the body pitched 8 forward, the scorpion's sway (yaw +-6, two bobs of 0.02 H a cycle), the fists +-12, the head lagging
	-- the pitch by a tenth of a cycle, the wings flapping (a triangle wave, 16 per cycle). Sixteen segments so every flap is a key.
	S.walk = {
		length = 1.0, loop = true, blendIn = 0.2,
		keys = Lib.cycle(16, function(ph)
			local sn, bob = Lib.sin(ph, 1), Lib.bob2(ph)
			local v = (math.floor(ph * 16 + 0.5) % 2 == 0) and 1 or -1
			local pose = {
				Body = { p = { 0, 0.02 * bob, 0 }, r = { -8, 6 * sn, 2 * sn } },
				Head = { r = { 8 + 4 * (Lib.lagBob(ph, 0.1) - 0.5) * 2, 0, 0 }, p = { 0, -0.01 * Lib.lagBob(ph, 0.1), 0 } },
				FistL = { r = { 12 * sn, 0, 0 } },
				FistR = { r = { -12 * sn, 0, 0 } },
			}
			pose.WingL, pose.WingR = wings(v, flapA).WingL, wings(v, flapA).WingR
			if trail then -- the tail wags against the body's yaw and lags it
				pose.Sig = trailR(Lib.sin(ph, 1, trail.lag))
			end
			return pose
		end),
	}
	hover(S.walk)

	-- Pad extras (overlays on the half idle, each ending in rest).
	S.pad1 = { length = 2.4, keys = sorted(Lib.lookKeys({ "Head" })) }
	do -- flexes: both fists up and a rise, the wings buzz
		local keys = {
			K(0, "Quad", merge({ Body = rest(), FistL = rest(), FistR = rest() }, wingRest())),
			K(0.3, "Quad", merge({ Body = { p = { 0, 0.06, 0 } }, FistL = { r = { 60, 0, 0 } }, FistR = { r = { 60, 0, 0 } } }, wings(1, 40))),
			K(0.5, "Quad", merge({ Body = { p = { 0, 0.04, 0 }, s = { 1.04, 0.97, 1.04 } } }, wings(-1, 40))),
			K(0.7, "Quad", merge({ Body = { p = { 0, 0.06, 0 } } }, wings(1, 40))),
			K(1.4, "Back", merge({ Body = rest(), FistL = rest(), FistR = rest() }, wingRest())),
		}
		S.pad2 = { length = 1.4, keys = sorted(keys) }
	end
	S.pad3 = {
		length = 1.4,
		keys = sorted({
			K(0, "Quad", { Body = rest() }),
			K(0.2, "Quad", { Body = { p = { 0, -0.03, 0 }, s = { 1.06, 0.92, 1.06 } } }),
			K(0.45, "Quad", merge({ Body = { p = { 0, 0.12, 0 } }, FistL = { r = { 100, 0, 0 } }, FistR = { r = { 100, 0, 0 } } }, wings(1, 50))),
			K(0.7, "Quad", merge({ Body = { p = { 0, 0.04, 0 }, s = { 1.04, 0.96, 1.04 } }, FistL = rest(), FistR = rest() }, wings(-1, 50))),
			K(1.0, "Back", merge({ Body = rest() }, wingRest())),
			K(1.4, "Quad", { Body = rest() }),
		}),
	}
	do -- a loop: the whole ball rolls a full turn forward? never (it would pass the pad): it tilts back and forth, buzzing
		local keys = { K(0, "Quad", merge({ Body = rest() }, wingRest())) }
		for i = 0, 5 do
			local sg = (i % 2 == 0) and 1 or -1
			table.insert(keys, K(0.2 + i * 0.3, "Sine", merge({ Body = { r = { 10 * sg, 0, 6 * sg }, p = { 0, 0.05, 0 } } }, wings(sg, 45))))
		end
		table.insert(keys, K(2.4, "Back", merge({ Body = rest() }, wingRest())))
		S.pad4 = { length = 2.4, keys = sorted(keys) }
	end
	S.notice = { length = 1.7, keys = sorted(Lib.noticeKeys({ "Head" })) }
	S.cheer = S.gloat
	do
		local keys = Lib.roarKeys()
		table.insert(keys, K(0, "Quad", wingRest()))
		table.insert(keys, K(0.1, "Quad", wings(1, 60)))
		table.insert(keys, K(0.2, "Quad", wings(-1, 60)))
		table.insert(keys, K(0.3, "Quad", wings(1, 60)))
		table.insert(keys, K(0.4, "Quad", wings(-1, 60)))
		table.insert(keys, K(0.5, "Back", wingRest()))
		S.enrageRoar = { length = 0.5, keys = sorted(keys) }
	end

	-- Defeat, 0.8 s: it starts at the hover, wobbles 10 degrees each way twice, the wings stop and hang, it drops, flops onto its back (lifted by `lie`
	-- so the stinger is not under the pad), flashes white, then hops onto the player's head.
	S.defeat = {
		length = 0.8, final = "hold", suppressBase = true, flashAt = 0.45, hopWindow = { 0.5, 0.8 },
		keys = sorted({
			K(0, "Quad", merge({ Body = { p = { 0, H0, 0 } }, FistL = rest(), FistR = rest() }, wingRest())),
			K(0.05, "Quad", { Body = { p = { 0, H0, 0 }, r = { 0, 0, 10 } } }),
			K(0.10, "Quad", { Body = { p = { 0, H0, 0 }, r = { 0, 0, -10 } } }),
			K(0.15, "Quad", { Body = { p = { 0, H0, 0 }, r = { 0, 0, 10 } } }),
			K(0.20, "Quad", { Body = { p = { 0, H0, 0 }, r = { 0, 0, -10 } } }),
			K(0.30, "Quad", merge({ Body = rest(), FistL = { p = { 0, -0.1, 0 } }, FistR = { p = { 0, -0.1, 0 } } }, wings(-1, 25))),
			K(0.45, "Quad", { Body = { r = { 85, 0, 0 }, p = { 0, lie + 0.02, 0 } } }),
			K(0.50, "Quad", { Body = { r = { 85, 0, 0 }, p = { 0, lie + 0.02, 0 } } }),
			K(0.65, "Quad", { Body = { r = { 40, 0, 0 }, p = { 0, 0.6, 0 } } }),
			K(0.80, "Back", merge({ Body = rest(), FistL = rest(), FistR = rest() }, wingRest())),
		}),
	}
	-- M6-CR-S3: a trailing Sig that rides the HEAD (Ash Bat's ears, _geo.lua trail.rides = "Head"): every key that poses the Head gives the ears its turn, and the
	-- ears' own sway keys follow the head's pose at their time (flat joints). The parrot's tail rides the Body and needs nothing.
	F.finish(S, geo)
	return S
end

-- A signature file's finish for a flyer whose trailing Sig rides the Head (the bat): the same follow on its own moves. Run once per table.
function F.finish(moves, geo)
	if geo and geo.Sig and geo.trail and geo.trail.rides == "Head" then
		-- the trail's own keys share times with the head's (0, the loop's end): fold them first, or the follow would key the ears twice at one time
		local seen = {}
		for _, mv in pairs(moves) do
			if type(mv) == "table" and mv.keys and not seen[mv] then
				seen[mv] = true
				mv.keys = Lib.sorted(Lib.mergeSameTime(mv.keys))
			end
		end
		Lib.followAll(moves, geo, "Head", "Sig", true)
	end
	return moves
end

return F
