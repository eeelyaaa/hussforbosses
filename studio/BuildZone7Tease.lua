if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
workspace:SetAttribute("LiveWorldMode", "hide"); require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua") -- REL75-WORLD-1: start from the built state (every flag world back in ServerStorage)
-- M7 W2 (builder-m7w2, 2026-12-02): the Zone 7 tease, an OVERLAY on zone 6's end wall (requirements/roadmap/m7-spec.md 3.2, "In part one"; contract
-- section 5, flag ZONE7_TEASE). Builds ServerStorage.FlagWorld.ZONE7_TEASE and NOTHING in Workspace. Systems/FlagWorld parents that folder into
-- Workspace.FlagWorld.ZONE7_TEASE only while the flag is on; with the flag off the M6 end wall is exactly as built (this script never touches it).
--   require(game.ServerStorage.DevSync:Clone()).run("BuildZone7Tease.lua")      re-runnable: it replaces its own folder and nothing else
-- What it makes (all parts anchored, studded boxes, every colour a token):
--   Cracks (Model, Atomic)       a jagged crack climbing the end wall's inner face and two branches: ink slabs, front face 2 studs in front of the
--                                wall's face (1 stud proud of the checker cells); each slab has a Neon halo behind it ("light behind the cracks"),
--                                the halos' front faces 0.04 apart so no two coplanar faces overlap (z-fighting rule)
--   LooseBricks (Model, Atomic)  three 4 x 2 x 2 / 2 x 2 x 2 bricks that fell, on the floor in front of the wall; no collision, no query, no touch
--   BagSway (Configuration)      the Big Bag's sway: NOT parts. The Big Bag stays as built in Workspace.Skyline.BigBag; while the flag is on,
--                                Systems/FlagWorld tags the parts named in the attribute Parts with HFB_Sway and sets Hinge / Axis (Controllers/Sway then
--                                swings them). Attributes: Parts (comma list of Skyline.BigBag part names), Hinge (Vector3), Axis (Vector3), Tag.
-- Z-fighting: the scan at the end (the overlay copied into Workspace, whole-world scan, copy removed) must print "ZFIGHT: 0 pairs".
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local FLAG = "ZONE7_TEASE"
local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens")) then error("BuildZone7Tease: Skins.brickbrawl.Tokens missing; run the DevSync sync first", 0) end
local Tokens = require(brick.Tokens)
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
local P = WK.palette(Tokens)
local K = WK.kit(StudLook, CollectionService)

local fails = 0
local function check(label, ok, detail)
	print(("BuildZone7Tease: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end

-- ---- the wall as built: find zone 6's end wall body and read its inner face from it (never from a literal) ----
local FACE = ZC.M5.LANE_END_Z - 2 -- 1434: the inner face, facing -Z
local CX = ZC.LANE.origin.X -- 206
local bodies = {}
for _, h in ipairs(workspace:GetPartBoundsInBox(CFrame.new(CX, 10, FACE + 1), Vector3.new(120, 20, 1.5), OverlapParams.new())) do
	if h.Name:find("Body", 1, true) and math.abs(h.Position.Z - (FACE + 1)) < 0.01 and h.Size.Z == 2 then table.insert(bodies, h) end
end
check("zone 6's end wall body found at Z " .. FACE .. ".." .. (FACE + 2), #bodies >= 1, #bodies .. " body part(s)")
if #bodies < 1 then error("BuildZone7Tease: the end wall is not in the place (run BuildZones first)", 0) end
local wx0, wx1 = math.huge, -math.huge
for _, b in ipairs(bodies) do wx0 = math.min(wx0, b.Position.X - b.Size.X / 2); wx1 = math.max(wx1, b.Position.X + b.Size.X / 2) end

-- ---- start clean: this flag's folder only ----
local root = SS:FindFirstChild("FlagWorld")
if not root then root = Instance.new("Folder"); root.Name = "FlagWorld"; root.Parent = SS end
local old = root:FindFirstChild(FLAG)
if old then old:Destroy() end
local stale = workspace:FindFirstChild("FlagWorld") and workspace.FlagWorld:FindFirstChild(FLAG)
if stale then stale:Destroy(); print("BuildZone7Tease: removed a stale Workspace.FlagWorld." .. FLAG .. " (edit mode: it belongs in ServerStorage)") end
local Fw = K.folder(root, FLAG)

local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m.Parent = parent
	return m
end
local function box(parent, name, x0, x1, y0, y1, z0, z1, col, o)
	local p = K.mk(parent, name, x0, z0, x1, z1, y0, y1 - y0, col, o)
	p.CastShadow = false
	return p
end

-- ---- the cracks: ink slabs 1.5 deep, front face at FACE - 2.5 (1431.5: in front of the cell fronts at FACE - 1, the drips and base course at FACE - 2, and the
-- pilasters at FACE - 3, which stand outside X 176..212 / 214..218), back face at FACE - 1 = the cells' front face (opposite facings, so no overlap) ----
local Cr = model(Fw, "Cracks")
local ink, glow = C.ink, C.shopGold
local slabs = {} -- { x0, x1, y0, y1 }
for k = 0, 5 do -- the spine: 2 wide, 4 tall (the last 3), each shifted a stud from the one below so they join (areas never overlap)
	local x0 = ({ 202, 201, 202, 203, 203, 203 })[k + 1]
	table.insert(slabs, { x0, x0 + 2, 2 + 4 * k, math.min(6 + 4 * k, 25) })
end
for _, s in ipairs({ { 197, 200, 10, 12 }, { 194, 197, 11, 13 }, { 191, 194, 12, 14 }, -- branch left (abutting, never overlapping)
	{ 205, 208, 18, 20 }, { 208, 211, 19, 21 } }) do table.insert(slabs, s) end
for i, s in ipairs(slabs) do
	box(Cr, ("Crack_%02d"):format(i), s[1], s[2], s[3], s[4], FACE - 2.5, FACE - 1, ink, { nocollide = true })
end
-- The halo: Neon, bigger than its crack by 0.44 .. 0.84 stud on every side in X and Y (a different amount each, so no edge matches another part's), and its own
-- front (1432.3 .. 1432.7) and back (1433.2 .. 1433.6) depth, so the scan finds no two same-facing faces within 0.03 that overlap in area.
for i, s in ipairs(slabs) do
	local pad = 0.4 + 0.04 * i
	local p = box(Cr, ("Glow_%02d"):format(i), s[1] - pad, s[2] + pad, s[3] - pad, s[4] + pad, FACE - 1.7 + 0.04 * (i - 1), FACE - 0.8 + 0.04 * (i - 1), glow, { nocollide = true, stud = { neon = true } })
	p.CanQuery = false; p.CanTouch = false
end
for _, d in ipairs(Cr:GetChildren()) do d.CanQuery = false; d.CanTouch = false end

-- ---- three loose bricks on the lane's end plate (its top is Y 0.2) in front of the wall (no collision: nothing to trip on) ----
local Lb = model(Fw, "LooseBricks")
local zone6 = P.zone[6]
local GROUND = 0.2
for i, b in ipairs({
	{ 196, 200, FACE - 6, FACE - 4, zone6.wallB }, { 205, 207, FACE - 8, FACE - 6, zone6.wallTrim }, { 209, 211, FACE - 7, FACE - 5, zone6.wallB },
}) do
	local p = box(Lb, "Brick_" .. i, b[1], b[2], GROUND, GROUND + 2, b[3], b[4], b[5], { nocollide = true })
	p.CanQuery = false; p.CanTouch = false
end

-- ---- the Big Bag's sway: data only (see the header) ----
local sway = Instance.new("Configuration")
sway.Name = "BagSway"
sway:SetAttribute("Parts", "Chain1,Chain2,Chain3,BagTop,BagUpper,BagSeam,BagLower,BagBase")
sway:SetAttribute("Hinge", Vector3.new(206, 104, 1476)) -- the beam's underside over the chains (Skyline.BigBag: Beam Y 104..112, chains X 204..208, bag axis Z 1476)
sway:SetAttribute("Axis", Vector3.new(0, 0, 1)) -- swings sideways along X, like a bag on its chain
sway:SetAttribute("Tag", "HFB_Sway")
sway.Parent = Fw

-- ================================ checks ================================
local nParts, nNeon = 0, 0
local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
for _, d in ipairs(Fw:GetDescendants()) do
	if d:IsA("BasePart") then
		nParts += 1
		if d.Material == Enum.Material.Neon then nNeon += 1 end
		local h = d.Size / 2
		lo = Vector3.new(math.min(lo.X, d.Position.X - h.X), math.min(lo.Y, d.Position.Y - h.Y), math.min(lo.Z, d.Position.Z - h.Z))
		hi = Vector3.new(math.max(hi.X, d.Position.X + h.X), math.max(hi.Y, d.Position.Y + h.Y), math.max(hi.Z, d.Position.Z + h.Z))
	end
end
check(("part count %d (cracks 11 + halos 11 + bricks 3 = 25), Neon %d (cap 40)"):format(nParts, nNeon), nParts == 25 and nNeon == 11)
check(("bounds X %g..%g Y %g..%g Z %g..%g inside the wall's run X %g..%g, Y 0..26, Z %d..%d"):format(lo.X, hi.X, lo.Y, hi.Y, lo.Z, hi.Z, wx0, wx1, FACE - 8, FACE),
	lo.X >= wx0 and hi.X <= wx1 and lo.Y >= 0 and hi.Y <= 26 and lo.Z >= FACE - 8 and hi.Z <= FACE)
check("every part anchored, none collides, none queries or touches", (function()
	for _, d in ipairs(Fw:GetDescendants()) do
		if d:IsA("BasePart") and (not d.Anchored or d.CanCollide or d.CanQuery or d.CanTouch) then return false end
	end
	return true
end)())
check("nothing of the overlay in Workspace (flag off = the M6 wall)", workspace:FindFirstChild("FlagWorld") == nil or workspace.FlagWorld:FindFirstChild(FLAG) == nil)
local crackNames = 0
for _, d in ipairs(workspace:GetDescendants()) do if d:IsA("BasePart") and (d.Name:find("Crack_", 1, true) or d.Name:find("Glow_", 1, true) or d.Name:find("Brick_", 1, true)) then crackNames += 1 end end
check("no Crack_ / Glow_ / Brick_ part anywhere in Workspace", crackNames == 0, crackNames)

-- what the cracks overlap in the wall as built (expected: the 8 x 8 checker cells, drips, base course, the invisible End blocker)
do
	local others, byName = 0, {}
	local op = OverlapParams.new()
	for _, d in ipairs(Cr:GetChildren()) do
		for _, h in ipairs(workspace:GetPartBoundsInBox(d.CFrame, d.Size - Vector3.new(0.02, 0.02, 0.02), op)) do
			local n = h.Name:gsub("%d+", "#")
			byName[n] = (byName[n] or 0) + 1
			if not (h.Name:find("Cell", 1, true) or h.Name:find("Body", 1, true) or h.Name:find("Drip", 1, true) or h.Name:find("Base_", 1, true) or h.Name == "End") then others += 1 end
		end
	end
	local parts = {}
	for n, c in pairs(byName) do table.insert(parts, n .. "=" .. c) end
	check("the cracks overlap only the wall's cells, drips, base course and End blocker (no hanger, window or banner under them)", others == 0, table.concat(parts, ", "))
end
-- loose bricks stand on the floor: a ray down from each lands at Y 0
for _, b in ipairs(Lb:GetChildren()) do
	local r = workspace:Raycast(b.Position + Vector3.new(0, 5, 0), Vector3.new(0, -12, 0))
	check(b.Name .. " stands on the ground (ray lands at Y " .. (r and ("%.2f"):format(r.Position.Y) or "none") .. ")", r ~= nil and math.abs(r.Position.Y - GROUND) < 0.06)
end

-- coplanar faces: copy the overlay into Workspace, scan the whole world, remove the copy
do
	local tmp = Instance.new("Folder"); tmp.Name = "_Tease_ZFightProbe"; tmp.Parent = workspace
	for _, c in ipairs(Fw:GetChildren()) do if not c:IsA("Configuration") then c:Clone().Parent = tmp end end
	local found, nb = WK.zfight(0.03)
	tmp:Destroy()
	local mine = 0
	for _, f in ipairs(found) do
		if f[1].Name:find("Crack_") or f[1].Name:find("Glow_") or f[1].Name:find("Brick_") or f[2].Name:find("Crack_") or f[2].Name:find("Glow_") or f[2].Name:find("Brick_") then
			mine += 1
			print("  ZFIGHT pair: " .. f[1]:GetFullName() .. " / " .. f[2]:GetFullName() .. " " .. f[3])
		end
	end
	check(("ZFIGHT: %d pairs involving the overlay (scan of %d boxes; %d pairs elsewhere in the world, not mine)"):format(mine, nb, #found - mine), mine == 0)
end
print(("BuildZone7Tease: %s (%d fails). ServerStorage.FlagWorld.%s holds %d parts. The wall itself was not touched."):format(fails == 0 and "DONE" or "FAILED", fails, FLAG, nParts))

-- REL75-WORLD-1: leave the place in its saved state (every Live = true flag's world shown, as a player's server makes it)
require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua")
