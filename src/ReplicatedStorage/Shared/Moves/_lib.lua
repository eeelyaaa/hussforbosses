--!nonstrict
-- Moves/_lib: helpers shared by the M2 body-type sets (tailed, swayer, biped) and their signatures.
-- Structure only: fractions of H, degrees, seconds. Not a move set (Moves.get never loads it).
--
-- The joints are flat (M1-09 / B11): every group's Motor6D hangs off Body, so a group does not inherit its parent's
-- turn. Where a group rides another (TailB on TailA, Head and the fists on Upper), the set is authored in the
-- natural way (the parent's turn, the child's own turn LOCAL to the parent) and `expand` turns it into flat poses:
-- the child gets the parent's rotation composed with its own, and the shift of its pivot as the parent turns about the
-- parent's pivot (from the creature's pivot fractions, `Geo`). Exact at the keys, a straight line between them.
local Lib = {}
local rad, deg = math.rad, math.deg

function Lib.rest()
	return { p = { 0, 0, 0 }, r = { 0, 0, 0 }, s = 1 }
end

function Lib.K(t, ease, pose)
	return { t = t, ease = ease, pose = pose }
end

function Lib.merge(a, b)
	for k, v in pairs(b) do
		a[k] = v
	end
	return a
end

function Lib.sorted(keys)
	table.sort(keys, function(a, b)
		return a.t < b.t
	end)
	return keys
end

local function vec(a)
	return a and Vector3.new(a[1], a[2], a[3]) or Vector3.zero
end

local function isZero(a)
	return a == nil or (a[1] == 0 and a[2] == 0 and a[3] == 0)
end

-- The flat pose of `child` while `parent` has pose pp (p, r) and the child's own local pose is cp (p, r, s).
function Lib.follow(geo, parent, child, pp, cp)
	local cr = cp.r or { 0, 0, 0 }
	if isZero(pp.r) then
		local p = vec(pp.p) + vec(cp.p)
		return { p = { p.X, p.Y, p.Z }, r = { cr[1], cr[2], cr[3] }, s = cp.s }
	end
	local U, c = vec(geo[parent]), vec(geo[child])
	local pr = pp.r
	local Rp = CFrame.Angles(rad(pr[1]), rad(pr[2]), rad(pr[3]))
	local Rc = CFrame.Angles(rad(cr[1]), rad(cr[2]), rad(cr[3]))
	local rel = c - U
	local pos = vec(pp.p) + (Rp * rel - rel) + Rp * vec(cp.p)
	local ex, ey, ez = (Rp * Rc):ToEulerAnglesXYZ()
	return { p = { pos.X, pos.Y, pos.Z }, r = { deg(ex), deg(ey), deg(ez) }, s = cp.s }
end

-- nest = { parent = "Upper", children = { "Head", "FistL", "FistR" } }. Every key (or a key at the same time) that
-- poses the parent gives each child its flat pose; a child posed where the parent is not is an authoring error.
function Lib.expand(keys, geo, nest)
	local function near(a, b)
		return math.abs(a - b) < 1e-6
	end
	local parentAt = function(t)
		for _, k in ipairs(keys) do
			if near(k.t, t) and k.pose[nest.parent] then
				return k.pose[nest.parent]
			end
		end
		return nil
	end
	for _, child in ipairs(nest.children) do
		for _, k in ipairs(keys) do
			local cp = k.pose[child]
			local pp = parentAt(k.t)
			if cp and not pp then
				error(("Moves: %s keyed at t=%.3f without %s (authoring error)"):format(child, k.t, nest.parent), 0)
			end
			if cp then
				k.pose[child] = Lib.follow(geo, nest.parent, child, pp, cp)
			end
		end
		for _, k in ipairs(keys) do
			if k.pose[nest.parent] and not k.pose[child] then
				local has = false
				for _, k2 in ipairs(keys) do
					if near(k2.t, k.t) and k2.pose[child] then
						has = true
					end
				end
				if not has then
					k.pose[child] = Lib.follow(geo, nest.parent, child, k.pose[nest.parent], {})
				end
			end
		end
	end
	return keys
end

-- Bob: n cycles of 1.2 s, Sine, Body up by amp H, Head the other way (half as much).
function Lib.bob(keys, amp, cycles)
	for c = 0, cycles - 1 do
		local t = c * 1.2
		table.insert(keys, Lib.K(t + 0.6, "Sine", { Body = { p = { 0, amp, 0 } }, Head = { p = { 0, -amp * 0.5, 0 } } }))
		table.insert(keys, Lib.K(t + 1.2, "Sine", { Body = Lib.rest(), Head = Lib.rest() }))
	end
end

-- One fist jab: out 0.08 H in 0.05 s, back in 0.08 s (the manager's rhythm; style guide section 5).
function Lib.jab(keys, group, t0)
	table.insert(keys, Lib.K(t0, "Quad", { [group] = Lib.rest() }))
	table.insert(keys, Lib.K(t0 + 0.05, "Quad", { [group] = { p = { 0, 0, -0.08 } } }))
	table.insert(keys, Lib.K(t0 + 0.13, "Quad", { [group] = Lib.rest() }))
end

function Lib.triplet(keys, t0)
	Lib.jab(keys, "FistL", t0)
	Lib.jab(keys, "FistR", t0 + 0.21)
	Lib.jab(keys, "FistL", t0 + 0.40)
end

-- The boss leans back 6 and dips 0.05 H, squashed (wind-up) then hops a step in and lands (impact). The squat
-- stomper's Body and Head keys (squat.lua _strike) without the jaw: windup is the wind-up length in seconds.
-- Returns keys for Body and Head only, from 0 to the impact hold end.
function Lib.strikeBody(windup)
	local ti = windup + 0.06
	local th = ti + 0.06
	local dip = {
		Body = { p = { 0, -0.05, 0 }, r = { 6, 0, 0 }, s = { 1.1, 0.88, 1.1 } },
		Head = { r = { 6, 0, 0 } },
	}
	local function copy(t)
		return { Body = { p = t.Body.p, r = t.Body.r, s = t.Body.s }, Head = { r = t.Head.r } }
	end
	local land = {
		Body = { p = { 0, 0, -0.2 }, s = { 1.08, 0.92, 1.08 } },
		Head = { r = { -3, 0, 0 } },
	}
	return {
		Lib.K(0, "Quad", { Body = Lib.rest(), Head = Lib.rest() }),
		Lib.K(windup - 0.05, "Quad", copy(dip)),
		Lib.K(windup, "Quad", copy(dip)),
		Lib.K(windup + 0.03, "Quad", { Body = { p = { 0, 0.05, -0.1 }, r = { -2, 0, 0 }, s = { 0.98, 1.04, 0.98 } } }),
		Lib.K(ti, "Back", copy(land)),
		Lib.K(th, "Quad", copy(land)),
	}
end

-- Carry rock (every boss): leans back 8 degrees and rocks 4 degrees each way on a 1.0 s stride. Nothing else moves.
function Lib.carryRock()
	return {
		length = 1.0,
		loop = true,
		keys = {
			Lib.K(0.25, "Sine", { Body = { r = { 8, 0, 4 } } }),
			Lib.K(0.5, "Sine", { Body = { r = { 8, 0, 0 } } }),
			Lib.K(0.75, "Sine", { Body = { r = { 8, 0, -4 } } }),
			Lib.K(1.0, "Sine", { Body = { r = { 8, 0, 0 } } }),
		},
	}
end

-- M3-F2-1 / F3-1 ------------------------------------------------------------------------------------------------------
-- A sampled loop of length 1.0: n segments, Linear between keys, fn(phase) -> the pose table at that phase (0 to 1; the
-- value at 1 must equal the value at 0, which any periodic formula does). Walk cycles are authored as formulas.
function Lib.cycle(n, fn)
	local keys = {}
	for i = 0, n do
		keys[#keys + 1] = Lib.K(i / n, "Linear", fn(i / n))
	end
	return keys
end

local TAU = 2 * math.pi
function Lib.sin(phase, k, lag) -- sin of k turns per cycle, lagging by `lag` of a cycle
	return math.sin(TAU * (k * phase - (lag or 0)))
end
function Lib.cos(phase, k)
	return math.cos(TAU * k * phase)
end
-- 0 at contact (phase 0, 0.5), 1 at the two peaks of a step (phase 0.25, 0.75): the up and down of one stride.
function Lib.bob2(phase)
	return 0.5 * (1 - math.cos(2 * TAU * phase))
end

-- The head-turn of `notice`: a hop of 0.05 H, the head(s) turned to Settings.NOTICE_YAW (BossMoves scales that to the
-- player's direction with opts.ryScale), held 1.2 s, looked back. `groups` are the groups that turn ("Head", and "Sig" on a
-- squat body, whose jaw shares the hinge); `extra` merges into every key (the swayer keys Upper so Head can be expanded).
function Lib.noticeKeys(groups, extra)
	local function pose(r, body)
		local p = { Body = body }
		for _, g in ipairs(groups) do
			p[g] = { r = { 0, r, 0 } }
		end
		if extra then
			for g, v in pairs(extra) do
				p[g] = v
			end
		end
		return p
	end
	return {
		Lib.K(0, "Quad", pose(0, Lib.rest())),
		Lib.K(0.12, "Quad", { Body = { p = { 0, 0.05, 0 } } }),
		Lib.K(0.25, "Quad", pose(70, nil)),
		Lib.K(0.25, "QuadIn", { Body = Lib.rest() }),
		Lib.K(1.45, "Sine", pose(70, nil)),
		Lib.K(1.7, "Sine", pose(0, nil)),
	}
end

-- The enrage roar, 0.5 s: Body squeezes then swells, Head throws back 20. Type-specific keys are appended by the caller.
function Lib.roarKeys()
	return {
		Lib.K(0, "Quad", { Body = Lib.rest(), Head = Lib.rest() }),
		Lib.K(0.1, "Quad", { Body = { s = { 0.95, 1.06, 0.95 } }, Head = { r = { 20, 0, 0 } } }),
		Lib.K(0.3, "Quad", { Body = { s = { 1.04, 1.04, 1.04 } }, Head = { r = { 20, 0, 0 } } }),
		Lib.K(0.45, "Quad", { Head = { r = { 20, 0, 0 } } }),
		Lib.K(0.5, "Back", { Body = Lib.rest(), Head = Lib.rest() }),
	}
end

-- A look-around, 2.4 s: Head 0, -35 at 0.5, held to 1.0, +35 at 1.7, 0 at 2.4; Body turns with it (-8 / +8). `groups` turn like
-- the head (Sig on a squat body); `extra(sign)` adds a type-specific pose at each key (the tailed tail's sway, the swayer's Upper).
function Lib.lookKeys(groups, extra)
	local function pose(h, b)
		local p = { Body = { r = { 0, b, 0 } } }
		for _, g in ipairs(groups) do
			p[g] = { r = { 0, h, 0 } }
		end
		if extra then
			for g, v in pairs(extra(h)) do
				p[g] = v
			end
		end
		return p
	end
	return {
		Lib.K(0, "Sine", pose(0, 0)),
		Lib.K(0.5, "Sine", pose(-35, -8)),
		Lib.K(1.0, "Sine", pose(-35, -8)),
		Lib.K(1.7, "Sine", pose(35, 8)),
		Lib.K(2.4, "Sine", pose(0, 0)),
	}
end

-- M5-F-4 (P3): the counter reaction. `hit` is a body type's hitBig. The boss reels: it takes the big hit's peak pose
-- (knocked a step back, tilted, fists dropped, head thrown back), holds it a little further back and looser for `holdT`
-- seconds with a slow wobble, then recovers with Back at `endT`. Every group the hitBig poses is keyed, so the recovery
-- goes back to the group's own final pose (a tail's guard angle, not zero). The lift that keeps the tilted rear out of the
-- pad comes with the peak pose, so nothing sinks or clips while it is held.
function Lib.stagger(hit, o)
	o = o or {}
	local peakT, holdT, endT = o.peakT or 0.06, o.holdT or 0.5, o.endT or 0.7
	local keys, peak, final = {}, {}, {}
	for _, k in ipairs(hit.keys) do
		for g, p in pairs(k.pose) do
			final[g] = p
		end
		if k.t <= peakT + 1e-6 then
			local pose = {}
			for g, p in pairs(k.pose) do
				if g == "Body" and o.lift and k.t > 0.01 and p.r and p.r[1] > 0 then
					-- a body type whose big hit has no lift of its own (the squat): lift it so the tilted rear is not in the pad
					local pp = p.p or { 0, 0, 0 }
					p = { p = { pp[1], math.max(pp[2], o.lift), pp[3] }, r = p.r, s = p.s }
				end
				pose[g] = p
				peak[g] = p
			end
			table.insert(keys, { t = k.t, ease = k.ease, pose = pose })
		end
	end
	local hold, mid, out = {}, {}, {}
	for g, p in pairs(peak) do
		hold[g], mid[g], out[g] = p, p, final[g] or Lib.rest()
	end
	local b = peak.Body
	if b then
		local bp, br = b.p or { 0, 0, 0 }, b.r or { 0, 0, 0 }
		-- o.holdLift (M5 W1-FIX, G1 FightBackFx z3_t3): raise the reeling body this fraction of H, for a body type whose tilt
		-- and squash put a corner into the pad (the swayer: 0.27 studs at H 6.8)
		local lift = o.holdLift or 0
		mid.Body = { p = { bp[1], bp[2] + lift, bp[3] * 1.25 }, r = { br[1], br[2], br[3] - 2 }, s = { 1.06, 0.94, 1.06 } }
		hold.Body = { p = { bp[1], bp[2] + lift, bp[3] * 1.5 }, r = { br[1], br[2], br[3] + 2 }, s = { 1.04, 0.96, 1.04 } }
	end
	table.insert(keys, Lib.K((peakT + holdT) * 0.5, "Sine", mid))
	table.insert(keys, Lib.K(holdT, "Sine", hold))
	-- o.outEase (M5 W1-FIX, G1 FightBackFx z3_t3): the recovery's ease; "Back" overshoots past rest, which sank the swayer's
	-- tilted body 0.21-0.27 studs into the pad on the way back up
	table.insert(keys, Lib.K(endT, o.outEase or "Back", out))
	return { length = endT, flashAt = 0, reel = true, keys = Lib.sorted(keys) }
end

-- A group that rides another (the bag boss's hook on its head, which rides the upper body) after `expand` made the parent
-- flat: every key that poses `parent` gives `child` its flat pose from the parent's and the child's own local pose.
-- Run once per move table (several names may share one table).
function Lib.followAll(set, geo, parent, child)
	local seen = {}
	for _, mv in pairs(set) do
		if type(mv) == "table" and mv.keys and not seen[mv] then
			seen[mv] = true
			for _, k in ipairs(mv.keys) do
				local pp = k.pose[parent]
				if pp then
					k.pose[child] = Lib.follow(geo, parent, child, pp, k.pose[child] or {})
				end
			end
		end
	end
end

return Lib
