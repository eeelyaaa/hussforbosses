--!nonstrict
-- Moves/floater: body type 7, the tentacled floater (M6-CR-S2; m6-creatures-b.md s0.10: Tangle Squid is the type's reference, Tidal Kraken the second, Orbit
-- Jelly of batch C the third). Started from flyer.lua with the sheet's three changes:
--   1. HOVER 0.08 H, not 0.1. Every base loop (guard, idle, halfIdle, walk) is SETTLED: at every key the Body sits where the creature's lowest box corner (the
--      tentacle skirt, measured: _geo.lua `boxes`) is exactly HOVER + the key's bob above the pad, so the body's pitch and the skirt's curl never dip it (the
--      check: the lowest point stays 0.06 to 0.10 H up in every base loop).
--   2. The wing snap becomes the `Legs` CURL: two poses every CURL_S (0.3 s), the skirt turning +-6 degrees of yaw with a scale step {1.05, 0.95, 1.05} /
--      {0.95, 1.05, 0.95}, eased (Sine), never snapped. The skirt trails: it lags the body by geo.legsLag of a cycle (the kraken's heavy 0.15).
--   3. The double-fist dive becomes the LASH (F.lash, the squid's signature: both tentacle fists swing back over the head, then FistR lashes down at the impact
--      and FistL 0.12 s later). A creature's sig file replaces it (the kraken's four-fist pummel).
-- Groups: Body (the torso; pivot at the floor, under the skirt), Legs (the skirt, rides Body), Head (rides Body), Sig (the squid's mantle top, rides Head: made
-- flat by Lib.followAll), FistL / FistR (tentacle fists, pivot at the torso: +x swings a fist forward and up), FistL2 / FistR2 (the kraken's lower pair: they move
-- as FistL / FistR with the OPPOSITE phase in every loop, s0.10).
local Lib = require(script.Parent._lib)
local rest, K, sorted, merge = Lib.rest, Lib.K, Lib.sorted, Lib.merge
local F = {}

F.HOVER = 0.075 -- the sheet's 0.08, less the 0.005 H the real meshes sit below the measured boxes (MovesM6 E7: 0.106 at 0.08)
F.CURL_S = 0.3
F.CURL_YAW = 6
F.CURL_S3 = 0.05
F.MANTLE = 8 -- the squid's mantle top flops +-8 degrees of pitch, lagging 0.12 of a cycle

-- the skirt at curl value v (-1..1)
local function legs(v)
	return { r = { 0, F.CURL_YAW * v, 0 }, s = { 1 + F.CURL_S3 * v, 1 - F.CURL_S3 * v, 1 + F.CURL_S3 * v } }
end
F.legs = legs
-- a pose for the four (or two) fists: upper pair r, lower pair the opposite phase (r2, default -r)
local function fists(geo, r, p, s, r2)
	local o = { FistL = { r = r, p = p, s = s }, FistR = { r = { r[1], -r[2], -r[3] }, p = p, s = s } }
	if geo.FistL2 then
		local q = r2 or { -r[1], r[2], r[3] }
		o.FistL2 = { r = q, p = p }
		o.FistR2 = { r = { q[1], -q[2], -q[3] }, p = p }
	end
	return o
end
F.fists = fists
local function head(r)
	return { r = { r, 0, 0 } }
end
-- the mantle top (the squid's Sig); a floater whose Sig is a RING (geo.ring, Orbit Jelly) has no mantle: its ring ticks instead (F.ringKeys)
local function hasSig(geo)
	return geo.Sig ~= nil and geo.ring == nil
end

-- M6-CR-S3: THE RING (Orbit Jelly's Sig, m6-creatures-c.md s7). A ring of 8 blocks on a tilted circle turns about its OWN normal in stepped ticks: each tick is an
-- instant jump (two keys 1 ms apart: the stepped-motion rule, so a tick never sweeps backwards through an Euler wrap). The 8 blocks alternate two colours, so the
-- picture repeats every 90 degrees: the angle is kept in 0..90 and a loop closes on the same picture when its tick count is a multiple of 90 / step.
-- The ring's rest tilt is geo.ring.tilt degrees about x (default -15: higher at the back, +x tips the front up); a turn of a about the ring's normal is
-- Rx(tilt) Ry(a) Rx(-tilt), written as the XYZ angles BossMoves composes.
F.RING_SNAP = 0.001
local function ringR(geo, a)
	local tilt = math.rad((geo.ring and geo.ring.tilt) or -15)
	local cf = CFrame.Angles(tilt, 0, 0) * CFrame.Angles(0, math.rad(a % 90), 0) * CFrame.Angles(-tilt, 0, 0)
	local x, y, z = cf:ToEulerAnglesXYZ()
	return { r = { math.deg(x), math.deg(y), math.deg(z) } }
end
F.ringR = ringR
-- The ring's ticks into `keys`: ticks = { {t, angle after}, ... } (ascending). Each tick is a hold key 1 ms before it and the tick key. Then every key that poses the
-- Head (or the Body) and not the ring gets the ring's value at its time, so Lib.followAll (the ring rides the Head) never writes the rest angle over a tick.
-- Tick times are kept off the 0.05 s grids the loops sample on (an offset of 0.013 s), so no key poses the ring twice at one time.
function F.ringTicks(keys, geo, ticks, a0)
	a0 = a0 or 0
	for i, tk in ipairs(ticks) do
		local before = (i == 1) and a0 or ticks[i - 1][2]
		table.insert(keys, K(tk[1] - F.RING_SNAP, "Linear", { Sig = ringR(geo, before) }))
		table.insert(keys, K(tk[1], "Linear", { Sig = ringR(geo, tk[2]) }))
	end
	local function at(t)
		local a = a0
		for _, tk in ipairs(ticks) do
			if tk[1] <= t + 1e-9 then
				a = tk[2]
			end
		end
		return a
	end
	for _, k in ipairs(keys) do
		if (k.pose.Head or k.pose.Body) and not k.pose.Sig then
			k.pose.Sig = ringR(geo, at(k.t))
		end
	end
	return sorted(keys)
end
F.RING_OFFSET = 0.013
-- A base loop's ring: the tick count rounded UP to a multiple of 90 / step, so the loop wraps on the same picture (guard 1.2 s: 12 ticks of 0.1 s; idle 3.6 s: 30 of
-- 0.12 s; walk 1.0 s: 12 of 0.083 s at walk speed 1). The last tick (n x step, a multiple of 90) is the rest picture the loop starts from.
local function ringLoop(mv, geo)
	local R = geo.ring
	local per = math.floor(90 / R.step + 0.5)
	local n = math.max(per, per * math.ceil((mv.length / R.every) / per - 1e-6))
	local every = mv.length / n
	local ticks = {}
	for i = 0, n - 1 do
		table.insert(ticks, { F.RING_OFFSET + i * every, (i + 1) * R.step })
	end
	F.ringTicks(mv.keys, geo, ticks, 0)
	return mv
end
F.ringLoop = ringLoop

-- A loop sampled at n points over `length` seconds (Linear between, as the walks are): fn(t) -> pose.
local function cyc(n, length, fn)
	local keys = {}
	for i = 0, n do
		keys[#keys + 1] = K(i * length / n, "Linear", fn(i * length / n))
	end
	return keys
end
-- the skirt's curl at time t: two poses every CURL_S, eased; lagging `lag` seconds
local function curlAt(t, lag)
	return math.cos(math.pi * (t - (lag or 0)) / F.CURL_S)
end

-- Make a base loop hover: settled on the measured boxes, or (no boxes: an unmodelled floater) lifted by HOVER.
local function hover(mv, geo)
	if geo.boxes then
		return Lib.settle(mv, geo, F.HOVER)
	end
	return Lib.hoverBase(mv, F.HOVER)
end
F.hover = hover

-- THE LASH (Tangle Squid's signature, the type's attack): windup 0.15 (0.2 last heart), endT back at rest. Deviations from the hover.
--   0.00-0.15 both tentacle fists swing back and up over the head (pitch +130 about their pivots), the body leans back 10, the mantle top flops back;
--   0.21 FistR lashes over and down to the player's chest (pitch -40 from rest, pop 1.2); 0.33 FistL the same; the tip flops forward on each; rest by 0.45.
function F.lash(geo, windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local t2 = ti + 0.12
	local up = { r = { 130, 0, 0 }, p = { 0, 0.04, 0.02 } }
	local hit = { r = { -40, 0, 0 }, s = 1.2 }
	local keys = {
		-- the fists first: at a shared time the first key's ease wins (Lib.mergeSameTime), and a lash must snap with Quad (a Back overshoot passes the 1.2 pop)
		-- FistR: up, lashes at ti, held, back
		K(0, "Quad", { FistR = rest(), FistL = rest() }),
		K(windup - 0.05, "Quad", { FistR = up, FistL = up }),
		K(windup, "Quad", { FistR = up, FistL = up }),
		K(ti, "Quad", { FistR = hit }),
		K(th, "Quad", { FistR = hit, FistL = up }),
		K(t2, "Quad", { FistL = hit }),
		K(t2 + 0.04, "Quad", { FistR = { r = { -20, 0, 0 } }, FistL = hit }),
		K(endT, "Back", { FistR = rest(), FistL = rest() }),
		K(0, "Quad", { Body = rest(), Head = rest(), Legs = rest() }),
		K(windup - 0.05, "Quad", { Body = { p = { 0, 0.02, 0.03 }, r = { 10, 0, 0 } }, Head = head(8), Legs = legs(1) }),
		K(windup, "Quad", { Body = { p = { 0, 0.02, 0.03 }, r = { 10, 0, 0 } }, Head = head(8), Legs = legs(1) }),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.01, -0.08 }, r = { -4, 0, 0 } } }),
		K(ti, "Back", { Body = { p = { 0, 0, -0.15 }, r = { -8, 0, 0 } }, Head = head(-8), Legs = legs(-1) }),
		K(t2, "Quad", { Body = { p = { 0, 0, -0.15 }, r = { -6, 0, 0 } }, Head = head(-6), Legs = legs(1) }),
		K(endT, "Back", { Body = rest(), Head = rest(), Legs = rest() }),
	}
	if hasSig(geo) then -- the mantle top: back on the wind-up, forward on each lash
		table.insert(keys, K(0, "Quad", { Sig = rest() }))
		table.insert(keys, K(windup, "Quad", { Sig = head(F.MANTLE * 1.6) }))
		table.insert(keys, K(ti + 0.03, "Quad", { Sig = head(-F.MANTLE * 1.6) }))
		table.insert(keys, K(th + 0.02, "Quad", { Sig = head(F.MANTLE * 0.5) }))
		table.insert(keys, K(t2 + 0.03, "Quad", { Sig = head(-F.MANTLE * 1.6) }))
		table.insert(keys, K(endT, "Back", { Sig = rest() }))
	end
	if geo.FistL2 then -- a second pair (if a floater with four fists uses the lash): it draws back while the upper pair lashes
		table.insert(keys, K(0, "Quad", { FistL2 = rest(), FistR2 = rest() }))
		table.insert(keys, K(windup, "Quad", { FistL2 = { r = { -20, 0, 0 } }, FistR2 = { r = { -20, 0, 0 } } }))
		table.insert(keys, K(endT, "Back", { FistL2 = rest(), FistR2 = rest() }))
	end
	return keys
end

-- The gloat (0.35 s at t0): both tentacle fists straight up, wiggling twice; the tip flops; a small rise.
function F.gloatKeys(geo, t0)
	local function k(t, ease, w, body)
		local pose = {
			FistL = w == 0 and rest() or { r = { 95, 0, 14 * w } }, FistR = w == 0 and rest() or { r = { 95, 0, 14 * w } },
			Body = body,
		}
		if hasSig(geo) then
			pose.Sig = w == 0 and rest() or head(-F.MANTLE * w)
		end
		if geo.FistL2 then
			pose.FistL2 = w == 0 and rest() or { r = { 60, 0, -14 * w } }
			pose.FistR2 = w == 0 and rest() or { r = { 60, 0, -14 * w } }
		end
		return K(t, ease, pose)
	end
	local hop = { p = { 0, 0.04, 0 } }
	return {
		k(t0, "Quad", 0, rest()),
		k(t0 + 0.06, "Quad", 1, hop),
		k(t0 + 0.12, "Quad", -1, rest()),
		k(t0 + 0.18, "Quad", 1, hop),
		k(t0 + 0.24, "Quad", -1, rest()),
		k(t0 + 0.35, "Back", 0, rest()),
	}
end

-- A signature pair from a strike function (the sig files): pad-safe and flat afterwards (Moves does the corner rule; F.finish the mantle).
function F.finish(moves, geo)
	if geo.Sig then
		Lib.followAll(moves, geo, "Head", "Sig", true)
	end
	return moves
end

function F.build(geo)
	local S = {}
	local lag = (geo.legsLag or 0)

	-- Guard (1.2 s: four skirt poses of 0.3 s): the float, a 0.02 H bob, the skirt curling, the fists up and weaving +-6 (the lower pair against them), the
	-- mantle top lagging the bob.
	S.guard = {
		length = 1.2, loop = true, blendIn = 0.12,
		keys = cyc(24, 1.2, function(t)
			local ph = t / 1.2
			local w = math.sin(2 * math.pi * ph)
			-- geo.guardBob / geo.weave: a Mythic's heavier guard (the kraken: 0.01 H, +-3; its held wind-up reads still, FightBackFx)
			local gb, wv = geo.guardBob or 0.02, geo.weave or 6
			local pose = merge({
				Body = { p = { 0, gb * Lib.bob2(ph / 2), 0 } },
				Head = { p = { 0, -gb / 2 * Lib.bob2(ph / 2), 0 } },
				Legs = legs(curlAt(t, lag * 1.2)),
			}, fists(geo, { 20 + wv * w, 0, 0 }, nil, nil, { wv - wv * w, 0, 0 }))
			if hasSig(geo) then
				pose.Sig = head(F.MANTLE * 0.6 * Lib.sin(ph, 1, 0.12))
			end
			return pose
		end),
	}
	-- Idle and half idle (3.6 s: three 1.2 s bobs): the float, the skirt curling, a fist triplet once a loop, the mantle lagging.
	local function idle(amp)
		local keys = cyc(48, 3.6, function(t)
			local ph = t / 1.2
			local pose = {
				Body = { p = { 0, amp * Lib.bob2(ph / 2), 0 } },
				Head = { p = { 0, -amp * 0.5 * Lib.bob2(ph / 2), 0 } },
				Legs = legs(curlAt(t, lag * 1.2)),
			}
			if hasSig(geo) then
				pose.Sig = head(F.MANTLE * 0.5 * Lib.sin(ph, 1, 0.12))
			end
			return pose
		end)
		Lib.triplet(keys, 1.5)
		return { length = 3.6, loop = true, keys = sorted(keys) }
	end
	S.idle = idle(0.02)
	S.halfIdle = idle(0.01)
	S.carryRock = Lib.carryRock()

	-- Walk (roam: a glide, no feet): the body pitched 10 forward, yaw +-6, two bobs a cycle (0.02 H), the skirt curling twice a cycle and lagging, the fists
	-- swinging +-15 opposite (the lower pair against the upper), the head lagging, the mantle top flopping behind.
	S.walk = {
		length = 1.0, loop = true, blendIn = 0.2,
		keys = Lib.cycle(20, function(ph)
			local sn = Lib.sin(ph, 1)
			local pose = merge({
				Body = { p = { 0, 0.02 * Lib.bob2(ph), 0 }, r = { -10, 6 * sn, 0 } },
				Head = { r = { 6 + 4 * (Lib.lagBob(ph, 0.1) - 0.5) * 2, 0, 0 }, p = { 0, -0.01 * Lib.lagBob(ph, 0.1), 0 } },
				Legs = legs(math.cos(2 * math.pi * (2 * ph - lag))),
			}, fists(geo, { 15 * sn, 0, 0 }, nil, nil, { -15 * sn, 0, 0 }))
			pose.FistR.r = { -15 * sn, 0, 0 }
			if geo.FistL2 then
				pose.FistR2.r = { 15 * sn, 0, 0 }
			end
			if hasSig(geo) then
				pose.Sig = head(F.MANTLE * Lib.sin(ph, 2, 0.12))
			end
			return pose
		end),
	}

	-- hits: the body snaps back and squashes, the skirt flares, the fists fly up
	local function allRest()
		return { Body = rest(), Head = rest(), Legs = rest() }
	end
	S.hitGood = {
		length = 0.15, flashAt = 0, impactAt = 0,
		keys = sorted({
			K(0, "Quad", allRest()),
			K(0.05, "Quad", { Body = { s = { 1.1, 0.9, 1.1 } }, Head = head(15), Legs = { s = { 1.1, 0.92, 1.1 } } }),
			K(0.15, "Back", allRest()),
		}),
	}
	S.hitPerfect = {
		length = 0.2, flashAt = 0, impactAt = 0,
		keys = sorted({
			K(0, "Quad", allRest()),
			K(0.05, "Quad", { Body = { p = { 0, 0, 0.1 }, s = { 1.15, 0.85, 1.15 } }, Head = head(30), Legs = { s = { 1.15, 0.88, 1.15 } } }),
			K(0.2, "Back", allRest()),
		}),
	}
	local lift = (geo.back or 0.3) * math.sin(math.rad(12))
	S.hitBig = {
		length = 0.3, flashAt = 0, impactAt = 0, perfectScale = 1.25,
		keys = sorted({
			K(0, "Quad", merge(allRest(), fists(geo, { 0, 0, 0 }))),
			K(0.06, "Quad", merge({
				Body = { p = { 0, lift, 0.2 }, r = { 12, 0, 0 }, s = { 1.1, 0.9, 1.1 } }, Head = head(20), Legs = { r = { 0, 10, 0 }, s = { 1.12, 0.9, 1.12 } },
			}, fists(geo, { 0, 0, 0 }, { 0, -0.15, 0 }))),
			K(0.15, "Quad", { Body = { p = { 0, 0, 0.2 }, r = { -6, 0, 0 }, s = 1 }, Head = rest(), Legs = { r = { 0, -6, 0 } } }),
			K(0.16, "Quad", fists(geo, { 0, 0, 0 }, { 0, -0.15, 0 })),
			K(0.3, "Back", merge(allRest(), fists(geo, { 0, 0, 0 }))),
		}),
	}
	S.staggered = Lib.stagger(S.hitBig)
	S.gloat = { length = 0.35, keys = F.gloatKeys(geo, 0) }

	-- The attack template: the lash (Tangle Squid's signature; its sig file returns the same pair). Impact 0.21 s, the second lash 0.33 s.
	do
		local pair = Lib.attackPair(function(w, e)
			return F.lash(geo, w, e)
		end, function(t0)
			return F.gloatKeys(geo, t0)
		end, { strike = "FistR", second = true })
		S.attack, S.lastHeart = pair.attack, pair.lastHeart
	end

	-- Pad extras (overlays on the half idle, each ending in rest).
	S.pad1 = { length = 2.4, keys = sorted(Lib.lookKeys({ "Head" })) }
	do -- flexes: the fists up, a rise, the skirt flaring out and in twice
		local keys = {
			K(0, "Quad", merge({ Body = rest(), Legs = rest() }, fists(geo, { 0, 0, 0 }))),
			K(0.3, "Quad", merge({ Body = { p = { 0, 0.06, 0 } }, Legs = { s = { 1.15, 0.9, 1.15 } } }, fists(geo, { 70, 0, 0 }, nil, nil, { 40, 0, 0 }))),
			K(0.5, "Quad", { Body = { p = { 0, 0.04, 0 } }, Legs = { s = { 0.92, 1.06, 0.92 } } }),
			K(0.7, "Quad", { Body = { p = { 0, 0.06, 0 } }, Legs = { s = { 1.15, 0.9, 1.15 } } }),
			K(1.4, "Back", merge({ Body = rest(), Legs = rest() }, fists(geo, { 0, 0, 0 }))),
		}
		S.pad2 = { length = 1.4, beatsAt = { 0.3, 0.7 }, keys = sorted(keys) }
	end
	S.pad3 = { -- a big float up, the skirt trailing long, then settling
		length = 1.4,
		keys = sorted({
			K(0, "Quad", { Body = rest(), Legs = rest() }),
			K(0.2, "Quad", { Body = { p = { 0, -0.01, 0 }, s = { 1.06, 0.92, 1.06 } }, Legs = { s = { 1.12, 0.9, 1.12 } } }),
			K(0.5, "Quad", { Body = { p = { 0, 0.14, 0 } }, Legs = { r = { 0, 12, 0 }, s = { 0.9, 1.12, 0.9 } } }),
			K(0.8, "Sine", { Body = { p = { 0, 0.1, 0 } }, Legs = { r = { 0, -12, 0 }, s = { 0.95, 1.08, 0.95 } } }),
			K(1.1, "Sine", { Body = { p = { 0, 0.02, 0 } }, Legs = { s = { 1.06, 0.95, 1.06 } } }),
			K(1.4, "Quad", { Body = rest(), Legs = rest() }),
		}),
	}
	do -- the swirl: the skirt winds round one way in three steps and unwinds, the body bobbing against it
		local keys = { K(0, "Quad", { Body = rest(), Legs = rest() }) }
		for i = 1, 3 do
			table.insert(keys, K(i * 0.35, "Sine", { Body = { p = { 0, 0.02 * (i % 2), 0 }, r = { 0, -4 * i, 0 } }, Legs = { r = { 0, 18 * i, 0 }, s = { 1.04, 0.97, 1.04 } } }))
		end
		table.insert(keys, K(1.6, "Back", { Body = { r = { 0, 4, 0 } }, Legs = { r = { 0, -10, 0 } } }))
		table.insert(keys, K(2.4, "Sine", { Body = rest(), Legs = rest() }))
		S.pad4 = { length = 2.4, keys = sorted(keys) }
	end
	S.notice = { length = 1.7, keys = sorted(Lib.noticeKeys({ "Head" })) }
	S.cheer = S.gloat
	do
		local keys = Lib.roarKeys()
		table.insert(keys, K(0, "Quad", merge({ Legs = rest() }, fists(geo, { 0, 0, 0 }))))
		table.insert(keys, K(0.1, "Quad", merge({ Legs = { s = { 1.18, 0.88, 1.18 } } }, fists(geo, { 40, 0, 20 }))))
		table.insert(keys, K(0.3, "Quad", { Legs = { r = { 0, 8, 0 }, s = { 1.15, 0.9, 1.15 } } }))
		table.insert(keys, K(0.5, "Back", merge({ Legs = rest() }, fists(geo, { 0, 0, 0 }))))
		S.enrageRoar = { length = 0.5, keys = sorted(Lib.mergeSameTime(keys)) }
	end

	-- Defeat, 0.8 s: from the hover it wobbles twice, the skirt goes limp, it drops, flops onto its back (the corner rule lifts it clear), flashes, hops onto the
	-- player's head.
	local H0 = F.HOVER
	S.defeat = {
		length = 0.8, final = "hold", suppressBase = true, flashAt = 0.45, hopWindow = { 0.5, 0.8 },
		keys = sorted({
			K(0, "Quad", merge({ Body = { p = { 0, H0, 0 } }, Legs = rest() }, fists(geo, { 0, 0, 0 }))),
			K(0.05, "Quad", { Body = { p = { 0, H0, 0 }, r = { 0, 0, 10 } } }),
			K(0.10, "Quad", { Body = { p = { 0, H0, 0 }, r = { 0, 0, -10 } } }),
			K(0.15, "Quad", { Body = { p = { 0, H0, 0 }, r = { 0, 0, 10 } } }),
			K(0.20, "Quad", { Body = { p = { 0, H0, 0 }, r = { 0, 0, -10 } }, Legs = { s = { 1.1, 0.85, 1.1 } } }),
			K(0.30, "Quad", merge({ Body = rest() }, fists(geo, { -30, 0, 0 }, { 0, -0.08, 0 }))),
			K(0.45, "Quad", { Body = { r = { 85, 0, 0 }, p = { 0, (geo.lie or 0.3) + 0.02, 0 } } }),
			K(0.50, "Quad", { Body = { r = { 85, 0, 0 }, p = { 0, (geo.lie or 0.3) + 0.02, 0 } } }),
			K(0.65, "Quad", { Body = { r = { 40, 0, 0 }, p = { 0, 0.6, 0 } } }),
			K(0.80, "Back", merge({ Body = rest(), Legs = rest() }, fists(geo, { 0, 0, 0 }))),
		}),
	}

	-- M6-CR-S3: a ring (Orbit Jelly) ticks in every base loop (always: overlays add to it, the defeat alone pauses it)
	if geo.ring then
		for _, n in ipairs({ "guard", "idle", "halfIdle", "walk" }) do
			ringLoop(S[n], geo)
		end
	end
	-- the mantle top rides the head (flat joints): every key that poses Head gives Sig the head's turn
	F.finish(S, geo)
	-- the hover last, on the final poses
	for _, n in ipairs({ "guard", "idle", "halfIdle", "walk" }) do
		hover(S[n], geo)
	end
	return S
end

return F
