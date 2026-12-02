--!nonstrict
-- BossMoves: plays a boss's moves (m1-contract.md section H; style guide section 5). Client-side dressing only: it
-- reads events and never waits on, gates or touches the ring (it never yields).
--
--   BossMoves.play(model, name, opts?)  an overlay move (hit, attack, lastHeart, gloat, defeat). A new play cuts a
--                                       running one and starts from its first frame. When it ends the loop under it
--                                       (guard / idle) carries on; with none, the rest pose is restored.
--                                       opts.perfect (hitBig goes further), opts.onImpact(), opts.onDone(), opts.onWindup()
--                                       (M3: the start of an attack's wind-up), opts.speed, opts.hopTo (Vector3, defeat: where
--                                       the hop onto the head lands), opts.ryScale (multiplies every r.y, `notice`).
--                                       A loop move name given to play is the same as loop.
--   BossMoves.loop(model, name, opts?)  the base loop (guard, idle, halfIdle, carryRock, walk) at a random phase (opts.phase
--                                       in seconds, opts.speed a multiplier). Asking for the one already running does
--                                       nothing, so Fight can ask for guard again without a pop. M3: opts.crossfade = true
--                                       keeps the loop it replaces sampling 1 -> 0 over Settings.CROSSFADE while the new one
--                                       goes 0 -> 1. A loop("halfIdle") is a placed boss: it is registered for the pad extras,
--                                       `notice` and `cheer` unless opts.pad == false.
--   M5-F-4 (P3, fights that fight back): BossMoves.windup(model, seconds, opts?) plays the derived `windup` so its raised pose lands
--                                       exactly `seconds` from now (the server's strikeAt); BossMoves.strike(model, opts?) is the blow
--                                       from that pose (opts.last: the last heart's); play(model, "staggered") is the counter reaction;
--                                       play(model, "unwind") lowers a held wind-up; BossMoves.setTint(model, color?, a?) the red tint.
--                                       Moves/init.lua `resolve` derives windup / strike / strikeLast / unwind from each creature's attack.
--   BossMoves.stop(model)               cut everything and put the model back at its exact rest pose.
--   BossMoves.isPlaying(model, name?)   any move (or the named one) is running or holding.
--   BossMoves.current(model)            -> base name, overlay name
--   BossMoves.startPadIdle(model)       loop(model, "idle")
--   BossMoves.setSpeed(model, x)        the base loop's speed (carry rock follows the run)
--   M3-F2-1 / F3-1 (team/requirements/m3-boss-motion-and-auras.md, "Interface (agreed)"):
--   BossMoves.onMove                    signal: :Connect(function(boss, moveName, phase)) with phase start, windup, impact, impact2,
--                                       beat, step, end
--   BossMoves.walk(model, speed, heading, opts?)   the roam client, every tick: the walk loop at the stride that matches `speed`,
--                                       and the visual turn-to-face towards `heading`
--   BossMoves.stopWalk(model, opts?)    crossfade the walk into idle
--   BossMoves.place(model, targetCF)    stand the model (with its pose on) at targetCF (BossVisuals.place's technique)
--   BossMoves.strikeGroup(model, name)  the group that lands the blow of an attack move
--   BossMoves.setEnraged(model, on)     base loop speed x Settings.ENRAGE_SPEED
--   BossMoves.cheer()                   the income collect: placed bosses near the camera cheer, staggered
--   BossMoves.report(), setQuality(n), setFocus(posOrFn), init()
--
-- B11 (TEAM CALL, animator-vfx, M1-09): moves play on Motor6D.Transform of each non-root group's joint (Part0 =
-- Body, Part1 = the group, C1 = CFrame.new(-pivotInGroup), identity rotations, so Transform = identity is the rest
-- pose and a Transform rotation turns the group about its pivot). The root group, Body, is the whole model: it moves
-- as Body.CFrame (rest pivot x pose); Body.PivotOffset must put the pivot at the middle of the feet. Scale is
-- MeshPart.Size scaled about the pivot with the position corrected, because a joint cannot scale; a Body scale also
-- carries every other group's pivot with it (they scale about the feet).
-- Cost: one Heartbeat connection while anything plays; a move allocates CFrames per frame and no tables. M3: the ambient loops
-- (walk, idle, halfIdle) and the pad extras update at 30 / 15 Hz (Settings), only within range of the camera, nearest first, at
-- most Settings.WALK_MAX walkers; what is out of range slides in its rest pose. Fight moves run every frame, always.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Moves = require(ReplicatedStorage.Shared.Moves)
local Settings = require(ReplicatedStorage.Shared.Moves.Settings)
local Skin = require(ReplicatedStorage.Shared.Skin)
local TestHooks = require(ReplicatedStorage.Shared.TestHooks)

local BossMoves = {}

local FLASH_LEN = 0.05
local GROUPS = Moves.GROUPS
local rad = math.rad
local STYLE = {
	Quad = Enum.EasingStyle.Quad, QuadIn = Enum.EasingStyle.Quad, Back = Enum.EasingStyle.Back,
	Sine = Enum.EasingStyle.Sine, Linear = Enum.EasingStyle.Linear,
}
local AMBIENT_LOOP = { walk = true, idle = true, halfIdle = true }
local AMBIENT_OVERLAY = { pad1 = true, pad2 = true, pad3 = true, pad4 = true, notice = true, cheer = true }
local PAD_NAME = { pad1 = true, pad2 = true, pad3 = true, pad4 = true }

local states = setmetatable({}, { __mode = "k" })
local active = {} -- state -> true while a runner is still advancing
local conn

-- Signal ------------------------------------------------------------------------------------------------------------
-- onMove:Connect(function(boss, moveName, phase)) -> { Disconnect }. Synchronous; a listener's error is warned, never thrown.
local listeners = {}
local onMove = {}
function onMove:Connect(fn)
	local entry = { fn = fn }
	table.insert(listeners, entry)
	return {
		Disconnect = function()
			entry.fn = nil
		end,
	}
end
BossMoves.onMove = onMove

local function emit(model, name, phase)
	local n = #listeners
	if n == 0 then
		return
	end
	local dead = false
	for i = 1, n do
		local e = listeners[i]
		if e.fn then
			local ok, err = pcall(e.fn, model, name, phase)
			if not ok then
				warn(("BossMoves.onMove %s %s: %s"):format(tostring(name), tostring(phase), tostring(err)))
			end
		else
			dead = true
		end
	end
	if dead then
		for i = #listeners, 1, -1 do
			if not listeners[i].fn then
				table.remove(listeners, i)
			end
		end
	end
end

local function ease(alpha, name)
	if name == "Linear" then
		return alpha
	end
	local dir = (name == "Sine") and Enum.EasingDirection.InOut or (name == "QuadIn" and Enum.EasingDirection.In or Enum.EasingDirection.Out)
	return TweenService:GetValue(alpha, STYLE[name], dir)
end

-- Compile a move once: per group, the keys it appears in, flattened.
local compiled = setmetatable({}, { __mode = "k" })
local function compile(move)
	local c = compiled[move]
	if c then
		return c
	end
	c = {}
	for _, g in ipairs(GROUPS) do
		local track = {}
		for _, k in ipairs(move.keys or {}) do
			local pose = k.pose[g]
			if pose then
				local p, r, s = pose.p, pose.r, pose.s
				local sx, sy, sz = 1, 1, 1
				if type(s) == "number" then
					sx, sy, sz = s, s, s
				elseif s then
					sx, sy, sz = s[1], s[2], s[3]
				end
				table.insert(track, {
					t = k.t, ease = k.ease,
					px = p and p[1] or 0, py = p and p[2] or 0, pz = p and p[3] or 0,
					rx = r and r[1] or 0, ry = r and r[2] or 0, rz = r and r[3] or 0,
					sx = sx, sy = sy, sz = sz,
				})
			end
		end
		if #track > 0 then
			c[g] = track
		end
	end
	compiled[move] = c
	return c
end

-- Sample a group's track at time tt: returns px,py,pz,rx,ry,rz,sx,sy,sz (deviation from rest; scale 1 = rest).
local function sampleTrack(track, tt)
	local n = #track
	local first = track[1]
	if tt <= first.t then
		if first.t <= 0 then
			return first.px, first.py, first.pz, first.rx, first.ry, first.rz, first.sx, first.sy, first.sz
		end
		local a = ease(tt / first.t, first.ease)
		return first.px * a, first.py * a, first.pz * a, first.rx * a, first.ry * a, first.rz * a,
			1 + (first.sx - 1) * a, 1 + (first.sy - 1) * a, 1 + (first.sz - 1) * a
	end
	for i = 1, n - 1 do
		local k0, k1 = track[i], track[i + 1]
		if tt < k1.t and tt >= k0.t then
			local a = ease((tt - k0.t) / (k1.t - k0.t), k1.ease)
			return k0.px + (k1.px - k0.px) * a, k0.py + (k1.py - k0.py) * a, k0.pz + (k1.pz - k0.pz) * a,
				k0.rx + (k1.rx - k0.rx) * a, k0.ry + (k1.ry - k0.ry) * a, k0.rz + (k1.rz - k0.rz) * a,
				k0.sx + (k1.sx - k0.sx) * a, k0.sy + (k1.sy - k0.sy) * a, k0.sz + (k1.sz - k0.sz) * a
		end
	end
	local last = track[n]
	return last.px, last.py, last.pz, last.rx, last.ry, last.rz, last.sx, last.sy, last.sz
end

-- Quality, focus, camera ---------------------------------------------------------------------------------------------
local levelOverride, levelCache
function BossMoves.setQuality(n: number?) -- 1 phone, 2 mid, 3 high; nil releases
	levelOverride = n
end
local function level(): number
	if levelOverride then
		return levelOverride
	end
	local okHook, h = pcall(TestHooks.get, "FxQuality") -- Studio only (BossFx's hook: 0..3 pins the level; 0 counts as 1 here)
	if okHook and type(h) == "number" and h >= 0 and h <= 3 then
		return math.max(1, math.floor(h))
	end
	if not levelCache then
		levelCache = Settings.level()
	end
	return levelCache
end

local focusOverride
function BossMoves.setFocus(f) -- a Vector3, or a function returning one; nil gives the camera back. For checks (no camera on a server).
	focusOverride = f
end
local function camInfo()
	if focusOverride ~= nil then
		local p = focusOverride
		if type(p) == "function" then
			p = p()
		end
		return p, nil, nil
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return nil, nil, nil
	end
	local cf = cam.CFrame
	return cf.Position, cf.LookVector, cam.FieldOfView
end

-- State -------------------------------------------------------------------------------------------------------
local function initState(model)
	local body = model.PrimaryPart or model:FindFirstChild("Body", true)
	if not body then
		warn("BossMoves: " .. model:GetFullName() .. " has no Body")
		return nil
	end
	local st = {
		model = model, body = body,
		H = model:GetAttribute("H") or 4,
		bodyType = Moves.trueType(model:GetAttribute("BodyType") or 2, model:GetAttribute("CreatureId")), -- MOVES-TAILED-1
		creatureId = model:GetAttribute("CreatureId"),
		restCF = body.CFrame,
		restPivot = body:GetPivot(),
		groups = {},
		base = nil, overlay = nil, flashEnd = nil, prev = nil,
		xfT0 = 0, xfLen = 0, xfW = 1,
		nextAt = 0, hz = nil, cull = false, dist = 0, updates = 0,
		yawLag = 0, roll = 0, track = false, enraged = false,
	}
	local restPivotInv = st.restPivot:Inverse()
	st.bodyCentre = (restPivotInv * body.CFrame).Position -- the Body part's centre from the pivot (the feet)
	for _, name in ipairs(GROUPS) do
		local part = model:FindFirstChild(name, true)
		if part and part:IsA("BasePart") then
			local g = { name = name, part = part, restSize = part.Size, restColor = part.Color, restMaterial = part.Material, sized = false }
			if part == body then
				g.cOff = (restPivotInv * body.CFrame).Position -- where the part's centre sits from the pivot
			else
				for _, d in ipairs(model:GetDescendants()) do
					if d:IsA("Motor6D") and d.Part1 == part then
						g.joint = d
						break
					end
				end
				if not g.joint then
					warn("BossMoves: no Motor6D for " .. name .. " in " .. model:GetFullName())
				else
					g.cOff = g.joint.C1:Inverse().Position
					-- the group's pivot, where it rests, from the Body's pivot (for a Body scale)
					-- M2-22 fix: the joint hangs off the Body PART, whose centre already moves by (scale-1) x its own offset from the feet when the
					-- Body is scaled, so the extra shift a pivot needs is (scale-1) x (its offset from the feet MINUS the Body centre's). Without the
					-- subtraction a squash dragged every group down by (1-sy) x the Body centre height (0.9 stud on Ember Drake, 0.14 on the frog).
					g.pivotFromBody = (restPivotInv * (body.CFrame * g.joint.C0)).Position - st.bodyCentre
				end
			end
			if part == body or g.joint then
				st.groups[name] = g
			end
		end
	end
	return st
end

local function setFlash(st, on)
	for _, g in pairs(st.groups) do
		if on then
			g.part.Material = Enum.Material.Neon
			local c = Skin.get("Tokens.colors.white")
			if c then
				g.part.Color = c
			end
		else
			g.part.Color = g.restColor
			g.part.Material = g.restMaterial
		end
	end
	st.flashEnd = on and (os.clock() + FLASH_LEN) or nil
end

local function restore(st)
	if st.flashEnd then
		setFlash(st, false)
	end
	for _, g in pairs(st.groups) do
		if g.joint then
			g.joint.Transform = CFrame.identity
		end
		if g.sized then
			g.part.Size = g.restSize
			g.sized = false
		end
	end
	-- M5 W1-FIX: a placed model is restored where it stands (st.place), upright and in its rest pose; only an unplaced one goes
	-- back to its rest CFrame (a pooled roamer used to jump back to where its state began)
	st.body.CFrame = if st.place then st.place * st.restPivot:Inverse() * st.restCF else st.restCF
	st.raw = nil
end

local function release(st)
	active[st] = nil
	states[st.model] = nil
	if next(active) == nil and conn then
		conn:Disconnect()
		conn = nil
	end
end

-- Apply the pose of both layers at `now`.
local function layerSample(r, gname, now)
	if not r then
		return nil
	end
	local track = r.tracks[gname]
	if not track then
		return nil
	end
	local move = r.move
	local tt = (now - r.t0) * r.speed + r.phase
	if move.loop then
		tt = tt % move.length
	elseif tt > move.length then
		tt = move.length
	end
	local px, py, pz, rx, ry, rz, sx, sy, sz = sampleTrack(track, tt)
	local ps = r.pscale
	if ps ~= 1 then
		px, py, pz, rx, ry, rz = px * ps, py * ps, pz * ps, rx * ps, ry * ps, rz * ps
	end
	local rys = r.ryScale
	if rys then
		ry = ry * rys
	end
	local bl, el
	if r.fadeIn then
		bl, el = r.fadeIn, now - r.born -- a loop coming in from rest (crossfade with nothing under it): real seconds
	elseif not r.noBlend then
		bl, el = move.blendIn, (now - r.born) * r.speed
	end
	if bl and el < bl then
		local w = ease(el / bl, "Quad")
		px, py, pz, rx, ry, rz = px * w, py * w, pz * w, rx * w, ry * w, rz * w
		sx, sy, sz = 1 + (sx - 1) * w, 1 + (sy - 1) * w, 1 + (sz - 1) * w
	end
	return px, py, pz, rx, ry, rz, sx, sy, sz
end

-- The base layer, crossfading from the loop it replaced while st.prev is set (weights w and 1 - w; a layer with no track for the
-- group counts as the rest pose).
local function baseSample(st, base, gname, now)
	if not base then
		return nil
	end
	local prev = st.prev
	if not prev then
		return layerSample(base, gname, now)
	end
	local a1, a2, a3, a4, a5, a6, a7, a8, a9 = layerSample(base, gname, now)
	local b1, b2, b3, b4, b5, b6, b7, b8, b9 = layerSample(prev, gname, now)
	if not a1 and not b1 then
		return nil
	end
	if not a1 then
		a1, a2, a3, a4, a5, a6, a7, a8, a9 = 0, 0, 0, 0, 0, 0, 1, 1, 1
	end
	if not b1 then
		b1, b2, b3, b4, b5, b6, b7, b8, b9 = 0, 0, 0, 0, 0, 0, 1, 1, 1
	end
	local w = st.xfW
	local u = 1 - w
	return a1 * w + b1 * u, a2 * w + b2 * u, a3 * w + b3 * u, a4 * w + b4 * u, a5 * w + b5 * u, a6 * w + b6 * u,
		a7 * w + b7 * u, a8 * w + b8 * u, a9 * w + b9 * u
end

local function combined(st, base, ov, gname, now)
	local a1, a2, a3, a4, a5, a6, a7, a8, a9 = baseSample(st, base, gname, now)
	local b1, b2, b3, b4, b5, b6, b7, b8, b9 = layerSample(ov, gname, now)
	if not a1 and not b1 then
		return 0, 0, 0, 0, 0, 0, 1, 1, 1
	elseif not a1 then
		return b1, b2, b3, b4, b5, b6, b7, b8, b9
	elseif not b1 then
		return a1, a2, a3, a4, a5, a6, a7, a8, a9
	end
	return a1 + b1, a2 + b2, a3 + b3, a4 + b4, a5 + b5, a6 + b6, a7 * b7, a8 * b8, a9 * b9
end

local function apply(st, now)
	local base = st.base
	local ov = st.overlay
	if ov and ov.move.suppressBase then
		base = nil
	end
	if st.prev then
		local w = (now - st.xfT0) / st.xfLen
		if w >= 1 then
			st.prev, st.xfW = nil, 1
		else
			st.xfW = w * w * (3 - 2 * w)
		end
	end
	local H = st.H
	local sbx, sby, sbz = 1, 1, 1
	local bodyg = st.groups.Body
	-- Body first (its scale moves every other group's pivot)
	if bodyg then
		local px, py, pz, rx, ry, rz, sx, sy, sz = combined(st, base, ov, "Body", now)
		sbx, sby, sbz = sx, sy, sz
		-- the visual turn-to-face: the roam client stands the model at the clock's heading, this is how far the drawn boss lags it
		ry, rz = ry + st.yawLag, rz + st.roll
		local pivotCF = st.restPivot * CFrame.new(px * H, py * H, pz * H) * CFrame.Angles(rad(rx), rad(ry), rad(rz))
		-- the hop onto the head: a world-space slide over the move's hop window
		if ov and ov.hopTo and ov.move.hopWindow then
			local w0, w1 = ov.move.hopWindow[1], ov.move.hopWindow[2]
			local el = (now - ov.t0) * ov.speed
			local a = math.clamp((el - w0) / (w1 - w0), 0, 1)
			if a > 0 then
				a = ease(a, "Back")
				pivotCF = CFrame.new((ov.hopTo - st.restPivot.Position) * a) * pivotCF
			end
		end
		local c = bodyg.cOff
		-- M5 W1-FIX: the pose is written where the model STANDS (st.place, BossMoves.place), not at the rest pivot it was started at.
		-- Before, this Heartbeat write put the Body back at the rest pivot (77 studs behind a walking roamer, measured) and the next
		-- RenderStepped's place() moved it again: the tag (adorned to the Body) and any read between the two saw the wrong spot.
		local raw = pivotCF * CFrame.new(c.X * sx, c.Y * sy, c.Z * sz)
		st.raw = raw
		st.body.CFrame = if st.place then st.place * st.restPivot:Inverse() * raw else raw
		if sx ~= 1 or sy ~= 1 or sz ~= 1 or bodyg.sized then
			local rs = bodyg.restSize
			st.body.Size = Vector3.new(rs.X * sx, rs.Y * sy, rs.Z * sz)
			bodyg.sized = sx ~= 1 or sy ~= 1 or sz ~= 1
		end
	end
	for _, name in ipairs(GROUPS) do
		local g = st.groups[name]
		if g and g.joint then
			local px, py, pz, rx, ry, rz, sx, sy, sz = combined(st, base, ov, name, now)
			local pb = g.pivotFromBody
			local tx = px * H + (sbx - 1) * pb.X
			local ty = py * H + (sby - 1) * pb.Y
			local tz = pz * H + (sbz - 1) * pb.Z
			local c = g.cOff
			g.joint.Transform = CFrame.new(tx, ty, tz) * CFrame.Angles(rad(rx), rad(ry), rad(rz))
				* CFrame.new((sx - 1) * c.X, (sy - 1) * c.Y, (sz - 1) * c.Z)
			if sx ~= 1 or sy ~= 1 or sz ~= 1 or g.sized then
				local rs = g.restSize
				g.part.Size = Vector3.new(rs.X * sx, rs.Y * sy, rs.Z * sz)
				g.sized = sx ~= 1 or sy ~= 1 or sz ~= 1
			end
		end
	end
end

local function finishOverlay(st, now)
	local ov = st.overlay
	local done = ov.opts and ov.opts.onDone
	if ov.move.final == "hold" then
		ov.held = true
	else
		st.overlay = nil
	end
	emit(st.model, ov.name, "end")
	if done then
		local ok, err = pcall(done)
		if not ok then
			warn("BossMoves onDone: " .. tostring(err))
		end
	end
	if st.overlay == nil and st.base == nil then
		restore(st)
		release(st)
	elseif st.overlay and st.overlay.held and st.base == nil then
		active[st] = nil -- nothing left to advance
		if next(active) == nil and conn then
			conn:Disconnect()
			conn = nil
		end
	end
end

-- Turning to face ----------------------------------------------------------------------------------------------------
local function wrap(a: number): number
	return (a + 180) % 360 - 180
end

local function updateTurn(st, dt)
	if not (st.drawn and st.target) then
		return
	end
	local diff = wrap(st.target - st.drawn) -- positive = a left turn (counter-clockwise from above)
	local rate = (st.H <= Settings.TURN_BIG_H) and Settings.TURN_RATE.small or Settings.TURN_RATE.big
	local step = math.clamp(diff * Settings.TURN_FOLLOW * dt, -rate * dt, rate * dt)
	if math.abs(step) > math.abs(diff) then
		step = diff
	end
	st.drawn = wrap(st.drawn + step)
	diff = wrap(st.target - st.drawn)
	st.yawLag = -diff
	st.roll = Settings.TURN_ROLL * math.clamp(diff / 90, -1, 1)
	if math.abs(diff) < 0.2 and (st.walkSpeed or 0) <= 0.05 then
		st.track, st.yawLag, st.roll = false, 0, 0 -- turned: no more bookkeeping for a boss standing still
	end
end

-- Loops --------------------------------------------------------------------------------------------------------------
local function newRunner(move, opts, now)
	opts = opts or {}
	local ps = (opts.perfect and move.perfectScale) or 1
	return {
		move = move, tracks = compile(move), t0 = now, born = now, speed = opts.speed or 1, phase = opts.phase or 0,
		pscale = ps, opts = opts, hopTo = opts.hopTo, ryScale = opts.ryScale, beat = 1,
	}
end

local function ensureConn(st)
	active[st] = true
	if not conn then
		conn = RunService.Heartbeat:Connect(function()
			BossMoves._step()
		end)
	end
end

local function padRegister(st, now)
	if st.pad then
		return
	end
	st.pad = {
		nextAt = now + Settings.PAD_GAP[1] + math.random() * (Settings.PAD_GAP[2] - Settings.PAD_GAP[1]) + math.random() * Settings.PAD_GAP[2],
		bag = {}, last = 0, noticeAt = -1e9,
	}
end

local function startLoop(st, name, opts)
	local move = Moves.resolve(st.bodyType, st.creatureId, name)
	if not move or not move.loop then
		warn("BossMoves.loop: no loop move " .. tostring(name))
		return false
	end
	if st.base and st.base.move == move then
		return true
	end
	opts = opts or {}
	local now = os.clock()
	local old = st.base
	local rate = opts.speed or 1
	local r = newRunner(move, { speed = rate * (st.enraged and Settings.ENRAGE_SPEED or 1), phase = opts.phase or math.random() * move.length }, now)
	r.name = name
	r.rate = rate
	r.ambient = AMBIENT_LOOP[name] or false
	st.prev = nil
	if opts.crossfade then
		r.noBlend = true
		if old then
			st.prev, st.xfT0, st.xfLen, st.xfW = old, now, Settings.CROSSFADE, 0
		else
			r.fadeIn = Settings.CROSSFADE
		end
	end
	if old then
		emit(st.model, old.name, "end")
	end
	st.base = r
	st.cull = false
	st.nextAt = now + math.random() * 0.03
	if name == "halfIdle" and opts.pad ~= false then
		padRegister(st, now)
	end
	ensureConn(st)
	emit(st.model, name, "start")
	return true
end

-- M5-F-4 (P3): the fight-back moves. A running wind-up is continued, not restarted: an `attack` / `lastHeart` asked while the
-- wind-up is held becomes the `strike` / `strikeLast` that leaves the raised pose (so Controllers/Fight's own onHeart play still
-- reads right whichever event comes first), and one asked within FIGHT_STRIKE_S of a strike is dropped (one blow per hit). While
-- a stagger plays, the client's own hit reactions do not cut it (the counter's beats land inside it).
local FIGHT_STRIKE_S = 0.9
local STAGGER_PROTECT_S = 0.45
local REACTIONS = { hitGood = true, hitPerfect = true, hitBig = true }

local function playState(st, name, opts)
	if name == "attack" or name == "lastHeart" then
		local cur = st.overlay
		if cur and cur.name == "windup" then
			name = if name == "attack" then "strike" else "strikeLast"
		elseif st.fightStrikeUntil and os.clock() < st.fightStrikeUntil then
			return true
		end
	elseif REACTIONS[name] then
		local cur = st.overlay
		if cur and cur.protectUntil and os.clock() < cur.protectUntil then
			return true
		end
	end
	local move = Moves.resolve(st.bodyType, st.creatureId, name)
	if not move then
		warn("BossMoves.play: no move " .. tostring(name))
		return false
	end
	if move.loop then
		return startLoop(st, name, opts)
	end
	local now = os.clock()
	-- cut a running move cleanly: the new one starts from its first frame
	if st.flashEnd then
		setFlash(st, false)
	end
	local old = st.overlay
	if old then
		emit(st.model, old.name, "end")
	end
	local r = newRunner(move, opts, now)
	r.name = name
	if move.reel then
		r.protectUntil = now + STAGGER_PROTECT_S
	end
	if name == "strike" or name == "strikeLast" then
		st.fightStrikeUntil = now + FIGHT_STRIKE_S
	elseif name == "windup" then
		st.fightStrikeUntil = nil
	end
	r.ambient = AMBIENT_OVERLAY[name] or false
	st.overlay = r
	if not r.ambient then
		st.cull = false -- a fight move always runs
	end
	ensureConn(st)
	-- frame 1 of the new move is drawn now, not on the next Heartbeat
	apply(st, now)
	emit(st.model, name, "start")
	if name == "attack" or name == "lastHeart" then
		local f = opts and opts.onWindup
		if f then
			local ok, err = pcall(f)
			if not ok then
				warn("BossMoves onWindup: " .. tostring(err))
			end
		end
		emit(st.model, name, "windup")
	end
	return true
end

local function setRate(st, rate)
	local r = st.base
	if not r then
		return
	end
	local now = os.clock()
	-- keep the phase continuous when the speed changes
	r.phase = r.phase + (now - r.t0) * r.speed
	r.t0 = now
	r.rate = rate
	r.speed = rate * (st.enraged and Settings.ENRAGE_SPEED or 1)
end

-- Cull and the policy pass ---------------------------------------------------------------------------------------------
local function setCull(st, cull, now)
	if cull == st.cull then
		return
	end
	st.cull = cull
	if cull then
		local ov = st.overlay
		if ov and ov.ambient then
			st.overlay = nil
			emit(st.model, ov.name, "end")
		end
		restore(st) -- out of range: the rest pose, no animation
	else
		st.nextAt = now
		if st.target then
			st.drawn = st.target
			st.yawLag, st.roll = 0, 0
		end
		st.lastTrack = now
	end
end

local scratchWalk, scratchPad = {}, {}
local function byDist(a, b)
	return a.dist < b.dist
end

local function onScreen(st, camPos, look, fov)
	if not look then
		return true
	end
	local d = st.body.Position - camPos
	local m = d.Magnitude
	if m < 1e-3 then
		return true
	end
	return look:Dot(d / m) > math.cos(rad(Settings.PAD_FOV_FACTOR * (fov or 70)))
end

-- The next pad loop: a shuffled bag of the four, never the same twice in a row (also across a refill).
local function nextPad(pd)
	if #pd.bag == 0 then
		for i = 1, #Settings.PAD_LOOPS do
			pd.bag[i] = i
		end
		for i = #pd.bag, 2, -1 do
			local j = math.random(i)
			pd.bag[i], pd.bag[j] = pd.bag[j], pd.bag[i]
		end
		if pd.bag[#pd.bag] == pd.last and #pd.bag > 1 then -- the bag is drawn from the end
			pd.bag[1], pd.bag[#pd.bag] = pd.bag[#pd.bag], pd.bag[1]
		end
	end
	local pick = table.remove(pd.bag)
	pd.last = pick
	return pick
end
BossMoves._nextPad = nextPad -- for the check

local function startPadExtra(st, now)
	local pd = st.pad
	local name = Settings.PAD_LOOPS[nextPad(pd)]
	local move = Moves.resolve(st.bodyType, st.creatureId, name)
	if move then
		pd.nextAt = now + move.length + Settings.PAD_GAP[1] + math.random() * (Settings.PAD_GAP[2] - Settings.PAD_GAP[1])
		playState(st, name, nil)
	else
		pd.nextAt = now + 5
	end
end

local function localPlayerPosition()
	local lp = Players.LocalPlayer
	local ch = lp and lp.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	return hrp and hrp.Position or nil
end

local function policy(now)
	local camPos, look, fov = camInfo()
	local lvl = level()
	local walkRange, walkMax = Settings.WALK_RANGE[lvl], Settings.WALK_MAX[lvl]
	local padRange, padMax = Settings.PAD_RANGE[lvl], Settings.PAD_MAX[lvl]
	table.clear(scratchWalk)
	table.clear(scratchPad)
	local extras = 0
	for st in pairs(active) do
		local b, ov = st.base, st.overlay
		st.dist = camPos and (st.body.Position - camPos).Magnitude or 0
		local fight = (ov ~= nil and not ov.ambient) or (b ~= nil and not b.ambient)
		if fight then
			if st.cull then
				setCull(st, false, now)
			end
			st.hz = nil
		elseif b then
			local near = st.dist <= Settings.NEAR_STUDS
			if b.name == "walk" then
				table.insert(scratchWalk, st)
			else -- idle, halfIdle
				setCull(st, st.dist > Settings.IDLE_RANGE, now)
				st.hz = Settings.IDLE_HZ
				if b.name == "halfIdle" and st.pad then
					table.insert(scratchPad, st)
				end
			end
			if ov and ov.ambient then
				st.hz = near and Settings.NEAR_HZ or Settings.FAR_HZ
				if PAD_NAME[ov.name] then
					extras += 1
				end
			end
		end
	end
	table.sort(scratchWalk, byDist)
	for i, st in ipairs(scratchWalk) do
		setCull(st, i > walkMax or st.dist > walkRange, now)
		st.hz = (st.dist <= Settings.NEAR_STUDS) and Settings.NEAR_HZ or Settings.FAR_HZ
	end
	-- pad extras and reactions: the nearest first
	table.sort(scratchPad, byDist)
	local pp = localPlayerPosition()
	local noticed = 0
	for _, st in ipairs(scratchPad) do
		local pd = st.pad
		if not st.cull and st.dist <= padRange and not st.overlay then
			if pp and noticed < Settings.NOTICE_NEAREST then
				noticed += 1
				if (pp - st.body.Position).Magnitude <= Settings.NOTICE_RADIUS and now - pd.noticeAt >= Settings.NOTICE_COOLDOWN then
					pd.noticeAt = now
					pd.nextAt = math.max(pd.nextAt, now + 2.5)
					local rel = st.restPivot:PointToObjectSpace(pp)
					local yaw = math.clamp(math.deg(math.atan2(-rel.X, -rel.Z)), -Settings.NOTICE_YAW, Settings.NOTICE_YAW)
					playState(st, "notice", { ryScale = yaw / Settings.NOTICE_YAW })
					continue
				end
			end
			if extras < padMax and now >= pd.nextAt and onScreen(st, camPos, look, fov) then
				extras += 1
				startPadExtra(st, now)
			end
		end
	end
end

-- The per-frame step ----------------------------------------------------------------------------------------------------
local nextPolicy, lastStep = 0, 0
function BossMoves._step()
	local now = os.clock()
	local dt = math.min(now - lastStep, 0.1)
	lastStep = now
	if now >= nextPolicy then
		nextPolicy = now + Settings.POLICY_S
		policy(now)
	end
	for st in pairs(active) do
		if not st.model:IsDescendantOf(game) then
			release(st)
		else
			local ov = st.overlay
			local live = ov ~= nil and not ov.held
			local over = false
			if live then
				local move = ov.move
				local el = (now - ov.t0) * ov.speed
				if not ov.flashed and move.flashAt and el >= move.flashAt then
					ov.flashed = true
					setFlash(st, true)
				end
				if not ov.impacted and move.impactAt and el >= move.impactAt then
					ov.impacted = true
					local f = ov.opts and ov.opts.onImpact
					if f then
						local ok, err = pcall(f)
						if not ok then
							warn("BossMoves onImpact: " .. tostring(err))
						end
					end
					emit(st.model, ov.name, "impact")
				end
				if not ov.impacted2 and move.impact2At and el >= move.impact2At then
					ov.impacted2 = true
					emit(st.model, ov.name, "impact2")
				end
				local beats = move.beatsAt
				if beats then
					while beats[ov.beat] and el >= beats[ov.beat] do
						ov.beat += 1
						emit(st.model, ov.name, "beat")
					end
				end
				over = el >= move.length
			end
			if st.flashEnd and now >= st.flashEnd then
				setFlash(st, false)
			end
			-- fight moves and loops that are not ambient run every frame; the ambient ones when due, and not at all when culled
			local free = (live and not ov.ambient) or (st.base ~= nil and not st.base.ambient)
			if over or free or (not st.cull and now >= st.nextAt) then
				if not free and st.hz then
					-- keep the schedule's phase through up to one period of lag (a frame that lands just after a slot); only a longer
					-- stall drops the backlog. The old 0.5-period limit lost a slot each time a frame came late: 8.5 updates a second
					-- for a 15 Hz idle on the gate run's uneven frames.
					st.nextAt = math.max(st.nextAt + 1 / st.hz, now - 1 / st.hz)
				end
				if st.track then
					-- at most 0.1 s of turn per update: after a hitch the boss keeps turning at its rate instead of snapping round
					updateTurn(st, math.min(now - (st.lastTrack or now), 0.1))
					st.lastTrack = now
					local b = st.base
					if b and b.name == "walk" and (st.walkSpeed or 0) <= 0.05 and st.drawn and math.abs(wrap(st.target - st.drawn)) < Settings.TURN_STEP_DONE then
						BossMoves._stopWalk(st) -- turned: the walk eases to idle
					end
				end
				st.updates += 1
				if live or st.base then
					apply(st, now)
				end
				local b = st.base
				if b and b.name == "walk" then
					local k = math.floor(((now - b.t0) * b.speed + b.phase) * 2 / b.move.length)
					if b.lastK ~= k then
						if b.lastK then
							emit(st.model, "walk", "step")
						end
						b.lastK = k
					end
				end
				if over then
					apply(st, now)
					finishOverlay(st, now)
				end
			end
		end
	end
end

-- M2-34 streaming: with StreamingEnabled a Workspace model can be on the client before its parts (Default/Nonatomic) or be
-- streamed out and back. Boss models are Atomic/Persistent now (studio/SetupBosses, BuildReviewLine), so they arrive whole;
-- this is the second line: a request on a model that is not whole yet is kept (the latest per model) and retried when parts
-- arrive, for up to WAIT_WHOLE seconds, then with what is there. It never yields. TEAM CALL M2-34-2.
local WAIT_WHOLE = 10
local REQUIRED = { "Body", "Head", "FistL", "FistR" }
local pending = setmetatable({}, { __mode = "k" }) -- model -> { fn, deadline }
local forced = setmetatable({}, { __mode = "k" }) -- model -> true while a timed-out request is replayed with what is there

local function streamingNeedsWait(model: Instance): boolean
	if not (workspace.StreamingEnabled and model:IsDescendantOf(workspace)) then
		return false
	end
	for _, g in ipairs(REQUIRED) do
		local p = model:FindFirstChild(g, true)
		if not (p and p:IsA("BasePart")) then
			return true
		end
	end
	local joints = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") then
			joints += 1
		end
	end
	return joints < #REQUIRED - 1
end

local function deferUntilWhole(model: Instance, fn)
	local entry = pending[model]
	if entry then
		entry.fn = fn -- the latest request wins; the waiter already running picks it up
		return
	end
	entry = { fn = fn, deadline = os.clock() + WAIT_WHOLE }
	pending[model] = entry
	task.spawn(function()
		while pending[model] == entry do
			local timedOut = os.clock() >= entry.deadline
			if timedOut or not streamingNeedsWait(model) then
				pending[model] = nil
				if timedOut and not (model.PrimaryPart or model:FindFirstChild("Body", true)) then
					warn("BossMoves: " .. model:GetFullName() .. " has no Body after " .. WAIT_WHOLE .. " s of streaming")
					return
				end
				forced[model] = true
				entry.fn()
				forced[model] = nil
				return
			end
			task.wait(0.1)
		end
	end)
end

local function getState(model)
	local st = states[model]
	if not st then
		st = initState(model)
		if st then
			states[model] = st
		end
	end
	return st
end

-- nil when the model is not whole yet (the request is kept and replayed by deferUntilWhole)
local function stateOrDefer(model, replay)
	local st = states[model]
	if st then
		return st
	end
	if not forced[model] and streamingNeedsWait(model) then
		deferUntilWhole(model, replay)
		return nil
	end
	return getState(model)
end

-- API ---------------------------------------------------------------------------------------------------------
function BossMoves.loop(model: Model, name: string, opts)
	local st = stateOrDefer(model, function()
		BossMoves.loop(model, name, opts)
	end)
	if not st then
		return false
	end
	return startLoop(st, name, opts)
end

function BossMoves.play(model: Model, name: string, opts)
	local st = stateOrDefer(model, function()
		BossMoves.play(model, name, opts)
	end)
	if not st then
		return false
	end
	return playState(st, name, opts)
end

-- M5-F-4: the boss winds up an attack that lands in `seconds` (the server's strikeAt minus now, 0.6 to 1.4 s). The raised pose is
-- held and shaking at the strike, whatever the length (the move is played at speed = its length / seconds).
function BossMoves.windup(model: Model, seconds: number, opts)
	local st = stateOrDefer(model, function()
		BossMoves.windup(model, seconds, opts)
	end)
	if not st then
		return false
	end
	local move = Moves.resolve(st.bodyType, st.creatureId, "windup")
	if not move then
		return false
	end
	local o = opts and table.clone(opts) or {}
	o.speed = move.length / math.max(seconds, 0.1)
	return playState(st, "windup", o)
end

-- The blow, from the raised pose (opts.last: the last heart's, with the gloat); then opts.onDone. Same as play(model, "strike").
function BossMoves.strike(model: Model, opts)
	return BossMoves.play(model, if opts and opts.last then "strikeLast" else "strike", opts)
end

-- M5-F-4 red wind-up tint: the model's groups move toward `color` by `a` (0..1); nil or 0 puts them back. The colour is the caller's
-- (BossFx takes it from the skin); the pre-tint colour is kept per part, so a Titan's own tint comes back too.
function BossMoves.setTint(model: Model, color: Color3?, a: number?)
	local st = states[model]
	if not st then
		return
	end
	local k = a or 0
	for _, g in pairs(st.groups) do
		local part = g.part
		if color and k > 0.001 then
			if not g.tintBase then
				g.tintBase = part.Color
			end
			part.Color = g.tintBase:Lerp(color, math.min(k, 1))
		elseif g.tintBase then
			part.Color = g.tintBase
			g.tintBase = nil
		end
	end
end

function BossMoves.stop(model: Model)
	pending[model] = nil -- a request still waiting for the model's parts is cancelled too
	local st = states[model]
	if not st then
		return
	end
	if st.overlay then
		emit(model, st.overlay.name, "end")
	end
	if st.base then
		emit(model, st.base.name, "end")
	end
	st.prev = nil
	restore(st)
	release(st)
end

-- M5 W1-FIX (look item 6, "a frog lying tilted while walking"): drop a HELD overlay (final = "hold": the wind-up's raised pose,
-- a defeat) so a roamer that walks on after a fight it was held by walks in its own pose. A running overlay is left alone.
function BossMoves.clearHeld(model: Model): boolean
	local st = states[model]
	if not (st and st.overlay and st.overlay.held) then
		return false
	end
	st.overlay = nil
	if st.flashEnd then
		setFlash(st, false)
	end
	if st.base == nil then
		restore(st)
		release(st)
	else
		ensureConn(st)
		apply(st, os.clock())
	end
	return true
end

function BossMoves.isPlaying(model: Model, name: string?): boolean
	local st = states[model]
	if not st then
		return false
	end
	if name then
		return (st.base and st.base.name == name) or (st.overlay and st.overlay.name == name) or false
	end
	return st.base ~= nil or st.overlay ~= nil
end

function BossMoves.current(model: Model)
	local st = states[model]
	if not st then
		return nil, nil
	end
	return st.base and st.base.name, st.overlay and st.overlay.name
end

-- M2-12 (TEAM CALL M2-12-1): the rest pivot a running state was started at (nil when no state: the model is at its rest
-- pose). Controllers that carry a model somewhere else (the patrol, the carry) re-base the raw pose with it.
function BossMoves.restPivot(model: Model): CFrame?
	local st = states[model]
	return st and st.restPivot or nil
end

-- Stand the model, with whatever pose BossMoves wrote this frame, at `target` (BossVisuals.place's technique). No state = at rest.
function BossMoves.place(model: Model, target: CFrame)
	local st = states[model]
	local body = model.PrimaryPart
	if not (st and body) then
		model:PivotTo(target)
		return
	end
	-- M5 W1-FIX: one position source. The target is kept on the state so apply() writes every later pose there too (the Body never
	-- visits the rest pivot again); st.raw is the last pose at the rest pivot (the rest CFrame before any pose was applied).
	st.place = target
	body.CFrame = target * st.restPivot:Inverse() * (st.raw or st.restCF)
end

function BossMoves.startPadIdle(model: Model)
	return BossMoves.loop(model, "idle")
end

function BossMoves.setSpeed(model: Model, x: number)
	local st = states[model]
	if st and st.base then
		local r = st.base
		local now = os.clock()
		-- keep the phase continuous when the speed changes
		r.phase = r.phase + (now - r.t0) * r.speed
		r.t0 = now
		r.rate = x
		r.speed = x * (st.enraged and Settings.ENRAGE_SPEED or 1)
	end
end

function BossMoves.setEnraged(model: Model, on: boolean)
	local st = states[model]
	if not st then
		return
	end
	on = on and true or false
	if st.enraged == on then
		return
	end
	st.enraged = on
	if st.base then
		setRate(st, st.base.rate or 1)
	end
end

function BossMoves.strikeGroup(model: Model, name: string): string
	local bodyType = model:GetAttribute("BodyType") or 2
	return Moves.strikeOf(bodyType, model:GetAttribute("CreatureId"), name)
end

-- Walking ---------------------------------------------------------------------------------------------------------
function BossMoves._stopWalk(st)
	startLoop(st, st.walkIdle or "idle", { crossfade = true })
end

function BossMoves.stopWalk(model: Model, opts)
	local st = states[model]
	if not st then
		return
	end
	if opts and opts.idle then
		st.walkIdle = opts.idle
	end
	st.walkSpeed = 0
	if st.base and st.base.name == "walk" then
		BossMoves._stopWalk(st)
	end
end

-- speed: studs a second (0 = stopped); heading: the unit horizontal direction the roam clock says. The roam client stands the model
-- facing `heading` every frame; this adds the visual lag so the boss turns instead of snapping.
function BossMoves.walk(model: Model, speed: number, heading: Vector3?, opts)
	local st = stateOrDefer(model, function()
		BossMoves.walk(model, speed, heading, opts)
	end)
	if not st then
		return false
	end
	if opts and opts.idle then
		st.walkIdle = opts.idle
	end
	local now = os.clock()
	if heading and heading.Magnitude > 1e-3 then
		local deg = math.deg(math.atan2(-heading.X, -heading.Z))
		if st.drawn == nil then
			st.drawn = deg -- the first call: no turn to make
		end
		local changed = st.target == nil or math.abs(wrap(deg - st.target)) > 0.5
		st.target = deg
		if not st.track then
			st.track, st.lastTrack = true, now
		end
		if changed then
			-- the heading just changed and the roam client has stood the model at it: write the lag now, so the pose it re-bases
			-- this frame is already turned back (no one-frame snap)
			local diff = wrap(deg - st.drawn)
			st.yawLag = -diff
			st.roll = Settings.TURN_ROLL * math.clamp(diff / 90, -1, 1)
			if st.base and not st.cull then
				apply(st, now)
			end
		end
	end
	st.walkSpeed = speed
	local base = st.base
	local isWalk = base ~= nil and base.name == "walk"
	if speed > 0.05 then
		local T = Settings.cycleLength(st.bodyType, st.H, speed)
		local rate = 1 / T
		if not isWalk then
			startLoop(st, "walk", { speed = rate, phase = 0, crossfade = true }) -- phase 0 is a foot contact: in step with the ground at once
		elseif math.abs((base.rate or base.speed) - rate) > 0.02 * rate then
			setRate(st, rate)
		end
	else
		local diff = (st.drawn and st.target) and math.abs(wrap(st.target - st.drawn)) or 0
		if diff > Settings.TURN_STEP_MIN then
			if not isWalk then
				startLoop(st, "walk", { speed = Settings.TURN_STEP_RATE, phase = 0, crossfade = true }) -- stepping round on the spot
			elseif math.abs((base.rate or base.speed) - Settings.TURN_STEP_RATE) > 0.01 then
				setRate(st, Settings.TURN_STEP_RATE)
			end
		elseif isWalk and diff < Settings.TURN_STEP_DONE then
			BossMoves._stopWalk(st)
		end
	end
	return true
end

-- The base loop's name and loop speed (for checks and the cost report).
function BossMoves.baseInfo(model: Model)
	local st = states[model]
	local b = st and st.base
	if not b then
		return nil
	end
	local phase = ((os.clock() - b.t0) * b.speed + b.phase) % b.move.length
	return b.name, b.rate or b.speed, st.cull, st.updates, phase
end

-- For checks: every placed boss is due its next pad extra now.
function BossMoves._padDue()
	for st in pairs(active) do
		if st.pad then
			st.pad.nextAt = 0
		end
	end
end

-- Pad cheer: the income collect. Placed bosses near the camera play `cheer`, staggered by distance. BossFx hears onMove "cheer".
function BossMoves.cheer()
	local camPos = camInfo()
	local lvl = level()
	local list = {}
	for st in pairs(active) do
		local b, ov = st.base, st.overlay
		if b and b.name == "halfIdle" and st.pad and not st.cull and not (ov and not ov.ambient) then
			st.dist = camPos and (st.body.Position - camPos).Magnitude or 0
			if st.dist <= Settings.PAD_RANGE[lvl] then
				table.insert(list, st)
			end
		end
	end
	table.sort(list, byDist)
	for i = 1, math.min(#list, Settings.CHEER_MAX) do
		local st = list[i]
		task.delay((i - 1) * Settings.CHEER_STAGGER, function()
			local cur = states[st.model]
			if cur == st and st.base and st.base.name == "halfIdle" and not (st.overlay and not st.overlay.ambient) then
				playState(st, "cheer", nil)
			end
		end)
	end
	return #list
end

function BossMoves.report()
	local animated, walkers, extras, updates = 0, 0, 0, 0
	for st in pairs(active) do
		updates += st.updates
		if not st.cull then
			animated += 1
			if st.base and st.base.name == "walk" then
				walkers += 1
			end
			if st.overlay and PAD_NAME[st.overlay.name] then
				extras += 1
			end
		end
	end
	return { animated = animated, walkers = walkers, padExtras = extras, quality = level(), updates = updates }
end

-- Client start (Main.client calls init once): the cash cheer on the income collect, and the Studio-only test hooks.
function BossMoves.init()
	task.spawn(function()
		local ok, err = pcall(function()
			local Net = require(ReplicatedStorage.Shared.Net)
			Net.get("Base", "Collected").OnClientEvent:Connect(function()
				BossMoves.cheer()
			end)
		end)
		if not ok then
			warn("BossMoves: cheer not wired: " .. tostring(err))
		end
	end)
	if RunService:IsStudio() then
		local SHOW = { walk = true, turn = true, pad1 = true, pad2 = true, pad3 = true, pad4 = true, notice = true, cheer = true }
		TestHooks.onSet("FxShow", function(v)
			local what = type(v) == "string" and v:match(":(%w+)$")
			if not (what and SHOW[what]) then
				return -- BossFx's (aura, windup, impact, ...)
			end
			workspace:SetAttribute("HFB_FxShow", nil)
			local okShow, Show = pcall(require, ReplicatedStorage.Shared.Moves.Show)
			if okShow then
				local okRun, e = pcall(Show.run, BossMoves, v)
				if not okRun then
					warn("BossMoves show hook: " .. tostring(e))
				end
			else
				warn("BossMoves show hook: " .. tostring(Show))
			end
		end)
		task.spawn(function() -- the report the cost check reads, once a second, only while something animates
			while true do
				task.wait(1)
				if next(active) ~= nil or workspace:GetAttribute("HFB_MovesReport") ~= nil then
					local r = BossMoves.report()
					workspace:SetAttribute("HFB_MovesReport", ("animated=%d walkers=%d padExtras=%d quality=%d updates=%d"):format(r.animated, r.walkers, r.padExtras, r.quality, r.updates))
				end
			end
		end)
	end
end

return BossMoves
