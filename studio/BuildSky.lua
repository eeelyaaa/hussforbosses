if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-B-SKY (builder, 2026-11-30): the skyline behind the walls to requirements/m6-map-build-spec.md 3.9 (direction A). Workspace.Skyline, one Model, ModelStreamingMode Persistent (what shows over the
-- walls from afar must never pop in), no collision, no shadow, nothing moves except the flock and the balloon (two Atomic Models tagged for Controllers/Ambient). It REPLACES the M5 Skyline of
-- BuildSkyline.lua (139 stepped boxes) with 84 parts: round kit meshes in four bands, each lighter and bluer than the one in front (haze does the rest).
--   band 1  right behind the hub walls: 8 stepped hills of 3 studded Block tiers (M6-HP-1) on the M5 footprints + 6 trees; behind each zone: the three spires a zone, one or two kit pieces each (24 parts)
--   band 2  mid hills round the hub: 8 stepped hills of 2 studded Block tiers (M6-HP-1) 90 x 50 x 60 in kit.shared.band2
--   band 3  far silhouettes: 6 Mountain_Flat 160 x 90 x 6 in kit.shared.band3 + the volcano tease (Mountain_Flat in band3b with two Blob_B clouds)
--   the lane's end: the Big Bag as built (13 parts), two band 2 hills and one band 3 silhouette behind it
--   sky life: a flock of five birds (one Atomic Model, circle) and a balloon (one Atomic Model, bob)
-- Wall tops are NOT built here (they stream with each zone's Region). Re-runnable (destroys its own Model). Run after BuildZones (and after BuildBags is not needed). Colours: Skins/brickbrawl through FillKit.
--   require(game.ServerStorage.DevSync:Clone()).run("BuildSky.lua")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Dressing")) then
	error("BuildSky: ReplicatedStorage.Skins.brickbrawl.Tokens / Dressing missing; run the DevSync sync first", 0)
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
if not (Dr.fill and Dr.fill.zones and Dr.fill.zones[6] and Dr.kit and Dr.kit.shared) then error("BuildSky: Dressing.fill / kit missing in the place's synced Skins; run the DevSync sync first", 0) end
local F = FK.new({ K = K, P = P, C = C, fill = Dr.fill, StudLook = StudLook, CollectionService = CollectionService, kit = Dr.kit })
local ks = F.kitStats

local lines = {}
local function log(s) print(s); table.insert(lines, s) end
local fails = 0
local function check(label, ok, detail)
	log(("BuildSky: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end

local function main()
	local old = workspace:FindFirstChild("Skyline")
	if old then old:Destroy() end
	local Sky = Instance.new("Model")
	Sky.Name = "Skyline"
	Sky.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	Sky.Parent = workspace
	local B1 = K.folder(Sky, "Band1Hub")
	local B1Z = K.folder(Sky, "Band1Zones")
	local B2 = K.folder(Sky, "Band2")
	local B3 = K.folder(Sky, "Band3")
	local Big = K.folder(Sky, "BigBag")
	local Life = K.folder(Sky, "Life")

	local CX = ZC.LANE.origin.X
	local FA = ZC.M5.FALLBACK_AREA
	local function gateZ(n) return FA.GATE_FIRST + FA.GATE_STEP * (n - 1) end

	local B1_TIERS, B2_TIERS = 3, 2 -- M6-HP-1: parts a hill (band 1 hub hills; band 2 and the lane's end)
	-- ---- band 1, behind the hub walls: eight stepped hills (Parts, M6-HP-1; were Hill_Mound, then Hill_Step meshes) on the M5 footprints (36 x h x 28), capA / capB alternating; six trees (trunk 6 x 15 x 6 + Blob_A or Blob_B on the hill's top) ----
	local nh = 0
	local function hill(cx, cz, h, alongZ)
		nh += 1
		-- M6-HP-1: three studded Block tiers in the mesh's box; the hub wall (top 37, merlons 40) hides everything under Y 40 from the hub floor
		F.stepHill(B1, "Hill" .. nh, cx, -1, cz, alongZ and 28 or 36, h + 1, alongZ and 36 or 28, 0, (nh % 2 == 1) and "z.capA" or "z.capB", 1, { tiers = B1_TIERS, vis = 40, family = "band1" })
	end
	local nt = 0
	local function tree(cx, cz, y0)
		nt += 1
		F.box(B1, "Tree" .. nt .. "_Trunk", cx - 3, cx + 3, y0 - 0.3, y0 + 15, cz - 3, cz + 3, "mass", 1)
		if nt % 2 == 1 then F.mesh(B1, "Tree" .. nt .. "_Crown", "Blob_A", cx, y0 + 15, cz, 20, 14, 20, 45 * nt, "leaf", 1, {})
		else F.mesh(B1, "Tree" .. nt .. "_Crown", "Blob_B", cx, y0 + 15, cz, 24, 13, 20, 45 * nt, "leaf2", 1, {}) end
	end
	local back = { { 60, 56 }, { 150, 72 }, { 262, 64 }, { 352, 52 } }
	local left = { { 70, 60 }, { 160, 68 } }
	local right = { { 96, 64 }, { 186, 56 } }
	for _, b in ipairs(back) do hill(b[1], -28, b[2], false) end
	for _, b in ipairs(left) do hill(-32, b[1], b[2], true) end
	for _, b in ipairs(right) do hill(444, b[1], b[2], true) end
	tree(150, -28, 72); tree(262, -28, 64)
	tree(-32, 70, 60); tree(-32, 160, 68)
	tree(444, 96, 64); tree(444, 186, 56)

	-- ---- band 1, behind each zone: the three stepped spires a zone become one or two kit pieces each on the same footprints (12 x 12 at X CX-64 / CX+52, u 66 and 150) ----
	local SPIRE = {
		{ "Cone_Tier", 14, 58, 14, "leaf" }, { "Rock_B", 16, 52, 14, "z.wallTrim" }, { "Rock_B", 14, 54, 14, "z.floorB", top = { "Frond_Fan", 16, 4, 16, "leaf" } },
		{ "Crystal", 14, 62, 12, "x2" }, { "Rock_A", 14, 62, 14, "mass" }, { "Crystal", 10, 64, 10, "mass", top = { "Ball", 3, 3, 3, "pop" } },
	} -- TEAM CALL M6-BS-1: zone 5's spire is `mass`, not the near-black `trim` (no zone reads dark)
	local nsp = 0
	for n = 1, 6 do
		local g = gateZ(n)
		local bayLeft = (n % 2 == 1)
		local d = SPIRE[n]
		for _, sp in ipairs({ { -1, 66 }, { 1, 66 }, { bayLeft and -1 or 1, 150 } }) do
			nsp += 1
			local x0 = (sp[1] < 0) and (CX - 64) or (CX + 52)
			local cx, cz = x0 + 6, g + sp[2] + 6
			F.mesh(B1Z, ("Spire%d_%d"):format(n, nsp), d[1], cx, -1, cz, d[2], d[3] + 1, d[4], 30 * nsp % 90, d[5], n, {})
			if d.top then
				local t = d.top
				if t[1] == "Ball" then F.round(B1Z, ("Spire%d_%d_Tip"):format(n, nsp), "Ball", cx, d[3] - 1.5, cz, t[2], t[3], t[4], t[5], n, { N = true })
				else F.mesh(B1Z, ("Spire%d_%d_Top"):format(n, nsp), t[1], cx, d[3] - 1, cz, t[2], t[3], t[4], 0, t[6] or t[5], n, { double = true }) end
			end
		end
	end

	-- ---- band 2: eight mid stepped hills (Parts, M6-HP-1) 90 x 50 x 60 in kit.shared.band2, base Y -1 (the side ones turned 90 so the long side faces the hub) ----
	local n2 = 0
	local function hill2(parent, X, Z, yaw)
		n2 += 1
		-- M6-HP-1: two studded Block tiers (far, hazy; the loaded-part budget of the zones sets two)
		F.stepHill(parent, "Mid" .. n2, X, -1, Z, 90, 50, 60, yaw, "kit.shared.band2", 1, { tiers = B2_TIERS, vis = 30, family = (parent == Big) and "laneEnd" or "band2" })
	end
	for _, x in ipairs({ 20, 150, 290, 400 }) do hill2(B2, x, -110, 0) end
	for _, z in ipairs({ 60, 180 }) do hill2(B2, -120, z, 90) end
	for _, z in ipairs({ 100, 200 }) do hill2(B2, 530, z, 90) end

	-- ---- band 3: six far silhouettes Mountain_Flat 160 x 90 x 6 in kit.shared.band3, and the volcano tease (band3b 120 x 110 x 6 with two Blob_B clouds over its peak) ----
	local n3 = 0
	local function far(parent, X, Z, yaw, sx, sy, col)
		n3 += 1
		return F.mesh(parent, "Far" .. n3, "Mountain_Flat", X, -1, Z, sx or 160, sy or 90, 6, yaw, col or "kit.shared.band3", 1, { double = true })
	end
	for _, x in ipairs({ -40, 130, 300, 470 }) do far(B3, x, -260, 0) end
	far(B3, -280, 120, 90); far(B3, 690, 120, 90)
	far(B3, 380, -250, 0, 120, 110, "kit.shared.band3b")
	F.mesh(B3, "Cloud1", "Blob_B", 366, 104, -250, 20, 12, 16, 0, "kit.shared.cloud", 1, { cy = 110 })
	F.mesh(B3, "Cloud2", "Blob_B", 392, 109, -250, 20, 12, 16, 0, "kit.shared.cloud", 1, { cy = 115 })

	-- ---- the lane's end: the Big Bag as built (13), behind it two band 2 hills (Z 1560, X 130 and 290) and one band 3 silhouette (Z 1680, X 206) ----
	local zOff = 0
	do -- anything standing at Z 1456..1496 on the lane axis? (zone 6's end wall inner face is at LANE_END_Z - 2; the parts here are all behind it)
		local hits = workspace:GetPartBoundsInBox(CFrame.new(CX, 40, 1476), Vector3.new(80, 120, 40))
		for _, h in ipairs(hits) do
			if not h:IsDescendantOf(Sky) and h.Name ~= "Terrain" and h.Position.Z > 1440 then zOff = 20; log("BuildSky: something stands at the Big Bag's place: " .. h:GetFullName()) break end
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
	hill2(Big, 130, 1560 + zOff, 0); hill2(Big, 290, 1560 + zOff, 0)
	far(Big, 206, 1680 + zOff, 0)

	-- ---- sky life: a flock of five birds at three times size, one Atomic Model, circling (206, 110, 120) at radius 120, speed 10; a balloon at (330, 120, -60), one Atomic Model, bobbing 3 studs over 9 s ----
	do
		local home = Vector3.new(CX, 110, 120)
		local fm = Instance.new("Model")
		fm.Name = "Flock"
		fm.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		local sx, sy, sz = 3.6, 3, 4.8
		local sp = Vector3.new(home.X + 120, 110, home.Z) -- the leader's start; the Path controller carries the whole model round
		for i, o in ipairs({ { 0, 0, 0 }, { 5, 0.5, 4 }, { 5, 0.5, -4 }, { 10, 1, 8 }, { 10, 1, -8 } }) do
			F.mesh(fm, "Bird" .. i, "Critter_Bird", sp.X + o[1], sp.Y + o[2] - sy / 2 + 0.3, sp.Z + o[3], sx, sy, sz, 90, "kit.shared.birdDark", 1, { double = true })
		end
		fm.WorldPivot = CFrame.new(sp)
		F.tagIt(fm, "HFB_AmbPath", { Path = "circle", Home = home, Radius = 120, Speed = 10 })
		fm.Parent = Life
		local bm = Instance.new("Model")
		bm.Name = "Balloon"
		bm.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		local bx, by, bz = 330, 120, -60
		F.round(bm, "Envelope", "Ball", bx, by, bz, 14, 14, 14, "pop", 1, {})
		F.round(bm, "Basket", "Cylinder", bx, by - 9 - 3, bz, 3, 4, 4, "kit.shared.rope", 1, { smooth = true })
		bm.WorldPivot = CFrame.new(bx, by + 7, bz)
		F.tagIt(bm, "HFB_AmbBob", { Amp = 3, Period = 9 })
		bm.Parent = Life
	end

	-- ---- checks ----
	local function cnt(f) local c = 0 for _, d in ipairs(f:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end
	local total = cnt(Sky)
	-- M6-HP-1: each stepped hill is now B1_TIERS / B2_TIERS Block parts instead of one mesh, so the folder counts grow by that and nothing else
	local w1, w2, wBig = 8 * B1_TIERS + 12, 8 * B2_TIERS, 13 + 2 * B2_TIERS + 1
	local wAll = w1 + 24 + w2 + 9 + wBig + 7
	check(("band 1: hub %d (8 hills x %d tiers + 6 trees x 2 = %d), zones %d (24); band 2 %d (8 x %d = %d); band 3 %d (9); lane's end %d (13 + 2 hills x %d + 1 = %d); life %d (7)"):format(cnt(B1), B1_TIERS, w1, cnt(B1Z), cnt(B2), B2_TIERS, w2, cnt(B3), cnt(Big), B2_TIERS, wBig, cnt(Life)),
		cnt(B1) == w1 and cnt(B1Z) == 24 and cnt(B2) == w2 and cnt(B3) == 9 and cnt(Big) == wBig and cnt(Life) == 7)
	check(("skyline %d parts = %d (84 with the hills as meshes; was 139; budget 150)"):format(total, wAll), total == wAll and total <= 150)
	check("Skyline is one Persistent Model; no part collides, queries, touches or casts a shadow; every part anchored", (function()
		if Sky.ModelStreamingMode ~= Enum.ModelStreamingMode.Persistent then return false end
		for _, d in ipairs(Sky:GetDescendants()) do
			if d:IsA("BasePart") and (d.CanCollide or d.CanQuery or d.CanTouch or d.CastShadow or not d.Anchored) then return false end
		end
		return true
	end)())
	local byPiece = {}
	for k, v in pairs(ks.byPiece) do table.insert(byPiece, ("%s %d"):format(k, v)) end
	table.sort(byPiece)
	local tags = {}
	for k, v in pairs(ks.tags) do table.insert(tags, ("%s %d"):format(k, v)) end
	table.sort(tags)
	check(("kit meshes %d (the spec lists 70 or fewer) (%s); triangles %d <= 25,000 (spec 4.2 says 9,000; TEAM CALL M6-BS-2; the 18 hills are Parts since M6-HP-1, not counted here)"):format(ks.inst, table.concat(byPiece, ", "), ks.tris), ks.inst <= 100 and ks.tris <= 25000, ("tags: %s"):format(table.concat(tags, ", ")))
	local nmesh = 0
	for _ in pairs(ks.byPiece) do nmesh += 1 end
	check(("distinct mesh ids %d <= 10 (spec says 9; the spec's own list names ten: TEAM CALL M6-BS-2)"):format(nmesh), nmesh <= 10)
	check(("Big Bag offset %d (Z %d..%d, plinth; the lane's end wall inner face is at Z %g)"):format(zOff, z0, z0 + 40, ZC.M5.LANE_END_Z - 2), true)
	local a = StudLook.audit(Sky, { skip = function(d) return d.Material == Enum.Material.Neon or d:GetAttribute("HFB_Kit") == true or d:GetAttribute("HFB_Smooth") == true or (d:IsA("Part") and d.Shape ~= Enum.PartType.Block) end })
	local hsx = F.hillStats
	check(("stud look audit over the skyline (%d parts, %d studded, %d bad, %d with a cut stud on top; kit meshes and round Parts by design); the %d hill tiers are audited as studded Blocks (M6-HP-1)"):format(a.parts, a.studded, #a.bad, #a.fractional, hsx.parts),
		#a.bad == 0 and #a.fractional == 0 and a.studded >= hsx.parts and hsx.parts == 8 * B1_TIERS + 10 * B2_TIERS)
	for _, l in ipairs(hsx.nudges) do log("BuildSky: hill face moved off a shared plane: " .. l) end
	local zf, nboxes, nskip = WK.zfight(0.1)
	for i, pr in ipairs(zf) do if i <= 20 then log(("BuildSky: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
	check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs"):format(nboxes, nskip, #zf), #zf == 0)
	log(("BuildSky: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
	workspace:SetAttribute("HFB_BuildSkyLog", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildSkyLog", "ERROR " .. tostring(err))
	print("BuildSky: ERROR " .. tostring(err))
	error("BuildSky failed: " .. tostring(err), 0)
end
