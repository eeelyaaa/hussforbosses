--!nonstrict
-- Controllers/Arrow: the world guide arrow (brief "The first session"; M5 G1: the voxel arrow and its beacon column). Built by M2-21.
-- M5-T-2 (G15): the arrow is AIMED. Controllers/Tutorial aims it at each world step's target (Arrow.aim); M5-EV-1 aims it at an event's zone gate
-- (owner "event"). One guide at a time: the highest-ranked aim wins (Config.Funnel.ARROW.RANK), and the old flag-driven first-session funnel
-- described below is OFF (Config.Funnel.ARROW.LEGACY = false); its step names (bag, boss, home, cash, upgrade) are kept as the aim's `name`.
--   Arrow.aim{ owner, name?, pos = Vector3 | () -> Vector3?, lift? (studs, number or a LIFT key), column? (default true) }   set / replace that owner's aim
--   Arrow.clear(owner)    Arrow.pulse()    the no-progress flash          Arrow.aimed() -> owner?, name?
-- (the legacy description, kept for LEGACY = true:)
-- A bouncing arrow in the world (a real part, sized in studs: it shrinks with distance, never a pixel-sized BillboardGui). Display only.
-- The step comes from the saved funnel flags (Profile.Changed.flags, kept by Systems/Funnel) and the carry state:
--   bag      no boss Power yet (not ReachedFirstBossPower)           -> over the own bag pad
--   boss     Power reached, no boss placed, not carrying              -> over the zone 1 anchor roamer (z1_anchor, the zone's
--            Common, always there): where its leg has it now, drawn or not (W3 integration: the pads are retired)
--   home     carrying the first boss, none placed yet                 -> over the own spot 1
--   cash     first boss placed, no cash collected                     -> over the own cash pad 1
--   upgrade  cash collected, first upgrade not done                   -> over the own spot 1 (the boss on it)
--   (none)   FirstBossUpgraded: the arrow is destroyed (a wiped profile brings it back: a fresh first session)
-- Targets are found by CollectionService tags every POLL_S (streamed-out parts are simply not there: the last position seen is kept,
-- the world does not move). Nothing is looked up once and held.
--   Arrow.start(ctx) (AUTO_START)   Arrow.step() -> string?   Arrow.snapshot()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local InsertService = game:GetService("InsertService")

local Arrow = { AUTO_START = true }

local cashNow = nil -- the wallet from Profile.Changed (nil until seen)
local flags = nil -- nil until the first Profile.Changed that carries flags (a returning player must not see a flash)
local carryCtl = nil
local model = nil
local modelVoxel = false -- the built model is the voxel mesh (a rebuild when the mesh turns up after an old-arrow build)
local voxelPart = nil -- the voxel arrow MeshPart template (M5 G1), nil until its ids exist and the mesh has loaded
local voxelState = "idle" -- idle | loading | ready | failed
local column = nil -- the beacon column part (a child of model while its step wants it)
local conn = nil
local done = false -- legacy funnel finished (FirstBossUpgraded)
local stepName = nil
local targetPos = nil
local aims = {} -- owner -> { owner, name, pos, lift, column, last }
local aimLift, aimColumn = nil, nil -- of the aim driving the arrow now (nil when the legacy funnel or nothing does)
local pulseUntil, pulseBlinks = 0, 0
local KitM = nil -- Ui/Kit, only for Kit.reduced (the arrow stands still in reduced motion); nil when it cannot load
local lastPos = {} -- step -> last position seen (static world)
local pollAcc = math.huge
local t0 = os.clock()

local function ownPart(tag: string, spotIndex: number?)
	local me = Players.LocalPlayer.UserId
	for _, part in ipairs(CollectionService:GetTagged(tag)) do -- stream-ok: re-read every POLL_S, never cached
		local plot = part.Parent
		if plot and plot:GetAttribute("OwnerUserId") == me and (spotIndex == nil or part:GetAttribute("SpotIndex") == spotIndex) then
			return part
		end
	end
	return nil
end

-- The zone 1 anchor roamer's position (BossVisuals keeps every roamer's leg; the model only within its draw distance).
-- Lazy require: BossVisuals is started by Carry; the arrow only reads it.
local ANCHOR = "z1_anchor"
local function bossTarget(): Vector3?
	local ok, BV = pcall(require, script.Parent.BossVisuals)
	if not ok or type(BV) ~= "table" or type(BV.roamState) ~= "function" then
		return nil
	end
	-- M5 (TEAM CALL M5-Z3-2): zone 1 has two anchors on the new layout; the first fight is the bag boss (Config.Tutorial's Power
	-- goal), so the list is tried in order and a roamer this player already beat, or one that is not there (the M4 layout), is skipped.
	local ids = Config.Funnel.ARROW.BOSS_ROAMERS or { ANCHOR }
	for _, id in ipairs(ids) do
		local st = BV.roamState(id)
		if st and not st.beaten and not st.taken then -- REL-BOSS-1: not one another player is fighting
			return st.wanted -- the ground point under it from its leg (drawn or not); Config.Funnel.ARROW.LIFT.boss lifts the tip
		end
	end
	return nil
end

local function topOf(inst: Instance?): Vector3?
	if not inst then
		return nil
	end
	if inst:IsA("BasePart") then
		return inst.Position + Vector3.new(0, inst.Size.Y / 2, 0)
	elseif inst:IsA("Model") then
		return inst:GetPivot().Position
	end
	return nil
end

local function carrying(): boolean
	if carryCtl and type(carryCtl.state) == "function" then
		local name = carryCtl.state()
		return name == "carrying"
	end
	return false
end

-- The step for the flags now (pure; the check reads it through snapshot).
-- Fix 2 (M4-Q1): the first boss upgrade's price; the arrow waits on the cash pad until the wallet holds it.
local function firstUpgradeCost(): number
	local base = Config.Zones.INCOME[Config.Funnel.ARROW.FIRST_BOSS]
	return if typeof(base) == "number" then (Config.Upgrades.COST(base, 1) or 0) else 0
end

function Arrow.stepFor(f, isCarrying: boolean, cash: number?): string?
	if f == nil or f.FirstBossUpgraded then
		return nil
	end
	if not f.FirstBossPlaced then
		if isCarrying then
			return "home"
		end
		return if f.ReachedFirstBossPower then "boss" else "bag"
	end
	if not f.FirstCashCollected then
		return "cash"
	end
	-- collected once but not enough cash for the upgrade yet: back to the pad to collect more (cash nil = unknown: do not wait)
	if cash ~= nil and cash < firstUpgradeCost() then
		return "cash"
	end
	return "upgrade"
end

local function targetFor(step: string): Vector3?
	local inst
	if step == "bag" then
		inst = ownPart("HFB_BagPad")
	elseif step == "boss" then
		local pos = bossTarget()
		if pos then
			lastPos[step] = pos
			return pos
		end
	elseif step == "home" or step == "upgrade" then
		inst = ownPart("HFB_Spot", 1)
	elseif step == "cash" then
		inst = ownPart("HFB_CashPad", 1)
	end
	local top = topOf(inst)
	if top then
		lastPos[step] = top
		return top
	end
	return lastPos[step]
end

-- The voxel guide arrow (M5 G1, requirements/m5-world-fill.md 7.1): one MeshPart from the skin's ids, made once through
-- InsertService (no template in the place to set up). Until both ids exist, or if the mesh cannot be made, the old cube-and-shaft arrow
-- is drawn. Models.arrow = { meshId, textureId } in the skin (0 = not imported yet).
local function loadVoxel()
	if voxelState ~= "idle" then
		return
	end
	local okRow, row = pcall(function()
		return Skin.Models.arrow
	end)
	if not okRow or type(row) ~= "table" or type(row.meshId) ~= "number" or row.meshId <= 0 then
		return -- stays idle: looked at again when the poll comes round (a re-synced skin)
	end
	voxelState = "loading"
	task.spawn(function()
		local ok, part = pcall(function()
			return InsertService:CreateMeshPartAsync(Skin.assetUrl(row.meshId) :: string, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
		end)
		if not ok or typeof(part) ~= "Instance" then
			voxelState = "failed"
			return
		end
		if type(row.textureId) == "number" and row.textureId > 0 then
			part.TextureID = Skin.assetUrl(row.textureId) :: string
		end
		part.Name = "Voxel"
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Color = Skin.Tokens.colors.white -- the atlas carries the colours (the bosses' Color fix)
		part.Material = Enum.Material.SmoothPlastic
		part.Reflectance = 0
		voxelPart = part
		voxelState = "ready"
	end)
end

local function build()
	local A = Config.Funnel.ARROW
	if voxelPart then
		-- tip at the model's origin, the mesh's bounding box standing on it (the arrow points down; spin about Y through the tip)
		local m = Instance.new("Model")
		m.Name = "HFB_FirstArrow"
		local v = voxelPart:Clone()
		v.CFrame = CFrame.new(0, v.Size.Y / 2, 0)
		v.Parent = m
		m.WorldPivot = CFrame.new(0, 0, 0)
		local col = Instance.new("Part")
		col.Name = "Column"
		col.Size = Vector3.new(A.COLUMN.WIDTH, A.COLUMN.HEIGHT, A.COLUMN.WIDTH)
		col.Anchored, col.CanCollide, col.CanQuery, col.CanTouch, col.CastShadow = true, false, false, false, false
		col.Color = Skin.Tokens.colors.arrowYellow
		col.Material = Enum.Material.SmoothPlastic
		-- the column stands on the mesh's top, so the cue clears the walls by the same height as before (the M4-Q1 friction fix)
		col.CFrame = CFrame.new(0, v.Size.Y + A.COLUMN.HEIGHT / 2, 0)
		col.Parent = m
		column = col
		local hl = Instance.new("Highlight")
		hl.Name = "Outline"
		hl.FillTransparency = 1
		hl.OutlineColor = Skin.Tokens.colors.white
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Adornee = v
		hl.Parent = m
		modelVoxel = true
		return m
	end
	modelVoxel = false
	local color = Skin.Tokens.colors.arrowYellow
	local m = Instance.new("Model")
	m.Name = "HFB_FirstArrow"
	local function part(name: string, size: Vector3, cf: CFrame)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = cf
		p.Parent = m
		return p
	end
	-- the model's pivot is the tip: a cube on its corner for the head, a block shaft above it
	local half = A.HEAD * math.sqrt(3) / 2
	part("Head", Vector3.new(A.HEAD, A.HEAD, A.HEAD), CFrame.new(0, half, 0) * CFrame.Angles(0, 0, math.rad(45)) * CFrame.Angles(math.rad(35.264), 0, 0))
	part("Shaft", Vector3.new(A.SHAFT[1], A.SHAFT[2], A.SHAFT[3]), CFrame.new(0, half + half + A.SHAFT[2] / 2 - 0.6, 0))
	-- the beacon column (fix 1): from the shaft's top up; shown only on the steps in Config.Funnel.ARROW.COLUMN.STEPS
	local base = half + half + A.SHAFT[2] - 0.6
	column = part("Column", Vector3.new(A.COLUMN.WIDTH, A.COLUMN.HEIGHT, A.COLUMN.WIDTH), CFrame.new(0, base + A.COLUMN.HEIGHT / 2, 0))
	m.WorldPivot = CFrame.new(0, 0, 0)
	local hl = Instance.new("Highlight")
	hl.Name = "Outline"
	hl.FillTransparency = 1
	hl.OutlineColor = Skin.Tokens.colors.white
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Adornee = m
	hl.Parent = m
	return m
end

-- the legacy funnel is over (FirstBossUpgraded); the loop keeps running for aims
local function destroy()
	done = true
end

local function reducedMotion(): boolean
	if KitM == nil then
		local ok, k = pcall(function()
			return require(script.Parent.Parent.Ui.Kit)
		end)
		KitM = if ok then k else false
	end
	return KitM ~= false and type(KitM.reduced) == "function" and KitM.reduced() == true
end

-- M7 W2 (Ui/ZoneGoal, 'ZONE n READY'): the zone-ready guide sits between the event arrow (50) and the post-tutorial goal (10); Config.Funnel.ARROW.RANK
-- (not this task's file) wins when it names the owner. The tutorial (100) and the event arrow (50) always outrank it.
local M7_RANK = { zoneReady = 40 }
local function bestAim()
	local best, rank = nil, -1
	local R = Config.Funnel.ARROW.RANK or {}
	for owner, a in pairs(aims) do
		local r = R[owner] or M7_RANK[owner] or 0
		if r > rank then
			best, rank = a, r
		end
	end
	return best
end

local function aimPoint(a): Vector3?
	local v = a.pos
	if type(v) == "function" then
		local ok, r = pcall(v)
		v = if ok then r else nil
	end
	if typeof(v) == "Vector3" then
		a.last = v
		return v
	end
	return a.last
end

local function frame(dt: number)
	local A = Config.Funnel.ARROW
	pollAcc += dt
	if pollAcc >= A.POLL_S then
		pollAcc = 0
		loadVoxel()
		local aim = bestAim()
		if aim then
			stepName = aim.name or ("aim:" .. aim.owner)
			targetPos = aimPoint(aim)
			aimLift = if type(aim.lift) == "number" then aim.lift else (A.LIFT[aim.lift] or A.AIM_LIFT or 6)
			aimColumn = aim.column ~= false
		elseif A.LEGACY and not done then
			aimLift, aimColumn = nil, nil
			stepName = Arrow.stepFor(flags, carrying(), cashNow)
			if stepName == nil then
				if flags ~= nil and flags.FirstBossUpgraded then
					done = true
				end
				targetPos = nil
			else
				targetPos = targetFor(stepName)
			end
		else
			aimLift, aimColumn = nil, nil
			stepName, targetPos = nil, nil
		end
	end
	if not stepName or not targetPos then
		if model and model.Parent then
			model.Parent = nil
		end
		return
	end
	if model and voxelPart and not modelVoxel then
		model:Destroy() -- the mesh arrived after the old arrow was built: swap
		if column then
			column:Destroy() -- (detached when its step does not show it)
		end
		model, column = nil, nil
	end
	if not model then
		model = build()
	end
	if model.Parent == nil then
		model.Parent = workspace
	end
	local still = reducedMotion()
	if column then
		local want = if aimColumn ~= nil then aimColumn else (A.COLUMN.STEPS[stepName] == true)
		column.Parent = if want then model else nil
	end
	-- the no-progress flash: the beacon and the outline blink (reduced motion: they stay on, nothing blinks)
	local hl = model:FindFirstChild("Outline")
	if pulseBlinks > 0 and os.clock() < pulseUntil then
		local on = (math.floor((pulseUntil - os.clock()) / A.PULSE.BLINK_S) % 2) == 0
		if not still then
			if column then
				column.Transparency = if on then 0 else 0.8
			end
			if hl and hl:IsA("Highlight") then
				hl.OutlineTransparency = if on then 0 else 1
			end
		end
	else
		pulseBlinks = 0
		if column then
			column.Transparency = 0
		end
		if hl and hl:IsA("Highlight") then
			hl.OutlineTransparency = 0
		end
	end
	local bob = if still then 0 else (0.5 + 0.5 * math.sin((os.clock() - t0) * 2 * math.pi / A.BOB_S)) * A.BOB
	local lift = aimLift or A.LIFT[stepName] or 6
	local spin = if modelVoxel and not still then math.rad(A.SPIN_DEG_S or 0) * (os.clock() - t0) else 0
	model:PivotTo(CFrame.new(targetPos + Vector3.new(0, lift + bob, 0)) * CFrame.Angles(0, spin, 0))
end

-- ---------------------------------------------------------------- the aiming API (M5-T-2)
function Arrow.aim(spec)
	assert(type(spec) == "table" and type(spec.owner) == "string", "Arrow.aim{ owner, pos, ... }")
	local old = aims[spec.owner]
	aims[spec.owner] = { owner = spec.owner, name = spec.name, pos = spec.pos, lift = spec.lift, column = spec.column, last = old and old.last or nil }
	if old and old.name ~= spec.name then
		aims[spec.owner].last = nil
	end
	pollAcc = math.huge -- looked at on the next frame
end

function Arrow.clear(owner: string)
	if aims[owner] then
		aims[owner] = nil
		pollAcc = math.huge
	end
end

-- the owner and name of the aim driving the arrow now (nil: none)
function Arrow.aimed(): (string?, string?)
	local a = bestAim()
	if a then
		return a.owner, a.name
	end
	return nil, nil
end

-- the no-progress flash (D 8: "the beacon flashes"): BLINKS blinks, BLINK_S each
function Arrow.pulse()
	local P = Config.Funnel.ARROW.PULSE
	pulseBlinks = P.BLINKS
	pulseUntil = os.clock() + P.BLINKS * 2 * P.BLINK_S
end

function Arrow.step(): string?
	return stepName
end

-- For the check (TestClient "arrow" report).
function Arrow.snapshot()
	local pos = model and model.Parent ~= nil and model:GetPivot().Position or nil
	return {
		step = stepName,
		shown = pos ~= nil,
		done = done,
		x = pos and math.floor(pos.X + 0.5),
		y = pos and math.floor(pos.Y + 0.5),
		z = pos and math.floor(pos.Z + 0.5),
		flagged = flags ~= nil,
		column = column ~= nil and column.Parent ~= nil,
		voxel = modelVoxel,
		voxelState = voxelState,
		cash = cashNow,
		owner = (Arrow.aimed()),
		aimLift = aimLift,
		legacy = Config.Funnel.ARROW.LEGACY == true,
	}
end

function Arrow.start(ctx)
	carryCtl = ctx and ctx.Carry
	Net.get("Profile", "Changed").OnClientEvent:Connect(function(p)
		if typeof(p) == "table" and typeof(p.cash) == "number" then
			cashNow = p.cash
		end
		if typeof(p) == "table" and typeof(p.flags) == "table" then
			flags = p.flags
			if flags.FirstBossUpgraded and not done then
				destroy()
			elseif not flags.FirstBossUpgraded and done then
				-- a wiped profile (the Wipe hook) is a fresh first session
				done = false
				pollAcc = math.huge
			end
		end
	end)
	if not conn then
		conn = RunService.Heartbeat:Connect(frame)
	end
end

return Arrow
