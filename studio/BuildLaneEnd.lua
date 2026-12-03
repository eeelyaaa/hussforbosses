if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M75-WORLD (builder, 2026-12-02): the lane's end for zone 7 (m7.5-contract.md section 4). Builds into ServerStorage.FlagWorld.ZONE7 and NOTHING into Workspace:
--   Models  EndWall7   the NEW end wall of the lane, Z Zones.Z7.LANE_END_Z - 2 .. LANE_END_Z (1634..1636), tar with a bone band, the zone's wall look, and its blocker (plan marker 8)
--          Z6GateEnds zone 6's end wall REPLACEMENT either side of gate 7's opening (X 158..180 and 232..254, Z 1434..1436, zone 6's palette, the same cells and pilasters), because the
--                     directive below takes the whole intact M6 wall out of Workspace and the opening must be cut from it (plan marker 1 and 2: "cracked open")
--   Directives (Configuration, Systems/FlagWorld reads them): EndWallHide   Root Zones.Z6.Region.Walls.End, Parts *, Hide
--                                                             EndGuardHide  Root Zones.Z6.Region.Guards.End, Parts *, Hide
--                                                             BigBagShift   Root Skyline.BigBag, Parts *, Shift (0, 0, Zones.Z7.BIG_BAG_SHIFT)
-- With ZONE7 off none of it is in Workspace and the end wall and the Big Bag stand where M6 built them. Re-runnable: replaces its own children only.
--   require(game.ServerStorage.DevSync:Clone()).run("BuildLaneEnd.lua")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()
local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Dressing")) then error("BuildLaneEnd: Skins.brickbrawl missing; run the DevSync sync first", 0) end
local Tokens = require(brick.Tokens)
local Dr = require(brick.Dressing)
local ZC = require(RS.Shared.Config.Zones)
local C = Tokens.colors
local function loadLib(name)
	local m = Instance.new("ModuleScript")
	m.Name = name
	m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/" .. name .. ".lua", true)
	return require(m)
end
local StudLook, WK, FK = loadLib("StudLook"), loadLib("WallKit"), loadLib("FillKit")
local P = WK.palette(Tokens)
do local z = C.zone7; P.zone[7] = { floorA = z.floorA, floorB = z.floorB, wallA = z.wallA, wallB = z.wallB, wallTrim = z.wallTrim, capA = z.capA, capB = z.capB } end
local K = WK.kit(StudLook, CollectionService)
local mk, folder = K.mk, K.folder
local F = FK.new({ K = K, P = P, C = C, fill = Dr.fill, StudLook = StudLook, CollectionService = CollectionService, kit = Dr.kit })
local fails = 0
local function check(label, ok, detail)
	print(("BuildLaneEnd: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end

local REG = ZC.M5.REGION
local CX = ZC.LANE.origin.X
local HW = REG.ROOM_WIDTH / 2
local XL, XR = CX - HW, CX + HW
local FLIP = 2 * CX
local g7 = ZC.gateZ(7)
local g6 = ZC.gateZ(6)
local endZ6 = g6 + REG.ROOM_END -- the old lane end: 1436 = gate 7's Z
local endZ7 = ZC.Z7.LANE_END_Z -- the new one: 1636
assert(endZ6 == g7 and endZ6 == ZC.M5.LANE_END_Z and endZ7 == g7 + REG.ROOM_END, "BuildLaneEnd: gate 7 / lane ends disagree in Config.Zones")
local WALL_R = 2

local root = SS:FindFirstChild("FlagWorld")
if not root then root = Instance.new("Folder"); root.Name = "FlagWorld"; root.Parent = SS end
local Fw = root:FindFirstChild("ZONE7")
if not Fw then Fw = Instance.new("Folder"); Fw.Name = "ZONE7"; Fw.Parent = root end
if workspace:FindFirstChild("FlagWorld") and workspace.FlagWorld:FindFirstChild("ZONE7") then error("BuildLaneEnd: ZONE7 is shown in Workspace; turn the flag hook off first", 0) end
for _, nm in ipairs({ "EndWall7", "Z6GateEnds", "EndWallHide", "EndGuardHide", "BigBagShift" }) do
	local o = Fw:FindFirstChild(nm)
	if o then o:Destroy() end
end

local function wallRun(parent, name, pal, f, sgn, a0, a1, d0, d1)
	local fo = folder(parent, name)
	WK.wallRun(K, { parent = fo, prefix = "", axis = "x", f = f, sgn = sgn, r = WALL_R, a0 = a0, a1 = a1, decA0 = d0, decA1 = d1, capA0 = a0, capA1 = a1, pal = pal, solids = {}, double = false })
	return fo
end
local function guardIn(parent, name, x0, z0, x1, z1, col)
	mk(parent, name, x0, z0, x1, z1, 0, 38, col, { invisible = true, blocker = true })
end

-- ---- the new end wall (plan marker 8): inner face at LANE_END_Z - 2 facing -Z, the whole room width, tar with a bone band
local EW = Instance.new("Model")
EW.Name = "EndWall7"
EW.ModelStreamingMode = Enum.ModelStreamingMode.Nonatomic
EW.Parent = Fw
local f7 = endZ7 - 2
wallRun(EW, "Wall", P.zone[7], f7, -1, XL - 2, XR + 2, XL, XR)
do -- the third-tone band (bone) along the wall's inner face, cut at the pilasters: y 9..11, 0.5 proud of the proud checker cells (as BuildZones' band)
	local Bd = folder(EW, "Band")
	local cuts = {}
	for _, p in ipairs(FK.pilasters(XL, XR)) do table.insert(cuts, { p, p + 4 }) end
	table.sort(cuts, function(a, b) return a[1] < b[1] end)
	local at, n = XL, 0
	local function seg(s0, s1)
		s0 += 1
		if s0 % 8 == 0 then s0 += 1 end
		s1 -= 1
		if s1 % 8 == 0 then s1 -= 1 end
		if s1 - s0 >= 2 then
			n += 1
			F.box(Bd, "WBand_" .. n, s0, s1, 9, 11, f7 - 1.5, f7 + 0.5, "wallC", 7)
		end
	end
	for _, c in ipairs(cuts) do seg(at, c[1]); at = math.max(at, c[2]) end
	seg(at, XR)
end
guardIn(folder(EW, "Guard"), "End", XL, endZ7 - 4, XR, endZ7 - 2, P.zone[7].wallA)

-- ---- zone 6's end wall replacement either side of the opening (zone 6's own palette; the cells and pilasters are on the absolute grids, so they land where the intact wall had them)
local GE = Instance.new("Model")
GE.Name = "Z6GateEnds"
GE.ModelStreamingMode = Enum.ModelStreamingMode.Nonatomic
GE.Parent = Fw
local f6 = endZ6 - 2
local Gd = folder(GE, "Guard")
for _, s in ipairs({ -1, 1 }) do
	local sfx = (s < 0) and "L" or "R"
	local function mr(a, b) if s < 0 then return a, b end return FLIP - b, FLIP - a end
	local a0, a1 = mr(XL - 2, CX - 26)
	local d0, d1 = mr(XL, CX - 26)
	wallRun(GE, "End_" .. sfx, P.zone[6], f6, -1, a0, a1, d0, d1)
	guardIn(Gd, "End_" .. sfx, d0, endZ6 - 4, d1, endZ6 - 2, P.zone[6].wallA)
end

-- ---- the directives (Configuration children; Systems/FlagWorld)
local function directive(name, attrs)
	local c = Instance.new("Configuration")
	c.Name = name
	for k, v in pairs(attrs) do c:SetAttribute(k, v) end
	c.Parent = Fw
	return c
end
directive("EndWallHide", { Root = "Zones.Z6.Region.Walls.End", Parts = "*", Hide = true })
directive("EndGuardHide", { Root = "Zones.Z6.Region.Guards.End", Parts = "*", Hide = true })
directive("BigBagShift", { Root = "Skyline.BigBag", Parts = "*", Shift = Vector3.new(0, 0, ZC.Z7.BIG_BAG_SHIFT) })

check(("EndWall7 %d parts, Z6GateEnds %d parts"):format(partsOf(EW), partsOf(GE)), partsOf(EW) > 0 and partsOf(GE) > 0)
local body = EW.Wall:FindFirstChild("Body_1")
check(("new end wall inner face Z %g, outer Z %g (Zones.Z7.LANE_END_Z %d)"):format(body and body.Position.Z - body.Size.Z / 2 or -1, body and body.Position.Z + body.Size.Z / 2 or -1, endZ7), body ~= nil and math.abs(body.Position.Z - body.Size.Z / 2 - (endZ7 - 2)) < 1e-3 and math.abs(body.Position.Z + body.Size.Z / 2 - endZ7) < 1e-3)
check("three directives written (EndWallHide, EndGuardHide, BigBagShift)", Fw:FindFirstChild("EndWallHide") ~= nil and Fw:FindFirstChild("EndGuardHide") ~= nil and Fw:FindFirstChild("BigBagShift") ~= nil)
check("nothing of it in Workspace", workspace:FindFirstChild("FlagWorld") == nil)
print(("BuildLaneEnd: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
