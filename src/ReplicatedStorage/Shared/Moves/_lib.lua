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
-- interp (M6-MO-1, optional): a key that poses `child` where `parent` is not keyed follows the parent's pose AT THAT TIME, interpolated in a straight line
-- between the parent's neighbouring keys (the parent at rest before its first key, holding after its last): a trailing part (the bunny's ear, the
-- stag's antlers) keyed at its own times then never loses the head it rides.
local function parentPoseAt(mv, parent, t)
	local prev, nxt
	for _, k in ipairs(mv.keys) do
		local pp = k.pose[parent]
		if pp then
			if k.t <= t + 1e-6 then
				prev = { t = k.t, p = pp.p or { 0, 0, 0 }, r = pp.r or { 0, 0, 0 } }
			elseif not nxt then
				nxt = { t = k.t, p = pp.p or { 0, 0, 0 }, r = pp.r or { 0, 0, 0 } }
			end
		end
	end
	if not prev and not nxt then
		return nil
	end
	if not prev then
		prev = { t = 0, p = { 0, 0, 0 }, r = { 0, 0, 0 } }
	end
	if not nxt then
		return { p = prev.p, r = prev.r }
	end
	local a = (t - prev.t) / math.max(nxt.t - prev.t, 1e-6)
	local p, r = {}, {}
	for i = 1, 3 do
		p[i] = prev.p[i] + (nxt.p[i] - prev.p[i]) * a
		r[i] = prev.r[i] + (nxt.r[i] - prev.r[i]) * a
	end
	return { p = p, r = r }
end

function Lib.followAll(set, geo, parent, child, interp)
	local seen = {}
	for _, mv in pairs(set) do
		if type(mv) == "table" and mv.keys and not seen[mv] then
			seen[mv] = true
			for _, k in ipairs(mv.keys) do
				local pp = k.pose[parent]
				if not pp and interp and k.pose[child] then
					pp = parentPoseAt(mv, parent, k.t)
				end
				if pp then
					k.pose[child] = Lib.follow(geo, parent, child, pp, k.pose[child] or {})
				end
			end
		end
	end
end

-- M6-MO-1 helpers (batch A) --------------------------------------------------------------------------------------------
-- 0 at contact, 1 at the peak, the two-bobs-a-cycle shape of bob2, lagging by `lag` of a cycle: the trailing part's bounce.
function Lib.lagBob(phase, lag)
	return 0.5 * (1 - math.cos(2 * TAU * (phase - (lag or 0))))
end

-- M6-G1: keys built from pieces (a strike + a gloat starting where the strike ends; a trailing part keyed beside the body's keys)
-- can key one group twice at one time, which makes its track's order depend on the sort (BossMoves; MovesM6 D2). This folds every
-- key at the same time into the first one inserted: the poses are unioned, a group already posed there keeps the earlier pose, and
-- the earlier key's ease stays (it is the ease INTO that time). Call it before Lib.sorted, in insertion order.
function Lib.mergeSameTime(keys)
	local out, at = {}, {}
	for _, k in ipairs(keys) do
		local tk = string.format("%.6f", k.t)
		local first = at[tk]
		if first then
			for g, p in pairs(k.pose) do
				if first.pose[g] == nil then
					first.pose[g] = p
				end
			end
		else
			local copy = { t = k.t, ease = k.ease, pose = table.clone(k.pose) }
			for f, v in pairs(k) do
				if copy[f] == nil then
					copy[f] = v
				end
			end
			at[tk] = copy
			table.insert(out, copy)
		end
	end
	return out
end

-- The attack and lastHeart pair a signature file returns. strikeFn(windup, endT) -> the keys of one strike (the creature's own);
-- gloatFn(t0) -> the keys of the 0.35 s gloat at t0 (a set's gloat). o.strike: the group that lands the blow; o.second: whether
-- there is a second beat (impact2At 0.12 s after the first); o.post(keys, impactT): a hook that edits the keys of both.
function Lib.attackPair(strikeFn, gloatFn, o)
	o = o or {}
	local a = { length = 0.45, impactAt = 0.21, strike = o.strike or "FistR", keys = Lib.sorted(Lib.mergeSameTime(strikeFn(0.15, 0.45))) }
	local k = strikeFn(0.2, 0.65)
	for _, key in ipairs(gloatFn(0.65)) do
		table.insert(k, key)
	end
	local l = { length = 1.0, impactAt = 0.26, strike = o.strike or "FistR", keys = Lib.sorted(Lib.mergeSameTime(k)) }
	if o.second then
		a.impact2At, l.impact2At = 0.33, 0.38
	end
	if o.post then
		o.post(a.keys, 0.21)
		o.post(l.keys, 0.26)
	end
	return { attack = a, lastHeart = l }
end

-- A wing or ear that flaps: from t0 to t1, a snapped alternation of +amp / -amp every `step` seconds (Quad, so each beat snaps).
-- `make(v)` -> the pose of the part at flap value v (+1 up, -1 down); the caller picks the groups and axes.
function Lib.flap(keys, t0, t1, step, make)
	local i, t = 0, t0
	while t <= t1 + 1e-6 do
		table.insert(keys, Lib.K(t, "Quad", make((i % 2 == 0) and 1 or -1)))
		i = i + 1
		t = t0 + i * step
	end
end

-- M6-MO-FIX-1 (G1 FAIL 3: the compass walk planted the foot CENTRE, so a turned foot box put its toe or heel 0.3 to 0.8 studs into the pad).
-- The lowest point of a foot group's box (geo.feet[g] = { x0, x1, y0, y1, z0, z1 } from the group's pivot) with the Body turned by bodyR (about the
-- feet: the Body's pivot) and the group posed by legPose (p then r about its pivot, as BossMoves writes Motor6D.Transform). Fractions of H.
local function poseCF(p, r)
	p, r = p or { 0, 0, 0 }, r or { 0, 0, 0 }
	return CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(rad(r[1]), rad(r[2]), rad(r[3]))
end
function Lib.footLow(geo, g, bodyR, legPose)
	local b = geo.feet[g]
	local cf = poseCF(nil, bodyR) * CFrame.new(vec(geo[g])) * poseCF(legPose and legPose.p, legPose and legPose.r)
	local lo = math.huge
	for _, x in ipairs({ b[1], b[2] }) do
		for _, y in ipairs({ b[3], b[4] }) do
			for _, z in ipairs({ b[5], b[6] }) do
				lo = math.min(lo, cf:PointToWorldSpace(Vector3.new(x, y, z)).Y)
			end
		end
	end
	return lo
end

-- Plant the feet of one walk pose (a pose table with Body.r and every foot group's r set; `lift[g]` = the swing lift that foot is meant to have, H).
-- The feet are rigid boxes turned about their hips, so a foot turned forward stands on its heel and one turned back on its toe, at different depths. The
-- Body is set so the SHALLOWER planted foot stands with its lowest corner on the pad, and every deeper foot is drawn up into the hip by the difference
-- (the leg's top hides inside the body: no gap), plus its own swing lift. So at every key: nothing is under the pad, every foot not swinging touches it.
-- Writes Body.p (y only; x and z stay 0) and each foot's p (y). Returns the Body's y.
function Lib.plantFeet(geo, pose, legs, lift)
	local bodyR = pose.Body and pose.Body.r
	local low, top = {}, -math.huge
	for _, g in ipairs(legs) do
		local lp = pose[g] or {}
		low[g] = Lib.footLow(geo, g, bodyR, { r = lp.r })
		top = math.max(top, low[g])
	end
	local by = math.huge
	for _, g in ipairs(legs) do
		local lp = pose[g] or {}
		local up = (top - low[g]) + ((lift and lift[g]) or 0)
		pose[g] = { p = { 0, up, 0 }, r = lp.r, s = lp.s }
		-- measured again with the lift on (the lift is along the turned Body's y): the Body's height puts the deepest unlifted point at 0
		by = math.min(by, Lib.footLow(geo, g, bodyR, pose[g]) - ((lift and lift[g]) or 0))
	end
	local b = pose.Body or {}
	pose.Body = { p = { 0, -by, 0 }, r = b.r, s = b.s }
	return -by
end

-- M6-CR-S2: THE CORNER RULE FOR EVERY MOVE (batch B and on). A creature whose _geo.lua row has `boxes` (each group's mesh box from its pivot, fractions of H,
-- x0 x1 y0 y1 z0 z1, measured from the FBX) is posed the way BossMoves poses it (Body = T(p) R(r) about the feet, its scale carrying the other pivots; a group =
-- Body x T(pivot) x T(p) R(r), its box scaled by its own s) and every key of every move is checked: where the lowest box corner would go under the pad, the
-- Body is raised by exactly that much at that key (a Body key is added at that time when the key has none, and a closing one where the move had no later
-- Body key). So no part sinks into the pad at any key; between keys the tracks interpolate as they did.
local function vec3(a, d)
	if a == nil then
		return d or Vector3.zero
	end
	return Vector3.new(a[1], a[2], a[3])
end
local function svec(s)
	if s == nil then
		return Vector3.one
	elseif type(s) == "number" then
		return Vector3.new(s, s, s)
	end
	return Vector3.new(s[1], s[2], s[3])
end

-- A group's pose at time t of a move, as BossMoves samples it but in straight lines (rest before its first key, eased from 0; held after its last).
function Lib.sampleAt(mv, g, t)
	local prev, nxt
	for _, k in ipairs(mv.keys) do
		local pp = k.pose[g]
		if pp then
			if k.t <= t + 1e-6 then
				prev = k
			elseif not nxt then
				nxt = k
			end
		end
	end
	local function parts(k)
		local pp = k.pose[g]
		return vec3(pp.p), vec3(pp.r), svec(pp.s)
	end
	if not prev and not nxt then
		return nil
	end
	local p0, r0, s0, t0
	if prev then
		p0, r0, s0 = parts(prev)
		t0 = prev.t
	else
		p0, r0, s0, t0 = Vector3.zero, Vector3.zero, Vector3.one, 0
	end
	if not nxt then
		return { p = { p0.X, p0.Y, p0.Z }, r = { r0.X, r0.Y, r0.Z }, s = { s0.X, s0.Y, s0.Z } }
	end
	local p1, r1, s1 = parts(nxt)
	local a = math.clamp((t - t0) / math.max(nxt.t - t0, 1e-6), 0, 1)
	local p, r, s = p0:Lerp(p1, a), r0:Lerp(r1, a), s0:Lerp(s1, a)
	return { p = { p.X, p.Y, p.Z }, r = { r.X, r.Y, r.Z }, s = { s.X, s.Y, s.Z } }
end

function Lib.poseAt(mv, t)
	local pose = {}
	local seen = {}
	for _, k in ipairs(mv.keys) do
		for g in pairs(k.pose) do
			if not seen[g] then
				seen[g] = true
				pose[g] = Lib.sampleAt(mv, g, t)
			end
		end
	end
	return pose
end

local function angles(r)
	r = r or { 0, 0, 0 }
	return CFrame.Angles(rad(r[1]), rad(r[2]), rad(r[3]))
end
-- The lowest box corner (fractions of H, from the pad) of the whole creature in one flat pose.
function Lib.lowAt(geo, pose)
	local B = geo.boxes
	local bp = pose.Body or {}
	local bodyCF = CFrame.new(vec3(bp.p)) * angles(bp.r)
	local bs = svec(bp.s)
	local lo = math.huge
	local function box(cf, b, s)
		for _, x in ipairs({ b[1], b[2] }) do
			for _, y in ipairs({ b[3], b[4] }) do
				for _, z in ipairs({ b[5], b[6] }) do
					local w = cf:PointToWorldSpace(Vector3.new(x * s.X, y * s.Y, z * s.Z)).Y
					if w < lo then
						lo = w
					end
				end
			end
		end
	end
	box(bodyCF, B.Body, bs)
	for g, b in pairs(B) do
		if g ~= "Body" and geo[g] then
			local gp = pose[g] or {}
			local cf = bodyCF * CFrame.new(vec3(geo[g]) * bs) * CFrame.new(vec3(gp.p)) * angles(gp.r)
			box(cf, b, svec(gp.s))
		end
	end
	return lo
end

-- A deep copy of a move (keys and pose tables), so a creature's lift never reaches a table another creature shares (the squat set is one table).
function Lib.copyMove(mv)
	local out = {}
	for k, v in pairs(mv) do
		out[k] = v
	end
	out.keys = {}
	for i, k in ipairs(mv.keys or {}) do
		local pose = {}
		for g, p in pairs(k.pose) do
			pose[g] = { p = p.p, r = p.r, s = p.s }
		end
		out.keys[i] = { t = k.t, ease = k.ease, pose = pose }
	end
	return out
end

-- Raise the Body wherever a key puts a corner under `floor` (fractions of H; default 0). Returns the move (edited in place: pass a copy of a shared one) and the
-- largest lift it made.
-- M6-CR-S2 (first run: the defeat's 85 degree flop dipped 0.03-0.07 H BETWEEN its keys, a turn interpolated as a chord): every pass samples the keys and
-- three points between each pair of key times; a low point between keys gets a Body key of its own. Up to four passes, until nothing is low.
-- M6-CR-S3: `under` (optional) = the base loop the move is ADDED to in play (BossMoves `combined`: p and r add, s multiplies), the fight guard: the lowest corner is
-- then the lowest over UNDER_PHASES phases of that loop with the move on top, so a hit that tips a tail down on top of the guard's raised tail never sums under the pad
-- (Cinder Newt's paddle 0.10 H, Comet Hound's streak 0.11 H, Flurry Fox's brush 0.04 H under it on hitPerfect / the wind-up before this).
Lib.UNDER_PHASES = 8 -- 8 phases: 4 left Orbit Jelly's last heart 0.032 H under the pad on a 16-phase check (8: every boxed creature within 0.006 H). Cost: a creature's first full build 115-290 ms in Studio (1 phase: up to 96 ms); Moves.warm spreads it
local function addPose(a, b)
	local out = {}
	for g, pa in pairs(a) do
		out[g] = pa
	end
	for g, pb in pairs(b) do
		local pa = out[g]
		if not pa then
			out[g] = pb
		else
			local ap, ar, as = pa.p or { 0, 0, 0 }, pa.r or { 0, 0, 0 }, svec(pa.s)
			local bp, br, bs = pb.p or { 0, 0, 0 }, pb.r or { 0, 0, 0 }, svec(pb.s)
			out[g] = { p = { ap[1] + bp[1], ap[2] + bp[2], ap[3] + bp[3] }, r = { ar[1] + br[1], ar[2] + br[2], ar[3] + br[3] }, s = { as.X * bs.X, as.Y * bs.Y, as.Z * bs.Z } }
		end
	end
	return out
end
Lib.addPose = addPose
-- `under` here is the list of the guard's poses at its UNDER_PHASES phases (sampled once per padSafe call). The move ALONE counts too (a fight move also plays on
-- the idle or with no base, and a hovering type's overlay must not lean on the guard's hover: MovesM6 E6 poses it alone)
local function lowWith(geo, pose, under)
	if not under then
		return Lib.lowAt(geo, pose)
	end
	local lo = Lib.lowAt(geo, pose)
	for _, up in ipairs(under) do
		lo = math.min(lo, Lib.lowAt(geo, addPose(pose, up)))
	end
	return lo
end
local padPass
-- M75-PERF F1 (scripter, 2026-12-03): `step` (optional; Moves.warm's budgeted yield) is called after every sampled time of every pass, so one
-- move's corner rule (up to 64 ms in Studio for z6_t2's guard overlays) is spread over frames too. The move is only edited after a pass's
-- sampling ends (no yield between the reads and the edit of one pass). A caller without `step` runs it in one call, as before.
function Lib.padSafe(mv, geo, floor, under, step)
	if not (geo and geo.boxes and mv and mv.keys) then
		return mv, 0
	end
	local total = 0
	local poses
	if under and under.keys then
		poses = {}
		for i = 0, Lib.UNDER_PHASES - 1 do
			table.insert(poses, Lib.poseAt(under, under.length * i / Lib.UNDER_PHASES))
		end
	end
	for _ = 1, 4 do
		local _, w = padPass(mv, geo, floor or 0, poses, step)
		total = math.max(total, w)
		if w == 0 then
			break
		end
	end
	return mv, total
end
padPass = function(mv, geo, floor, under, step)
	local times, at, keyT = {}, {}, {}
	for _, k in ipairs(mv.keys) do
		local tk = string.format("%.6f", k.t)
		if not at[tk] then
			at[tk] = true
			table.insert(keyT, k.t)
		end
	end
	table.sort(keyT)
	for i, t in ipairs(keyT) do
		table.insert(times, t)
		local t2 = keyT[i + 1]
		if t2 and t2 - t > 0.02 then
			for q = 1, 3 do
				table.insert(times, t + (t2 - t) * q / 4)
			end
		end
	end
	local lifts, worst = {}, 0
	for _, t in ipairs(times) do
		local lo = lowWith(geo, Lib.poseAt(mv, t), under)
		if lo < floor - 1e-4 then
			lifts[t] = { d = floor - lo, body = Lib.sampleAt(mv, "Body", t) }
			worst = math.max(worst, floor - lo)
		end
		if step then
			step()
		end
	end
	if worst == 0 then
		return mv, 0
	end
	local lastBodyT = -1
	for _, k in ipairs(mv.keys) do
		if k.pose.Body then
			lastBodyT = math.max(lastBodyT, k.t)
		end
	end
	local endPose = Lib.sampleAt(mv, "Body", mv.length) or Lib.rest()
	local added = false
	for t, L in pairs(lifts) do
		local host, first
		for _, k in ipairs(mv.keys) do
			if math.abs(k.t - t) < 1e-6 then
				first = first or k
				if k.pose.Body then
					host = k
				end
			end
		end
		local b = (host and host.pose.Body) or L.body or Lib.rest()
		local p = b.p or { 0, 0, 0 }
		local nb = { p = { p[1], p[2] + L.d, p[3] }, r = b.r, s = b.s }
		if host then
			host.pose.Body = nb
		elseif first then
			first.pose.Body = nb
		else
			table.insert(mv.keys, Lib.K(t, "Quad", { Body = nb })) -- a point between keys: a Body key of its own
		end
		if not host and t > lastBodyT then
			added = true
		end
	end
	-- a Body key added after the move's last Body key would hold the lift: close it where the move ends
	if added then
		local closer
		for _, k in ipairs(mv.keys) do
			if math.abs(k.t - mv.length) < 1e-6 then
				closer = k
			end
		end
		if closer and not closer.pose.Body then
			closer.pose.Body = endPose
		elseif not closer then
			table.insert(mv.keys, Lib.K(mv.length, "Quad", { Body = endPose }))
		end
	end
	Lib.sorted(mv.keys)
	return mv, worst
end

-- The floater's (and any hover's) base loop: every key that poses Body gets the Body height that puts the creature's lowest corner exactly `base` above the pad,
-- plus the bob the key carries (its authored Body y). Exact at the keys (a translation moves every corner alike).
function Lib.settle(mv, geo, base)
	for _, k in ipairs(mv.keys) do
		local b = k.pose.Body
		if b then
			local pose = Lib.poseAt(mv, k.t)
			pose.Body = b
			local lo = Lib.lowAt(geo, pose)
			local p = b.p or { 0, 0, 0 }
			local want = base + p[2]
			k.pose.Body = { p = { p[1], p[2] + (want - lo), p[3] }, r = b.r, s = b.s }
		end
	end
	return mv
end

-- Every move of a set made pad-safe (each table once; names sharing a table share the result). `skip`: names left alone (carryRock: on the player's head).
-- M6-CR-S3: `under` = the guard the fight overlays (Lib.FIGHT_OVERLAYS) are added to: those are made safe on top of it. A move named in both lists is done the stricter
-- way. The guard itself (and every other loop) is made safe on its own.
Lib.FIGHT_OVERLAYS = { hitGood = true, hitPerfect = true, hitBig = true, staggered = true, attack = true, lastHeart = true, enrageRoar = true,
	windup = true, strike = true, strikeLast = true, unwind = true }
-- M6-G2: `step` (optional) is called after each move is made safe (Moves.warm passes a one-frame wait, so a creature's first build is spread over frames).
function Lib.padSafeSet(set, geo, skip, under, step)
	local done = {}
	if under and under.keys then -- the guard first, on its own: the overlays are then made safe on the guard as it will play
		Lib.padSafe(under, geo, 0, nil, step)
		done[under] = true
		if step then
			step()
		end
	end
	for name, mv in pairs(set) do -- (the set is not changed while a step yields, so pairs is safe across the waits)
		if type(mv) == "table" and mv.keys and not (skip and skip[name]) and mv ~= under then
			if done[mv] == nil or (under and Lib.FIGHT_OVERLAYS[name] and done[mv] ~= "under") then
				Lib.padSafe(mv, geo, 0, (under and Lib.FIGHT_OVERLAYS[name] and not mv.suppressBase) and under or nil, step)
				done[mv] = (under and Lib.FIGHT_OVERLAYS[name]) and "under" or true
				if step then
					step()
				end
			end
		end
	end
	return set
end

-- Raise every key of a base loop that poses Body by `h` (the flyer's hover): returns the set.
function Lib.hoverBase(mv, h)
	for _, k in ipairs(mv.keys) do
		local b = k.pose.Body
		if b then
			local p = b.p or { 0, 0, 0 }
			k.pose.Body = { p = { p[1], p[2] + h, p[3] }, r = b.r, s = b.s }
		end
	end
	return mv
end

return Lib
