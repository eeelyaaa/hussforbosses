--!nonstrict
-- Controllers/Feel: the client Feel layer (M3, the manager's F11 "more feedback ... screen shakes ... getting hit";
-- team/requirements/m3-feel.md). Every number is Config.Feel; every colour is Skin.Effects.feel.
-- It decides nothing and changes no gameplay value: it listens to what the other controllers and the server already say
-- and answers with camera motion, screen-edge pulses, number pops, particles and haptics.
--
-- Started by Main.client.lua's AUTO_START seam (M2-01: a module added at M2 or later with AUTO_START = true gets
-- start(ctx) once), so Main needed no edit.
--
-- Camera: trauma shake + directional kick + one-shot punches, written ON TOP of whatever the camera owner wrote this
-- frame (RenderStep priority Camera + 1). If the camera still holds what Feel wrote last frame (a Scriptable camera
-- nobody moves, the fight camera), Feel takes its own offset back out first; if anyone else wrote it, Feel builds on
-- theirs. At rest Feel writes nothing at all.
-- Hit stop: holds the LOCAL character's AnimationTracks (and Feel's own clock) for a few frames. Never a clock, never
-- gameplay timing, never the hold bar, never a boss (BossMoves owns its tweens).
-- Overlays: a full-screen edge ScreenGui UNDER the HUD (the Huss button and the hold bar always draw over it; exempt from
-- the stud-tile rule: it is the screen's edge, not a panel) and a small top ScreenGui for heart shards and the boss card,
-- placed clear of the Huss button and the bar. At most one overlay onset per Config.Feel.OVERLAY.MIN_GAP_S (photosensitivity).
--
-- API:
--   Feel.start(ctx)                    Main's seam: builds, binds the step, wires every source
--   Feel.play(name, info?) -> fired    one event of Config.Feel.EVENTS; info: { from: Vector3?, at: Vector3?, boss: Model?,
--                                      creatureId: string?, damage: number?, size: string?, n: number?, big: boolean? }
--                                      fired = { trauma, dir, punch, hitStop, slowmo, edge, pulse, desat, haptic, particles,
--                                      bar, glove, card, button } booleans: what this call actually did (for the check)
--   Feel.setOptions{ shake: boolean?, reducedMotion: boolean? }   Settings rows "Screen shake" / "Reduced motion"
--   Feel.options() -> { shake, reducedMotion }
--   Feel.onEvent(fn(name, info)) -> disconnect   for Controllers/Audio (M4): every event, after its feedback. M4-05: Audio subscribes here;
--                                      the row eventAnnounce ({ key, kind } from Ui/EventBanner) is the banner's haptic, Audio ignores it
--   Feel.damageNumber(boss, amount, kind)  kind 'hit'|'perfect'|'crit'
--   Feel.hitStop(seconds) / Feel.slowmo(speed, seconds)
--   Feel.heartbeat(on)                 the last-heart edge pulse
--   Feel.cameraOffset() -> CFrame      the offset Feel applies this frame (identity at rest)
--   Feel.step(dt)                      one frame (bound to RenderStep in play; the check calls it by hand)
--   Feel.setup(o)                      headless build for the check: { camera, guiParent, fxParent, lighting, character,
--                                      clock, viewport, manual = true }
--   Feel.counts, Feel.stats, Feel.poolSizes(), Feel.destroy()
-- Test hooks (Studio): FeelShow = '<event>' plays it once on demand (cleared after); FeelOptions = 'shake=on|off,reduced=on|off'.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Skin = require(Shared:WaitForChild("Skin"))
local TestHooks = require(Shared:WaitForChild("TestHooks"))

local F = Config.Feel
local SH, PU, HS, OV, PO, PA, HA = F.SHAKE, F.PUNCH, F.HITSTOP, F.OVERLAY, F.POPS, F.PARTICLES, F.HAPTIC

local Feel = { AUTO_START = true }
Feel.counts = {} :: { [string]: number }
Feel.stats = { flashStarts = 0, flashMerged = 0, hitStops = 0, hitStopsDropped = 0, haptics = 0, emitted = 0, writes = 0, undone = 0, built = 0 }
Feel.flashLog = {} :: { number } -- onset times (the check reads the rate); ring of 32

local opts = { shake = true, reducedMotion = false }
local S: any = nil -- built state
local listeners: { (string, any) -> () } = {}
local ctx: any = nil

local function fx(key: string): Color3
	local t = Skin.Effects and Skin.Effects.feel
	local c = t and t[key]
	if typeof(c) == "Color3" then
		return c
	end
	return Skin.Tokens.colors.white
end

local function now(): number
	return if S and S.clock then S.clock() else os.clock()
end

local function cameraMotion(): boolean
	return opts.shake and not opts.reducedMotion
end

-- ================================================================================================ camera
local shake = { trauma = 0, dirAmp = 0, dirVec = Vector3.zero, dirT0 = 0, ft = 0 }
local punches = {} -- pooled slots: { t0, dur, pos, up, pitch, roll, live }
for i = 1, PU.SLOTS do
	punches[i] = { t0 = 0, dur = 0, pos = 0, up = 0, pitch = 0, roll = 0, live = false }
end
local lastWritten: CFrame? = nil
local lastOffset: CFrame? = nil
-- M4 integration (TEAM CALL M4-INT-3, the G15 shake peak): the owner's CFrame under our last write, kept as it was. Taking the
-- offset back out with lastWritten * lastOffset:Inverse() every frame lost a little of the rotation to float32 rounding each
-- time; on a camera nobody rewrites (the fight camera, a hit stop) |LookVector| fell below the same() test after ~6 frames,
-- Feel took its own write for the owner's and the shake stayed in the camera (13.7 studs in the Feel check).
local lastBase: CFrame? = nil
local currentOffset = CFrame.identity

-- a CFrame read back from the engine is re-normalised: compare with a tolerance
local function same(a: CFrame?, b: CFrame?): boolean
	if a == nil or b == nil then
		return false
	end
	return (a.Position - b.Position).Magnitude < 1e-3 and a.LookVector.Unit:Dot(b.LookVector.Unit) > 0.999999 and a.UpVector.Unit:Dot(b.UpVector.Unit) > 0.999999
end

local function addTrauma(t: number)
	shake.trauma = math.min(SH.MAX_TRAUMA, shake.trauma + t)
end

local function addPunch(p)
	local slot, oldest = nil, nil
	for _, s in ipairs(punches) do
		if not s.live then
			slot = s
			break
		end
		if not oldest or s.t0 < oldest.t0 then
			oldest = s
		end
	end
	slot = slot or oldest
	slot.t0, slot.dur = shake.ft, math.max(p.dur or 0.1, 0.01)
	slot.pos, slot.up, slot.pitch, slot.roll = p.pos or 0, p.up or 0, p.pitch or 0, p.roll or 0
	slot.live = true
end

-- dir in WORLD space (from the source to the camera); stored in camera space at the kick
local function addKick(amount: number, from: Vector3?)
	local cam = S and S.camera
	local v = Vector3.new(0, 0, 1) -- straight back
	if cam and from then
		local cf = cam.CFrame
		local w = cf.Position - from
		w = Vector3.new(w.X, 0, w.Z)
		if w.Magnitude > 0.01 then
			local l = cf:VectorToObjectSpace(w.Unit)
			v = Vector3.new(l.X, 0, l.Z)
			v = if v.Magnitude > 0.01 then v.Unit else Vector3.new(0, 0, 1)
		end
	end
	shake.dirVec = v
	shake.dirAmp = math.min(SH.MAX_DIR, amount)
	shake.dirT0 = shake.ft
end

local function computeOffset(): CFrame
	if not cameraMotion() then
		return CFrame.identity
	end
	local ft = shake.ft
	local px, py, pz, rx, ry, rz = 0, 0, 0, 0, 0, 0
	local s = shake.trauma ^ SH.EXPONENT
	if s > SH.REST_EPS then
		local f = ft * SH.FREQ_HZ
		px = math.noise(1.3, f) * SH.MAX_POS * s
		py = math.noise(7.1, f) * SH.MAX_POS * s
		rx = math.rad(math.noise(13.7, f) * SH.MAX_PITCH_YAW * s)
		ry = math.rad(math.noise(19.3, f) * SH.MAX_PITCH_YAW * s)
		rz = math.rad(math.noise(23.9, f) * SH.MAX_ROLL * s)
	end
	if shake.dirAmp > 0 then
		local age = ft - shake.dirT0
		local env = shake.dirAmp * math.exp(-SH.DIR_DECAY * age)
		local a = env * math.cos(2 * math.pi * SH.DIR_FREQ_HZ * age)
		if env < SH.REST_EPS then
			shake.dirAmp = 0
		else
			local v = shake.dirVec
			px += v.X * a
			pz += v.Z * a
			rz += math.rad(-v.X * a * 2) -- the view rolls a little with a side hit
		end
	end
	local ppos, pup, ppitch, proll = 0, 0, 0, 0
	for _, sl in ipairs(punches) do
		if sl.live then
			local age = ft - sl.t0
			if age >= sl.dur then
				sl.live = false
			else
				local k = math.sin(math.pi * age / sl.dur)
				ppos += sl.pos * k
				pup += sl.up * k
				ppitch += sl.pitch * k
				proll += sl.roll * k
			end
		end
	end
	ppos = math.clamp(ppos, -PU.MAX_POS, PU.MAX_POS)
	pup = math.clamp(pup, -PU.MAX_POS, PU.MAX_POS)
	ppitch = math.clamp(ppitch, -PU.MAX_ANGLE, PU.MAX_ANGLE)
	proll = math.clamp(proll, -PU.MAX_ANGLE, PU.MAX_ANGLE)
	px, py, pz = px, py + pup, pz - ppos -- camera looks down -Z: a positive punch moves in
	rx += math.rad(ppitch)
	rz += math.rad(proll)
	if px == 0 and py == 0 and pz == 0 and rx == 0 and ry == 0 and rz == 0 then
		return CFrame.identity
	end
	return CFrame.new(px, py, pz) * CFrame.fromEulerAnglesYXZ(rx, ry, rz)
end

local function applyCamera(offset: CFrame)
	local cam = S.camera
	if not cam then
		return
	end
	local cur = cam.CFrame
	local base = cur
	if lastWritten and lastOffset and same(cur, lastWritten) then
		base = lastBase or (lastWritten * lastOffset:Inverse()) -- nobody moved it since our write: the owner's CFrame, exactly
		Feel.stats.undone += 1
	end
	local atRest = offset == CFrame.identity
	if atRest then
		if lastWritten and same(cur, lastWritten) then
			cam.CFrame = base -- the owner's camera, exactly
			Feel.stats.writes += 1
		end
		lastWritten, lastOffset, lastBase = nil, nil, nil
		return
	end
	cam.CFrame = base * offset
	Feel.stats.writes += 1
	lastWritten, lastOffset, lastBase = cam.CFrame, offset, base
end

-- Before the camera owner runs (RenderStep Camera - 1): give it back its own CFrame, so a camera that reads its last
-- CFrame (the default camera reads its look vector from it) never builds on our shake.
function Feel.undoCamera()
	local cam = S and S.camera
	if cam and lastWritten and lastOffset and same(cam.CFrame, lastWritten) then
		cam.CFrame = lastBase or (lastWritten * lastOffset:Inverse())
		Feel.stats.undone += 1
	end
	lastWritten, lastOffset, lastBase = nil, nil, nil
end

-- ================================================================================================ hit stop / slow-mo
local held = setmetatable({}, { __mode = "k" }) -- track -> its own speed
local timePhase = { stopUntil = 0, slowUntil = 0, slowSpeed = 1, lastReq = -1e9 }

local function localAnimator(): Animator?
	local char = S and S.character
	if char == nil then
		local lp = Players.LocalPlayer
		char = lp and lp.Character
	end
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum and hum:FindFirstChildOfClass("Animator")
end

local function setTracks(mult: number)
	local anim = localAnimator()
	if not anim then
		return
	end
	for _, tr in ipairs(anim:GetPlayingAnimationTracks()) do
		if held[tr] == nil then
			held[tr] = tr.Speed
		end
		tr:AdjustSpeed(held[tr] * mult)
	end
end

local function releaseTracks()
	for tr, sp in pairs(held) do
		if tr.IsPlaying then
			tr:AdjustSpeed(sp)
		end
		held[tr] = nil
	end
end

function Feel.hitStop(sec: number): boolean
	if opts.reducedMotion and not HS.REDUCED then
		return false
	end
	local t = now()
	if t - timePhase.lastReq < HS.MIN_GAP_S then
		Feel.stats.hitStopsDropped += 1
		return false
	end
	timePhase.lastReq = t
	sec = math.min(sec, HS.MAX_S)
	timePhase.stopUntil = math.max(timePhase.stopUntil, t + sec)
	Feel.stats.hitStops += 1
	setTracks(0)
	return true
end

function Feel.slowmo(speed: number, sec: number): boolean
	if opts.reducedMotion and not HS.REDUCED then
		return false
	end
	local t = now()
	timePhase.slowSpeed = math.clamp(speed, 0.05, 1)
	timePhase.slowUntil = math.max(timePhase.stopUntil, t) + sec
	if t >= timePhase.stopUntil then
		setTracks(timePhase.slowSpeed)
	end
	return true
end

-- 0 while stopped, the slow speed in a slow-mo, else 1
local function timeScale(t: number): number
	if t < timePhase.stopUntil then
		return 0
	elseif t < timePhase.slowUntil then
		return timePhase.slowSpeed
	end
	return 1
end

local lastScale = 1
local function stepTime(t: number)
	local sc = timeScale(t)
	if sc ~= lastScale then
		if sc == 1 then
			releaseTracks()
		else
			setTracks(sc)
		end
		lastScale = sc
	end
	return sc
end

-- ================================================================================================ overlays
local edge = { color = "hit", alpha = 0, t0 = 0, dur = 0, live = false, lastOnset = -1e9 }
local beat = { on = false, color = "hit", alpha = 0, period = 1, t0 = 0 }
local desat = { t0 = 0, live = false }

local function stepGradient(rotation: number): UIGradient
	local g = Instance.new("UIGradient")
	g.Rotation = rotation
	-- hard bands from the edge in (style guide 7: nothing soft): outer strongest
	local n = math.clamp(OV.STEPS, 1, 9)
	local keys = {}
	for i = 0, n - 1 do
		local tr = i / n -- 0 at the edge, then 1/3, 2/3: each band flat, a hard step between bands
		local x0 = if i == 0 then 0 else i / n + 0.002
		local x1 = if i == n - 1 then 1 else (i + 1) / n
		table.insert(keys, NumberSequenceKeypoint.new(x0, tr))
		table.insert(keys, NumberSequenceKeypoint.new(x1, tr))
	end
	g.Transparency = NumberSequence.new(keys)
	return g
end

local function buildEdges(gui: Instance)
	local holder = Instance.new("Frame")
	holder.Name = "Edges"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Visible = false
	holder.Parent = gui
	local sides = {}
	for _, spec in ipairs({
		{ "Top", 90, Vector2.new(0, 0) },
		{ "Bottom", 270, Vector2.new(0, 1) },
		{ "Left", 0, Vector2.new(0, 0) },
		{ "Right", 180, Vector2.new(1, 0) },
	}) do
		local f = Instance.new("Frame")
		f.Name = spec[1]
		f.BorderSizePixel = 0
		f.AnchorPoint = spec[3]
		f.Position = UDim2.fromScale(spec[3].X, spec[3].Y)
		f.BackgroundTransparency = 1
		stepGradient(spec[2]).Parent = f
		f.Parent = holder
		sides[spec[1]] = f
	end
	return holder, sides
end

local function layoutEdges()
	local vp = S.viewport or (S.camera and S.camera.ViewportSize) or Vector2.new(874, 402)
	local short = math.min(vp.X, vp.Y)
	local band = math.floor(short * OV.EDGE_SHARE + 0.5)
	S.sides.Top.Size = UDim2.new(1, 0, 0, band)
	S.sides.Bottom.Size = UDim2.new(1, 0, 0, band)
	S.sides.Left.Size = UDim2.new(0, band, 1, 0)
	S.sides.Right.Size = UDim2.new(0, band, 1, 0)
end

local function recordOnset(t: number)
	Feel.stats.flashStarts += 1
	table.insert(Feel.flashLog, t)
	if #Feel.flashLog > 32 then
		table.remove(Feel.flashLog, 1)
	end
end

local function pulseEdge(colorKey: string, alpha: number, dur: number): boolean
	local t = now()
	if opts.reducedMotion then
		alpha *= OV.REDUCED_ALPHA_MULT
	end
	if edge.live and t - edge.lastOnset < OV.MIN_GAP_S then
		-- too soon for a new onset: the running pulse takes the stronger colour and alpha, no new flash
		if alpha > edge.alpha then
			edge.alpha, edge.color = alpha, colorKey
		end
		edge.dur = math.max(edge.dur, (t - edge.t0) + dur * 0.5)
		Feel.stats.flashMerged += 1
		return true
	end
	if t - edge.lastOnset < OV.MIN_GAP_S then
		Feel.stats.flashMerged += 1
		return false
	end
	edge.color, edge.alpha, edge.t0, edge.dur, edge.live, edge.lastOnset = colorKey, alpha, t, dur, true, t
	recordOnset(t)
	layoutEdges()
	return true
end

function Feel.heartbeat(on: boolean, colorKey: string?, alpha: number?, period: number?)
	if on and not beat.on then
		beat.t0 = now()
	end
	beat.on = on
	if colorKey then
		beat.color = colorKey
	end
	if alpha then
		beat.alpha = alpha
	end
	if period then
		beat.period = math.max(period, OV.MIN_GAP_S + 0.01) -- never faster than the photosensitivity floor
	end
	if on then
		layoutEdges()
	end
end

local function setEdgeLook(colorKey: string, a: number)
	local col = fx(colorKey)
	local tr = 1 - math.clamp(a, 0, 1)
	for _, f in pairs(S.sides) do
		f.BackgroundColor3 = col
		f.BackgroundTransparency = tr
	end
end

local function stepOverlays(t: number)
	local a, key = 0, edge.color
	if edge.live then
		local age = t - edge.t0
		if age >= edge.dur then
			edge.live = false
		else
			-- snaps in (one frame), holds 20 percent, falls linearly
			local k = if age < edge.dur * 0.2 then 1 else 1 - (age - edge.dur * 0.2) / (edge.dur * 0.8)
			a = edge.alpha * k
		end
	end
	if beat.on then
		local b
		if opts.reducedMotion then
			b = beat.alpha * OV.REDUCED_ALPHA_MULT * 0.5 -- steady, no pulse
		else
			local ph = ((t - beat.t0) % beat.period) / beat.period
			-- a double thump (lub-dub) inside one period: two short hard bumps, one onset per period counted
			local thump = if ph < 0.12 then 1 elseif ph < 0.22 then 0.35 elseif ph < 0.32 then 0.75 else 0
			b = beat.alpha * thump
		end
		if b > a then
			a, key = b, beat.color
		end
	end
	if a > 0.002 then
		S.edges.Visible = true
		setEdgeLook(key, a)
	elseif S.edges.Visible then
		S.edges.Visible = false
	end
	-- desaturate
	if S.cc then
		if desat.live then
			local age = t - desat.t0
			if age >= OV.DESAT_S then
				desat.live = false
				S.cc.Saturation = 0
				S.cc.Enabled = false
			else
				local k = math.sin(math.pi * age / OV.DESAT_S)
				S.cc.Enabled = true
				S.cc.Saturation = OV.DESAT * k
			end
		end
	end
end

-- ================================================================================================ number pops (pooled)
local pops = {} -- { gui, label, stroke, live, t0, boss, h, ox, oz, scale, color }
local function buildPop(parent: Instance)
	local bb = Instance.new("BillboardGui")
	bb.Name = "HFB_FeelPop"
	bb.AlwaysOnTop = false -- world-label rule: sized in studs, drawn in the world (a boss part may hide it; it rises above the head)
	bb.Size = UDim2.fromScale(4.8, 1.6) -- studs; set per pop from the boss's H
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.Enabled = false
	bb.MaxDistance = 150
	local l = Instance.new("TextLabel")
	l.Name = "N"
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.TextScaled = true
	l.FontFace = S.font
	l.Text = ""
	l.Parent = bb
	local st = Instance.new("UIStroke")
	st.Color = fx("ink")
	st.Thickness = 2
	st.Parent = l
	bb.Parent = parent
	Feel.stats.built += 1
	return { gui = bb, label = l, stroke = st, live = false, t0 = 0, h = 4, ox = 0, oz = 0, scale = 1 }
end

local function bossPart(boss: Model): BasePart?
	local p = boss.PrimaryPart or boss:FindFirstChild("Body")
	if p and p:IsA("BasePart") then
		return p
	end
	return boss:FindFirstChildWhichIsA("BasePart", true)
end

local function tierOf(id: any): number?
	return tonumber(string.match(tostring(id or ""), "_t(%d+)$") or "")
end

local function short(n: number): string
	if S.short then
		local ok, s = pcall(S.short, n)
		if ok and type(s) == "string" then
			return s
		end
	end
	return tostring(math.floor(n + 0.5))
end

function Feel.damageNumber(boss: Model?, amount: number, kind: string): boolean
	if not (S and boss and boss.Parent) then
		return false
	end
	local part = bossPart(boss)
	if not part then
		return false
	end
	local slot = nil
	for _, p in ipairs(pops) do
		if not p.live then
			slot = p
			break
		end
	end
	if not slot then -- all busy: reuse the oldest (the pool never grows)
		for _, p in ipairs(pops) do
			if not slot or p.t0 < slot.t0 then
				slot = p
			end
		end
	end
	local h = boss:GetAttribute("H")
	h = if typeof(h) == "number" then h else (boss:GetExtentsSize().Y)
	local size = math.max(PO.MIN_STUDS, h * PO.SIZE_H) * (if kind == "crit" then PO.CRIT_SCALE else 1)
	slot.h, slot.size = h, size
	slot.ox = (math.random() - 0.5) * PO.SPREAD * h / 2
	slot.oz = (math.random() - 0.5) * PO.SPREAD * h / 4
	local tier = tierOf(boss:GetAttribute("CreatureId"))
	local tfx = Skin.Effects.tierFx and tier and Skin.Effects.tierFx[tier]
	slot.label.TextColor3 = if kind == "perfect" or kind == "crit" then fx("perfect") elseif tfx then tfx.main else fx("damage")
	slot.label.Text = "-" .. short(amount)
	slot.gui.Adornee = part
	slot.gui.Size = UDim2.fromScale(size * 3, size)
	slot.live, slot.t0, slot.base = true, shake.ft, part.Size.Y / 2
	slot.gui.Enabled = true
	return true
end

local function stepPops(ft: number)
	for _, p in ipairs(pops) do
		if p.live then
			local age = ft - p.t0
			if age >= PO.LIFE_S then
				p.live = false
				p.gui.Enabled = false
				p.gui.Adornee = nil
			else
				local k = age / PO.LIFE_S
				local sc = if age < 0.08 then PO.POP_SCALE - (PO.POP_SCALE - 1) * (age / 0.08) else 1
				p.gui.Size = UDim2.fromScale(p.size * 3 * sc, p.size * sc)
				p.gui.StudsOffsetWorldSpace = Vector3.new(p.ox, p.h * 0.6 + p.h * PO.RISE_H * k, p.oz)
				local fade = if k > 0.7 then (k - 0.7) / 0.3 else 0
				p.label.TextTransparency = fade
				p.stroke.Transparency = fade
			end
		end
	end
end

-- heart shards (top gui, pooled frames)
local shards = {}
local function buildShard(parent: Instance)
	local f = Instance.new("Frame")
	f.Name = "Shard"
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(PO.SHARD_PX, PO.SHARD_PX)
	f.Visible = false
	f.Parent = parent
	Feel.stats.built += 1
	return { f = f, live = false, t0 = 0, x = 0, y = 0, dx = 0, dy = 0 }
end

local function throwShards(at: Vector2)
	local n = 0
	for _, s in ipairs(shards) do
		if not s.live and n < PO.SHARDS then
			n += 1
			local ang = (n / PO.SHARDS) * 2 * math.pi + math.random() * 0.6
			s.live, s.t0, s.x, s.y = true, shake.ft, at.X, at.Y
			s.dx, s.dy = math.cos(ang) * PO.SHARD_FLY_PX, math.sin(ang) * PO.SHARD_FLY_PX - 6
			s.f.BackgroundColor3 = fx("shard")
			s.f.BackgroundTransparency = 0
			s.f.Visible = true
		end
	end
	return n
end

local function stepShards(ft: number)
	for _, s in ipairs(shards) do
		if s.live then
			local age = ft - s.t0
			if age >= PO.SHARD_S then
				s.live = false
				s.f.Visible = false
			else
				local k = age / PO.SHARD_S
				local e = 1 - (1 - k) * (1 - k) -- Quad Out
				s.f.Position = UDim2.fromOffset(s.x + s.dx * e, s.y + s.dy * e + 30 * k * k)
				s.f.BackgroundTransparency = k
				s.f.Rotation = 90 * k
			end
		end
	end
end

-- the boss-defeated card (one, reused)
local card = { live = false, t0 = 0 }
local function buildCard(parent: Instance)
	local f = Instance.new("Frame")
	f.Name = "BossCard"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, PO.CARD_Y)
	f.Size = UDim2.fromOffset(320, 70)
	f.BorderSizePixel = 0
	f.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Skin.Tokens.ui.radiusPx or 6)
	corner.Parent = f
	local st = Instance.new("UIStroke")
	st.Color = fx("ink")
	st.Thickness = Skin.Tokens.ui.outlinePx or 3
	st.Parent = f
	local sc = Instance.new("UIScale")
	sc.Parent = f
	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, -16, 0.62, 0)
	name.Position = UDim2.fromOffset(8, 2)
	name.TextScaled = true
	name.FontFace = S.font
	name.TextColor3 = fx("white")
	name.Parent = f
	local ns = Instance.new("UIStroke")
	ns.Color = fx("ink")
	ns.Thickness = 2
	ns.Parent = name
	local tier = name:Clone()
	tier.Name = "Tier"
	tier.Size = UDim2.new(1, -16, 0.32, 0)
	tier.Position = UDim2.new(0, 8, 0.64, 0)
	tier.Parent = f
	f.Parent = parent
	card.f, card.scale, card.name, card.tier = f, sc, name, tier
	Feel.stats.built += 1
end

local function showCard(creatureId: string?)
	if not card.f then
		return false
	end
	local tier = tierOf(creatureId)
	local tfx = Skin.Effects.tierFx and tier and Skin.Effects.tierFx[tier]
	card.f.BackgroundColor3 = if tfx then tfx.main else fx("white")
	card.name.Text = tostring(Skin.get("Names.creatures." .. tostring(creatureId)) or "")
	card.tier.Text = tostring(tier and (if tier == 0 then Skin.get("Names.rarity.starter") else Skin.get("Names.tiers." .. tier)) or "") -- M5-B-2: tier 0 = the Starter
	card.live, card.t0 = true, shake.ft
	card.f.Visible = true
	return true
end

local function stepCard(ft: number)
	if not card.live then
		return
	end
	local age = ft - card.t0
	local total = PO.CARD_S
	if age >= total then
		card.live = false
		card.f.Visible = false
		return
	end
	local s
	if age < PO.CARD_IN_S then
		local k = age / PO.CARD_IN_S
		s = 1.12 * (1 - (1 - k) ^ 3) -- out to 1.12
	elseif age < PO.CARD_IN_S + 0.06 then
		s = 1.12 - 0.12 * ((age - PO.CARD_IN_S) / 0.06)
	elseif age > total - PO.CARD_OUT_S then
		s = math.max(0, 1 - (age - (total - PO.CARD_OUT_S)) / PO.CARD_OUT_S)
	else
		s = 1
	end
	local ks = 1
	if S.kit and type(S.kit.scale) == "function" then
		local ok, v = pcall(S.kit.scale)
		ks = if ok and typeof(v) == "number" and v > 0 then v else 1
	end
	card.scale.Scale = s * ks
end

-- ================================================================================================ particles (pooled)
local emitters = {} -- kind -> { part, pe }
local function buildEmitter(parent: Instance, kind: string, spec)
	local p = Instance.new("Part")
	p.Name = "FeelFx_" .. kind
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.Texture = Skin.Effects.square or ""
	pe.LightEmission = 0
	pe.Size = NumberSequence.new(spec.size, 0)
	pe.Speed = NumberRange.new(spec.speed[1], spec.speed[2])
	pe.Lifetime = NumberRange.new(spec.life[1], spec.life[2])
	pe.SpreadAngle = Vector2.new(spec.spread, spec.spread)
	pe.Acceleration = Vector3.new(0, -workspace.Gravity * 0.35, 0)
	pe.RotSpeed = NumberRange.new(-240, 240)
	pe.Rotation = NumberRange.new(0, 360)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Parent = p
	p.Parent = parent
	emitters[kind] = { part = p, pe = pe }
	Feel.stats.built += 1
end

local function quality(): number
	local bf = ctx and ctx.BossFx
	if bf and type(bf.level) == "function" then
		local ok, l = pcall(bf.level)
		if ok and typeof(l) == "number" then
			return l
		end
	end
	return 3
end

local function emit(kind: string, at: Vector3?, n: number, c1: Color3, c2: Color3?): number
	local e = emitters[kind]
	if not (e and at and n > 0) then
		return 0
	end
	local q = quality()
	if q <= 0 then
		return 0
	end
	local cap = if kind == "confetti" then PA.MAX_CELEBRATION else PA.MAX_HIT
	if q <= 1 then
		n = math.ceil(n * 0.5)
	end
	n = math.min(n, cap)
	e.part.CFrame = CFrame.new(at)
	e.pe.Color = if c2 then ColorSequence.new({ ColorSequenceKeypoint.new(0, c1), ColorSequenceKeypoint.new(0.499, c1), ColorSequenceKeypoint.new(0.5, c2), ColorSequenceKeypoint.new(1, c2) }) else ColorSequence.new(c1)
	e.pe:Emit(n)
	Feel.stats.emitted += n
	return n
end

-- ================================================================================================ haptics
local hapticState = { motorUntil = 0, last = -1e9, effects = {} }
local function haptic(h): boolean
	if not (HA.ENABLED and h) then
		return false
	end
	local t = now()
	if t - hapticState.last < HA.MIN_GAP_S then
		return false
	end
	hapticState.last = t
	local did = false
	if S.manual then
		Feel.stats.haptics += 1
		return true -- the check has no device: counted as fired
	end
	local okHS, HSvc = pcall(game.GetService, game, "HapticService")
	if okHS and HSvc and UserInputService.GamepadEnabled then
		local ok, sup = pcall(HSvc.IsMotorSupported, HSvc, Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Large)
		if ok and sup then
			pcall(HSvc.SetMotor, HSvc, Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Large, math.clamp(h.strength or 0.5, 0, 1))
			hapticState.motorUntil = t + (h.dur or 0.05)
			hapticState.hs = HSvc
			did = true
		end
	end
	if UserInputService.TouchEnabled then
		local kind = h.kind or "GameplayCollision"
		local eff = hapticState.effects[kind]
		if eff == nil then
			local ok, inst = pcall(function()
				local e = Instance.new("HapticEffect")
				local okT = pcall(function()
					e.Type = (Enum :: any).HapticEffectType[kind]
				end)
				if not okT then
					e.Type = (Enum :: any).HapticEffectType.GameplayExplosion
				end
				e.Parent = S.fxParent
				return e
			end)
			eff = if ok then inst else false
			hapticState.effects[kind] = eff
		end
		if eff then
			pcall(eff.Play, eff)
			did = true
		end
	end
	if did then
		Feel.stats.haptics += 1
	end
	return did
end

local function stepHaptics(t: number)
	if hapticState.motorUntil > 0 and t >= hapticState.motorUntil then
		hapticState.motorUntil = 0
		local hs = hapticState.hs
		if hs then
			pcall(hs.SetMotor, hs, Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Large, 0)
		end
	end
end

-- ================================================================================================ bag recoil, gloves, bar
local bag = { body = nil, live = false, t0 = 0, baseCF = CFrame.identity, baseSize = Vector3.one, written = nil, n = 1, axis = Vector3.xAxis }
local function myRoot(): BasePart?
	local char = S and S.character
	if char == nil then
		local lp = Players.LocalPlayer
		char = lp and lp.Character
	end
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function findBag(): BasePart?
	if S.bagOverride then
		return S.bagOverride
	end
	local root = myRoot()
	local plots = workspace:FindFirstChild("Plots") -- stream-ok: no plots streamed in = no recoil
	if not (root and plots) then
		return nil
	end
	local best, bestD = nil, F.BAG.FIND_RADIUS
	for _, plot in ipairs(plots:GetChildren()) do
		local b = plot:FindFirstChild("Bag")
		local body = b and b:FindFirstChild("Body")
		if body and body:IsA("BasePart") then
			local d = (body.Position - root.Position).Magnitude
			if d < bestD then
				best, bestD = body, d
			end
		end
	end
	return best
end

local function bagHit(n: number): boolean
	local body = findBag()
	if not body then
		return false
	end
	if not (bag.live and bag.body == body and bag.written and same(body.CFrame, bag.written)) then
		if bag.live and bag.body and bag.body ~= body and bag.written and same(bag.body.CFrame, bag.written) then
			bag.body.CFrame, bag.body.Size = bag.baseCF, bag.baseSize
		end
		bag.body, bag.baseCF, bag.baseSize = body, body.CFrame, body.Size
	end
	local root = myRoot()
	local away = if root then Vector3.new(body.Position.X - root.Position.X, 0, body.Position.Z - root.Position.Z) else Vector3.zero
	away = if away.Magnitude > 0.01 then away.Unit else Vector3.new(0, 0, -1)
	bag.axis = Vector3.yAxis:Cross(away) -- tilt away from the avatar
	bag.live, bag.t0, bag.n = true, shake.ft, math.clamp(n, 1, 3)
	local dust = F.BAG.DUST[bag.n] or 2
	emit("dust", body.Position + Vector3.new(0, -bag.baseSize.Y * 0.2, 0) - away * (bag.baseSize.X * 0.5), dust, fx("dust"))
	return true
end

local function stepBag(ft: number)
	if not bag.live then
		return
	end
	local body = bag.body
	if not (body and body.Parent) then
		bag.live = false
		return
	end
	if bag.written and not same(body.CFrame, bag.written) then
		bag.live = false -- someone else moved it (a new tier look): leave theirs
		bag.written = nil
		return
	end
	local age = ft - bag.t0
	local dur = F.BAG.RECOIL_S
	if age >= dur then
		body.CFrame, body.Size = bag.baseCF, bag.baseSize
		bag.live, bag.written = false, nil
		return
	end
	local k = if age < dur * 0.3 then age / (dur * 0.3) else 1 - (age - dur * 0.3) / (dur * 0.7)
	local tilt = math.rad(F.BAG.TILT_DEG[bag.n] * k)
	local sq = 1 - (1 - F.BAG.SQUASH[bag.n]) * k
	local size = Vector3.new(bag.baseSize.X * (2 - sq), bag.baseSize.Y * sq, bag.baseSize.Z * (2 - sq))
	local foot = bag.baseCF.Position - bag.baseCF.UpVector * (bag.baseSize.Y / 2)
	local cf = CFrame.new(foot) * CFrame.fromAxisAngle(bag.axis, tilt) * CFrame.new(-foot) * bag.baseCF * CFrame.new(0, -(bag.baseSize.Y - size.Y) / 2, 0)
	body.Size = size
	body.CFrame = cf
	bag.written = body.CFrame
end

local gloves = setmetatable({}, { __mode = "k" }) -- part -> { base: Vector3, t0, peak, live }
local gloveSide = "R"
local function popGlove(grade: string): boolean
	local char = S.character
	if char == nil then
		local lp = Players.LocalPlayer
		char = lp and lp.Character
	end
	local g = char and char:FindFirstChild("HFB_Gloves")
	if not g then
		return false
	end
	local peak = F.GLOVE.POP[grade] or 1.08
	local sides = if grade == "three" then { "L", "R" } else { gloveSide }
	gloveSide = if gloveSide == "R" then "L" else "R"
	local any = false
	for _, side in ipairs(sides) do
		local m = g:FindFirstChild("Glove" .. side)
		if m then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and d.Massless then
					local rec = gloves[d]
					if not rec then
						rec = { base = d.Size, t0 = 0, peak = 1, live = false, written = nil }
						gloves[d] = rec
					elseif not rec.live then
						rec.base = d.Size
					end
					rec.t0, rec.peak, rec.live = shake.ft, peak, true
					any = true
				end
			end
		end
	end
	return any
end

local function stepGloves(ft: number)
	for part, rec in pairs(gloves) do
		if rec.live then
			if not part.Parent or (rec.written and part.Size ~= rec.written) then
				rec.live = false
			else
				local age = ft - rec.t0
				if age >= F.GLOVE.POP_S then
					part.Size = rec.base
					rec.live, rec.written = false, nil
				else
					local s = 1 + (rec.peak - 1) * math.sin(math.pi * age / F.GLOVE.POP_S)
					local sz = rec.base * s
					part.Size = sz
					rec.written = part.Size
				end
			end
		end
	end
end

local barFlash = { live = false, t0 = 0, strokes = {} }
local function flashBar(): boolean
	local hb = S.hussBar
	local parts = hb and type(hb.parts) == "function" and hb.parts() or nil
	local root = parts and parts.root
	if not root then
		return false
	end
	if barFlash.live then
		barFlash.t0 = shake.ft
		return true
	end
	table.clear(barFlash.strokes)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("UIStroke") then
			table.insert(barFlash.strokes, { s = d, c = d.Color, th = d.Thickness })
			d.Color = fx("perfect")
			d.Thickness = d.Thickness + 1
		end
	end
	barFlash.live, barFlash.t0 = true, shake.ft
	return #barFlash.strokes > 0
end

local function stepBar(ft: number)
	if barFlash.live and ft - barFlash.t0 >= 0.1 then
		for _, r in ipairs(barFlash.strokes) do
			if r.s.Parent then
				r.s.Color, r.s.Thickness = r.c, r.th
			end
		end
		table.clear(barFlash.strokes)
		barFlash.live = false
	end
end

-- the button last pressed (refusal shake)
local lastPress = { obj = nil, at = -1e9 }
local function shakeLastButton(): boolean
	local b = lastPress.obj
	if not (b and b.Parent and now() - lastPress.at <= F.REFUSAL_BUTTON_S) then
		return false
	end
	if S.kit and type(S.kit.shake) == "function" then
		pcall(S.kit.shake, b, F.BUTTON_SHAKE.px, F.BUTTON_SHAKE.times)
		return true
	end
	return false
end

-- for the check: the button a refusal shakes
function Feel._setLastPress(obj: GuiObject?)
	lastPress.obj, lastPress.at = obj, now()
end

-- ================================================================================================ events
local function particlesFor(row, info): boolean
	local at = info.at
	if not at then
		local r = myRoot()
		at = r and r.Position
	end
	local n = 0
	if row.dust then
		n += emit("dust", at, row.dust, fx("dust"))
	end
	if row.coins then
		n += emit("cubes", at, row.coins, fx("coin"), fx("white"))
	end
	if row.confetti then
		local tier = tierOf(info.creatureId)
		local tfx = Skin.Effects.tierFx and tier and Skin.Effects.tierFx[tier]
		n += emit("confetti", at, row.confetti, if tfx then tfx.main elseif info.pet then fx("pet") else fx("coin"), fx("white"))
	end
	return n > 0
end

function Feel.play(name: string, info: any?)
	local row = F.EVENTS[name]
	assert(row, "Feel.play: unknown event " .. tostring(name))
	info = info or {}
	local fired = {}
	if not S then
		return fired
	end
	Feel.counts[name] = (Feel.counts[name] or 0) + 1
	local motion = cameraMotion()
	if row.trauma and motion then
		addTrauma(row.trauma)
		fired.trauma = true
	end
	if row.dir and motion then
		addKick(row.dir, info.from)
		fired.dir = true
	end
	if row.punch and motion then
		addPunch(row.punch)
		fired.punch = true
	end
	if row.hitStop then
		fired.hitStop = Feel.hitStop(row.hitStop)
	end
	if row.slowmo then
		fired.slowmo = Feel.slowmo(row.slowmo.speed, row.slowmo.dur)
	end
	if row.edge then
		fired.edge = pulseEdge(row.edge.color, row.edge.alpha, row.edge.dur)
	end
	if row.pulse then
		Feel.heartbeat(false) -- the last heart is gone: the heartbeat stops, the big hit plays
		fired.pulse = true
	end
	if row.desat and not opts.reducedMotion and S.cc then
		desat.t0, desat.live = now(), true
		fired.desat = true
	end
	if row.haptic then
		fired.haptic = haptic(row.haptic)
	end
	if row.dust or row.coins or row.confetti then
		fired.particles = particlesFor(row, info)
	end
	if row.bar then
		fired.bar = flashBar()
	end
	if row.glove then
		fired.glove = popGlove(row.glove)
	end
	if row.card then
		fired.card = showCard(info.creatureId)
	end
	if row.shakeButton then
		fired.button = shakeLastButton()
	end
	if name == "bagHit" or name == "bagHitBig" then
		fired.bag = bagHit(info.n or 1)
	end
	local heard = row.alias or name -- M5-F-4: the row `hit` is heard as playerHit, `windupStart` as bossWindup
	for _, fn in ipairs(listeners) do
		task.spawn(fn, heard, info)
	end
	if ctx and ctx.Audio and type(rawget(ctx.Audio, "feel")) == "function" then -- M4's hook, when it exists
		pcall(ctx.Audio.feel, heard, info)
	end
	return fired
end

function Feel.onEvent(fn: (string, any) -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end

function Feel.setOptions(o: any)
	if typeof(o) ~= "table" then
		return
	end
	if typeof(o.shake) == "boolean" then
		opts.shake = o.shake
	end
	if typeof(o.reducedMotion) == "boolean" then
		opts.reducedMotion = o.reducedMotion
	end
	if not cameraMotion() then
		shake.trauma, shake.dirAmp = 0, 0
		for _, sl in ipairs(punches) do
			sl.live = false
		end
	end
	if opts.reducedMotion then
		releaseTracks()
		timePhase.stopUntil, timePhase.slowUntil, lastScale = 0, 0, 1
		desat.live = false
		if S and S.cc then
			S.cc.Enabled = false
		end
	end
end

function Feel.options()
	return { shake = opts.shake, reducedMotion = opts.reducedMotion }
end

function Feel.cameraOffset(): CFrame
	return currentOffset
end

-- ================================================================================================ the frame
function Feel.step(dt: number)
	if not S then
		return
	end
	local t = now()
	local sc = stepTime(t)
	shake.ft += dt * sc
	if sc > 0 then
		shake.trauma = math.max(0, shake.trauma - SH.DECAY * dt * sc)
	end
	currentOffset = computeOffset()
	applyCamera(currentOffset)
	stepOverlays(t)
	stepPops(shake.ft)
	stepShards(shake.ft)
	stepCard(shake.ft)
	stepBag(shake.ft)
	stepGloves(shake.ft)
	stepBar(shake.ft)
	stepHaptics(t)
end

function Feel.poolSizes()
	local live = 0
	for _, p in ipairs(pops) do
		if p.live then
			live += 1
		end
	end
	local n = 0
	for _ in pairs(emitters) do
		n += 1
	end
	return { pops = #pops, popsLive = live, shards = #shards, emitters = n, punches = #punches, built = Feel.stats.built, guiChildren = S and S.gui and #S.gui:GetDescendants() or 0, topChildren = S and S.top and #S.top:GetDescendants() or 0 }
end

-- ================================================================================================ build
function Feel.setup(o: any)
	Feel.destroy()
	o = o or {}
	S = {
		manual = o.manual == true,
		camera = o.camera or workspace.CurrentCamera,
		character = o.character, -- nil = the local player's
		clock = o.clock,
		viewport = o.viewport,
		bagOverride = o.bag,
		conns = {},
	}
	local okKit, Kit = pcall(function()
		local ui = script.Parent.Parent:FindFirstChild("Ui")
		return ui and require(ui:FindFirstChild("Kit"))
	end)
	S.kit = okKit and Kit or nil
	S.font = (S.kit and S.kit.fontHeavy) or Font.fromEnum(Enum.Font.GothamBlack)
	local okC, Counters = pcall(function()
		return require(script.Parent.Parent.Ui.Counters)
	end)
	S.short = okC and Counters and Counters.short or nil
	local okB, HussBar = pcall(function()
		return require(script.Parent.Parent.Ui.HussBar)
	end)
	S.hussBar = okB and HussBar or nil

	local parent = o.guiParent
	if not parent then
		local lp = Players.LocalPlayer
		parent = lp and lp:WaitForChild("PlayerGui", 10)
	end
	-- the edge gui: UNDER the HUD
	local gui = Instance.new("ScreenGui")
	gui.Name = "HFB_Feel"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = OV.DISPLAY_ORDER
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent
	S.gui = gui
	S.edges, S.sides = buildEdges(gui)
	-- the top gui: heart shards and the boss card only (never near the Huss button or the bar)
	local top = Instance.new("ScreenGui")
	top.Name = "HFB_FeelTop"
	top.IgnoreGuiInset = true
	top.ResetOnSpawn = false
	top.DisplayOrder = 5
	top.Parent = parent
	S.top = top
	for _ = 1, PO.SHARD_POOL do
		table.insert(shards, buildShard(top))
	end
	buildCard(top)
	for _ = 1, PO.POOL do
		table.insert(pops, buildPop(parent))
	end
	-- world fx (client only)
	local folder = Instance.new("Folder")
	folder.Name = "HFB_FeelFx"
	folder.Parent = o.fxParent or workspace
	S.fxParent = folder
	buildEmitter(folder, "dust", PA.DUST)
	buildEmitter(folder, "cubes", PA.CUBES)
	buildEmitter(folder, "confetti", PA.CONFETTI)
	-- desaturate
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "HFB_FeelDesat"
	cc.Enabled = false
	cc.Parent = o.lighting or game:GetService("Lighting")
	S.cc = cc
	layoutEdges()
	-- reduced motion from the player's Roblox setting, until the game's own setting says otherwise
	local okR, rm = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	if okR and rm == true then
		opts.reducedMotion = true
	end
	return S
end

function Feel.destroy()
	if not S then
		return
	end
	if S.bound then
		pcall(RunService.UnbindFromRenderStep, RunService, "HFB_Feel")
		pcall(RunService.UnbindFromRenderStep, RunService, "HFB_FeelUndo")
	end
	for _, c in ipairs(S.conns) do
		pcall(function()
			if typeof(c) == "RBXScriptConnection" then
				c:Disconnect()
			elseif type(c) == "function" then
				c()
			elseif type(c) == "table" and type(c.Disconnect) == "function" then
				c:Disconnect()
			end
		end)
	end
	-- give everything back exactly
	if lastWritten and S.camera and same(S.camera.CFrame, lastWritten) and lastOffset then
		S.camera.CFrame = lastBase or (lastWritten * lastOffset:Inverse())
	end
	lastWritten, lastOffset, lastBase, currentOffset = nil, nil, nil, CFrame.identity
	releaseTracks()
	if bag.live and bag.body and bag.written and same(bag.body.CFrame, bag.written) then
		bag.body.CFrame, bag.body.Size = bag.baseCF, bag.baseSize
	end
	bag.live, bag.written, bag.body = false, nil, nil
	for part, rec in pairs(gloves) do
		if rec.live and part.Parent then
			part.Size = rec.base
		end
		gloves[part] = nil
	end
	for _, p in ipairs(pops) do
		p.gui:Destroy()
	end
	table.clear(pops)
	table.clear(shards)
	table.clear(emitters)
	card.f, card.live = nil, false
	for _, inst in ipairs({ S.gui, S.top, S.fxParent, S.cc }) do
		if inst then
			inst:Destroy()
		end
	end
	shake.trauma, shake.dirAmp, shake.ft = 0, 0, 0
	for _, sl in ipairs(punches) do
		sl.live = false
	end
	edge.live, edge.lastOnset, beat.on, desat.live = false, -1e9, false, false
	timePhase.stopUntil, timePhase.slowUntil, timePhase.lastReq, lastScale = 0, 0, -1e9, 1
	hapticState.last, hapticState.motorUntil = -1e9, 0
	table.clear(hapticState.effects)
	Feel.stats.built = 0
	S = nil
end

-- ================================================================================================ wiring (play)
local function netOn(family: string, name: string, fn)
	task.spawn(function()
		local Net = require(Shared:WaitForChild("Net"))
		local ok, r = pcall(Net.get, family, name)
		if ok and r and S then
			table.insert(S.conns, r.OnClientEvent:Connect(function(p)
				local ok2, err = pcall(fn, p)
				if not ok2 then
					warn(("[HFB] Feel %s.%s: %s"):format(family, name, tostring(err)))
				end
			end))
		end
	end)
end

local function fightBoss(): Model?
	local f = ctx and ctx.Fight and type(ctx.Fight.active) == "function" and ctx.Fight.active()
	return f and f.boss
end

local function bossPos(boss: Model?): Vector3?
	if boss and boss.Parent then
		local p = bossPart(boss)
		return p and p.Position
	end
	return nil
end

local pendingHeart: any = nil -- { p, boss, deadline }
local lastImpact: any = { boss = nil, t = 0 } -- M5-F-4: the last blow of the fight boss that found no Fight.Heart waiting
local BLOWS = { attack = true, lastHeart = true, strike = true, strikeLast = true }
local function heartLanded(p, boss)
	pendingHeart = nil
	local from = bossPos(boss)
	if p.last then
		Feel.play("lastHeart", { from = from, boss = boss })
	else
		Feel.play("hit", { from = from, boss = boss }) -- M5-F-4: the getting-hit set with the flinch; listeners hear it as playerHit
		if typeof(p.hearts) == "number" and p.hearts == 1 then
			local row = F.EVENTS.lastHeart.pulse
			Feel.heartbeat(true, row.color, row.alpha, row.period)
		end
	end
	-- the heart breaks on the overlay
	local fo = ctx and ctx.views and ctx.views.FightOverlay
	local parts = fo and type(fo.parts) == "function" and fo.parts() or nil
	local idx = (typeof(p.hearts) == "number" and p.hearts or 0) + 1
	local h = parts and parts.hearts and parts.hearts[idx]
	if h and h.holder and h.holder.Parent then
		local pos = h.holder.AbsolutePosition + h.holder.AbsoluteSize / 2
		throwShards(pos)
		if S.kit and not opts.reducedMotion then
			pcall(S.kit.popScale, h.holder, 1.4, 0.05, 0.12)
			if parts.plate then
				pcall(S.kit.shake, parts.plate, 4, 1)
			end
		end
	end
end

local zoneNow = nil
local function zoneOf(pos: Vector3): number
	local Z = Config.Zones
	local lane = Z.LANE
	local fa = Z.ROAM and Z.ROAM.FALLBACK_AREA
	if not (lane and fa) then
		return 0
	end
	local along = (pos - lane.origin):Dot(lane.axis)
	local zone = 0
	for n = 1, 6 do
		if along >= fa.GATE_FIRST + fa.GATE_STEP * (n - 1) then
			zone = n
		end
	end
	return zone
end

local function wire()
	local Hold, BurstClock = ctx.Hold, ctx.BurstClock
	local hasHub = ctx.FightEvents ~= nil and type(rawget(ctx.FightEvents, "on")) == "function"
	if Hold and type(Hold.onEvent) == "function" then
		table.insert(S.conns, Hold.onEvent(function(kind, d)
			if kind ~= "released" or typeof(d) ~= "table" then
				return
			end
			if d.grade == "three" then
				Feel.play("hussThree", d)
			elseif d.grade == "two" then
				Feel.play("hussNear", d)
			elseif d.how == "over" then
				Feel.play("hussOver", d)
			else
				Feel.play("hussTap", d)
			end
		end))
	end
	if BurstClock and type(BurstClock.onBeat) == "function" then
		table.insert(S.conns, BurstClock.onBeat(function(ev)
			if ev.noContact then
				return
			end
			local big = ev.grade == "three" and ev.n == 3
			if ev.context == "bag" then
				Feel.play(if big then "bagHitBig" else "bagHit", { n = ev.n, big = big })
			elseif ev.context == "fight" and big then
				Feel.play("bossHitPerfect", { boss = fightBoss(), at = bossPos(fightBoss()) })
			end
		end))
	end
	netOn("Fight", "Beat", function(p)
		if typeof(p) ~= "table" or typeof(p.damage) ~= "number" then
			return
		end
		local boss = fightBoss()
		local kind = if p.size == "three" and p.n == 3 then "crit" elseif p.size == "three" then "perfect" else "hit"
		Feel.damageNumber(boss, p.damage, kind)
		Feel.play("bossHit", { boss = boss, damage = p.damage, size = p.size, n = p.n })
	end)
	netOn("Fight", "Heart", function(p)
		if typeof(p) ~= "table" then
			return
		end
		local boss = fightBoss()
		-- M5-F-4: the strike is drawn when the hit event arrives, so the server's Heart can come after its impact frame: land at once
		-- (it came within HEART_AFTER_IMPACT_S of the impact on this boss), instead of waiting for an impact that has gone
		if boss and lastImpact.boss == boss and os.clock() - lastImpact.t < F.HEART_AFTER_IMPACT_S then
			lastImpact.boss = nil
			heartLanded(p, boss)
			return
		end
		pendingHeart = { p = p, boss = boss, deadline = os.clock() + F.HEART_IMPACT_WAIT_S }
		local mine = pendingHeart
		task.delay(F.HEART_IMPACT_FALLBACK_S, function()
			-- no impact frame arrived from BossMoves (no boss drawn, or a move without one): play it now
			if pendingHeart == mine and not (boss and boss.Parent and ctx.BossMoves and type(ctx.BossMoves.isPlaying) == "function" and ctx.BossMoves.isPlaying(boss)) then
				heartLanded(p, boss)
			end
		end)
		task.delay(F.HEART_IMPACT_WAIT_S, function()
			if pendingHeart == mine then
				heartLanded(p, boss)
			end
		end)
	end)
	netOn("Fight", "State", function(p)
		if typeof(p) ~= "table" then
			return
		end
		if p.state == "win" then
			local boss = fightBoss()
			Feel.heartbeat(false)
			Feel.play("bossDefeated", { boss = boss, at = bossPos(boss), creatureId = p.creatureId })
		elseif p.state ~= "refused" then
			Feel.heartbeat(false) -- started, loss, run: no heartbeat carried over
		end
	end)
	local BM = ctx.BossMoves
	local sig = BM and rawget(BM, "onMove")
	if type(sig) == "table" and type(sig.Connect) == "function" then
		local c = sig:Connect(function(boss, moveName, phase)
			if boss == nil or boss ~= fightBoss() then
				return
			end
			-- M5-F-4: with FightEvents the wind-up is announced by the hub (windupStart below); this old path stays for a build without it
			if phase == "windup" and (moveName == "attack" or moveName == "lastHeart") and not hasHub then
				Feel.play("bossWindup", { boss = boss, from = bossPos(boss) })
			elseif phase == "impact" and BLOWS[moveName] then
				if pendingHeart and pendingHeart.boss == boss then
					heartLanded(pendingHeart.p, boss)
				else
					lastImpact.boss, lastImpact.t = boss, os.clock()
				end
			end
		end)
		table.insert(S.conns, c)
	end
	-- M5-F-4 (P3): the fight-back hub. The wind-up warning, the counter's big hit, and the strike's getting-hit set (the strike itself
	-- is landed by the boss's own `strike` impact frame above, with the server's Fight.Heart).
	if hasHub then
		local FE = ctx.FightEvents
		local function bossOf(info)
			local b = info and info.boss
			return if typeof(b) == "Instance" and b.Parent then b else fightBoss()
		end
		table.insert(S.conns, { Disconnect = FE.on("windup", function(info)
			local b = bossOf(info)
			Feel.play("windupStart", { boss = b, from = bossPos(b) })
		end) })
		table.insert(S.conns, { Disconnect = FE.on("countered", function(info)
			local b = bossOf(info)
			Feel.play("counter", { boss = b, at = bossPos(b), from = bossPos(b), damage = info and info.damage })
		end) })
	end
	local carryState = "none"
	netOn("Carry", "State", function(p)
		if typeof(p) ~= "table" or typeof(p.state) ~= "string" then
			return
		end
		if p.state == "carrying" and carryState ~= "carrying" then
			Feel.play("carryPickup", { creatureId = p.creatureId })
		elseif p.state == "dropped" and carryState == "carrying" then
			Feel.play("hazardHit", {})
		end
		carryState = p.state
	end)
	netOn("Base", "Result", function(p)
		if typeof(p) ~= "table" then
			return
		end
		if p.ok and p.action == "place" then
			local at = nil
			local root = myRoot()
			for _, spot in ipairs(CollectionService:GetTagged("HFB_Spot")) do
				if spot:IsA("BasePart") and spot:GetAttribute("SpotIndex") == p.spotIndex and (not at or (root and (spot.Position - root.Position).Magnitude < (at - root.Position).Magnitude)) then
					at = spot.Position
				end
			end
			Feel.play("bossPlaced", { at = at })
		end
	end)
	netOn("Base", "Collected", function(p)
		if typeof(p) == "table" and typeof(p.amount) == "number" and p.amount > 0 then
			Feel.play("incomeCollect", {})
		end
	end)
	netOn("Upgrades", "Result", function(p)
		if typeof(p) == "table" and p.ok then
			Feel.play("upgradeBought", {})
		end
	end)
	netOn("Bag", "Result", function(p)
		if typeof(p) == "table" and p.ok and (p.action == "buyStrength" or p.action == "buySpeed") then
			Feel.play("upgradeBought", {})
		end
	end)
	netOn("Pets", "Result", function(p)
		if typeof(p) == "table" and p.ok then
			Feel.play("petEquipped", { pet = true })
		end
	end)
	for _, r in ipairs(F.REFUSAL_REMOTES) do
		netOn(r[1], r[2], function(p)
			if typeof(p) == "table" and p.ok == false then
				Feel.play("refusal", {})
			end
		end)
	end
	netOn("Profile", "Changed", function(p)
		-- forward compatible: once the server saves settings.shake / settings.reducedMotion they apply here
		if typeof(p) == "table" and typeof(p.settings) == "table" then
			Feel.setOptions({ shake = p.settings.shake, reducedMotion = p.settings.reducedMotion })
		end
	end)
	-- the button last pressed, for the refusal shake
	table.insert(S.conns, UserInputService.InputBegan:Connect(function(io)
		if io.UserInputType ~= Enum.UserInputType.MouseButton1 and io.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local lp = Players.LocalPlayer
		local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
		if not pg then
			return
		end
		local inset = GuiService:GetGuiInset()
		for _, pos in ipairs({ io.Position, io.Position + Vector3.new(inset.X, inset.Y, 0) }) do
			local ok, list = pcall(pg.GetGuiObjectsAtPosition, pg, pos.X, pos.Y)
			if ok and list then
				for _, o in ipairs(list) do
					if o:IsA("GuiButton") then
						lastPress.obj, lastPress.at = o, now()
						return
					end
				end
			end
		end
	end))
	-- zone entered
	local mine = S
	task.spawn(function()
		while S == mine do
			task.wait(F.ZONE_POLL_S)
			local root = myRoot()
			if root and S == mine then
				local z = zoneOf(root.Position)
				if zoneNow ~= nil and z ~= zoneNow and z >= 1 then
					Feel.play("zoneEntered", { zone = z })
				end
				zoneNow = z
			end
		end
	end)
end

-- test hooks (Studio only): FeelShow plays one event on demand; FeelOptions sets the options
local function preview(name: string)
	local boss = fightBoss()
	if not boss then
		local root = myRoot()
		local best, bd = nil, 120
		for _, m in ipairs(CollectionService:GetTagged("HFB_Boss")) do
			if m:IsA("Model") and m.Parent and root then
				local p = bossPos(m)
				if p and (p - root.Position).Magnitude < bd then
					best, bd = m, (p - root.Position).Magnitude
				end
			end
		end
		boss = best
	end
	local cam = S.camera
	local ahead = cam and (cam.CFrame.Position + cam.CFrame.LookVector * 12) or nil
	local info = { boss = boss, at = bossPos(boss) or ahead, from = bossPos(boss) or ahead, creatureId = boss and boss:GetAttribute("CreatureId") or "z1_t1", n = 3, big = true }
	if name == "damage" or name == "damageCrit" then
		Feel.damageNumber(boss, 1234, if name == "damageCrit" then "crit" else "hit")
		return
	elseif name == "heartBreak" or name == "heartbeat" then
		heartLanded({ hearts = if name == "heartbeat" then 1 else 2, last = false }, boss)
		return
	elseif name == "heartbeatOff" then
		Feel.heartbeat(false)
		return
	end
	if F.EVENTS[name] then
		Feel.play(name, info)
	else
		warn("[HFB] Feel: FeelShow unknown event " .. name)
	end
end

local function hooks()
	if not RunService:IsStudio() then
		return
	end
	local function onShow()
		local v = TestHooks.get("FeelShow")
		if typeof(v) == "string" and v ~= "" then
			workspace:SetAttribute(TestHooks.PREFIX .. "FeelShow", nil)
			local ok, err = pcall(preview, v)
			if not ok then
				warn("[HFB] Feel preview failed: " .. tostring(err))
			end
		end
	end
	local function onOpts()
		local v = TestHooks.get("FeelOptions")
		if typeof(v) == "string" then
			local o = {}
			local sh = string.match(v, "shake=(%a+)")
			local rd = string.match(v, "reduced=(%a+)")
			if sh then
				o.shake = sh == "on"
			end
			if rd then
				o.reducedMotion = rd == "on"
			end
			Feel.setOptions(o)
		end
	end
	table.insert(S.conns, workspace:GetAttributeChangedSignal(TestHooks.PREFIX .. "FeelShow"):Connect(onShow))
	table.insert(S.conns, workspace:GetAttributeChangedSignal(TestHooks.PREFIX .. "FeelOptions"):Connect(onOpts))
	task.defer(onShow)
	task.defer(onOpts)
end

function Feel.start(c: any)
	ctx = c or {}
	Feel.setup({})
	RunService:BindToRenderStep("HFB_FeelUndo", Enum.RenderPriority.Camera.Value - 1, Feel.undoCamera)
	RunService:BindToRenderStep("HFB_Feel", Enum.RenderPriority.Camera.Value + 1, function(dt)
		Feel.step(math.min(dt, 0.1))
	end)
	S.bound = true
	wire()
	hooks()
	-- a camera swapped by Roblox (respawn) is followed
	table.insert(S.conns, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		if S then
			S.camera = workspace.CurrentCamera
			lastWritten, lastOffset, lastBase = nil, nil, nil
		end
	end))
end

return Feel
