if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-B-Z1 (builder, 2026-11-30): zone 1 Brick Meadow redecorated to requirements/m6-map-build-spec.md 3.4 and 3.5 (direction A: studs stay on everything built; what grows,
-- flows or hangs is a round kit mesh cloned from ServerStorage.KitScratch; critters, sway, sails and petals are tagged for Controllers/Ambient). The layout is untouched:
-- floor, lane, kerbs, walls, the guards, the roam box, the pads, the hazard way, both heroes' bodies stay as BuildZones made them.
-- Run order: ... BuildZones.lua -> BuildZone1.lua (this; re-runnable on its own: it clears what it made and the M5 fill it replaces, then builds again).
--   require(game.ServerStorage.DevSync:Clone()).run("BuildZone1.lua")
-- Removed from zone 1 (spec 3.4): the M5 shoulder slots (Props), toppers, hangers, scatter plates, the niche item boxes, the stepped mountains, the great oak's boxes and the
-- windmill's rotor boxes. New (all under Region.Dress unless it replaces a part of its own folder): clusters G1..G4, SA hay cart, SB pond, planter ledges, pennant swags, niche panes,
-- vines, wall-top trees and mounds, throat tops, mountains as Hill_Mound, ground cover, trail, life, the Sails model and the oak's two blobs.
-- Every colour is a role of Skins/brickbrawl/Dressing (fill.zones[1], kit.shared, zone1) or a Tokens colour: none lives here. Placement is deterministic (no random).
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Dressing")) then
	error("BuildZone1: ReplicatedStorage.Skins.brickbrawl.Tokens / Dressing missing; run the DevSync sync first", 0)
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
local Dz, Dkit, Dwater = Dr.zone1, Dr.kit, Dr.water
if not (Dz and Dkit and Dkit.meshes and Dkit.shared and Dwater and Dr.fill and Dr.fill.zones and Dr.fill.zones[1]) then
	error("BuildZone1: Dressing.zone1 / kit / water / fill missing in the place's synced Skins; run the DevSync sync first", 0)
end
local F = FK.new({ K = K, P = P, C = C, fill = Dr.fill, StudLook = StudLook, CollectionService = CollectionService, kit = Dkit })
local ks = F.kitStats

local lines = {}
local function log(s) print(s); table.insert(lines, s) end
local fails = 0
local function check(label, ok, detail)
	log(("BuildZone1: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end

local function main()
local ZN = 1
local REG = ZC.M5.REGION
local CX = ZC.LANE.origin.X
local HW = REG.ROOM_WIDTH / 2
local XL, XR = CX - HW, CX + HW
local g = ZC.M5.FALLBACK_AREA.GATE_FIRST -- gate Z of zone 1 (u = studs past it)
local BAY_MID = (REG.ROOM_START + REG.ROOM_END) / 2
local BAY_Z0, BAY_Z1 = BAY_MID - 12, BAY_MID + 12
local THROAT = REG.THROAT_LEN
local TL = CX - 18 - 1 -- the throat wall's inner face (left)
local ROAM = REG.ROAM_HALF_WIDTH -- 42: the roam box is abs(v) <= ROAM

local Zones = workspace:FindFirstChild("Zones")
local R = Zones and Zones:FindFirstChild("Z1") and Zones.Z1:FindFirstChild("Region")
if not R then error("BuildZone1: Workspace.Zones.Z1.Region missing; run BuildZones.lua first", 0) end
for _, nm in ipairs({ "Props", "Toppers", "Hangers", "Niches", "FloorFill", "Mountains", "Landmark", "HeroB" }) do
	if not R:FindFirstChild(nm) then error("BuildZone1: Region." .. nm .. " missing; run BuildZones.lua first", 0) end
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
for _, d in ipairs(R.Landmark:GetChildren()) do
	local i = tonumber(d.Name:match("^Hero_(%d+)$"))
	if d.Name == "Sails" or (i and i >= 9) then d:Destroy() end
end
for _, d in ipairs(R.HeroB:GetChildren()) do if d.Name ~= "HeroB_1" then d:Destroy() end end
local Dress = folder(R, "Dress")
local function sub(parent, name) return folder(parent, name) end

-- ---------------------------------------------------------------- frames
local SIDES = { L = { roomF = XL, sg = 1, hasBay = true }, R = { roomF = XR, sg = -1, hasBay = false } } -- zone 1 is odd: the bay (and the hay cart) on the left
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
-- else it is dropped. (TEAM CALL M6-BZ1-2: when +a does not fit, up to 8 studs toward -a before a drop, so the hay cart's bale survives.)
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
-- a box: a0..a1 along the wall, d0..d1 out from the wall's inner face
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
-- a kit mesh centred on (a, d); sx is along world X (the d direction at yaw 0), sz along world Z. fl.ambf(X, Z) -> amb record built at the final spot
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
-- a Cylinder or Ball: fl.axis "y" | "a" (along the wall) | "d" (out from the wall); Cylinder sx = length along the axis, sy = diameter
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

-- ---------------------------------------------------------------- shared recipe pieces (3.4 a)
local FLW = Dz.flowers
local nTree, nBush, nFlower, nTuft = 0, 0, 0, 0
local function sway(hx, hy, hz, odd, deg, period)
	return F.sway(Vector3.new(hx, hy, hz), odd and Vector3.new(0, 0, 1) or Vector3.new(1, 0, 0), deg or 1.5, period or 3.6)
end
-- TREE-L: trunk 2 x 16 x 2 on the planter (d 2..4, Y 1..17) + Blob_A 10 x 7 x 10 centred d 4.5, base Y 16 (the canopy hangs over the roam edge above Y 14 only)
local function treeL(c, P0, tag, a)
	nTree += 1
	local z = c.Z(a)
	local dz = fit(z - 1, z + 1, 2, tag .. "_TreeL")
	if not dz then return end
	cbox(c, P0, tag .. "_TreeL_Trunk", a - 1, a + 1, 1, 17, 2, 4, Dz.trunk, { collide = true, dz = dz })
	local n = nTree
	cmesh(c, P0, tag .. "_TreeL_Canopy", "Blob_A", a, 4.5, 16, 10, 7, 10, 37 * n % 90, (n % 2 == 1) and "leaf" or "leaf2",
		{ dz = dz, ambf = function(X, Z) return sway(c.X(3), 17, Z, n % 2 == 1) end })
end
-- TREE-S: trunk 2 x 9 x 2 + Blob_B, base Y 9. (TEAM CALL M6-BZ1-1: canopy 5.5 x 5 x 5 at d 3.25, yaw 0 or 180: the spec's 7 x 5 x 6 at d 4.5 hangs 4 studs over the roam edge at Y 9..14,
-- where the rule allows 2)
local function treeS(c, P0, tag, a)
	nTree += 1
	local z = c.Z(a)
	local dz = fit(z - 1, z + 1, 2, tag .. "_TreeS")
	if not dz then return end
	cbox(c, P0, tag .. "_TreeS_Trunk", a - 1, a + 1, 1, 10, 2, 4, Dz.trunk, { collide = true, dz = dz })
	local n = nTree
	cmesh(c, P0, tag .. "_TreeS_Canopy", "Blob_B", a, 3.25, 9, 5.5, 5, 5, (n % 2) * 180, (n % 2 == 1) and "leaf2" or "leaf",
		{ dz = dz, ambf = function(X, Z) return sway(c.X(3.25), 10, Z, n % 2 == 1) end })
end
local function bush(c, P0, tag, a, d, yb)
	nBush += 1
	cmesh(c, P0, tag .. "_Bush", "Blob_B", a, d, yb, 5, 3, 4, (nBush % 2) * 180, "leaf2", {})
end
local function flower(c, P0, tag, a, d, yb, yaw)
	nFlower += 1
	cmesh(c, P0, tag .. "_Flower" .. nFlower, "Flower_Heads", a, d, yb or 0, 4, 1.5, 3, yaw or (45 * nFlower % 360), FLW[nFlower % 3 + 1], {})
end
local function tuft(c, P0, tag, a, d, col, swaying)
	nTuft += 1
	return cmesh(c, P0, tag .. "_Tuft" .. nTuft, "Tuft", a, d, 0, 2, 1.5, 2, 70 * nTuft % 360, col or "leaf2",
		{ double = true, ambf = swaying and function(X, Z) return F.sway(Vector3.new(X, 1.5, Z), Vector3.new(1, 0, 0), 3, 2.4) end or nil })
end
-- rocks are modelled to the shoulder: Rock_B 4 (d) x 5 x 8 (a), Rock_A 3.6 x 3 x 4: the spec's 8 x 5 x 6 / 4 x 3 x 4 at d 3 would stand 3 studs into the roam (TEAM CALL M6-BZ1-1)
local function rockB(c, P0, tag, a) return cmesh(c, P0, tag .. "_RockB", "Rock_B", a, 2, 0, 4, 5, 8, 0, Dz.rock, { collide = true }) end
local function rockA(c, P0, tag, a) return cmesh(c, P0, tag .. "_RockA", "Rock_A", a, 2.2, 0, 3.6, 3, 4, 180, Dz.rock, {}) end
local birds = 0
local function bird(c, P0, tag, a, d, y)
	birds += 1
	cmesh(c, P0, tag .. "_Bird", "Critter_Bird", a, d, y, 1.2, 1, 1.6, 60 * birds, Dz.bird, { ambf = function(X, Z) return F.path("hop", Vector3.new(X, y + 0.2, Z), nil, nil, 4) end })
end

-- ---------------------------------------------------------------- clusters (3.4 b)
local function G1(c, P0, tag)
	treeL(c, P0, tag, 4); treeS(c, P0, tag, 12); bush(c, P0, tag, 8, 3.2, 1); flower(c, P0, tag, 14.5, 5.5); tuft(c, P0, tag, 1.5, 5); tuft(c, P0, tag, 9.5, 6.2)
end
local function G2(c, P0, tag)
	rockB(c, P0, tag, 4); rockA(c, P0, tag, 8.5); bush(c, P0, tag, 11.5, 3, 1); tuft(c, P0, tag, 2, 5.5); tuft(c, P0, tag, 10, 5.8); flower(c, P0, tag, 6.5, 5.6)
end
local lanternBall
local function G3(c, P0, tag, withLight)
	cbox(c, P0, tag .. "_CrateA", 0, 3, 1, 4, 2, 4, Dz.trunk, { collide = true })
	cbox(c, P0, tag .. "_CrateB", 1, 3, 4, 6, 2, 4, Dz.rail, { collide = true })
	cround(c, P0, tag .. "_Barrel", "Cylinder", 5.5, 3, 1, 3, 2, Dz.trunk, { collide = true })
	cbox(c, P0, tag .. "_LampPost", 8, 9, 1, 7, 3, 4, Dz.rail, { collide = true })
	local ball = cround(c, P0, tag .. "_Lantern", "Ball", 8.5, 3.5, 6.8, 1.4, 1.4, "lamp", { N = true })
	if ball and withLight then F.light(ball, "lamp", ZN); lanternBall = ball end
	tuft(c, P0, tag, 11, 5.2); flower(c, P0, tag, 12.5, 3, 1, 0)
end
local function G4(c, P0, tag)
	for i, a in ipairs({ 0, 7, 15 }) do cbox(c, P0, tag .. "_Post" .. i, a, a + 1, 1, 4, 3, 4, Dz.fence, { collide = true }) end
	cbox(c, P0, tag .. "_RailA", 1, 7, 2, 3, 3, 4, Dz.rail, { collide = true })
	cbox(c, P0, tag .. "_RailB", 8, 15, 2, 3, 3, 4, Dz.rail, { collide = true })
	flower(c, P0, tag, 4, 5.3); flower(c, P0, tag, 11, 5.6)
	bird(c, P0, tag, 7.5, 3.5, 4)
end
-- SA, hay cart (length 18): the cart kept inside d <= 4 (the spec's bed d 2..5 and wheels at d 5.3 stand 1.3 into the roam at 3 tall; TEAM CALL M6-BZ1-1)
local function SA(c, P0, tag)
	cbox(c, P0, tag .. "_Bed", 2, 8, 2, 3, 1.1, 3.4, Dz.cart, { collide = true })
	for i, a in ipairs({ 3.2, 6.8 }) do cround(c, P0, tag .. "_Wheel" .. i, "Cylinder", a, 3.7, 0, 0.6, 2.4, Dz.wheel, { axis = "d" }) end
	cround(c, P0, tag .. "_BaleCart", "Cylinder", 5, 2.1, 3, 3, 2, Dz.bale, { axis = "a" })
	cround(c, P0, tag .. "_BaleStand", "Cylinder", 11.5, 2.5, 0, 3, 3, Dz.bale, {})
	cround(c, P0, tag .. "_BaleLie", "Cylinder", 14.5, 2.5, 0, 3, 3, Dz.bale, { axis = "d" })
	flower(c, P0, tag, 16.5, 5.5); tuft(c, P0, tag, 10, 6)
	bird(c, P0, tag, 5, 2.1, 5)
end
-- SB, pond with reeds and mossy rocks (length 16): water disc 12 across at (8, 11), flat, flows
local fishPos
local function SB(c, P0, tag)
	local PX, PZ = c.X(11), c.Z(8)
	local wd = F.disc(P0, tag .. "_Water", PX, PZ, 12, 0, 0.2, Dwater.color, ZN, { T = Dwater.transparency })
	F.tagIt(wd, "HFB_AmbFlow", { SpeedU = 0.4, SpeedV = 0.15 })
	local rip = Dkit.tex and Dkit.tex.ripple or 0
	if rip ~= 0 then
		local ok, url = pcall(function() return require(RS.Shared.Skin).assetUrl(rip) end)
		if ok and url then
			local tx = Instance.new("Texture")
			tx.Name = "Flow"; tx.Texture = url; tx.Face = Enum.NormalId.Top; tx.StudsPerTileU = 8; tx.StudsPerTileV = 8; tx.Transparency = 0.35; tx.Color3 = Color3.new(1, 1, 1)
			tx.Parent = wd
		end
	end
	F.disc(P0, tag .. "_Lily1", c.X(10), c.Z(6.5), 2, 0.2, 0.1, Dz.lily, ZN)
	F.disc(P0, tag .. "_Lily2", c.X(12.5), c.Z(10), 1.6, 0.2, 0.1, Dz.lily, ZN)
	rockB(c, P0, tag, 4); rockA(c, P0, tag, 9)
	cmesh(c, P0, tag .. "_Rock3", "Rock_A", 13, 5, 0, 3, 1.5, 3, 40, Dz.rock, {})
	cmesh(c, P0, tag .. "_Moss", "Blob_A", 4, 2, 4.6, 3.2, 1.5, 4, 0, Dz.moss, {})
	for i, r in ipairs({ { 3, 6 }, { 12.5, 7 }, { 8, 5.2 } }) do tuft(c, P0, tag, r[1], r[2], Dz.reed, true) end
	-- the fish: a one-part Atomic Model whose pivot faces -Z with the mesh turned 90 inside, so the controller's PivotTo keeps the turn and the fish leaps nose-first (TEAM CALL M6-BH-3)
	local fm = Instance.new("Model")
	fm.Name = tag .. "_Fish"
	fm.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	F.mesh(fm, "FishBody", "Critter_Fish", PX, 0.2, PZ, 1.4, 0.6, 0.4, 90, Dz.fish, ZN, {})
	fm.WorldPivot = CFrame.new(PX, 0.2, PZ)
	local ft = F.path("jump", Vector3.new(PX, 0.5, PZ), nil, nil, 6)
	F.tagIt(fm, ft.tag, ft.attrs)
	fm.Parent = P0
	fishPos = Vector3.new(PX, 0.2, PZ)
end

-- the windows of 3.4 (c): left (the bay side) has no C; the right has SB there
local Shoulder = sub(Dress, "Shoulder")
local plan = {
	{ "L", 39, 16, false, "G1" }, { "L", 62, 18, false, "SA" }, { "L", 130, 16, false, "G2" }, { "L", 158, 18, true, "G1" }, { "L", 182, 14, false, "G3" },
	{ "R", 36, 14, false, "G2" }, { "R", 62, 18, false, "G1" }, { "R", 96, 16, false, "SB" }, { "R", 130, 16, false, "G4" }, { "R", 158, 18, true, "G1" }, { "R", 182, 14, true, "G2" },
}
for i, p in ipairs(plan) do
	local c = ctx(p[1], p[2], p[3], p[4])
	local P0 = sub(Shoulder, ("%s_%s_%s%d"):format(p[5], p[1], p[4] and "r" or "", p[2]))
	if p[5] == "G1" then G1(c, P0, p[5])
	elseif p[5] == "G2" then
		if p[4] then -- the reversed G2 swaps its pieces' order along a: built as the recipe on a reversed frame
			G2(c, P0, p[5])
		else G2(c, P0, p[5]) end
	elseif p[5] == "G3" then G3(c, P0, p[5], true)
	elseif p[5] == "G4" then G4(c, P0, p[5])
	elseif p[5] == "SA" then SA(c, P0, p[5])
	elseif p[5] == "SB" then SB(c, P0, p[5]) end
end

-- planter ledges on the cliff face (3.5): wall u 86..92 both walls, u 116..122 on the wall without the bay. The ledge runs 0.5 in from each end (off the 8-stud cell edges: z-fighting)
do
	local Lg = sub(Dress, "Ledges")
	local n = 0
	for _, e in ipairs({ { "L", 86 }, { "R", 86 }, { "R", 116 } }) do
		n += 1
		local c = ctx(e[1], e[2], 6, false)
		local P0 = sub(Lg, ("Ledge%d_%s"):format(n, e[1]))
		cbox(c, P0, "Ledge", 0.5, 5.5, 12, 13, -0.5, 3, Dz.ledge, { dz = 0 })
		cmesh(c, P0, "Planter_Canopy", "Blob_A", 3, 1.5, 13, 4, 3, 4, 37 * n, "leaf", { dz = 0 }) -- static: the zone stays within 45 tagged moving pieces (spec 4.2)
		cmesh(c, P0, "Planter_Vine", "Vine_Hang", 3, 3.2, 12, 3, 8, 1.2, 90, "leaf2", { dz = 0, hang = true, double = true, ambf = function(X, Z) return F.sway(Vector3.new(X, 12, Z), Vector3.new(0, 0, 1), 5, 2.4) end })
	end
end

-- pennant swags (3.4 d): N-6 two-colour buntings 12 long, rope ends Y 20, at d 1.5 (the proud block cells stand at d 1, a flat card stays 0.3 off), 3.5 where a pilaster cuts the span
local swagSpans = { L = { { 50, 62 }, { 82, 94 }, { 146, 158 } }, R = { { 50, 62 }, { 82, 94 }, { 115, 127 }, { 146, 158 } } } -- 7 swags: over both window columns on both walls, u 82..94 on both, u 115..127 on the wall without the bay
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

-- niche panes (N-8, B extra): the item boxes become a glowing pane and a sill
for _, sk in ipairs({ "L", "R" }) do
	local sd = SIDES[sk]
	for i, k in ipairs(nicheCols) do
		F.place(R.Niches, ("NI%d_%s"):format(i, sk), ("2 6 5 11 1 1.4 %s N\n1 7 3 4 1 2.5 %s"):format(Dz.pane, Dz.ledge), ZN, FK.wallMap("z", sd.roomF, sd.sg, 8 * k, 0), {})
	end
end

-- vines over the lip (3.4 d): the M5 hanger slots, Y 14..26 hanging from the cap, d 1.75, 8 at most, every second sways
do
	local Vn = sub(Dress, "Vines")
	local n = 0
	for _, sk in ipairs({ "L", "R" }) do
		local sd = SIDES[sk]
		for k = math.ceil((g + 31) / 8), math.floor((g + 189) / 8) do
			if k % 4 == 3 and n < 8 then
				local a0 = 8 * k + 2
				local u0 = a0 - g
				local skip = sd.hasBay and u0 + 4 > 101 and u0 < 129
				for _, nk in ipairs(nicheCols) do if a0 < 8 * nk + 8 and a0 + 4 > 8 * nk then skip = true end end
				for _, sp in ipairs(swagSpans[sk]) do if u0 < sp[2] and u0 + 4 > sp[1] then skip = true end end
				if not skip then
					n += 1
					local X, Z = sd.roomF + sd.sg * 1.75, a0 + 2
					F.mesh(Vn, ("Vine_%s%d"):format(sk, n), "Vine_Hang", X, 26, Z, 4, 12, 1.5, 90, (n % 2 == 1) and "leaf" or "leaf2", ZN,
						{ hang = true, double = true, amb = (n % 2 == 0) and F.sway(Vector3.new(X, 26, Z), Vector3.new(0, 0, 1), 5, 2.4) or nil })
				end
			end
		end
	end
end

-- wall tops (3.4 e): TOP-TREE and TOP-BUSH alternate from the gate in the M5 topper gaps (cap top Y 29); a grass-lip mound 16 past each TOP-BUSH, 5 at most
do
	local Tp = sub(Dress, "Tops")
	local nT, nM = 0, 0
	for _, sk in ipairs({ "L", "R" }) do
		local sd = SIDES[sk]
		local ph, idx = (sk == "L") and 0 or 16, (sk == "L") and 0 or 1
		local X = sd.roomF + sd.sg * 0.5 -- the cap spans d -2..3: its middle
		for k = math.ceil((g + 33) / 8), math.floor((g + 190) / 8) do
			local z = 8 * k
			if z % 32 == ph then
				local u = z - g
				if not (sd.hasBay and u + 4 > 93 and u < 137) then
					nT += 1
					local zc = z + 2
					if idx % 2 == 0 then -- TOP-TREE: trunk 2 x 4 x 2 + Blob_A 8 x 6 x 8
						F.box(Tp, ("TopTree%d_Trunk"):format(nT), X - 1, X + 1, 28.7, 33, zc - 1, zc + 1, Dz.trunk, ZN, {})
						F.mesh(Tp, ("TopTree%d_Canopy"):format(nT), "Blob_A", X, 32, zc, 8, 6, 8, 50 * nT % 90, "leaf", ZN, { amb = sway(X, 33, zc, nT % 2 == 1) })
					else -- TOP-BUSH: Blob_B 6 x 3.5 x 5
						F.mesh(Tp, ("TopBush%d"):format(nT), "Blob_B", X, 29, zc, 6, 3.5, 5, 90, "leaf2", ZN, {})
						if nM < 5 then
							local zm = z + 16 + 2
							if zm + 6 <= g + 190 and not (sd.hasBay and zm - g + 6 > 93 and zm - g - 6 < 137) then
								nM += 1
								F.stepMound(Tp, ("Mound%d"):format(nM), sd.roomF + sd.sg * 0.5, 28.5, zm, 12, 3.5, 6, 90, "z.capA", ZN, {}) -- M6-HP-1: two studded tiers on the cap, the top one between two merlons
							end
						end
					end
					idx += 1
				end
			end
		end
	end
end

-- the throat's tops (3.4 g): one TOP-TREE (left wall u 8, right wall u 20) and one vine over the lip (left u 24, right u 14); nothing below Y 20 (the vine is 6 tall, TEAM CALL M6-BZ1-3)
do
	local Th = sub(Dress, "Throat")
	for _, e in ipairs({ { "L", 8, 24 }, { "R", 20, 14 } }) do
		local sg = (e[1] == "L") and 1 or -1
		local f = (e[1] == "L") and TL or (2 * CX - TL)
		local X = f + sg * 0.5
		local zc = g + e[2]
		F.box(Th, "Tree_" .. e[1] .. "_Trunk", X - 1, X + 1, 28.7, 33, zc - 1, zc + 1, Dz.trunk, ZN, {})
		F.mesh(Th, "Tree_" .. e[1] .. "_Canopy", "Blob_A", X, 32, zc, 6, 5, 6, 0, "leaf2", ZN, { amb = sway(X, 33, zc, e[1] == "R") })
		local vx = f + sg * 1.75
		F.mesh(Th, "Vine_" .. e[1], "Vine_Hang", vx, 26, g + e[3], 4, 6, 1.5, 90, "leaf", ZN, { hang = true, double = true, amb = F.sway(Vector3.new(vx, 26, g + e[3]), Vector3.new(0, 0, 1), 5, 2.4) })
	end
end

-- mountains behind the walls (3.4 h): each stepped mountain becomes one Hill_Mound from Y -1 to its top; row 2 carries a TOP-TREE at three times its size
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
					F.box(Mo, ("Hill%d%s_Trunk"):format(mi, sk), cx - 3, cx + 3, m[3] - 1, m[3] + 11, cz - 3, cz + 3, Dz.trunk, ZN, {})
					F.mesh(Mo, ("Hill%d%s_Canopy"):format(mi, sk), "Blob_A", cx, m[3] + 10, cz, 24, 18, 24, 0, "leaf", ZN, {}) -- static (behind the wall; the tagged-mover cap)
				end
			end
		end
	end
end

-- ground cover (3.4 f): flower drifts, tufts, the worn trail (roam area: nothing over 1.5 tall, nothing nearer the lane than abs(v) 21, no collision)
local drifts = {}
do
	local Gc = sub(Dress, "Ground")
	local OFF = { { 0, 0, 0 }, { 3, 2, 60 }, { -2, 3.5, 120 }, { 4.5, -2.5, 200 } }
	for di, dc in ipairs({ { 58, 30 }, { 120, -32 }, { 172, 28 } }) do -- odd zones mirror v: (58, -30) -> (58, +30)
		local Dd = sub(Gc, "Drift" .. di)
		drifts[di] = Vector3.new(CX + dc[2], 0, g + dc[1])
		for oi, o in ipairs(OFF) do
			nFlower += 1
			F.mesh(Dd, ("Flower%d"):format(oi), "Flower_Heads", CX + dc[2] + o[2], 0, g + dc[1] + o[1], 4, 1.5, 3, o[3], FLW[nFlower % 3 + 1], ZN, {})
		end
	end
	local Tf = sub(Gc, "Tufts")
	for i = 1, 12 do
		local u = 40 + 13 * i
		local v = ((i % 2 == 1) and 1 or -1) * (23 + (11 * i) % 17)
		if u + 1 <= 196 then F.mesh(Tf, "Tuft" .. i, "Tuft", CX + v, 0, g + u, 2, 1.5, 2, 70 * i % 360, "leaf2", ZN, { double = true }) end
	end
	local Tr = sub(Gc, "Trail") -- the side without the bay (right, v > 0)
	for i, r in ipairs({ { 40, 70 }, { 76, 110 }, { 118, 150 }, { 158, 192 } }) do
		F.plate(Tr, "Trail" .. i, CX + 22, CX + 26, g + r[1], g + r[2], "kit.shared.dirtPath", ZN)
	end
end

-- life (3.5 and 3.4 j): two butterflies over the first and third drift, two circling birds, and the petals; the perched birds are SA's and G4's
do
	local Lf = sub(Dress, "Life")
	for i, dI in ipairs({ 1, 3 }) do
		local h = drifts[dI]
		F.mesh(Lf, "Butterfly" .. i, "Critter_Butterfly", h.X, 2, h.Z, 1.2, 0.2, 1, 45 * i, Dz.butterflies[i], ZN, { double = true, amb = F.path("flutter", Vector3.new(h.X, 2.1, h.Z), 6, 3, nil) })
	end
	F.mesh(Lf, "BirdCircle1", "Critter_Bird", CX + 34, 50, g + 115, 1.2, 1, 1.6, 0, Dz.bird, ZN, { amb = F.path("circle", Vector3.new(CX, 50, g + 115), 34, 8, nil) })
	F.mesh(Lf, "BirdCircle2", "Critter_Bird", CX - 50 + 16, 44, g + 60, 1.2, 1, 1.6, 0, Dz.bird, ZN, { amb = F.path("circle", Vector3.new(CX - 50, 44, g + 60), 16, 8, nil) })
	-- petals: one invisible holder 60 x 1 x 150 at Y 30 over u 40..190, one emitter, drifting down; off until the controller enables it near the camera
	local Eff = require(brick.Effects)
	local hp = mk(Lf, "Petals", CX - 30, g + 40, CX + 30, g + 190, 29.5, 1, P.zone[1].wallA, { invisible = true, nocollide = true, noshadow = true })
	hp:SetAttribute("HFB_Smooth", true)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Petals"
	pe.Texture = (type(Eff.square) == "string") and Eff.square or ""
	pe.Color = ColorSequence.new((F.colour(ZN, Dz.petals)))
	pe.Size = NumberSequence.new(0.25)
	pe.LightEmission = 0
	pe.Lifetime = NumberRange.new(6, 8)
	pe.Rate = 6
	pe.Speed = NumberRange.new(1, 2)
	pe.SpreadAngle = Vector2.new(15, 15)
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Enabled = false
	pe.Parent = hp
	F.tagIt(hp, "HFB_AmbEmit", { Range = 200 })
end

-- hero A, the windmill (3.5): the rotor is rebuilt around a hub at Y 44 so it clears the walls: one arm 2 x 32, two side arms 15 x 2, four sails 4 x 12; hub and eight parts are one Atomic
-- Model `Sails` tagged HFB_AmbSpin about the hub, axis across the bay (world X). Frame: p along u from the bay centre, q into the bay (X = XL - q).
do
	local zc = g + BAY_MID
	local m = Instance.new("Model")
	m.Name = "Sails"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function B(name, p0, p1, y0, y1, q0, q1, col)
		local part = F.box(m, name, XL - q1, XL - q0, y0, y1, zc + p0, zc + p1, col, ZN, {}) -- not colliding: Spin is refused on a colliding part
		return part
	end
	B("Hub", -1.5, 1.5, 42.5, 45.5, 0.8, 3.8, "kerbWhite")
	B("ArmUp", -1, 1, 28, 60, 1.5, 2.5, "kerbWhite")
	B("ArmRight", 1, 16, 43, 45, 1.5, 2.5, "kerbWhite")
	B("ArmLeft", -16, -1, 43, 45, 1.5, 2.5, "kerbWhite")
	B("SailUp", 1, 5, 47, 59, 1, 2, "wallC")
	B("SailDown", -5, -1, 29, 41, 1, 2, "wallC")
	B("SailRight", 3, 15, 39, 43, 1, 2, "wallC") -- below its arm, the up sail beside its arm: the four sails turn the same way and none overlaps another
	B("SailLeft", -15, -3, 45, 49, 1, 2, "wallC")
	local pivot = Vector3.new(XL - 2.3, 44, zc)
	m.WorldPivot = CFrame.new(pivot)
	F.tagIt(m, "HFB_AmbSpin", { Pivot = pivot, Axis = Vector3.new(1, 0, 0), DegPerSec = 20 })
	m.Parent = R.Landmark
end

-- hero B, the great oak (3.5): the trunk stays; the four canopy boxes and three blossoms become Blob_B 30 x 14 x 28 (base Y 39) and Blob_A 20 x 10 x 20 (base Y 50), swaying Deg 1, casting a shadow
do
	local ox, oz = CX + 60, g + 160 -- HeroB frame, right side: p 0, q 0
	F.mesh(R.HeroB, "OakCanopyB", "Blob_B", ox, 39, oz, 30, 14, 28, 0, "leaf", ZN, { shadow = true, amb = F.sway(Vector3.new(ox, 40, oz), Vector3.new(1, 0, 0), 1, 3.6) })
	F.mesh(R.HeroB, "OakCanopyA", "Blob_A", ox, 50, oz, 20, 10, 20, 0, "leaf2", ZN, { shadow = true, amb = F.sway(Vector3.new(ox, 40, oz), Vector3.new(0, 0, 1), 1, 3.6) })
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
log(("BuildZone1: Region parts %d (before the M6 redecoration %d), Dress parts %d; kit instances %d (%s); kit triangles %d (as modelled)"):format(after, R:GetAttribute("M6Before"), dressParts, ks.inst, table.concat(byPiece, ", "), ks.tris))
log(("BuildZone1: Neon built %d, lights built %d, tags: %s"):format(ks.neon, ks.lights, table.concat(tags, ", ")))
log(("BuildZone1: pilaster rule: %d moved (%s), %d dropped (%s)"):format(moved, table.concat(movedList, "; "), dropped, table.concat(dropList, "; ")))
local bad, nb = F.kitFlat()
check(("KITFLAT: %d flat plates and discs, no two overlap in area"):format(nb), #bad == 0, table.concat(bad, ",", 1, math.min(#bad, 3)))
check(("zone 1 Region %d parts <= 720 (budget 4.2)"):format(after), after <= 720)
local zf, nboxes, nskip = WK.zfight(0.1)
for i, pr in ipairs(zf) do if i <= 30 then log(("BuildZone1: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
check("no Baseplate", workspace:FindFirstChild("Baseplate") == nil)
log(("BuildZone1: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
workspace:SetAttribute("HFB_BuildZone1Log", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildZone1Log", "ERROR " .. tostring(err))
	print("BuildZone1: ERROR " .. tostring(err))
	error("BuildZone1 failed: " .. tostring(err), 0)
end
