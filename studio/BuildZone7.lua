if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
workspace:SetAttribute("LiveWorldMode", "hide"); require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua") -- REL75-WORLD-1: start from the built state (every flag world back in ServerStorage)
-- M75-WORLD (builder, 2026-12-02): zone 7 "Dino Studs", theme A (requirements/m7-zone7-themes.md; PROVISIONAL: the theme is the manager's pick), built to the manager's approved plan
-- requirements/m7-look/zone7/board_plan.png (+ board_view_gate.png). Same method as BuildZones.lua (the standard zone: floor, lane, walls 32 tall, gate, bay, shoulders, mountains, roam box), numbers all from
-- Config.Zones (gateZ(7), M5.REGION, Z7), never typed. Everything goes into ServerStorage.FlagWorld.ZONE7 and NOTHING into Workspace (m7.5-contract.md section 4): Systems/FlagWorld parents it in
-- only while ZONE7 is on. With the flag off the world is exactly the M6 world.
--   require(game.ServerStorage.DevSync:Clone()).run("BuildZone7.lua")     re-runnable: replaces its own `Region` Model and nothing else in the folder
-- What it makes (Model `Region`, Nonatomic as the six zones'): Dirt, Floor, Lane (gate stretch, throat, room), Walls (Throat_L/R, Return_L/R, Room_LA/LB (bay left: zone 7 is ODD), Room_R, BayBack/BaySide), Gate (the standard
-- arch, BROKEN open 2026-12-03: snapped lintel, ragged towers, cracks), Shoulder (planters), Props (ferns, tar pools with amber cubes, bone piles, rocks), Toppers, Hangers, Niches, Bands, FloorFill, Landmark (hero A: a ribcage arch over the bay, 58 tall), HeroB (a stepped skull
-- cliff behind the right wall, 72 tall, amber eyes facing the gate), Mountains (stepped fern hills), Guards (invisible blockers), RoamArea (HFB_RoamArea, Zone 7), RoamBlocks (the pools' keep-outs).
-- NOT here: the new end wall (Z 1634..1636), zone 6's end wall replacement and the FlagWorld directives (BuildLaneEnd.lua), Hazard_7 (BuildHazards.lua).
-- TEAM CALLS (decisions.md): the throat has NO TrackL/TrackR hazard frame (Hazard_7's three prints are the hazard marking); hero A does not collide (the bay is blocked at its mouth); fern leaves from the kit
-- (Trunk_Curve, Frond_Fan, Tuft: 3 mesh ids); every recipe below is zone 7's own (FillKit holds zones 1 to 6 only), colours are roles of Dressing.fill.zones[7] / Tokens.zone7.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Dressing")) then
	error("BuildZone7: ReplicatedStorage.Skins.brickbrawl.Tokens / Dressing missing; run the DevSync sync first", 0)
end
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
local StudLook = loadLib("StudLook")
local WK = loadLib("WallKit")
local FK = loadLib("FillKit")
local P = WK.palette(Tokens)
if not (C.zone7 and Dr.fill and Dr.fill.zones and Dr.fill.zones[7] and Dr.zone7) then
	error("BuildZone7: Tokens.zone7 / Dressing.fill.zones[7] / Dressing.zone7 missing in the place's synced Skins; run the DevSync sync first", 0)
end
do -- WallKit.palette covers zones 1..6: zone 7's is built here from the same keys
	local z = C.zone7
	P.zone[7] = { floorA = z.floorA, floorB = z.floorB, wallA = z.wallA, wallB = z.wallB, wallTrim = z.wallTrim, capA = z.capA, capB = z.capB }
end
local K = WK.kit(StudLook, CollectionService)
local mk, folder = K.mk, K.folder
local Dz, Dkit = Dr.zone7, Dr.kit
local F = FK.new({ K = K, P = P, C = C, fill = Dr.fill, StudLook = StudLook, CollectionService = CollectionService, kit = Dkit })
local ks = F.kitStats

local lines = {}
local function log(s) print(s); table.insert(lines, s) end
local fails = 0
local function check(label, ok, detail)
	log(("BuildZone7: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end
local function neonOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") and d.Material == Enum.Material.Neon then c += 1 end end return c end
local function top(p) return p.Position.Y + p.Size.Y / 2 end

local function main()
local ZN = 7
local REG = ZC.M5.REGION
local CX = ZC.LANE.origin.X
local g = ZC.gateZ(ZN) -- 1436
assert(g + REG.ROOM_END == ZC.Z7.LANE_END_Z, "BuildZone7: gateZ(7) + ROOM_END must equal Z7.LANE_END_Z")
local HW = REG.ROOM_WIDTH / 2
local XL, XR = CX - HW, CX + HW
local FLIP = 2 * CX
local LANE0, LANE1 = CX - 18, CX + 18
local TL = LANE0 - 1 -- the throat walls' inner face (left)
local THROAT = REG.THROAT_LEN
local WALL_R = 2
local H = 8 * WALL_R + 16
local TOWER_H = H + 8
local FLOOR_CELL = 16
local BAY_MID = (REG.ROOM_START + REG.ROOM_END) / 2
local BAY_Z0, BAY_Z1 = BAY_MID - 12, BAY_MID + 12
local BAY_X = 16
local SHOULDER_W = 2
local GUARD_H = 38
local MX1 = XL - BAY_X - 2 - 16
local MX0 = MX1 - 40
local pal = P.zone[ZN]
local bayLeft = (ZN % 2 == 1) -- odd: the bay (hero A) on the LEFT, hero B behind the right wall

local root = SS:FindFirstChild("FlagWorld")
if not root then root = Instance.new("Folder"); root.Name = "FlagWorld"; root.Parent = SS end
local Fw = root:FindFirstChild("ZONE7")
if not Fw then Fw = Instance.new("Folder"); Fw.Name = "ZONE7"; Fw.Parent = root end
for _, nm in ipairs({ "Region" }) do
	local o = Fw:FindFirstChild(nm)
	if o then o:Destroy() end
end
local stale = workspace:FindFirstChild("FlagWorld") and workspace.FlagWorld:FindFirstChild("ZONE7")
if stale then error("BuildZone7: Workspace.FlagWorld.ZONE7 exists (ZONE7 is shown): turn the flag hook off first; the build belongs in ServerStorage", 0) end

local R = Instance.new("Model")
R.Name = "Region"
R:SetAttribute("ZoneId", ZN)
R.ModelStreamingMode = Enum.ModelStreamingMode.Nonatomic
R.Parent = Fw
local Floor, Mound, LaneF, Walls = folder(R, "Floor"), folder(R, "Mountains"), folder(R, "Lane"), folder(R, "Walls")
local Shoulder, Props, LandF, Guards = folder(R, "Shoulder"), folder(R, "Props"), folder(R, "Landmark"), folder(R, "Guards")
local Toppers, Hangers, Niches, Bands, FloorFill, HeroB = folder(R, "Toppers"), folder(R, "Hangers"), folder(R, "Niches"), folder(R, "Bands"), folder(R, "FloorFill"), folder(R, "HeroB")
local Blocks = folder(R, "RoamBlocks")

-- ground outside the walls (top Y -1)
mk(R, "Dirt", MX0 - 8, g, FLIP - MX0 + 8, g + REG.ROOM_END, -4, 3, C.dirt) -- the zones' own ground (zone 6's Dirt runs to Z 1436 in the same colour)
-- the two pockets beside the throat (X XL..180 / 232..XR, Z g..g+28, and the strip 180..185 / 227..232 past the tower): tar, flat, studded (plan: the dark blocks either side of the throat)
for _, s in ipairs({ -1, 1 }) do
	local function mr(a, b) if s < 0 then return a, b end return FLIP - b, FLIP - a end
	local a0, a1 = mr(XL, CX - 26)
	mk(Floor, "PocketA_" .. ((s < 0) and "L" or "R"), a0, g, a1, g + THROAT - 2, -1, 1, pal.wallA)
	local b0, b1 = mr(CX - 26, TL - 2)
	mk(Floor, "PocketB_" .. ((s < 0) and "L" or "R"), b0, g + 3, b1, g + THROAT - 2, -1, 1, pal.wallA)
end

-- ---------------------------------------------------------------- floor: two-tone checker on the absolute 16-grid, flush Y -1..0
local nF, nWorn = 0, 0
local wornCol = Dr.fill.zones[ZN].floorC
local function isWorn(i, j, cxc)
	if cxc >= LANE0 and cxc <= LANE1 then return false end
	return (7 * i + 13 * j) % 19 == 0 or (7 * (i - 1) + 13 * j) % 19 == 0
end
local function floorRect(x0, z0, x1, z1, canWear)
	local c = FLOOR_CELL
	for cx = math.floor(x0 / c) * c, x1 - 1, c do
		for cz = math.floor(z0 / c) * c, z1 - 1, c do
			local even = (cx / c + cz / c) % 2 == 0
			local worn = canWear and isWorn(cx // c, cz // c, cx + c / 2)
			nF += 1
			if worn then nWorn += 1 end
			mk(Floor, "Cell_" .. nF, math.max(cx, x0), math.max(cz, z0), math.min(cx + c, x1), math.min(cz + c, z1), -1, 1, worn and wornCol or (even and pal.floorA or pal.floorB))
		end
	end
end
floorRect(LANE0, g - 2, LANE1, g + 3) -- between the towers
floorRect(TL, g + 3, LANE1 + 1, g + THROAT) -- the throat
floorRect(XL, g + THROAT, XR, g + REG.ROOM_END - 2, true) -- the room (closed: the end wall is BuildLaneEnd's)
floorRect(XL - BAY_X, g + BAY_Z0, XL, g + BAY_Z1) -- the bay (left)

-- ---------------------------------------------------------------- the lane
local laneEnd = g + REG.ROOM_END - 5
mk(LaneF, "LaneGate", LANE0, g - 5, LANE1, g + 3, 0, 0.2, C.laneGrey) -- under the gate (zone 6's lane stops at g - 5)
mk(LaneF, "LaneThroat", LANE0 + 1, g + 3, LANE1 - 1, g + THROAT, 0, 0.2, C.laneGrey)
mk(LaneF, "Lane", LANE0, g + THROAT, LANE1, laneEnd, 0, 0.2, C.laneGrey)
mk(LaneF, "KerbL", LANE0 - 1, g + THROAT, LANE0, laneEnd, 0, 0.2, C.kerbWhite)
mk(LaneF, "KerbR", LANE1, g + THROAT, LANE1 + 1, laneEnd, 0, 0.2, C.kerbWhite)
do
	local d = 0
	for z = g + THROAT + 4, g + REG.ROOM_END - 12, 8 do
		d += 1
		mk(LaneF, "Dash_" .. d, CX - 1, z, CX + 1, z + 4, 0.2, 0.2, pal.floorB, { nocollide = true })
	end
end

-- ---------------------------------------------------------------- walls
local pilasterSegs = {}
local function wallRunIn(parent, name, axis, f, sgn, a0, a1, d0, d1, c0, c1, solids)
	local fo = folder(parent, name)
	WK.wallRun(K, { parent = fo, prefix = "", axis = axis, f = f, sgn = sgn, r = WALL_R, a0 = a0, a1 = a1, decA0 = d0, decA1 = d1, capA0 = c0, capA1 = c1, pal = pal, solids = solids or {}, double = false })
	return fo
end
local function guard(name, x0, z0, x1, z1, h)
	if x1 - x0 > 0 and z1 - z0 > 0 then mk(Guards, name, x0, z0, x1, z1, 0, h or GUARD_H, pal.wallA, { invisible = true, blocker = true }) end
end
local function planterSegs(a0, a1)
	local segs, at = {}, a0
	for m = math.ceil((a0 - 22) / 48), math.floor((a1 - 4 - 22) / 48) do
		local p = 22 + 48 * m
		if p >= a0 and p + 4 <= a1 then
			if p > at then table.insert(segs, { at, p }) end
			at = p + 4
		end
	end
	if a1 > at then table.insert(segs, { at, a1 }) end
	return segs
end
local nicheCols = {}
do
	local pils = FK.pilasters(g + 33, g + 195)
	for _, uT in ipairs({ 56, 152 }) do
		local k = math.floor((g + uT) / 8)
		for _ = 1, 3 do
			local hit = false
			for _, p in ipairs(pils) do if 8 * k < p + 4 and 8 * k + 8 > p then hit = true end end
			if not hit then break end
			k += 1
		end
		table.insert(nicheCols, k)
	end
end
local nBand = 0
local function band(axis, f, sgn, a0, a1, cutsExtra)
	local cuts = {}
	for _, p in ipairs(FK.pilasters(a0, a1)) do table.insert(cuts, { p, p + 4 }) end
	for _, c in ipairs(cutsExtra or {}) do if c[1] >= a0 and c[2] <= a1 then table.insert(cuts, { c[1], c[2] }) end end
	table.sort(cuts, function(x, y) return x[1] < y[1] end)
	local at = a0
	local function seg(s0, s1)
		s0 += 1
		if s0 % 8 == 0 then s0 += 1 end
		s1 -= 1
		if s1 % 8 == 0 then s1 -= 1 end
		if s1 - s0 >= 2 then
			nBand += 1
			local p0, p1 = f - sgn * 0.5, f + sgn * 1.5
			if p0 > p1 then p0, p1 = p1, p0 end
			F.box(Bands, "WBand_" .. nBand, p0, p1, 9, 11, s0, s1, "wallC", ZN)
		end
	end
	for _, c in ipairs(cuts) do seg(at, c[1]); at = math.max(at, c[2]) end
	seg(at, a1)
end
local function nicheCutsOf(a0, a1)
	local out = {}
	for _, k in ipairs(nicheCols) do if 8 * k >= a0 and 8 * k + 8 <= a1 then table.insert(out, { 8 * k, 8 * k + 8 }) end end
	return out
end

-- ---------------------------------------------------------------- zone 7's recipes (FillKit's tables stop at zone 6; every line: a0 a1 y0 y1 d0 d1 role [N])
local R7 = {
	-- shoulder props on the planter (Y 1), depth 2..4 from the wall face
	bones = { L = 7, text = "0 4 1 2 3 4 mass\n1 2 1 4 2 3 x1\n3 4 1 4 2 3 mass\n4 7 1 3 3 4 x1\n5 6 3 4 3 4 mass" },
	rocks = { L = 5, text = "0 4 1 3 2 4 x2\n1 3 3 5 2 4 x2\n2 3 5 6 2 3 pop" },
	TA = "1 3 29 34 -1 1 x2\n-1 5 34 37 -3 3 leaf\n0 4 37 39 -2 2 leaf2", -- cap toppers: a fern stack, a bone spike
	TB = "1 3 29 36 -1 1 mass\n1 3 36 38 0 1 x1",
	NICHE_ITEM = "3 5 2 5 1 2 mass\n3 5 5 7 1 2 pop N",
	CROWN = "2 6 0 3 2 6 x2\n3 5 3 8 3 5 mass\n3 5 8 10 3 5 pop N",
}
-- hero A: the ribcage arch over the bay. p = along u from the bay's middle, q = depth into the bay (a ground tier stops at q 13: 3 short of the back wall).
local function ribcage()
	local rows = { { 11, 13, 0, 18 }, { 10, 12, 18, 30 }, { 8, 11, 30, 40 }, { 1, 3, 0, 18 }, { 2, 4, 18, 30 }, { 3, 6, 30, 40 }, { 5, 10, 40, 48 }, { 6, 9, 48, 56 } }
	local out = {}
	for ri, c in ipairs({ -8, -4, 0, 4, 8 }) do
		for k, r in ipairs(rows) do
			table.insert(out, ("%d %d %d %d %d %d %s"):format(c - 1, c + 1, r[3], r[4], r[1], r[2], ((k + ri) % 2 == 0) and "mass" or "x1"))
		end
	end
	table.insert(out, "-10 10 56 58 6 9 mass") -- the spine along the apex
	return table.concat(out, "\n")
end
local HEROA = ribcage()
-- hero B: the stepped skull cliff, 72 tall. p = along u from u 160, q = away from the lane from abs(v) 60. The front (the -p face) looks at the gate.
local HEROB = [[
-16 16 -1 16 0 32 x1
-12 12 16 28 4 28 mass
-14 14 28 56 2 30 mass
-14 14 56 62 2 30 x1
-10 10 62 70 6 26 x1
-5 5 70 72 11 21 mass
-15 -14 43 53 5 13 trim
-15 -14 43 53 19 27 trim
-16 -15 45 51 7 11 pop N
-16 -15 45 51 21 25 pop N
-15 -14 36 41 14 18 trim
-13 -12 19 25 6 8 x1
-13 -12 19 25 10 12 x1
-13 -12 19 25 14 16 x1
-13 -12 19 25 18 20 x1
-13 -12 19 25 22 24 x1]]
-- the zone's scatter plates: A = fern ground, B = an amber bit
local SCATTER = { "floorC", "pop" }

-- ---------------------------------------------------------------- the throat's walls, return walls, room walls, bay (left)
local info = { walls = {} }
local propPlans = {}
local propFern, propPool, propBone, propRock = 0, 0, 0, 0
local SIDES = {}
for _, s in ipairs({ -1, 1 }) do
	local sfx = (s < 0) and "L" or "R"
	local sg = (s < 0) and 1 or -1
	local function fx(x) return (s < 0) and x or FLIP - x end
	local function mr(a, b) if s < 0 then return a, b end return FLIP - b, FLIP - a end
	local hasBay = (s < 0) == bayLeft
	local roomF = fx(XL)
	SIDES[sfx] = { s = s, sg = sg, roomF = roomF, hasBay = hasBay }
	-- throat
	local tfo = wallRunIn(Walls, "Throat_" .. sfx, "z", fx(TL), sg, g + 3, g + THROAT - 2, g + 3, g + THROAT - 2, g + 3, g + THROAT - 2)
	for _, pil in ipairs(tfo:GetChildren()) do
		if pil.Name:find("^Pilaster") and pil.Size.X > 2.5 then
			local x0, x1 = pil.Position.X - pil.Size.X / 2, pil.Position.X + pil.Size.X / 2
			if sg > 0 then x1 = x0 + 2 else x0 = x1 - 2 end
			pil.Size = Vector3.new(2, pil.Size.Y, pil.Size.Z)
			pil.Position = Vector3.new((x0 + x1) / 2, pil.Position.Y, pil.Position.Z)
		end
	end
	band("z", fx(TL), sg, g + 3, g + THROAT - 2)
	local gx0, gx1 = mr(TL, TL + 2)
	guard("Throat_" .. sfx, gx0, g + 3, gx1, g + THROAT)
	-- return wall at u = 30
	do
		local a0, a1 = mr(XL - 2, TL)
		local d0, d1 = mr(XL, TL)
		wallRunIn(Walls, "Return_" .. sfx, "x", g + THROAT, 1, a0, a1, d0, d1, a0, a1)
		guard("Return_" .. sfx, d0, g + THROAT, d1, g + THROAT + 2)
	end
	-- room wall, split at the bay
	local runs
	if hasBay then
		runs = { { "A", g + THROAT, g + BAY_Z0, g + THROAT + 3, g + BAY_Z0, g + THROAT + 3, g + BAY_Z0 },
			{ "B", g + BAY_Z1, g + REG.ROOM_END - 2, g + BAY_Z1, g + REG.ROOM_END - 5, g + BAY_Z1, g + REG.ROOM_END - 5 } }
	else
		runs = { { "", g + THROAT, g + REG.ROOM_END - 2, g + THROAT + 3, g + REG.ROOM_END - 5, g + THROAT + 3, g + REG.ROOM_END - 5 } }
	end
	pilasterSegs[sfx] = {}
	for _, r in ipairs(runs) do
		local nsol = {}
		for _, c in ipairs(nicheCutsOf(r[4], r[5])) do
			local x0, x1 = roomF, roomF + sg
			if x0 > x1 then x0, x1 = x1, x0 end
			table.insert(nsol, { x0 = x0, x1 = x1, z0 = c[1], z1 = c[2], y0 = 2, y1 = 18 })
		end
		wallRunIn(Walls, "Room_" .. sfx .. r[1], "z", roomF, sg, r[2], r[3], r[4], r[5], r[6], r[7], nsol)
		band("z", roomF, sg, r[4], r[5], nicheCutsOf(r[4], r[5]))
		local px0, px1 = mr(XL, XL + 2)
		guard("Room_" .. sfx .. r[1], px0, math.max(r[2], g + THROAT + 2), px1, math.min(r[3], g + REG.ROOM_END - 4))
		for _, seg in ipairs(planterSegs(r[4], r[5])) do table.insert(pilasterSegs[sfx], seg) end
	end
	-- the landmark bay (left) with hero A
	if hasBay then
		local bx = XL - BAY_X
		wallRunIn(Walls, "BayBack_" .. sfx, "z", fx(bx), sg, g + BAY_Z0 - 2, g + BAY_Z1 + 2, g + BAY_Z0 + 3, g + BAY_Z1 - 3, g + BAY_Z0 - 2, g + BAY_Z1 + 2)
		band("z", fx(bx), sg, g + BAY_Z0 + 3, g + BAY_Z1 - 3)
		local a0, a1 = mr(bx, XL - 2)
		local d0, d1 = mr(bx + 3, XL - 2)
		wallRunIn(Walls, "BaySideA_" .. sfx, "x", g + BAY_Z0, 1, a0, a1, d0, d1, d0, d1)
		wallRunIn(Walls, "BaySideB_" .. sfx, "x", g + BAY_Z1, -1, a0, a1, d0, d1, d0, d1)
		local m0, m1 = mr(XL - 2, XL)
		mk(Guards, "BayMouth_" .. sfx, m0, g + BAY_Z0, m1, g + BAY_Z1, 0, 40, pal.wallA, { invisible = true, blocker = true })
		local zc = g + BAY_MID
		F.place(LandF, "Hero", HEROA, ZN, function(r)
			local q1 = (r.y0 == 0 and r.d1 > 13) and 13 or r.d1
			return XL - q1, XL - r.d0, r.y0, r.y1, zc + r.a0, zc + r.a1
		end, { shadow = true })
		local height = -1e9
		for _, d in ipairs(LandF:GetChildren()) do if d:IsA("BasePart") then height = math.max(height, top(d)) end end
		LandF:SetAttribute("Kind", "ribcage arch")
		LandF:SetAttribute("Height", height)
		info.heroA = height
	end
	if not hasBay then -- hero B behind the far wall: p along u from u 160, q away from the lane from abs(v) 60
		local zc = g + 160
		F.place(HeroB, "HeroB", HEROB, ZN, function(r)
			return CX + 60 + r.d0, CX + 60 + r.d1, r.y0, r.y1, zc + r.a0, zc + r.a1
		end, { shadow = true })
		local height = -1e9
		for _, d in ipairs(HeroB:GetChildren()) do if d:IsA("BasePart") then height = math.max(height, top(d)) end end
		HeroB:SetAttribute("Kind", "skull cliff")
		HeroB:SetAttribute("Height", height)
		info.heroB = height
	end
	-- shoulder props: slots along this wall; odd zones mirror the whole room (the left list on the right wall)
	do
		local useLeft = (s < 0) ~= (ZN % 2 == 1)
		local order = useLeft and { "F", "B", "P", "F", "R", "F", "B", "P", "F", "R", "F", "B", "P" } or { "R", "F", "P", "B", "F", "R", "F", "P", "B", "F", "F", "P", "R" }
		local centres = {}
		for i = 0, #order - 1 do centres[i + 1] = (useLeft and 38 or 44) + 12 * i end
		local Lof = { F = 6, B = R7.bones.L, P = 9, R = R7.rocks.L }
		local avoid = {}
		for _, k in ipairs(nicheCols) do table.insert(avoid, { 8 * k - g, 8 * k + 8 - g }) end
		local placed, st = FK.plan(g, centres, order, Lof, hasBay, avoid)
		local function Xd(d) return roomF + sg * d end
		for _, pl in ipairs(placed) do
			local u0 = pl.u0
			local Zc = g + u0 + Lof[pl.id] / 2
			if pl.id == "F" then
				propFern += 1
				local tag = ("Fern_%s_%d"):format(sfx, pl.slot)
				F.mesh(Props, tag .. "_Stem", "Trunk_Curve", Xd(3), 1, Zc, 2, 6, 3, (propFern % 2) * 180, Dz.stem, ZN, {})
				F.mesh(Props, tag .. "_Frond", "Frond_Fan", Xd(4.5), 6.4, Zc, 8, 3, 8, 90 * (propFern % 4), Dz.fern, ZN, { double = true, amb = F.sway(Vector3.new(Xd(3), 7, Zc), Vector3.new(0, 0, 1), 5, 2.6 + (propFern % 3) * 0.4) })
				F.mesh(Props, tag .. "_Low", "Frond_Fan", Xd(4), 1, Zc, 5, 2, 5, 45 + 90 * (propFern % 4), Dz.fern2, ZN, { double = true })
			elseif pl.id == "B" then
				propBone += 1
				F.place(Props, ("Bones_%s_%d"):format(sfx, pl.slot), R7.bones.text, ZN, FK.wallMap("z", roomF, sg, g + u0, 0), {})
			elseif pl.id == "R" then
				propRock += 1
				F.place(Props, ("Rocks_%s_%d"):format(sfx, pl.slot), R7.rocks.text, ZN, FK.wallMap("z", roomF, sg, g + u0, 0), { collide = true })
			else -- a tar pool: a flat plate with two amber Neon cubes and a bone, d 4.5..9, 7 along
				propPool += 1
				local tag = ("Pool_%s_%d"):format(sfx, pl.slot)
				local za = g + u0 + 1
				local dx0, dx1 = Xd(4.5), Xd(9)
				if dx0 > dx1 then dx0, dx1 = dx1, dx0 end
				F.plate(Props, tag .. "_Tar", dx0, dx1, za, za + 7, Dz.pool, ZN)
				local function xr(d0, d1) local a, b = Xd(d0), Xd(d1) if a > b then a, b = b, a end return a, b end
				local ax0, ax1 = xr(5, 6)
				F.box(Props, tag .. "_AmberA", ax0, ax1, 0.2, 1.2, za + 2, za + 3, Dz.amber, ZN, { N = true })
				ax0, ax1 = xr(7, 8)
				F.box(Props, tag .. "_AmberB", ax0, ax1, 0.2, 1.2, za + 4, za + 5, Dz.amber, ZN, { N = true })
				ax0, ax1 = xr(8, 9)
				F.box(Props, tag .. "_Bone", ax0, ax1, 0.2, 1.2, za + 1, za + 3, Dz.bone, ZN, {})
				-- keep-out: the plate and 2 studs round it (the shoulder band is 4 from the wall; the roam area starts there)
				local bx0, bx1 = Xd(2.5), Xd(11)
				if bx0 > bx1 then bx0, bx1 = bx1, bx0 end
				local b = mk(Blocks, tag .. "_Block", bx0, za - 2, bx1, za + 9, 0, 4, pal.wallA, { invisible = true, nocollide = true, noshadow = true })
				b.CanCollide = false
				b:SetAttribute("Zone", ZN)
				CollectionService:AddTag(b, ZC.ROAM_BLOCK_TAG)
			end
		end
		table.insert(propPlans, ("%s: %d slots, %d placed, %d moved, %d dropped"):format(sfx, st.slots, st.placed, st.moved, st.dropped))
	end
	-- toppers on the cap, in the gaps between merlons: left wall gaps 8k = 0 mod 32, right 16 mod 32, TA / TB alternating
	do
		local ph, idx = (s < 0) and 0 or 16, (s < 0) and 0 or 1
		for k = math.ceil((g + 33) / 8), math.floor((g + 190) / 8) do
			local z = 8 * k
			if z % 32 == ph then
				local u = z - g
				if not (hasBay and u + 4 > 93 and u < 137) then
					local kind = (idx % 2 == 0) and "TA" or "TB"
					idx += 1
					F.place(Toppers, ("%s_%s_%d"):format(kind, sfx, k), R7[kind], ZN, FK.wallMap("z", roomF, sg, z, 0), {})
				end
			end
		end
	end
	-- hangers in the empty drip slots
	do
		local c = 0
		for k = math.ceil((g + 31) / 8), math.floor((g + 189) / 8) do
			if k % 4 == 3 and c < 11 then
				local a0, a1 = 8 * k + 2, 8 * k + 6
				local u0 = a0 - g
				local skip = hasBay and u0 + 4 > 101 and u0 < 129
				for _, nk in ipairs(nicheCols) do if a0 < 8 * nk + 8 and a1 > 8 * nk then skip = true end end
				if not skip then
					c += 1
					F.place(Hangers, ("H_%s_%d"):format(sfx, k), FK.HANGER[1], ZN, FK.wallMap("z", roomF, sg, a0, 0), {})
				end
			end
		end
	end
	-- niches
	for i, k in ipairs(nicheCols) do
		local mp = FK.wallMap("z", roomF, sg, 8 * k, 0)
		F.place(Niches, ("N%d_%s"):format(i, sfx), FK.NICHE_SHELL, ZN, mp, {})
		F.place(Niches, ("NI%d_%s"):format(i, sfx), R7.NICHE_ITEM, ZN, mp, {})
	end
	-- shoulder: a low planter strip between the pilasters
	local px0, px1 = mr(XL + 2, XL + 2 + SHOULDER_W)
	for i, seg in ipairs(pilasterSegs[sfx]) do
		mk(Shoulder, ("Planter_%s%d"):format(sfx, i), px0, seg[1], px1, seg[2], 0, 1, pal.wallB)
	end
end

-- ---------------------------------------------------------------- floor fill: lane edge strips, gate thresholds, scatter plates
do
	local uEnd = REG.ROOM_END - 4
	F.box(FloorFill, "EdgeL", LANE0, LANE0 + 2, 0.2, 0.32, g + THROAT, g + uEnd, "shared.laneEdge", ZN)
	F.box(FloorFill, "EdgeR", LANE1 - 2, LANE1, 0.2, 0.32, g + THROAT, g + uEnd, "shared.laneEdge", ZN)
	local STOMP = require(RS.Shared.Config).Hazards.STOMP
	for i, ca in ipairs({ "z.floorA", "z.floorB", "z.floorA" }) do -- you step over zone 7's colours as you enter it (cut where Big Stomp's first print lies on the lane: its own square)
		local za = g - 3 + 2 * (i - 1)
		local xs = { { LANE0, LANE1 } }
		for k = 1, STOMP.prints do
			local pz0, pz1 = g + REG.THROAT_LEN / 2 - STOMP.ALONG[k] - STOMP.print_along / 2, g + REG.THROAT_LEN / 2 - STOMP.ALONG[k] + STOMP.print_along / 2
			local px0, px1 = CX + STOMP.ACROSS[k] - STOMP.print_across / 2, CX + STOMP.ACROSS[k] + STOMP.print_across / 2
			if pz1 > za and pz0 < za + 2 then
				local nx = {}
				for _, r in ipairs(xs) do
					if px1 <= r[1] or px0 >= r[2] then table.insert(nx, r)
					else
						if px0 > r[1] then table.insert(nx, { r[1], px0 }) end
						if px1 < r[2] then table.insert(nx, { px1, r[2] }) end
					end
				end
				xs = nx
			end
		end
		for j, r in ipairs(xs) do F.box(FloorFill, ("Threshold_%d_%d"):format(i, j), r[1], r[2], 0.2, 0.32, za, za + 2, ca, ZN) end
	end
	for i = 1, 10 do
		local z = g + 40 + 15 * i
		local ax = CX + ((i % 2 == 1) and -1 or 1) * (22 + (7 * i) % 18)
		F.box(FloorFill, "ScatA_" .. i, ax, ax + 2, 0, 0.2, z, z + 2, SCATTER[1], ZN)
		F.box(FloorFill, "ScatB_" .. i, ax + 1, ax + 2, 0, 0.2 + 0.0, z + 2, z + 3, SCATTER[2], ZN)
	end
end

-- ---------------------------------------------------------------- ground cover (ferns and tufts on the floor, never nearer the lane than abs(v) 21; roamers walk through them)
do
	local Gc = folder(R, "Ground")
	local nf = 0
	for i = 1, 10 do
		local u = 44 + 15 * i
		local v = ((i % 2 == 1) and -1 or 1) * (24 + (9 * i) % 15)
		if not (u > 96 and u < 132 and v < 0) then -- the bay's mouth side stays plain
			nf += 1
			F.mesh(Gc, "FernLow" .. nf, "Frond_Fan", CX + v, 0, g + u, 6, 2, 6, 53 * i % 360, (i % 2 == 0) and Dz.fern or Dz.fern2, ZN, { double = true })
		end
	end
	for i = 1, 12 do
		local u = 40 + 13 * i
		local v = ((i % 2 == 1) and 1 or -1) * (23 + (11 * i) % 17)
		if u + 1 <= 196 then F.mesh(Gc, "Tuft" .. i, "Tuft", CX + v, 0, g + u, 2, 1.5, 2, 70 * i % 360, Dz.fern2, ZN, { double = true }) end
	end
end

-- ---------------------------------------------------------------- mountains behind the walls: stepped fern hills (studded Block tiers, never meshes)
do
	local MT = { { 6, 40, 56 }, { 54, 30, 64 }, { 100, 36, 60 }, { 150, 40, 64 } }
	for mi, m in ipairs(MT) do
		for _, sk in ipairs({ "L", "R" }) do
			local hasBay = SIDES[sk].hasBay
			if not (hasBay and m[1] < BAY_Z1 and m[1] + m[2] > BAY_Z0) and not (not hasBay and m[1] < 178 and m[1] + m[2] > 142) then
				local bx0, bx1 = MX0, MX1
				if sk == "R" then bx0, bx1 = FLIP - MX1, FLIP - MX0 end
				local cx, cz = (bx0 + bx1) / 2, g + m[1] + m[2] / 2
				F.stepHill(Mound, ("Hill%d%s"):format(mi, sk), cx, -1, cz, 40, m[3] + 1, m[2], (sk == "L") and 0 or 180, (mi % 2 == 1) and ("z.floorB") or "leaf", ZN, { tiers = 2, vis = 32, top = { 0.6, 0.7 }, family = "zone" })
			end
		end
	end
end

-- ---------------------------------------------------------------- the roam area: one invisible box, sized from Config only
do
	local hx = REG.ROAM_HALF_WIDTH
	local zl = REG.ROAM_ALONG_MAX - REG.ROAM_ALONG_MIN
	local box = Instance.new("Part")
	box.Name = "RoamArea"
	box.Anchored = true
	box.Size = Vector3.new(2 * hx, 2, zl)
	box.Position = Vector3.new(CX, 1, g + (REG.ROAM_ALONG_MIN + REG.ROAM_ALONG_MAX) / 2)
	box.Transparency = 1
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	box.CastShadow = false
	box:SetAttribute("Zone", ZN)
	box.Parent = R
	CollectionService:AddTag(box, ZC.ROAM_AREA_TAG)
end

-- ---------------------------------------------------------------- the gate into zone 7 (the standard arch (towers 8 x 8 x 40 banded in the entered zone's colours, lintel, five teeth, a bone crown on each tower), BROKEN open from inside: see below)
-- 2026-12-03 (builder-z7fix, on the manager's word: "the gate is not broken at all. we need that broken"): the arch is the one the wall burst through from inside. Left tower broken off
-- at Y 24..30 (stepped, no crown), right tower full height with two bitten corners and a slipped (tilted) crown, the lintel snapped (Lintel_2..6 gone, Lintel_1 tilted, Lintel_7 half),
-- two teeth left (Tooth_5 broken short), ink cracks up the faces that look toward zone 6 (-Z) and the room (+Z). The opening stays X 188..224 and clear from Y 0 to 12 (nothing hangs lower than 12).
-- The rubble is BuildLaneEnd.lua's (ServerStorage.FlagWorld.ZONE7.GateRubble); the wall edges' break line is Z6GateEnds'.
do
	local Gt = Instance.new("Model")
	Gt.Name = "Gate"
	Gt:SetAttribute("ZoneId", ZN)
	Gt:SetAttribute("OpeningCenterX", CX)
	Gt:SetAttribute("Broken", true)
	Gt.Parent = R
	local Z0, Z1, ZM = g - 5, g + 3, g - 1 -- the towers' depth 1431..1439 and its middle: a tower is four 4 x 4 quarters (n = zone 6 side, f = room side; a = low X, b = high X)
	local function tierCol(i) return (i % 2 == 0) and pal.floorA or pal.floorB end
	for ti, t in ipairs({ { 180, 188 }, { 224, 232 } }) do
		local side = (ti == 1) and "Left" or "Right"
		local xm = (t[1] + t[2]) / 2
		local Q = { an = { t[1], xm, Z0, ZM }, bn = { xm, t[2], Z0, ZM }, af = { t[1], xm, ZM, Z1 }, bf = { xm, t[2], ZM, Z1 } }
		local function quarter(q, y0, y1, col, tag) -- a block of one quarter, Y y0..y1
			local r = Q[q]
			mk(Gt, ("Tower%s_%s_%s"):format(side, tag, q), r[1], r[3], r[2], r[4], y0, y1 - y0, col)
		end
		-- zone 6's closed room floor runs to g - 2 under the towers' first 3 studs: the base tier starts ON it (Y 0..4) and a foot (Y -1..0) fills only what lies past that floor, so no two bottom faces or sides coincide
		mk(Gt, ("Tower%s_0"):format(side), t[1], Z0, t[2], Z1, 0, 4, pal.floorA)
		mk(Gt, ("Tower%s_Foot"):format(side), t[1], g - 2, t[2], Z1, -1, 1, pal.floorA)
		local full = (ti == 1) and 5 or 7 -- whole tiers that stand: left to Y 24, right to Y 32
		for i = 1, full do
			mk(Gt, ("Tower%s_%d"):format(side, i), t[1], Z0, t[2], Z1, 4 * i, 4, tierCol(i))
		end
		if ti == 1 then
			-- the broken-off left tower: a stepped, jagged top of 2 and 4 stud blocks between Y 24 and 30, no crown, no merlons
			quarter("an", 24, 28, tierCol(6), "6")
			quarter("bn", 24, 26, tierCol(6), "6")
			quarter("af", 24, 28, tierCol(6), "6")
			quarter("af", 28, 30, tierCol(7), "7")
			mk(Gt, "TowerLeft_Chunk", 184, Z1 - 2, 186, Z1, 24, 2, pal.floorB) -- a stub on the broken top (x 184..186, the room-side 2 studs)
		else
			-- the right tower stays full height with two bitten corners: tier 8 loses the (low X, zone 6 side) quarter, tier 9 loses it and the (high X, room side) one; two merlons left
			for _, q in ipairs({ "bn", "af", "bf" }) do quarter(q, 32, 36, tierCol(8), "8") end
			for _, q in ipairs({ "bn", "af" }) do quarter(q, 36, 40, tierCol(9), "9") end
			mk(Gt, "TowerRight_Merlon_bn", 230, Z0, 232, Z0 + 2, TOWER_H, 2, pal.capB)
			mk(Gt, "TowerRight_Merlon_af", 224, g + 1, 226, g + 3, TOWER_H, 2, pal.capB)
		end
	end
	-- the lintel snapped: the two outer pieces each side stay. Nothing may hang below Y 12 (the opening's clear height): Lintel_1 is turned 12 degrees with its low corner ON Y 12 (centre 12 + 2cos + 2sin),
	-- Lintel_7 lost its top half (Y 12..14), Lintel_0 and Lintel_8 are as built
	mk(Gt, "Lintel_0", LANE0, g - 2, LANE0 + 4, g, 12, 4, tierCol(1))
	do
		local th = math.rad(12)
		local p = mk(Gt, "Lintel_1", LANE0 + 4, g - 2, LANE0 + 8, g, 12, 4, tierCol(2))
		p.CFrame = CFrame.new(LANE0 + 6, 12 + 2 * math.cos(th) + 2 * math.sin(th) + 0.02, g - 1) * CFrame.Angles(0, 0, -th) -- the gap-side end dips (clockwise seen from zone 6), its low corner 0.02 above Y 12
	end
	mk(Gt, "Lintel_7", LANE0 + 28, g - 2, LANE0 + 32, g, 12, 2, tierCol(2))
	mk(Gt, "Lintel_8", LANE0 + 32, g - 2, LANE0 + 36, g, 12, 4, tierCol(1))
	F.box(Gt, "Tooth_1", 188, 192, 16, 18, g - 2, g, "wallC", ZN)
	F.box(Gt, "Tooth_5", 220, 224, 16, 17, g - 2, g, "wallC", ZN) -- broken short
	-- the right tower's crown slid: the whole crown turned 14 degrees about the tower top's middle (rigid, so it stays one crown). The left tower has none
	do
		local t = { 224, 232 }
		F.place(Gt, "Crown2", R7.CROWN, ZN, function(r) return t[1] + r.a0, t[1] + r.a1, TOWER_H + r.y0, TOWER_H + r.y1, g - 5 + r.d0, g - 5 + r.d1 end, {})
		local pivot = CFrame.new((t[1] + t[2]) / 2, TOWER_H, g - 1)
		local rot = pivot * CFrame.Angles(0, 0, math.rad(-14)) * pivot:Inverse()
		for _, d in ipairs(Gt:GetChildren()) do
			if d:IsA("BasePart") and d.Name:find("^Crown2_") then d.CFrame = rot * d.CFrame end
		end
	end
	-- the cracks: ink slabs 2 wide, 4 tall, each shifted a stud from the one below so they join (areas abut, never overlap: the rule of BuildZone7Tease's Cracks); 1 stud deep, the back face ON the tower face
	-- (the opposite facing: a hidden contact face), the front face 1 stud proud. n = the face that looks at zone 6 (z 1430..1431), f = the face that looks at the room (z 1439..1440).
	-- The room-side cracks stay where the throat walls (X 185..187 / 225..227, cells 1 proud, from Z 1439) leave the tower's face free.
	do
		local Cr = Instance.new("Folder")
		Cr.Name = "Cracks"
		Cr.Parent = Gt
		local ink = C.ink
		local CRACKS = {
			{ "n", 183, 185, 4, 8 }, { "n", 184, 186, 8, 12 }, { "n", 183, 185, 12, 16 }, { "n", 182, 184, 16, 20 }, { "n", 181, 183, 20, 24 }, { "n", 185, 188, 13, 15 }, -- left tower, zone 6 side
			{ "n", 227, 229, 6, 10 }, { "n", 228, 230, 10, 14 }, { "n", 227, 229, 14, 18 }, { "n", 226, 228, 18, 22 }, { "n", 227, 229, 22, 26 }, { "n", 228, 230, 26, 30 }, -- right tower, zone 6 side
			{ "n", 229, 232, 15, 17 }, { "n", 224, 226, 19, 21 },
			{ "f", 181, 183, 10, 14 }, { "f", 182, 184, 14, 18 }, { "f", 181, 183, 18, 22 }, { "f", 180, 182, 22, 26 }, -- left tower, room side
			{ "f", 229, 231, 16, 20 }, { "f", 228, 230, 20, 24 }, { "f", 229, 231, 24, 28 }, { "f", 230, 232, 28, 32 }, { "f", 229, 231, 32, 36 }, -- right tower, room side
		}
		for i, c in ipairs(CRACKS) do
			local z0, z1 = Z0 - 1, Z0
			if c[1] == "f" then z0, z1 = Z1, Z1 + 1 end
			local p = mk(Cr, ("Crack_%s_%02d"):format(c[1], i), c[2], z0, c[3], z1, c[4], c[5] - c[4], ink, { nocollide = true })
			p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
		end
	end
end

-- ---------------------------------------------------------------- report
R:SetAttribute("M75Built", true)
local after = partsOf(R)
local ntri = 0
do
	local boxes = 0
	for _, d in ipairs(R:GetDescendants()) do
		if d:IsA("BasePart") and not d:GetAttribute("HFB_Kit") then boxes += 1 end
	end
	ntri = ks.tris + boxes * 12
	R:SetAttribute("Triangles", ntri)
end
local byPiece = {}
for k, v in pairs(ks.byPiece) do table.insert(byPiece, ("%s %d"):format(k, v)) end
table.sort(byPiece)
log(("BuildZone7: Region parts %d (floor %d, walls %d, props %d, hero A %d, hero B %d, mountains %d, gate %d), kit %d (%s), triangles about %d"):format(after, partsOf(Floor), partsOf(Walls), partsOf(Props), partsOf(LandF), partsOf(HeroB), partsOf(Mound), partsOf(R.Gate), ks.inst, table.concat(byPiece, ", "), ntri))
log(("BuildZone7: props: %d ferns, %d pools, %d bone piles, %d rock piles; slots %s; neon %d; lights %d"):format(propFern, propPool, propBone, propRock, table.concat(propPlans, " | "), neonOf(R), ks.lights))
check(("Region parts %d <= 1000 (BuildZones' per-zone budget)"):format(after), after <= 1000)
check(("triangles about %d <= 55,000 (a zone room, m6-plan Budget)"):format(ntri), ntri <= 55000)
check(("Neon %d <= %d"):format(neonOf(R), FK.NEON_CAP), neonOf(R) <= FK.NEON_CAP)
check(("hero A %g tall (56 to 58), hero B %g tall (72)"):format(info.heroA or -1, info.heroB or -1), info.heroA and info.heroA >= 56 and info.heroA <= 58 and info.heroB == 72)
local bad, nb = F.kitFlat()
check(("KITFLAT: %d flat plates, no two overlap in area"):format(nb), #bad == 0, table.concat(bad, ",", 1, math.min(#bad, 3)))
-- z-fight, pre-directive: the Region moved into Workspace for the scan only (zone 6's end wall is still in place then: its pairs are not counted; WorldZ7 scans the real shown world)
R.Parent = workspace
local zf, nboxes, nskip = WK.zfight(0.1)
R.Parent = Fw
local mine = 0
for i, pr in ipairs(zf) do
	local a, b = pr[1]:GetFullName(), pr[2]:GetFullName()
	local function released(n) return n:find("Zones.Z6.Region.Walls.End", 1, true) or n:find("Zones.Z6.Region.Guards.End", 1, true) or n:find("Skyline.BigBag", 1, true) end
	if not (released(a) or released(b)) then
		mine += 1
		if mine <= 20 then log(("BuildZone7: ZFIGHT %s <-> %s (%s)"):format(a, b, pr[3])) end
	end
end
check(("ZFIGHT (%d boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing (zone 6's old end wall and the Big Bag's unshifted hills excluded: the directives move them; WorldZ7 scans the shown world)"):format(nboxes, nskip, mine), mine == 0)
check("no Baseplate", workspace:FindFirstChild("Baseplate") == nil)
check("nothing of zone 7 left in Workspace", workspace:FindFirstChild("FlagWorld") == nil)
log(("BuildZone7: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
workspace:SetAttribute("HFB_BuildZone7Log", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildZone7Log", "ERROR " .. tostring(err))
	print("BuildZone7: ERROR " .. tostring(err))
	error("BuildZone7 failed: " .. tostring(err), 0)
end

-- REL75-WORLD-1: leave the place in its saved state (every Live = true flag's world shown, as a player's server makes it)
require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua")
