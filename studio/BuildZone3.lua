if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-B-Z3 (builder, 2026-11-30): zone 3 Pirate Plates redecorated to requirements/m6-map-build-spec.md 3.4 and 3.7 (direction A: studs stay on everything built; what grows,
-- flows or hangs is a round kit mesh cloned from ServerStorage.KitScratch; critters, sway, sails and spray are tagged for Controllers/Ambient). The layout is untouched: floor, lane,
-- kerbs, walls, the guards, the roam box, the pads, the hazard way, the ship's and the lighthouse's bodies stay as BuildZones made them. Same method and file shape as BuildZone1.lua.
-- Run order: ... BuildZones.lua -> BuildExtras.lua (harbour water) -> BuildZone3.lua (this; re-runnable on its own: it clears what it made and the M5 fill it replaces, then builds again).
--   require(game.ServerStorage.DevSync:Clone()).run("BuildZone3.lua")
-- Zone 3 is ODD: the bay (the brick ship, the harbour) is on the LEFT wall, the lighthouse (hero B) behind the right. Signatures: the dock with the hauled-out boat (SA, bay side u 62)
-- and the treasure (SB, right u 96). B extra here: the cube skull panel on the gate (TEAM CALL R1-a).
-- Removed (spec 3.4): the M5 shoulder slots (Props), toppers, hangers, scatter plates, the niche item boxes, the stepped mountains, the gate towers' crown boxes, the ship's three sail boxes and flag.
-- Every colour is a role of Skins/brickbrawl/Dressing (fill.zones[3], kit.shared, zone3, water) or a Tokens colour: none lives here. Placement is deterministic (no random).
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Dressing")) then
	error("BuildZone3: ReplicatedStorage.Skins.brickbrawl.Tokens / Dressing missing; run the DevSync sync first", 0)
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
local Dz, Dkit, Dwater = Dr.zone3, Dr.kit, Dr.water
if not (Dz and Dkit and Dkit.meshes and Dkit.shared and Dwater and Dr.fill and Dr.fill.zones and Dr.fill.zones[3]) then
	error("BuildZone3: Dressing.zone3 / kit / water / fill missing in the place's synced Skins; run the DevSync sync first", 0)
end
local F = FK.new({ K = K, P = P, C = C, fill = Dr.fill, StudLook = StudLook, CollectionService = CollectionService, kit = Dkit })
local ks = F.kitStats

local lines = {}
local function log(s) print(s); table.insert(lines, s) end
local fails = 0
local function check(label, ok, detail)
	log(("BuildZone3: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end

local function main()
local ZN = 3
local REG = ZC.M5.REGION
local CX = ZC.LANE.origin.X
local HW = REG.ROOM_WIDTH / 2
local XL, XR = CX - HW, CX + HW
local g = ZC.M5.FALLBACK_AREA.GATE_FIRST + ZC.M5.FALLBACK_AREA.GATE_STEP * (ZN - 1) -- gate Z of zone 3 (u = studs past it)
local BAY_MID = (REG.ROOM_START + REG.ROOM_END) / 2
local BAY_Z0, BAY_Z1 = BAY_MID - 12, BAY_MID + 12
local THROAT = REG.THROAT_LEN
local TL = CX - 18 - 1 -- the throat wall's inner face (left)
local ROAM = REG.ROAM_HALF_WIDTH -- 42: the roam box is abs(v) <= ROAM

local Zones = workspace:FindFirstChild("Zones")
local R = Zones and Zones:FindFirstChild("Z3") and Zones.Z3:FindFirstChild("Region")
if not R then error("BuildZone3: Workspace.Zones.Z3.Region missing; run BuildZones.lua first", 0) end
for _, nm in ipairs({ "Props", "Toppers", "Hangers", "Niches", "FloorFill", "Mountains", "Landmark", "HeroB", "Gate" }) do
	if not R:FindFirstChild(nm) then error("BuildZone3: Region." .. nm .. " missing; run BuildZones.lua first", 0) end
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
for _, d in ipairs(R.Gate:GetChildren()) do
	if d.Name:find("^Crown") or d.Name:find("^Lantern") or d.Name:find("^SkullPanel") or d.Name:find("^GateRope") or d.Name:find("^SailBanner") then d:Destroy() end
end
for _, d in ipairs(R.Landmark:GetChildren()) do -- the ship's sail boxes (10, 11, 12) and flag (15): Cloth_Banner replaces them (names read at build time, sizes checked below)
	if d.Name == "Hero_10" or d.Name == "Hero_11" or d.Name == "Hero_12" or d.Name == "Hero_15" or d.Name == "SailA" or d.Name == "SailB" or d.Name == "SailC" or d.Name == "Flag" then d:Destroy() end
end
local Dress = folder(R, "Dress")
local function sub(parent, name) return folder(parent, name) end

-- ---------------------------------------------------------------- frames
local SIDES = { L = { roomF = XL, sg = 1, hasBay = true }, R = { roomF = XR, sg = -1, hasBay = false } } -- zone 3 is odd: the bay (and the hay cart) on the left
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

-- ---------------------------------------------------------------- shared recipe pieces (3.4 a, zone 3 column)
local nPalm, nBush, nFlower, nTuft = 0, 0, 0, 0
local function sway(hx, hy, hz, odd, deg, period)
	return F.sway(Vector3.new(hx, hy, hz), odd and Vector3.new(0, 0, 1) or Vector3.new(1, 0, 0), deg or 1.5, period or 3.6)
end
-- the palm. TREE-L: Trunk_Curve 2 x 14 x 5 on the planter (d 2..4, Y 1..15) + Frond_Fan 12 x 3.5 x 12 at d 5 (hangs over the roam edge above Y 14 only). TREE-S: Trunk_Curve 2 x 9 x 4 +
-- Frond_Fan 5.5 x 2.5 x 5.5 at d 3.2 (TEAM CALL M6-BZ3-1: the spec's 9 wide fan at Y 9 would hang 5.5 over the roam edge where the rule allows 2). yawT 0 leans to +Z, 180 to -Z; the crown sits
-- 0.25 x (trunk Z size) toward the lean.
local function palm(c, P0, name, a, yawT, small)
	nPalm += 1
	local n = nPalm
	local zs, h = small and 4 or 5, small and 9 or 14
	local z = c.Z(a)
	local dz = fit(z - zs / 2, z + zs / 2, 2, name)
	if not dz then return end
	cmesh(c, P0, name .. "_Trunk", "Trunk_Curve", a, 3, 1, 2, h, zs, yawT, Dz.palm, { dz = dz })
	local Z = z + dz + ((yawT == 0) and 1 or -1) * 0.25 * zs
	if small then
		F.mesh(P0, name .. "_Frond", "Frond_Fan", c.X(3.2), 1 + h - 0.4, Z, 5.5, 2.5, 5.5, 90 * (n % 4), Dz.frond2, ZN, { double = true })
	else
		F.mesh(P0, name .. "_Frond", "Frond_Fan", c.X(5), 1 + h - 0.4, Z, 12, 3.5, 12, 90 * (n % 4), Dz.frond, ZN, { double = true, amb = sway(c.X(3), 1 + h, Z, n % 2 == 1) })
	end
end
local function bush(c, P0, tag, a, d, yb)
	nBush += 1
	cmesh(c, P0, tag .. "_Bush", "Blob_B", a, d, yb, 5, 3, 4, (nBush % 2) * 180, Dz.bush, {})
end
-- FLOWER: shells (Flower_Heads, x1) alternate with coral (Dead_Tree 2 x 2.5 x 2, pop)
local function flower(c, P0, tag, a, d, yb, yaw)
	nFlower += 1
	if nFlower % 2 == 0 then
		cmesh(c, P0, tag .. "_Coral" .. nFlower, "Dead_Tree", a, d, yb or 0, 2, 1.5, 2, 70 * nFlower % 360, Dz.coral, {})
	else
		cmesh(c, P0, tag .. "_Shells" .. nFlower, "Flower_Heads", a, d, yb or 0, 4, 1.5, 3, yaw or (45 * nFlower % 360), Dz.shell, {})
	end
end
local function tuft(c, P0, tag, a, d, col, swaying)
	nTuft += 1
	return cmesh(c, P0, tag .. "_Tuft" .. nTuft, "Tuft", a, d, 0, 2, 1.5, 2, 70 * nTuft % 360, col or "leaf2",
		{ double = true, ambf = swaying and function(X, Z) return F.sway(Vector3.new(X, 1.5, Z), Vector3.new(1, 0, 0), 3, 2.4) end or nil })
end
local function rockB(c, P0, tag, a) return cmesh(c, P0, tag .. "_RockB", "Rock_B", a, 2, 0, 4, 5, 8, 0, Dz.rock, { collide = true }) end
local function rockA(c, P0, tag, a) return cmesh(c, P0, tag .. "_RockA", "Rock_A", a, 2.2, 0, 3.6, 3, 4, 180, Dz.rock, {}) end
local birds = 0
local function bird(c, P0, tag, a, d, y)
	birds += 1
	cmesh(c, P0, tag .. "_Bird", "Critter_Bird", a, d, y, 1.2, 1, 1.6, 60 * birds, Dz.bird, { ambf = function(X, Z) return F.path("hop", Vector3.new(X, y + 0.2, Z), nil, nil, 4) end })
end
local function crab(c, P0, name, a, d, yb, span)
	return cmesh(c, P0, name, "Critter_Crab", a, d, yb, 1.6, 0.8, 1.2, 90, Dz.crab, { dz = 0, ambf = function(X, Z) return F.path("line", Vector3.new(X, yb + 0.1, Z), nil, 1.5, 2, Vector3.new(0, 0, span)) end })
end

-- ---------------------------------------------------------------- clusters (3.4 b; the cube clusters G3 and G4 are cut down: TEAM CALL M6-BZ3-2, zone 3 loaded 7,055 parts)
local function G1(c, P0, tag)
	palm(c, P0, tag .. "_PalmL", 4, (nPalm % 2) * 180); palm(c, P0, tag .. "_PalmS", 12, ((nPalm + 1) % 2) * 180, true)
	bush(c, P0, tag, 8, 3.2, 1); flower(c, P0, tag, 14.5, 5.5); tuft(c, P0, tag, 1.5, 5); tuft(c, P0, tag, 9.5, 6.2)
end
local function G2(c, P0, tag)
	rockB(c, P0, tag, 4); rockA(c, P0, tag, 8.5); bush(c, P0, tag, 11.5, 3, 1); tuft(c, P0, tag, 2, 5.5); flower(c, P0, tag, 6.5, 5.6)
end
local function G3(c, P0, tag) -- stack: one crate on another, a barrel, the lamp post and its lantern (light)
	cbox(c, P0, tag .. "_CrateA", 0, 3, 1, 4, 2, 4, Dz.crateA, { collide = true })
	cbox(c, P0, tag .. "_CrateB", 1, 3, 4, 6, 2, 4, Dz.crateB, { collide = true })
	cround(c, P0, tag .. "_Barrel", "Cylinder", 5.5, 3, 1, 3, 2, Dz.barrel, { collide = true })
	cbox(c, P0, tag .. "_LampPost", 8, 9, 1, 7, 3, 4, Dz.lampPost, { collide = true })
	local ball = cround(c, P0, tag .. "_Lantern", "Ball", 8.5, 3.5, 6.8, 1.4, 1.4, "lamp", { N = true })
	if ball then F.light(ball, "lamp", ZN) end
	tuft(c, P0, tag, 11, 5.2); flower(c, P0, tag, 12.5, 3, 1, 0)
end
local function G4(c, P0, tag) -- a short rail fence: two posts and one rail
	for i, a in ipairs({ 0, 8 }) do cbox(c, P0, tag .. "_Post" .. i, a, a + 1, 1, 4, 3, 4, Dz.fence, { collide = true }) end
	cbox(c, P0, tag .. "_Rail", 1, 8, 2, 3, 3, 4, Dz.rail, { collide = true })
	flower(c, P0, tag, 4, 5.3); flower(c, P0, tag, 11, 5.6); tuft(c, P0, tag, 14, 5.4)
end
-- SA, the dock and hauled-out boat (length 18, bay side). Left wall: the lane is at +X, so d grows toward the lane.
local oasisPos, crabHome
local function SA(c, P0, tag)
	local za, zb = c.Z(1), c.Z(15)
	local dz = fit(math.min(za, zb), math.max(za, zb), 2, tag .. "_Dock")
	if not dz then return end
	cbox(c, P0, tag .. "_Deck", 1, 15, 1, 2, 2, 4, Dz.deck, { collide = true, dz = dz })
	cbox(c, P0, tag .. "_PostA", 1, 2, 2, 5, 3, 4, Dz.post, { collide = true, dz = dz })
	cbox(c, P0, tag .. "_PostB", 14, 15, 2, 5, 3, 4, Dz.post, { collide = true, dz = dz })
	-- rope between the post tops, d 3.5, sagging from Y 5 at the ends
	F.mesh(P0, tag .. "_Rope", "Rope_Swag", c.X(3.5), 5, c.Z(8) + dz, 12, 2, 0.5, 90, Dz.rope, ZN, { hang = true, amb = F.sway(Vector3.new(c.X(3.5), 5, c.Z(8) + dz), Vector3.new(0, 0, 1), 4, 2.6) })
	-- harbour water along the dock (flat plate, flows) and its foam line
	local x0, x1 = c.X(4), c.X(12)
	local wz0, wz1 = c.Z(0), c.Z(18)
	local water = F.plate(P0, tag .. "_Water", math.min(x0, x1), math.max(x0, x1), math.min(wz0, wz1), math.max(wz0, wz1), Dwater.color, ZN, { trans = Dwater.transparency })
	F.tagIt(water, "HFB_AmbFlow", { SpeedU = 0.4, SpeedV = 0.15 })
	local fx0, fx1 = c.X(12), c.X(13)
	F.plate(P0, tag .. "_Foam", math.min(fx0, fx1), math.max(fx0, fx1), math.min(wz0, wz1), math.max(wz0, wz1), Dz.foam, ZN)
	-- the boat on the deck's far end, rolled 12 degrees toward the lane (TEAM CALL M6-BZ3-3: centred d 1.9, not 2.4, so the rolled hull stays on the shoulder)
	do
		local bx, bz = c.X(1.9), c.Z(9) + dz
		local b = F.mesh(P0, tag .. "_Boat", "Boat", bx, 2, bz, 8, 2.4, 3.2, 90, Dz.boat, ZN, { collide = true,
			cframe = CFrame.new(bx, 2 - 0.3 + 1.2, bz) * CFrame.Angles(0, 0, math.rad(-12)) * CFrame.Angles(0, math.rad(90), 0) })
	end
	cmesh(c, P0, tag .. "_Ring", "Tyre", 1.5, 3.5, 5, 2, 0.7, 2, 0, Dz.ring, { dz = dz })
	cround(c, P0, tag .. "_Barrel", "Cylinder", 16.5, 3, 1, 3, 2, Dz.barrel, { collide = true })
	flower(c, P0, tag, 17.5, 5.5)
	local cr = crab(c, P0, tag .. "_Crab", 3, 4.6, 0.5, 10)
	oasisPos = Vector3.new(c.X(8), 0, c.Z(9))
end
-- SB, treasure (length 16): chest and lid, glint (light), a standing and a lying barrel, a rope coil, a crab
local function SB(c, P0, tag)
	cbox(c, P0, tag .. "_Chest", 2, 6, 1, 3, 2, 4, Dz.chest, { collide = true })
	cbox(c, P0, tag .. "_Lid", 2, 6, 3, 4, 2, 4, Dz.lid, { collide = true })
	local glint = cround(c, P0, tag .. "_Glint", "Ball", 4, 3, 4, 1, 1, Dz.glint, { N = true })
	if glint then F.light(glint, "lamp", ZN) end
	cround(c, P0, tag .. "_BarrelA", "Cylinder", 8.5, 2.7, 1, 3, 2.4, Dz.barrel, { collide = true })
	cround(c, P0, tag .. "_BarrelB", "Cylinder", 12.5, 2.7, 1, 3, 2.4, Dz.barrel, { axis = "a", collide = true })
	cmesh(c, P0, tag .. "_Coil", "Tyre", 15.5, 3, 1, 2.4, 0.8, 2.4, 20, Dz.coil, {})
	flower(c, P0, tag, 14.5, 5.6)
	crab(c, P0, tag .. "_Crab", 4, 6, 0.1, 8)
end

local Shoulder = sub(Dress, "Shoulder")
local plan = {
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

-- pennant swags (3.4 d): N-6 two-colour buntings 12 long, rope ends Y 20, d 1.5, 3.5 where a pilaster cuts the span; 7 swags
local swagSpans = { L = { { 50, 62 }, { 82, 94 }, { 146, 158 } }, R = { { 50, 62 }, { 82, 94 }, { 115, 127 }, { 146, 158 } } }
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

-- torn sail banners over the lip (VINE slot): Cloth_Banner 4 x 8 hanging from the cap (Y 26 to 18), d 1.75, the M5 hanger slots; 3 a wall, every second sways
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
					F.mesh(Vn, ("Banner_%s%d"):format(sk, n), "Cloth_Banner", X, 26, Z, 4, 8, 0.6, 90, Dz.banner, ZN,
						{ hang = true, double = true, amb = (n % 2 == 0) and F.sway(Vector3.new(X, 26, Z), Vector3.new(0, 0, 1), 5, 2.4) or nil })
				end
			end
		end
	end
end

-- wall tops (3.4 e): TOP-TREE (a palm, Trunk_Curve 2 x 8 x 3.5 + Frond_Fan 10 x 3 x 10) and TOP-BUSH (a pole 1 x 8 x 1 with a Cloth_Banner 3 x 3 x 0.5, swaying) alternate in the M5 topper gaps
-- (cap top Y 29); a grass-lip mound 16 past each TOP-BUSH, 5 at most
-- (TEAM CALL M6-BZ3-4: the throat's palm has a 4.6 wide fan, the throat allows 3 proud; the zone stays within 45 tagged movers, so only some wall-top fronds and flags sway)
local function topPalm(parent, name, X, zc, odd, small, swaying)
	F.mesh(parent, name .. "_Trunk", "Trunk_Curve", X, 29, zc, 2, 8, 3.5, 0, Dz.palm, ZN, {})
	local Z = zc + 0.875
	local w = small and 4.6 or 10
	F.mesh(parent, name .. "_Frond", "Frond_Fan", X, 36.6, Z, w, small and 2 or 3, w, (small and 0 or 40 * (odd and 1 or 2)), Dz.frond, ZN, { double = true, amb = swaying and sway(X, 37, Z, odd) or nil })
end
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
						topPalm(Tp, ("TopPalm%d"):format(nT), X, zc, nT % 2 == 1, false, nT % 2 == 1)
					else
						F.box(Tp, ("TopPole%d"):format(nT), X - 0.5, X + 0.5, 28.7, 37, zc - 0.5, zc + 0.5, Dz.pole, ZN, {})
						F.mesh(Tp, ("TopFlag%d"):format(nT), "Cloth_Banner", X, 37, zc + 2, 3, 3, 0.5, 90, Dz.banner, ZN, { hang = true, double = true, amb = (nT % 2 == 0) and F.sway(Vector3.new(X, 37, zc + 2), Vector3.new(0, 0, 1), 5, 2.4) or nil })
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

-- the throat's tops (3.4 g): one TOP-TREE (left wall u 8, right wall u 20) and one banner over the lip (left u 24, right u 14); nothing below Y 20 (the cloth is 6 tall)
do
	local Th = sub(Dress, "Throat")
	for _, e in ipairs({ { "L", 8, 24 }, { "R", 20, 14 } }) do
		local sg = (e[1] == "L") and 1 or -1
		local f = (e[1] == "L") and TL or (2 * CX - TL)
		topPalm(Th, "Palm_" .. e[1], f + sg * 0.5, g + e[2], e[1] == "R", true, false)
		local vx = f + sg * 1.75
		F.mesh(Th, "Banner_" .. e[1], "Cloth_Banner", vx, 26, g + e[3], 4, 6, 0.6, 90, Dz.banner, ZN,
			{ hang = true, double = true, amb = F.sway(Vector3.new(vx, 26, g + e[3]), Vector3.new(0, 0, 1), 5, 2.4) })
	end
end

-- the gate into the zone (3.4 i, 3.7; BuildZones gate(3), in Region.Gate): each tower's crown = a pole 1 x 8 x 1 with a small Cloth_Banner; a bracket and a lantern ball (swaying, light, built off) on its
-- approach face at Y 14; the Skull_Panel (B extra) on the lintel's approach face, two Rope_Swag over the opening's sides, a torn sail banner on each tower's approach face
do
	local Gt = R.Gate
	for ti, t in ipairs({ { 180, 188 }, { 224, 232 } }) do
		local cx = (t[1] + t[2]) / 2
		F.box(Gt, "CrownPole" .. ti, cx - 0.5, cx + 0.5, 39.7, 48, g - 2.5, g - 1.5, Dz.pole, ZN, {})
		F.mesh(Gt, "CrownFlag" .. ti, "Cloth_Banner", cx + ((ti == 1) and 2 or -2), 48, g - 2, 3, 3, 0.5, 0, Dz.banner, ZN, { hang = true, double = true, amb = F.sway(Vector3.new(cx, 48, g - 2), Vector3.new(1, 0, 0), 5, 2.4) })
		local bx = (ti == 1) and 184 or 227
		F.box(Gt, "LanternBracket" .. ti, bx, bx + 1, 15, 16, g - 7, g - 5, Dz.gateArm, ZN, {})
		local ball = F.round(Gt, "Lantern" .. ti, "Ball", bx + 0.5, 13, g - 6, 2, 2, 2, "lamp", ZN,
			{ N = true, amb = F.sway(Vector3.new(bx + 0.5, 16, g - 6), Vector3.new(1, 0, 0), 3, 3.0) })
		F.light(ball, "lamp", ZN)
		-- the torn sail on the tower's approach face (face at Z g - 5), Y 22..32
		local sx = cx
		F.mesh(Gt, "SailBanner" .. ti, "Cloth_Banner", sx, 32, g - 5.8, 6, 10, 1, 0, Dz.banner, ZN, { hang = true, double = true, amb = F.sway(Vector3.new(sx, 32, g - 5.8), Vector3.new(1, 0, 0), 4, 2.8) })
	end
	-- the skull: centred on the lane, Y 12..22, 0.3 proud of the lintel's approach face (Z g - 2)
	F.mesh(Gt, "SkullPanel", "Skull_Panel", CX, 12, g - 2.8, 10, 10, 1, 0, Dz.skull, ZN, { cy = 17 })
	for i, vx in ipairs({ CX - 12, CX + 12 }) do
		F.mesh(Gt, "GateRope" .. i, "Rope_Swag", vx, 18.5, g - 2.65, 12, 2.5, 0.6, 0, Dz.rope, ZN, { hang = true, double = true, amb = F.sway(Vector3.new(vx, 18.5, g - 2.65), Vector3.new(1, 0, 0), 3, 3.0) })
	end
end

-- mountains behind the walls (3.4 h): each stepped mountain becomes one Hill_Mound; row 2 carries a palm at three times the TOP-TREE's size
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
					F.mesh(Mo, ("Hill%d%s_Trunk"):format(mi, sk), "Trunk_Curve", cx, m[3] - 0.7, cz, 6, 24, 10.5, 0, Dz.palm, ZN, {})
					F.mesh(Mo, ("Hill%d%s_Frond"):format(mi, sk), "Frond_Fan", cx, m[3] + 22.9, cz + 2.625, 30, 9, 30, 0, Dz.frond, ZN, { double = true }) -- static (behind the wall; the tagged-mover cap)
				end
			end
		end
	end
end

-- ground cover (3.4 f): flower (shell) drifts of 3, tufts, the worn trail (roam area: nothing over 1.5 tall, nothing nearer the lane than abs(v) 21, no collision)
local drifts = {}
do
	local Gc = sub(Dress, "Ground")
	local OFF = { { 0, 0, 0 }, { 3, 2, 60 }, { -2, 3.5, 120 } }
	for di, dc in ipairs({ { 58, 30 }, { 120, -32 }, { 172, 28 } }) do -- odd zones mirror v
		local Dd = sub(Gc, "Drift" .. di)
		drifts[di] = Vector3.new(CX + dc[2], 0, g + dc[1])
		for oi, o in ipairs(OFF) do
			nFlower += 1
			F.mesh(Dd, ("Shells%d"):format(oi), "Flower_Heads", CX + dc[2] + o[2], 0, g + dc[1] + o[1], 4, 1.5, 3, o[3], Dz.shell, ZN, {})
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

-- life (3.7): the two crabs are SA's and SB's; two gulls circle the ship's nest, two perch (a dock post, the lighthouse gallery); sea spray over the dock
do
	local Lf = sub(Dress, "Life")
	local zc = g + BAY_MID
	local nx = XL - 8 -- the nest (p 0, q 6..10)
	F.mesh(Lf, "GullCircle1", "Critter_Bird", nx + 14, 56, zc, 1.2, 1, 1.6, 0, Dz.bird, ZN, { amb = F.path("circle", Vector3.new(nx, 56, zc), 14, 8, nil) })
	F.mesh(Lf, "GullCircle2", "Critter_Bird", nx + 20, 60, zc, 1.2, 1, 1.6, 0, Dz.bird, ZN, { amb = F.path("circle", Vector3.new(nx, 60, zc), 20, 6, nil) })
	-- perched: on the dock's far post top (a 14.5, d 3.5, Y 5) and on the lighthouse gallery (X CX + 54.5, Y 59)
	local dpz = g + 62 + 14.5 -- SA starts at u 62, a 14 .. 15
	F.mesh(Lf, "GullPost", "Critter_Bird", XL + 3.5, 5, dpz, 1.2, 1, 1.6, 120, Dz.bird, ZN, { amb = F.path("hop", Vector3.new(XL + 3.5, 5.2, dpz), nil, nil, 4) })
	local gx, gz = CX + 54.5, g + 160
	F.mesh(Lf, "GullGallery", "Critter_Bird", gx, 59, gz, 1.2, 1, 1.6, 200, Dz.bird, ZN, { amb = F.path("hop", Vector3.new(gx, 59.2, gz), nil, nil, 4) })
	-- sea spray: an invisible holder over the dock's water, rising slowly; off until the controller enables it near the camera
	local Eff = require(brick.Effects)
	local hp = mk(Lf, "Spray", XL + 4, g + 62, XL + 12, g + 80, 0.8, 1, P.zone[ZN].wallA, { invisible = true, nocollide = true, noshadow = true })
	hp:SetAttribute("HFB_Smooth", true)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Spray"
	pe.Texture = (type(Eff.square) == "string") and Eff.square or ""
	pe.Color = ColorSequence.new((F.colour(ZN, Dz.spray)))
	pe.Size = NumberSequence.new(0.25)
	pe.LightEmission = 0
	pe.Lifetime = NumberRange.new(3, 4)
	pe.Rate = 5
	pe.Speed = NumberRange.new(1, 1.6)
	pe.SpreadAngle = Vector2.new(20, 20)
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Enabled = false
	pe.Parent = hp
	F.tagIt(hp, "HFB_AmbEmit", { Range = 120 })
end

-- hero A, the brick ship (3.7): its three sail boxes become Cloth_Banner 14 x 6 x 1, 14 x 6 x 1, 10 x 10 x 1 hung from the yards, swaying Deg 2; the flag becomes Cloth_Banner 4 x 3 x 0.5, swaying.
-- Frame: p along u from the bay centre, q into the bay (X = XL - q). The hull, cabin, mast, yards and nest stay as built. The harbour water (BuildExtras) gets the Flow tag; the foam line stays.
do
	local zc = g + BAY_MID
	local sailX = XL - 6.5
	local function sail(name, p, ytop, w, h, col)
		local Z = zc + p
		return F.mesh(R.Landmark, name, "Cloth_Banner", sailX, ytop, Z, w, h, 1, 90, col, ZN, { hang = true, double = true, amb = F.sway(Vector3.new(sailX, ytop, Z), Vector3.new(0, 0, 1), 2, 3.2) })
	end
	sail("SailA", 0, 40, 14, 6, Dz.sailA)
	sail("SailB", 0, 34, 14, 6, Dz.sailB)
	sail("SailC", 0, 26, 10, 10, Dz.sailC)
	local fz = zc + 3
	F.mesh(R.Landmark, "Flag", "Cloth_Banner", XL - 8.5, 58, fz, 4, 3, 0.5, 90, Dz.flag, ZN, { hang = true, double = true, amb = F.sway(Vector3.new(XL - 8.5, 58, fz), Vector3.new(0, 0, 1), 6, 2.0) })
	-- the harbour water flows (the Flow texture exists only when kit.tex.ripple is set; the tag alone is the contract)
	local wm = Zones.Z3:FindFirstChild("Water_Z3")
	local wp = wm and wm:FindFirstChild("Water")
	if wp then
		if not CollectionService:HasTag(wp, "HFB_AmbFlow") then F.tagIt(wp, "HFB_AmbFlow", { SpeedU = 0.4, SpeedV = 0.15 }) end
	else
		log("BuildZone3: NOTE Zones.Z3.Water_Z3.Water not found: run BuildExtras.lua, then this script again, to tag the harbour")
	end
end

-- hero B, the lighthouse (3.7): the lamp room (HeroB_6, Neon) flickers
do
	local lamp = R.HeroB:FindFirstChild("HeroB_6")
	if lamp then F.tagIt(lamp, "HFB_AmbFlicker", { Low = 0, High = 0.5, Hz = 0.5 }) else log("BuildZone3: FAIL HeroB_6 (the lamp room) not found") fails += 1 end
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
log(("BuildZone3: Region parts %d (before the M6 redecoration %d), Dress parts %d; kit instances %d (%s); kit triangles %d (as modelled)"):format(after, R:GetAttribute("M6Before"), dressParts, ks.inst, table.concat(byPiece, ", "), ks.tris))
log(("BuildZone3: Neon built %d, lights built %d, tags: %s"):format(ks.neon, ks.lights, table.concat(tags, ", ")))
log(("BuildZone3: pilaster rule: %d moved (%s), %d dropped (%s)"):format(moved, table.concat(movedList, "; "), dropped, table.concat(dropList, "; ")))
local bad, nb = F.kitFlat()
check(("KITFLAT: %d flat plates and discs, no two overlap in area"):format(nb), #bad == 0, table.concat(bad, ",", 1, math.min(#bad, 3)))
check(("zone 3 Region %d parts <= 740 (budget 4.2, zone 3)"):format(after), after <= 740)
local zf, nboxes, nskip = WK.zfight(0.1)
for i, pr in ipairs(zf) do if i <= 30 then log(("BuildZone3: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
check("no Baseplate", workspace:FindFirstChild("Baseplate") == nil)
log(("BuildZone3: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
workspace:SetAttribute("HFB_BuildZone3Log", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildZone3Log", "ERROR " .. tostring(err))
	print("BuildZone3: ERROR " .. tostring(err))
	error("BuildZone3 failed: " .. tostring(err), 0)
end
