--!nonstrict
-- Moves/_z7: small helpers the eleven M7.5 signature files share (M75-MOVES, animator-vfx, 2026-12-02). Structure only: fractions of H, degrees, seconds.
-- Not a move set (Moves.get never loads it).
local Lib = require(script.Parent._lib)
local Z = {}

-- a rotation-only pose
function Z.R(x, y, z)
	return { r = { x or 0, y or 0, z or 0 } }
end

-- a looped 6.0 s base move (the set's idle / halfIdle length): the 1.2 s bob (Lib.bob, `amp` H) plus `extra` = { { t, ease, pose }, ... }; every group the
-- extras pose is at rest at 0 and at 6.0 (a loop's ends), so the loop closes. `closing` lists groups to close that the extras name only in passing.
function Z.idle(amp, extra, closing)
	local keys = {}
	local groups = {}
	for _, e in ipairs(extra or {}) do
		table.insert(keys, Lib.K(e[1], e[2] or "Quad", e[3]))
		for g in pairs(e[3]) do
			groups[g] = true
		end
	end
	for _, g in ipairs(closing or {}) do
		groups[g] = true
	end
	Lib.bob(keys, amp, 5)
	groups.Body, groups.Head = true, true
	local z = {}
	for g in pairs(groups) do
		z[g] = Lib.rest()
	end
	-- the bob's own Body / Head keys are inserted first (above), so a same-time extra on those never overrides the loop's ends
	table.insert(keys, 1, Lib.K(0, "Sine", z))
	local z2 = {}
	for g in pairs(groups) do
		z2[g] = Lib.rest()
	end
	table.insert(keys, Lib.K(6, "Sine", z2))
	return { length = 6.0, loop = true, keys = Lib.sorted(Lib.mergeSameTime(keys)) }
end

-- a shiver: `n` alternating rolls of `deg` about z on `group`, from t0, `step` seconds apart, ending at rest
function Z.shiver(keys, group, t0, n, step, deg)
	local s = 1
	for i = 1, n do
		table.insert(keys, Lib.K(t0 + (i - 1) * step, "Quad", { [group] = { r = { 0, 0, s * deg } } }))
		s = -s
	end
	table.insert(keys, Lib.K(t0 + n * step, "Quad", { [group] = Lib.rest() }))
end

-- every key at or after `t0` with a Body pose gets `turns` x 360 degrees added to its yaw: a spin that ends at 360 (the same pose as 0: the overlay ends and the
-- base takes over with no visible change; BossMoves does not blend an overlay out). Used by the attack that spins, for the gloat that follows it.
function Z.afterSpin(keys, turns)
	for _, k in ipairs(keys) do
		local b = k.pose.Body
		if b then
			local r = b.r or { 0, 0, 0 }
			k.pose.Body = { p = b.p, r = { r[1], (r[2] or 0) + 360 * turns, r[3] }, s = b.s }
		end
	end
	return keys
end

-- A walk (a loop made by a body-type set that has no leg keys: the tailed striker's, the swayer's) with the legs added: LegL / LegR swing opposite about the hips
-- (the compass walk of legged.lua: the angle from the hip height so the planted foot stays on the pad), Lib.plantFeet puts the lowest foot CORNER on the pad
-- at every key (it sets the Body's height; the walk's own bob is dropped). `geo.feet` is required (_geo7.lua has it for every creature with legs).
function Z.legWalk(walk, geo)
	local len = (geo.LegL and geo.LegL[2]) or 0.3
	local A = math.clamp(math.deg(math.acos(math.max(0, 1 - 0.03 / math.max(len, 0.1)))), 12, 40)
	local out = { length = walk.length, loop = true, blendIn = walk.blendIn, keys = {} }
	for _, k in ipairs(walk.keys) do
		local pose = {}
		for g, p in pairs(k.pose) do
			pose[g] = { p = p.p, r = p.r, s = p.s }
		end
		local ph = k.t / walk.length
		local sn, cs = math.sin(2 * math.pi * ph), math.cos(2 * math.pi * ph)
		pose.LegL = { r = { A * sn, 0, 0 } }
		pose.LegR = { r = { -A * sn, 0, 0 } }
		pose.Body = pose.Body or Lib.rest()
		Lib.plantFeet(geo, pose, { "LegL", "LegR" }, { LegL = 0.025 * math.max(0, cs), LegR = 0.025 * math.max(0, -cs) })
		table.insert(out.keys, { t = k.t, ease = k.ease, pose = pose })
	end
	-- M75-LAB: planted by Lib.lowAt, the check's own measure (Lib.plantFeet's footLow left the feet 0.04 to 0.09 H up)
	return Z.groundFeet(out, geo, { "LegL", "LegR" }, function(g, ph)
		local cs = math.cos(2 * math.pi * ph)
		return 0.025 * math.max(0, g == "LegL" and cs or -cs)
	end, { "FistL", "FistR" })
end

-- M75-LAB: plant the feet of a walk the way Z7Moves E2 measures them. At every key each foot's lowest box corner is read with Lib.lowAt (the same call the check makes, so
-- the two cannot disagree), the deeper foot is drawn up into its hip to the shallower one's height, and the Body drops by that height so the feet stand on the pad;
-- `lift(g, ph)` (H) is the swinging foot's own lift on top. Replaces Lib.plantFeet for the walks it failed on (z7_t2, z7_t3, z7_t4b, z7_t5: their feet hung 0.04 to 0.15 H
-- above the pad for most of the cycle). Mutates and returns `mv`.
function Z.groundFeet(mv, geo, legs, lift, keepUp)
	for _, k in ipairs(mv.keys) do
		local pose = k.pose
		local ph = k.t / mv.length
		local body = pose.Body or Lib.rest()
		local function lowOf(g)
			local g3 = { boxes = { Body = { 0, 0, 10, 10, 0, 0 }, [g] = geo.boxes[g] } }
			for kk, v in pairs(geo) do if kk ~= "boxes" then g3[kk] = v end end
			local leg = pose[g] or {}
			return Lib.lowAt(g3, { Body = { p = { 0, 0, 0 }, r = body.r, s = body.s }, [g] = { r = leg.r, s = leg.s } })
		end
		local low, top = {}, -math.huge
		for _, g in ipairs(legs) do
			low[g] = lowOf(g)
			top = math.max(top, low[g])
		end
		for _, g in ipairs(legs) do
			local leg = pose[g] or {}
			local pp = leg.p or { 0, 0, 0 }
			pose[g] = { p = { pp[1], (top - low[g]) + lift(g, ph), pp[3] }, r = leg.r, s = leg.s }
		end
		pose.Body = { p = { 0, -top, 0 }, r = body.r, s = body.s }
		-- the groups in `keepUp` (the arms: they swing below the hips in a walk and the corner rule then lifts the whole Body, floating the feet) are drawn up until
		-- their lowest corner is on the pad
		for _, g in ipairs(keepUp or {}) do
			if geo.boxes[g] and pose[g] then
				local g3 = { boxes = { Body = { 0, 0, 10, 10, 0, 0 }, [g] = geo.boxes[g] } }
				for kk, v in pairs(geo) do if kk ~= "boxes" then g3[kk] = v end end
				local lo = Lib.lowAt(g3, pose)
				if lo < 0 then
					local pp = pose[g].p or { 0, 0, 0 }
					pose[g] = { p = { pp[1], pp[2] - lo, pp[3] }, r = pose[g].r, s = pose[g].s }
				end
			end
		end
	end
	return mv
end

return Z
