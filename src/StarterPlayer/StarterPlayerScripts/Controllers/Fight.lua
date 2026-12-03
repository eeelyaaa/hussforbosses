--!strict
-- Controllers/Fight: the client side of a boss fight (m1-contract.md sections C, H "Fight events -> moves", I;
-- m1-punch-and-fight.md, M1-07). The server decides every result; this module asks, shows and moves.
--   * Within a roaming boss's fight range (M3-F5-3) with no fight: the Huss button is in "start" mode (FIGHT) and the start
--     prompt shows the glyph of the input in use; a punch (or the prompt, tap, gamepad trigger) sends Fight.Start { roamerId }.
--   * Fight.State started: the Hold controller runs the bar with the band's zone (M3), the overlay shows, the camera frames the boss
--     and stays put, the player is held in place (B13: the server stands the character at the fight spot and
--     freezes WalkSpeed/jump; the client only turns AutoRotate off), the boss loops `guard`.
--   * Beats -> hitGood / hitPerfect (a three) / hitBig; Fight.Beat won -> cutContact on the later beats (B22);
--     Fight.Heart -> attack (lastHeart, which ends in the gloat, then idle, when last); win -> defeat; run -> idle.
--   * Run (Backspace, B, the Run button) sends Fight.Run {}; a loss or run cancels a running burst (F fades 40 ms).
--   * M5 fights that fight back (m5-design.md section 1; Fight.Attack): the server sends each attack 0.35 s ahead. This module
--     keeps ONE attack at a time and raises it through Controllers/FightEvents (the hub the overlay, boss moves, Feel and Audio
--     read): 'windup' at windupAt on the SERVER clock (a Heartbeat step, so within one frame of the time, not on receipt),
--     'countered' the frame a release stamped inside the window is made (predicted from the synced clock; the server's word
--     confirms or, when it says hit, corrects), 'hit' at strikeAt + LATE_GRACE_S when this player has released nothing (the hold
--     is cancelled, the boss plays the strike; the server's Fight.Attack / Fight.Heart confirm), 'moved', 'ended'.
-- API: Fight.init(views, deps), Fight.active() -> fight?, Fight.inStartRing() -> padId?, Fight.requestStart(),
--      Fight.run(), Fight.lastGlyph, Fight.log (events seen, for checks).
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Skin = require(Shared:WaitForChild("Skin"))
local BurstClock = require(script.Parent:WaitForChild("BurstClock"))
local Hold = require(script.Parent:WaitForChild("Hold"))
local Input = require(script.Parent:WaitForChild("Input"))
local BossVisuals = require(script.Parent:WaitForChild("BossVisuals"))
local FightEvents = require(script.Parent:WaitForChild("FightEvents"))

local START_PENDING_S = 2
local Config = require(Shared:WaitForChild("Config"))
local TestHooks = require(Shared:WaitForChild("TestHooks"))

local Fight = {}
Fight.log = {} :: { any }
Fight.lastGlyph = nil :: string?
Fight.PAD_IDLE = false -- M6 PERF-F: the retired pads' hidden Boss_* templates are not animated (see Fight.init)

local views: any = {}
local moves: any = nil -- Controllers/BossMoves (M1-09), or a no-op
local fx: any = nil -- Controllers/BossFx (M3-F4-1), or nil: setFighting / setHealth (M3-FC-1 wiring)
local current: any = nil -- the running fight
local attack: any = nil -- M5: the boss attack in play { fightId, seq, windupAt, strikeAt, mode, state pending|windup|countered|hit|moved, ... }
local earlyAttack: any = nil -- a Fight.Attack that arrived before its Fight.State started
local pendingUntil = 0
local saved: any = nil -- movement and camera values to restore
local fightCam: any = nil -- REL75-CAM-1: { mirror: boolean } the side the fight camera uses, decided once at the fight's start; nil outside a fight
local promptShown = false

local function logEvent(kind: string, data: any)
	table.insert(Fight.log, { kind = kind, at = os.clock(), data = data })
	if #Fight.log > 60 then
		table.remove(Fight.log, 1)
	end
end

local function call(target: any, method: string, ...: any)
	if target and type(target[method]) == "function" then
		local ok, err = pcall(target[method], ...)
		if not ok then
			warn(("[HFB] Fight: %s failed: %s"):format(method, tostring(err)))
		end
	end
end

-- Pads: CollectionService tag HFB_BossPad, attribute PadId; children Ring (attribute RingRadius), Boss.
local function pads(): { Instance }
	return CollectionService:GetTagged("HFB_BossPad")
end

local function padById(padId: string): Instance?
	for _, pad in ipairs(pads()) do
		if pad:GetAttribute("PadId") == padId then
			return pad
		end
	end
	return nil
end

local function bossOf(pad: Instance?): Model?
	if not pad then
		return nil
	end
	local b = pad:FindFirstChild("Boss")
	if b and b:IsA("Model") then
		return b
	end
	for _, d in ipairs(pad:GetDescendants()) do
		if d:IsA("Model") and CollectionService:HasTag(d, "HFB_Boss") then
			return d
		end
	end
	return nil
end

local function rootPart(): BasePart?
	local char = Players.LocalPlayer and Players.LocalPlayer.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function humanoid(): Humanoid?
	local char = Players.LocalPlayer and Players.LocalPlayer.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

function Fight.active(): any
	return current
end

-- M3-F5-3: the roaming boss whose fight range holds the player (Shared/Roam.range from its drawn box; the server allows ROAM.SLACK
-- more), when no fight runs and the player is not carrying a boss. Returns the roamer id. The Huss button reads FIGHT while this is
-- non-nil, and a punch, the prompt, a tap or the gamepad trigger all go through requestStart.
-- M7 CARRY_STACK (W2 merge): FIGHT stays while the stack has room (Carry.full is false under CarryLimit; limit 1 with the flag
-- off, so off it is exactly the old 'carrying' test).
local function carryFull(): boolean
	local ok, Carry = pcall(require, script.Parent.Carry) -- (Carry requires Fight, so it is read late)
	return ok and type(Carry) == "table" and type(Carry.full) == "function" and Carry.full() == true
end

function Fight.inStartRing(): string?
	if current then
		return nil
	end
	local root = rootPart()
	if not root then
		return nil
	end
	local id = BossVisuals.inRange(root.Position)
	if id and carryFull() then
		return nil
	end
	return id
end

local retried = false -- one automatic retry per press after a "ring" refusal
local lastRequested: string? = nil

function Fight.requestStart(isRetry: boolean?)
	local roamerId = Fight.inStartRing()
	if not roamerId or os.clock() < pendingUntil then
		return
	end
	if not isRetry then
		retried = false
	end
	pendingUntil = os.clock() + START_PENDING_S
	lastRequested = roamerId
	logEvent("request", { padId = roamerId, roamerId = roamerId })
	Net.get("Fight", "Start"):FireServer({ roamerId = roamerId })
end

function Fight.run()
	if not current then
		return
	end
	logEvent("runRequest", { fightId = current.fightId })
	Net.get("Fight", "Run"):FireServer({})
end

-- Eases the camera toward frameBoss of the boss as it is now for `secs` (SETTLE_LERP of the way each frame), at Camera priority
-- (between Feel's undo and its shake); one follow at a time. Used by the start (SETTLE_S) and by the keep-in-view net (M5-F-2).
function Fight.followCamera(boss: Model, secs: number)
	local cam = workspace.CurrentCamera
	if secs <= 0 or not cam or not saved then
		return
	end
	local t0 = os.clock()
	local me = saved
	pcall(RunService.UnbindFromRenderStep, RunService, "HFB_FightSettle")
	RunService:BindToRenderStep("HFB_FightSettle", Enum.RenderPriority.Camera.Value, function()
		local r = rootPart()
		if saved ~= me or os.clock() - t0 > secs or not boss.Parent or not r or cam.CameraType ~= Enum.CameraType.Scriptable then
			pcall(RunService.UnbindFromRenderStep, RunService, "HFB_FightSettle")
			return
		end
		cam.CFrame = cam.CFrame:Lerp(Fight.frameBoss(boss, r.Position, cam), Config.Fight.CAMERA.SETTLE_LERP or 0.25)
	end)
end

-- Held in place and the fight camera (B13). Saved values are restored on end.
-- `spot` (Fight.State started, M1-26b): the server already stood the character there facing the boss; the client sets
-- the same CFrame at once (it owns the character's physics, and the move may replicate after the remote), then frames.
local function hold(boss: Model?, spot: Vector3?)
	local hum = humanoid()
	local root = rootPart()
	local cam = workspace.CurrentCamera
	-- WalkSpeed and jump are the server's (Systems/Fight freeze/unfreeze, B13): its freeze has already replicated when
	-- this runs, so saving and restoring them here wrote 0 back after Run (M1-26b). The client keeps only AutoRotate.
	saved = {
		hum = hum,
		autoRotate = hum and hum.AutoRotate,
		camType = cam and cam.CameraType,
	}
	if hum then
		hum.AutoRotate = false
	end
	if root and boss and cam then
		local at = if typeof(spot) == "Vector3" then spot else root.Position
		local centre = boss:GetBoundingBox().Position
		local flat = Vector3.new(centre.X - at.X, 0, centre.Z - at.Z)
		if flat.Magnitude > 0.1 then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = CFrame.lookAt(at, at + flat.Unit)
			cam.CameraType = Enum.CameraType.Scriptable
			fightCam = { mirror = Fight.pickSide(boss, root.Position, cam) } -- REL75-CAM-1: once, for the whole fight
			cam.CFrame = Fight.frameBoss(boss, root.Position, cam)
			-- M4 integration (TEAM CALL M4-INT-4): a roaming boss snaps to its held spot and turns to face the player AFTER this
			-- first framing, so for SETTLE_S the camera follows frameBoss of the boss as it is now (eased; RenderStep at Camera
			-- priority, between Feel's undo and its shake), then stays still as before. FightCamera/a found the box off screen.
			Fight.followCamera(boss, Config.Fight.CAMERA.SETTLE_S or 0)
		end
	end
end

-- The camera CFrame that frames the whole boss (M1-26, Config.Fight.CAMERA). Pure: reads the boss's bounding box and H,
-- the player's position and the camera's FOV and viewport; moves nothing.
-- The camera's view scale (tan of half the vertical and horizontal angle). The model is FOV + aspect; on the real camera
-- (M5-F-2, ultrawide) it is measured: a point at the model's top-right and bottom-left corner of the view, 100 studs ahead of
-- a camera at the origin, is projected by WorldToViewportPoint and the ratio gives the real scale. A fake camera (a table
-- with ViewportSize and FieldOfView, as the checks pass) keeps the model. The camera's CFrame is put back in the same frame.
local function viewTans(cam: any): (number, number)
	local vp = cam.ViewportSize
	local tanV = math.tan(math.rad(cam.FieldOfView) / 2)
	local tanH = tanV * (vp.X / math.max(vp.Y, 1))
	if Config.Fight.CAMERA.CALIBRATE and typeof(cam) == "Instance" and cam:IsA("Camera") and vp.X > 1 and vp.Y > 1 then
		local prevCf = cam.CFrame
		local ok, tr, bl = pcall(function()
			cam.CFrame = CFrame.new()
			local a = cam:WorldToViewportPoint(Vector3.new(100 * tanH, 100 * tanV, -100))
			local b = cam:WorldToViewportPoint(Vector3.new(-100 * tanH, -100 * tanV, -100))
			return a, b
		end)
		cam.CFrame = prevCf
		if ok and tr and bl then
			local du, dv = (tr.X - bl.X) / vp.X, (bl.Y - tr.Y) / vp.Y -- the model says 1 and 1
			if du > 0.2 and dv > 0.2 then
				tanH /= math.clamp(du, 0.5, 2)
				tanV /= math.clamp(dv, 0.5, 2)
			end
		end
	end
	return tanV, tanH
end
Fight.viewTans = viewTans

-- FIGHT-CAM-TWEAK values, read live (the hooks are Studio-only client hooks; nil elsewhere)
function Fight.camDist(): number
	local C = Config.Fight.CAMERA
	local h = TestHooks.get("FightCamDist")
	local m = (C.DIST_MULT or 1) * (if typeof(h) == "number" and h == h then math.clamp(h, 0.2, 5) else 1)
	return m
end
function Fight.camAz(): number
	local C = Config.Fight.CAMERA
	local h = TestHooks.get("FightCamAz")
	return (C.AZ_DEG or 0) + (if typeof(h) == "number" and h == h then math.clamp(h, -180, 180) else 0)
end

local function frameAt(boss: Model, playerPos: Vector3, cam: Camera, sideDeg: number, mirror: boolean?): CFrame
	local C = Config.Fight.CAMERA
	local bbCf, bbSize = boss:GetBoundingBox()
	local h = boss:GetAttribute("H")
	local height = if typeof(h) == "number" then h else bbSize.Y
	local center = bbCf.Position
	local toPlayer = Vector3.new(playerPos.X - center.X, 0, playerPos.Z - center.Z)
	toPlayer = if toPlayer.Magnitude > 0.01 then toPlayer.Unit else Vector3.new(0, 0, 1)
	local elev = math.rad(C.ELEV_DEG)
	local dir = Vector3.yAxis -- set by solve(side) below
	local tanV, tanH = viewTans(cam)
	local pad = 1 + (C.BOX_PAD or 0) -- M5-F-2: room for a lunge and the wind-up shake
	local corners = {}
	for _, sx in { -0.5, 0.5 } do
		for _, sy in { -0.5, 0.5 } do
			for _, sz in { -0.5, 0.5 } do
				table.insert(corners, (bbCf * CFrame.new(bbSize.X * sx * pad, bbSize.Y * sy * pad, bbSize.Z * sz * pad)).Position)
			end
		end
	end
	local wantW, wantH = C.BAND_RIGHT - C.BAND_LEFT, C.BAND_BOTTOM - C.BAND_TOP
	-- REL75-CAM-1: mirrored, the avatar lands right of the boss (under the Huss button), so the boss band moves left by MIRROR_SHIFT_U
	local midU, midV = (C.BAND_LEFT + C.BAND_RIGHT) / 2 - (if mirror then (C.MIRROR_SHIFT_U or 0) else 0), (C.BAND_TOP + C.BAND_BOTTOM) / 2
	-- At a distance: look at the box, pan the aim until the box's screen rectangle is centred in the band, then
	-- report the camera and whether the rectangle fits the band.
	local function fitAt(dist: number): (CFrame, boolean)
		local aim = center
		local cf = CFrame.lookAt(center + dir * dist, aim)
		local w, hh = 0, 0
		for _ = 1, C.PAN_ITERATIONS do
			cf = CFrame.lookAt(center + dir * dist, aim)
			local minU, maxU, minV, maxV = math.huge, -math.huge, math.huge, -math.huge
			for _, p in corners do
				local l = cf:PointToObjectSpace(p)
				local depth = math.max(-l.Z, 0.1)
				local u = 0.5 + l.X / (depth * tanH) / 2
				local v = 0.5 - l.Y / (depth * tanV) / 2
				minU, maxU, minV, maxV = math.min(minU, u), math.max(maxU, u), math.min(minV, v), math.max(maxV, v)
			end
			w, hh = maxU - minU, maxV - minV
			local depthC = (center - cf.Position).Magnitude
			aim = aim
				+ cf.RightVector * (((minU + maxU) / 2 - midU) * 2 * tanH * depthC)
				- cf.UpVector * (((minV + maxV) / 2 - midV) * 2 * tanV * depthC)
		end
		cf = CFrame.lookAt(center + dir * dist, aim)
		return cf, w <= wantW and hh <= wantH
	end
	-- The camera for one side angle: the bisection on the distance, as before.
	local function solve(sideUsed: number): CFrame
		local yawed = CFrame.Angles(0, math.rad(if mirror then -sideUsed else sideUsed), 0) * toPlayer
		dir = (yawed * math.cos(elev) + Vector3.new(0, math.sin(elev), 0)).Unit
		local lo, hi = height * C.MIN_DIST_H, bbSize.Magnitude * 20
		local best = select(1, fitAt(hi))
		for _ = 1, C.FIT_ITERATIONS do
			local mid = (lo + hi) / 2
			local cf, fits = fitAt(mid)
			if fits then
				hi, best = mid, cf
			else
				lo = mid
			end
		end
		return best
	end
	-- FIGHT-CAM-TWEAK: AZ_DEG (+ HFB_FightCamAz) swings the camera from the side toward the line behind the player, and the
	-- distance is the farther of (the fit at the swung angle) and (the fit at the ORIGINAL angle x DIST_MULT x HFB_FightCamDist):
	-- the net pull-back is about DIST_MULT on every tier, where a plain multiplier on the swung fit gave +28% on a wide Titan
	-- (a boss seen more head-on is deeper in the view, so its own fit already moves out). The camera backs off along its view line.
	local az = Fight.camAz()
	local best = solve(math.max(sideDeg - az, 0))
	local mult = Fight.camDist()
	local have = (center - best.Position).Magnitude
	local ref = if az ~= 0 then (center - solve(sideDeg).Position).Magnitude else have
	local target = math.max(have, ref * mult)
	if target > have + 1e-4 then
		best = best - best.LookVector * (target - have)
	end
	return best
end

-- === REL75-CAM-1: wall-aware side and pull-in (all numbers in Config.FightCamera.CAMERA) ===
-- Walls are collidable, not (nearly) transparent parts that are not a character, the boss or a client effect folder. The camera is
-- Scriptable, so it ignores walls itself; these tests only decide where to put it.
local function wallParams(boss: Model?): (RaycastParams, OverlapParams)
	local skip: { Instance } = {}
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			table.insert(skip, pl.Character)
		end
	end
	if boss then
		table.insert(skip, boss)
	end
	for _, name in { "HFB_ClientFx", "FxClient", "HFB_ClientPets" } do
		local f = workspace:FindFirstChild(name) -- stream-ok: client-created folders, looked up per call
		if f then
			table.insert(skip, f)
		end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = skip
	rp.RespectCanCollide = true
	rp.IgnoreWater = true
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = skip
	op.RespectCanCollide = true
	return rp, op
end

local function isWall(part: BasePart): boolean
	if not part.CanCollide or part.Transparency >= Config.Fight.CAMERA.IGNORE_ALPHA then
		return false
	end
	local m = part:FindFirstAncestorWhichIsA("Model")
	return not (m and m:FindFirstChildOfClass("Humanoid"))
end

-- Distance along a -> b to the first wall, or nil. radius > 0 casts a sphere (falls back to a ray when it starts inside a part).
local function firstWall(rp: RaycastParams, a: Vector3, b: Vector3, radius: number): number?
	local d = b - a
	local len = d.Magnitude
	if len < 1e-3 then
		return nil
	end
	local C = Config.Fight.CAMERA
	local skip = table.clone(rp.FilterDescendantsInstances)
	for _ = 1, C.CAST_SKIP_MAX do
		rp.FilterDescendantsInstances = skip
		local hit = if radius > 0 then workspace:Spherecast(a, radius, d, rp) else workspace:Raycast(a, d, rp)
		if hit and radius > 0 and hit.Distance < 0.01 then
			hit = workspace:Raycast(a, d, rp)
		end
		if not hit then
			return nil
		end
		if isWall(hit.Instance) then
			return hit.Distance
		end
		table.insert(skip, hit.Instance)
	end
	return nil
end

local function wallInRadius(op: OverlapParams, pos: Vector3, radius: number): boolean
	for _, part in workspace:GetPartBoundsInRadius(pos, radius, op) do
		if isWall(part) then
			return true
		end
	end
	return false
end

-- Where the camera looks: the boss centre's foot on the view line.
local function lookAtOf(cf: CFrame, boss: Model): Vector3
	local c = boss:GetBoundingBox().Position
	return cf.Position + cf.LookVector * math.max((c - cf.Position):Dot(cf.LookVector), 1)
end

-- Is the camera position `pos` clear: nothing between the look-at point (and the player's head) and it, and no wall within `clear`.
function Fight.camPosClear(pos: Vector3, lookAt: Vector3, headPos: Vector3?, boss: Model?, clear: number): (boolean, number?)
	local C = Config.Fight.CAMERA
	local rp, op = wallParams(boss)
	local h1 = firstWall(rp, lookAt, pos, C.RAY_RADIUS)
	local h2 = if headPos then firstWall(rp, headPos, pos, 0) else nil
	local near = wallInRadius(op, pos, clear)
	local ok = h1 == nil and h2 == nil and not near
	return ok, h1
end

-- Pulls a camera CFrame in along its view line until it is clear (see the block's header); returns the CFrame and whether it moved.
function Fight.pullIn(cf: CFrame, boss: Model, playerPos: Vector3): (CFrame, boolean)
	local C = Config.Fight.CAMERA
	local lookAt = lookAtOf(cf, boss)
	local head = playerPos + Vector3.new(0, C.HEAD_UP, 0)
	local dist = (cf.Position - lookAt).Magnitude
	if Fight.camPosClear(cf.Position, lookAt, head, boss, C.WALL_CLEAR) then
		return cf, false
	end
	local h = boss:GetAttribute("H")
	local height = if typeof(h) == "number" then h else boss:GetExtentsSize().Y
	local floorD = math.min(math.max(dist * C.PULL_MIN_FRAC, height * C.PULL_MIN_H), dist)
	local t = C.PULL_STEP
	while dist - t >= floorD do
		local pos = cf.Position + cf.LookVector * t
		if Fight.camPosClear(pos, lookAt, head, boss, C.WALL_CLEAR) then
			return cf.Rotation + pos, true
		end
		t += C.PULL_STEP
	end
	-- nothing fully clear down to the floor: keep going in, with the smaller clearance, so the camera is never inside a part
	while dist - t >= C.PULL_FLOOR do
		local pos = cf.Position + cf.LookVector * t
		if Fight.camPosClear(pos, lookAt, nil, boss, C.WALL_HARD_CLEAR) then -- the head ray is dropped here: a player boxed in by a wall cannot also be seen
			return cf.Rotation + pos, true
		end
		t += C.PULL_STEP
	end
	local pos = lookAt - cf.LookVector * C.PULL_FLOOR
	return cf.Rotation + pos, true
end

-- Decided once at the fight's start: false = the usual side, true = mirrored across the player-boss line. The usual side wins when
-- clear; else the mirror when clear; else the side with the longer clear run from the look-at point (pullIn then shortens it).
function Fight.pickSide(boss: Model, playerPos: Vector3, cam: Camera): boolean
	local C = Config.Fight.CAMERA
	if not C.WALLS then
		return false
	end
	local head = playerPos + Vector3.new(0, C.HEAD_UP, 0)
	local runs = {}
	for i, mirror in { false, true } do
		local cf = Fight.frameBossRaw(boss, playerPos, cam, mirror)
		local lookAt = lookAtOf(cf, boss)
		local ok, hit = Fight.camPosClear(cf.Position, lookAt, head, boss, C.WALL_CLEAR)
		runs[i] = { ok = ok, run = if ok then math.huge else (hit or (cf.Position - lookAt).Magnitude) }
	end
	local mirror = false
	if not runs[1].ok then
		mirror = runs[2].ok or runs[2].run > runs[1].run
	end
	Fight.lastPick = { mirror = mirror, normalClear = runs[1].ok, mirrorClear = runs[2].ok }
	logEvent("camSide", Fight.lastPick)
	return mirror
end

-- M2-07: the fight spot can leave the avatar closer than usual (a wall behind the boss, the patrol near the pad's edge), and
-- then the usual side angle puts it over the boss. Start at SIDE_DEG and turn further round (SIDE_STEP at a time, to SIDE_MAX)
-- until the avatar (a box about the player's root) covers no more than AVOID_OVERLAP of the boss's screen box; else the
-- least covering side wins. Pure like frameAt.
-- REL75-CAM-1: opts { mirror: boolean?, walls: boolean? }. With no opts a running fight's decided side (fightCam) is used and the
-- wall pull-in is on; with no fight and no opts the result is the old pure framing (the checks' fake cameras rely on that).
function Fight.frameBoss(boss: Model, playerPos: Vector3, cam: Camera, opts: any?): CFrame
	local cf = Fight.frameBossRaw(boss, playerPos, cam, if opts and opts.mirror ~= nil then opts.mirror else (fightCam ~= nil and fightCam.mirror))
	local walls = if opts and opts.walls ~= nil then opts.walls else fightCam ~= nil
	if walls and Config.Fight.CAMERA.WALLS then
		return (Fight.pullIn(cf, boss, playerPos))
	end
	return cf
end

function Fight.frameBossRaw(boss: Model, playerPos: Vector3, cam: Camera, mirror: boolean?): CFrame
	local C = Config.Fight.CAMERA
	local first = frameAt(boss, playerPos, cam, C.SIDE_DEG, mirror)
	if not C.AVOID_OVERLAP then
		return first
	end
	local bbCf, bbSize = boss:GetBoundingBox()
	local tanV, tanH = viewTans(cam)
	local function rect(cf: CFrame, centre: CFrame, size: Vector3): (number, number, number, number)
		local minU, minV, maxU, maxV = math.huge, math.huge, -math.huge, -math.huge
		for _, sx in { -0.5, 0.5 } do
			for _, sy in { -0.5, 0.5 } do
				for _, sz in { -0.5, 0.5 } do
					local l = cf:PointToObjectSpace((centre * CFrame.new(size.X * sx, size.Y * sy, size.Z * sz)).Position)
					local depth = math.max(-l.Z, 0.1)
					local u = 0.5 + l.X / (depth * tanH) / 2
					local v = 0.5 - l.Y / (depth * tanV) / 2
					minU, maxU, minV, maxV = math.min(minU, u), math.max(maxU, u), math.min(minV, v), math.max(maxV, v)
				end
			end
		end
		return minU, minV, maxU, maxV
	end
	local avatarBox = CFrame.new(playerPos.X, playerPos.Y - 0.25, playerPos.Z)
	local function overlap(cf: CFrame): number
		local bu0, bv0, bu1, bv1 = rect(cf, bbCf, bbSize)
		local au0, av0, au1, av1 = rect(cf, avatarBox, Vector3.new(2.4, 5.5, 2.4))
		local w = math.min(bu1, au1) - math.max(bu0, au0)
		local h = math.min(bv1, av1) - math.max(bv0, av0)
		return if w > 0 and h > 0 then w * h / math.max((bu1 - bu0) * (bv1 - bv0), 1e-6) else 0
	end
	local best, bestOv = first, overlap(first)
	local side = C.SIDE_DEG
	while bestOv > C.AVOID_OVERLAP and side + C.SIDE_STEP <= C.SIDE_MAX do
		side += C.SIDE_STEP
		local cf = frameAt(boss, playerPos, cam, side, mirror)
		local ov = overlap(cf)
		if ov < bestOv then
			best, bestOv = cf, ov
		end
	end
	return best
end

local function release()
	local s = saved
	saved = nil
	fightCam = nil
	pcall(RunService.UnbindFromRenderStep, RunService, "HFB_FightSettle")
	if not s then
		return
	end
	local hum: Humanoid? = s.hum
	if hum and hum.Parent then
		hum.AutoRotate = s.autoRotate
	end
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = if s.camType == Enum.CameraType.Scriptable then Enum.CameraType.Custom else s.camType
		local h = humanoid()
		if h then
			cam.CameraSubject = h
		end
	end
end

local function tierWord(creatureId: string): string?
	local tier = tonumber(string.match(creatureId, "_t(%d+)$") or "")
	if tier == 0 then
		return Skin.get("Names.rarity.starter") -- M5 G2 (M5-B-2 patch 3)
	end
	return tier and Skin.get("Names.tiers." .. tier)
end

local function playIdle(boss: Model?)
	if boss then
		call(moves, "startPadIdle", boss)
	end
end

local function endFight(how: string)
	local f = current
	if not f then
		return
	end
	current = nil
	if f.boss then -- M3-FC-1: the boss leaves the fight budget and its enrage ends (BossFx, BossMoves)
		call(fx, "setFighting", f.boss, false)
		call(moves, "setEnraged", f.boss, false)
	end
	Hold.setFight(nil)
	release()
	Fight.clearAttack("ended", f.fightId)
	call(views.FightOverlay, "hide")
	logEvent("end", { how = how, fightId = f.fightId })
end

local function onState(p: any)
	if typeof(p) ~= "table" or typeof(p.state) ~= "string" then
		return
	end
	logEvent("state", { state = p.state, fightId = p.fightId, reason = p.reason, band = p.band })
	if p.state == "refused" then
		-- NET-RATE-1: any refusal other than 'ring' waits REFUSED_HOLD_S (taps after a fight ends).
		-- NET-RATE-2: a 'ring' refusal holds just under RING_RETRY_S (~0.22 s) instead of reopening the gate for every tap (mashing
		-- HUSS while walking into a ring on lag sent one Fight.Start per tap); the one auto-retry below still runs at RING_RETRY_S.
		pendingUntil = os.clock()
			+ (if p.reason == "ring" then (Config.Fight.RING_RETRY_S or 0.25) * 0.9 else (Config.Fight.REFUSED_HOLD_S or 0))
		-- Walking in, the press can beat the character's position to the server (M1-26b): ask once more.
		if p.reason == "ring" and not retried then
			retried = true
			task.delay(Config.Fight.RING_RETRY_S, function()
				if Fight.inStartRing() ~= nil and Fight.inStartRing() == (p.roamerId or p.padId or lastRequested) then
					Fight.requestStart(true)
				end
			end)
		end
		return
	end
	if p.state == "started" then
		pendingUntil = 0
		if current then
			endFight("replaced")
		end
		local boss = BossVisuals.roamBoss(p.padId) or bossOf(padById(p.padId)) -- the roamer id rides in padId (M3-F5-1)
		current = {
			fightId = p.fightId,
			padId = p.padId,
			creatureId = p.creatureId,
			boss = boss,
			maxHealth = p.maxHealth,
			lastHeartPlaying = false,
			hearts = p.hearts,
			attackMode = if p.attackMode == "dodge" or p.attackMode == "counter" then p.attackMode else nil, -- nil: an old server, no attacks
			windupS = p.windupS,
			-- W5-FIX-A (M5-GD-11): the fight clock from Fight.State (server time; nil = no clock, the tutorial fight)
			endsAt = if typeof(p.endsAt) == "number" and p.endsAt == p.endsAt then p.endsAt else nil,
			timeLimitS = if typeof(p.timeLimitS) == "number" then p.timeLimitS else nil,
			clockHint = p.clockHint == true,
			warned = false,
			urgentAt = nil :: number?, -- the last secondsLeft timeUrgent fired for
		}
		FightEvents.setClock(if current.endsAt then { fightId = p.fightId, endsAt = current.endsAt, limitS = current.timeLimitS, clockHint = current.clockHint } else nil)
		attack = nil
		Hold.setFight({ fightId = p.fightId, zoneMult = p.zoneMult, band = p.band, attackMode = current.attackMode })
		local info = table.clone(p)
		info.bossName = Skin.get("Names.creatures." .. tostring(p.creatureId))
		info.tierWord = tierWord(tostring(p.creatureId))
		call(views.FightOverlay, "show", info)
		call(views.FightOverlay, "setHealth", p.health, p.maxHealth)
		call(views.FightOverlay, "setHearts", p.hearts)
		call(views.FightOverlay, "setBand", p.band)
		hold(boss, p.spot)
		if boss then
			call(moves, "loop", boss, "guard")
			call(fx, "setFighting", boss, true)
		end
		if earlyAttack and earlyAttack.fightId == p.fightId then -- Fight.Attack beat the state to us (separate remotes)
			local e = earlyAttack
			earlyAttack = nil
			Fight._onAttack(e)
		end
		return
	end
	if not current or p.fightId ~= current.fightId then
		return
	end
	local boss = current.boss
	if p.state == "win" then
		-- ONE defeat per win (M2-07; it was played twice in the same frame, m1-sync-test.md finding 1). The carry
		-- controller plays it, with the hop onto the head, when the server's carrying state arrives (the same frame or
		-- the next); if nothing has started one by then (no hop target), it plays here.
		if boss then
			task.delay(0.3, function()
				if boss.Parent and not (moves and type(moves.isPlaying) == "function" and moves.isPlaying(boss, "defeat")) then
					call(moves, "play", boss, "defeat", {})
				end
			end)
		end
		endFight("win")
	elseif p.state == "loss" then
		if p.reason == "time" then -- W5-FIX-A: lost on the clock ("Time's up!": the gui's line, the audio's sting)
			FightEvents.emit("timeUp", { fightId = current.fightId, endsAt = current.endsAt, limitS = current.timeLimitS, timeLeft = 0, secondsLeft = 0, clockHint = current.clockHint })
		end
		local id = BurstClock.running()
		if id then
			BurstClock.cancel(id, "knockdown")
		end
		if boss and not current.lastHeartPlaying then
			call(moves, "play", boss, "gloat", { onDone = function()
				playIdle(boss)
			end })
		end
		endFight("loss")
	elseif p.state == "run" then
		local id = BurstClock.running()
		if id then
			BurstClock.cancel(id, "run")
		end
		playIdle(boss)
		endFight("run")
	end
end

local function onBeat(p: any)
	local f = current
	if typeof(p) ~= "table" or not f or p.fightId ~= f.fightId then
		return
	end
	logEvent("beat", { n = p.n, damage = p.damage, health = p.health, won = p.won })
	call(views.FightOverlay, "setHealth", p.health, f.maxHealth)
	if f.boss and typeof(p.health) == "number" and typeof(f.maxHealth) == "number" and f.maxHealth > 0 then
		-- M3-FC-1: enrage at Config.BossFx.ENRAGE_AT for the tiers that have attack effects (BossFx decides its own)
		call(fx, "setHealth", f.boss, p.health, f.maxHealth)
		local tier = tonumber(string.match(tostring(f.creatureId), "_t(%d)$") or "") or 0
		local B = (Config :: any).BossFx
		if B and p.health > 0 and p.health / f.maxHealth <= B.ENRAGE_AT and tier >= B.ATTACK_MIN_TIER then
			call(moves, "setEnraged", f.boss, true)
		end
	end
	if p.won == true and typeof(p.n) == "number" then
		local id = BurstClock.running()
		if id then
			BurstClock.cutContact(id, p.n + 1)
		end
	end
end

local function onHeart(p: any)
	local f = current
	if typeof(p) ~= "table" or not f or p.fightId ~= f.fightId then
		return
	end
	logEvent("heart", { hearts = p.hearts, last = p.last, why = p.why })
	call(views.FightOverlay, "setHearts", p.hearts)
	if typeof(p.hearts) == "number" then
		f.hearts = p.hearts
	end
	local boss = f.boss
	if p.why == "hit" and attack and attack.state ~= "hit" then
		-- the server's word beat Fight.Attack 'hit' (and our own prediction): the strike lands now
		Fight._strike(attack, false, p)
	end
	if not boss then
		return
	end
	if p.why == "hit" and not p.last then
		return -- the strike's own move was played when the hit was raised (Fight._strike)
	end
	if p.last then
		f.lastHeartPlaying = true
		-- lastHeart includes the 0.35 s gloat (M1-09e), so the loss path is lastHeart then idle.
		call(moves, "play", boss, "lastHeart", { onDone = function()
			playIdle(boss)
		end })
	else
		call(moves, "play", boss, "attack", { onDone = function()
			if current == f then
				call(moves, "loop", boss, "guard")
			end
		end })
	end
end

-- Hit reactions hang off the client's beats (sound-direction.md: everything that belongs to a landing).
local function onClientBeat(ev: any)
	local f = current
	if ev.context ~= "fight" or not f or not f.boss or ev.noContact then
		return
	end
	local perfect = ev.grade == "three"
	local name = if ev.n == 3 then "hitBig" elseif perfect then "hitPerfect" else "hitGood"
	local boss = f.boss
	call(moves, "play", boss, name, { perfect = perfect, onDone = function()
		if current == f then
			call(moves, "loop", boss, "guard")
		end
	end })
end

-- ---------------------------------------------------------------------------------------------- M5: the boss fights back
-- (m5-design.md section 1; the server decides every result, this shows it on time. Config.Fight.ATTACK is read with defaults
-- because the F-1 server may land after this file.)
local ATTACK_STATES = { windup = true, countered = true, hit = true, moved = true }

local function atk(): any
	return (Config.Fight :: any).ATTACK or {}
end

local function attackInfo(a: any): any
	local f = current
	local boss = f and f.boss
	local bodyType = boss and boss:GetAttribute("BodyType")
	return {
		fightId = a.fightId, seq = a.seq, windupAt = a.windupAt, strikeAt = a.strikeAt, mode = a.mode,
		boss = boss, creatureId = f and f.creatureId, bodyType = if typeof(bodyType) == "number" then bodyType else nil,
	}
end

-- Clears the telegraph: 'moved' (this attack was carried to the next slot) or 'ended' (the fight is over).
function Fight.clearAttack(how: string, fightId: number?)
	local a = attack
	attack = nil
	earlyAttack = nil
	if how == "ended" then
		FightEvents.emit("ended", { fightId = fightId or (a and a.fightId), seq = a and a.seq, windupAt = a and a.windupAt, strikeAt = a and a.strikeAt })
	elseif a then
		FightEvents.emit("moved", attackInfo(a))
	end
end

local function startWindup(a: any)
	if a.state == "pending" then
		a.state = "windup"
		logEvent("windup", { seq = a.seq, late = workspace:GetServerTimeNow() - a.windupAt })
		FightEvents.emit("windup", attackInfo(a))
	end
end

-- The release countered (predicted from the release's server-time stamp, or confirmed by the server). Once per attack.
local function counter(a: any, predicted: boolean, damage: number?)
	if not current or a.state == "countered" then
		return
	end
	startWindup(a)
	local corrected = a.state == "hit"
	a.state = "countered"
	local info = attackInfo(a)
	info.damage = damage
	info.predicted = predicted
	info.corrected = corrected
	logEvent("countered", { seq = a.seq, predicted = predicted })
	FightEvents.emit("countered", info)
end

-- The strike lands: a heart (the server's Fight.Heart says so, and comes after), the hold is cancelled, the boss plays the
-- strike. Predicted at strikeAt + LATE_GRACE_S when this player released nothing (their own releases are all they could
-- have countered with); the server's Fight.Attack 'hit' or Fight.Heart 'hit' then finds it done.
function Fight._strike(a: any, predicted: boolean, p: any?)
	local f = current
	if not f or a.state == "hit" then
		return
	end
	startWindup(a)
	local corrected = a.state == "countered"
	a.state = "hit"
	local holdCancelled = Hold.holding()
	if holdCancelled then
		Hold.cancel("hit")
	end
	Hold.hitBusy(atk().HIT_BUSY_S or 0.45)
	local hearts = f.hearts
	if p and typeof(p.hearts) == "number" then
		hearts = p.hearts
	elseif predicted and typeof(hearts) == "number" then
		hearts = math.max(hearts - 1, 0)
	end
	local info = attackInfo(a)
	info.hearts = hearts
	info.last = (p and p.last == true) or (typeof(hearts) == "number" and hearts <= 0)
	info.holdCancelled = holdCancelled
	info.predicted = predicted
	info.corrected = corrected
	if f.boss and not info.last then -- the last heart plays lastHeart (with its gloat) from Fight.Heart
		call(moves, "play", f.boss, "attack", { onDone = function()
			if current == f then
				call(moves, "loop", f.boss, "guard")
			end
		end })
	end
	logEvent("hit", { seq = a.seq, predicted = predicted, holdCancelled = holdCancelled })
	FightEvents.emit("hit", info)
end

function Fight._onAttack(p: any)
	if typeof(p) ~= "table" or typeof(p.fightId) ~= "number" or typeof(p.seq) ~= "number" or not ATTACK_STATES[p.state] then
		return
	end
	local f = current
	if not f then
		earlyAttack = p
		return
	end
	if p.fightId ~= f.fightId then
		return
	end
	local a = attack
	if a and p.seq < a.seq then
		return -- an older attack's message
	end
	local now = workspace:GetServerTimeNow()
	local windupAt = if typeof(p.windupAt) == "number" then p.windupAt else (a and a.windupAt) or now
	local strikeAt = if typeof(p.strikeAt) == "number" and p.strikeAt > windupAt then p.strikeAt else windupAt + (f.windupS or 1.0)
	local mode = if p.mode == "dodge" or p.mode == "counter" then p.mode else (f.attackMode or "counter")
	if not a or p.seq > a.seq then
		if a and a.state == "windup" then
			FightEvents.emit("moved", attackInfo(a)) -- an unresolved telegraph is replaced: clear it
		end
		a = { fightId = p.fightId, seq = p.seq, windupAt = windupAt, strikeAt = strikeAt, mode = mode, state = "pending", localReleased = false }
		attack = a
	elseif p.state == "windup" then
		a.windupAt, a.strikeAt, a.mode = windupAt, strikeAt, mode -- resent with a change
	end
	logEvent("attack", { seq = p.seq, state = p.state, ahead = windupAt - now })
	if p.state == "windup" then
		-- nothing to raise yet: the step raises 'windup' at windupAt on the server clock
	elseif p.state == "countered" then
		counter(a, false, p.damage)
	elseif p.state == "hit" then
		Fight._strike(a, false, nil)
	elseif p.state == "moved" then
		if a.state == "pending" or a.state == "windup" then
			a.state = "moved"
			attack = nil
			FightEvents.emit("moved", attackInfo(a))
		end
	end
end

-- The release edge: a release stamped inside [windupAt - EARLY_GRACE_S, strikeAt + LATE_GRACE_S] counters (mode counter);
-- the server's Punch.Result counter flag confirms. Any release at or before the end of the window stops the hit prediction
-- (the server's word decides that attack).
local function onHoldEvent(kind: string, data: any)
	local a = attack
	if not current or not a or typeof(data) ~= "table" then
		return
	end
	local A = atk()
	if kind == "released" then
		if data.context ~= "fight" or typeof(data.meta) ~= "table" or typeof(data.meta.at) ~= "number" then
			return
		end
		if a.state ~= "pending" and a.state ~= "windup" then
			return
		end
		local at = data.meta.at
		local lo, hi = a.windupAt - (A.EARLY_GRACE_S or 0.05), a.strikeAt + (A.LATE_GRACE_S or 0.10)
		if at <= hi then
			a.localReleased = true
		end
		if at >= lo and at <= hi then
			a.releaseSeq = data.seq
			if a.mode == "counter" then
				counter(a, true, nil)
			end
		end
	elseif kind == "counter" and a.releaseSeq ~= nil and a.releaseSeq == data.seq then
		counter(a, false, data.damage)
	end
end

local function stepAttack()
	local f, a = current, attack
	if not f or not a then
		return
	end
	local now = workspace:GetServerTimeNow()
	local A = atk()
	if a.state == "pending" and now >= a.windupAt then
		startWindup(a)
	end
	if a.state == "windup" and not a.localReleased then
		if a.mode == "dodge" then
			if now >= a.strikeAt and Hold.holding() then
				Fight._strike(a, true, nil)
			end
		elseif now >= a.strikeAt + (A.LATE_GRACE_S or 0.10) then
			Fight._strike(a, true, nil)
		end
	end
	if now > a.strikeAt + (A.RESOLVE_S or 0.30) + 2 then -- the server's answer never came: let the telegraph go
		if a.state == "windup" or a.state == "pending" then
			Fight.clearAttack("moved")
		else
			attack = nil
		end
	end
end

-- W5-FIX-A (M5-GD-11): the fight clock's client events, on the server clock (display only: the server decides the time loss).
local function stepClock()
	local f = current
	if not f or not f.endsAt then
		return
	end
	local T = Config.Fight.TIME
	local left = f.endsAt - workspace:GetServerTimeNow()
	if left <= 0 then
		return -- the server's loss 'time' (Fight.State) ends it: timeUp
	end
	local info = { fightId = f.fightId, endsAt = f.endsAt, limitS = f.timeLimitS, timeLeft = left, secondsLeft = math.ceil(left - 1e-6), clockHint = f.clockHint }
	if not f.warned and left <= T.WARN_S then
		f.warned = true
		FightEvents.emit("timeWarn", info)
	end
	if left <= T.URGENT_S and f.urgentAt ~= info.secondsLeft then
		f.urgentAt = info.secondsLeft
		FightEvents.emit("timeUrgent", info)
	end
end

-- Keep-in-view net (M5-F-2, ultrawide): the camera holds still after the start, so a wind-up shake, a lunge or a turn that
-- takes a box corner off the real viewport starts a short re-frame (the settle's own follow).
local keepAt = 0
local lastCamHooks = ""
local function stepCamera()
	local f = current
	if not f or not f.boss or not saved then
		lastCamHooks = ""
		return
	end
	local C = Config.Fight.CAMERA
	local now = os.clock()
	-- FIGHT-CAM-TWEAK: a changed HFB_FightCamDist / HFB_FightCamAz re-frames at once (Studio only; the hooks are nil elsewhere)
	local hooks = tostring(TestHooks.get("FightCamDist")) .. "|" .. tostring(TestHooks.get("FightCamAz"))
	if lastCamHooks == "" then
		lastCamHooks = hooks
	elseif hooks ~= lastCamHooks then
		lastCamHooks = hooks
		Fight.followCamera(f.boss, 1.2)
	end
	if now < keepAt or not C.KEEP_PERIOD_S then
		return
	end
	keepAt = now + C.KEEP_PERIOD_S
	local cam = workspace.CurrentCamera
	if not cam or cam.CameraType ~= Enum.CameraType.Scriptable or not f.boss.Parent then
		return
	end
	local vp = cam.ViewportSize
	local m = C.KEEP_MARGIN or 0.01
	local bbCf, bbSize = f.boss:GetBoundingBox()
	for _, sx in { -0.5, 0.5 } do
		for _, sy in { -0.5, 0.5 } do
			for _, sz in { -0.5, 0.5 } do
				local v, onScreen = cam:WorldToViewportPoint((bbCf * CFrame.new(bbSize.X * sx, bbSize.Y * sy, bbSize.Z * sz)).Position)
				if not onScreen or v.X < -m * vp.X or v.X > (1 + m) * vp.X or v.Y < -m * vp.Y or v.Y > (1 + m) * vp.Y then
					logEvent("keepInView", { x = v.X / vp.X, y = v.Y / vp.Y })
					Fight.followCamera(f.boss, C.KEEP_FOLLOW_S or 0.8)
					return
				end
			end
		end
	end
end

-- The Huss button reads FIGHT while a roaming boss is in range (its own label through HussButton.parts(); the word is the skin's).
local fightWordOn = false
local function setButtonWord(on: boolean)
	if on == fightWordOn then
		return
	end
	local hb = views.HussButton
	local parts = hb and type(hb.parts) == "function" and hb.parts() or nil
	local label = parts and parts.label
	if not (label and label:IsA("TextLabel")) then
		return
	end
	fightWordOn = on
	label.Text = Skin.get(if on then "Names.hudWords.fight" else "Names.hudWords.huss") or label.Text
end

local function updatePrompt()
	local inRing = Fight.inStartRing() ~= nil
	setButtonWord(inRing)
	if inRing and not promptShown then
		promptShown = true
		Fight.lastGlyph = Input.kind()
		call(views.Prompts, "show", "start", Fight.lastGlyph)
	elseif not inRing and promptShown then
		promptShown = false
		call(views.Prompts, "hide", "start")
	end
end

local started = false
function Fight.init(v: any, deps: any?)
	if started then
		return
	end
	started = true
	views = v or {}
	moves = deps and deps.BossMoves or nil
	fx = deps and deps.BossFx or nil
	Net.get("Fight", "State").OnClientEvent:Connect(onState)
	Net.get("Fight", "Beat").OnClientEvent:Connect(onBeat)
	Net.get("Fight", "Heart").OnClientEvent:Connect(onHeart)
	local attackRemote = Net.get("Fight", "Attack")
	if attackRemote then -- (guarded: the remote is the contract's; an older Net has none)
		attackRemote.OnClientEvent:Connect(Fight._onAttack)
	end
	Hold.onEvent(onHoldEvent)
	BurstClock.onBeat(onClientBeat)
	Input.onRun(function()
		Fight.run()
	end)
	call(views.FightOverlay, "onRun", function()
		Input.fire("run", "touch")
	end)
	call(views.Prompts, "onPress", "start", function()
		Fight.requestStart()
	end)
	Input.onKindChanged(function(kind)
		if promptShown then
			Fight.lastGlyph = kind
			call(views.Prompts, "show", "start", kind)
		end
	end)
	-- M6 PERF-F (TEAM CALL M6-PERFF-1): the pads are retired (M3, Systems/Zones) and BossVisuals.hidePads keeps every pad and its Boss_*
	-- templates out of sight on this client, so idling them only cost: every client built all 38 creatures' moves at join (worst frame
	-- 139-150 ms in Studio) and BossMoves kept them in its per-frame set. The pad idle runs only while Fight.PAD_IDLE is true (a check
	-- that shows a pad sets it, then calls Fight._idleAll); the path itself is unchanged.
	local function idleAll()
		if not Fight.PAD_IDLE then
			return
		end
		for _, pad in ipairs(pads()) do
			playIdle(bossOf(pad))
		end
	end
	Fight._idleAll = idleAll
	task.defer(idleAll)
	CollectionService:GetInstanceAddedSignal("HFB_BossPad"):Connect(function(pad)
		if Fight.PAD_IDLE then
			task.defer(playIdle, bossOf(pad))
		end
	end)
	-- M2-34 streaming: the pad's boss can arrive after the pad (or stream back in): idle it when it shows up
	CollectionService:GetInstanceAddedSignal("HFB_Boss"):Connect(function(boss)
		if Fight.PAD_IDLE and boss:IsA("Model") and not boss:GetAttribute("PadBoss") then
			for _, pad in ipairs(pads()) do
				if boss:IsDescendantOf(pad) then
					task.defer(playIdle, boss)
					return
				end
			end
		end
	end)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		if current then
			endFight("respawn") -- release() puts the camera back on the new humanoid
		end
	end)
	RunService.Heartbeat:Connect(function()
		updatePrompt()
		if not Fight.manualStep then -- (a check drives the step itself at 15 fps)
			stepAttack()
		end
		stepClock()
		stepCamera()
	end)
end

-- For checks: feed server events without a server (edit-mode test).
Fight._onState, Fight._onBeat, Fight._onHeart = onState, onBeat, onHeart
Fight.manualStep = false
Fight._step = stepAttack

return Fight
