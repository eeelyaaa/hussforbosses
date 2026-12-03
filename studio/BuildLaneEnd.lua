if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
workspace:SetAttribute("LiveWorldMode", "hide"); require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua") -- REL75-WORLD-1: start from the built state (every flag world back in ServerStorage)
-- M75-WORLD (builder, 2026-12-02): the lane's end for zone 7 (m7.5-contract.md section 4). Builds into ServerStorage.FlagWorld.ZONE7 and NOTHING into Workspace:
--   Models  EndWall7   the NEW end wall of the lane, Z Zones.Z7.LANE_END_Z - 2 .. LANE_END_Z (1634..1636), tar with a bone band, the zone's wall look, and its blocker (plan marker 8)
--          Z6GateEnds zone 6's end wall REPLACEMENT either side of gate 7's opening (X 158..180 and 232..254, Z 1434..1436, zone 6's palette, the same cells and pilasters), because the
--                     directive below takes the whole intact M6 wall out of Workspace and the opening must be cut from it (plan marker 1 and 2: "cracked open")
--                     2026-12-03 (builder-z7fix, the manager: "the gate is not broken at all"): the two edges that face the opening are a stepped break line (blocks missing in a stair at the top
--                     corners; WK.wallRun's `solids` clip them) with a few half-out bricks on the treads
--          GateRubble fallen bricks (2 x 2 x 2 and 4 x 2 x 2, some tilted, in the towers' and the walls' colours) at the foot of both towers and on both shoulders, zone 6's end and the room's
--                     (Anchored; CanCollide, CanQuery and CanTouch off); none on the lane (X 188..224); in ServerStorage.FlagWorld.ZONE7 like everything of zone 7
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
for _, nm in ipairs({ "EndWall7", "Z6GateEnds", "GateRubble", "EndWallHide", "EndGuardHide", "BigBagShift" }) do
	local o = Fw:FindFirstChild(nm)
	if o then o:Destroy() end
end

local function wallRun(parent, name, pal, f, sgn, a0, a1, d0, d1, solids)
	local fo = folder(parent, name)
	WK.wallRun(K, { parent = fo, prefix = "", axis = "x", f = f, sgn = sgn, r = WALL_R, a0 = a0, a1 = a1, decA0 = d0, decA1 = d1, capA0 = a0, capA1 = a1, pal = pal, solids = solids or {}, double = false })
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
-- the break line: each edge facing the opening is a stair of missing blocks. { how far from the edge it starts, how far it reaches, the height from which everything is gone }, going away from the gap.
-- Left (the broken tower's side): 4 wide from Y 22, 4 wide from Y 26 (the cap goes), 4 wide from Y 29 (the merlons go). Right (the full-height tower's side): 4 from Y 24, 4 from Y 28, 2 from Y 29.
local BREAK = { [-1] = { { 0, 4, 22 }, { 4, 8, 26 }, { 8, 12, 29 } }, [1] = { { 0, 4, 24 }, { 4, 8, 28 }, { 8, 10, 29 } } }
local breakBoxes = {} -- kept for the checks: { side, x0, x1, y0 }
for _, s in ipairs({ -1, 1 }) do
	local sfx = (s < 0) and "L" or "R"
	local function mr(a, b) if s < 0 then return a, b end return FLIP - b, FLIP - a end
	local a0, a1 = mr(XL - 2, CX - 26)
	local d0, d1 = mr(XL, CX - 26)
	local solids = {}
	for _, st in ipairs(BREAK[s]) do
		local x0 = if s < 0 then a1 - st[2] else a0 + st[1]
		local x1 = if s < 0 then a1 - st[1] else a0 + st[2]
		table.insert(solids, { x0 = x0, x1 = x1, y0 = st[3], y1 = 100, z0 = endZ6 - 12, z1 = endZ6 + 12 })
		table.insert(breakBoxes, { side = s, x0 = x0, x1 = x1, y0 = st[3] })
	end
	wallRun(GE, "End_" .. sfx, P.zone[6], f6, -1, a0, a1, d0, d1, solids)
	guardIn(Gd, "End_" .. sfx, d0, endZ6 - 4, d1, endZ6 - 2, P.zone[6].wallA)
end

-- ---- the rubble: fallen bricks. Each pile is { anchor x, anchor z, seatByRay, bricks }; a brick is { x0, x1, z0, z1, y0, y1, colour, roll, yaw } with y relative to the pile's floor
-- (zone 6's side: the height a ray down finds at the anchor, read from the world as built; the room's side: Y 0, the pockets' top). A tilted brick (roll about Z, then yaw about the vertical) has its low
-- corner ON the floor or the brick below, never in it. All whole-stud boxes; colours are the towers' (zone 7 floorA / floorB / capB) and the walls' (zone 6 wallA / wallB / wallTrim).
local GR = Instance.new("Model")
GR.Name = "GateRubble"
GR.ModelStreamingMode = Enum.ModelStreamingMode.Nonatomic
GR.Parent = Fw
local p7, p6 = P.zone[7], P.zone[6]
local T = { a = p7.floorA, b = p7.floorB, c = p7.capB }
local W = { a = p6.wallA, b = p6.wallB, t = p6.wallTrim }
local PILES = {
	-- zone 6's end, left tower's foot and the left wall's edge
	{ "Z6_TowerL", 184, endZ6 - 7, true, { { 181, 185, 1429, 1431, 0, 2, T.a }, { 185, 187, 1428, 1430, 0, 2, T.b }, { 182, 184, 1429, 1431, 2, 4, T.c, -12, 8 }, { 177, 179, 1427, 1429, 0, 2, W.b, 18, -10 } } },
	{ "Z6_WallL", 174, endZ6 - 8, true, { { 172, 176, 1427, 1429, 0, 2, W.b }, { 176, 178, 1428, 1430, 0, 2, W.a }, { 173, 175, 1427, 1429, 2, 4, W.t, -15, 10 }, { 169, 171, 1429, 1431, 0, 2, W.b } } },
	-- zone 6's end, right tower's foot and the right wall's edge
	{ "Z6_TowerR", 229, endZ6 - 7, true, { { 226, 230, 1428, 1430, 0, 2, T.b }, { 230, 232, 1429, 1431, 0, 2, T.a }, { 227, 229, 1428, 1430, 2, 4, T.c, 12, -8 }, { 233, 235, 1427, 1429, 0, 2, T.a } } },
	{ "Z6_WallR", 238, endZ6 - 8, true, { { 236, 240, 1427, 1429, 0, 2, W.a }, { 240, 242, 1428, 1430, 0, 2, W.b }, { 237, 239, 1427, 1429, 2, 4, W.t, 18, 15 }, { 234, 236, 1429, 1431, 0, 2, W.b } } },
	-- the room's shoulders, just past the gate: the towers' feet and the walls' backs
	{ "Room_TowerL", 183, endZ6 + 5, false, { { 181, 185, 1440, 1442, 0, 2, T.a }, { 183, 185, 1442, 1444, 0, 2, T.b }, { 181, 183, 1440, 1442, 2, 4, T.c, -14, 8 } } },
	{ "Room_WallL", 174, endZ6 + 2, false, { { 172, 176, 1437, 1439, 0, 2, W.b }, { 176, 180, 1438, 1440, 0, 2, W.a }, { 174, 176, 1437, 1439, 2, 4, W.t, 16, -12 }, { 168, 170, 1437, 1439, 0, 2, W.b } } },
	{ "Room_TowerR", 229, endZ6 + 5, false, { { 227, 231, 1440, 1442, 0, 2, T.b }, { 231, 233, 1441, 1443, 0, 2, T.a }, { 228, 230, 1440, 1442, 2, 4, T.c, 15, 6 }, { 227, 229, 1442, 1444, 0, 2, T.a } } },
	{ "Room_WallR", 239, endZ6 + 2, false, { { 236, 240, 1437, 1439, 0, 2, W.a }, { 240, 242, 1438, 1440, 0, 2, W.b }, { 237, 239, 1437, 1439, 2, 4, W.t, -17, 20 }, { 243, 245, 1437, 1439, 0, 2, W.b } } },
}
-- half-out bricks on the break line's treads (a tread is the top of what is left of the wall: Y 22 / 26 / 29 on the left, 24 / 28 / 29 on the right); each hangs 1 stud over the wall's face (-Z)
local HALF = {
	{ 176, 178, 1433, 1435, 22, 24, W.b }, { 173, 175, 1433, 1435, 26, 28, W.t }, { 169, 171, 1433, 1435, 29, 31, W.b },
	{ 233, 235, 1433, 1435, 24, 26, W.b }, { 237, 239, 1430, 1432, 28, 30, W.t },
}
local rubble = { seat = {}, bricks = {} } -- seat: what the rays found; bricks: { part, aabb = { x0, x1, y0, y1, z0, z1 } or nil (tilted) }
local function putBrick(parent, name, b, baseY)
	local x0, x1, z0, z1, y0, y1 = b[1], b[2], b[3], b[4], baseY + b[5], baseY + b[6]
	local p = mk(parent, name, x0, z0, x1, z1, y0, y1 - y0, b[7], { nocollide = true, noshadow = true })
	p.CanQuery = false; p.CanTouch = false; p.CanCollide = false
	local roll, yaw = b[8], b[9]
	if roll or yaw then
		local th = math.rad(roll or 0)
		local w, h = x1 - x0, y1 - y0
		local cy = y0 + h / 2 * math.cos(th) + w / 2 * math.abs(math.sin(th)) + 0.02 -- the low corner 0.02 above what it rests on
		p.CFrame = CFrame.new((x0 + x1) / 2, cy, (z0 + z1) / 2) * CFrame.Angles(0, math.rad(yaw or 0), 0) * CFrame.Angles(0, 0, th)
		table.insert(rubble.bricks, { part = p })
	else
		table.insert(rubble.bricks, { part = p, aabb = { x0 = x0, x1 = x1, y0 = y0, y1 = y1, z0 = z0, z1 = z1 } })
	end
	return p
end
for _, pile in ipairs(PILES) do
	local name, ax, az, byRay, bricks = pile[1], pile[2], pile[3], pile[4], pile[5]
	local base = 0
	if byRay then
		local hit = workspace:Raycast(Vector3.new(ax, 8, az), Vector3.new(0, -12, 0))
		base = hit and hit.Position.Y or nil
		rubble.seat[name] = base
		base = base or 0
	end
	local fo = folder(GR, name)
	for i, b in ipairs(bricks) do putBrick(fo, ("%s_%d"):format(name, i), b, base) end
end
do
	local fo = folder(GR, "HalfOut")
	for i, b in ipairs(HALF) do
		local p = putBrick(fo, "HalfOut_" .. i, { b[1], b[2], b[3], b[4], 0, b[6] - b[5], b[7] }, b[5])
	end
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

check(("EndWall7 %d parts, Z6GateEnds %d parts, GateRubble %d parts"):format(partsOf(EW), partsOf(GE), partsOf(GR)), partsOf(EW) > 0 and partsOf(GE) > 0 and partsOf(GR) > 0)
local body = EW.Wall:FindFirstChild("Body_1")
check(("new end wall inner face Z %g, outer Z %g (Zones.Z7.LANE_END_Z %d)"):format(body and body.Position.Z - body.Size.Z / 2 or -1, body and body.Position.Z + body.Size.Z / 2 or -1, endZ7), body ~= nil and math.abs(body.Position.Z - body.Size.Z / 2 - (endZ7 - 2)) < 1e-3 and math.abs(body.Position.Z + body.Size.Z / 2 - endZ7) < 1e-3)
-- ---- checks of the break line and the rubble (2026-12-03)
do
	-- the stair: what is left of the wall near each edge is no higher than the step says (left 22 / 26 / 29, right 24 / 28 / 29) and the wall still stands to its full height away from the break
	local okStair, why = true, {}
	for _, bb in ipairs(breakBoxes) do
		local top = -1e9
		for _, d in ipairs(GE:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency < 1 and not d:IsDescendantOf(GE.Guard) then
				local lo, hi = d.Position.X - d.Size.X / 2, d.Position.X + d.Size.X / 2
				if lo < bb.x1 - 0.01 and hi > bb.x0 + 0.01 then top = math.max(top, d.Position.Y + d.Size.Y / 2) end
			end
		end
		if top > bb.y0 + 0.01 or top < bb.y0 - 12 then okStair = false; table.insert(why, ("X %g..%g top %g (want <= %g)"):format(bb.x0, bb.x1, top, bb.y0)) end
	end
	local farTop = -1e9
	for _, d in ipairs(GE:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 and not d:IsDescendantOf(GE.Guard) and (d.Position.X < XL + 10 or d.Position.X > XR - 10) then farTop = math.max(farTop, d.Position.Y + d.Size.Y / 2) end
	end
	check(("break line: %d stair steps cut from the two wall edges (left Y 22 / 26 / 29, right Y 24 / 28 / 29), what is left stays under each step's height; the wall far from the break stands to Y %g (32)"):format(#breakBoxes, farTop), okStair and math.abs(farTop - 32) < 0.01, table.concat(why, "; "))
	check("the wall runs still have exactly two Body parts at the original extents (Z 1434..1436, X to the towers' sides)", (function()
		local n = 0
		for _, d in ipairs(GE:GetDescendants()) do if d:IsA("BasePart") and d.Name:find("^Body") then n += 1; if math.abs(d.Position.Z - (endZ6 - 1)) > 0.01 or d.Size.Z ~= 2 then return false end end end
		return n == 2
	end)())
	-- the rubble: every brick whole-stud, anchored, nothing collides / queries / touches, none on the lane's strip X 188..224 (rotated ones by their corners), all under the ZONE7 folder
	local nb, hard, onLane, frac = 0, 0, 0, 0
	for _, r in ipairs(rubble.bricks) do
		local d = r.part
		nb += 1
		if d.CanCollide or d.CanQuery or d.CanTouch or not d.Anchored then hard += 1 end
		if d.Size.X ~= math.floor(d.Size.X) or d.Size.Y ~= math.floor(d.Size.Y) or d.Size.Z ~= math.floor(d.Size.Z) then frac += 1 end
		for sx = -1, 1, 2 do for sz = -1, 1, 2 do
			local c = d.CFrame:PointToWorldSpace(Vector3.new(sx * d.Size.X / 2, 0, sz * d.Size.Z / 2))
			if c.X > 188 - 0.01 and c.X < 224 + 0.01 then onLane += 1 end
		end end
	end
	check(("GateRubble: %d bricks in ServerStorage.FlagWorld.ZONE7 (8 piles + half-out bricks), all anchored with CanCollide / CanQuery / CanTouch off (%d not), %d with a fractional size, %d corners inside the lane strip X 188..224"):format(nb, hard, frac, onLane),
		nb >= 30 and hard == 0 and frac == 0 and onLane == 0 and GR.Parent == Fw)
	local seatOk, seatTxt = true, {}
	for name, y in pairs(rubble.seat) do
		table.insert(seatTxt, ("%s %s"):format(name, y and ("%.2f"):format(y) or "none"))
		if y == nil or y < -0.05 or y > 1.2 then seatOk = false end
	end
	table.sort(seatTxt)
	check("the rubble on zone 6's end is seated on its floor (a ray down at each pile's anchor found the floor between Y -0.05 and 1.2): " .. table.concat(seatTxt, ", "), seatOk)
	-- no two flat bricks share a visible face plane and overlap in area, and none intersects another
	local bad = {}
	for i, A in ipairs(rubble.bricks) do
		for j = i + 1, #rubble.bricks do
			local B = rubble.bricks[j]
			if A.aabb and B.aabb then
				local a, b = A.aabb, B.aabb
				local ox = math.min(a.x1, b.x1) - math.max(a.x0, b.x0)
				local oy = math.min(a.y1, b.y1) - math.max(a.y0, b.y0)
				local oz = math.min(a.z1, b.z1) - math.max(a.z0, b.z0)
				if ox > 0.01 and oy > 0.01 and oz > 0.01 then table.insert(bad, A.part.Name .. " intersects " .. B.part.Name) end
				if oy > 0.01 and oz > 0.01 and (math.abs(a.x0 - b.x0) < 0.1 or math.abs(a.x1 - b.x1) < 0.1) then table.insert(bad, A.part.Name .. " / " .. B.part.Name .. " X faces") end
				if ox > 0.01 and oz > 0.01 and (math.abs(a.y0 - b.y0) < 0.1 or math.abs(a.y1 - b.y1) < 0.1) and not (ox > 0.01 and oy > 0.01 and oz > 0.01) then table.insert(bad, A.part.Name .. " / " .. B.part.Name .. " Y faces") end
				if ox > 0.01 and oy > 0.01 and (math.abs(a.z0 - b.z0) < 0.1 or math.abs(a.z1 - b.z1) < 0.1) then table.insert(bad, A.part.Name .. " / " .. B.part.Name .. " Z faces") end
			end
		end
	end
	check(("rubble: no two flat bricks intersect or share a visible face plane over an overlapping area (%d bricks)"):format(nb), #bad == 0, table.concat(bad, "; ", 1, math.min(#bad, 4)))
end
check("three directives written (EndWallHide, EndGuardHide, BigBagShift)", Fw:FindFirstChild("EndWallHide") ~= nil and Fw:FindFirstChild("EndGuardHide") ~= nil and Fw:FindFirstChild("BigBagShift") ~= nil)
check("nothing of it in Workspace", workspace:FindFirstChild("FlagWorld") == nil)
print(("BuildLaneEnd: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))

-- REL75-WORLD-1: leave the place in its saved state (every Live = true flag's world shown, as a player's server makes it)
require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua")
