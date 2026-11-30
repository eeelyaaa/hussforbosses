if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- WorldZ3 (M6-B-Z3, builder, 2026-11-30): zone 3 Sand Blocks after BuildZone3.lua, to requirements/m6-map-build-spec.md 3.4, 3.6, 4.2, 5.
-- Edit mode, after BuildZones.lua and BuildZone3.lua (the kit imported into ServerStorage.KitScratch first):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/WorldZ3.lua")
-- Rows: parts <= 740, the M5 fill really gone, kit pieces by recipe (against the build's own record), the tag contract (Sway / Path / Flow / Emit / Light / Spin), collision and shadow,
-- DoubleSided, the roam area (ground cover only, foliage overhang limits, nothing nearer the lane than abs(v) 21), the throat (nothing below Y 20, 3 proud), the clear strips, Neon and lights,
-- no GUI, KITFLAT, the gate crowns and lanterns, the palms and the arch, lantern heads warm yellow (zone 3 and the hub), the stud audit, ZFIGHT, triangles against the proposed zone budget.
-- Result in Workspace attribute HFB_WorldZ3Log.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local fails, passes, LOG = 0, 0, {}
local function check(label, ok, detail)
	if ok then passes += 1 else fails += 1 end
	local l = ("%s WorldZ3 %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or "")
	print(l)
	table.insert(LOG, l)
end
local function loadLib(name)
	local m = Instance.new("ModuleScript"); m.Name = name
	m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/" .. name .. ".lua", true)
	return require(m)
end
local StudLook, WK, FK = loadLib("StudLook"), loadLib("WallKit"), loadLib("FillKit")
local ZC = require(RS.Shared.Config.Zones)
local REG = ZC.M5.REGION
local CX = ZC.LANE.origin.X
local g = ZC.M5.FALLBACK_AREA.GATE_FIRST + ZC.M5.FALLBACK_AREA.GATE_STEP * 2 -- gate Z of zone 3
local ROAM = REG.ROAM_HALF_WIDTH
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end
local function aabb(p)
	local lo, hi = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
	local h = p.Size / 2
	for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
		local w = p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
		lo = Vector3.new(math.min(lo.X, w.X), math.min(lo.Y, w.Y), math.min(lo.Z, w.Z))
		hi = Vector3.new(math.max(hi.X, w.X), math.max(hi.Y, w.Y), math.max(hi.Z, w.Z))
	end end end
	return lo, hi
end
local function isKit(p) return p:GetAttribute("HFB_Kit") == true end
-- M6-HP-1 (builder-m6hills, 2026-11-30): the mountains, wall-top mounds and dunes are stepped Block Parts in Folders tagged HFB_StepHill (family zone / mound / dune),
-- no longer Hill_Step / Mound_Step meshes; these count them where the rows counted the meshes
local function stepHills(root, fam)
	local h, t = 0, 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("Folder") and d:GetAttribute("HFB_StepHill") ~= nil and (fam == nil or d:GetAttribute("HFB_StepHill") == fam) then h += 1; t += #d:GetChildren() end
	end
	return h, t
end

local R = workspace:FindFirstChild("Zones") and workspace.Zones:FindFirstChild("Z3") and workspace.Zones.Z3:FindFirstChild("Region")
local Dress = R and R:FindFirstChild("Dress")
check("Zones.Z3.Region and Region.Dress exist, Region attribute M6Dressed", R ~= nil and Dress ~= nil and R:GetAttribute("M6Dressed") == true)
if not (R and Dress) then
	workspace:SetAttribute("HFB_WorldZ3Log", table.concat(LOG, "\n"))
	return
end
local nRegion, nDress = partsOf(R), partsOf(Dress)
check(("parts: zone 3 Region %d <= 740 (spec 4.2; M5 Region was %s), Dress %d <= 265"):format(nRegion, tostring(R:GetAttribute("M6Before")), nDress), nRegion <= 740 and nDress <= 265)

-- the dressed parts: Dress, the new niche panes, the mountains, hero B and the hero A bay
local dressed = {}
for _, root in ipairs({ Dress, R.Mountains, R.HeroB, R.Landmark }) do
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then table.insert(dressed, d) end end
end

-- ---- the M5 fill is gone ----
do
	local scat = 0
	for _, d in ipairs(R.FloorFill:GetChildren()) do if d.Name:find("^Scat") then scat += 1 end end
	local mtH, mtT = stepHills(R.Mountains, "zone")
	check(("M5 fill removed: Props %d, Toppers %d, Hangers %d (all 0), scatter plates %d (0), Niches %d parts (4 niches x (4 shell + 2 pane / sill) = 24), Mountains %d stepped hills (<= 6) of %d tier parts (2 each: the loaded-part budget) + %d prop parts (<= 8) (M6-HP-1; while each hill was one mesh the row read <= 14 parts); the heroes stay: brick ship %d parts and lighthouse %d parts (both > 0)"):format(
		partsOf(R.Props), partsOf(R.Toppers), partsOf(R.Hangers), scat, partsOf(R.Niches), mtH, mtT, partsOf(R.Mountains) - mtT, partsOf(R.Landmark), partsOf(R.HeroB)),
		partsOf(R.Props) == 0 and partsOf(R.Toppers) == 0 and partsOf(R.Hangers) == 0 and scat == 0 and partsOf(R.Niches) == 24 and (mtH <= 6 and mtH >= 1 and mtT == 2 * mtH and partsOf(R.Mountains) - mtT <= 8) and partsOf(R.Landmark) > 0 and partsOf(R.HeroB) > 0
		and R.Landmark:GetAttribute("Kind") == "ship" and R.HeroB:GetAttribute("Kind") == "lighthouse" and (R.Landmark:GetAttribute("Height") or 0) >= 48)
	-- the ship's sail boxes and flag are gone, cloth sails hang in their place
	local boxSail = 0
	for _, nm in ipairs({ "Hero_10", "Hero_11", "Hero_12", "Hero_15" }) do if R.Landmark:FindFirstChild(nm) then boxSail += 1 end end
	local sails = 0
	for _, nm in ipairs({ "SailA", "SailB", "SailC", "Flag" }) do local d = R.Landmark:FindFirstChild(nm) if d and d:GetAttribute("KitPiece") == "Cloth_Banner" then sails += 1 end end
	check(("the brick ship: the 3 sail boxes and the flag box are gone (%d left), 4 Cloth_Banner sails and flag hang in their place (%d), hull, mast, yards and nest kept (Hero_1, Hero_7, Hero_13 present)"):format(boxSail, sails),
		boxSail == 0 and sails == 4 and R.Landmark:FindFirstChild("Hero_1") ~= nil and R.Landmark:FindFirstChild("Hero_7") ~= nil and R.Landmark:FindFirstChild("Hero_13") ~= nil)
	local oldCrown, newPole, brackets, lanterns, skull, ropes, sailB = 0, 0, 0, 0, 0, 0, 0
	for _, d in ipairs(R.Gate:GetChildren()) do
		if d.Name:find("^Crown%d_") then oldCrown += 1 end
		if d.Name:find("^CrownPole") then newPole += 1 end
		if d.Name:find("^LanternBracket") then brackets += 1 end
		if d.Name == "Lantern1" or d.Name == "Lantern2" then lanterns += 1 end
		if d.Name == "SkullPanel" then skull += 1 end
		if d.Name:find("^GateRope") then ropes += 1 end
		if d.Name:find("^SailBanner") then sailB += 1 end
	end
	check(("gate into zone 3: the M5 crown boxes gone (%d left), 2 crown poles (%d), 2 brackets (%d), 2 lantern balls (%d), the skull panel (%d), 2 gate ropes (%d), 2 torn sail banners (%d); towers, lintel and teeth kept"):format(oldCrown, newPole, brackets, lanterns, skull, ropes, sailB),
		oldCrown == 0 and newPole == 2 and brackets == 2 and lanterns == 2 and skull == 1 and ropes == 2 and sailB == 2 and R.Gate:FindFirstChild("TowerLeft_0") ~= nil and R.Gate:FindFirstChild("Lintel_0") ~= nil and R.Gate:FindFirstChild("Tooth_1") ~= nil)
	-- the skull: 0.3 proud of the lintel's approach face, Y 12..22 centred on the lane; nothing of the gate below Y 12 in the opening
	local sk = R.Gate:FindFirstChild("SkullPanel")
	local lintelFace = g - 2
	local skOk = false
	if sk then
		local lo, hi = aabb(sk)
		skOk = math.abs(lo.Y - 12) < 0.05 and math.abs(hi.Y - 22) < 0.05 and math.abs((lo.X + hi.X) / 2 - CX) < 0.05 and hi.Z <= lintelFace - 0.29 and sk.CanCollide == false
	end
	local underY = {}
	for _, d in ipairs(R.Gate:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 and (d:GetAttribute("HFB_Kit") == true or d.Name:find("^Lantern")) then
			local lo, hi = aabb(d)
			if lo.Y < 11.95 and hi.X > CX - 18 and lo.X < CX + 18 then table.insert(underY, d.Name) end
		end
	end
	check(("skull panel Y 12..22 centred on the lane, 0.3 proud of the lintel face, no collision (%s); nothing added to the gate below Y 12 in the opening (%d)"):format(tostring(skOk), #underY), skOk and #underY == 0)
end

-- ---- kit pieces: the build's own record against the place, then recipe minimums ----
local byPiece = {}
for _, d in ipairs(R:GetDescendants()) do
	if d:IsA("MeshPart") and isKit(d) then local k = d:GetAttribute("KitPiece"); byPiece[k] = (byPiece[k] or 0) + 1 end
end
do
	local okRec, rec = pcall(function() return HttpService:JSONDecode(R:GetAttribute("M6KitJson") or "{}") end)
	local diff = {}
	for k, v in pairs(okRec and rec or {}) do if byPiece[k] ~= v then table.insert(diff, ("%s %s/%s"):format(k, tostring(byPiece[k]), tostring(v))) end end
	local ok = #diff == 0 and (byPiece.Frond_Fan or 0) >= 10 and (byPiece.Trunk_Curve or 0) >= 10 and byPiece.Boat == 1 and byPiece.Skull_Panel == 1 and byPiece.Critter_Crab == 2 and (byPiece.Tyre or 0) >= 2
		and (stepHills(R)) >= 8 and (byPiece.Cloth_Banner or 0) >= 14 and byPiece.Bunting_Run == 14 and (byPiece.Flower_Heads or 0) >= 10 and (byPiece.Tuft or 0) >= 15
		and (byPiece.Rock_B or 0) >= 3 and (byPiece.Rock_A or 0) >= 3 and byPiece.Critter_Bird == 4 and byPiece.Critter_Butterfly == nil and byPiece.Cone_Tier == nil and byPiece.Vine_Hang == nil and byPiece.Rope_Swag == 3
	local parts = {}
	for k, v in pairs(byPiece) do table.insert(parts, k .. " " .. v) end
	table.insert(parts, ("stepped hills + mounds + dunes as Parts (M6-HP-1) %d"):format((stepHills(R))))
	table.sort(parts)
	check(("kit pieces per recipe, equal to the build's record (%s): %s"):format(#diff == 0 and "no drift" or table.concat(diff, ","), table.concat(parts, ", ")), ok)
	-- no cube tree or bush left: no box named like a canopy in the dressing, and no M5 recipe boxes (HFB_Sway tag is the M5 sway)
	local oldSway = 0
	for _, d in ipairs(R:GetDescendants()) do if CollectionService:HasTag(d, "HFB_Sway") then oldSway += 1 end end
	check(("no M5 HFB_Sway cloth left in zone 3 (%d); the M6 tags are HFB_Amb*"):format(oldSway), oldSway == 0)
end

-- ---- the tag contract (m6-amb1-ambient.md) ----
do
	local PATHS = { circle = true, flutter = true, hop = true, line = true, jump = true }
	local c = { sway = 0, swayBad = 0, path = 0, pathBad = 0, flow = 0, flowBad = 0, emit = 0, emitBad = 0, rate = 0, light = 0, lightBad = 0, spin = 0, spinBad = 0, flicker = 0, logical = 0, anchoredBad = 0 }
	local byPath = {}
	for _, d in ipairs(R:GetDescendants()) do
		for _, t in ipairs(d:GetTags()) do
			if t == "HFB_AmbSway" then
				c.sway += 1
				local ax, hg, deg = d:GetAttribute("Axis"), d:GetAttribute("Hinge"), d:GetAttribute("Deg")
				if not (typeof(hg) == "Vector3" and typeof(ax) == "Vector3" and math.abs(ax.Magnitude - 1) < 1e-3 and type(deg) == "number" and deg > 0 and deg <= 8) then c.swayBad += 1 end
				if not d.Name:find("_B$") then c.logical += 1 end
			elseif t == "HFB_AmbPath" then
				c.path += 1; c.logical += 1
				local pt = d:GetAttribute("Path")
				byPath[pt] = (byPath[pt] or 0) + 1
				if not (PATHS[pt] and typeof(d:GetAttribute("Home")) == "Vector3" and ((pt ~= "circle" and pt ~= "flutter") or type(d:GetAttribute("Radius")) == "number")) then c.pathBad += 1 end
				local parts = d:IsA("BasePart") and { d } or d:GetDescendants()
				for _, p in ipairs(parts) do if p:IsA("BasePart") and (p.CanCollide or not p.Anchored) then c.anchoredBad += 1 end end
			elseif t == "HFB_AmbFlow" then
				c.flow += 1; c.logical += 1
				if not (type(d:GetAttribute("SpeedU")) == "number" and type(d:GetAttribute("SpeedV")) == "number") then c.flowBad += 1 end
			elseif t == "HFB_AmbEmit" then
				c.emit += 1
				local pe = d:FindFirstChildOfClass("ParticleEmitter")
				if not (pe and type(d:GetAttribute("Range")) == "number") then c.emitBad += 1 else c.rate += pe.Rate end
			elseif t == "HFB_AmbLight" then
				c.light += 1
				local pl = d:FindFirstChildOfClass("PointLight")
				if not (pl and pl.Enabled == false and pl.Shadows == false and pl.Range <= 14 and pl.Brightness <= 0.8 + 1e-6) then c.lightBad += 1 end
			elseif t == "HFB_AmbFlicker" then
				c.flicker += 1; c.logical += 1
			elseif t == "HFB_AmbSpin" then
				c.spin += 1; c.logical += 1
				local pv, ax, dps = d:GetAttribute("Pivot"), d:GetAttribute("Axis"), d:GetAttribute("DegPerSec")
				if not (typeof(pv) == "Vector3" and typeof(ax) == "Vector3" and math.abs(ax.Magnitude - 1) < 1e-3 and type(dps) == "number" and dps > 0 and dps <= 180) then c.spinBad += 1 end
				for _, p in ipairs(d:IsA("BasePart") and { d } or d:GetDescendants()) do if p:IsA("BasePart") and (p.CanCollide or not p.Anchored) then c.anchoredBad += 1 end end
			end
		end
	end
	check(("zone 3 tags: Sway %d (Hinge, unit Axis, Deg <= 8; bad %d), Path %d = 6 (%s; bad %d), Flow %d = 1 (bad %d), Emit %d = 1 with an emitter, Rate %d <= 16 (bad %d), Light %d = 4 built off (bad %d), Spin %d = 0 (bad %d), Flicker %d = 1; no Path or Spin piece collides or floats (%d)"):format(
		c.sway, c.swayBad, c.path, (function() local t = {} for k, v in pairs(byPath) do table.insert(t, k .. " " .. v) end table.sort(t) return table.concat(t, ", ") end)(), c.pathBad, c.flow, c.flowBad, c.emit, c.rate, c.emitBad, c.light, c.lightBad, c.spin, c.spinBad, c.flicker, c.anchoredBad),
		c.sway >= 20 and c.swayBad == 0 and c.path == 6 and c.pathBad == 0 and c.flow == 1 and c.flowBad == 0 and c.emit == 1 and c.emitBad == 0 and c.rate <= 16 and c.light == 4 and c.lightBad == 0 and c.spin == 0 and c.spinBad == 0 and c.flicker == 1 and c.anchoredBad == 0)
	check(("tagged moving pieces (logical, a two-colour bunting counts once) %d <= 45 (spec 4.2)"):format(c.logical), c.logical <= 45)
end

-- ---- collision, shadow, DoubleSided ----
do
	local collide, query, shadow, shadowOk, nKit, ds, dsBad, flatC = 0, 0, 0, true, 0, 0, 0, 0
	local DS = { Frond_Fan = true, Tuft = true, Bunting_Run = true, Cloth_Banner = true, Critter_Butterfly = true }
	for _, d in ipairs(R:GetDescendants()) do
		if d:IsA("MeshPart") and isKit(d) then
			nKit += 1
			local pc = d:GetAttribute("KitPiece")
			if d.CanCollide and not (pc == "Rock_B" or pc == "Boat") then collide += 1 end
			if (d.CanQuery or d.CanTouch) and not (pc == "Rock_B" or pc == "Boat") then query += 1 end
			if not d.Anchored then collide += 1 end
			if d.CastShadow then shadow += 1; shadowOk = false end
			if DS[pc] then
				local ok, v = pcall(function() return d.DoubleSided end)
				ds += 1
				if not (ok and v == true) then dsBad += 1 end
			end
		end
	end
	check(("%d kit meshes: none collides or answers a ray except Rock_B (collide %d, query/touch %d), all anchored; CastShadow on none (%d: %s); DoubleSided on all %d thin pieces (%d without)"):format(nKit, collide, query, shadow, tostring(shadowOk), ds, dsBad),
		collide == 0 and query == 0 and shadow == 0 and shadowOk and dsBad == 0)
	for _, fname in ipairs({ "Swags", "Vines", "Tops", "Throat", "Ground", "Life" }) do
		for _, p in ipairs(Dress[fname]:GetDescendants()) do if p:IsA("BasePart") and (p.CanCollide or p.CanQuery or p.CanTouch) then flatC += 1 end end
	end
	for _, p in ipairs(R.Mountains:GetDescendants()) do if p:IsA("BasePart") and p.Name:find("Hill") and not p.Name:find("Trunk") and (p.CanCollide or p.CanQuery) then flatC += 1 end end
	check(("swags, banners, tops, throat tops, ground cover, life and the mountains do not collide, answer a ray or touch (%d)"):format(flatC), flatC == 0)
end

-- ---- the roam area: ground cover only, overhang limits, nothing nearer the lane than abs(v) 21; the throat; the clear strips ----
do
	local box = R.RoamArea
	local rx0, rx1 = box.Position.X - box.Size.X / 2, box.Position.X + box.Size.X / 2
	local rz0, rz1 = box.Position.Z - box.Size.Z / 2, box.Position.Z + box.Size.Z / 2
	local nRoam, bad = 0, {}
	for _, p in ipairs(dressed) do
		if p.Transparency < 1 and not CollectionService:HasTag(p, "HFB_AmbPath") and not (p.Parent and CollectionService:HasTag(p.Parent, "HFB_AmbPath")) then -- (the flying critters are air, not props)
			local lo, hi = aabb(p)
			if lo.X < rx1 - 0.01 and hi.X > rx0 + 0.01 and lo.Z < rz1 - 0.01 and hi.Z > rz0 + 0.01 and hi.Y > 0.3 then
				nRoam += 1
				if p.CanCollide then table.insert(bad, p.Name .. " collides in the roam area") end
				local nearV = (lo.X < CX and hi.X > CX) and 0 or math.min(math.abs(lo.X - CX), math.abs(hi.X - CX))
				if nearV < 21 - 0.01 and hi.Y < 30 then table.insert(bad, p.Name .. " nearer than abs(v) 21") end
				if hi.Y > 1.7 then -- not ground cover: it is foliage hanging over the edge, or a bad piece
					local intr = (p.Position.X < CX) and (hi.X - rx0) or (rx1 - lo.X)
					local lim = (lo.Y < 14) and 2.05 or 8.05
					if intr > lim then table.insert(bad, ("%s overhangs %.1f (limit %.0f, base Y %.1f)"):format(p.Name, intr, lim, lo.Y)) end
				end
			end
		end
	end
	check(("roam area: %d dressed parts reach into it (ground cover <= 1.7 tall, or foliage within the overhang limits 2 below Y 14 / 8 above), none collides, none nearer than abs(v) 21 (%d bad)"):format(nRoam, #bad), #bad == 0, table.concat(bad, "; ", 1, math.min(#bad, 4)))
	local thr, strips = {}, {}
	for _, p in ipairs(dressed) do
		if p.Transparency < 1 then
			local lo, hi = aabb(p)
			-- the throat: Z g..g+30, X within the throat walls' reach
			if lo.Z < g + 30 and hi.Z > g and hi.X > CX - 25 and lo.X < CX + 25 then
				if lo.Y < 19.95 then table.insert(thr, p.Name .. " below Y 20") end
				local proud = (p.Position.X < CX) and (hi.X - (CX - 19)) or ((CX + 19) - lo.X)
				if proud > 3.6 + 0.01 and hi.X > CX - 25 and lo.X < CX + 25 and (hi.X < CX - 1 or lo.X > CX + 1) then table.insert(thr, ("%s %.1f proud of the throat wall"):format(p.Name, proud)) end
			end
			-- clear strips u 30..34 and 196..200 inside the room: nothing below Y 20
			if lo.Y < 19.95 and lo.X < CX + REG.ROOM_WIDTH / 2 and hi.X > CX - REG.ROOM_WIDTH / 2 and ((lo.Z < g + 34 and hi.Z > g + 30) or (lo.Z < g + 200 and hi.Z > g + 196)) then table.insert(strips, p.Name) end
		end
	end
	check(("hazard throat (u 0..30): nothing below Y 20, nothing more than 3.6 proud of a throat wall (%d bad); clear strips u 30..34 and 196..200: nothing below Y 20 (%d)"):format(#thr, #strips), #thr == 0 and #strips == 0, table.concat(thr, "; ", 1, math.min(#thr, 3)) .. " " .. table.concat(strips, ",", 1, math.min(#strips, 3)))
end

-- ---- Neon, lights, GUI ----
do
	local neon, lights, guis = 0, 0, 0
	for _, d in ipairs(R:GetDescendants()) do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon then neon += 1 end
		if d:IsA("Light") then lights += 1 end
		if d:IsA("LayerCollector") or d:IsA("GuiBase3d") then guis += 1 end
	end
	check(("Neon parts %d <= 40 (FK.NEON_CAP), lights %d = 4 (G3's lantern, the treasure's glint, 2 on the gate), GUI objects %d = 0 (no BillboardGui, SurfaceGui or text)"):format(neon, lights, guis), neon <= 40 and lights == 4 and guis == 0)
	-- lantern heads: a Neon part of a pale yellow renders white; the zone 3 lamp role is a saturated warm amber
	local lan = {}
	for _, d in ipairs(Dress:GetDescendants()) do if d:IsA("Part") and (d.Name:find("_Lantern$") or d.Name:find("_Glint$")) then table.insert(lan, d) end end
	for _, d in ipairs(R.Gate:GetChildren()) do if d:IsA("Part") and d.Name:find("^Lantern%d") then table.insert(lan, d) end end
	local function warm(p) return p ~= nil and p.Material == Enum.Material.Neon and p.Color.R > 0.9 and p.Color.G > 0.6 and p.Color.B < 0.45 end
	local nWarm = 0
	for _, p in ipairs(lan) do if warm(p) then nWarm += 1 end end
	check(("lantern heads are warm, not white: %d lantern balls (G3's, the glint, 2 on the gate), %d warm (Neon, R > .9, G > .6, B < .45), e.g. %s"):format(#lan, nWarm, lan[1] and lan[1].Color:ToHex() or "none"), #lan == 4 and nWarm == 4)
end

-- ---- KITFLAT: no two flat plates / discs overlap in area at one height ----
do
	local list = {}
	for _, p in ipairs(Dress:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 and ((p:IsA("Part") and p.Shape == Enum.PartType.Block and p.Size.Y <= 0.3 + 1e-3) or (p:IsA("Part") and p.Shape == Enum.PartType.Cylinder and p.Size.X <= 0.3)) then
			local lo, hi = aabb(p)
			table.insert(list, { n = p.Name, x0 = lo.X, x1 = hi.X, z0 = lo.Z, z1 = hi.Z, y0 = lo.Y, y1 = hi.Y })
		end
	end
	local badp = {}
	for i = 1, #list do
		for j = i + 1, #list do
			local a, b = list[i], list[j]
			if a.y0 < b.y1 - 1e-3 and b.y0 < a.y1 - 1e-3 and math.min(a.x1, b.x1) - math.max(a.x0, b.x0) > 0.01 and math.min(a.z1, b.z1) - math.max(a.z0, b.z0) > 0.01 then table.insert(badp, a.n .. "<->" .. b.n) end
		end
	end
	check(("KITFLAT %s: %d flat plates and discs (4 trail plates, the dock water and its foam = 6), none overlaps another at one height"):format(#badp == 0 and "PASS" or "FAIL", #list), #badp == 0 and #list == 6, table.concat(badp, ",", 1, math.min(#badp, 3)))
end

-- ---- triangles: the zone 3 dressing kit against the proposed budget (hub 108k of 110k; spec 14k a room x the hub's modelled/spec ratio) ----
do
	local kit, boxes, round = 0, 0, 0
	for _, d in ipairs(R:GetDescendants()) do
		if d:IsA("MeshPart") and isKit(d) then kit += FK.KIT_TRIS[d:GetAttribute("KitPiece")] or 0
		elseif d:IsA("Part") and d.Transparency < 1 then if d.Shape == Enum.PartType.Block then boxes += 12 else round += 96 end end
	end
	print(("WorldZ3: triangles kit %d + boxes %d + round %d = %d"):format(kit, boxes, round, kit + boxes + round))
	check(("BUDGET zone 3 dressing kit triangles %d <= 65,000 (proposed zone budget; the hub's is 110,000 for a yard about 4x the area; performance agent measures); zone total with boxes %d <= 80,000"):format(kit, kit + boxes + round), kit <= 65000 and kit + boxes + round <= 80000)
end

-- ---- stud audit and ZFIGHT ----
do
	local a = StudLook.audit(R, { smoothNames = { Sign = true, LavaCore = true }, skip = function(d)
		return d.Material == Enum.Material.Neon or isKit(d) or d:GetAttribute("HFB_Smooth") == true or (d:IsA("Part") and d.Shape ~= Enum.PartType.Block) end })
	check(("stud audit of the zone 3 Region (%d parts, %d studded, %d bad; Neon, kit meshes, smooth flat plates and round Parts by design)"):format(a.parts, a.studded, #a.bad), #a.bad == 0)
	local zf, nboxes, nskip = WK.zfight(0.1)
	for i, pr in ipairs(zf) do if i <= 20 then print(("WorldZ3: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
	check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
end
print(("WorldZ3: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
workspace:SetAttribute("HFB_WorldZ3Log", table.concat(LOG, "\n") .. ("\nWorldZ3: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
