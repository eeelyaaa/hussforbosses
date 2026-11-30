--!nonstrict
-- Controllers/Ambient (M6-AMB-1, animator-vfx, 2026-11-29; requirements/m6-map-build-spec.md 2.5 and 2.6): the life of the map.
-- Client only, cosmetic, anchored parts only, no physics, no tween objects. The builders tag pieces; this animates them.
--   HFB_AmbSway sway about a hinge | HFB_AmbBob up and down | HFB_AmbSpin turn about an axis | HFB_AmbPath circle / flutter / hop /
--   line / jump | HFB_AmbFlow scrolls the child Texture "Flow" | HFB_AmbFlicker steps Transparency | HFB_AmbEmit a ParticleEmitter,
--   on while the camera is near | HFB_AmbLight a PointLight, on under the lights rule.
-- Attributes and shapes: verification/m6-amb1-ambient.md (the tag contract). Every number is in Config.Ambient.
-- Cost: ONE Heartbeat connection. A piece is in a distance bucket (near / mid / far / out) read round-robin a few at a time, never
-- all at once; each bucket updates at its own rate; the whole controller has a hard per-frame deadline (BUDGET_MS) and moves at
-- most MAX_PER_FRAME pieces a frame, nearest bucket first, with round-robin cursors so nothing starves. Under a squeeze the far,
-- then the mid bucket stop. No tables are made in a frame (CFrame temporaries only); pivots, hinges and children are cached when
-- the tag signal fires, so streaming in and out is just add / remove. Pieces that would put a collider in the walk path (a
-- CanCollide part on a Bob, Spin or Path tag) or that are not anchored are refused with one warning each kind.
-- Off (pieces back at their built pose, emitters and lights disabled) under Reduced motion (Feel.options) and at FxQuality 0.
--   Ambient.start(ctx) (AUTO_START; ctx.manual = true attaches the tags without the Heartbeat, for checks)
--   Ambient.stats() -> table (counts, buckets, squeeze level, average and peak ms per frame, lights/emitters on)
--   Ambient.active() -> boolean   Ambient.count() -> number   Ambient.step(dt) the frame (checks call it in manual mode)
--   Seams for checks and probes: _setCamera(Vector3?), _setTime(number?), _override = { reduced, fx, quality, touch }, _reset()
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local C = Config.Ambient

local Ambient = { AUTO_START = true }

local TAGS = {
	Sway = "HFB_AmbSway", Bob = "HFB_AmbBob", Spin = "HFB_AmbSpin", Path = "HFB_AmbPath", Flow = "HFB_AmbFlow",
	Flicker = "HFB_AmbFlicker", Emit = "HFB_AmbEmit", Light = "HFB_AmbLight",
}
local K_SWAY, K_BOB, K_SPIN, K_PATH, K_FLOW, K_FLICKER, K_EMIT, K_LIGHT = 1, 2, 3, 4, 5, 6, 7, 8
local KIND_OF_TAG = {
	[TAGS.Sway] = K_SWAY, [TAGS.Bob] = K_BOB, [TAGS.Spin] = K_SPIN, [TAGS.Path] = K_PATH, [TAGS.Flow] = K_FLOW,
	[TAGS.Flicker] = K_FLICKER, [TAGS.Emit] = K_EMIT, [TAGS.Light] = K_LIGHT,
}
local P_CIRCLE, P_FLUTTER, P_HOP, P_LINE, P_JUMP = 1, 2, 3, 4, 5
local PATH_OF_NAME = { circle = P_CIRCLE, flutter = P_FLUTTER, hop = P_HOP, line = P_LINE, jump = P_JUMP }

local TAU = 2 * math.pi
local UP = Vector3.new(0, 1, 0)
local clock = os.clock
local sin, cos, floor, random, min, max = math.sin, math.cos, math.floor, math.random, math.min, math.max

-- state ------------------------------------------------------------------------------------------------------------------------
local started, manual = false, false
local conns = {}
local recs = {} -- tag -> { [instance] = record }
local posed = {} -- instance -> true while a record that moves its pose holds it
local all = {} -- every mover record (kinds 1..6), for the round-robin distance read
local buckets = { {}, {}, {} } -- near, mid, far
local cursors = { 0, 0, 0 }
local emits, lights = {}, {}
local refreshCursor = 0
local interval = { 1 / C.HZ[1], 1 / C.HZ[2], 1 / C.HZ[3] }
local near2, mid2, far2 = C.NEAR_STUDS ^ 2, C.MID_STUDS ^ 2, C.FAR_STUDS ^ 2

local camOverride: Vector3? = nil
local tOverride: number? = nil
local lastCam = Vector3.zero
local haveCam = false
local needFull = true
local fullPos = Vector3.zero
local pollT = 0
local on = true -- motion allowed (not Reduced motion, not FxQuality 0)
local lightsAllowed = false
local movedFrame = 0
local tNow = 0

-- frame accounting
local winFrames, winMs, winBreaks, cleanWindows = 0, 0, 0, 0
local squeeze = 0
local avgMs, peakMs, frames, totalBreaks = 0, 0, 0, 0
local overFrames, pollPeakMs = 0, 0 -- M6 PERF-F: frames over BUDGET_MS, and the slowest slow pass (poll), for the probe
local pieceMax, pieceMaxKind = 0, 0 -- M6 PERF-F: the slowest single piece (seconds) and its kind (K_*), for the probe
local rejected = {}
local warned = {}

local feelMod, fxMod = nil, nil
local qualitySvc = nil
Ambient._override = {}

-- small helpers ----------------------------------------------------------------------------------------------------------------
local function warnOnce(key, msg)
	if warned[key] then
		return
	end
	warned[key] = true
	warn("[HFB] Ambient: " .. msg)
end

local function reject(tag, inst, why)
	rejected[why] = (rejected[why] or 0) + 1
	warnOnce(tag .. why, ("%s on %s refused: %s (first one; later ones are counted in Ambient.stats().rejected)"):format(tag, inst:GetFullName(), why))
end

local function pushIdx(arr, r, field)
	arr[#arr + 1] = r
	r[field] = #arr
end

local function dropIdx(arr, r, field)
	local i = r[field]
	if not i then
		return
	end
	local n = #arr
	local last = arr[n]
	arr[i] = last
	last[field] = i
	arr[n] = nil
	r[field] = nil
end

local function num(inst, name, default, lo, hi)
	local v = inst:GetAttribute(name)
	if type(v) ~= "number" or v ~= v then
		v = default
	end
	return math.clamp(v, lo, hi)
end

local function vec(inst, name)
	local v = inst:GetAttribute(name)
	return if typeof(v) == "Vector3" then v else nil
end

local function sibling(name)
	local m = script.Parent:FindFirstChild(name)
	if not m then
		return nil
	end
	local ok, mod = pcall(require, m)
	return if ok and type(mod) == "table" then mod else nil
end

local function collectParts(inst)
	local out = {}
	if inst:IsA("BasePart") then
		out[1] = inst
	else
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("BasePart") then
				out[#out + 1] = d
			end
		end
	end
	return out
end

local function pivotOf(r)
	return if r.isModel then r.inst:GetPivot() else r.inst.CFrame
end

local function pose(r, cf)
	if r.isModel then
		r.inst:PivotTo(cf)
	else
		r.inst.CFrame = cf
	end
	r.moved = true
end

local function setTransparency(r, hidden)
	local parts, orig = r.parts, r.orig
	for i = 1, #parts do
		local p = parts[i]
		p.Transparency = if hidden then 1 else orig[i]
	end
end

-- the global switches (read in the slow pass only) -------------------------------------------------------------------------------
local function reducedNow(): boolean
	local ov = Ambient._override.reduced
	if ov ~= nil then
		return ov
	end
	if feelMod == nil then
		feelMod = sibling("Feel") or false
	end
	if feelMod and type(feelMod.options) == "function" then
		local ok, o = pcall(feelMod.options)
		if ok and type(o) == "table" and o.reducedMotion then
			return true
		end
	end
	return false
end

local function fxLevel(): number
	local ov = Ambient._override.fx
	if ov ~= nil then
		return ov
	end
	if fxMod == nil then
		fxMod = sibling("BossFx") or false
	end
	if fxMod and type(fxMod.level) == "function" then
		local ok, lv = pcall(fxMod.level)
		if ok and type(lv) == "number" then
			return lv
		end
	end
	return 1
end

local function qualityLevel(): number
	local ov = Ambient._override.quality
	if ov ~= nil then
		return ov
	end
	if qualitySvc == nil then
		local ok, svc = pcall(function()
			return UserSettings():GetService("UserGameSettings")
		end)
		qualitySvc = if ok and svc then svc else false
	end
	if qualitySvc then
		local ok, v = pcall(function()
			return qualitySvc.SavedQualityLevel.Value
		end)
		if ok and type(v) == "number" then
			return v
		end
	end
	return 0
end

local function isTouch(): boolean
	local ov = Ambient._override.touch
	if ov ~= nil then
		return ov
	end
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

-- records ----------------------------------------------------------------------------------------------------------------------
local function restoreRec(r)
	local k = r.k
	if k == K_FLOW then
		local tex = r.tex
		if tex and tex.Parent then
			tex.OffsetStudsU, tex.OffsetStudsV = 0, 0
		end
	elseif k == K_FLICKER then
		if r.fs ~= nil then
			setTransparency(r, false)
			r.fs = nil
		end
	elseif r.moved and r.inst.Parent then
		pose(r, r.base)
		r.moved = false
	end
	if r.pm == P_HOP then
		r.hopT0, r.yaw = nil, 0
	elseif r.pm == P_JUMP then
		r.hopT0 = nil
		if r.hid then
			setTransparency(r, false)
			r.hid = false
		end
	end
end

local function setBucket(r, b)
	if r.b <= 3 then
		dropIdx(buckets[r.b], r, "bi")
	end
	r.b = b
	if b <= 3 then
		pushIdx(buckets[b], r, "bi")
		local lim = tNow + interval[b]
		if r.nextAt > lim then
			r.nextAt = lim
		end
	end
end

local function distBucket(r, camPos)
	local d = r.cpos - camPos
	local d2 = d:Dot(d)
	return if d2 <= near2 then 1 elseif d2 <= mid2 then 2 elseif d2 <= far2 then 3 else 4
end

local function newRec(inst, tag, kind)
	return { inst = inst, tag = tag, k = kind, isModel = inst:IsA("Model"), b = 4, nextAt = tNow + random() * interval[1], moved = false }
end

local function addMover(r, cpos)
	r.cpos = cpos
	pushIdx(all, r, "ai")
	if haveCam then
		local b = distBucket(r, lastCam)
		if b <= 3 then
			setBucket(r, b)
		end
	else
		needFull = true
	end
end

local function addPosed(inst, tag, kind)
	if not (inst:IsA("BasePart") or inst:IsA("Model")) then
		reject(tag, inst, "not a BasePart or Model")
		return nil
	end
	if posed[inst] then
		reject(tag, inst, "a second moving tag on the same instance")
		return nil
	end
	local parts = collectParts(inst)
	if #parts == 0 then
		reject(tag, inst, "no parts")
		return nil
	end
	for i = 1, #parts do
		if not parts[i].Anchored then
			reject(tag, inst, "a moving part is not Anchored")
			return nil
		end
		if kind ~= K_SWAY and parts[i].CanCollide then
			reject(tag, inst, "a moving part has CanCollide on (it could move into the walk path)")
			return nil
		end
	end
	local r = newRec(inst, tag, kind)
	r.parts = parts
	r.base = pivotOf(r)
	r.basePos = r.base.Position
	return r
end

local function topCentre(r)
	local inst = r.inst
	if r.isModel then
		local cf, size = inst:GetBoundingBox()
		return (cf * CFrame.new(0, size.Y / 2, 0)).Position
	end
	return (inst.CFrame * CFrame.new(0, inst.Size.Y / 2, 0)).Position
end

local D = C.DEFAULT

local function addSway(inst, tag)
	local r = addPosed(inst, tag, K_SWAY)
	if not r then
		return
	end
	local hinge = vec(inst, "Hinge") or topCentre(r)
	local axis = vec(inst, "Axis")
	if not axis or axis.Magnitude < 0.01 then
		axis = Vector3.new(1, 0, 0)
	end
	r.per = num(inst, "Period", D.SWAY_PERIOD, C.MIN_PERIOD, C.MAX_PERIOD)
	r.ang = math.rad(num(inst, "Deg", D.SWAY_DEG, 0, C.MAX_SWAY_DEG))
	r.axis = axis.Unit
	r.ph = (hinge.X + hinge.Z) % r.per
	r.pre = CFrame.new(hinge)
	r.post = CFrame.new(-hinge) * r.base
	posed[inst] = true
	r.pose = true
	addMover(r, hinge)
	return r
end

local function addBob(inst, tag)
	local r = addPosed(inst, tag, K_BOB)
	if not r then
		return
	end
	r.amp = num(inst, "Amp", D.BOB_AMP, 0, C.MAX_BOB_STUDS)
	r.per = num(inst, "Period", D.BOB_PERIOD, C.MIN_PERIOD, C.MAX_PERIOD)
	r.ph = (r.basePos.X + r.basePos.Z) % r.per
	posed[inst] = true
	r.pose = true
	addMover(r, r.basePos)
	return r
end

local function addSpin(inst, tag)
	local r = addPosed(inst, tag, K_SPIN)
	if not r then
		return
	end
	local pivot = vec(inst, "Pivot") or r.basePos
	local axis = vec(inst, "Axis")
	if not axis or axis.Magnitude < 0.01 then
		axis = UP
	end
	r.axis = axis.Unit
	r.w = math.rad(num(inst, "DegPerSec", D.SPIN_DPS, -C.MAX_SPIN_DPS, C.MAX_SPIN_DPS))
	r.pre = CFrame.new(pivot)
	r.post = CFrame.new(-pivot) * r.base
	posed[inst] = true
	r.pose = true
	addMover(r, pivot)
	return r
end

local function addPath(inst, tag)
	local mode = inst:GetAttribute("Path")
	local pm = type(mode) == "string" and PATH_OF_NAME[mode] or nil
	if not pm then
		reject(tag, inst, "Path attribute is not circle, flutter, hop, line or jump")
		return
	end
	local r = addPosed(inst, tag, K_PATH)
	if not r then
		return
	end
	local home = vec(inst, "Home") or r.basePos
	local rad = num(inst, "Radius", D.PATH_RADIUS, 0.5, C.MAX_PATH_RADIUS)
	local spd = num(inst, "Speed", D.PATH_SPEED, 0.05, C.MAX_PATH_SPEED)
	local pause = num(inst, "Pause", D.PATH_PAUSE, 0.2, C.MAX_PERIOD)
	r.pm, r.home, r.rad, r.pause = pm, home, rad, pause
	r.ph = (home.X + home.Z) % TAU
	if pm == P_CIRCLE then
		r.w = spd / rad
	elseif pm == P_FLUTTER then
		r.w = 0.75 * spd / rad
		r.ph2 = (home.X * 1.13 + home.Z * 0.29) % TAU
		r.ph3 = (home.X * 0.53 + home.Z * 1.07) % TAU
		r.ph4 = (home.X * 0.71 + home.Z * 0.43) % TAU
		r.dir = Vector3.new(0, 0, -1)
	elseif pm == P_HOP then
		r.baseRot = r.base - r.base.Position
		r.yaw = 0
		r.ev = tNow + pause * (0.5 + random())
	elseif pm == P_LINE then
		local span = vec(inst, "Span")
		if not span or span.Magnitude < 0.05 then
			reject(tag, inst, "line needs a Span Vector3")
			return
		end
		if span.Magnitude > C.MAX_SPAN then
			span = span.Unit * C.MAX_SPAN
		end
		r.span, r.dir = span, span.Unit
		r.trav = span.Magnitude / spd
		r.cycle = 2 * (r.trav + pause)
		r.ph = (home.X + home.Z) % r.cycle
		r.lf = -1
	elseif pm == P_JUMP then
		r.dir = Vector3.new(cos(r.ph), 0, sin(r.ph))
		r.orig = {}
		for i, p in ipairs(r.parts) do
			r.orig[i] = p.Transparency
		end
		r.ev = tNow + pause * (0.5 + random())
		r.hid = false
	end
	posed[inst] = true
	r.pose = true
	addMover(r, home)
	return r
end

local function addFlow(inst, tag)
	if not inst:IsA("BasePart") then
		reject(tag, inst, "not a BasePart")
		return
	end
	local tex = inst:FindFirstChild("Flow")
	if not (tex and tex:IsA("Texture")) then
		return -- no Flow child, no work (spec 2.5): the water or lava only bobs where the kit has no texture
	end
	local r = newRec(inst, tag, K_FLOW)
	r.tex = tex
	r.su = num(inst, "SpeedU", 0, -20, 20)
	r.sv = num(inst, "SpeedV", 0, -20, 20)
	r.tu = max(tex.StudsPerTileU, 0.5)
	r.tv = max(tex.StudsPerTileV, 0.5)
	addMover(r, inst.Position)
	return r
end

local function addFlicker(inst, tag)
	if not (inst:IsA("BasePart") or inst:IsA("Model")) then
		reject(tag, inst, "not a BasePart or Model")
		return
	end
	local r = newRec(inst, tag, K_FLICKER)
	r.parts = collectParts(inst)
	if #r.parts == 0 then
		reject(tag, inst, "no parts")
		return
	end
	r.orig = {}
	for i, p in ipairs(r.parts) do
		r.orig[i] = p.Transparency
	end
	r.lo = num(inst, "Low", D.FLICKER_LOW, 0, 1)
	r.hi = num(inst, "High", D.FLICKER_HIGH, 0, 1)
	r.hz = num(inst, "Hz", D.FLICKER_HZ, 0.05, 20)
	local c = pivotOf(r).Position
	r.ph = (c.X + c.Z) % 1
	addMover(r, c)
	return r
end

local function addEmit(inst, tag)
	if not inst:IsA("BasePart") then
		reject(tag, inst, "not a BasePart")
		return
	end
	local em = inst:FindFirstChildWhichIsA("ParticleEmitter", true)
	if not em then
		reject(tag, inst, "no ParticleEmitter inside")
		return
	end
	local r = newRec(inst, tag, K_EMIT)
	r.em = em
	r.cpos = inst.Position
	r.range = num(inst, "Range", D.EMIT_RANGE, 5, 400)
	r.on = false
	em.Enabled = false
	pushIdx(emits, r, "ei")
	needFull = true
	return r
end

local function addLight(inst, tag)
	if not inst:IsA("BasePart") then
		reject(tag, inst, "not a BasePart")
		return
	end
	local li = inst:FindFirstChildWhichIsA("PointLight", true)
	if not li then
		reject(tag, inst, "no PointLight inside")
		return
	end
	local r = newRec(inst, tag, K_LIGHT)
	r.li = li
	r.cpos = inst.Position
	r.on = false
	r.lit = false
	li.Enabled = false
	li.Shadows = false
	pushIdx(lights, r, "lgi") -- M6-G1: was "li", which overwrote r.li (the PointLight) with its list index
	needFull = true
	return r
end

local ADDERS = {
	[K_SWAY] = addSway, [K_BOB] = addBob, [K_SPIN] = addSpin, [K_PATH] = addPath, [K_FLOW] = addFlow,
	[K_FLICKER] = addFlicker, [K_EMIT] = addEmit, [K_LIGHT] = addLight,
}

local function onAdded(tag)
	return function(inst)
		-- M6-G2: a check's seam (checks/Ambient.lua): with Ambient._scope set, only pieces inside it are tracked, so the check's stand-ins are judged
		-- alone in a place whose world is now tagged (416 pieces). nil in the game.
		if Ambient._scope and not inst:IsDescendantOf(Ambient._scope) then
			return
		end
		local byTag = recs[tag]
		if byTag[inst] then
			return
		end
		local ok, r = pcall(ADDERS[KIND_OF_TAG[tag]], inst, tag)
		if not ok then
			warnOnce(tag .. "err", ("%s on %s failed: %s"):format(tag, inst:GetFullName(), tostring(r)))
			return
		end
		if r then
			byTag[inst] = r
		end
	end
end

local function onRemoved(tag)
	return function(inst)
		local r = recs[tag][inst]
		if not r then
			return
		end
		recs[tag][inst] = nil
		if r.pose then
			posed[inst] = nil
		end
		pcall(restoreRec, r)
		if r.k == K_EMIT then
			dropIdx(emits, r, "ei")
		elseif r.k == K_LIGHT then
			dropIdx(lights, r, "lgi")
		else
			if r.b <= 3 then
				dropIdx(buckets[r.b], r, "bi")
			end
			dropIdx(all, r, "ai")
		end
	end
end

-- motion -----------------------------------------------------------------------------------------------------------------------
local function stepPath(r, t)
	local pm = r.pm
	local home = r.home
	if pm == P_CIRCLE then
		local a = r.ph + r.w * t
		local ca, sa = cos(a), sin(a)
		local y = C.CIRCLE_BOB * sin(TAU * C.CIRCLE_BOB_HZ * t + r.ph)
		local pos = Vector3.new(home.X + ca * r.rad, home.Y + y, home.Z + sa * r.rad)
		pose(r, CFrame.lookAt(pos, pos + Vector3.new(-sa, 0, ca)))
	elseif pm == P_FLUTTER then
		local w, rad = r.w, r.rad * 0.5
		local a1, a2, a3, a4 = w * t + r.ph, 1.7 * w * t + r.ph2, 1.3 * w * t + r.ph3, 2.1 * w * t + r.ph4
		local x = rad * (sin(a1) + sin(a2))
		local z = rad * (sin(a3) + sin(a4))
		-- M6-G1: each axis alone stays within Radius, together they reached Radius x 1.41 (the check's r 7.96 for 6): clamp the ring
		local d2 = x * x + z * z
		if d2 > r.rad * r.rad then
			local k = r.rad / math.sqrt(d2)
			x, z = x * k, z * k
		end
		local y = C.FLUTTER_JITTER * sin(2.9 * w * t + r.ph2)
		local dx = rad * w * (cos(a1) + 1.7 * cos(a2))
		local dz = rad * w * (1.3 * cos(a3) + 2.1 * cos(a4))
		local dir = r.dir
		if dx * dx + dz * dz > 1e-6 then
			dir = Vector3.new(dx, 0, dz)
			r.dir = dir
		end
		local pos = Vector3.new(home.X + x, home.Y + y, home.Z + z)
		pose(r, CFrame.lookAt(pos, pos + dir))
	elseif pm == P_HOP then
		local t0 = r.hopT0
		if t0 == nil then
			if t < r.ev then
				return
			end
			t0 = t
			r.hopT0 = t
		end
		local u = (t - t0) / C.HOP_SECONDS
		if u >= 1 then
			r.yaw += math.pi / 2
			r.hopT0 = nil
			r.ev = t + r.pause * (0.5 + random())
			pose(r, CFrame.new(home) * CFrame.Angles(0, r.yaw, 0) * r.baseRot)
		else
			local s = u * u * (3 - 2 * u)
			pose(r, CFrame.new(home + UP * (C.HOP_HEIGHT * 4 * u * (1 - u))) * CFrame.Angles(0, r.yaw + s * math.pi / 2, 0) * r.baseRot)
		end
	elseif pm == P_LINE then
		local s = (t + r.ph) % r.cycle
		local trav, pause = r.trav, r.pause
		local frac, fwd
		if s < trav then
			frac, fwd = s / trav, true
		elseif s < trav + pause then
			frac, fwd = 1, true
		elseif s < 2 * trav + pause then
			frac, fwd = 1 - (s - trav - pause) / trav, false
		else
			frac, fwd = 0, false
		end
		if frac == r.lf then
			return
		end
		r.lf = frac
		local pos = home + r.span * frac
		local dir = if fwd then r.dir else -r.dir
		pose(r, CFrame.lookAt(pos, pos + dir))
	else -- P_JUMP
		local t0 = r.hopT0
		if t0 == nil then
			if not r.hid then
				setTransparency(r, true)
				r.hid = true
			end
			if t < r.ev then
				return
			end
			t0 = t
			r.hopT0 = t
			setTransparency(r, false)
			r.hid = false
		end
		local u = (t - t0) / C.JUMP_SECONDS
		if u >= 1 then
			r.hopT0 = nil
			r.ev = t + r.pause * (0.5 + random())
			setTransparency(r, true)
			r.hid = true
			return
		end
		local pos = home + r.dir * (C.JUMP_LENGTH * u) + UP * (C.JUMP_HEIGHT * 4 * u * (1 - u))
		local aim = r.dir * C.JUMP_LENGTH + UP * (C.JUMP_HEIGHT * 4 * (1 - 2 * u))
		pose(r, CFrame.lookAt(pos, pos + aim))
	end
end

local function stepRec(r, t)
	local k = r.k
	if k == K_SWAY then
		pose(r, r.pre * CFrame.fromAxisAngle(r.axis, r.ang * sin(TAU * t / r.per + r.ph)) * r.post)
	elseif k == K_BOB then
		pose(r, r.base + UP * (r.amp * sin(TAU * t / r.per + r.ph)))
	elseif k == K_SPIN then
		pose(r, r.pre * CFrame.fromAxisAngle(r.axis, (r.w * t) % TAU) * r.post)
	elseif k == K_PATH then
		stepPath(r, t)
	elseif k == K_FLOW then
		local tex = r.tex
		tex.OffsetStudsU = (t * r.su) % r.tu
		tex.OffsetStudsV = (t * r.sv) % r.tv
	else -- K_FLICKER
		local s = floor((t * r.hz + r.ph) * 2) % 2
		if s ~= r.fs then
			r.fs = s
			local v = if s == 0 then r.lo else r.hi
			local parts = r.parts
			for i = 1, #parts do
				parts[i].Transparency = v
			end
		end
	end
end

-- the frame --------------------------------------------------------------------------------------------------------------------
local function refreshMovers(camPos, count)
	local n = #all
	if n == 0 then
		return
	end
	local cur = refreshCursor
	for _ = 1, min(count, n) do
		cur += 1
		if cur > n then
			cur = 1
		end
		local r = all[cur]
		local b = distBucket(r, camPos)
		if b ~= r.b then
			setBucket(r, b)
		end
	end
	refreshCursor = cur
end

local function refreshFixed(camPos)
	for i = 1, #emits do
		local r = emits[i]
		local d = r.cpos - camPos
		local want = on and d:Dot(d) <= r.range * r.range
		if want ~= r.on then
			r.on = want
			r.em.Enabled = want
		end
	end
	local L = C.LIGHT
	local topD, topR, topN = Ambient._topD, Ambient._topR, 0
	local radius2 = L.RADIUS * L.RADIUS
	local maxOn = min(L.MAX_ON, #topD)
	if lightsAllowed then
		for i = 1, #lights do
			local r = lights[i]
			r.lit = false
			local d = r.cpos - camPos
			local d2 = d:Dot(d)
			if d2 <= radius2 and (topN < maxOn or d2 < topD[topN]) then
				-- insertion into the sorted nearest-N arrays
				local j = if topN < maxOn then topN + 1 else topN
				while j > 1 and topD[j - 1] > d2 do
					topD[j], topR[j] = topD[j - 1], topR[j - 1]
					j -= 1
				end
				topD[j], topR[j] = d2, r
				if topN < maxOn then
					topN += 1
				end
			end
		end
		for j = 1, topN do
			topR[j].lit = true
			topR[j] = false
		end
	else
		for i = 1, #lights do
			lights[i].lit = false
		end
	end
	for i = 1, #lights do
		local r = lights[i]
		if r.lit ~= r.on then
			r.on = r.lit
			r.li.Enabled = r.lit
		end
	end
end
Ambient._topD, Ambient._topR = table.create(C.LIGHT.MAX_ON, 0), table.create(C.LIGHT.MAX_ON, false)

local function setEnabled(v)
	if v == on then
		return
	end
	on = v
	if not v then
		for i = 1, #all do
			restoreRec(all[i])
		end
		for i = 1, #emits do
			local r = emits[i]
			r.on = false
			r.em.Enabled = false
		end
	end
end

local function poll(camPos)
	setEnabled(not reducedNow() and fxLevel() ~= 0)
	local q = qualityLevel()
	lightsAllowed = on and not (q >= 1 and q <= C.LIGHT.LOW_QUALITY_MAX) and (not isTouch() or C.LIGHTS_ON_TOUCH == true)
	refreshFixed(camPos)
end

local function runBucket(b, t, deadline)
	local arr = buckets[b]
	local n = #arr
	if n == 0 then
		return false
	end
	if clock() > deadline then -- M6 PERF-F: the slow pass or an earlier bucket used the frame's budget: nothing more this frame
		return true
	end
	local cur = cursors[b]
	if cur >= n then
		cur = 0
	end
	local iv = interval[b]
	local maxFrame = C.MAX_PER_FRAME
	local done = 0
	for i = 1, n do
		local idx = cur + i
		if idx > n then
			idx -= n
		end
		local r = arr[idx]
		if t >= r.nextAt then
			-- M6 PERF-F (TEAM CALL M6-PERFF-4): the deadline is kept per piece. Each piece carries what it cost the last times (r.cost, a
			-- running average); one that would not finish before the deadline waits for the next frame, where it goes first (a piece never
			-- starves: the first piece of a bucket in a frame always runs). Before, the clock was read every 8th piece and up to 7 pieces,
			-- a heavy model's PivotTo among them, ran past it: PERF-H's peaks 0.36-0.44 ms against 0.32.
			local c1 = clock()
			if movedFrame > 0 and c1 + (r.cost or 0) > deadline and t - r.nextAt < iv then -- (late by a whole interval: it runs anyway)
				cursors[b] = idx - 1
				return true
			end
			r.nextAt = t + iv
			stepRec(r, t)
			local c2 = clock()
			local cost = c2 - c1
			r.cost = if r.cost then r.cost * 0.75 + cost * 0.25 else cost
			if cost > pieceMax then
				pieceMax, pieceMaxKind = cost, r.k
			end
			movedFrame += 1
			done += 1
			if movedFrame >= maxFrame or c2 > deadline then
				cursors[b] = idx
				return true
			end
		end
	end
	cursors[b] = cur
	return false
end

local function currentCamPos(): Vector3?
	if camOverride then
		return camOverride
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return nil
	end
	return cam.CFrame.Position
end

local function endFrame(c0, broke)
	local ms = (clock() - c0) * 1000
	frames += 1
	winFrames += 1
	winMs += ms
	if ms > peakMs then
		peakMs = ms
	end
	if ms > C.BUDGET_MS then
		overFrames += 1
	end
	if broke then
		winBreaks += 1
		totalBreaks += 1
	end
	if winFrames >= C.WINDOW_FRAMES then
		avgMs = winMs / winFrames
		if winBreaks >= C.SQUEEZE_BREAKS then
			if squeeze < 2 then
				squeeze += 1
			end
			cleanWindows = 0
		elseif winBreaks == 0 then
			cleanWindows += 1
			if cleanWindows >= C.RELAX_WINDOWS and squeeze > 0 then
				squeeze -= 1
				cleanWindows = 0
			end
		else
			cleanWindows = 0
		end
		winFrames, winMs, winBreaks = 0, 0, 0
	end
end

function Ambient.step(dt)
	local c0 = clock()
	tNow = tOverride or c0
	local camPos = currentCamPos()
	if not camPos then
		return
	end
	haveCam = true
	if (camPos - fullPos).Magnitude > C.TELEPORT_STUDS then
		needFull = true
	end
	lastCam = camPos
	if needFull then
		needFull = false
		fullPos = camPos
		refreshMovers(camPos, #all)
		poll(camPos)
		pollT = 0
	end
	pollT += dt
	if pollT >= C.POLL_S then
		pollT = 0
		local p0 = clock()
		poll(camPos)
		local pms = (clock() - p0) * 1000
		if pms > pollPeakMs then
			pollPeakMs = pms
		end
	end
	if not on then
		endFrame(c0, false)
		return
	end
	local deadline = c0 + C.BUDGET_MS / 1000
	movedFrame = 0
	refreshMovers(camPos, C.REFRESH_SLICE)
	local t = tNow
	local broke = false
	for b = 1, 3 - squeeze do
		if runBucket(b, t, deadline) then
			broke = true
			break
		end
	end
	endFrame(c0, broke)
end

-- public ----------------------------------------------------------------------------------------------------------------------
function Ambient.active(): boolean
	return started and on
end

function Ambient.count(): number
	return #all + #emits + #lights
end

function Ambient.stats()
	local emitsOn, lightsOn = 0, 0
	for i = 1, #emits do
		if emits[i].on then
			emitsOn += 1
		end
	end
	for i = 1, #lights do
		if lights[i].on then
			lightsOn += 1
		end
	end
	local out = {}
	for _, r in ipairs(all) do
		if r.b == 4 then
			out[1] = (out[1] or 0) + 1
		end
	end
	local rej = 0
	for _, n in pairs(rejected) do
		rej += n
	end
	return {
		on = on, lightsAllowed = lightsAllowed, movers = #all, near = #buckets[1], mid = #buckets[2], far = #buckets[3],
		out = out[1] or 0, emits = #emits, emitsOn = emitsOn, lights = #lights, lightsOn = lightsOn, squeeze = squeeze,
		avgMs = avgMs, peakMs = peakMs, frames = frames, breaks = totalBreaks, movedLastFrame = movedFrame, rejected = rej,
		overFrames = overFrames, pollPeakMs = pollPeakMs, pieceMaxMs = pieceMax * 1000, pieceMaxKind = pieceMaxKind,
	}
end

function Ambient._resetPeak()
	peakMs, overFrames, pollPeakMs, pieceMax, pieceMaxKind = 0, 0, 0, 0, 0
end

function Ambient._setCamera(v: Vector3?)
	camOverride = v
	needFull = true
end

function Ambient._setTime(v: number?)
	tOverride = v
end

function Ambient._reset()
	for _, c in pairs(conns) do
		c:Disconnect()
	end
	table.clear(conns)
	for _, byTag in pairs(recs) do
		for inst, r in pairs(byTag) do
			pcall(restoreRec, r)
			if r.k == K_EMIT then
				r.em.Enabled = false
			elseif r.k == K_LIGHT then
				r.li.Enabled = false
			end
			byTag[inst] = nil
		end
	end
	table.clear(posed)
	table.clear(all)
	for i = 1, 3 do
		table.clear(buckets[i])
		cursors[i] = 0
	end
	table.clear(emits)
	table.clear(lights)
	table.clear(rejected)
	table.clear(warned)
	refreshCursor, pollT, movedFrame = 0, 0, 0
	winFrames, winMs, winBreaks, cleanWindows, squeeze = 0, 0, 0, 0, 0
	avgMs, peakMs, frames, totalBreaks = 0, 0, 0, 0
	overFrames, pollPeakMs, pieceMax, pieceMaxKind = 0, 0, 0, 0
	haveCam, needFull, on, lightsAllowed = false, true, true, false
	camOverride, tOverride = nil, nil
	Ambient._override = {}
	started, manual = false, false
end

function Ambient.start(ctx)
	if started then
		return
	end
	started = true
	manual = type(ctx) == "table" and ctx.manual == true
	tNow = tOverride or clock()
	local cp = currentCamPos()
	if cp then
		lastCam, haveCam, fullPos = cp, true, cp
	end
	for tag in pairs(KIND_OF_TAG) do
		recs[tag] = recs[tag] or {}
		local add, rem = onAdded(tag), onRemoved(tag)
		for _, inst in ipairs(CollectionService:GetTagged(tag)) do
			add(inst)
		end
		table.insert(conns, CollectionService:GetInstanceAddedSignal(tag):Connect(add))
		table.insert(conns, CollectionService:GetInstanceRemovedSignal(tag):Connect(rem))
	end
	needFull = true
	if not manual then
		table.insert(conns, RunService.Heartbeat:Connect(Ambient.step))
	end
end

return Ambient
