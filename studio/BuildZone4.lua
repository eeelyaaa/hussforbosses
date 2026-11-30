if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-B-Z4 (builder, 2026-11-30): zone 4 Ice Blocks redecorated to requirements/m6-map-build-spec.md 3.4 and 3.6 (direction A: studs stay on everything built; what grows, flows or hangs is a
-- round kit mesh cloned from ServerStorage.KitScratch; critters, sway and snow are tagged for Controllers/Ambient). The layout is untouched: floor, lane, kerbs, walls, the guards, the roam box,
-- the pads, the hazard way, the snow fort stay as BuildZones made them. Same method and file shape as BuildZone4.lua.
-- Run order: ... BuildZones.lua -> BuildZone4.lua (this; re-runnable on its own: it clears what it made and the M5 fill it replaces, then builds again).
--   require(game.ServerStorage.DevSync:Clone()).run("BuildZone4.lua")
-- Zone 4 is EVEN: the bay (the snow fort) is on the RIGHT wall, the ice spire (hero B) behind the left. Signatures: the igloo camp (SA, bay side u 62) and the ice arch over a frozen pond (SB, left u 96).
-- Removed (spec 3.4): the M5 shoulder slots (Props), toppers, hangers, scatter plates, the niche item boxes, the stepped mountains, the gate towers' crown boxes, the spire's four shard boxes.
-- Every colour is a role of Skins/brickbrawl/Dressing (fill.zones[4], kit.shared, zone4) or a Tokens colour: none lives here. Placement is deterministic (no random).
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Dressing")) then
	error("BuildZone4: ReplicatedStorage.Skins.brickbrawl.Tokens / Dressing missing; run the DevSync sync first", 0)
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
local K = WK.kit(StudLook, CollectionService)
local mk, folder = K.mk, K.folder
local Dz, Dkit, Dwater = Dr.zone4, Dr.kit, Dr.water
if not (Dz and Dkit and Dkit.meshes and Dkit.shared and Dwater and Dr.fill and Dr.fill.zones and Dr.fill.zones[4]) then
	error("BuildZone4: Dressing.zone4 / kit / water / fill missing in the place's synced Skins; run the DevSync sync first", 0)
end
local F = FK.new({ K = K, P = P, C = C, fill = Dr.fill, StudLook = StudLook, CollectionService = CollectionService, kit = Dkit })
local ks = F.kitStats

local lines = {}
local function log(s) print(s); table.insert(lines, s) end
local fails = 0
local function check(label, ok, detail)
	log(("BuildZone4: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end

local function main()
local ZN = 4
local REG = ZC.M5.REGION
local CX = ZC.LANE.origin.X
local HW = REG.ROOM_WIDTH / 2
local XL, XR = CX - HW, CX + HW
local g = ZC.M5.FALLBACK_AREA.GATE_FIRST + ZC.M5.FALLBACK_AREA.GATE_STEP * (ZN - 1) -- gate Z of zone 4 (u = studs past it)
local BAY_MID = (REG.ROOM_START + REG.ROOM_END) / 2
local THROAT = REG.THROAT_LEN
local TL = CX - 18 - 1 -- the throat wall's inner face (left)
local ROAM = REG.ROAM_HALF_WIDTH
local BAY_Z0, BAY_Z1 = BAY_MID - 12, BAY_MID + 12

local Zones = workspace:FindFirstChild("Zones")
local R = Zones and Zones:FindFirstChild("Z4") and Zones.Z4:FindFirstChild("Region")
if not R then error("BuildZone4: Workspace.Zones.Z4.Region missing; run BuildZones.lua first", 0) end
for _, nm in ipairs({ "Props", "Toppers", "Hangers", "Niches", "FloorFill", "Mountains", "Landmark", "HeroB", "Gate" }) do
	if not R:FindFirstChild(nm) then error("BuildZone4: Region." .. nm .. " missing; run BuildZones.lua first", 0) end
end
local before = partsOf(R)
if R:GetAttribute("M6Before") == nil then R:SetAttribute("M6Before", before) end

-- ---------------------------------------------------------------- clear: what this script made, and the M5 fill it replaces
local old = R:FindFirstChild("Dress")
if old then old:Destroy() end
for _, nm in ipairs({ "Props", "Toppers", "Hangers", "Mountains" }) do
	for _, d in ipairs(R[nm]:GetChildren()) do d:Destroy() end
end
for _, d in ipairs(R.FloorFill:GetChildren()) do if d.Name:find("^ScatA_") or d.Name:find("^ScatB_") then d:Destroy() end end
for _, d in ipairs(R.Niches:GetChildren()) do if d.Name:find("^NI") then d:Destroy() end end
for _, d in ipairs(R.Gate:GetChildren()) do if d.Name:find("^Crown") or d.Name:find("^Lantern") then d:Destroy() end end
for _, nm in ipairs({ "HeroB_2", "HeroB_3", "HeroB_4", "HeroB_5", "SpireA", "SpireB" }) do -- the spire's four shard boxes (and a previous run's crystals): two Crystal meshes replace them
	local d = R.HeroB:FindFirstChild(nm)
	if d then d:Destroy() end
end
local Dress = folder(R, "Dress")
local function sub(parent, name) return folder(parent, name) end

-- ---------------------------------------------------------------- frames
local SIDES = { L = { roomF = XL, sg = 1, hasBay = false }, R = { roomF = XR, sg = -1, hasBay = true } } -- zone 4 is even: the bay (the snow fort) is on the right
local pils = FK.pilasters(g + 33, g + 195) -- world Z of the pilasters
local nicheCols = {} -- as BuildZones: the 8-wide checker column holding u 56 and u 152
do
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
local moved, dropped, dropList, movedList = 0, 0, {}, {}
-- the pilaster rule (3.4): a piece whose footprint at d < 3.2 comes within 1 stud of a pilaster moves toward +a by the smallest whole number of studs that clears it, 5 at most,
-- else it is dropped. (TEAM CALL M6-BZ1-2, as zone 1: when +a does not fit, up to 8 studs toward -a before a drop.)
local function fit(z0, z1, d0, label)
	if d0 >= 3.2 then return 0 end
	for _, p in ipairs(pils) do
		if z0 < p + 5 and z1 > p - 1 then
			local plus, minus = math.ceil(p + 5 - z0), math.ceil(z1 - (p - 1))
			local dz
			if plus <= 5 then dz = plus end
			if minus <= 8 and (dz == nil or minus < plus) then dz = -minus end
			if dz == nil then dropped += 1; table.insert(dropList, label); return nil end
			moved += 1; table.insert(movedList, ("%s %+d"):format(label, dz))
			return dz
		end
	end
	return 0
end
local function ctx(sideKey, u0, len, rev)
	local sd = SIDES[sideKey]
	local c = { sd = sd, side = sideKey }
	function c.Z(a) return g + u0 + (rev and (len - a) or a) end
	function c.X(d) return sd.roomF + sd.sg * d end
	return c
end
local function cbox(c, parent, name, a0, a1, y0, y1, d0, d1, col, fl)
	fl = fl or {}
	local za, zb = c.Z(a0), c.Z(a1)
	if za > zb then za, zb = zb, za end
	local dz = fl.dz
	if dz == nil then dz = fit(za, zb, math.min(d0, d1), name) end
	if not dz then return nil end
	local xa, xb = c.X(d0), c.X(d1)
	if xa > xb then xa, xb = xb, xa end
	return F.box(parent, name, xa, xb, y0, y1, za + dz, zb + dz, col, ZN, fl)
end
-- a kit mesh centred on (a, d); sx, sz are the MESH's X and Z sizes (world X and Z at yaw 0, swapped at yaw 90)
local function cmesh(c, parent, name, piece, a, d, yb, sx, sy, sz, yaw, col, fl)
	fl = fl or {}
	local z = c.Z(a)
	local yr = math.rad(yaw or 0)
	local hz = (math.abs(sx * math.sin(yr)) + math.abs(sz * math.cos(yr))) / 2
	local hd = (math.abs(sx * math.cos(yr)) + math.abs(sz * math.sin(yr))) / 2
	local dz = fl.dz
	if dz == nil then dz = fit(z - hz, z + hz, d - hd, name) end
	if not dz then return nil end
	local X, Z = c.X(d), z + dz
	local f2 = {}
	for k, v in pairs(fl) do f2[k] = v end
	if fl.ambf then f2.amb = fl.ambf(X, Z) end
	return F.mesh(parent, name, piece, X, yb, Z, sx, sy, sz, yaw, col, ZN, f2)
end
-- a Cylinder or Ball: fl.axis "y" | "a" | "d"; Cylinder sx = length along the axis, sy = diameter
local function cround(c, parent, name, shape, a, d, y0, sx, sy, col, fl)
	fl = fl or {}
	local z = c.Z(a)
	local axis = fl.axis or "y"
	local hz, hd
	if shape == "Ball" then hz, hd = sx / 2, sx / 2
	elseif axis == "y" then hz, hd = sy / 2, sy / 2
	elseif axis == "a" then hz, hd = sx / 2, sy / 2
	else hz, hd = sy / 2, sx / 2 end
	local dz = fl.dz
	if dz == nil then dz = fit(z - hz, z + hz, d - hd, name) end
	if not dz then return nil end
	local f2 = {}
	for k, v in pairs(fl) do f2[k] = v end
	f2.axis = (axis == "a") and "z" or ((axis == "d") and "x" or "y")
	if fl.ambf then f2.amb = fl.ambf(c.X(d), z + dz) end
	return F.round(parent, name, shape, c.X(d), y0, z + dz, sx, sy, sy, col, ZN, f2)
end

-- ---------------------------------------------------------------- shared recipe pieces (3.4 a, zone 4 column)
local nTree, nBush, nFlower, nTuft = 0, 0, 0, 0
local function sway(hx, hy, hz, odd, deg, period)
	return F.sway(Vector3.new(hx, hy, hz), odd and Vector3.new(0, 0, 1) or Vector3.new(1, 0, 0), deg or 1.5, period or 3.6)
end
-- TREE-L, the pine: a trunk 2 x 6 x 2 on the planter (d 2..4, Y 1..7) + Cone_Tier 6 x 12 x 6 at d 3 (base Y 6) + a small Cone_Tier 3 x 4 x 3 on its tip. The cone is 2 studs over the roam edge (the rule's limit below Y 14)
local function pineL(c, P0, tag, a)
	nTree += 1
	local n = nTree
	local z = c.Z(a)
	local dz = fit(z - 1, z + 1, 2, tag .. "_PineL")
	if not dz then return end
	cbox(c, P0, tag .. "_PineL_Trunk", a - 0.85, a + 0.85, 1, 7, 2, 4, Dz.trunk, { collide = true, dz = dz })
	cmesh(c, P0, tag .. "_PineL_Cone", "Cone_Tier", a, 3, 6, 6, 12, 6, 0, Dz.pine, { dz = dz, ambf = function(X, Z) return sway(c.X(3), 7, Z, n % 2 == 1) end })
	cmesh(c, P0, tag .. "_PineL_Tip", "Cone_Tier", a, 3, 17, 3, 4, 3, 0, Dz.pine2, { dz = dz })
end
-- TREE-S: Cone_Tier 5 x 8 x 5 on the planter (static: the zone stays within 45 tagged movers)
local function pineS(c, P0, tag, a)
	nTree += 1
	cmesh(c, P0, tag .. "_PineS", "Cone_Tier", a, 3, 1, 5, 8, 5, 0, Dz.pine, {})
end
local function bush(c, P0, tag, a, d, yb)
	nBush += 1
	cmesh(c, P0, tag .. "_Snow", "Blob_A", a, d, yb, 5, 2.5, 4, (nBush % 2) * 180, Dz.bush, {})
end
-- FLOWER: a small ice crystal (Crystal 2 x 1.5 x 2 on the floor: ground cover; TEAM CALL M6-BZ4-1, the spec's 2.5 tall would break the roam area's 1.5 limit)
local function flower(c, P0, tag, a, d, yb, yaw)
	nFlower += 1
	local ht = ((yb or 0) >= 1) and 2.5 or 1.5
	cmesh(c, P0, tag .. "_Ice" .. nFlower, "Crystal", a, d, yb or 0, 2, ht, 2, yaw or (50 * nFlower % 360), Dz.crystal, {})
end
local function tuft(c, P0, tag, a, d, col)
	nTuft += 1
	return cmesh(c, P0, tag .. "_Tuft" .. nTuft, "Tuft", a, d, 0, 2, 1.5, 2, 70 * nTuft % 360, col or Dz.tuft, { double = true })
end
local function rockB(c, P0, tag, a) return cmesh(c, P0, tag .. "_RockB", "Rock_B", a, 2, 0, 4, 5, 8, 0, Dz.rock, { collide = true }) end
local function rockA(c, P0, tag, a) return cmesh(c, P0, tag .. "_RockA", "Rock_A", a, 2.2, 0, 3.6, 3, 4, 180, Dz.rock, {}) end
local birds = 0
local function bird(c, P0, tag, a, d, y)
	birds += 1
	cmesh(c, P0, tag .. "_Bird", "Critter_Bird", a, d, y, 1.2, 1, 1.6, 60 * birds, Dz.bird, { ambf = function(X, Z) return F.path("hop", Vector3.new(X, y + 0.2, Z), nil, nil, 4) end })
end

-- ---------------------------------------------------------------- clusters (3.4 b; the cube clusters are cut down: TEAM CALL M6-BZ4-2)
local function G1(c, P0, tag)
	pineL(c, P0, tag, 4); pineS(c, P0, tag, 12); bush(c, P0, tag, 8, 3.2, 1); flower(c, P0, tag, 14.5, 5.5); tuft(c, P0, tag, 1.5, 5); tuft(c, P0, tag, 9.5, 6.2)
end
local function G2(c, P0, tag)
	rockB(c, P0, tag, 4); rockA(c, P0, tag, 8.5); bush(c, P0, tag, 11.5, 3, 1); tuft(c, P0, tag, 2, 5.5); flower(c, P0, tag, 6.5, 5.6)
end
local function G3(c, P0, tag)
	cbox(c, P0, tag .. "_CrateA", 0, 3, 1, 4, 2, 4, Dz.crateA, { collide = true })
	cbox(c, P0, tag .. "_CrateB", 1, 3, 4, 6, 2, 4, Dz.crateB, { collide = true })
	cround(c, P0, tag .. "_Barrel", "Cylinder", 5.5, 3, 1, 3, 2, Dz.barrel, { collide = true })
	cbox(c, P0, tag .. "_LampPost", 8, 9, 1, 7, 3, 4, Dz.lampPost, { collide = true })
	local ball = cround(c, P0, tag .. "_Lantern", "Ball", 8.5, 3.5, 6.8, 1.4, 1.4, "lamp", { N = true })
	if ball then F.light(ball, "lamp", ZN) end
	tuft(c, P0, tag, 11, 5.2); flower(c, P0, tag, 12.5, 3, 1, 0)
end
local function G4(c, P0, tag)
	for i, a in ipairs({ 0, 8 }) do cbox(c, P0, tag .. "_Post" .. i, a, a + 1, 1, 4, 3, 4, Dz.fence, { collide = true }) end
	cbox(c, P0, tag .. "_Rail", 1, 8, 2, 3, 3, 4, Dz.rail, { collide = true })
	flower(c, P0, tag, 4, 5.3); flower(c, P0, tag, 11, 5.6); tuft(c, P0, tag, 14, 5.4)
end
-- SA, the igloo camp (length 18): the dome (half inside the wall), its door and lantern (light), the sled (three boxes) with a bird on it, a drift, an ice crystal
local sledBirdPos
local function SA(c, P0, tag)
	local za, zb = c.Z(0), c.Z(10)
	local dz = fit(math.min(za, zb), math.max(za, zb), 1, tag .. "_Igloo")
	if not dz then return end
	-- (TEAM CALL M6-BZ4-3: dome 8.5 x 5.5 x 8 at d 1.5, base Y 0.6, so its roam-side rim is 2 over the edge and 0.3 above the floor; the door stands 1 over the edge, 3.5 tall, within the foliage limit)
	cmesh(c, P0, tag .. "_Igloo", "Blob_A", 5, 1.5, 0.6, 8.5, 5.5, 8, 0, Dz.igloo, { dz = dz })
	cbox(c, P0, tag .. "_Door", 4, 6, 1, 3.5, 3.4, 5, Dz.door, { dz = dz })
	local lant = cround(c, P0, tag .. "_Lantern", "Ball", 5, 4.2, 4.6, 1.4, 1.4, "lamp", { N = true, dz = dz })
	if lant then F.light(lant, "lamp", ZN) end
	cbox(c, P0, tag .. "_SledRunner", 11, 16, 1, 1.6, 2.8, 3.6, Dz.sledA, {})
	cbox(c, P0, tag .. "_SledBed", 11, 16, 1.6, 2.4, 2.2, 4, Dz.sledB, {})
	cbox(c, P0, tag .. "_SledParcel", 12, 14, 2.4, 3.4, 2.6, 3.8, Dz.sledC, {})
	cmesh(c, P0, tag .. "_Drift", "Blob_B", 18, 3, 1, 5, 2, 4, 90, Dz.drift, {})
	cmesh(c, P0, tag .. "_Crystal", "Crystal", 9.5, 3.2, 1, 3, 5, 3, 20, Dz.crystal, {})
	bird(c, P0, tag, 15, 3.2, 2.4)
end
-- SB, the ice arch over a frozen pond (length 16): the arch, three crystals, the pond disc with its fishing hole and a fish, two rim rocks
local fishPos, archTop
local function SB(c, P0, tag)
	cmesh(c, P0, tag .. "_Arch", "Arch", 8, 4.6, 0.3, 16, 12, 2.8, 90, Dz.arch, { dz = 0 })
	archTop = Vector3.new(c.X(4.6), 12, c.Z(8))
	cmesh(c, P0, tag .. "_CrystalA", "Crystal", 4.5, 1.5, 1, 5, 8, 4, 0, Dz.crystal, { dz = 0 })
	cmesh(c, P0, tag .. "_CrystalB", "Crystal", 12, 1.7, 1, 3, 5, 3, 40, Dz.crystal2, { dz = 0 })
	cmesh(c, P0, tag .. "_CrystalC", "Crystal", 8, 2.2, 1, 2, 3, 2, 70, Dz.crystal3, { dz = 0 })
	local PX, PZ = c.X(11), c.Z(8)
	F.disc(P0, tag .. "_Pond", PX, PZ, 12, 0, 0.2, Dz.pond, ZN)
	local hx, hz = c.X(10.5), c.Z(7)
	F.disc(P0, tag .. "_Hole", hx, hz, 2.4, 0.2, 0.1, Dz.hole, ZN)
	cmesh(c, P0, tag .. "_RimA", "Rock_A", 3, 7, 0, 3, 1.5, 3, 20, Dz.rock, {})
	cmesh(c, P0, tag .. "_RimB", "Rock_A", 13.5, 8, 0, 3, 1.5, 3, 110, Dz.rock, {})
	-- the fish: a one-part Atomic Model whose pivot faces -Z with the mesh turned 90 inside, so the controller's PivotTo keeps the turn and the fish leaps nose-first (as zones 1 and 2; TEAM CALL M6-BH-3)
	local fm = Instance.new("Model")
	fm.Name = tag .. "_Fish"
	fm.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	F.mesh(fm, "FishBody", "Critter_Fish", hx, 0.3, hz, 1.4, 0.6, 0.4, 90, Dz.fish, ZN, {})
	fm.WorldPivot = CFrame.new(hx, 0.3, hz)
	local ft = F.path("jump", Vector3.new(hx, 0.6, hz), nil, nil, 6)
	F.tagIt(fm, ft.tag, ft.attrs)
	fm.Parent = P0
	fishPos = Vector3.new(hx, 0.3, hz)
end

local Shoulder = sub(Dress, "Shoulder")
local plan = { -- 3.4 (c): the bay side (right here) has no C
	{ "R", 39, 16, false, "G1" }, { "R", 62, 18, false, "SA" }, { "R", 130, 16, false, "G2" }, { "R", 158, 18, true, "G1" }, { "R", 182, 14, false, "G3" },
	{ "L", 36, 14, false, "G2" }, { "L", 62, 18, false, "G1" }, { "L", 96, 16, false, "SB" }, { "L", 130, 16, false, "G4" }, { "L", 158, 18, true, "G1" }, { "L", 182, 14, true, "G2" },
}
for i, p in ipairs(plan) do
	local c = ctx(p[1], p[2], p[3], p[4])
	local P0 = sub(Shoulder, ("%s_%s_%s%d"):format(p[5], p[1], p[4] and "r" or "", p[2]))
	if p[5] == "G1" then G1(c, P0, p[5])
	elseif p[5] == "G2" then G2(c, P0, p[5])
	elseif p[5] == "G3" then G3(c, P0, p[5])
	elseif p[5] == "G4" then G4(c, P0, p[5])
	elseif p[5] == "SA" then SA(c, P0, p[5])
	elseif p[5] == "SB" then SB(c, P0, p[5]) end
end

-- pennant swags (3.4 d): 7 N-6 buntings, rope ends Y 20
local swagSpans = { R = { { 50, 62 }, { 82, 94 }, { 146, 158 } }, L = { { 50, 62 }, { 82, 94 }, { 115, 127 }, { 146, 158 } } }
do
	local Sw = sub(Dress, "Swags")
	for sk, spans in pairs(swagSpans) do
		local sd = SIDES[sk]
		for i, sp in ipairs(spans) do
			local z0, z1 = g + sp[1], g + sp[2]
			local d = 1.5
			for _, p in ipairs(pils) do if z0 < p + 4 and z1 > p then d = 3.5 end end
			F.bunting(Sw, ("Swag_%s%d"):format(sk, i), sd.roomF + sd.sg * d, 20, (z0 + z1) / 2, 12, true, Dz.swag[1], Dz.swag[2], ZN)
		end
	end
end

-- niche panes (N-8, B extra)
for _, sk in ipairs({ "L", "R" }) do
	local sd = SIDES[sk]
	for i, k in ipairs(nicheCols) do
		F.place(R.Niches, ("NI%d_%s"):format(i, sk), ("2 6 5 11 1 1.4 %s N\n1 7 3 4 1 2.5 %s"):format(Dz.pane, Dz.ledge), ZN, FK.wallMap("z", sd.roomF, sd.sg, 8 * k, 0), {})
	end
end

-- icicle drapes over the lip (VINE slot): Vine_Hang x1 (Transparency 0.2) 4 x 12 hanging from the cap (Y 26 to 14), d 1.75, the M5 hanger slots; 3 a wall, every second sways
do
	local Vn = sub(Dress, "Vines")
	for _, sk in ipairs({ "L", "R" }) do
		local sd = SIDES[sk]
		local n = 0
		for k = math.ceil((g + 31) / 8), math.floor((g + 189) / 8) do
			if k % 4 == 3 and n < 3 then
				local a0 = 8 * k + 2
				local u0 = a0 - g
				local skip = sd.hasBay and u0 + 4 > 101 and u0 < 129
				for _, nk in ipairs(nicheCols) do if a0 < 8 * nk + 8 and a0 + 4 > 8 * nk then skip = true end end
				for _, sp in ipairs(swagSpans[sk]) do if u0 < sp[2] and u0 + 4 > sp[1] then skip = true end end
				if not skip then
					n += 1
					local X, Z = sd.roomF + sd.sg * 1.75, a0 + 2
					F.mesh(Vn, ("Icicles_%s%d"):format(sk, n), "Vine_Hang", X, 26, Z, 4, 12, 1.5, 90, Dz.icicle, ZN,
						{ hang = true, double = true, amb = (n % 2 == 0) and F.sway(Vector3.new(X, 26, Z), Vector3.new(0, 0, 1), 5, 2.4) or nil })
				end
			end
		end
	end
end

-- wall tops (3.4 e): TOP-TREE (Cone_Tier 7 x 10 x 7 + a snow tip) and TOP-BUSH (Blob_A 6 x 3 x 5) alternate in the M5 topper gaps (cap top Y 29); a snow mound 16 past each TOP-BUSH, 5 at most
local tbush = {}
do
	local Tp = sub(Dress, "Tops")
	local nT, nM = 0, 0
	for _, sk in ipairs({ "L", "R" }) do
		local sd = SIDES[sk]
		local ph, idx = (sk == "L") and 0 or 16, (sk == "L") and 0 or 1
		local X = sd.roomF + sd.sg * 0.5
		for k = math.ceil((g + 33) / 8), math.floor((g + 190) / 8) do
			local z = 8 * k
			if z % 32 == ph then
				local u = z - g
				if not (sd.hasBay and u + 4 > 93 and u < 137) then
					nT += 1
					local zc = z + 2
					if idx % 2 == 0 then
						F.mesh(Tp, ("TopPine%d"):format(nT), "Cone_Tier", X, 29, zc, 7, 10, 7, 50 * nT % 90, Dz.pine, ZN, { amb = (nT % 2 == 1) and sway(X, 38, zc, true) or nil })
						F.mesh(Tp, ("TopPine%d_Tip"):format(nT), "Cone_Tier", X, 38, zc, 3.5, 4, 3.5, 0, Dz.pine2, ZN, {})
					else
						F.mesh(Tp, ("TopSnow%d"):format(nT), "Blob_A", X, 29, zc, 6, 3, 5, 90, Dz.bush, ZN, {})
						table.insert(tbush, Vector3.new(X, 32, zc))
						if nM < 5 then
							local zm = z + 16 + 2
							if zm + 6 <= g + 190 and not (sd.hasBay and zm - g + 6 > 93 and zm - g - 6 < 137) then
								nM += 1
								F.stepMound(Tp, ("Mound%d"):format(nM), sd.roomF + sd.sg * 0.5, 28.5, zm, 12, 3.5, 6, 90, Dz.mound, ZN, {}) -- M6-HP-1: two studded tiers on the cap, the top one between two merlons
							end
						end
					end
					idx += 1
				end
			end
		end
	end
end

-- the throat's tops (3.4 g): one TOP-TREE (left wall u 8, right wall u 20) and one icicle drape (left u 24, right u 14); nothing below Y 20 (the drape is 6 tall); the pine is 5 wide (the throat allows 3 proud)
do
	local Th = sub(Dress, "Throat")
	for _, e in ipairs({ { "L", 8, 24 }, { "R", 20, 14 } }) do
		local sg = (e[1] == "L") and 1 or -1
		local f = (e[1] == "L") and TL or (2 * CX - TL)
		local X = f + sg * 0.5
		F.mesh(Th, "Pine_" .. e[1], "Cone_Tier", X, 29, g + e[2], 5, 8, 5, 0, Dz.pine, ZN, {})
		local vx = f + sg * 1.75
		F.mesh(Th, "Icicles_" .. e[1], "Vine_Hang", vx, 26, g + e[3], 4, 6, 1.5, 90, Dz.icicle, ZN,
			{ hang = true, double = true, amb = F.sway(Vector3.new(vx, 26, g + e[3]), Vector3.new(0, 0, 1), 5, 2.4) })
	end
end

-- the gate into the zone (3.4 i; BuildZones gate(4), in Region.Gate): each tower's crown boxes become a snow cap (Blob_A, the TOP-BUSH piece) between its merlons; a bracket and a lantern ball
-- (swaying, light, built off) on its approach face at Y 14
do
	local Gt = R.Gate
	for ti, t in ipairs({ { 180, 188 }, { 224, 232 } }) do
		local cx = (t[1] + t[2]) / 2
		F.mesh(Gt, "Crown" .. ti, "Blob_A", cx, 40, g - 1, 4, 2.5, 4, 90 * ti, Dz.gateTop, ZN, {})
		local bx = (ti == 1) and 184 or 227
		F.box(Gt, "LanternBracket" .. ti, bx, bx + 1, 15, 16, g - 7, g - 5, Dz.gateArm, ZN, {})
		local ball = F.round(Gt, "Lantern" .. ti, "Ball", bx + 0.5, 13, g - 6, 2, 2, 2, "lamp", ZN,
			{ N = true, amb = F.sway(Vector3.new(bx + 0.5, 16, g - 6), Vector3.new(1, 0, 0), 3, 3.0) })
		F.light(ball, "lamp", ZN)
	end
end

-- mountains behind the walls (3.4 h): each stepped mountain becomes one Hill_Mound; row 2 carries a pine at three times the TOP-TREE's size
do
	local MX1 = XL - 16 - 2 - 16
	local MX0 = MX1 - 40
	local FLIP = 2 * CX
	local MT = { { 6, 40, 56 }, { 54, 30, 64 }, { 100, 36, 60 }, { 150, 40, 64 } }
	local Mo = R.Mountains
	for mi, m in ipairs(MT) do
		for _, sk in ipairs({ "L", "R" }) do
			local hasBay = SIDES[sk].hasBay
			if not (hasBay and m[1] < BAY_Z1 and m[1] + m[2] > BAY_Z0) and not (not hasBay and m[1] < 178 and m[1] + m[2] > 142) then
				local bx0, bx1 = MX0, MX1
				if sk == "R" then bx0, bx1 = FLIP - MX1, FLIP - MX0 end
				local cx, cz = (bx0 + bx1) / 2, g + m[1] + m[2] / 2
				F.stepHill(Mo, ("Hill%d%s"):format(mi, sk), cx, -1, cz, 40, m[3] + 1, m[2], (sk == "L") and 0 or 180, (mi % 2 == 1) and "z.capA" or "z.capB", ZN, { tiers = 2, vis = 32, top = { 0.6, 0.7 }, family = "zone" }) -- M6-HP-1: two studded Block tiers (the zones' loaded-part budget: 3 put zone 3 mid over 6,000); the 29-high wall hides all under ~Y 32
				if mi == 2 then
					F.mesh(Mo, ("Hill%d%s_Pine"):format(mi, sk), "Cone_Tier", cx, m[3] - 0.7, cz, 21, 30, 21, 0, Dz.pine, ZN, {}) -- static (behind the wall; the tagged-mover cap)
				end
			end
		end
	end
end

-- ground cover (3.4 f): ice-crystal drifts of 3 (1.5 tall), tufts, the worn trail
local drifts = {}
do
	local Gc = sub(Dress, "Ground")
	local OFF = { { 0, 0, 0 }, { 3, 2, 60 }, { -2, 3.5, 120 } }
	for di, dc in ipairs({ { 58, -30 }, { 120, 32 }, { 172, -28 } }) do -- even zone: v as the spec
		local Dd = sub(Gc, "Drift" .. di)
		drifts[di] = Vector3.new(CX + dc[2], 0, g + dc[1])
		for oi, o in ipairs(OFF) do
			nFlower += 1
			F.mesh(Dd, ("Ice%d"):format(oi), "Crystal", CX + dc[2] + o[2], 0, g + dc[1] + o[1], 2, 1.5, 2, o[3], Dz.crystal, ZN, {})
		end
	end
	local Tf = sub(Gc, "Tufts")
	for i = 1, 12 do
		local u = 40 + 13 * i
		local v = ((i % 2 == 1) and 1 or -1) * (23 + (11 * i) % 17)
		if u + 1 <= 196 then F.mesh(Tf, "Tuft" .. i, "Tuft", CX + v, 0, g + u, 2, 1.5, 2, 70 * i % 360, Dz.tuft, ZN, { double = true }) end
	end
	local Tr = sub(Gc, "Trail") -- the side without the bay (left, v < 0)
	for i, r in ipairs({ { 40, 70 }, { 76, 110 }, { 118, 150 }, { 158, 192 } }) do
		F.plate(Tr, "Trail" .. i, CX - 26, CX - 22, g + r[1], g + r[2], Dz.path, ZN)
	end
end

-- life (3.6): the fish (SB's), two birds circling over the fort, the perched birds (the arch's top, a wall-top bush; the sled's is SA's), the snow
do
	local Lf = sub(Dress, "Life")
	local fort = Vector3.new(XR + 8, 0, g + BAY_MID)
	F.mesh(Lf, "BirdCircle1", "Critter_Bird", fort.X + 18, 64, fort.Z, 1.2, 1, 1.6, 0, Dz.bird, ZN, { amb = F.path("circle", Vector3.new(fort.X, 64, fort.Z), 18, 8, nil) })
	F.mesh(Lf, "BirdCircle2", "Critter_Bird", fort.X + 12, 68, fort.Z, 1.2, 1, 1.6, 0, Dz.bird, ZN, { amb = F.path("circle", Vector3.new(fort.X, 68, fort.Z), 12, 6, nil) })
	if archTop then
		F.mesh(Lf, "BirdArch", "Critter_Bird", archTop.X, archTop.Y, archTop.Z, 1.2, 1, 1.6, 120, Dz.bird, ZN, { amb = F.path("hop", archTop + Vector3.new(0, 0.2, 0), nil, nil, 4) })
	end
	local tb = tbush[1]
	if tb then
		F.mesh(Lf, "BirdSnow", "Critter_Bird", tb.X, 31.6, tb.Z, 1.2, 1, 1.6, 200, Dz.bird, ZN, { amb = F.path("hop", Vector3.new(tb.X, 31.8, tb.Z), nil, nil, 4) })
	end
	-- snow: one invisible holder 60 x 1 x 150 at Y 29.5 over u 40..190, one emitter falling at about 1.5 studs/s; off until the controller enables it near the camera
	local Eff = require(brick.Effects)
	local hp = mk(Lf, "Snow", CX - 30, g + 40, CX + 30, g + 190, 29.5, 1, P.zone[ZN].wallA, { invisible = true, nocollide = true, noshadow = true })
	hp:SetAttribute("HFB_Smooth", true)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Snow"
	pe.Texture = (type(Eff.square) == "string") and Eff.square or ""
	pe.Color = ColorSequence.new((F.colour(ZN, Dz.snow)))
	pe.Size = NumberSequence.new(0.25)
	pe.LightEmission = 0
	pe.Lifetime = NumberRange.new(6, 8)
	pe.Rate = 8
	pe.Speed = NumberRange.new(1, 2)
	pe.SpreadAngle = Vector2.new(15, 15)
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Enabled = false
	pe.Parent = hp
	F.tagIt(hp, "HFB_AmbEmit", { Range = 200 })
end

-- hero B, the ice spire (3.6): the pedestal and the pink tip stay; the four shard boxes become Crystal 14 x 40 x 12 (x2) and Crystal 8 x 24 x 8 (x1) on the pedestal (top Y 74 kept). Frame: X = CX - 60 - q, Z = g + 160 + p.
do
	local sx, sz = CX - 60, g + 160
	F.mesh(R.HeroB, "SpireA", "Crystal", sx, 34, sz, 14, 40, 12, 0, "x2", ZN, {})
	F.mesh(R.HeroB, "SpireB", "Crystal", sx - 3, 34, sz + 4, 8, 24, 8, 0, "x1", ZN, {})
end

-- ---------------------------------------------------------------- report
R:SetAttribute("M6Dressed", true)
local dressParts = partsOf(Dress)
local after = partsOf(R)
local byPiece = {}
for k, v in pairs(ks.byPiece) do table.insert(byPiece, ("%s %d"):format(k, v)) end
table.sort(byPiece)
local tags = {}
for k, v in pairs(ks.tags) do table.insert(tags, ("%s %d"):format(k, v)) end
table.sort(tags)
R:SetAttribute("M6KitJson", HttpService:JSONEncode(ks.byPiece))
log(("BuildZone4: Region parts %d (before the M6 redecoration %d), Dress parts %d; kit instances %d (%s); kit triangles %d (as modelled)"):format(after, R:GetAttribute("M6Before"), dressParts, ks.inst, table.concat(byPiece, ", "), ks.tris))
log(("BuildZone4: Neon built %d, lights built %d, tags: %s"):format(ks.neon, ks.lights, table.concat(tags, ", ")))
log(("BuildZone4: pilaster rule: %d moved (%s), %d dropped (%s)"):format(moved, table.concat(movedList, "; "), dropped, table.concat(dropList, "; ")))
local bad, nb = F.kitFlat()
check(("KITFLAT: %d flat plates and discs, no two overlap in area"):format(nb), #bad == 0, table.concat(bad, ",", 1, math.min(#bad, 3)))
check(("zone 4 Region %d parts <= 720 (budget 4.2)"):format(after), after <= 720)
local zf, nboxes, nskip = WK.zfight(0.1)
for i, pr in ipairs(zf) do if i <= 30 then log(("BuildZone4: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
check("no Baseplate", workspace:FindFirstChild("Baseplate") == nil)
log(("BuildZone4: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
workspace:SetAttribute("HFB_BuildZone4Log", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildZone4Log", "ERROR " .. tostring(err))
	print("BuildZone4: ERROR " .. tostring(err))
	error("BuildZone4 failed: " .. tostring(err), 0)
end
