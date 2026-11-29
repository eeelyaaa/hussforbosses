if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M1-12 the real M1 slice (builder-m1-12). Replaces the M1-05 greybox: same part sizes, colours from Skin.Tokens, the
-- "Stud" MaterialVariant name on every visible built part (the variant itself is made by SetupStud.lua: a plain stand-in
-- until the manager says yes to the stud proof), invisible blockers tagged HFB_Blocker, and a z-fighting check.
-- Hub frame (base-layout.md section 2): world X = hub X, world Z = hub Y (toward the gate), world Y up, 1 unit = 1 stud.
-- (M3-12: the hub itself is BuildHub.lua's; this script runs it first, then builds what is still the slice's: plot 1 (M3-13 replaces it),
-- the zone 1 lane stand-ins and the sight markers.) Builds: plot 1 (50 x 92 at hub X 4..96, Y 154..204, turned to face +X), the track and start line, the 4-stud front
-- wall with its blocker and the 36-wide gate opening, the gate arch, the zone 1 lane to Y 300, the fixed pad at (233, 276),
-- the rolling log stand-in, a windmill stand-in. Names and tags: m1-contract.md section B.
-- Idempotent: destroys what it owns (Plots, Hub, Zones, Sight) and rebuilds; deletes the default Baseplate (z-fighting:
-- its top is Y 0 and so is the slice floor's). Never touches Workspace.StudProof (SetupStud.lua owns it).
-- Z-FIGHTING RULE (manager, 2026-11-25): never stack coplanar or near-coplanar faces. Overlays sit at least 0.2 above what
-- they lie on; pieces that meet do so edge to edge or on opposite faces, never overlapping with the same facing within 0.1.
-- The check at the end scans every visible axis-aligned box in Workspace and must print "ZFIGHT PASS (0 pairs)". Keep it for M3.
--   require(game.ServerStorage.DevSync:Clone()).run("BuildSlice.lua")
local CollectionService = game:GetService("CollectionService")
local MaterialService = game:GetService("MaterialService")
local RS = game:GetService("ReplicatedStorage")

local skins = RS:FindFirstChild("Skins")
local tokMod = skins and skins:FindFirstChild("brickbrawl") and skins.brickbrawl:FindFirstChild("Tokens")
if not tokMod then error("BuildSlice: ReplicatedStorage.Skins.brickbrawl.Tokens missing; run the DevSync sync first", 0) end
local Tokens = require(tokMod)
local C = Tokens.colors
local VARIANT = Tokens.stud.variantName
local StudLook = (function() local m = Instance.new("ModuleScript") m.Name = "StudLook" -- the one stud-look helper (studio/lib/StudLook.lua, M3-11)
	m.Source = game:GetService("HttpService"):GetAsync("http://127.0.0.1:34874/studio/lib/StudLook.lua", true)
	return require(m) end)()

-- the variant and the proof strip come first (a script on an empty place must work on its own)
if not MaterialService:FindFirstChild(VARIANT) or not workspace:FindFirstChild("StudProof") then
	require(game.ServerStorage.DevSync:Clone()).run("SetupStud.lua")
end

-- M3-12: the hub (floor, walls, blockers, track, start line, arch, scenery, fallback spawn) is BuildHub.lua's; this script
-- wipes and rebuilds only Plots, Zones and Sight, and runs BuildHub first.
for _, n in ipairs({ "Plots", "Zones", "Sight" }) do
	local o = workspace:FindFirstChild(n)
	if o then o:Destroy() end
end
require(game.ServerStorage.DevSync:Clone()).run("BuildHub.lua")
local Hub = workspace.Hub

local K = {
	floor = C.zone1.ground, lane = C.laneGrey, white = C.kerbWhite, wall = C.zone1.structure, pad = C.padStone,
	red = C.bagRed, green = C.cashGreen, gold = C.shopGold, blue = C.plateBlue,
	orange = C.alarmOrange, fence = C.kerbWhite, tower = C.zone1.structure,
}

local function mk(parent, name, x0, z0, x1, z1, y0, h, col, o)
	o = o or {}
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = Vector3.new(x1 - x0, h, z1 - z0)
	p.Position = Vector3.new((x0 + x1) / 2, y0 + h / 2, (z0 + z1) / 2)
	p.Color = col
	if o.invisible then
		StudLook.apply(p, { smooth = true })
		p.Transparency = 1
		p.CanQuery = false -- (Raycast still hits a CanCollide part: exclude by the tag HFB_Blocker)
		p.CanTouch = false
		if o.blocker then CollectionService:AddTag(p, "HFB_Blocker") end
	else
		StudLook.apply(p, o.stud) -- Plastic + legacy studs, no variant (M3-11)
	end
	if o.nocollide then p.CanCollide = false end
	if o.tag then CollectionService:AddTag(p, o.tag) end
	for k, v in pairs(o.attrs or {}) do p:SetAttribute(k, v) end
	p.Parent = parent
	return p
end

local function folder(parent, name, class)
	local f = Instance.new(class or "Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- ============ Plots (M3-13, 2026-11-28): BuildPlots.lua builds all eight; plot 1 is the one the old checks use ============
require(game.ServerStorage.DevSync:Clone()).run("BuildPlots.lua")
local Plots = workspace.Plots
local Plot = Plots.Plot1

-- ============ Zone 1 (strip) ============
local Zones = folder(workspace, "Zones")
local Z1 = folder(Zones, "Z1")
local M5FA = require(RS.Shared.Config.Zones).M5.FALLBACK_AREA -- M5-Z-1: zone 1 is GATE_STEP long (BuildZones replaces Ground / Lane with its Region)
mk(Z1, "Ground", 0, M5FA.GATE_FIRST, 412, M5FA.GATE_FIRST + M5FA.GATE_STEP, -2, 2, K.floor)
mk(Z1, "Lane", 188, 236, 224, 300, 0, 0.2, K.lane)
-- Rolling Log stand-in (M1-21): Config.Hazards.LOG size (12 long, 6 thick, read from Config so it cannot drift), axis ALONG the lane
-- (world Z; the part's own cylinder axis is X, turned 90 degrees about Y), pivot on the lane centre line (X 206) at the
-- crossing (Z 248, middle of the run 236..261) at the rolling-axis height (lane top 0.2 + radius). CanCollide off: the hit test
-- is the server's and a colliding copy at rest would block the lane centre. Shared/Hazards.logCFrame and the client roll
-- (about track.along, then home.Rotation) take this pivot as TrackHome.
local LOGC = require(RS.Shared.Config.Hazards).LOG
local Log = folder(Z1, "Hazard_Log", "Model")
Log:SetAttribute("HazardId", 1)
CollectionService:AddTag(Log, "HFB_Hazard")
local lg = Instance.new("Part")
lg.Name = "Log"; lg.Shape = Enum.PartType.Cylinder; lg.Anchored = true; lg.CanCollide = false; lg.CanQuery = false; lg.CanTouch = false
lg.Size = Vector3.new(LOGC.length, LOGC.thickness, LOGC.thickness) -- cylinder axis is the part's X
lg.CFrame = CFrame.new(206, 0.2 + LOGC.thickness / 2, 248) * CFrame.Angles(0, math.rad(90), 0) -- axis now along world Z
lg.Color = K.orange; StudLook.apply(lg) -- a cylinder: legacy studs cannot draw there, so the helper gives it the Stud variant
lg.Parent = Log
Log.PrimaryPart = lg

local Pads = folder(Z1, "Pads")
local Fixed = folder(Pads, "Fixed", "Model")
Fixed:SetAttribute("PadId", "z1_fixed")
Fixed:SetAttribute("ZoneId", 1)
Fixed:SetAttribute("Kind", "fixed")
CollectionService:AddTag(Fixed, "HFB_BossPad")
local ring = mk(Fixed, "Ring", 227, 270, 239, 282, 0, 1, K.pad, { nocollide = true })
ring:SetAttribute("RingRadius", 6)
-- BossAnchor: its Position is the middle of the boss's feet (ring top is Y 1); SetupBosses stands the Body pivot here
local ba = mk(Fixed, "BossAnchor", 232.5, 275.5, 233.5, 276.5, 1, 0.2, K.white, { invisible = true, nocollide = true })
ba.Position = Vector3.new(233, 1, 276)
local na = mk(Fixed, "NumberAnchor", 232.5, 275.5, 233.5, 276.5, 13, 1, K.white, { invisible = true, nocollide = true })
na.Position = Vector3.new(233, 13.5, 276) -- where the Power number billboard hangs (boss ~9 tall plus a gap)
Fixed.PrimaryPart = ring

-- ============ Sight markers ============
local Sight = folder(workspace, "Sight")
local bp = Plot.BagPad
local eye = Instance.new("Part")
eye.Name = "BagPadEye"; eye.Anchored = true; eye.CanCollide = false; eye.CanQuery = false; eye.CanTouch = false
eye.Transparency = 1; eye.Size = Vector3.new(0.5, 0.5, 0.5)
eye.Position = Vector3.new(bp.Position.X, bp.Position.Y + 0.5 + 4.5, bp.Position.Z)
eye.Parent = Sight
-- WindmillStandIn: 6 x 6 x 44 tower left of the lane at hub (130, 340) (TEAM CALL M1-05-3: where plot 1's name board does not hide it)
mk(Sight, "WindmillStandIn", 127, 337, 133, 343, 0, 44, K.tower)

-- the boss on its pad and the gloves, from whatever meshes (or stand-ins) are in ServerStorage.BossScratch
do
	local D = require(game.ServerStorage.DevSync:Clone())
	D.run("SetupBosses.lua")
	D.run("SetupGloves.lua")
end

-- ============ asserts (contract B) ============
local fails = 0
local function check(label, ok)
	print(("BuildSlice: %s %s"):format(ok and "PASS" or "FAIL", label))
	if not ok then fails += 1 end
end
local function count(tag) return #CollectionService:GetTagged(tag) end
check("Plot1 attrs PlotId=1 OwnerUserId=0", Plot:GetAttribute("PlotId") == 1 and Plot:GetAttribute("OwnerUserId") == 0)
for _, n in ipairs({ "BagPad", "Bag", "Entrance", "SpawnPoint", "Crate", "SpotsFullSign", "NameBoard" }) do
	check("Workspace.Plots.Plot1." .. n, Plot:FindFirstChild(n) ~= nil)
end
for k = 1, 10 do
	local s, c = Plot:FindFirstChild("Spot_" .. k), Plot:FindFirstChild("CashPad_" .. k)
	check(("Spot_%d / CashPad_%d with SpotIndex"):format(k, k), s and c and s:GetAttribute("SpotIndex") == k and c:GetAttribute("SpotIndex") == k)
end
check("tags HFB_Spot x136, HFB_CashPad x136 (8 plots x 17)", count("HFB_Spot") == 136 and count("HFB_CashPad") == 136)
check("tags BagPad/PlotEntrance/PlotSpawn x8", count("HFB_BagPad") == 8 and count("HFB_PlotEntrance") == 8 and count("HFB_PlotSpawn") == 8)
check("tags Crate/SpotsFullSign/NameBoard x8", count("HFB_Crate") == 8 and count("HFB_SpotsFullSign") == 8 and count("HFB_NameBoard") == 8)
check("Hub.Track/StartLine/FrontWall/Gate (BuildHub)", Hub:FindFirstChild("Track") and Hub:FindFirstChild("StartLine") and Hub:FindFirstChild("FrontWall") and Hub:FindFirstChild("Gate"))
check("Zones.Z1.Hazard_Log tagged HFB_Hazard, HazardId=1", Log:GetAttribute("HazardId") == 1 and CollectionService:HasTag(Log, "HFB_Hazard"))
check("Zones.Z1.Pads.Fixed tag HFB_BossPad, PadId z1_fixed, ZoneId 1, Kind fixed", CollectionService:HasTag(Fixed, "HFB_BossPad") and Fixed:GetAttribute("PadId") == "z1_fixed" and Fixed:GetAttribute("ZoneId") == 1 and Fixed:GetAttribute("Kind") == "fixed")
check("Hazard_Log stand-in = Config size, pivot on lane centre X 206 at height 3.2, axis along Z, CanCollide off", (function()
	local pv = Log:GetPivot(); local ax = pv.RightVector
	return lg.Size == Vector3.new(LOGC.length, LOGC.thickness, LOGC.thickness) and math.abs(pv.Position.X - 206) < 1e-3
		and math.abs(pv.Position.Y - (0.2 + LOGC.thickness / 2)) < 1e-3 and math.abs(math.abs(ax.Z) - 1) < 1e-3 and lg.CanCollide == false
end)())
check("Fixed.Ring 12x12 RingRadius 6", ring.Size.X == 12 and ring.Size.Z == 12 and ring:GetAttribute("RingRadius") == 6)
check("Fixed.BossAnchor and NumberAnchor", Fixed:FindFirstChild("BossAnchor") ~= nil and Fixed:FindFirstChild("NumberAnchor") ~= nil)
check("Sight.BagPadEye and WindmillStandIn", Sight:FindFirstChild("BagPadEye") ~= nil and Sight:FindFirstChild("WindmillStandIn") ~= nil)
check("Zones.Z1.Pads.Fixed.Boss_z1_t1 (tag HFB_Boss) and ReplicatedStorage.Gloves.GloveL/GloveR", Fixed:FindFirstChild("Boss_z1_t1") ~= nil and CollectionService:HasTag(Fixed.Boss_z1_t1, "HFB_Boss") and RS:FindFirstChild("Gloves") ~= nil and RS.Gloves:FindFirstChild("GloveL") ~= nil and RS.Gloves:FindFirstChild("GloveR") ~= nil)
check("bag pad centre at hub (89, 183)", math.abs(bp.Position.X - 89) < 1e-3 and math.abs(bp.Position.Z - 183) < 1e-3)
check("entrance centre at hub (95.5, 197)", math.abs(Plot.Entrance.Position.X - 95.5) < 1e-3 and math.abs(Plot.Entrance.Position.Z - 197) < 1e-3)
check("blockers tagged HFB_Blocker (15 hub + 5 per plot x 8)", count("HFB_Blocker") == 55)
check("no Baseplate in Workspace", workspace:FindFirstChild("Baseplate") == nil)
check("MaterialService." .. VARIANT .. " exists, StudProof exists", MaterialService:FindFirstChild(VARIANT) ~= nil and workspace:FindFirstChild("StudProof") ~= nil)
do
	local a = StudLook.audit(Plots)
	check(("every visible plot part has the stud look (%d studded, %d variant parts, %d bad)"):format(a.studded, a.variantMesh, #a.bad), #a.bad == 0)
end

-- ============ z-fighting check (the manager's rule; WallKit's sorted sweep scan, the same rules as before) ============
local WK = (function() local m = Instance.new("ModuleScript") m.Name = "WallKit"
	m.Source = game:GetService("HttpService"):GetAsync("http://127.0.0.1:34874/studio/lib/WallKit.lua", true)
	return require(m) end)()
local zf, nboxes, nskip = WK.zfight(0.1)
for _, pr in ipairs(zf) do
	print(("BuildSlice: ZFIGHT %s  <->  %s  (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3]))
end
check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)

local nparts = 0
for _, n in ipairs({ "Plots", "Hub", "Zones", "Sight" }) do nparts += #workspace[n]:GetDescendants() end
print(("BuildSlice: %s, %d failed, %d descendants in Plots/Hub/Zones/Sight"):format(fails == 0 and "PASS" or "FAIL", fails, nparts))
