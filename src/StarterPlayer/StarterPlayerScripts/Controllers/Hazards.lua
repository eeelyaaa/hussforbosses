--!nonstrict
-- Controllers/Hazards: draws the six zone hazards from the server clock (m1-contract.md B, E; m2-contract.md C; Shared/Hazards).
-- Nothing per frame crosses the network: every RenderStepped each hazard model is posed from
-- Hazards.volumes(id, track, Clock.now()), the same pure function the server's hit test uses. The server's own copy of a
-- model never moves (this is the client's replica, posed locally). Models: Workspace.Zones.Z<n>.Hazard_<n>, tag HFB_Hazard,
-- attributes HazardId and TrackHome (CFrame, the track's home).
--   1 Rolling Log   the log rolls (offset / radius about the lane axis)             (M1)
--   2 Tumble Cactus, 3 Swinging Anchor (+ Chain), 4 Sliding Ice Block, 6 Orbit Meteor (+ Shadow): the model's Body follows
--                   volumes()[1]; no volume (the cactus between runs) = Body not drawn
--   5 Lava Burst Row: Tile_1..6 follow Hazards.lavaTiles: idle = a faint flat tile, glow = the warning (bright, pulsing),
--                   erupt = the raised block (the volume the server hits with)
-- THE 0.6 S WARNING (brief system 6): a flat marker on the lane where the hazard will be at t + Config.Hazards.WARN_S
-- (volumes(id, track, t + WARN_S)), shown while there is something to warn about; lava's glow (0.8 s) is its own warning.
-- Display only. API: Hazards.init(), Hazards.state() -> { model, track, off, t } (the log, for the M1 checks),
-- Hazards.snapshot() -> per hazard id { id, bodyPos, bodyShown, warn, warnPos, tiles } (the M2-12 check).
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Skin = require(Shared.Skin)
local SharedHazards = require(Shared.Hazards)
local Clock = require(script.Parent.Clock)
local BossVisuals = require(script.Parent.BossVisuals)

-- M7.5 (M75-HZ) 7 Big Stomp (m7.5-contract.md 3.1): the model Hazard_7 (only in Workspace while ZONE7 is on: the server parks it in
--   ServerStorage otherwise, so this client never sees it) has Print_k (static pads), Shadow_k, Foot_k (k = 1..3; each carries its own leg: Shin, Knee, Thigh, which ride the foot's PivotTo; no static Leg since 2026-12-03). Each
--   frame, from Shared/Hazards.stompState(k, Clock.now()) (the server clock every client shares, so two clients agree): the shadow grows
--   from nothing to the print's size over warn_s (it teaches the stomp before the foot falls), the foot falls in the last fall_s of
--   the warning and touches the print exactly when the server's hit box starts, stays down_s, then lifts over rise_s. Slam shake, dust,
--   near-miss and sounds are Feel / Audio (W2): they read Hazards.stompSnapshot() or the same phase function.
local Hazards = {}
local logs = {} -- model -> { track, shadow, groundY }   (hazard 1)
local others = {} -- model -> { id, track, body, chain, shadow, tiles, marker, markerOn, bodyOn }   (hazards 2..6)
local stomps = {} -- model -> { track, prints = { [k] = { foot, footSize, footOffset, shadow, shadowSize, state, phase, footY } } }   (hazard 7)
local last = { off = 0, t = 0 }
local started = false
local DRAW_RANGE = 420 -- studs from the camera; farther hazards are not posed (nobody can see them)

local function flatPart(name: string, color: Color3, transparency: number): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Transparency = transparency
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end

local function ground(model: Model, track): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model, BossVisuals.fx() }
	local from = track.home.Position
	local r = workspace:Raycast(from, Vector3.new(0, -40, 0), params)
	return if r then r.Position.Y else from.Y - Config.Hazards.LOG.thickness / 2
end

-- ------------------------------------------------------------------------------------------------ hazard 1: the log
local function setupLog(model: Model)
	local function build()
		if logs[model] or typeof(model:GetAttribute("TrackHome")) ~= "CFrame" then
			return
		end
		local track = SharedHazards.trackOf(model)
		if not track then
			return
		end
		local shadow = flatPart("LogWarning", Skin.Tokens.colors.alarmOrange, 1)
		local L = Config.Hazards.LOG
		shadow.Size = Vector3.new(L.thickness, 0.1, L.length)
		shadow.Parent = BossVisuals.fx()
		logs[model] = { track = track, shadow = shadow, groundY = ground(model, track) + 0.06 }
	end
	build()
	if not logs[model] then
		model:GetAttributeChangedSignal("TrackHome"):Connect(build)
	end
end

local function moving(t: number, laneWidth: number): boolean
	local _, _, v = SharedHazards.logOffset(t, laneWidth)
	return v ~= 0
end

local function renderLog(t: number)
	for model, d in pairs(logs) do
		if not model.Parent then
			d.shadow:Destroy()
			logs[model] = nil
			continue
		end
		local track = d.track
		local off = SharedHazards.logOffset(t, track.laneWidth)
		local pos = SharedHazards.logCFrame(track, t).Position
		local radius = Config.Hazards.LOG.thickness / 2
		model:PivotTo(CFrame.new(pos) * CFrame.fromAxisAngle(track.along, off / radius) * track.home.Rotation)
		last.off, last.t, last.model = off, t, model
		last.meas = (model:GetPivot().Position - track.home.Position):Dot(track.across)
		-- the warning
		local warn = Config.Hazards.WARN_S
		local ahead = SharedHazards.logOffset(t + warn, track.laneWidth)
		if moving(t, track.laneWidth) or moving(t + warn, track.laneWidth) then
			local p = track.home.Position + track.across * ahead
			d.shadow.CFrame = CFrame.fromMatrix(Vector3.new(p.X, d.groundY, p.Z), track.across, Vector3.yAxis)
			d.shadow.Transparency = 0.45
		else
			d.shadow.Transparency = 1
		end
	end
end

-- ------------------------------------------------------------------------------------------------ hazards 2..6
local function setupOther(model: Model, id: number)
	local function build()
		if others[model] or typeof(model:GetAttribute("TrackHome")) ~= "CFrame" then
			return
		end
		local track = SharedHazards.trackOf(model)
		if not track then
			return
		end
		local d = { id = id, track = track, tiles = {}, markerOn = false, bodyOn = true, model = model }
		d.body = model:FindFirstChild("Body")
		d.chain = model:FindFirstChild("Chain")
		d.shadow = model:FindFirstChild("Shadow")
		for k = 1, Config.Hazards.LAVA.tiles do
			local tile = model:FindFirstChild("Tile_" .. k)
			if tile then
				d.tiles[k] = tile
			end
		end
		if id ~= 5 then
			local marker = flatPart("Warning" .. id, Skin.Tokens.colors.alarmOrange, 1)
			marker.Size = Vector3.new(1, 0.1, 1)
			marker.Parent = BossVisuals.fx()
			d.marker = marker
		end
		others[model] = d
	end
	build()
	if not others[model] then
		model:GetAttributeChangedSignal("TrackHome"):Connect(build)
	end
end

local function setBodyShown(d, shown: boolean)
	if d.bodyOn == shown then
		return
	end
	d.bodyOn = shown
	-- M5-HZ-1: the model is a Body proxy plus welded detail parts (they ride along when Body is posed): hide every part of it.
	-- A model of the old single-part shape has only Body / Chain / Shadow, so this covers both.
	for _, p in ipairs(d.model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = if shown then 0 else 1
		end
	end
end

local function warnMarker(d, t: number)
	local track = d.track
	local vols = SharedHazards.volumes(d.id, track, t + Config.Hazards.WARN_S)
	local v = vols[1]
	if not v then
		d.markerOn = false
		d.marker.Transparency = 1
		return
	end
	local w = SharedHazards.toWorld(track, v)
	local y = track.home.Position.Y + 0.11
	local size
	local cf = CFrame.fromMatrix(Vector3.new(w.Position.X, y, w.Position.Z), track.across, Vector3.yAxis)
	if v.shape == "box" then
		size = Vector3.new(2 * v.ha, 0.1, 2 * v.hl)
	else
		size = Vector3.new(2 * v.r, 0.1, 2 * v.r)
	end
	d.marker.Size = size
	d.marker.CFrame = cf
	d.marker.Transparency = 0.45
	d.markerOn = true
	d.warnPos = cf.Position
end

local function renderOther(d, t: number)
	local track = d.track
	local id = d.id
	-- the parts may arrive after the model's attributes: look again until they are all there
	if not d.complete then
		local m = d.model
		d.body = d.body or m:FindFirstChild("Body")
		d.chain = d.chain or m:FindFirstChild("Chain")
		d.shadow = d.shadow or m:FindFirstChild("Shadow")
		local tiles = 0
		for k = 1, Config.Hazards.LAVA.tiles do
			d.tiles[k] = d.tiles[k] or m:FindFirstChild("Tile_" .. k)
			if d.tiles[k] then
				tiles += 1
			end
		end
		d.complete = if id == 5 then tiles == Config.Hazards.LAVA.tiles elseif id == 3 then d.body ~= nil and d.chain ~= nil elseif id == 6 then d.body ~= nil and d.shadow ~= nil else d.body ~= nil
	end
	if id == 5 then
		local V = Config.Hazards.LAVA
		local states = SharedHazards.lavaTiles(t)
		local tw = track.laneWidth / V.tiles
		local pulse = 0.3 + 0.15 * math.sin(t * 14)
		local C = Skin.Tokens.colors
		d.tileStates = states
		for k, tile in pairs(d.tiles) do
			local st = states[k]
			local a = -track.laneWidth / 2 + tw * (k - 0.5)
			local base = track.home.Position + track.across * a
			if st == "erupt" then
				tile.Size = Vector3.new(tw, V.height, V.tile_along)
				tile.Position = base + Vector3.new(0, V.height / 2, 0)
				tile.Transparency = 0
				tile.Color = C.alarmOrange
			else
				tile.Size = Vector3.new(tw, 0.2, V.tile_along)
				tile.Position = base + Vector3.new(0, 0.3, 0)
				tile.Transparency = if st == "glow" then pulse else 0.8
				tile.Color = C.alarmOrange
			end
		end
		return
	end
	local vols = SharedHazards.volumes(id, track, t)
	local v = vols[1]
	if v and d.body then
		local cf = SharedHazards.toWorld(track, v)
		d.body.CFrame = cf
		setBodyShown(d, true)
		if id == 3 and d.chain then
			local A = Config.Hazards.ANCHOR
			local top = track.home.Position + Vector3.new(0, A.pivot_height, 0)
			local bottom = cf.Position + Vector3.new(0, v.hy, 0)
			local len = (top - bottom).Magnitude
			d.chain.Size = Vector3.new(d.chain.Size.X, d.chain.Size.Y, len)
			d.chain.CFrame = CFrame.lookAt((top + bottom) / 2, bottom)
		elseif id == 6 and d.shadow then
			d.shadow.CFrame = CFrame.new(cf.Position.X, track.home.Position.Y + 0.25, cf.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
		end
	else
		setBodyShown(d, false)
	end
	warnMarker(d, t)
end

-- ------------------------------------------------------------------------------------------------ hazard 7: Big Stomp (M7.5)
local function boxOf(inst: Instance): (CFrame?, Vector3?)
	if inst:IsA("BasePart") then
		return inst.CFrame, inst.Size
	elseif inst:IsA("Model") then
		return inst:GetBoundingBox()
	end
	return nil, nil
end

local function pivotOf(inst: Instance): CFrame
	return if inst:IsA("Model") then inst:GetPivot() else (inst :: BasePart).CFrame
end

local function setShown(inst: Instance, shown: boolean)
	local m = if shown then 0 else 1
	if inst:IsA("BasePart") then
		inst.LocalTransparencyModifier = m
	end
	for _, p in ipairs(inst:GetDescendants()) do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = m
		end
	end
end

-- Looks for the parts of print k that are not found yet (they may stream in after the model). Returns true when foot and shadow are in.
local function stompParts(d, k: number): boolean
	local pr = d.prints[k]
	local m = d.model
	local S = Config.Hazards.STOMP
	if not pr.foot then
		local foot = m:FindFirstChild("Foot_" .. k)
		local cf, size
		if foot then
			cf, size = boxOf(foot)
		end
		if foot and cf and size then
			pr.foot = foot
			pr.footHalfY = size.Y / 2
			pr.footRot = cf.Rotation
			pr.footOffset = cf:ToObjectSpace(pivotOf(foot)) -- the pivot seen from the box centre (kept through every pose)
		end
	end
	if not pr.shadow then
		local sh = m:FindFirstChild("Shadow_" .. k)
		if sh then
			pr.shadow = sh
			if sh:IsA("BasePart") then
				pr.shadowCF = sh.CFrame
				pr.shadowY = sh.Size.Y
			end
		end
	end
	if pr.restY == nil then
		-- the foot rests on its print pad's top when the pad is there, else on the lane (TrackHome's height)
		local pad = m:FindFirstChild("Print_" .. k)
		local cf, size
		if pad then
			cf, size = boxOf(pad)
		end
		if cf and size then
			pr.restY = cf.Position.Y + size.Y / 2
		elseif pr.foot then
			pr.restY = d.track.home.Position.Y
		end
	end
	local c = d.track.home.Position + d.track.across * S.ACROSS[k] + d.track.along * S.ALONG[k]
	pr.centre = Vector3.new(c.X, d.track.home.Position.Y, c.Z)
	return pr.foot ~= nil and pr.shadow ~= nil
end

local function setupStomp(model: Model)
	local function build()
		if stomps[model] or typeof(model:GetAttribute("TrackHome")) ~= "CFrame" then
			return
		end
		local track = SharedHazards.trackOf(model)
		if not track then
			return
		end
		local d = { model = model, track = track, prints = {} }
		for k = 1, Config.Hazards.STOMP.prints do
			d.prints[k] = { state = "up", phase = 0 }
		end
		stomps[model] = d
	end
	build()
	if not stomps[model] then
		model:GetAttributeChangedSignal("TrackHome"):Connect(build)
	end
end

local stompFootLift = SharedHazards.stompFootLift -- the foot's underside above its print at a phase (Shared: pure, checked in edit mode)

local function renderStomp(d, t: number)
	local S = Config.Hazards.STOMP
	d.t = t
	if not d.complete then
		local all = true
		for k = 1, S.prints do
			if not stompParts(d, k) then
				all = false
			end
		end
		d.complete = all
	end
	for k = 1, S.prints do
		local pr = d.prints[k]
		local state, ph = SharedHazards.stompState(k, t)
		pr.state, pr.phase = state, ph
		if pr.foot and pr.restY then
			local lift = stompFootLift(ph)
			local bottom = pr.restY + lift
			local box = CFrame.new(pr.centre.X, bottom + pr.footHalfY, pr.centre.Z) * pr.footRot
			local target = box * pr.footOffset
			if pr.foot:IsA("Model") then
				pr.foot:PivotTo(target)
			else
				pr.foot.CFrame = target
			end
			pr.footY = bottom
		end
		if pr.shadow then
			local shown = state ~= "up"
			local scale = if state == "warn" then math.max(0.05, ph / S.warn_s) else 1
			pr.shadowScale = if shown then scale else 0
			if pr.shadow:IsA("BasePart") and pr.shadowCF then
				pr.shadow.Size = Vector3.new(S.print_across * scale, pr.shadowY, S.print_along * scale)
				pr.shadow.CFrame = pr.shadowCF
			end
			if pr.shadowShown ~= shown then
				pr.shadowShown = shown
				setShown(pr.shadow, shown)
			end
		end
	end
end

-- For checks and W2 (Feel, Audio): every print of the first live stomp model { [k] = { state, phase, footY, shadowScale, restY,
-- centre } } and the clock time it was posed at, or nil.
function Hazards.stompSnapshot()
	for _, d in pairs(stomps) do
		local out = {}
		for k, pr in ipairs(d.prints) do
			out[k] = { state = pr.state, phase = pr.phase, footY = pr.footY, shadowScale = pr.shadowScale, restY = pr.restY, centre = pr.centre }
		end
		return out, d.t
	end
	return nil, nil
end

local function setup(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local id = model:GetAttribute("HazardId")
	if typeof(id) ~= "number" then
		return
	end
	if id == 1 then
		if not logs[model] then
			setupLog(model)
		end
	elseif id >= 2 and id <= 6 then
		if not others[model] then
			setupOther(model, id)
		end
	elseif id == SharedHazards.STOMP_ID then
		if not stomps[model] then
			setupStomp(model)
		end
	end
end

local function render()
	local t = Clock.now()
	renderLog(t)
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	for model, d in pairs(others) do
		if not model.Parent then
			if d.marker then
				d.marker:Destroy()
			end
			others[model] = nil
			continue
		end
		if not camPos or (camPos - d.track.home.Position).Magnitude < DRAW_RANGE then
			renderOther(d, t)
		end
	end
	-- M7.5 hazard 7 (a model that left Workspace, ZONE7 off, is forgotten; it comes back through the tag's Added signal)
	for model, d in pairs(stomps) do
		if not model:IsDescendantOf(workspace) then
			stomps[model] = nil
			continue
		end
		if not camPos or (camPos - d.track.home.Position).Magnitude < DRAW_RANGE then
			renderStomp(d, t)
		end
	end
end

function Hazards.state()
	return last
end

function Hazards.snapshot()
	local out = {}
	for _, d in pairs(others) do
		local row = { id = d.id, bodyShown = d.bodyOn, warn = d.markerOn }
		if d.body then
			row.bodyPos = d.body.Position
		end
		if d.markerOn then
			row.warnPos = d.warnPos
		end
		if d.tileStates then
			row.tiles = table.concat(d.tileStates, ",")
		end
		out[d.id] = row
	end
	return out
end

function Hazards.init()
	if started then
		return
	end
	started = true
	for _, m in ipairs(CollectionService:GetTagged("HFB_Hazard")) do
		setup(m)
	end
	CollectionService:GetInstanceAddedSignal("HFB_Hazard"):Connect(setup)
	RunService.RenderStepped:Connect(render)
end

return Hazards
