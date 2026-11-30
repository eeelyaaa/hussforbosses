if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-B-Z2 (builder, 2026-11-30): zone 2 Sand Blocks redecorated to requirements/m6-map-build-spec.md 3.4 and 3.6 (direction A: studs stay on everything built; what grows,
-- flows or hangs is a round kit mesh cloned from ServerStorage.KitScratch; critters, sway and dust are tagged for Controllers/Ambient). The layout is untouched: floor, lane,
-- kerbs, walls, the guards, the roam box, the pads, the hazard way, the pyramid and the twin obelisks stay as BuildZones made them. Same method and file shape as BuildZone1.lua.
-- Run order: ... BuildZones.lua -> BuildZone2.lua (this; re-runnable on its own: it clears what it made and the M5 fill it replaces, then builds again).
--   require(game.ServerStorage.DevSync:Clone()).run("BuildZone2.lua")
-- Zone 2 is EVEN: the bay (pyramid) is on the RIGHT wall, the twin obelisks (hero B) on the left. Signatures: the palm oasis (SA, bay side u 62) and the striped tent camp (SB, left u 96).
-- Removed (spec 3.4): the M5 shoulder slots (Props), toppers, hangers, scatter plates, the niche item boxes, the stepped mountains, the gate towers' crown boxes.
-- Every colour is a role of Skins/brickbrawl/Dressing (fill.zones[2], kit.shared, zone2, water) or a Tokens colour: none lives here. Placement is deterministic (no random).
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Dressing")) then
	error("BuildZone2: ReplicatedStorage.Skins.brickbrawl.Tokens / Dressing missing; run the DevSync sync first", 0)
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
local Dz, Dkit, Dwater = Dr.zone2, Dr.kit, Dr.water
if not (Dz and Dkit and Dkit.meshes and Dkit.shared and Dwater and Dr.fill and Dr.fill.zones and Dr.fill.zones[2]) then
	error("BuildZone2: Dressing.zone2 / kit / water / fill missing in the place's synced Skins; run the DevSync sync first", 0)
end
local F = FK.new({ K = K, P = P, C = C, fill = Dr.fill, StudLook = StudLook, CollectionService = CollectionService, kit = Dkit })
local ks = F.kitStats

local lines = {}
local function log(s) print(s); table.insert(lines, s) end
local fails = 0
local function check(label, ok, detail)
	log(("BuildZone2: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end

local function main()
local ZN = 2
local REG = ZC.M5.REGION
local CX = ZC.LANE.origin.X
local HW = REG.ROOM_WIDTH / 2
local XL, XR = CX - HW, CX + HW
local g = ZC.M5.FALLBACK_AREA.GATE_FIRST + ZC.M5.FALLBACK_AREA.GATE_STEP * (ZN - 1) -- gate Z of zone 2 (u = studs past it)
local BAY_MID = (REG.ROOM_START + REG.ROOM_END) / 2
local THROAT = REG.THROAT_LEN
local TL = CX - 18 - 1 -- the throat wall's inner face (left)
local ROAM = REG.ROAM_HALF_WIDTH
local BAY_Z0, BAY_Z1 = BAY_MID - 12, BAY_MID + 12

local Zones = workspace:FindFirstChild("Zones")
local R = Zones and Zones:FindFirstChild("Z2") and Zones.Z2:FindFirstChild("Region")
if not R then error("BuildZone2: Workspace.Zones.Z2.Region missing; run BuildZones.lua first", 0) end
for _, nm in ipairs({ "Props", "Toppers", "Hangers", "Niches", "FloorFill", "Mountains", "Landmark", "HeroB", "Gate" }) do
	if not R:FindFirstChild(nm) then error("BuildZone2: Region." .. nm .. " missing; run BuildZones.lua first", 0) end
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

-- ---------------------------------------------------------------- frames
local SIDES = { L = { roomF = XL, sg = 1, hasBay = false }, R = { roomF = XR, sg = -1, hasBay = true } } -- zone 2 is even: the bay (pyramid) is on the right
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

-- ---------------------------------------------------------------- shared recipe pieces (3.4 a, zone 2 column)
local FLW = Dz.flowers
local nPalm, nCactus, nBush, nFlower, nTuft = 0, 0, 0, 0, 0
local function sway(hx, hy, hz, odd, deg, period)
	return F.sway(Vector3.new(hx, hy, hz), odd and Vector3.new(0, 0, 1) or Vector3.new(1, 0, 0), deg or 1.5, period or 3.6)
end
-- TREE-L, the palm: Trunk_Curve 2 x 14 x 5 on the planter (d 2..4, Y 1..15) leaning 2.5 along a (yawT 0 leans to +Z, 180 to -Z) + Frond_Fan 12 x 3.5 x 12 centred d 5 on its top
-- (the fan hangs over the roam edge above Y 14 only: 7 studs, the rule allows 8). The trunk is the planter's, d 2..4 (spec 2.5 x 14 x 5: 2 wide keeps it on the planter).
local function palm(c, P0, name, a, yawT)
	nPalm += 1
	local n = nPalm
	local z = c.Z(a)
	local dz = fit(z - 2.5, z + 2.5, 2, name)
	if not dz then return end
	cmesh(c, P0, name .. "_Trunk", "Trunk_Curve", a, 3, 1, 2, 14, 5, yawT, Dz.palm, { dz = dz })
	local s = (yawT == 0) and 1 or -1
	local Z = z + dz + s * 1.25
	F.mesh(P0, name .. "_Frond", "Frond_Fan", c.X(5), 14.6, Z, 12, 3.5, 12, 90 * (n % 4), Dz.frond, ZN,
		{ double = true, amb = sway(c.X(3), 15, Z, n % 2 == 1) })
end
-- TREE-S, the cactus: Cactus 4 x 8 x 2.5 turned 90 so the arms spread along the wall (seen from the lane), d 3, base Y 1
local function cactus(c, P0, name, a, d, sx, sy, sz, yb)
	nCactus += 1
	return cmesh(c, P0, name, "Cactus", a, d or 3, yb or 1, sx or 4, sy or 8, sz or 2.5, 90, Dz.cactus, {})
end
local function bush(c, P0, tag, a, d, yb)
	nBush += 1
	cmesh(c, P0, tag .. "_Bush", "Blob_A", a, d, yb, 3.5, 2, 3.5, nBush * 50 % 360, "leaf2", {})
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
-- rocks are modelled to the shoulder as in zone 1 (TEAM CALL M6-BZ1-1): Rock_B 4 (d) x 5 x 8 (a), Rock_A 3.6 x 3 x 4
local function rockB(c, P0, tag, a) return cmesh(c, P0, tag .. "_RockB", "Rock_B", a, 2, 0, 4, 5, 8, 0, Dz.rock, { collide = true }) end
local function rockA(c, P0, tag, a) return cmesh(c, P0, tag .. "_RockA", "Rock_A", a, 2.2, 0, 3.6, 3, 4, 180, Dz.rock, {}) end
local birds = 0
local function bird(c, P0, tag, a, d, y)
	birds += 1
	cmesh(c, P0, tag .. "_Bird", "Critter_Bird", a, d, y, 1.2, 1, 1.6, 60 * birds, Dz.bird, { ambf = function(X, Z) return F.path("hop", Vector3.new(X, y + 0.2, Z), nil, nil, 4) end })
end

-- ---------------------------------------------------------------- clusters (3.4 b)
local function G1(c, P0, tag)
	palm(c, P0, tag .. "_Palm", 4, (nPalm % 2) * 180); cactus(c, P0, tag .. "_Cactus" .. (nCactus + 1), 12); bush(c, P0, tag, 8, 3.2, 1); flower(c, P0, tag, 14.5, 5.5); tuft(c, P0, tag, 1.5, 5); tuft(c, P0, tag, 9.5, 6.2)
end
local function G2(c, P0, tag)
	rockB(c, P0, tag, 4); rockA(c, P0, tag, 8.5); bush(c, P0, tag, 11.5, 3, 1); tuft(c, P0, tag, 2, 5.5); tuft(c, P0, tag, 10, 5.8); flower(c, P0, tag, 6.5, 5.6)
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
	for i, a in ipairs({ 0, 7, 15 }) do cbox(c, P0, tag .. "_Post" .. i, a, a + 1, 1, 4, 3, 4, Dz.fence, { collide = true }) end
	cbox(c, P0, tag .. "_RailA", 1, 7, 2, 3, 3, 4, Dz.rail, { collide = true })
	cbox(c, P0, tag .. "_RailB", 8, 15, 2, 3, 3, 4, Dz.rail, { collide = true })
	flower(c, P0, tag, 4, 5.3); flower(c, P0, tag, 11, 5.6)
	bird(c, P0, tag, 7.5, 3.5, 4)
end
-- SA, the palm oasis (length 18): water disc 10 across at (9, 10), two palms leaning apart, two reeds, two flat rocks, a flower
local oasisPos
local function SA(c, P0, tag)
	local PX, PZ = c.X(10), c.Z(9)
	local wd = F.disc(P0, tag .. "_Water", PX, PZ, 10, 0, 0.2, Dwater.color, ZN, { T = Dwater.transparency })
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
	palm(c, P0, tag .. "_PalmA", 4, 180) -- leans to -Z, away from the second
	palm(c, P0, tag .. "_PalmB", 13, 0) -- leans to +Z
	tuft(c, P0, tag, 6, 5.5, Dz.reed, true); tuft(c, P0, tag, 12, 6, Dz.reed, true)
	cmesh(c, P0, tag .. "_Pebble1", "Rock_A", 9, 4.8, 0, 3, 1.5, 3, 20, Dz.rock, {})
	cmesh(c, P0, tag .. "_Pebble2", "Rock_A", 11, 5.2, 0, 3, 1.5, 3, 110, Dz.rock, {})
	flower(c, P0, tag, 15, 5.5)
	oasisPos = Vector3.new(PX, 0, PZ)
end
-- SB, the striped tent camp (length 16): two posts, a striped round awning (two Awning_Round, N-5), three pots, a rug, a cactus, a lantern under the awning (light)
local function SB(c, P0, tag)
	local za, zb = c.Z(1), c.Z(13)
	local dz = fit(math.min(za, zb), math.max(za, zb), 0.5, tag .. "_Tent")
	if not dz then return end
	-- (TEAM CALL M6-BZ2-2: the posts run to Y 9.5 so they reach the awning's underside; the half barrel is 3 tall on its Y 7 base, the posts stand in its middle)
	cbox(c, P0, tag .. "_PostA", 1, 2, 1, 9.5, 3, 4, Dz.post, { collide = true, dz = dz })
	cbox(c, P0, tag .. "_PostB", 12, 13, 1, 9.5, 3, 4, Dz.post, { collide = true, dz = dz })
	local cx, cz = c.X(3), c.Z(7) + dz
	F.awning(P0, tag .. "_Awning", cx, 7, cz, 12, 3, 5, 90, Dz.awning[1], Dz.awning[2], ZN)
	cround(c, P0, tag .. "_PotA", "Cylinder", 4, 3, 1, 2.5, 2, Dz.potA, { collide = true, dz = dz })
	cround(c, P0, tag .. "_PotB", "Ball", 6.5, 2.9, 1, 2, 2, Dz.potB, { collide = true, dz = dz })
	cround(c, P0, tag .. "_PotC", "Cylinder", 9, 3.2, 1, 1.6, 1.4, Dz.potC, { collide = true, dz = dz })
	local rx0, rx1 = c.X(4.5), c.X(8.5)
	local rz0, rz1 = c.Z(3) + dz, c.Z(11) + dz
	F.plate(P0, tag .. "_Rug", math.min(rx0, rx1), math.max(rx0, rx1), math.min(rz0, rz1), math.max(rz0, rz1), Dz.rug, ZN)
	cactus(c, P0, tag .. "_Cactus", 15, 3, 4, 8, 2.5, 1)
	local lant = cround(c, P0, tag .. "_Lantern", "Ball", 7, 3, 6.2, 1.4, 1.4, "lamp", { N = true, dz = dz })
	if lant then
		F.light(lant, "lamp", ZN)
		F.box(P0, tag .. "_LanternRope", cx - 0.15, cx + 0.15, 7.6, 9.8, cz - 0.15, cz + 0.15, Dz.rope, ZN, {})
	end
end

local Shoulder = sub(Dress, "Shoulder")
local plan = { -- 3.4 (c): the bay side (right here) has no C; each window the same on both walls except the signatures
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

-- extras (3.6): one sandstone Arch on the wall without the bay (left) centred u 121, three dunes at the wall's foot
do
	local Ex = sub(Dress, "Extras")
	-- (TEAM CALL M6-BZ2-3: the arch stands at d 3.2..6 so no pilaster moves or drops it (u 114..118 stands inside its span; d >= 3.2 is clear of the pilaster by the rule); its legs sink to the floor;
	-- 2.8 thick, 2 into the roam edge, the limit)
	local ca = ctx("L", 113, 16, false)
	cmesh(ca, Ex, "Arch", "Arch", 8, 4.6, 0.3, 16, 12, 2.8, 90, Dz.arch, { dz = 0 })
	-- dunes: Hill_Mound 14 x 2.5 x 5 against the wall at d 0..5 (TEAM CALL M6-BZ2-3: the spec's d 1..7 would stand 3 studs into the roam); no pilaster rule (sand piled against a pilaster)
	for i, e in ipairs({ { "R", 88 }, { "L", 86 }, { "L", 121 } }) do
		local c = ctx(e[1], e[2], 0, false)
		local depth = (e[2] == 121) and 3 or 5 -- the one in front of the arch's wall stays behind the arch (d 0..3)
		-- M6-HP-1: one studded Block in the mesh's footprint (cmesh's placement with dz 0: X = c.X(d), Z = c.Z(a)), 0.5 into the floor, 2.5 above it
		F.stepMound(Ex, "Dune" .. i, c.X(depth / 2), 0, c.Z(0), 14, 2.5, depth, 90, Dz.dune, ZN, { single = "dune" })
	end
end

-- pennant swags (3.4 d): N-6 two-colour buntings 12 long, rope ends Y 20, at d 1.5, 3.5 where a pilaster cuts the span; 7: over both window columns on both walls, u 82..94 on both,
-- u 115..127 on the wall without the bay (left)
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

-- niche panes (N-8, B extra): the item boxes become a glowing pane and a sill
for _, sk in ipairs({ "L", "R" }) do
	local sd = SIDES[sk]
	for i, k in ipairs(nicheCols) do
		F.place(R.Niches, ("NI%d_%s"):format(i, sk), ("2 6 5 11 1 1.4 %s N\n1 7 3 4 1 2.5 %s"):format(Dz.pane, Dz.ledge), ZN, FK.wallMap("z", sd.roomF, sd.sg, 8 * k, 0), {})
	end
end

-- hanging cloth over the lip (VINE slot, 3.4 d): Cloth_Banner 4 x 10 hanging from the cap (Y 26 down to 16), d 1.75, the M5 hanger slots; 4 a wall, every second sways
do
	local Vn = sub(Dress, "Vines")
	for _, sk in ipairs({ "L", "R" }) do
		local sd = SIDES[sk]
		local n = 0
		for k = math.ceil((g + 31) / 8), math.floor((g + 189) / 8) do
			if k % 4 == 3 and n < 4 then
				local a0 = 8 * k + 2
				local u0 = a0 - g
				local skip = sd.hasBay and u0 + 4 > 101 and u0 < 129
				for _, nk in ipairs(nicheCols) do if a0 < 8 * nk + 8 and a0 + 4 > 8 * nk then skip = true end end
				for _, sp in ipairs(swagSpans[sk]) do if u0 < sp[2] and u0 + 4 > sp[1] then skip = true end end
				if not skip then
					n += 1
					local X, Z = sd.roomF + sd.sg * 1.75, a0 + 2
					F.mesh(Vn, ("Banner_%s%d"):format(sk, n), "Cloth_Banner", X, 26, Z, 4, 10, 0.6, 90, Dz.banners[n % 2 + 1], ZN,
						{ hang = true, double = true, amb = (n % 2 == 0) and F.sway(Vector3.new(X, 26, Z), Vector3.new(0, 0, 1), 5, 2.4) or nil })
				end
			end
		end
	end
end

-- wall tops (3.4 e): TOP-TREE (Cactus 5 x 9 x 3) and TOP-BUSH (Rock_A 4 x 3 x 4) alternate from the gate in the M5 topper gaps (cap top Y 29); a dune mound Hill_Mound 12 x 3.5 x 6 16 past each TOP-BUSH, 5 at most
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
						F.mesh(Tp, ("TopCactus%d"):format(nT), "Cactus", X, 29, zc, 5, 9, 3, 90, Dz.cactus, ZN, {})
					else
						F.mesh(Tp, ("TopRock%d"):format(nT), "Rock_A", X, 29, zc, 4, 3, 4, 40 * nT % 360, Dz.rock, ZN, {})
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

-- the throat's tops (3.4 g): one TOP-TREE (left wall u 8, right wall u 20) and one hanging banner over the lip (left u 24, right u 14); nothing below Y 20 (the cloth is 6 tall, as zone 1's vine)
do
	local Th = sub(Dress, "Throat")
	for _, e in ipairs({ { "L", 8, 24 }, { "R", 20, 14 } }) do
		local sg = (e[1] == "L") and 1 or -1
		local f = (e[1] == "L") and TL or (2 * CX - TL)
		local X = f + sg * 0.5
		F.mesh(Th, "Cactus_" .. e[1], "Cactus", X, 29, g + e[2], 5, 9, 3, 90, Dz.cactus, ZN, {})
		local vx = f + sg * 1.75
		F.mesh(Th, "Banner_" .. e[1], "Cloth_Banner", vx, 26, g + e[3], 4, 6, 0.6, 90, Dz.banners[(e[1] == "L") and 1 or 2], ZN,
			{ hang = true, double = true, amb = F.sway(Vector3.new(vx, 26, g + e[3]), Vector3.new(0, 0, 1), 5, 2.4) })
	end
end

-- the gate into the zone (3.4 i; BuildZones gate(2), in Region.Gate like the hub's): each tower's crown boxes become a Rock_A (the TOP-BUSH piece) between its merlons; a bracket and a lantern ball
-- (swaying, light, built off) on its approach face at Y 14
do
	local Gt = R.Gate
	for ti, t in ipairs({ { 180, 188 }, { 224, 232 } }) do
		local cx = (t[1] + t[2]) / 2
		F.mesh(Gt, "Crown" .. ti, "Rock_A", cx, 40, g - 1, 4, 3, 4, 90 * ti, Dz.gateRock, ZN, {})
		local bx = (ti == 1) and 184 or 227
		F.box(Gt, "LanternBracket" .. ti, bx, bx + 1, 15, 16, g - 7, g - 5, Dz.gateArm, ZN, {})
		local ball = F.round(Gt, "Lantern" .. ti, "Ball", bx + 0.5, 13, g - 6, 2, 2, 2, "lamp", ZN,
			{ N = true, amb = F.sway(Vector3.new(bx + 0.5, 16, g - 6), Vector3.new(1, 0, 0), 3, 3.0) })
		F.light(ball, "lamp", ZN)
	end
end

-- mountains behind the walls (3.4 h): each stepped mountain becomes one Hill_Mound from Y -1 to its top; row 2 carries a Cactus at three times the TOP-TREE's size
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
					F.mesh(Mo, ("Hill%d%s_Cactus"):format(mi, sk), "Cactus", cx, m[3] - 0.7, cz, 15, 27, 9, 90, Dz.cactus, ZN, {}) -- static (behind the wall; the tagged-mover cap)
				end
			end
		end
	end
end

-- ground cover (3.4 f): flower drifts (3 flowers, TEAM CALL M6-BZ2-4: Flower_Heads are the costliest piece per use), tufts, the worn trail
local drifts = {}
do
	local Gc = sub(Dress, "Ground")
	local OFF = { { 0, 0, 0 }, { 3, 2, 60 }, { -2, 3.5, 120 } }
	for di, dc in ipairs({ { 58, -30 }, { 120, 32 }, { 172, -28 } }) do -- even zone: v as the spec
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
	local Tr = sub(Gc, "Trail") -- the side without the bay (left, v < 0)
	for i, r in ipairs({ { 40, 70 }, { 76, 110 }, { 118, 150 }, { 158, 192 } }) do
		F.plate(Tr, "Trail" .. i, CX - 26, CX - 22, g + r[1], g + r[2], "kit.shared.dirtPath", ZN)
	end
end

-- life (3.6): two butterflies (oasis, second drift), two birds circling over the pyramid, the perched birds (G4's, one on an obelisk's pedestal), the dust
do
	local Lf = sub(Dress, "Life")
	local homes = { oasisPos or drifts[1], drifts[2] }
	for i, h in ipairs(homes) do
		F.mesh(Lf, "Butterfly" .. i, "Critter_Butterfly", h.X, 2, h.Z, 1.2, 0.2, 1, 45 * i, Dz.butterflies[i], ZN, { double = true, amb = F.path("flutter", Vector3.new(h.X, 2.1, h.Z), 6, 3, nil) })
	end
	local pyr = Vector3.new(XR + 8, 0, g + BAY_MID) -- over the pyramid
	F.mesh(Lf, "BirdCircle1", "Critter_Bird", pyr.X + 20, 62, pyr.Z, 1.2, 1, 1.6, 0, Dz.bird, ZN, { amb = F.path("circle", Vector3.new(pyr.X, 62, pyr.Z), 20, 8, nil) })
	F.mesh(Lf, "BirdCircle2", "Critter_Bird", pyr.X + 14, 66, pyr.Z, 1.2, 1, 1.6, 0, Dz.bird, ZN, { amb = F.path("circle", Vector3.new(pyr.X, 66, pyr.Z), 14, 6, nil) })
	-- the perched bird on the twin obelisks' pedestal (hero B: left, X 146, u 160; the pedestal top Y 34 is free between the two shafts, a 0)
	local ox, oz = CX - 60, g + 160
	F.mesh(Lf, "BirdPedestal", "Critter_Bird", ox, 34, oz, 1.2, 1, 1.6, 120, Dz.bird, ZN, { amb = F.path("hop", Vector3.new(ox, 34.2, oz), nil, nil, 4) })
	-- the palm beside the pyramid in the bay (p -11, q 2): leaning deeper into the bay (+X), the fan 9 wide
	do
		local bz = g + BAY_MID - 11
		local bxx = XR + 2
		F.mesh(Lf, "BayPalm_Trunk", "Trunk_Curve", bxx, 0.3, bz, 2.5, 14, 5, 90, Dz.palm, ZN, {})
		local fx = bxx + 1.25
		F.mesh(Lf, "BayPalm_Frond", "Frond_Fan", fx, 13.9, bz, 10, 3, 10, 30, Dz.frond, ZN, { double = true, amb = sway(bxx, 14.2, bz, false) })
	end
	-- dust: one invisible holder 60 x 1 x 150 at Y 29.5 over u 40..190, one emitter drifting sideways at about 2 studs/s; off until the controller enables it near the camera
	local Eff = require(brick.Effects)
	local hp = mk(Lf, "Dust", CX - 30, g + 40, CX + 30, g + 190, 29.5, 1, P.zone[ZN].wallA, { invisible = true, nocollide = true, noshadow = true })
	hp:SetAttribute("HFB_Smooth", true)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Dust"
	pe.Texture = (type(Eff.square) == "string") and Eff.square or ""
	pe.Color = ColorSequence.new((F.colour(ZN, Dz.dust)))
	pe.Size = NumberSequence.new(0.25)
	pe.LightEmission = 0
	pe.Lifetime = NumberRange.new(6, 8)
	pe.Rate = 6
	pe.Speed = NumberRange.new(1.5, 2.5)
	pe.SpreadAngle = Vector2.new(15, 15)
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.EmissionDirection = Enum.NormalId.Right
	pe.Enabled = false
	pe.Parent = hp
	F.tagIt(hp, "HFB_AmbEmit", { Range = 200 })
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
log(("BuildZone2: Region parts %d (before the M6 redecoration %d), Dress parts %d; kit instances %d (%s); kit triangles %d (as modelled)"):format(after, R:GetAttribute("M6Before"), dressParts, ks.inst, table.concat(byPiece, ", "), ks.tris))
log(("BuildZone2: Neon built %d, lights built %d, tags: %s"):format(ks.neon, ks.lights, table.concat(tags, ", ")))
log(("BuildZone2: pilaster rule: %d moved (%s), %d dropped (%s)"):format(moved, table.concat(movedList, "; "), dropped, table.concat(dropList, "; ")))
local bad, nb = F.kitFlat()
check(("KITFLAT: %d flat plates and discs, no two overlap in area"):format(nb), #bad == 0, table.concat(bad, ",", 1, math.min(#bad, 3)))
check(("zone 2 Region %d parts <= 720 (budget 4.2)"):format(after), after <= 720)
local zf, nboxes, nskip = WK.zfight(0.1)
for i, pr in ipairs(zf) do if i <= 30 then log(("BuildZone2: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
check("no Baseplate", workspace:FindFirstChild("Baseplate") == nil)
log(("BuildZone2: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
workspace:SetAttribute("HFB_BuildZone2Log", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildZone2Log", "ERROR " .. tostring(err))
	print("BuildZone2: ERROR " .. tostring(err))
	error("BuildZone2 failed: " .. tostring(err), 0)
end
