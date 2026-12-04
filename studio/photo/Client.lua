if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- LocalScript HFB_PhotoModeClient (StarterPlayerScripts), built by studio/BuildPhotoMode.lua. STUDIO ONLY: outside Studio it deletes itself and its module.
-- The client half of the release-art photo helper (team/verification/m6-photo-mode.md). While Workspace HFB_Photo names a shot and the server has set it up
-- (player attribute HFB_PhotoReady), it: hides every ScreenGui, the CoreGui and the ProximityPrompts; keeps the character from fading; owns the camera at
-- Render Priority Last with the shot's rig (HFB_PhotoMode.solve: framed for the safe 16:9 box); holds the avatar's pose when the shot says so.
-- Keys: 1 / 2 / 3 = camera variant, [ and ] = camera distance -/+ 10%, ; and ' = camera height -/+ 1 stud, P = one jab (Avatar.startJab), 0 = start the shot over
-- (prints "Photo: start <shot>"). Cinematic shots (2026-11-30): flythrough (a scripted camera path through the whole map), bosses (ten creatures, one cut each),
-- bagpower (the punching bag with the HUD's power counter, hold bar and hit numbers kept on screen). HFB_PhotoHud = true keeps that HUD on any shot.
-- "shot" (2026-12-03, the promo camera rig): HFB_PhotoShot names a shot of HFB_Shots, played by HFB_CamRig.sample(shot, t) at render priority Camera + 1: real time, slowed
-- (HFB_PhotoTimeScale), vertical (HFB_PhotoRot90) or frame by frame (HFB_PhotoFrame + HFB_PhotoFps; the player attribute HFB_PhotoFrameShown echoes the frame applied).
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	for _, n in ipairs({ "HFB_PhotoMode", "HFB_CamRig", "HFB_Shots" }) do
		local m = script.Parent:FindFirstChild(n)
		if m then m:Destroy() end
	end
	script:Destroy()
	return
end
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local PhotoMode = require(script.Parent:WaitForChild("HFB_PhotoMode"))
local CamRig = require(script.Parent:WaitForChild("HFB_CamRig"))
local Shots = require(script.Parent:WaitForChild("HFB_Shots"))
print("Photo: client script started")
local TestHooks = require(RS:WaitForChild("Shared"):WaitForChild("TestHooks"))
local Controllers = script.Parent:WaitForChild("Controllers")
local Avatar = require(Controllers:WaitForChild("Avatar"))
local BossVisuals = require(Controllers:WaitForChild("BossVisuals"))
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local Hold = require(Controllers:WaitForChild("Hold"))
local BossMoves = require(Controllers:WaitForChild("BossMoves"))
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local cam = workspace.CurrentCamera
local S = PhotoMode.state

local shot: string? = nil
local startedAt = 0
local readyPrinted = false
local savedGuis: { [ScreenGui]: boolean } = {}
local hudOn = false
local nudgeH = 0 -- studs, the camera height nudge
local prevFit: number? = nil
local cache: { [Instance]: { cf: CFrame, size: Vector3 } } = setmetatable({}, { __mode = "k" }) :: any
local lastJab = 0
local waitSince = 0
local savedAutoRotate: boolean? = nil

local function say(s: string) print("Photo: " .. s) end

-- ---------------------------------------------------------------- the HUD
-- Default: every ScreenGui off. HUD mode (bagpower, or HFB_PhotoHud = true): the game's HUD gui stays on with only its Counters, the Huss button (with its hold
-- bar) and the fight overlay shown, plus the two Feel guis (edge flashes, hearts); the tiles, tutorial, toasts, screens and prompts stay off. The world-space hit
-- numbers are BillboardGuis in PlayerGui and are not touched. The Huss button sits bottom right, outside the recorded left 72%: in HUD mode it is moved left to
-- sit inside the safe box (Studio only, put back when the shot ends).
local KEEP_GUIS = { HussHud = true, HFB_Feel = true, HFB_FeelTop = true }
local KEEP_KIDS = { Counters = true, HussButton = true, FightOverlay = true }
local hiddenKids: { [GuiObject]: boolean } = {}
local hussBase: UDim2? = nil
local hussHolder: GuiObject? = nil

local function hudMode(): boolean
	return shot == "bagpower" or TestHooks.get("PhotoHud") == true
end

local function hudRoot(): Instance?
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	local hud = pg and pg:FindFirstChild("HussHud")
	local c = hud and hud:FindFirstChild("Counters", true)
	return c and c.Parent
end

local function enforceHud(vp: Vector2)
	local root = hudRoot()
	if not root then return end
	for _, k in ipairs(root:GetChildren()) do
		if k:IsA("GuiObject") and not KEEP_KIDS[k.Name] then
			if hiddenKids[k] == nil then hiddenKids[k] = k.Visible end
			k.Visible = false
		end
	end
	local h = root:FindFirstChild("HussButton")
	if h and h:IsA("GuiObject") then
		if hussHolder ~= h then hussHolder, hussBase = h, h.Position end
		local sc = root:FindFirstChildOfClass("UIScale")
		local scale = if sc then sc.Scale else 1
		local limit = PhotoMode.SAFE.x1 * vp.X - 24
		local right = h.AbsolutePosition.X + h.AbsoluteSize.X
		if math.abs(right - limit) > 1 then
			h.Position = h.Position + UDim2.fromOffset((limit - right) / math.max(scale, 0.05), 0)
		end
	end
end

local function hudHide()
	if not hudOn then
		hudOn = true
		pcall(function() ProximityPromptService.Enabled = false end)
	end
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
	local keep = hudMode()
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, g in ipairs(pg:GetChildren()) do
			if g:IsA("ScreenGui") then
				if keep and KEEP_GUIS[g.Name] then
					if not g.Enabled then g.Enabled = true end
				elseif g.Enabled then
					savedGuis[g] = true
					g.Enabled = false
				end
			end
		end
	end
	if keep then enforceHud(cam.ViewportSize) end
	-- the first-session guide arrow is a world part: not drawn for a shot
	local arrow = workspace:FindFirstChild("HFB_FirstArrow")
	if arrow then
		for _, d in ipairs(arrow:GetDescendants()) do
			if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 elseif d:IsA("Highlight") then d.Enabled = false end
		end
	end
end
local function hudRestore()
	if not hudOn then return end
	hudOn = false
	pcall(function() ProximityPromptService.Enabled = true end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
	for g in pairs(savedGuis) do
		if g.Parent then g.Enabled = true end
	end
	table.clear(savedGuis)
	for k, v in pairs(hiddenKids) do
		if k.Parent then k.Visible = v end
	end
	table.clear(hiddenKids)
	if hussHolder and hussHolder.Parent and hussBase then hussHolder.Position = hussBase end
	hussHolder, hussBase = nil, nil
end

-- ---------------------------------------------------------------- finding things
local function myPlot(): Model?
	local root = workspace:FindFirstChild("Plots")
	if not root then return nil end
	for _, m in ipairs(root:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("OwnerUserId") == lp.UserId then return m end
	end
	return nil
end

local function plotFrame(plot: Model) -- o, ex, ey as Systems/Carry.plotFrame; nil when the spots are not streamed in
	local s1, s2, s9 = plot:FindFirstChild("Spot_1"), plot:FindFirstChild("Spot_2"), plot:FindFirstChild("Spot_9")
	if not (s1 and s2 and s9) then return nil end
	local function fl(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
	local ex = (fl((s2 :: BasePart).Position - (s1 :: BasePart).Position) / 40).Unit
	local ey = (fl((s9 :: BasePart).Position - (s1 :: BasePart).Position) / 40).Unit
	return fl((s1 :: BasePart).Position) - ex * 5 - ey * 22, ex, ey
end

local function corners(cf: CFrame, size: Vector3): { Vector3 }
	local out = {}
	for _, sx in { -0.5, 0.5 } do for _, sy in { -0.5, 0.5 } do for _, sz in { -0.5, 0.5 } do
		table.insert(out, (cf * CFrame.new(size.X * sx, size.Y * sy, size.Z * sz)).Position)
	end end end
	return out
end

-- a model's box, grown to the biggest seen (an idle or a wind-up must not make the camera swim)
local function boxOf(m: Model): (CFrame, Vector3)
	local cf, size = m:GetBoundingBox()
	local c = cache[m]
	if not c then
		cache[m] = { cf = cf, size = size }
		return cf, size
	end
	c.size = Vector3.new(math.max(c.size.X, size.X), math.max(c.size.Y, size.Y), math.max(c.size.Z, size.Z))
	c.cf = CFrame.new(cf.Position) -- the centre follows the model; the box stays upright
	return c.cf, c.size
end

local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end

local function avatarParts(): (Model?, BasePart?, BasePart?)
	local c = lp.Character
	return c, c and c:FindFirstChild("HumanoidRootPart") :: BasePart?, c and c:FindFirstChild("Head") :: BasePart?
end

-- placed bosses: the ClientFx models standing on the plot's Spot_1..n
local function placedBosses(plot: Model, n: number): { Model }
	local fx = workspace:FindFirstChild("HFB_ClientFx")
	local out = {}
	if not fx then return out end
	for i = 1, n do
		local spot = plot:FindFirstChild("Spot_" .. i)
		if spot then
			local best, bd
			for _, m in ipairs(fx:GetChildren()) do
				if m:IsA("Model") and m:FindFirstChildWhichIsA("BasePart", true) then
					local d = flat(m:GetPivot().Position - (spot :: BasePart).Position).Magnitude
					if d < 7 and (not bd or d < bd) then best, bd = m, d end
				end
			end
			if best then table.insert(out, best) end
		end
	end
	return out
end

-- the ctx PhotoMode.solve wants, plus the named subjects the probe asserts; nil while something is not there yet
local function gather(sh: string): any?
	local char, hrp, head = avatarParts()
	if not (char and hrp and head) then return nil end
	local subjects: { any } = {}
	local required: { Vector3 } = {}
	local optional: { Vector3 } = {}
	local p0 = hrp.Position
	local function addAvatar(into: { Vector3 }?)
		local to = into or required
		table.insert(to, p0 + Vector3.new(0, 3.3, 0))
		table.insert(to, p0 - Vector3.new(0, 2.8, 0))
		table.insert(subjects, { name = "avatar", kind = "avatar", point = head.Position })
	end
	local function addModel(m: Model, name: string, kind: string, into: { Vector3 })
		local cf, size = boxOf(m)
		for _, c in ipairs(corners(cf, size)) do table.insert(into, c) end
		table.insert(subjects, { name = name, kind = kind, point = cf.Position })
	end
	local ctx: any = { required = required, optional = optional, subjects = subjects }
	local expect = lp:GetAttribute("HFB_PhotoExpect") or 0
	local plot = myPlot()
	local o, ex, ey
	if plot then
		local fo, fex, fey = plotFrame(plot)
		o, ex, ey = fo, fex, fey
	end
	if sh == "base" then
		if not (plot and ey) then return nil end
		addAvatar()
		local bosses = placedBosses(plot, expect)
		if #bosses < expect and os.clock() - waitSince < 25 then return nil end
		for i, m in ipairs(bosses) do addModel(m, "boss" .. i, "boss", required) end
		ctx.f, ctx.yardDir = ey, -ey
	elseif sh == "punch" then
		if not (plot and ey) then return nil end
		addAvatar()
		local bag = plot:FindFirstChild("Bag")
		if not bag then return nil end
		addModel(bag :: Model, "bag", "bag", required)
		local bosses = placedBosses(plot, expect)
		if #bosses < expect and os.clock() - waitSince < 25 then return nil end
		for i, m in ipairs(bosses) do addModel(m, "boss" .. i, "boss", optional) end
		ctx.f = flat(subjects[2].point - p0).Unit
		ctx.optionalMax = 3
		ctx.yardDir = -ey
	elseif sh == "bagpower" then
		-- the avatar's head, both gloves and the bag are required; the placed bosses are soft background (not required)
		if not (plot and ey) then return nil end
		addAvatar()
		local bag = plot:FindFirstChild("Bag")
		if not bag then return nil end
		local gl = char:FindFirstChild("HFB_Gloves")
		if not gl then return nil end
		for _, side in ipairs({ "L", "R" }) do
			local g = gl:FindFirstChild("Glove" .. side)
			if g and g:IsA("Model") then
				local cf, size = boxOf(g)
				for _, c in ipairs(corners(cf, size)) do table.insert(required, c) end
				table.insert(subjects, { name = "glove" .. side, kind = "glove", point = cf.Position })
			end
		end
		addModel(bag :: Model, "bag", "bag", required)
		local bosses = placedBosses(plot, expect)
		if #bosses < expect and os.clock() - waitSince < 25 then return nil end
		for i, m in ipairs(bosses) do
			local cf = boxOf(m)
			table.insert(subjects, { name = "soft" .. i, kind = "soft", point = cf.Position })
		end
		local bagPoint
		for _, sub in ipairs(subjects) do if sub.kind == "bag" then bagPoint = sub.point end end
		ctx.f = flat((bagPoint or p0) - p0).Unit
		ctx.yardDir = -ey
	elseif sh == "fight" or sh == "icon" then
		local id = lp:GetAttribute("HFB_PhotoBoss")
		local st = id and BossVisuals.roamState(id)
		local boss = st and st.boss
		if not (boss and boss.Parent) then return nil end
		addAvatar(if sh == "icon" then optional else nil) -- the icon is the glove and the face; the avatar joins the frame only if it costs little
		ctx.optionalMax = 1.6
		addModel(boss, if sh == "fight" then "titan" else "frog", "boss", required)
		local bp = subjects[2].point
		ctx.f = flat(bp - p0)
		if ctx.f.Magnitude < 0.1 then return nil end
		ctx.f = ctx.f.Unit
		if sh == "icon" then
			local cf, size = boxOf(boss)
			local face = Vector3.new(cf.Position.X, cf.Position.Y - size.Y / 2 + size.Y * 0.7, cf.Position.Z)
			local glove = p0 + ctx.f * 2.8 + Vector3.new(0, 0.4, 0)
			table.insert(required, glove)
			ctx.focus = face:Lerp(glove, 0.5)
		end
	elseif sh == "carry" then
		addAvatar()
		table.insert(required, p0 + Vector3.new(0, 8, 0)) -- the boss on the head
		local home = lp:GetAttribute("HFB_PhotoLog")
		if typeof(home) == "Vector3" then
			table.insert(subjects, { name = "log", kind = "log", point = home })
			table.insert(optional, home + Vector3.new(0, 1, 0))
			table.insert(optional, home + Vector3.new(0, 4, 0))
		end
		ctx.f = flat(hrp.CFrame.LookVector).Unit
		ctx.optionalMax = 3
	else
		return nil
	end
	if nudgeH ~= 0 and ctx.focus == nil then
		local lo, hi = required[1], required[1]
		for _, v in ipairs(required) do
			lo = Vector3.new(math.min(lo.X, v.X), math.min(lo.Y, v.Y), math.min(lo.Z, v.Z))
			hi = Vector3.new(math.max(hi.X, v.X), math.max(hi.Y, v.Y), math.max(hi.Z, v.Z))
		end
		ctx.focus = (lo + hi) / 2
	end
	if nudgeH ~= 0 then ctx.focus = ctx.focus + Vector3.new(0, nudgeH, 0) end
	return ctx
end

-- ---------------------------------------------------------------- cinematic: the flythrough and the bosses
local G = PhotoMode.GATE
local fly = { path = nil :: any, variant = 0, seconds = 0, tilt = 1, t0 = 0, done = false, streaming = false, lastPos = nil :: Vector3?, lastT = 0 }
local boss = { t0 = 0, started = false, cur = 0, done = false, folder = nil :: Folder?, prepared = {} :: { [number]: any }, begun = 0, pushed = 0 }
local dof: DepthOfFieldEffect? = nil
local startedAt0 = 0

local function flySeconds(): number
	local v = TestHooks.get("PhotoSeconds")
	return if typeof(v) == "number" then math.clamp(v, 4, 40) else 12
end
local function flyTilt(): number
	local v = TestHooks.get("PhotoTilt")
	return if typeof(v) == "number" then math.clamp(v, 0, 2) else 1
end
local function beatSeconds(): number
	local v = TestHooks.get("PhotoBeat")
	return if typeof(v) == "number" then math.clamp(v, 0.3, 3) else 0.93
end
local sh = { key = "", def = nil :: any, meta = nil :: any, ctx = nil :: any, t0 = 0, waitSince = 0, done = false, lastPart = 0, failed = false, walking = false }
local function hidesAvatar(): boolean
	return shot == "flythrough" or shot == "bosses" or (shot == "shot" and sh.meta ~= nil and sh.meta.avatar == false)
end

local function setDof(focus: number?, radius: number?, far: number?)
	if not focus then
		if dof then dof:Destroy() dof = nil end
		return
	end
	if not dof then
		dof = Instance.new("DepthOfFieldEffect")
		dof.Name = "HFB_PhotoDof"
		dof.NearIntensity = 0
		dof.Parent = Lighting
	end
	local d = dof :: DepthOfFieldEffect
	d.FocusDistance = focus
	d.InFocusRadius = radius or 20
	d.FarIntensity = far or 0.4
end

local function parkCharacter(pos: Vector3)
	local _, hrp = avatarParts()
	if hrp then
		hrp.Anchored = true
		hrp.CFrame = CFrame.new(pos)
		hrp.AssemblyLinearVelocity = Vector3.zero
	end
end

local streamBusy = false
local function streamAt(pos: Vector3, secs: number)
	if streamBusy then return end
	streamBusy = true
	task.spawn(function()
		pcall(function() lp:RequestStreamAroundAsync(pos, secs) end)
		streamBusy = false
	end)
end

-- the stats the flythrough check reads (S.fly): speed samples, roll, loaded parts near the camera once a second
local function flyReset()
	S.fly = { samples = 0, speeds = {}, rollMax = 0, parts = {}, minParts = math.huge, minAtT = 0, minAtZ = 0, t = 0, T = fly.seconds, variant = S.variant, eyeMinY = math.huge, doneAt = nil }
end
local partsLast = 0
local overlap = OverlapParams.new()
local function countParts(pos: Vector3): number
	local n = 0
	for _, p in ipairs(workspace:GetPartBoundsInRadius(pos, 160, overlap)) do
		if not p:IsDescendantOf(lp.Character or workspace) then n += 1 end
	end
	return n
end

local function flyStep()
	local vp = cam.ViewportSize
	local secs = flySeconds()
	local tilt = flyTilt()
	if fly.variant ~= S.variant or fly.seconds ~= secs or fly.tilt ~= tilt or not fly.path then
		fly.variant, fly.seconds, fly.tilt = S.variant, secs, tilt
		fly.path = PhotoMode.flyPath(S.variant, secs, tilt)
		fly.t0, fly.done = os.clock(), false
		S.fly = nil
		flyReset()
		say(("start flythrough variant %d, %.1f s"):format(S.variant, secs))
	end
	local now = os.clock()
	local t = math.clamp(now - fly.t0, 0, secs)
	local eye, look, _, roll = fly.path.at(t)
	local cf = PhotoMode.flyCF(eye, look, roll) -- no lens offset here: a look-at with the path's bank (HFB_PhotoTilt scales it)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame, cam.FieldOfView = cf, PhotoMode.FOV.flythrough
	S.shot, S.cf, S.fov, S.viewport = shot, cf, cam.FieldOfView, vp
	S.dist, S.subjects = 0, {}
	parkCharacter(eye)
	-- ask the streamer for where the camera will be a moment from now
	local ahead = fly.path.at(math.min(secs, t + 1.0))
	streamAt(ahead, 2)
	local F = S.fly
	if F and t < secs then
		F.t = t
		F.eyeMinY = math.min(F.eyeMinY, eye.Y)
		-- the real bank of the camera: sin(roll) = |right.Y| / cos(pitch)
		F.rollMax = math.max(F.rollMax, math.abs(cf.RightVector.Y) / math.max(math.sqrt(1 - cf.LookVector.Y ^ 2), 0.05))
		if fly.lastPos and now - fly.lastT > 1e-4 then
			table.insert(F.speeds, (eye - fly.lastPos).Magnitude / (now - fly.lastT))
		end
		if now - partsLast >= 1 then
			partsLast = now
			local n = countParts(eye)
			table.insert(F.parts, { math.floor(t * 10) / 10, math.floor(eye.Z), n })
			if n < F.minParts then F.minParts, F.minAtT, F.minAtZ = n, t, eye.Z end
		end
	end
	fly.lastPos, fly.lastT = eye, now
	if t >= secs and not fly.done then
		fly.done = true
		if F then F.doneAt = os.clock() - fly.t0 end
		say(("flythrough done at %.2f s"):format(now - fly.t0))
	end
end

-- ---- the bosses
local function clearBosses()
	for _, e in pairs(boss.prepared) do
		if e.model then
			pcall(BossMoves.stop, e.model)
			e.model:Destroy()
			e.model = nil
		end
	end
	table.clear(boss.prepared)
	if boss.folder then boss.folder:Destroy() boss.folder = nil end
end

local function prepare(idx: number, entry: any?)
	local list = PhotoMode.BOSSES
	local e = entry or list[idx]
	if not e or boss.prepared[idx] then return boss.prepared[idx] end
	local rec: any = { idx = idx, id = e.id, zone = e.zone, built = os.clock() }
	boss.prepared[idx] = rec
	local m = BossVisuals.make(e.id)
	if not m then
		warn("Photo: no model for " .. e.id)
		rec.failed = true
		return rec
	end
	if not boss.folder then
		boss.folder = Instance.new("Folder")
		boss.folder.Name = "HFB_PhotoBosses"
		boss.folder.Parent = workspace
	end
	m.Parent = boss.folder
	BossVisuals.outline(m, true, { always = true }) -- the promo video is recorded with outlines (Config.Perf.BOSS_OUTLINE / HFB_BossOutline)
	m:SetAttribute("PadBoss", nil)
	m.Name = "PhotoBoss_" .. e.id
	for _, t in ipairs(CollectionService:GetTags(m)) do CollectionService:RemoveTag(m, t) end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			for _, t in ipairs(CollectionService:GetTags(d)) do CollectionService:RemoveTag(d, t) end
		end
	end
	-- stand it on the lane floor of its zone, facing the hub (-Z): bottom of its box on the floor
	local pos = Vector3.new(PhotoMode.LANE_X + e.dx, PhotoMode.FLOOR_Y, G(e.zone) + e.u)
	local piv = m:GetPivot()
	m:PivotTo(CFrame.lookAt(piv.Position, piv.Position - Vector3.zAxis))
	local cf, size = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + Vector3.new(pos.X - cf.Position.X, pos.Y - (cf.Position.Y - size.Y / 2), pos.Z - cf.Position.Z))
	cf, size = m:GetBoundingBox()
	rec.model, rec.rest, rec.size, rec.center = m, m:GetPivot(), size, cf.Position
	rec.corners = corners(CFrame.new(cf.Position + Vector3.new(0, size.Y * 0.06, 0)), size * Vector3.new(1.14, 1.24, 1.14)) -- room for the cheer (raised arms, heads)
	rec.tagged = #CollectionService:GetTags(m) > 0
	rec.height = size.Y
	BossVisuals.whenWarm(m, function()
		rec.warm = true
		BossMoves.loop(m, "idle")
	end)
	return rec
end

local function playMoves(rec: any, beat: number)
	task.delay(0.03 * beat, function()
		if not (rec.model and rec.model.Parent) then return end
		local ok = BossMoves.play(rec.model, "cheer", {})
		rec.move = if ok then "cheer" else nil
		if not ok then
			ok = BossMoves.play(rec.model, "gloat", {})
			rec.move = if ok then "gloat" else nil
		end
	end)
	task.delay(0.5 * beat, function()
		if not (rec.model and rec.model.Parent) then return end
		local ok = BossMoves.play(rec.model, "pad2", {})
		rec.move2 = if ok then "pad2" else nil
	end)
end

local function ease(x: number): number x = math.clamp(x, 0, 1) return 1 - (1 - x) ^ 3 end

local function enterBoss(idx: number, now: number)
	local list = PhotoMode.BOSSES
	local prev = boss.prepared[idx - 1]
	if prev and prev.model then
		pcall(BossMoves.stop, prev.model)
		prev.model:Destroy()
		prev.model = nil
	end
	local rec = prepare(idx)
	boss.cur = idx
	boss.curBeatT0 = boss.t0 + (idx - 1) * beatSeconds()
	prevFit = nil
	if rec and rec.rest then
		parkCharacter(rec.center + Vector3.new(0, 6, 0))
		playMoves(rec, beatSeconds())
		rec.shownAt = now
		local nextE = list[idx + 1]
		if nextE and nextE.zone ~= rec.zone then
			streamAt(Vector3.new(PhotoMode.LANE_X, 8, G(nextE.zone) + 100), 3)
		end
		if not list[idx - 1] or list[idx - 1].zone ~= rec.zone then
			streamAt(Vector3.new(PhotoMode.LANE_X, 8, G(rec.zone) + 100), 2)
		end
	end
	prepare(idx + 1)
	say(("boss %d %s at %.2f"):format(idx, list[idx].id, now))
end

local function bossStep()
	local vp = cam.ViewportSize
	local list = PhotoMode.BOSSES
	local beat = beatSeconds()
	if not boss.started then
		-- the first creature is built and its moves warm before the timeline starts
		local rec = prepare(1)
		prepare(2)
		if rec and not rec.failed and not rec.warm and os.clock() - startedAt0 < 6 then return end
		boss.started = true
		boss.t0 = os.clock()
		boss.cur, boss.done = 0, false
		S.bossRows = {}
		say("start bosses at 0.00")
	end
	local now = os.clock() - boss.t0
	local idx = math.floor(now / beat) + 1
	if idx > #list then
		if not boss.done then
			boss.done = true
			clearBosses()
			setDof(nil)
			S.bossesDoneAt = now
			say(("bosses done at %.2f"):format(now))
		end
		return
	end
	if idx ~= boss.cur then enterBoss(idx, now) end
	local rec = boss.prepared[idx]
	if not (rec and rec.rest and rec.model and rec.model.Parent) then return end
	local u = (now - (idx - 1) * beat) / beat
	local v = PhotoMode.VARIANTS.bosses[S.variant] or PhotoMode.VARIANTS.bosses[1]
	local push = 0
	if v.rise then
		push = 0.9 + 1.9 * (1 - ease(u * 1.5)) -- a little further back than the static cut: the rise and the cheer need room
		local off = rec.height * 0.62 * (1 - ease(u / 0.38))
		BossMoves.place(rec.model, rec.rest - Vector3.new(0, off, 0))
	end
	local ctx = { required = rec.corners, f = -Vector3.zAxis }
	local sol = PhotoMode.solve("bosses", S.variant, S.nudge + push, ctx, vp.X, vp.Y, prevFit)
	prevFit = sol.fitted
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame, cam.FieldOfView = sol.cf, sol.fov
	S.shot, S.cf, S.fov, S.dist, S.viewport = shot, sol.cf, sol.fov, sol.dist, vp
	S.subjects = { { name = "boss" .. idx, kind = "boss", point = rec.center } }
	setDof(sol.dist, math.max(rec.size.Z, rec.size.X) * 0.9 + 4, 0.3)
	-- the check's sample, once a creature has been on screen for half its beat
	if u >= 0.5 and not rec.sampled then
		rec.sampled = true
		local x0, x1, y0, y1 = PhotoMode.box(vp.X, vp.Y, false)
		local m = 0.0
		local c2, size2 = rec.model:GetBoundingBox()
		local worst = 0
		local inside = true
		for _, pt in ipairs(corners(CFrame.new(c2.Position), Vector3.new(rec.size.X, rec.size.Y, rec.size.Z))) do
			local vpPos, on = cam:WorldToViewportPoint(pt)
			local nx, ny = vpPos.X / vp.X, vpPos.Y / vp.Y
			if not on or nx < x0 - m or nx > x1 + m or ny < y0 - m or ny > y1 + m then inside = false end
			worst = math.max(worst, math.max(x0 - nx, nx - x1, y0 - ny, ny - y1))
		end
		local playing = BossMoves.isPlaying(rec.model)
		S.bossRows[idx] = {
			id = rec.id, inside = inside, worst = math.floor(worst * 1000) / 1000, playing = playing, move = rec.move, move2 = rec.move2,
			tagged = rec.tagged, parts = countParts(sol.cf.Position), t = math.floor(now * 100) / 100, dist = math.floor(sol.dist * 10) / 10,
			h = math.floor(rec.height * 10) / 10, y = math.floor(sol.cf.Position.Y * 10) / 10,
		}
	end
end

-- ---------------------------------------------------------------- per frame
local function character(): Model? return lp.Character end

-- ---------------------------------------------------------------- the camera rig ("shot": studio/photo/CamRig.lua + Shots.lua)
-- HFB_PhotoShot = a name of Shots.META. Time comes from a clock (os.clock) times HFB_PhotoTimeScale, or, in frame-step mode (HFB_PhotoFrame set), exactly
-- frame / HFB_PhotoFps; never from a frame count. The camera is written at render priority Camera + 1 (after the camera module, before the transparency pass at Last).
local function zoneCount(): number
	local ok, live = pcall(function() return (Config :: any).Features.FLAGS.ZONE7.Live end)
	return if ok and live == false then 6 else 7
end

local function shotNum(name: string, lo: number, hi: number, default: number): number
	local v = TestHooks.get(name)
	return if typeof(v) == "number" then math.clamp(v, lo, hi) else default
end

-- the ctx Shots.build wants, or nil while something is not there yet (the same waits as `gather`)
local function shotCtx(name: string): any?
	local meta = Shots.META[name]
	local ctx: any = { zones = zoneCount() }
	local need = meta.needs
	if need == "none" then return ctx end
	local char, hrp = avatarParts()
	if need == "boss" then
		local id = TestHooks.get("PhotoBossId")
		if typeof(id) ~= "string" or id == "" then id = "z1_t3" end
		local entry
		for _, e in ipairs(PhotoMode.BOSSES) do if e.id == id then entry = e break end end
		if not entry then
			local z = tonumber((id :: string):match("^z(%d)_t%d"))
			if not z then warn("Photo: HFB_PhotoBossId '" .. id .. "' is not a boss id (z<zone>_t<tier>)") sh.failed = true return nil end
			entry = { id = id, zone = z, u = 110, dx = 0 }
		end
		if name == "boss_spin" then entry = { id = entry.id, zone = Shots.SPIN_SPOT.zone, u = Shots.SPIN_SPOT.u, dx = Shots.SPIN_SPOT.dx } end -- every boss on the same spot
		local rec = prepare(0, entry)
		if not rec or rec.failed then sh.failed = true return nil end
		streamAt(rec.center or Vector3.new(PhotoMode.LANE_X, 8, G(entry.zone) + entry.u), 3)
		if not rec.rest or (not rec.warm and os.clock() - sh.waitSince < 8) then return nil end
		sh.boss = rec
		ctx.subject = { center = rec.center, size = rec.size, facing = -Vector3.zAxis }
		return ctx
	elseif need == "titan" then
		local id = lp:GetAttribute("HFB_PhotoBoss")
		local st = id and BossVisuals.roamState(id)
		local m = st and st.boss
		if not (m and m.Parent) then return nil end
		local cf, size = boxOf(m)
		ctx.subject = { center = cf.Position, size = size, facing = -Vector3.zAxis }
		return ctx
	elseif need == "target" then
		if not (char and hrp) then return nil end
		ctx.target = function(_: number): CFrame
			local _, h = avatarParts()
			return if h then h.CFrame else CFrame.new()
		end
		return ctx
	end
	-- plot-based: the base and the bag
	local plot = myPlot()
	if not plot then return nil end
	local o, ex, ey = plotFrame(plot)
	if not o then return nil end
	local sp = plot:FindFirstChild("SpawnPoint") :: BasePart?
	local floorY = if sp then sp.Position.Y + sp.Size.Y / 2 else 0
	ctx.plot = { o = o + Vector3.new(0, floorY, 0), ex = ex, ey = ey }
	local expect = lp:GetAttribute("HFB_PhotoExpect") or 0
	if #placedBosses(plot, expect) < expect and os.clock() - sh.waitSince < 25 then return nil end
	if need == "plot" then return ctx end
	local bag = plot:FindFirstChild("Bag")
	if not (bag and hrp) then return nil end
	local bcf = boxOf(bag :: Model)
	ctx.avatar, ctx.bag, ctx.yard = hrp.Position, bcf.Position, -ey
	return ctx
end

local function shotReset()
	sh.key, sh.def, sh.ctx, sh.done, sh.failed = "", nil, nil, false, false
	clearBosses()
	boss.started, boss.cur, boss.done = false, 0, false
end

local function shotStep()
	local vp = cam.ViewportSize
	local name = TestHooks.get("PhotoShot")
	if typeof(name) ~= "string" or not Shots.META[name] then
		if os.clock() - sh.lastPart > 5 then
			sh.lastPart = os.clock()
			warn("Photo: HFB_PhotoShot must be one of " .. table.concat(Shots.ORDER, ", "))
		end
		return
	end
	local meta = Shots.META[name]
	sh.meta = meta
	local secs = shotNum("PhotoSeconds", 1, 60, meta.duration)
	local rot90 = TestHooks.get("PhotoRot90") == true
	local key = ("%s|%s|%s|%s"):format(name, tostring(TestHooks.get("PhotoBossId")), tostring(secs), tostring(rot90))
	if key ~= sh.key then
		if sh.def then shotReset() end
		sh.key, sh.waitSince, sh.failed = key, os.clock(), false
	end
	if sh.failed then return end
	if not sh.def then
		local ctx = shotCtx(name)
		if not ctx then return end
		local def = CamRig.with(Shots.build(name, ctx), { duration = secs, rot90 = rot90 })
		-- the world around the first frame must be streamed in before the clock starts
		local p0 = CamRig.sample(def, 0, vp.X / vp.Y).Position
		if countParts(p0) < 60 and os.clock() - sh.waitSince < 12 then
			streamAt(p0, 3)
			return
		end
		sh.def, sh.ctx, sh.t0, sh.done = def, ctx, os.clock(), false
		S.shotParts = countParts(p0)
		say(("start shot %s, %.1f s, rot90 %s, %d parts near the first frame"):format(name, secs, tostring(rot90), S.shotParts))
	end
	local def = sh.def
	local frame = TestHooks.get("PhotoFrame")
	local t: number
	if typeof(frame) == "number" then
		t = math.max(0, math.floor(frame)) / shotNum("PhotoFps", 1, 240, 60)
	else
		t = (os.clock() - sh.t0) * shotNum("PhotoTimeScale", 0.02, 4, 1)
	end
	local cf, fov = CamRig.sample(def, t, vp.X / vp.Y)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfViewMode = Enum.FieldOfViewMode.Vertical
	cam.CFrame, cam.FieldOfView = cf, fov
	S.shot, S.cf, S.fov, S.viewport, S.shotName, S.shotT, S.dist, S.subjects = shot, cf, fov, vp, name, t, 0, {}
	-- rot90: world labels (BillboardGuis) face the camera WITH its roll, so they would lie on their side in the upright picture: off for the shot
	if def.rot90 and os.clock() - (sh.lastBb or 0) > 0.5 then
		sh.lastBb = os.clock()
		local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		for _, root in ipairs({ workspace, pg }) do
			if root then for _, d in ipairs(root:GetDescendants()) do if d:IsA("BillboardGui") and d.Enabled then d.Enabled = false end end end
		end
	end
	if hidesAvatar() then parkCharacter(cf.Position) end
	-- the carry follows a real walker: the avatar walks toward the hub while the shot plays (real time only; the follow reads the live avatar)
	if name == "carry_follow" and typeof(frame) ~= "number" then
		local c = character()
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if hum then hum:Move(if t < def.duration then Vector3.new(0, 0, -1) else Vector3.zero, false) end
	end
	-- the bag push: the avatar throws a jab every 1.4 s while the shot plays (real time only)
	if name == "bag_push" and typeof(frame) ~= "number" and t < def.duration and os.clock() - lastJab > 1.4 and Hold.current().context == nil then
		lastJab = os.clock()
		Avatar.startJab("perfect", os.clock())
	end
	-- stream where the camera will be a moment on
	local ahead = CamRig.sample(def, math.min(def.duration, t + 1), vp.X / vp.Y).Position
	streamAt(ahead, 2)
	if os.clock() - sh.lastPart >= 1 then
		sh.lastPart = os.clock()
		S.shotParts = countParts(cf.Position)
	end
	if typeof(frame) == "number" then
		lp:SetAttribute("HFB_PhotoFrameShown", math.floor(frame))
	elseif t >= def.duration and not sh.done then
		sh.done = true
		say(("shot %s done at %.2f s (shot time)"):format(name, t))
	end
end

local function shotCamStep()
	if shot ~= "shot" then return end
	if lp:GetAttribute("HFB_PhotoReady") ~= "shot" then
		waitSince = os.clock()
		return
	end
	shotStep()
	if not readyPrinted and sh.def then
		readyPrinted = true
		S.ready = true
		say("ready shot " .. tostring(sh.key))
	end
end


local function neutraliseFade()
	local c = character()
	if not c then return end
	local want = if hidesAvatar() then 1 else 0
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") and d.LocalTransparencyModifier ~= want then d.LocalTransparencyModifier = want end
	end
end

local function cameraStep()
	if not shot then return end
	hudHide()
	if lp:GetAttribute("HFB_PhotoReady") ~= shot then
		waitSince = os.clock()
		return
	end
	if shot == "shot" then return end -- played by shotCamStep (Camera + 1)
	if shot == "flythrough" then
		flyStep()
		if not readyPrinted then
			readyPrinted = true
			S.ready = true
			say(("ready %s variant %d"):format(shot, S.variant))
			say("start flythrough (press 0 to start it again)")
		end
		return
	elseif shot == "bosses" then
		bossStep()
		if not readyPrinted then
			readyPrinted = true
			S.ready = true
			say(("ready %s variant %d"):format(shot, S.variant))
		end
		return
	end
	local ctx = gather(shot)
	if not ctx then return end
	local vp = cam.ViewportSize
	local sol = PhotoMode.solve(shot, S.variant, S.nudge, ctx, vp.X, vp.Y, prevFit)
	prevFit = sol.fitted
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = sol.cf
	cam.FieldOfView = sol.fov
	S.shot, S.cf, S.fov, S.dist, S.subjects, S.viewport = shot, sol.cf, sol.fov, sol.dist, ctx.subjects, vp
	if shot == "bagpower" then
		setDof(sol.dist, 9, 0.55) -- the placed bosses behind go soft
	end
	if not S.ready then
		S.ready = true
	end
	if not readyPrinted then
		readyPrinted = true
		say(("ready %s variant %d"):format(shot, S.variant))
		say("start " .. shot)
	end
	-- punch with no auto-press running (the bag context is not open): one jab every 3 s, the plan's fallback
	if (shot == "punch" or shot == "bagpower") and os.clock() - startedAt > 8 and os.clock() - lastJab > 3 then
		local cur = Hold.current()
		if cur.context == nil then
			lastJab = os.clock()
			Avatar.startJab("perfect", os.clock())
		end
	end
end

local function lastStep()
	if not shot then return end
	cameraStep()
	-- after the camera module's transparency pass (Camera priority): the character is never faded (or, in the cinematic shots, always hidden)
	neutraliseFade()
end

local function holdPose()
	if not shot then return end
	local hold = lp:GetAttribute("HFB_PhotoHold")
	local c, hrp = avatarParts()
	if typeof(hold) == "CFrame" and c and hrp then
		local hum = c:FindFirstChildOfClass("Humanoid")
		if hum then
			if savedAutoRotate == nil then savedAutoRotate = hum.AutoRotate end
			hum.AutoRotate = false
		end
		if shot == "base" and S.cf then -- the base shot: the avatar faces the camera (variant by variant)
			local to = flat(S.cf.Position - hold.Position)
			if to.Magnitude > 1 then hold = CFrame.lookAt(hold.Position, hold.Position + to.Unit) end
		end
		hrp.CFrame = hold
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
end

-- ---------------------------------------------------------------- shot on / off, restart
local function restartShot()
	if not shot then return end
	if shot == "shot" then
		shotReset()
		sh.waitSince = os.clock()
		say("restart shot")
	elseif shot == "flythrough" then
		fly.variant = 0 -- rebuilt (and the stats reset) by the next frame
	elseif shot == "bosses" then
		clearBosses()
		boss.started, boss.cur, boss.done = false, 0, false
		startedAt0 = os.clock()
		S.bossRows, S.bossesDoneAt = {}, nil
	else
		say("start " .. shot)
	end
	pcall(function() Net.get("Profile", "TestReport"):FireServer({ name = "photo_restart", json = tostring(os.clock()) }) end)
end

local function stopShot()
	if not shot then return end
	pcall(function() RunService:UnbindFromRenderStep("HFB_PhotoCam") end)
	pcall(function() RunService:UnbindFromRenderStep("HFB_PhotoShotCam") end)
	if shot == "shot" then
		local hm = character() and character():FindFirstChildOfClass("Humanoid")
		if hm then hm:Move(Vector3.zero, false) end
		lp:SetAttribute("HFB_PhotoFrameShown", nil)
		shotReset()
		sh.meta = nil
		S.shotName, S.shotT, S.shotParts = nil, nil, nil
	end
	hudRestore()
	clearBosses()
	setDof(nil)
	local c = character()
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hum and savedAutoRotate ~= nil then hum.AutoRotate = savedAutoRotate end
	savedAutoRotate = nil
	if c and (shot == "flythrough" or shot == "bosses" or shot == "shot") then
		local hrp = c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then hrp.Anchored = false end
		for _, d in ipairs(c:GetDescendants()) do
			if d:IsA("BasePart") and d.LocalTransparencyModifier ~= 0 then d.LocalTransparencyModifier = 0 end
		end
	end
	cam.CameraType = Enum.CameraType.Custom
	S.shot, S.ready, S.cf, S.fly, S.bossRows = nil, false, nil, nil, nil
	shot, readyPrinted, prevFit = nil, false, nil
	fly.path, fly.variant = nil, 0
	boss.started, boss.cur, boss.done = false, 0, false
	say("off")
end

local function startShot(name: string)
	stopShot()
	shot = name
	startedAt, waitSince = os.clock(), os.clock()
	startedAt0 = os.clock()
	S.ready, S.nudge, nudgeH = false, 0, 0
	local v = TestHooks.get("PhotoVariant")
	S.variant = if typeof(v) == "number" and v >= 1 and v <= 3 then math.floor(v) else 1
	readyPrinted, prevFit = false, nil
	fly.path, fly.variant = nil, 0
	boss.started, boss.cur, boss.done = false, 0, false
	RunService:BindToRenderStep("HFB_PhotoCam", Enum.RenderPriority.Last.Value, lastStep)
	if name == "shot" then
		shotReset()
		sh.meta = nil
		RunService:BindToRenderStep("HFB_PhotoShotCam", Enum.RenderPriority.Camera.Value + 1, shotCamStep)
	end
	say("client on for " .. name .. " (waiting for the server)")
end

local function onShotChanged()
	local v = TestHooks.get("Photo")
	if typeof(v) == "string" and table.find(PhotoMode.SHOTS, v) then
		startShot(v)
	else
		stopShot()
	end
end
workspace:GetAttributeChangedSignal("HFB_Photo"):Connect(onShotChanged)
workspace:GetAttributeChangedSignal("HFB_PhotoVariant"):Connect(function()
	local v = TestHooks.get("PhotoVariant")
	if shot and typeof(v) == "number" and v >= 1 and v <= 3 then
		S.variant, prevFit = math.floor(v), nil
		say(("variant %d"):format(S.variant))
	end
end)
lp:GetAttributeChangedSignal("HFB_PhotoReady"):Connect(function()
	if shot and lp:GetAttribute("HFB_PhotoReady") == shot then
		readyPrinted, prevFit, S.ready = false, nil, false
		startedAt0 = os.clock()
		if shot == "flythrough" then fly.variant = 0 end
		if shot == "shot" then shotReset() sh.waitSince = os.clock() end
		if shot == "bosses" then clearBosses() boss.started, boss.cur, boss.done = false, 0, false end
	end
end)
RunService.Stepped:Connect(holdPose)

local function setVariant(n: number)
	S.variant = n
	prevFit = nil
	if shot == "bosses" then
		clearBosses()
		boss.started, boss.cur, boss.done = false, 0, false
		startedAt0 = os.clock()
		S.bossRows, S.bossesDoneAt = {}, nil
	end
	say(("variant %d"):format(S.variant))
end

UIS.InputBegan:Connect(function(input: InputObject)
	if not shot then return end
	local k = input.KeyCode
	if k == Enum.KeyCode.One or k == Enum.KeyCode.Two or k == Enum.KeyCode.Three then
		setVariant(if k == Enum.KeyCode.One then 1 elseif k == Enum.KeyCode.Two then 2 else 3)
	elseif k == Enum.KeyCode.Zero then
		restartShot()
	elseif k == Enum.KeyCode.LeftBracket then
		S.nudge -= 1
		say(("distance x%.2f"):format(1.1 ^ S.nudge))
	elseif k == Enum.KeyCode.RightBracket then
		S.nudge += 1
		say(("distance x%.2f"):format(1.1 ^ S.nudge))
	elseif k == Enum.KeyCode.Semicolon then
		nudgeH -= 1
		say(("height %+d"):format(nudgeH))
	elseif k == Enum.KeyCode.Quote then
		nudgeH += 1
		say(("height %+d"):format(nudgeH))
	elseif k == Enum.KeyCode.P then
		Avatar.startJab("perfect", os.clock())
	end
end)

-- the probe's handles
PhotoMode.api = {
	setVariant = function(n: number) setVariant(n) end,
	restart = function() restartShot() end,
	setNudge = function(n: number) S.nudge, prevFit = n, nil end,
	frame = function() cameraStep(); neutraliseFade() end,
}

print("Photo: client script loaded")
task.defer(onShotChanged)
