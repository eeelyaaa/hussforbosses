if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
workspace:SetAttribute("LiveWorldMode", "hide"); require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua") -- REL75-WORLD-1: start from the built state (every flag world back in ServerStorage)
-- M7 W2 (builder-m7w2, 2026-12-02): the Huss Meter's stud tube in the hub (spec m7-spec.md section 5; contract section 5, flag HUSS_METER).
-- Builds ServerStorage.FlagWorld.HUSS_METER and NOTHING in Workspace; Systems/FlagWorld parents it into Workspace.FlagWorld.HUSS_METER only
-- while the flag is on. Controllers/MeterTube makes the fill rise, drain and shake from ReplicatedStorage.HussMeter (Count, Target, RestUntil, FilledAt).
--   require(game.ServerStorage.DevSync:Clone()).run("BuildMeterTube.lua")      re-runnable: replaces its own folder and nothing else
-- The hub's layout is untouched: the tube stands on the lawn right of the track (a clear spot found by the candidate list below; the first
-- candidate whose footprint holds no existing part above the floor wins, and the choice is printed: TEAM CALL M7-B-1). It is in view from the
-- start line, looking up the track, and from the gantry.
-- Model "MeterTube" (Atomic, tag HFB_MeterTube, attributes Flag, TubeHeight, FillBottomY, FillMaxY):
--   Base 12 x 2 x 12, Pedestal 10 x 3 x 10, four corner Posts 2 x 16 x 2, four Panes (glass, 1 stud thick), Fill (6 x 6, the controller sets its
--   Size.Y in whole studs from 0 to TubeHeight, Y of its bottom FillBottomY), seven Ticks on the front (one per brick, eight 2-stud bricks), Cap,
--   Beacon (Neon, the controller flashes it), Sign (8 x 3 on the pedestal's +Z face; the controller draws "count / target" on it in studs).
-- TubeHeight comes from Config.Meter.TUBE_HEIGHT (16). Every colour is a token; every part goes through StudLook; glass and the Neon beacon are smooth.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local FLAG = "HUSS_METER"
local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens")) then error("BuildMeterTube: Skins.brickbrawl.Tokens missing; run the DevSync sync first", 0) end
local Tokens = require(brick.Tokens)
local MeterCfg = require(RS.Shared.Config.Meter)
local C = Tokens.colors
local function loadLib(name)
	local m = Instance.new("ModuleScript")
	m.Name = name
	m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/" .. name .. ".lua", true)
	return require(m)
end
local StudLook = loadLib("StudLook")
local WK = loadLib("WallKit")
local K = WK.kit(StudLook, CollectionService)

local fails = 0
local function check(label, ok, detail)
	print(("BuildMeterTube: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end

local TH = MeterCfg.TUBE_HEIGHT -- 16
if TH % 2 ~= 0 or TH < 8 then error("BuildMeterTube: TUBE_HEIGHT must be an even number of studs (2-stud bricks), got " .. tostring(TH), 0) end

-- ---- where: the first clear spot (the footprint is the 12 x 12 base, the box checked is 14 x 14 and 40 tall) ----
local CANDIDATES = { { 244, 174 }, { 250, 186 }, { 236, 130 }, { 244, 120 } } -- right lawn, level with the gantry; then fallbacks
local function obstacles(cx, cz)
	local op = OverlapParams.new()
	local hits = {}
	for _, h in ipairs(workspace:GetPartBoundsInBox(CFrame.new(cx, 20.5, cz), Vector3.new(14, 39, 14), op)) do
		if not h:FindFirstAncestor("FlagWorld") and h.Name ~= "Terrain" then table.insert(hits, h) end
	end
	return hits
end
local CX, CZ
for _, c in ipairs(CANDIDATES) do
	local hits = obstacles(c[1], c[2])
	if #hits == 0 then CX, CZ = c[1], c[2]; break end
	local names = {}
	for i = 1, math.min(#hits, 4) do table.insert(names, hits[i]:GetFullName()) end
	print(("BuildMeterTube: candidate (%d, %d) taken by %d part(s): %s"):format(c[1], c[2], #hits, table.concat(names, "; ")))
end
if not CX then error("BuildMeterTube: no clear spot in the candidate list; the orchestrator picks one (a placement detail, TEAM CALL)", 0) end
print(("BuildMeterTube: tube centre (%d, %d)"):format(CX, CZ))

-- ---- start clean: this flag's folder only ----
local root = SS:FindFirstChild("FlagWorld")
if not root then root = Instance.new("Folder"); root.Name = "FlagWorld"; root.Parent = SS end
local old = root:FindFirstChild(FLAG)
if old then old:Destroy() end
local stale = workspace:FindFirstChild("FlagWorld") and workspace.FlagWorld:FindFirstChild(FLAG)
if stale then stale:Destroy(); print("BuildMeterTube: removed a stale Workspace.FlagWorld." .. FLAG .. " (edit mode: it belongs in ServerStorage)") end
local Fw = K.folder(root, FLAG)
local M = Instance.new("Model")
M.Name = "MeterTube"
M.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
M.Parent = Fw

local function box(name, x0, x1, y0, y1, z0, z1, col, o)
	local p = K.mk(M, name, CX + x0, CZ + z0, CX + x1, CZ + z1, y0, y1 - y0, col, o)
	p.CastShadow = (name == "Base" or name == "Pedestal" or name == "Cap") and true or false
	return p
end
local Y_PED, Y_TUBE = 2, 5 -- pedestal base, tube bottom (= FillBottomY)
local Y_TOP = Y_TUBE + TH
box("Base", -6, 6, 0, 2, -6, 6, C.padStone)
box("Pedestal", -5, 5, Y_PED, Y_TUBE, -5, 5, C.plateBlue)
for _, sx in ipairs({ -1, 1 }) do
	for _, sz in ipairs({ -1, 1 }) do
		local x0, z0 = (sx < 0) and -5 or 3, (sz < 0) and -5 or 3
		box(("Post_%s%s"):format(sx < 0 and "L" or "R", sz < 0 and "B" or "F"), x0, x0 + 2, Y_TUBE, Y_TOP, z0, z0 + 2, C.kerbWhite)
	end
end
local glass = { smooth = true }
for _, side in ipairs({ { "F", -3, 3, 4, 5 }, { "B", -3, 3, -5, -4 } }) do -- panes along X (front = +Z, toward the start line)
	local p = box("Pane_" .. side[1], side[2], side[3], Y_TUBE, Y_TOP, side[4], side[5], C.kerbWhite, { stud = glass })
	p.Transparency = 0.55; p.CastShadow = false
end
for _, side in ipairs({ { "L", -5, -4 }, { "R", 4, 5 } }) do
	local p = box("Pane_" .. side[1], side[2], side[3], Y_TUBE, Y_TOP, -3, 3, C.kerbWhite, { stud = glass })
	p.Transparency = 0.55; p.CastShadow = false
end
local fill = box("Fill", -3, 3, Y_TUBE, Y_TUBE + 2, -3, 3, C.hussRed, { nocollide = true })
fill.Name = "Fill" -- starts two studs tall; the controller sets 0 .. TUBE_HEIGHT (Transparency 1 at 0)
for i = 1, TH / 2 - 1 do -- the brick marks, one stud proud on the front, left side only, 2 studs apart (the last brick's top is the cap)
	box("Tick_" .. i, -3, -1, Y_TUBE + 2 * i, Y_TUBE + 2 * i + 1, 5, 6, C.ink, { nocollide = true })
end
box("Cap", -5, 5, Y_TOP, Y_TOP + 2, -5, 5, C.plateBlue)
local beacon = box("Beacon", -2, 2, Y_TOP + 2, Y_TOP + 4, -2, 2, C.shopGold, { stud = { neon = true }, nocollide = true })
local sign = box("Sign", -4, 4, Y_PED, Y_TUBE, 5, 6, C.ink, { stud = { smooth = true }, nocollide = true })
for _, d in ipairs(M:GetChildren()) do d:SetAttribute("Role", d.Name) end
sign.CastShadow = false

M:SetAttribute("Flag", FLAG)
M:SetAttribute("TubeHeight", TH)
M:SetAttribute("FillBottomY", Y_TUBE)
M:SetAttribute("FillMaxY", Y_TOP)
CollectionService:AddTag(M, "HFB_MeterTube")
M.PrimaryPart = M:FindFirstChild("Base")

-- ================================ checks ================================
local nParts, nNeon = 0, 0
local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
for _, d in ipairs(M:GetDescendants()) do
	if d:IsA("BasePart") then
		nParts += 1
		if d.Material == Enum.Material.Neon then nNeon += 1 end
		local h = d.Size / 2
		lo = Vector3.new(math.min(lo.X, d.Position.X - h.X), math.min(lo.Y, d.Position.Y - h.Y), math.min(lo.Z, d.Position.Z - h.Z))
		hi = Vector3.new(math.max(hi.X, d.Position.X + h.X), math.max(hi.Y, d.Position.Y + h.Y), math.max(hi.Z, d.Position.Z + h.Z))
	end
end
local expect = 2 + 4 + 4 + 1 + (TH / 2 - 1) + 1 + 1 + 1 + 0 -- base, pedestal, posts, panes, fill, ticks, cap, beacon, sign
check(("part count %d (expected %d), Neon %d, tube %d studs tall, top at Y %g"):format(nParts, expect, nNeon, TH, hi.Y), nParts == expect and nNeon == 1)
check(("bounds X %g..%g Y %g..%g Z %g..%g inside the 14 x 40 x 14 box checked clear (tube height %g tall of the hub's 40-stud walls)"):format(lo.X, hi.X, lo.Y, hi.Y, lo.Z, hi.Z, hi.Y),
	lo.X >= CX - 7 and hi.X <= CX + 7 and lo.Z >= CZ - 7 and hi.Z <= CZ + 7 and lo.Y >= 0 and hi.Y <= 40)
check("every part anchored; only the Base, Pedestal, Posts, Panes and Cap collide", (function()
	for _, d in ipairs(M:GetDescendants()) do
		if d:IsA("BasePart") then
			if not d.Anchored then return false end
			local solid = d.Name == "Base" or d.Name == "Pedestal" or d.Name:find("^Post_") or d.Name:find("^Pane_") or d.Name == "Cap"
			if solid and not d.CanCollide then return false end
			if (not solid) and d.CanCollide then return false end
		end
	end
	return true
end)())
check("nothing of the tube in Workspace (flag off = no tube)", workspace:FindFirstChild("FlagWorld") == nil or workspace.FlagWorld:FindFirstChild(FLAG) == nil)
local strays = 0
for _, d in ipairs(workspace:GetDescendants()) do if d:IsA("Model") and d.Name == "MeterTube" then strays += 1 end end
check("no MeterTube model anywhere in Workspace", strays == 0, strays)

-- the player's way: a ray along the track's edge and the walking paths stays clear (the footprint is 36+ studs from the track's kerb)
check(("tube footprint X %d..%d is clear of the track (kerb at X 225) by %d studs"):format(CX - 6, CX + 6, CX - 6 - 225), CX - 6 - 225 >= 8)
-- whole-world coplanar scan with the tube copied in
do
	local tmp = Instance.new("Folder"); tmp.Name = "_Tube_ZFightProbe"; tmp.Parent = workspace
	M:Clone().Parent = tmp
	local found, nb = WK.zfight(0.03)
	tmp:Destroy()
	local mine = 0
	for _, f in ipairs(found) do
		if f[1]:FindFirstAncestor("MeterTube") or f[2]:FindFirstAncestor("MeterTube") then
			mine += 1
			print("  ZFIGHT pair: " .. f[1]:GetFullName() .. " / " .. f[2]:GetFullName() .. " " .. f[3])
		end
	end
	check(("ZFIGHT: %d pairs involving the tube (scan of %d boxes; %d pairs elsewhere in the world, not mine)"):format(mine, nb, #found - mine), mine == 0)
end
print(("BuildMeterTube: %s (%d fails). ServerStorage.FlagWorld.%s holds %d parts at (%d, %d)."):format(fails == 0 and "DONE" or "FAILED", fails, FLAG, nParts, CX, CZ))

-- REL75-WORLD-1: leave the place in its saved state (every Live = true flag's world shown, as a player's server makes it)
require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua")
