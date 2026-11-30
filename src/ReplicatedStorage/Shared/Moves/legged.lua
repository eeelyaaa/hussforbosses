--!nonstrict
-- Moves/legged: body type 1 (biped bruiser) for the creatures that have LegL / LegR groups (M6-MO-1: Bop Bunny, Timber Bear, Bloom Stag, Thump
-- Camel). The set is the biped's (Moves/biped.lua: guard, hits, attack template, defeat, pad extras) with three differences, all driven by the
-- creature's `_geo.lua` row:
--   * a WALK that swings the legs about the hips (opposite pairs, the arms against the legs) at the stride the walk speed asks for, so the feet
--     do not slide: the leg angle is chosen from the leg length (peak foot speed against the ground = the body's speed; see `swing`);
--   * a TRAILING PART (the style of the scorpion's tail, the walk the manager praised): the creature's Sig sways against the body, lags it by
--     `trail.lag` of a cycle and squashes on each foot contact. The row's `trail = { rides = "Head" | "Body", axis = 1|2|3, amp, lag, squash? }`;
--     Head-riding parts are made flat afterwards (Lib.followAll), Body-riding ones need nothing (every joint hangs off Body);
--   * the idle and guard keep the Sig loose (it settles late after the bounce).
-- Sizes are fractions of H, degrees about each group's own pivot; -z forward; +x on r tips the front up (a hanging leg swings forward).
local Biped = require(script.Parent.biped)
local Lib = require(script.Parent._lib)
local rest, K, sorted, merge = Lib.rest, Lib.K, Lib.sorted, Lib.merge
local L = {}

-- The leg angle and the body's dip. A leg of length L (the hip's height, fractions of H) swung to A about the hip while its foot is planted drops the hip by
-- L (1 - cos A): so the body DIPS by that much at each stride's extremes and is highest with the legs vertical (the compass walk), which keeps the planted foot
-- exactly on the pad (the check's "feet stay on the ground"). DIP = 0.03 H is the dip, A follows from it (excursion 2 L sin A is near the 0.275 H a step covers).
L.DIP = 0.03
local function swingDeg(geo)
	local len = (geo.LegL and geo.LegL[2]) or 0.3
	return math.clamp(math.deg(math.acos(math.max(0, 1 - L.DIP / math.max(len, 0.1)))), 12, 40)
end
L.swingDeg = swingDeg

local function about(axis, v)
	local r = { 0, 0, 0 }
	r[axis] = v
	return r
end

-- The trailing part's pose at a moment: sway `v` (-1..1) of its amplitude, `sq` (0..1) how far it is squashed (landing).
local function trailPose(trail, v, sq)
	local pose = { r = about(trail.axis, trail.amp * v) }
	if trail.squash and sq then
		pose.s = { 1, 1 - (1 - trail.squash) * sq, 1 }
	end
	return pose
end

function L.build(geo)
	-- the biped set without its own Sig handling (the golem's halo): a copy of the row with no Sig
	local g2 = {}
	for k, v in pairs(geo) do
		g2[k] = v
	end
	g2.Sig = nil
	local S = Biped.build(g2)
	local trail = geo.trail
	local hasSig = geo.Sig ~= nil and trail ~= nil
	local A = swingDeg(geo)

	-- Walk: the compass walk. The legs swing opposite (+-A about the hips) and the body dips L (1 - cos theta) with them, so a planted foot never leaves the pad and
-- never sinks (a swinging foot lifts 0.025 H at mid-swing); the body leans into it and waddles, each arm swings against the leg on its side (+-22), the head
-- counter-bobs lagging a tenth of a cycle, the trailing part sways against the body, lags `trail.lag` of a cycle and squashes on each foot contact.
	local legLen = (geo.LegL and geo.LegL[2]) or 0.3
	S.walk = {
		length = 1.0, loop = true, blendIn = 0.2,
		keys = Lib.cycle(12, function(ph)
			local sn, cs = Lib.sin(ph, 1), Lib.cos(ph, 1)
			local th = math.rad(A * sn)
			local dip = -legLen * (1 - math.cos(th))
			local pose = {
				Body = { p = { 0, dip, 0 }, r = { -3, 5 * sn, 2 * sn } },
				Head = { p = { 0, -0.012 * Lib.lagBob(ph, 0.1), 0 }, r = { 3, 0, 0 } },
				LegL = { r = { A * sn, 0, 0 }, p = { 0, 0.025 * math.max(0, cs), 0 } },
				LegR = { r = { -A * sn, 0, 0 }, p = { 0, 0.025 * math.max(0, -cs), 0 } },
				FistL = { r = { -22 * sn, 0, 0 } },
				FistR = { r = { 22 * sn, 0, 0 } },
			}
			-- M6-MO-FIX-1 (TEAM CALL, no clipping into the floor): with the feet measured (geo.feet), the Body height and the legs' lift come from the
			-- lowest CORNER of each foot box, not its centre (the heel of the forward foot, the toe of the back one)
			if geo.feet and geo.feet.LegL and geo.feet.LegR then
				Lib.plantFeet(geo, pose, { "LegL", "LegR" }, { LegL = 0.025 * math.max(0, cs), LegR = 0.025 * math.max(0, -cs) })
			end
			if hasSig then
				pose.Sig = trailPose(trail, Lib.sin(ph, 1, trail.lag), 1 - Lib.lagBob(ph, trail.lag))
			end
			return pose
		end),
	}

	-- Guard and idles: the Sig settles late after each bounce (on the peak keys, alternating sides; back at rest on the loop's ends).
	if hasSig then
		local function loose(mv, k0)
			local i = 0
			for _, key in ipairs(mv.keys) do
				local b = key.pose.Body
				if b and b.p and b.p[2] > 0 and key.t < mv.length - 1e-6 then
					i = i + 1
					key.pose.Sig = trailPose(trail, ((i % 2 == 1) and 0.5 or -0.5) * (k0 or 1), 0)
				elseif key.t >= mv.length - 1e-6 then
					key.pose.Sig = rest()
				end
			end
		end
		loose(S.guard, 1)
		loose(S.idle, 1)
		loose(S.halfIdle, 0.6)
		-- the gloat: the Sig flops with both pumps
		for _, key in ipairs(S.gloat.keys) do
			key.pose.Sig = trailPose(trail, 0.8, 0.5)
		end
		S.gloat.keys[#S.gloat.keys].pose.Sig = rest()
		S.cheer = S.gloat
	end
	if trail and trail.rides == "Head" and geo.Sig then
		Lib.followAll(S, geo, "Head", "Sig", true)
	end
	return S
end

-- A signature file's finish: make the Head-riding Sig flat in its moves (every key that poses Head gives Sig the head's turn).
function L.finish(moves, geo)
	if geo.Sig and geo.trail and geo.trail.rides == "Head" then
		Lib.followAll(moves, geo, "Head", "Sig", true)
	end
	return moves
end

-- The gloat's keys at t0 with the Sig flopping on each pump (a signature's lastHeart appends them): the biped's two pumps, the trailing part loose.
function L.gloat(geo, t0)
	local keys = Biped.gloatKeys(t0)
	local tr = geo.trail
	if geo.Sig and tr then
		local v = { 0, 0.8, -0.6, 0.8, -0.6, 0 }
		for i, k in ipairs(keys) do
			k.pose.Sig = trailPose(tr, v[i], (i % 2 == 0) and 0.5 or 0)
		end
	end
	return keys
end

L.trailPose = trailPose
return L
