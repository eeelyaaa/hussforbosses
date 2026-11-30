if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-B-Z6 (builder, 2026-11-30): zone 6 Space Baseplate redecorated to requirements/m6-map-build-spec.md 3.4 and 3.6 (direction A: studs stay on everything built; what grows, flows or hangs is a
-- round kit mesh cloned from ServerStorage.KitScratch; critters, bob, the turning dishes and the star motes are tagged for Controllers/Ambient). The layout is untouched: floor, lane, kerbs, walls,
-- the guards, the roam box, the pads, the hazard way, the rocket and the dish station's body stay as BuildZones made them. Same method and file shape as BuildZone4.lua / BuildZone5.lua.
-- Run order: ... BuildZones.lua -> BuildZone6.lua (this; re-runnable on its own: it clears what it made and the M5 fill it replaces, then builds again).
--   require(game.ServerStorage.DevSync:Clone()).run("BuildZone6.lua")
-- Zone 6 is EVEN: the bay (the rocket) is on the RIGHT wall, the dish station (hero B) behind the left. Signatures: the crater with floating rocks (SA, bay side u 62) and the dome module with a turning
-- dish (SB, left u 96). The zone stays daytime (no zone is dark): neon comes from Neon parts and skin colours; real lights only as tagged AmbLight (built off, 4 in all).
-- Every colour is a role of Skins/brickbrawl/Dressing (fill.zones[6], kit.shared, zone6) or a Tokens colour: none lives here. Placement is deterministic (no random).
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Dressing")) then
	error("BuildZone6: ReplicatedStorage.Skins.brickbrawl.Tokens / Dressing missing; run the DevSync sync first", 0)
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
local Dz, Dkit = Dr.zone6, Dr.kit
if not (Dz and Dkit and Dkit.meshes and Dkit.shared and Dr.fill and Dr.fill.zones and Dr.fill.zones[5]) then
	error("BuildZone6: Dressing.zone6 / kit / fill missing in the place's synced Skins; run the DevSync sync first", 0)
end
local F = FK.new({ K = K, P = P, C = C, fill = Dr.fill, StudLook = StudLook, CollectionService = CollectionService, kit = Dkit })
local ks = F.kitStats

local lines = {}
local function log(s) print(s); table.insert(lines, s) end
local fails = 0
local function check(label, ok, detail)
	log(("BuildZone6: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end
local function neonOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") and d.Material == Enum.Material.Neon then c += 1 end end return c end

local function main()
local ZN = 6
local REG = ZC.M5.REGION
local CX = ZC.LANE.origin.X
local HW = REG.ROOM_WIDTH / 2
local XL, XR = CX - HW, CX + HW
local g = ZC.M5.FALLBACK_AREA.GATE_FIRST + ZC.M5.FALLBACK_AREA.GATE_STEP * (ZN - 1) -- gate Z of zone 6 (u = studs past it)
local BAY_MID = (REG.ROOM_START + REG.ROOM_END) / 2
local THROAT = REG.THROAT_LEN
local TL = CX - 18 - 1 -- the throat wall's inner face (left)
local BAY_Z0, BAY_Z1 = BAY_MID - 12, BAY_MID + 12

local Zones = workspace:FindFirstChild("Zones")
local R = Zones and Zones:FindFirstChild("Z6") and Zones.Z6:FindFirstChild("Region")
if not R then error("BuildZone6: Workspace.Zones.Z6.Region missing; run BuildZones.lua first", 0) end
for _, nm in ipairs({ "Props", "Toppers", "Hangers", "Niches", "FloorFill", "Mountains", "Landmark", "HeroB", "Gate" }) do
	if not R:FindFirstChild(nm) then error("BuildZone6: Region." .. nm .. " missing; run BuildZones.lua first", 0) end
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
local Dress = folder(R, "Dress")
local function sub(parent, name) return folder(parent, name) end

-- Neon: at most 40 a zone (FK.NEON_CAP). What the heroes already carry counts; the ones the recipe names are reserved; the rest of the optional glow takes from what is left.
local RESERVE = 12 -- 4 niche panes, 2 gate lanterns, G3's lantern, the dome door, the dish ball, 2 star motes, 1 spare
local neonLeft = FK.NEON_CAP - neonOf(R) - RESERVE
local function nn() if neonLeft > 0 then neonLeft -= 1 return true end return false end

-- ---------------------------------------------------------------- frames
local SIDES = { L = { roomF = XL, sg = 1, hasBay = false }, R = { roomF = XR, sg = -1, hasBay = true } } -- zone 6 is even: the bay (the rocket) on the right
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
-- else it is dropped. (TEAM CALL M6-BZ1-2: when +a does not fit, up to 8 studs toward -a before a drop.)
local function fit(z0, z1, d0, label)
	if d0 >= 3.2 then return 0 end
	for _, p in ipairs(pils) do
		if z0 < p + 5 and z1 > p - 1 then
			local plus, minus = math.ceil(p + 5 - z0), math.ceil(z1 - (p - 1))
			local dz
			if plus <= 5 and z1 + plus <= g + 196 then dz = plus end
			if minus <= 8 and z0 - minus >= g + 34 and (dz == nil or minus < plus) then dz = -minus end -- (a shift never enters a clear strip, u 30..34 or 196..200)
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

-- ---------------------------------------------------------------- shared recipe pieces (3.4 a, zone 6 column)
local nTree, nBush, nFlower, nTuft = 0, 0, 0, 0
local function ball(c, parent, name, a, d, y0, dia, col, fl) return cround(c, parent, name, "Ball", a, d, y0, dia, dia, col, fl) end
-- TREE-L: Crystal 4 x 14 x 4 on the planter (d 3, Y 1) with a Ball 1.6 `pop` on its tip (Neon while the zone's Neon budget lasts); TREE-S: Crystal 3 x 7 x 3
local function crystalL(c, P0, tag, a)
	nTree += 1
	local z = c.Z(a)
	local dz = fit(z - 2, z + 2, 1, tag .. "_CrystalL")
	if not dz then return end
	cmesh(c, P0, tag .. "_CrystalL", "Crystal", a, 3, 1, 4, 14, 4, 45 * nTree % 90, Dz.crystalL, { dz = dz })
	ball(c, P0, tag .. "_Tip", a, 3, 13.9, 1.6, Dz.tip, { N = nn() or nil, dz = dz })
end
local function crystalS(c, P0, tag, a)
	nTree += 1
	cmesh(c, P0, tag .. "_CrystalS", "Crystal", a, 3, 1, 3, 7, 3, 30 * nTree % 90, Dz.crystalS, {})
end
local function bush(c, P0, tag, a, d, yb)
	nBush += 1
	cmesh(c, P0, tag .. "_Rock", "Rock_A", a, d, yb, 4, 3, 4, (nBush % 4) * 90, Dz.rock, {})
end
-- FLOWER: Flower_Heads 4 x 1.5 x 3, `pop` Neon / `leaf2` alternate
local function flower(c, P0, tag, a, d, yb, yaw, forceNeon)
	nFlower += 1
	local glow = forceNeon or ((nFlower % 2 == 1) and nn())
	cmesh(c, P0, tag .. "_Flower" .. nFlower, "Flower_Heads", a, d, yb or 0, 4, 1.5, 3, yaw or (45 * nFlower % 360), glow and Dz.flower or Dz.flower2, { N = glow or nil })
end
local function tuft(c, P0, tag, a, d, col)
	nTuft += 1
	return cmesh(c, P0, tag .. "_Tuft" .. nTuft, "Tuft", a, d, 0, 2, 1.5, 2, 70 * nTuft % 360, col or Dz.tuft, { double = true })
end
local function rockB(c, P0, tag, a) return cmesh(c, P0, tag .. "_RockB", "Rock_B", a, 2, 0, 4, 5, 8, 0, Dz.rock, { collide = true }) end
local function rockA(c, P0, tag, a) return cmesh(c, P0, tag .. "_RockA", "Rock_A", a, 2.2, 0, 3.6, 3, 4, 180, Dz.rock, {}) end

-- ---------------------------------------------------------------- clusters (3.4 b; the cube clusters are cut down as zones 3 to 5)
local function G1(c, P0, tag)
	crystalL(c, P0, tag, 4); crystalS(c, P0, tag, 12); bush(c, P0, tag, 8, 3.2, 1); flower(c, P0, tag, 14.5, 5.5); tuft(c, P0, tag, 1.5, 5); tuft(c, P0, tag, 9.5, 6.2)
end
local function G2(c, P0, tag)
	rockB(c, P0, tag, 4); rockA(c, P0, tag, 8.5); bush(c, P0, tag, 11.5, 3, 1); tuft(c, P0, tag, 2, 5.5); flower(c, P0, tag, 6.5, 5.6)
end
local function G3(c, P0, tag)
	cbox(c, P0, tag .. "_CrateA", 0, 3, 1, 4, 2, 4, Dz.crateA, { collide = true })
	cbox(c, P0, tag .. "_CrateB", 1, 3, 4, 6, 2, 4, Dz.crateB, { collide = true })
	cround(c, P0, tag .. "_Barrel", "Cylinder", 5.5, 3, 1, 3, 2, Dz.barrel, { collide = true })
	cbox(c, P0, tag .. "_LampPost", 8, 9, 1, 7, 3, 4, Dz.lampPost, { collide = true })
	local lb = cround(c, P0, tag .. "_Lantern", "Ball", 8.5, 3.5, 6.8, 1.4, 1.4, "lamp", { N = true })
	if lb then F.light(lb, "lamp", ZN) end
	tuft(c, P0, tag, 11, 5.2); flower(c, P0, tag, 12.5, 3, 1, 0)
end
local function G4(c, P0, tag)
	local dz = fit(c.Z(0), c.Z(9), 3, tag .. "_Fence") -- one shift for the whole fence (its rail must meet its posts)
	if not dz then return end
	for i, a in ipairs({ 0, 8 }) do cbox(c, P0, tag .. "_Post" .. i, a, a + 1, 1, 4, 3, 4, Dz.fence, { collide = true, dz = dz }) end
	cbox(c, P0, tag .. "_Rail", 1, 8, 2, 3, 3, 4, Dz.rail, { collide = true, dz = dz })
	flower(c, P0, tag, 4, 5.3); flower(c, P0, tag, 11, 5.6); tuft(c, P0, tag, 14, 5.4)
end
-- SA, the crater and floating rocks (length 18): the rim (Tyre 12 x 1.4 x 12 at d 11, ground cover), its floor (disc 8), a crystal with a Neon tip, four floating rocks (Bob), two Neon flowers
local craterPos
local function SA(c, P0, tag)
	local CD = 11
	cmesh(c, P0, tag .. "_Rim", "Tyre", 9, CD, 0, 12, 1.4, 12, 0, Dz.crater, { dz = 0 })
	F.disc(P0, tag .. "_CraterFloor", c.X(CD), c.Z(9), 8, 0, 0.2, Dz.craterFloor, ZN)
	craterPos = Vector3.new(c.X(CD), 0, c.Z(9))
	local z = c.Z(9)
	local dz = fit(z - 2, z + 2, 1, tag .. "_Crystal")
	if dz then
		cmesh(c, P0, tag .. "_Crystal", "Crystal", 9, 3, 1, 4, 7, 4, 20, Dz.crystalL, { dz = dz })
		ball(c, P0, tag .. "_Tip", 9, 3, 7.0, 1.4, Dz.tip, { N = nn() or nil, dz = dz })
	end
	local function floatRock(nm, piece, a, d, y, sx, sy, sz, yaw, amp, per)
		cmesh(c, P0, tag .. nm, piece, a, d, y, sx, sy, sz, yaw, Dz.floatRock, { cy = y + sy / 2, amb = { tag = "HFB_AmbBob", attrs = { Amp = amp, Period = per } } })
	end
	floatRock("_FloatA", "Rock_A", 4, 3, 8, 3, 2.4, 3, 20, 0.8, 4)
	floatRock("_FloatB", "Rock_A", 9, 3.4, 12, 3, 2.4, 3, 110, 0.8, 5)
	floatRock("_FloatC", "Rock_A", 14, 2.8, 9.5, 3, 2.4, 3, 200, 0.8, 6)
	floatRock("_FloatD", "Rock_B", 9, 6, 15, 5, 3, 4, 70, 0.6, 7)
	flower(c, P0, tag, 5, 5.6, 0, nil, true); flower(c, P0, tag, 13, 5.8, 0, nil, true)
end
-- SB, the dome module and dish (length 16): the dome, its Neon door (with a light), the post, the dish (an Atomic Model, tagged Spin about the world Y axis through the post, 12 deg/s), two rocks
local dishModel
local function SB(c, P0, tag)
	local dz = fit(math.min(c.Z(0), c.Z(13)), math.max(c.Z(0), c.Z(13)), 1, tag .. "_Dome")
	if not dz then return end
	cmesh(c, P0, tag .. "_Dome", "Blob_A", 4.5, 1.8, 1, 8, 5, 7, 0, Dz.dome, { dz = dz })
	local door = cbox(c, P0, tag .. "_Door", 3.5, 5.5, 1, 4, 4.6, 5.6, Dz.door, { N = true, dz = dz })
	if door then F.light(door, "x2", ZN) end
	cbox(c, P0, tag .. "_Post", 11, 12, 1, 6, 3, 4, Dz.post, { dz = dz })
	cmesh(c, P0, tag .. "_RockA", "Rock_A", 14.5, 3, 1, 4, 3, 4, 140, Dz.rock, {})
	cmesh(c, P0, tag .. "_RockB", "Rock_A", 8.5, 3.2, 1, 3, 2, 3, 60, Dz.rock, {})
	-- the dish: a disc (diameter 5, 0.6 thick) tilted 35 degrees about the wall's axis, centred over the post at Y 7.5, with a Neon ball 0.8 at its middle
	local px, pz = c.X(3.5), c.Z(11.5) + dz
	local m = Instance.new("Model")
	m.Name = tag .. "_Dish"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local disc = F.round(m, "DishDisc", "Cylinder", px, 7.2, pz, 0.6, 5, 5, Dz.dish, ZN, {})
	local centre = Vector3.new(px, 7.5, pz)
	local tilt = CFrame.Angles(math.rad(35), 0, 0)
	disc.CFrame = CFrame.new(centre) * tilt * (CFrame.new(-centre) * disc.CFrame)
	local bp = centre + tilt.UpVector * 0.7
	F.round(m, "DishBall", "Ball", bp.X, bp.Y - 0.4, bp.Z, 0.8, 0.8, 0.8, Dz.dishBall, ZN, { N = true })
	m.WorldPivot = CFrame.new(px, 7.5, pz)
	F.tagIt(m, "HFB_AmbSpin", { Pivot = Vector3.new(px, 7.5, pz), Axis = Vector3.new(0, 1, 0), DegPerSec = 12 })
	m.Parent = P0
	dishModel = m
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
	for _, sk in ipairs({ "L", "R" }) do
		local sd = SIDES[sk]
		for i, sp in ipairs(swagSpans[sk]) do
			local z0, z1 = g + sp[1], g + sp[2]
			local d = 1.5
			for _, p in ipairs(pils) do if z0 < p + 4 and z1 > p then d = 3.5 end end
			F.bunting(Sw, ("Swag_%s%d"):format(sk, i), sd.roomF + sd.sg * d, 20, (z0 + z1) / 2, 12, true, Dz.swag[1], Dz.swag[2], ZN)
		end
	end
end

-- niche panes (N-8, B extra): a glowing pane (zone 6 `x2`, Neon) and a sill
for _, sk in ipairs({ "L", "R" }) do
	local sd = SIDES[sk]
	for i, k in ipairs(nicheCols) do
		F.place(R.Niches, ("NI%d_%s"):format(i, sk), ("2 6 5 11 1 1.4 %s N\n1 7 3 4 1 2.5 %s"):format(Dz.pane, Dz.ledge), ZN, FK.wallMap("z", sd.roomF, sd.sg, 8 * k, 0), {})
	end
end

-- vines over the lip (VINE slot): Vine_Hang 4 x 12 hanging from the cap (Y 26 to 14), d 1.75, the M5 hanger slots; 3 a wall; `x2` Neon and `trim` alternate, every second sways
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
					local glow = (n % 2 == 1) and nn()
					F.mesh(Vn, ("Drape_%s%d"):format(sk, n), "Vine_Hang", X, 26, Z, 4, 12, 1.5, 90, glow and Dz.vineA or Dz.vineB, ZN,
						{ hang = true, double = true, N = glow or nil, amb = (n % 2 == 0) and F.sway(Vector3.new(X, 26, Z), Vector3.new(0, 0, 1), 5, 2.4) or nil })
				end
			end
		end
	end
end

-- wall tops (3.4 e): TOP-TREE (Crystal 4 x 10 x 4 + a Neon ball) and TOP-BUSH (Rock_A 4 x 3 x 4) alternate in the M5 topper gaps (cap top Y 29); a mound 16 past each TOP-BUSH, 5 at most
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
						F.mesh(Tp, ("TopCrystal%d"):format(nT), "Crystal", X, 29, zc, 4, 10, 4, 45 * nT % 90, Dz.topTree, ZN, {})
						F.round(Tp, ("TopCrystal%d_Tip"):format(nT), "Ball", X, 38.6, zc, 1.4, 1.4, 1.4, Dz.tip, ZN, { N = nn() or nil })
					else
						F.mesh(Tp, ("TopRock%d"):format(nT), "Rock_A", X, 29, zc, 4, 3, 4, 90, Dz.topRock, ZN, {})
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

-- the throat's tops (3.4 g): one TOP-TREE (left wall u 8, right wall u 20) and one drape (left u 24, right u 14); nothing below Y 20 (the drape is 6 tall)
do
	local Th = sub(Dress, "Throat")
	for _, e in ipairs({ { "L", 8, 24 }, { "R", 20, 14 } }) do
		local sg = (e[1] == "L") and 1 or -1
		local f = (e[1] == "L") and TL or (2 * CX - TL)
		local X = f + sg * 0.5
		F.mesh(Th, "Crystal_" .. e[1], "Crystal", X, 29, g + e[2], 4, 8, 4, 0, Dz.topTree, ZN, {})
		local vx = f + sg * 1.75
		F.mesh(Th, "Drape_" .. e[1], "Vine_Hang", vx, 26, g + e[3], 4, 6, 1.5, 90, Dz.vineB, ZN,
			{ hang = true, double = true, amb = F.sway(Vector3.new(vx, 26, g + e[3]), Vector3.new(0, 0, 1), 5, 2.4) })
	end
end

-- the gate into the zone (3.4 i): each tower's crown boxes become a moon-rock cap (Rock_A, the TOP-BUSH piece); a bracket and a lantern ball (swaying, light, built off) on its approach face at Y 14
do
	local Gt = R.Gate
	for ti, t in ipairs({ { 180, 188 }, { 224, 232 } }) do
		local cx = (t[1] + t[2]) / 2
		F.mesh(Gt, "Crown" .. ti, "Rock_A", cx, 40, g - 1, 4, 3, 4, 90 * ti, Dz.gateTop, ZN, {})
		local bx = (ti == 1) and 184 or 227
		F.box(Gt, "LanternBracket" .. ti, bx, bx + 1, 15, 16, g - 7, g - 5, Dz.gateArm, ZN, {})
		local ball = F.round(Gt, "Lantern" .. ti, "Ball", bx + 0.5, 13, g - 6, 2, 2, 2, "lamp", ZN,
			{ N = true, amb = F.sway(Vector3.new(bx + 0.5, 16, g - 6), Vector3.new(1, 0, 0), 3, 3.0) })
		F.light(ball, "lamp", ZN)
	end
end

-- mountains behind the walls (3.4 h): each stepped mountain becomes one Hill_Mound; row 2 carries a Crystal at three times the TOP-TREE's size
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
					F.mesh(Mo, ("Hill%d%s_Crystal"):format(mi, sk), "Crystal", cx, m[3] - 0.7, cz, 12, 30, 12, 0, Dz.topTree, ZN, {}) -- static (behind the wall; the tagged-mover cap)
				end
			end
		end
	end
end

-- ground cover (3.4 f; 3.8): flame and ember drifts of 3 (1.5 tall), tufts, cracked-ground seams, the worn trail
local drifts = {}
do
	local Gc = sub(Dress, "Ground")
	local OFF = { { 0, 0, 0 }, { 3, 2, 60 }, { -2, 3.5, 120 } }
	for di, dc in ipairs({ { 58, -30 }, { 120, 32 }, { 172, -28 } }) do -- even zone: v as the spec
		local Dd = sub(Gc, "Drift" .. di)
		drifts[di] = Vector3.new(CX + dc[2], 0, g + dc[1])
		for oi, o in ipairs(OFF) do
			nFlower += 1
			local glow = (oi % 2 == 1) and nn()
			F.mesh(Dd, ("Flower%d"):format(oi), "Flower_Heads", CX + dc[2] + o[2], 0, g + dc[1] + o[1], 4, 1.5, 3, o[3], glow and Dz.flower or Dz.flower2, ZN, { N = glow or nil })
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

-- life (3.6): two star motes (Neon) at the crater and the second drift, two moonlets circling over the lane, no birds; star-mote emitter (rising)
do
	local Lf = sub(Dress, "Life")
	for i, h in ipairs({ craterPos or Vector3.new(XR + 11, 0, g + 71), drifts[2] }) do
		F.mesh(Lf, "StarMote" .. i, "Critter_Butterfly", h.X, 2, h.Z, 1.2, 0.2, 1, 45 * i, Dz.star, ZN,
			{ N = true, double = true, amb = F.path("flutter", Vector3.new(h.X, 2.1, h.Z), 6, 3, nil) })
	end
	local home = Vector3.new(CX, 45, g + 115)
	F.mesh(Lf, "Moonlet1", "Rock_A", home.X + 30, 45, home.Z, 2, 1.6, 2, 0, Dz.moonlet, ZN, { cy = 45.8, amb = F.path("circle", home, 30, 4, nil) })
	F.mesh(Lf, "Moonlet2", "Rock_A", home.X + 22, 45, home.Z, 2, 1.6, 2, 90, Dz.moonlet, ZN, { cy = 45.8, amb = F.path("circle", home, 22, 4, nil) })
	local Eff = require(brick.Effects)
	local hp = mk(Lf, "StarMotes", CX - 30, g + 40, CX + 30, g + 190, 0.5, 1, P.zone[ZN].wallA, { invisible = true, nocollide = true, noshadow = true })
	hp:SetAttribute("HFB_Smooth", true)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "StarMotes"
	pe.Texture = (type(Eff.square) == "string") and Eff.square or ""
	pe.Color = ColorSequence.new((F.colour(ZN, Dz.spark)))
	pe.Size = NumberSequence.new(0.3)
	pe.LightEmission = 0.8
	pe.Lifetime = NumberRange.new(6, 8)
	pe.Rate = 5
	pe.Speed = NumberRange.new(0.8, 1.2)
	pe.SpreadAngle = Vector2.new(15, 15)
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Enabled = false
	pe.Parent = hp
	F.tagIt(hp, "HFB_AmbEmit", { Range = 200 })
end

-- hero B, the dish station (3.6): the mast and the three dish boxes (HeroB_2..5) become one Atomic Model `DishTop` tagged HFB_AmbSpin about the world Y axis through the mast, 6 deg/s.
-- Frame: X = CX - 60 - q, Z = g + 160 + p (the mast is centred on both). They stop colliding (Spin is refused on a colliding part).
do
	local px, pz = CX - 60, g + 160
	local m = R.HeroB:FindFirstChild("DishTop")
	if not m then
		m = Instance.new("Model")
		m.Name = "DishTop"
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end
	local n = 0
	for _, nm in ipairs({ "HeroB_2", "HeroB_3", "HeroB_4", "HeroB_5" }) do
		local d = R.HeroB:FindFirstChild(nm, true)
		if d then n += 1; d.CanCollide = false; d.CanQuery = false; d.CanTouch = false; d.Parent = m end
	end
	if n ~= 4 then log("BuildZone6: FAIL the dish station's mast and dish boxes HeroB_2..5 not all found (" .. n .. ")"); fails += 1 end
	m.WorldPivot = CFrame.new(px, 44, pz)
	for _, t in ipairs(CollectionService:GetTags(m)) do CollectionService:RemoveTag(m, t) end
	F.tagIt(m, "HFB_AmbSpin", { Pivot = Vector3.new(px, 44, pz), Axis = Vector3.new(0, 1, 0), DegPerSec = 6 })
	m.Parent = R.HeroB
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
log(("BuildZone6: Region parts %d (before the M6 redecoration %d), Dress parts %d; kit instances %d (%s); kit triangles %d (as modelled)"):format(after, R:GetAttribute("M6Before"), dressParts, ks.inst, table.concat(byPiece, ", "), ks.tris))
log(("BuildZone6: Neon built %d (zone total %d), lights built %d, tags: %s"):format(ks.neon, neonOf(R), ks.lights, table.concat(tags, ", ")))
log(("BuildZone6: pilaster rule: %d moved (%s), %d dropped (%s)"):format(moved, table.concat(movedList, "; "), dropped, table.concat(dropList, "; ")))
local bad, nb = F.kitFlat()
check(("KITFLAT: %d flat plates and discs, no two overlap in area"):format(nb), #bad == 0, table.concat(bad, ",", 1, math.min(#bad, 3)))
check(("zone 6 Region %d parts <= 720 (budget 4.2)"):format(after), after <= 720)
check(("Neon %d <= 40"):format(neonOf(R)), neonOf(R) <= FK.NEON_CAP)
local zf, nboxes, nskip = WK.zfight(0.1)
for i, pr in ipairs(zf) do if i <= 30 then log(("BuildZone6: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
check("no Baseplate", workspace:FindFirstChild("Baseplate") == nil)
log(("BuildZone6: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
workspace:SetAttribute("HFB_BuildZone6Log", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildZone6Log", "ERROR " .. tostring(err))
	print("BuildZone6: ERROR " .. tostring(err))
	error("BuildZone6 failed: " .. tostring(err), 0)
end
