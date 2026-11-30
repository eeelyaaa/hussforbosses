if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-B-Z5 (builder, 2026-11-30): zone 5 Lava Bricks redecorated to requirements/m6-map-build-spec.md 3.4 and 3.8 (direction A: studs stay on everything built; what grows, flows or hangs is a
-- round kit mesh cloned from ServerStorage.KitScratch; critters, sway, bob, the lava fall and the embers are tagged for Controllers/Ambient). The layout is untouched: floor, lane, kerbs, walls,
-- the guards, the roam box, the pads, the hazard way, the volcano and the forge chimney bodies stay as BuildZones made them. Same method and file shape as BuildZone3.lua / BuildZone4.lua.
-- Run order: ... BuildZones.lua -> BuildZone5.lua (this; re-runnable on its own: it clears what it made and the M5 fill it replaces, then builds again).
--   require(game.ServerStorage.DevSync:Clone()).run("BuildZone5.lua")
-- Zone 5 is ODD: the bay (the volcano) is on the LEFT wall, the forge chimney (hero B) behind the right. Signatures: the ribcage (SA, bay side u 62) and the lava fall with its channel (SB, right u 96).
-- The zone stays daytime (style guide: no zone is dark): glow is Neon parts (lava, flames, embers) and real lights only as tagged AmbLight (built off, 4 in all).
-- Removed (spec 3.4): the M5 shoulder slots (Props), toppers, hangers, scatter plates, the niche item boxes, the stepped mountains, the gate towers' crown boxes, the volcano's three ember cubes stay
-- (they get Bob) and its core, the forge's three smoke boxes become Blob_B.
-- Every colour is a role of Skins/brickbrawl/Dressing (fill.zones[5], kit.shared, zone5) or a Tokens colour: none lives here. Placement is deterministic (no random).
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Dressing")) then
	error("BuildZone5: ReplicatedStorage.Skins.brickbrawl.Tokens / Dressing missing; run the DevSync sync first", 0)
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
local Dz, Dkit = Dr.zone5, Dr.kit
if not (Dz and Dkit and Dkit.meshes and Dkit.shared and Dr.fill and Dr.fill.zones and Dr.fill.zones[5]) then
	error("BuildZone5: Dressing.zone5 / kit / fill missing in the place's synced Skins; run the DevSync sync first", 0)
end
local F = FK.new({ K = K, P = P, C = C, fill = Dr.fill, StudLook = StudLook, CollectionService = CollectionService, kit = Dkit })
local ks = F.kitStats

local lines = {}
local function log(s) print(s); table.insert(lines, s) end
local fails = 0
local function check(label, ok, detail)
	log(("BuildZone5: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end
local function neonOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") and d.Material == Enum.Material.Neon then c += 1 end end return c end

local function main()
local ZN = 5
local REG = ZC.M5.REGION
local CX = ZC.LANE.origin.X
local HW = REG.ROOM_WIDTH / 2
local XL, XR = CX - HW, CX + HW
local g = ZC.M5.FALLBACK_AREA.GATE_FIRST + ZC.M5.FALLBACK_AREA.GATE_STEP * (ZN - 1) -- gate Z of zone 5 (u = studs past it)
local BAY_MID = (REG.ROOM_START + REG.ROOM_END) / 2
local THROAT = REG.THROAT_LEN
local TL = CX - 18 - 1 -- the throat wall's inner face (left)
local BAY_Z0, BAY_Z1 = BAY_MID - 12, BAY_MID + 12

local Zones = workspace:FindFirstChild("Zones")
local R = Zones and Zones:FindFirstChild("Z5") and Zones.Z5:FindFirstChild("Region")
if not R then error("BuildZone5: Workspace.Zones.Z5.Region missing; run BuildZones.lua first", 0) end
for _, nm in ipairs({ "Props", "Toppers", "Hangers", "Niches", "FloorFill", "Mountains", "Landmark", "HeroB", "Gate" }) do
	if not R:FindFirstChild(nm) then error("BuildZone5: Region." .. nm .. " missing; run BuildZones.lua first", 0) end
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
for _, nm in ipairs({ "HeroB_6", "HeroB_7", "HeroB_8", "SmokeA", "SmokeB", "SmokeC" }) do -- the forge's three smoke boxes (and a previous run's meshes): Blob_B replaces them
	local d = R.HeroB:FindFirstChild(nm)
	if d then d:Destroy() end
end
for _, nm in ipairs({ "PlumeA", "PlumeB", "PlumeC" }) do
	local d = R.Landmark:FindFirstChild(nm)
	if d then d:Destroy() end
end
local Dress = folder(R, "Dress")
local function sub(parent, name) return folder(parent, name) end

-- Neon: at most 40 a zone (FK.NEON_CAP). What the heroes already carry counts; the ones the recipe names are reserved; the rest of the optional glow takes from what is left.
local RESERVE = 17 -- 4 niche panes, 2 gate lanterns, the brazier flame, the fall, the channel, 4 seams, 2 fireflies, 2 spare
local neonLeft = FK.NEON_CAP - neonOf(R) - RESERVE
local function nn() if neonLeft > 0 then neonLeft -= 1 return true end return false end

-- ---------------------------------------------------------------- frames
local SIDES = { L = { roomF = XL, sg = 1, hasBay = true }, R = { roomF = XR, sg = -1, hasBay = false } } -- zone 5 is odd: the bay (the volcano) on the left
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

-- ---------------------------------------------------------------- shared recipe pieces (3.4 a, zone 5 column)
local nTree, nBush, nFlower, nTuft = 0, 0, 0, 0
local function sway(hx, hy, hz, odd, deg, period)
	return F.sway(Vector3.new(hx, hy, hz), odd and Vector3.new(0, 0, 1) or Vector3.new(1, 0, 0), deg or 1.5, period or 3.6)
end
-- TREE-L: Dead_Tree 7 x 14 x 6 on the planter (d 3, Y 1); turned 90 so its 6 studs run across d (d 0..6: the 2-stud overhang the rule allows). TEAM CALL M6-BZ5-1: `mass`, not `trim` (near-black).
local function deadL(c, P0, tag, a)
	nTree += 1
	cmesh(c, P0, tag .. "_DeadL", "Dead_Tree", a, 3, 1, 7, 14, 6, 90, Dz.deadL, {})
end
-- TREE-S: Dead_Tree 4.5 x 8 x 4 (d 1..5)
local function deadS(c, P0, tag, a)
	nTree += 1
	cmesh(c, P0, tag .. "_DeadS", "Dead_Tree", a, 3, 1, 4.5, 8, 4, 90, Dz.deadS, {})
end
-- BUSH: Rock_A 4 x 3 x 4
local function bush(c, P0, tag, a, d, yb)
	nBush += 1
	cmesh(c, P0, tag .. "_Rock", "Rock_A", a, d, yb, 4, 3, 4, (nBush % 4) * 90, Dz.rock, {})
end
-- FLOWER: a flame (Tuft 2 x 2.5 x 2, `pop` Neon, sways; 1.5 tall on the floor) alternating with an ember bed (Tuft `x2`)
local function flower(c, P0, tag, a, d, yb, yaw)
	nFlower += 1
	local ht = ((yb or 0) >= 1) and 2.5 or 1.5
	local flame = (nFlower % 2 == 1) and nn()
	cmesh(c, P0, tag .. (flame and "_Flame" or "_Embers") .. nFlower, "Tuft", a, d, yb or 0, 2, ht, 2, yaw or (50 * nFlower % 360), flame and Dz.flame or Dz.flame2,
		{ double = true, N = flame or nil, ambf = flame and function(X, Z) return F.sway(Vector3.new(X, (yb or 0) + 0.2, Z), Vector3.new(1, 0, 0), 4, 1.6) end or nil })
end
local function tuft(c, P0, tag, a, d, col)
	nTuft += 1
	return cmesh(c, P0, tag .. "_Tuft" .. nTuft, "Tuft", a, d, 0, 2, 1.5, 2, 70 * nTuft % 360, col or Dz.tuft, { double = true })
end
local function rockB(c, P0, tag, a) return cmesh(c, P0, tag .. "_RockB", "Rock_B", a, 2, 0, 4, 5, 8, 0, Dz.rock, { collide = true }) end
local function rockA(c, P0, tag, a) return cmesh(c, P0, tag .. "_RockA", "Rock_A", a, 2.2, 0, 3.6, 3, 4, 180, Dz.rockHi, {}) end

-- ---------------------------------------------------------------- clusters (3.4 b; the cube clusters are cut down as zones 3 and 4: TEAM CALL M6-BZ4-2)
local function G1(c, P0, tag)
	deadL(c, P0, tag, 4); deadS(c, P0, tag, 12); bush(c, P0, tag, 8, 3.2, 1); flower(c, P0, tag, 14.5, 5.5); tuft(c, P0, tag, 1.5, 5); tuft(c, P0, tag, 9.5, 6.2)
end
local function G2(c, P0, tag)
	rockB(c, P0, tag, 4); rockA(c, P0, tag, 8.5); bush(c, P0, tag, 11.5, 3, 1); tuft(c, P0, tag, 2, 5.5); flower(c, P0, tag, 6.5, 5.6)
end
-- G3: the stack (crates, barrel) and the brazier (the M5 lantern post replaced): foot, stem, bowl and a flame Tuft 2 x 3 x 2 `x1` Neon, swaying, with the zone's light
local brazierFlame
local function G3(c, P0, tag)
	cbox(c, P0, tag .. "_CrateA", 0, 3, 1, 4, 2, 4, Dz.crateA, { collide = true })
	cbox(c, P0, tag .. "_CrateB", 1, 3, 4, 6, 2, 4, Dz.crateB, { collide = true })
	cround(c, P0, tag .. "_Barrel", "Cylinder", 5.5, 3, 1, 3, 2, Dz.barrel, { collide = true })
	cbox(c, P0, tag .. "_BrazierFoot", 7.5, 9.5, 1, 2, 2.5, 4, Dz.foot, { collide = true })
	cbox(c, P0, tag .. "_BrazierStem", 8, 9, 2, 3.4, 3, 4, Dz.stem, { collide = true })
	cbox(c, P0, tag .. "_BrazierBowl", 7.2, 9.8, 3.4, 4.4, 2.4, 4, Dz.bowl, { collide = true })
	local fl = cmesh(c, P0, tag .. "_Flame", "Tuft", 8.5, 3.2, 4.4, 2, 3, 2, 20, Dz.brazierFlame, { N = true, double = true, ambf = function(X, Z) return F.sway(Vector3.new(X, 4.6, Z), Vector3.new(1, 0, 0), 4, 1.4) end })
	if fl then F.light(fl, "lamp", ZN); brazierFlame = fl end
	tuft(c, P0, tag, 11, 5.2); flower(c, P0, tag, 12.5, 3, 1, 0)
end
local function G4(c, P0, tag)
	local dz = fit(c.Z(0), c.Z(9), 3, tag .. "_Fence") -- one shift for the whole fence (its rail must meet its posts)
	if not dz then return end
	for i, a in ipairs({ 0, 8 }) do cbox(c, P0, tag .. "_Post" .. i, a, a + 1, 1, 4, 3, 4, Dz.fence, { collide = true, dz = dz }) end
	cbox(c, P0, tag .. "_Rail", 1, 8, 2, 3, 3, 4, Dz.rail, { collide = true, dz = dz })
	flower(c, P0, tag, 4, 5.3); flower(c, P0, tag, 11, 5.6); tuft(c, P0, tag, 14, 5.4)
end
-- SA, the ribcage (length 18): five half-ribs (Arch 5.5 across d, 1.2 thick along a, d -1.5..4, so each rises from the shoulder and curls back into the wall), a skull boulder, two flames
local function SA(c, P0, tag)
	for i, e in ipairs({ { 2, 9 }, { 5.5, 11 }, { 9, 12 }, { 12.5, 11 }, { 16, 9 } }) do
		cmesh(c, P0, tag .. "_Rib" .. i, "Arch", e[1], 1.25, 1, 5.5, e[2], 1.2, 0, Dz.rib, {})
	end
	cmesh(c, P0, tag .. "_Skull", "Rock_B", 19, 3, 1, 4, 3.5, 4, 90, Dz.skull, {})
	flower(c, P0, tag, 7.2, 5.6); flower(c, P0, tag, 14, 5.4)
end
-- SB, the lava fall and channel (length 16): the fall (a Neon box down the wall face from the lip, Flow tag, with a light), the channel plate on the planter, four basalt columns, two rocks
local fallPart
local function SB(c, P0, tag)
	local fall = cbox(c, P0, tag .. "_Fall", 6.3, 9.7, 2, 25.7, 1.3, 1.8, Dz.fall, { N = true })
	if fall then
		F.tagIt(fall, "HFB_AmbFlow", { SpeedU = 0, SpeedV = 1.2 })
		F.light(fall, "pop", ZN, 14)
		fallPart = fall
	end
	local ch = cbox(c, P0, tag .. "_Channel", 4, 12, 1, 1.2, 2.5, 3.5, Dz.channel, { N = true, smooth = true })
	if ch then F.tagIt(ch, "HFB_AmbFlow", { SpeedU = 0.4, SpeedV = 0 }) end
	for i, e in ipairs({ { 1.5, 3, 7, Dz.colA }, { 3.3, 2.8, 10, Dz.colB }, { 13, 3, 5, Dz.colA }, { 14.8, 3, 8, Dz.colB } }) do
		cround(c, P0, tag .. "_Column" .. i, "Cylinder", e[1], e[2], 1, e[3], 2, e[4], {})
	end
	cmesh(c, P0, tag .. "_RockA", "Rock_A", 5, 5.6, 0, 3, 1.5, 3, 20, Dz.rock, {})
	cmesh(c, P0, tag .. "_RockB", "Rock_A", 11.5, 5.5, 0, 3, 1.5, 3, 110, Dz.rockHi, {})
end

local Shoulder = sub(Dress, "Shoulder")
local plan = { -- 3.4 (c): the bay side (left here) has no C
	{ "L", 39, 16, false, "G1" }, { "L", 62, 18, false, "SA" }, { "L", 130, 16, false, "G2" }, { "L", 158, 18, true, "G1" }, { "L", 182, 14, false, "G3" },
	{ "R", 36, 14, false, "G2" }, { "R", 62, 18, false, "G1" }, { "R", 96, 16, false, "SB" }, { "R", 130, 16, false, "G4" }, { "R", 158, 18, true, "G1" }, { "R", 182, 14, true, "G2" },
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
local swagSpans = { L = { { 50, 62 }, { 82, 94 }, { 146, 158 } }, R = { { 50, 62 }, { 82, 94 }, { 115, 127 }, { 146, 158 } } }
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

-- niche panes (N-8, B extra): a glowing pane (zone 5 `pop`, Neon) and a sill
for _, sk in ipairs({ "L", "R" }) do
	local sd = SIDES[sk]
	for i, k in ipairs(nicheCols) do
		F.place(R.Niches, ("NI%d_%s"):format(i, sk), ("2 6 5 11 1 1.4 %s N\n1 7 3 4 1 2.5 %s"):format(Dz.pane, Dz.ledge), ZN, FK.wallMap("z", sd.roomF, sd.sg, 8 * k, 0), {})
	end
end

-- vines over the lip (VINE slot): Vine_Hang 4 x 12 hanging from the cap (Y 26 to 14), d 1.75, the M5 hanger slots; 3 a wall; `pop` Neon and `mass` alternate, every second sways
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
					F.mesh(Vn, ("Lava_%s%d"):format(sk, n), "Vine_Hang", X, 26, Z, 4, 12, 1.5, 90, glow and Dz.vineA or Dz.vineB, ZN,
						{ hang = true, double = true, N = glow or nil, amb = (n % 2 == 0) and F.sway(Vector3.new(X, 26, Z), Vector3.new(0, 0, 1), 5, 2.4) or nil })
				end
			end
		end
	end
end

-- wall tops (3.4 e): TOP-TREE (Dead_Tree 6 x 10 x 5) and TOP-BUSH (Rock_B 6 x 4 x 5) alternate in the M5 topper gaps (cap top Y 29); a mound 16 past each TOP-BUSH, 5 at most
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
						F.mesh(Tp, ("TopDead%d"):format(nT), "Dead_Tree", X, 29, zc, 6, 10, 5, 90, Dz.topTree, ZN, {})
					else
						F.mesh(Tp, ("TopRock%d"):format(nT), "Rock_B", X, 29, zc, 6, 4, 5, 90, Dz.topRock, ZN, {})
						table.insert(tbush, Vector3.new(X, 33, zc))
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

-- the throat's tops (3.4 g): one TOP-TREE (left wall u 8, right wall u 20) and one lava drape (left u 24, right u 14); nothing below Y 20 (the drape is 6 tall)
do
	local Th = sub(Dress, "Throat")
	for _, e in ipairs({ { "L", 8, 24 }, { "R", 20, 14 } }) do
		local sg = (e[1] == "L") and 1 or -1
		local f = (e[1] == "L") and TL or (2 * CX - TL)
		local X = f + sg * 0.5
		F.mesh(Th, "Dead_" .. e[1], "Dead_Tree", X, 29, g + e[2], 5, 8, 4, 90, Dz.topTree, ZN, {})
		local vx = f + sg * 1.75
		F.mesh(Th, "Drape_" .. e[1], "Vine_Hang", vx, 26, g + e[3], 4, 6, 1.5, 90, Dz.vineB, ZN,
			{ hang = true, double = true, amb = F.sway(Vector3.new(vx, 26, g + e[3]), Vector3.new(0, 0, 1), 5, 2.4) })
	end
end

-- the gate into the zone (3.4 i): each tower's crown boxes become a basalt cap (Rock_B, the TOP-BUSH piece); a bracket and a lantern ball (swaying, light, built off) on its approach face at Y 14
do
	local Gt = R.Gate
	for ti, t in ipairs({ { 180, 188 }, { 224, 232 } }) do
		local cx = (t[1] + t[2]) / 2
		F.mesh(Gt, "Crown" .. ti, "Rock_B", cx, 40, g - 1, 5, 3.5, 5, 90 * ti, Dz.gateTop, ZN, {})
		local bx = (ti == 1) and 184 or 227
		F.box(Gt, "LanternBracket" .. ti, bx, bx + 1, 15, 16, g - 7, g - 5, Dz.gateArm, ZN, {})
		local ball = F.round(Gt, "Lantern" .. ti, "Ball", bx + 0.5, 13, g - 6, 2, 2, 2, "lamp", ZN,
			{ N = true, amb = F.sway(Vector3.new(bx + 0.5, 16, g - 6), Vector3.new(1, 0, 0), 3, 3.0) })
		F.light(ball, "lamp", ZN)
	end
end

-- mountains behind the walls (3.4 h): each stepped mountain becomes one Hill_Mound; row 2 carries a Dead_Tree at three times the TOP-TREE's size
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
					F.mesh(Mo, ("Hill%d%s_Dead"):format(mi, sk), "Dead_Tree", cx, m[3] - 0.7, cz, 18, 30, 15, 0, Dz.topTree, ZN, {}) -- static (behind the wall; the tagged-mover cap)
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
	for di, dc in ipairs({ { 58, 30 }, { 120, -32 }, { 172, 28 } }) do -- odd zones mirror v
		local Dd = sub(Gc, "Drift" .. di)
		drifts[di] = Vector3.new(CX + dc[2], 0, g + dc[1])
		for oi, o in ipairs(OFF) do
			nFlower += 1
			local flame = (oi % 2 == 1) and nn()
			F.mesh(Dd, ((flame and "Flame%d" or "Embers%d")):format(oi), "Tuft", CX + dc[2] + o[2], 0, g + dc[1] + o[1], 2, 1.5, 2, o[3], flame and Dz.flame or Dz.flame2, ZN,
				{ double = true, N = flame or nil, amb = flame and F.sway(Vector3.new(CX + dc[2] + o[2], 0.2, g + dc[1] + o[1]), Vector3.new(1, 0, 0), 4, 1.7) or nil })
		end
	end
	local Tf = sub(Gc, "Tufts")
	for i = 1, 12 do
		local u = 40 + 13 * i
		local v = ((i % 2 == 1) and 1 or -1) * (23 + (11 * i) % 17)
		if u + 1 <= 196 then F.mesh(Tf, "Tuft" .. i, "Tuft", CX + v, 0, g + u, 2, 1.5, 2, 70 * i % 360, Dz.tuft, ZN, { double = true }) end
	end
	local Sm = sub(Gc, "Seams") -- 3.8: four Neon seams 1 x 6 at the three drift centres and at (u 90, v 30)
	for i, s in ipairs({ { 58, 30 }, { 120, -32 }, { 172, 28 }, { 90, 30 } }) do
		F.plate(Sm, "Seam" .. i, CX + s[2] - 0.5, CX + s[2] + 0.5, g + s[1] - 3, g + s[1] + 3, Dz.seam, ZN, { N = true })
	end
	local Tr = sub(Gc, "Trail") -- the side without the bay (right, v > 0)
	for i, r in ipairs({ { 40, 70 }, { 76, 110 }, { 118, 150 }, { 158, 192 } }) do
		F.plate(Tr, "Trail" .. i, CX + 22, CX + 26, g + r[1], g + r[2], Dz.path, ZN)
	end
end

-- life (3.8): two bats round the volcano, two fireflies at the first and third drift; no perched birds; the embers
do
	local Lf = sub(Dress, "Life")
	local vx, vz = XL - 8, g + BAY_MID -- the volcano's core: d 6..10 into the bay, centred on the bay
	F.mesh(Lf, "Bat1", "Critter_Bird", vx + 16, 54, vz, 1.2, 1, 1.6, 0, Dz.bird, ZN, { amb = F.path("circle", Vector3.new(vx, 54, vz), 16, 7, nil) })
	F.mesh(Lf, "Bat2", "Critter_Bird", vx + 24, 54, vz, 1.2, 1, 1.6, 0, Dz.bird, ZN, { amb = F.path("circle", Vector3.new(vx, 54, vz), 24, 5, nil) })
	for i, di in ipairs({ 1, 3 }) do
		local h = drifts[di]
		F.mesh(Lf, "Firefly" .. i, "Critter_Butterfly", h.X, 2, h.Z, 1.2, 0.2, 1, 45 * i, Dz.firefly, ZN,
			{ N = true, double = true, amb = F.path("flutter", Vector3.new(h.X, 2.1, h.Z), 6, 3, nil) })
	end
	local Eff = require(brick.Effects)
	local hp = mk(Lf, "Embers", CX - 30, g + 40, CX + 30, g + 190, 0.5, 1, P.zone[ZN].wallA, { invisible = true, nocollide = true, noshadow = true })
	hp:SetAttribute("HFB_Smooth", true)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Embers"
	pe.Texture = (type(Eff.square) == "string") and Eff.square or ""
	pe.Color = ColorSequence.new((F.colour(ZN, Dz.ember)))
	pe.Size = NumberSequence.new(0.3)
	pe.LightEmission = 0.6
	pe.Lifetime = NumberRange.new(6, 8)
	pe.Rate = 8
	pe.Speed = NumberRange.new(1.5, 2.5)
	pe.SpreadAngle = Vector2.new(15, 15)
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Enabled = false
	pe.Parent = hp
	F.tagIt(hp, "HFB_AmbEmit", { Range = 200 })
end

-- hero A, the volcano (3.8): body, core and streams as built; the three ember cubes (Hero_11..13) bob (Amp 1.5, Period 2.5) and stop colliding (Bob is refused on a colliding part);
-- a plume of three Blob_B over the core at Y 60, 66, 73, each bobbing (Amp 1; 5, 6, 7 s)
do
	local vx, vz = XL - 8, g + BAY_MID
	local n = 0
	for _, nm in ipairs({ "Hero_11", "Hero_12", "Hero_13" }) do
		local d = R.Landmark:FindFirstChild(nm)
		if d then
			n += 1
			d.CanCollide = false; d.CanQuery = false; d.CanTouch = false
			F.tagIt(d, "HFB_AmbBob", { Amp = 1.5, Period = 2.5 })
		end
	end
	if n ~= 3 then log("BuildZone5: FAIL volcano ember cubes Hero_11..13 not all found (" .. n .. ")"); fails += 1 end
	for i, e in ipairs({ { "PlumeA", 6, 4, 5, 60, 5 }, { "PlumeB", 9, 6, 7, 66, 6 }, { "PlumeC", 12, 7, 10, 73, 7 } }) do
		F.mesh(R.Landmark, e[1], "Blob_B", vx, e[5], vz, e[2], e[3], e[4], 90 * i, Dz.plume, ZN, { cy = e[5] + e[3] / 2, amb = { tag = "HFB_AmbBob", attrs = { Amp = 1, Period = e[6] } } })
	end
end

-- hero B, the forge chimney (3.8): its three smoke boxes (HeroB_6..8) become Blob_B 4 x 3 x 3, 6 x 4 x 5, 8 x 5 x 6 at the same heights, bobbing (Amp 1, Period 5). Frame: X = CX + 60 + q, Z = g + 160 + p.
do
	local ox, oz = CX + 60, g + 160
	-- the boxes' centres (p, q): (1.5, 0.5) Y 68..71, (4, 2) Y 72..76, (-1.5, -1.5) Y 70..72
	for i, e in ipairs({ { "SmokeA", 0.5, 1.5, 68, 4, 3, 3 }, { "SmokeB", 2, 4, 72, 6, 4, 5 }, { "SmokeC", -1.5, -1.5, 70, 8, 5, 6 } }) do
		F.mesh(R.HeroB, e[1], "Blob_B", ox + e[2], e[4], oz + e[3], e[5], e[6], e[7], 90 * i, Dz.smoke, ZN, { cy = e[4] + e[6] / 2, amb = { tag = "HFB_AmbBob", attrs = { Amp = 1, Period = 5 } } })
	end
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
log(("BuildZone5: Region parts %d (before the M6 redecoration %d), Dress parts %d; kit instances %d (%s); kit triangles %d (as modelled)"):format(after, R:GetAttribute("M6Before"), dressParts, ks.inst, table.concat(byPiece, ", "), ks.tris))
log(("BuildZone5: Neon built %d (zone total %d), lights built %d, tags: %s"):format(ks.neon, neonOf(R), ks.lights, table.concat(tags, ", ")))
log(("BuildZone5: pilaster rule: %d moved (%s), %d dropped (%s)"):format(moved, table.concat(movedList, "; "), dropped, table.concat(dropList, "; ")))
local bad, nb = F.kitFlat()
check(("KITFLAT: %d flat plates and discs, no two overlap in area"):format(nb), #bad == 0, table.concat(bad, ",", 1, math.min(#bad, 3)))
check(("zone 5 Region %d parts <= 720 (budget 4.2)"):format(after), after <= 720)
check(("Neon %d <= 40"):format(neonOf(R)), neonOf(R) <= FK.NEON_CAP)
local zf, nboxes, nskip = WK.zfight(0.1)
for i, pr in ipairs(zf) do if i <= 30 then log(("BuildZone5: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
check("no Baseplate", workspace:FindFirstChild("Baseplate") == nil)
log(("BuildZone5: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
workspace:SetAttribute("HFB_BuildZone5Log", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildZone5Log", "ERROR " .. tostring(err))
	print("BuildZone5: ERROR " .. tostring(err))
	error("BuildZone5 failed: " .. tostring(err), 0)
end
