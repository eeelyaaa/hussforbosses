if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-WF-2 (builder-wf, 2026-11-29): the skyline behind the walls, to team/requirements/m5-world-fill.md section 2.7. Workspace.Skyline, one Model,
-- ModelStreamingMode Persistent (it is what shows over the walls from afar: nothing may pop in), no collision, no shadow.
--   * hub ring: 8 hills (the M3 mountain recipe, three tiers inset 6) + 2 trees = 54 parts
--   * zone spires: 3 a zone, 4 parts each = 72 (u 66..78 on both sides, u 150..162 on the bay's side, abs(v) 52..64)
--   * the Big Bag, the end of the lane, behind zone 6's end wall = 13 parts
-- Re-runnable (destroys its own Model). Run after BuildZones. Colours come from Skins/brickbrawl (Dressing.fill, Tokens) through FillKit.
--   require(game.ServerStorage.DevSync:Clone()).run("BuildSkyline.lua")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Dressing")) then
	error("BuildSkyline: ReplicatedStorage.Skins.brickbrawl.Tokens / Dressing missing; run the DevSync sync first", 0)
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
local StudLook, WK, FK = loadLib("StudLook"), loadLib("WallKit"), loadLib("FillKit")
local P = WK.palette(Tokens)
local K = WK.kit(StudLook, CollectionService)
if not (Dr.fill and Dr.fill.zones and Dr.fill.zones[6]) then error("BuildSkyline: Dressing.fill missing in the place's synced Skins; run the DevSync sync first", 0) end
local F = FK.new({ K = K, P = P, C = C, fill = Dr.fill, StudLook = StudLook, CollectionService = CollectionService })

local lines = {}
local function log(s) print(s); table.insert(lines, s) end
local fails = 0
local function check(label, ok, detail)
	log(("BuildSkyline: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end

local function main()
	local old = workspace:FindFirstChild("Skyline")
	if old then old:Destroy() end
	local Sky = Instance.new("Model")
	Sky.Name = "Skyline"
	Sky.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	Sky.Parent = workspace
	local Hills = K.folder(Sky, "HubRing")
	local Spires = K.folder(Sky, "Spires")
	local Big = K.folder(Sky, "BigBag")

	local CX = ZC.LANE.origin.X
	local REG, FA = ZC.M5.REGION, ZC.M5.FALLBACK_AREA
	local function gateZ(n) return FA.GATE_FIRST + FA.GATE_STEP * (n - 1) end

	-- ---- hub ring: 8 hills (36 x 28, three tiers each inset 6, tier tops h - 32, h - 14, h, a 1-stud top in capA / capB) and 2 trees ----
	local nh = 0
	local function hill(x0, z0, x1, z1, h)
		nh += 1
		local tops = { h - 32, h - 14, h }
		for ti = 1, 3 do
			local ins = (ti - 1) * 6
			local prev = (ti == 1) and -1 or tops[ti - 1]
			F.box(Hills, ("Hill%d_T%d_Body"):format(nh, ti), x0 + ins, x1 - ins, prev, tops[ti] - 1, z0 + ins, z1 - ins, "z.wallTrim", 1)
			F.box(Hills, ("Hill%d_T%d_Top"):format(nh, ti), x0 + ins, x1 - ins, tops[ti] - 1, tops[ti], z0 + ins, z1 - ins, (ti % 2 == 1) and "z.capA" or "z.capB", 1)
		end
	end
	local function tree(cx, cz, y0) -- zone 1's topper TA at x 3: trunk 6 x 15 x 6, canopies 18 x 9 x 18 and 12 x 6 x 12
		F.box(Hills, "Tree_Trunk", cx - 3, cx + 3, y0, y0 + 15, cz - 3, cz + 3, "mass", 1)
		F.box(Hills, "Tree_Canopy1", cx - 9, cx + 9, y0 + 15, y0 + 24, cz - 9, cz + 9, "leaf", 1)
		F.box(Hills, "Tree_Canopy2", cx - 6, cx + 6, y0 + 24, y0 + 30, cz - 6, cz + 6, "leaf2", 1)
	end
	for _, b in ipairs({ { 60, 56 }, { 150, 72 }, { 262, 64 }, { 352, 52 } }) do hill(b[1] - 18, -42, b[1] + 18, -14, b[2]) end -- behind the back wall
	for _, b in ipairs({ { 70, 60 }, { 160, 68 } }) do hill(-46, b[1] - 18, -18, b[1] + 18, b[2]) end -- behind the left wall
	for _, b in ipairs({ { 96, 64 }, { 186, 56 } }) do hill(430, b[1] - 18, 458, b[1] + 18, b[2]) end -- behind the right wall (not a mirror)
	tree(150, -28, 72) -- on the back hill at X 150 (its top tier, Z -30..-26)
	tree(444, 96, 64) -- on the right hill at Z 96

	-- ---- zone spires: 3 a zone, 4 parts each ----
	local SP = { -- h1, h2, h3, A, B, C
		{ 30, 18, 10, "mass", "leaf", "leaf2" }, { 34, 12, 6, "z.wallTrim", "mass", "z.floorA" }, { 32, 14, 8, "z.floorB", "mass", "leaf" },
		{ 34, 16, 12, "mass", "x2", "x1" }, { 34, 18, 10, "trim", "mass", "z.wallB" }, { 34, 20, 10, "mass", "trim", "x1" },
	}
	local nsp = 0
	for n = 1, 6 do
		local g = gateZ(n)
		local bayLeft = (n % 2 == 1)
		local d = SP[n]
		for _, sp in ipairs({ { -1, 66 }, { 1, 66 }, { bayLeft and -1 or 1, 150 } }) do
			nsp += 1
			local side, u = sp[1], sp[2]
			local x0 = (side < 0) and (CX - 64) or (CX + 52)
			local z0 = g + u
			local cxm, czm = x0 + 6, z0 + 6
			local nm = ("Spire%d_%d"):format(n, nsp)
			F.box(Spires, nm .. "_A", x0, x0 + 12, -1, d[1], z0, z0 + 12, d[4], n)
			F.box(Spires, nm .. "_B", cxm - 4, cxm + 4, d[1], d[1] + d[2], czm - 4, czm + 4, d[5], n)
			F.box(Spires, nm .. "_C", cxm - 2, cxm + 2, d[1] + d[2], d[1] + d[2] + d[3], czm - 2, czm + 2, d[6], n)
			F.box(Spires, nm .. "_Pop", cxm - 1, cxm + 1, d[1] + d[2] + d[3], d[1] + d[2] + d[3] + 2, czm - 1, czm + 1, "pop", n, { R = true })
		end
	end

	-- ---- the Big Bag at the end of the lane: eleven times the plot's, on its gallows (X from 206) ----
	local zOff = 0
	do -- anything standing at Z 1456..1496 on the lane axis? (zone 6's end wall inner face is at LANE_END_Z - 2; the parts here are all behind it)
		local hits = workspace:GetPartBoundsInBox(CFrame.new(CX, 40, 1476), Vector3.new(80, 120, 40))
		for _, h in ipairs(hits) do
			if not h:IsDescendantOf(Sky) and h.Name ~= "Terrain" and h.Position.Z > 1440 then zOff = 20; log("BuildSkyline: something stands at the Big Bag's place: " .. h:GetFullName()) break end
		end
	end
	local z0 = 1456 + zOff
	local function bb(name, x0, x1, y0, y1, za, zb, col) return F.box(Big, name, x0, x1, y0, y1, z0 + za, z0 + zb, col, 1) end
	local cz = 20 -- the bag's axis, 1476 - 1456
	bb("Plinth", 186, 244, -1, 4, 0, 40, "padStone")
	bb("Post", 232, 240, 4, 104, 16, 24, "plateBlue")
	bb("Beam", 198, 240, 104, 112, 16, 24, "plateBlue")
	for i, y in ipairs({ 100, 94, 88 }) do bb("Chain" .. i, 204, 208, y, y + 4, 18, 22, "shared.ink") end
	bb("BagTop", 198, 214, 84, 88, cz - 8, cz + 8, "kerbWhite")
	bb("BagUpper", 195, 217, 70, 84, cz - 11, cz + 11, "bagRed")
	bb("BagSeam", 195, 217, 62, 70, cz - 11, cz + 11, "bagRed")
	bb("BagLower", 195, 217, 48, 62, cz - 11, cz + 11, "bagRed")
	bb("BagBase", 198, 214, 44, 48, cz - 8, cz + 8, "bagRed")
	bb("Brace", 224, 232, 96, 104, 16, 24, "plateBlue")
	bb("PostCap", 232, 240, 112, 116, 16, 24, "kerbWhite")

	-- ---- checks ----
	local function cnt(f) local c = 0 for _, d in ipairs(f:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end
	check(("hub ring 54 parts (8 hills x 6 + 2 trees x 3), spires 72, Big Bag 13: %d / %d / %d"):format(cnt(Hills), cnt(Spires), cnt(Big)), cnt(Hills) == 54 and cnt(Spires) == 72 and cnt(Big) == 13)
	check(("skyline %d parts <= 300 (the spec's 139)"):format(cnt(Sky)), cnt(Sky) <= 300 and cnt(Sky) == 139)
	check("Skyline is one Persistent Model; no part collides, queries or casts a shadow", (function()
		if Sky.ModelStreamingMode ~= Enum.ModelStreamingMode.Persistent then return false end
		for _, d in ipairs(Sky:GetDescendants()) do
			if d:IsA("BasePart") and (d.CanCollide or d.CanQuery or d.CanTouch or d.CastShadow) then return false end
		end
		return true
	end)())
	check(("Big Bag offset %d (Z %d..%d, plinth; the lane's end wall inner face is at Z %g)"):format(zOff, z0, z0 + 40, ZC.M5.LANE_END_Z - 2), true)
	local a = StudLook.audit(Sky, { skip = function(d) return d.Material == Enum.Material.Neon end })
	check(("stud look audit over the skyline (%d parts, %d studded, %d bad)"):format(a.parts, a.studded, #a.bad), #a.bad == 0)
	local zf, nboxes = WK.zfight(0.1)
	for i, pr in ipairs(zf) do if i <= 20 then log(("BuildSkyline: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
	check(("ZFIGHT (%d visible boxes scanned): %d pairs"):format(nboxes, #zf), #zf == 0)
	log(("BuildSkyline: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
	workspace:SetAttribute("HFB_BuildSkylineLog", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildSkylineLog", "ERROR " .. tostring(err))
	print("BuildSkyline: ERROR " .. tostring(err))
	error("BuildSkyline failed: " .. tostring(err), 0)
end
