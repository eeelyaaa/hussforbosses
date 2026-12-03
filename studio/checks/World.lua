if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- World check (M3 gate rows G5, G6 as amended, with G7's hazard models and G8's bags; W1-A, builder-closeA, 2026-11-28). Edit mode:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/World.lua")
-- G5: six regions whose bounds equal Config.Zones, six gates, no visible pad square, stud water, the Clouds sky, no Terrain water.
-- G6 (M5, builder-wf): the stand-in props are gone; the fill rows below count the shoulder recipes per zone, check the roam box and the throat, the two heroes.
-- Hazards (G7's models): one tagged model per id 1..6 in its zone's throat, found by the systems' own lookups; Models.hazards names exist.
-- Bags (G8): six models in ServerStorage.BagModels by the skin's names, the Look on every plot in step with BagTier, the Body proxy, the swap script;
--     the lookups of Systems/Bag (tag HFB_BagPad) and the plots (Atomic).
-- Budget: world parts vs 6,000 and the delta from the 5,757 measured at M3-14 (cap +150). Stud audit, ZFIGHT 0 over the whole Workspace.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local fails, passes = 0, 0
local LOG = {} -- also left in Workspace attribute HFB_WorldLog (the console buffer truncates a long run; read it, then clear it)
local function check(label, ok, detail)
	if ok then passes += 1 else fails += 1 end
	local l = ("%s World %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or "")
	print(l)
	table.insert(LOG, l)
end
local function loadLib(name)
	local m = Instance.new("ModuleScript"); m.Name = name
	m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/" .. name .. ".lua", true)
	return require(m)
end
local StudLook, WK = loadLib("StudLook"), loadLib("WallKit")
local brick = RS.Skins.brickbrawl
local Dr, Models = require(brick.Dressing), require(brick.Models)
local ZC = require(RS.Shared.Config.Zones)
local SH = require(RS.Shared.Hazards)
-- M5-Z-1: the world is the M5 layout; read Config.Zones.M5 directly so this check is right before and after M5_LAYOUT flips
local REG, FA = ZC.M5.REGION, ZC.M5.FALLBACK_AREA
local CX = ZC.LANE.origin.X
local function near(a, b, t) return math.abs(a - b) <= (t or 1e-3) end
local function gateZ(n) return FA.GATE_FIRST + FA.GATE_STEP * (n - 1) end
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end
local Zones, Hub, Plots = workspace:FindFirstChild("Zones"), workspace:FindFirstChild("Hub"), workspace:FindFirstChild("Plots")

-- ============================================================ G5
for n = 1, 6 do
	local R = Zones and Zones:FindFirstChild("Z" .. n) and Zones["Z" .. n]:FindFirstChild("Region")
	local g = gateZ(n)
	local box = R and R:FindFirstChild("RoamArea")
	local ok = R ~= nil and box ~= nil and R.ModelStreamingMode == Enum.ModelStreamingMode.Nonatomic and R:GetAttribute("ZoneId") == n -- W5-FIX-A (PERF-2): Nonatomic
	if ok then
		ok = near(box.Size.X, 2 * REG.ROAM_HALF_WIDTH) and near(box.Size.Z, REG.ROAM_ALONG_MAX - REG.ROAM_ALONG_MIN)
			and near(box.Position.Z - box.Size.Z / 2 - g, REG.ROAM_ALONG_MIN) and near(box.Position.Z + box.Size.Z / 2 - g, REG.ROAM_ALONG_MAX)
			and near(box.Position.Y - box.Size.Y / 2, 0) and near(box.Position.X, CX) and box:GetAttribute("Zone") == n and CollectionService:HasTag(box, ZC.ROAM_AREA_TAG)
		-- the room's walls: the first wall part facing the room on each side sits at the inner faces X CX -/+ ROOM_WIDTH / 2
		local W = R:FindFirstChild("Walls")
		local l = W and (W:FindFirstChild("Room_LA") or W:FindFirstChild("Room_L"))
		local r = W and (W:FindFirstChild("Room_RA") or W:FindFirstChild("Room_R"))
		local lb, rb = l and l:FindFirstChild("Body_1"), r and r:FindFirstChild("Body_1")
		ok = ok and lb ~= nil and rb ~= nil and near(lb.Position.X + lb.Size.X / 2, CX - REG.ROOM_WIDTH / 2) and near(rb.Position.X - rb.Size.X / 2, CX + REG.ROOM_WIDTH / 2)
	end
	check(("G5 zone %d region = Config (Nonatomic, roam box %g x %g at along %d..%d, room inner faces X %g / %g)"):format(n, 2 * REG.ROAM_HALF_WIDTH, REG.ROAM_ALONG_MAX - REG.ROAM_ALONG_MIN, REG.ROAM_ALONG_MIN, REG.ROAM_ALONG_MAX, CX - REG.ROOM_WIDTH / 2, CX + REG.ROOM_WIDTH / 2), ok)
end
do
	local gates, signs = 0, 0
	local function hasSign(gt) return gt:FindFirstChild("Sign") ~= nil or gt:FindFirstChild("SignGui", true) ~= nil end
	if Hub and Hub:FindFirstChild("Gate") then gates += 1; if hasSign(Hub.Gate) then signs += 1 end end
	for n = 2, 6 do
		local gt = Zones and Zones["Z" .. n] and Zones["Z" .. n].Region:FindFirstChild("Gate")
		if gt then gates += 1; if hasSign(gt) then signs += 1 end end
	end
	check("G5 (M5) six gates (the hub's arch + zones 2..6), NO sign board or SignGui on any", gates == 6 and signs == 0, ("%d gates, %d signs"):format(gates, signs))
	local bad = {}
	for _, root in ipairs({ Zones, Hub }) do
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("BasePart") and (d.Name:find("^Arrow%d") or (d.Name:find("^Chevron") and not d:FindFirstAncestorWhichIsA("Model").Name:find("^Track_"))) then table.insert(bad, d:GetFullName()) end
		end
	end
	check("G2 (M5) no runway arrow or floor chevron in the hub or the zones (centre dashes stay; hazard path plates in Track_<n> are not arrows)", #bad == 0 and (Hub == nil or Hub:FindFirstChild("Arrows") == nil), table.concat(bad, ",", 1, math.min(#bad, 3)))
	local gz = {}
	for n = 1, 6 do
		local ln = Zones["Z" .. n].Region.Lane:FindFirstChild("Lane")
		table.insert(gz, ln and ("%d..%d"):format(ln.Position.Z - ln.Size.Z / 2, ln.Position.Z + ln.Size.Z / 2) or "?")
	end
	local last = Zones.Z6.Region.Walls:FindFirstChild("End") and Zones.Z6.Region.Walls.End:FindFirstChild("Body_1")
	-- REL75 regression (2026-12-03): the place is saved in its Live look with ZONE7 shown (Workspace.FlagWorld.ZONE7). Then zone 6's intact
	-- end wall is held out of Workspace (FlagWorld EndWallHide) and the lane ends at zone 7's EndWall7, inner face Zones.Z7.LANE_END_Z - 2
	-- (1634); WorldZ7 checks that wall in full. With ZONE7 not shown, the old row: zone 6's wall at Zones.M5.LANE_END_Z - 2 (1434).
	local fwRoot = workspace:FindFirstChild("FlagWorld")
	local fw7 = fwRoot and fwRoot:FindFirstChild("ZONE7")
	local endZ = ZC.M5.LANE_END_Z
	local z6Gone = true
	if fw7 then
		endZ = ZC.Z7.LANE_END_Z
		local z6End = Zones.Z6.Region.Walls:FindFirstChild("End")
		z6Gone = z6End == nil or #z6End:GetDescendants() == 0
		local ew = fw7:FindFirstChild("EndWall7")
		last = ew and ew:FindFirstChild("Wall") and ew.Wall:FindFirstChild("Body_1")
	end
	check(("M5 gates at Config.Zones.M5 (%s); lane end wall inner face at Z %g = %s - 2%s"):format(table.concat((function() local t = {} for n = 1, 6 do t[n] = gateZ(n) end return t end)(), ", "), endZ - 2, fw7 and "Z7.LANE_END_Z (ZONE7 shown: EndWall7)" or "M5.LANE_END_Z", fw7 and ", zone 6's intact end wall held out of Workspace" or ""),
		last ~= nil and z6Gone and near(last.Position.Z - last.Size.Z / 2, endZ - 2, 0.01), table.concat(gz, " | ") .. (fw7 and (" | z6 end gone " .. tostring(z6Gone)) or ""))
end
do
	local vis = {}
	for n = 1, 6 do
		local pads = Zones["Z" .. n]:FindFirstChild("Pads")
		if pads then for _, d in ipairs(pads:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency < 1 then
				local a, inBoss = d.Parent, false
				while a and a ~= workspace do if a:GetAttribute("CreatureId") ~= nil or CollectionService:HasTag(a, "HFB_Boss") then inBoss = true break end a = a.Parent end
				if not inBoss then table.insert(vis, d:GetFullName()) end
			end
		end end
	end
	check("G5 no visible pad square or anchor (every pad part outside the boss models is transparent)", #vis == 0, table.concat(vis, ",", 1, math.min(#vis, 3)))
end
do
	local W = Dr.water
	local m = Zones.Z3:FindFirstChild("Water_Z3")
	local wp = m and m:FindFirstChild("Water")
	local n = 0
	if m then n = partsOf(m) end
	check(("G5 stud water: Water_Z3 plane colour = skin water %s, Transparency %.2f, flat (%.1f thick), no deep plane, %d water parts (cap 10)"):format(W.color:ToHex(), W.transparency, wp and wp.Size.Y or -1, n),
		wp ~= nil and wp.Color == W.color and near(wp.Transparency, W.transparency) and wp.Size.Y <= 0.5 and m:FindFirstChild("Deep") == nil and n >= 1 and n <= 10 and not wp.CanCollide)
	local T = workspace.Terrain
	local ext = T.MaxExtents
	local size = ext.Max - ext.Min
	local water = 0
	pcall(function()
		if size.X * size.Y * size.Z > 0 and size.X * size.Y * size.Z < 4000000 then
			local mats = T:ReadVoxels(Region3.new(Vector3.new(ext.Min.X, ext.Min.Y, ext.Min.Z) * 4, Vector3.new(ext.Max.X, ext.Max.Y, ext.Max.Z) * 4), 4)
			for x = 1, mats.Size.X do for y = 1, mats.Size.Y do for z = 1, mats.Size.Z do if mats[x][y][z] == Enum.Material.Water then water += 1 end end end end
		end
	end)
	check(("G5 no Terrain water (extent %d x %d x %d cells, %d water voxels)"):format(size.X, size.Y, size.Z, water), water == 0)
	local c = T:FindFirstChildOfClass("Clouds")
	check("G5 Clouds sky: Clouds under Terrain, Cover / Density / Color from the skin, enabled", c ~= nil and c.Enabled and near(c.Cover, Dr.sky.cover) and near(c.Density, Dr.sky.density) and c.Color == Dr.sky.color)
	local s = Lighting:FindFirstChildOfClass("Sky")
	check("G5 Sky: no moon, no stars, sun shown", s ~= nil and s.MoonAngularSize == Dr.sky.moon and s.StarCount == Dr.sky.stars and s.CelestialBodiesShown)
end

-- ============================================================ M5 world fill rows (m5-world-fill.md: 2.2-2.9, 3, 4, 8; builder-wf 2026-11-29)
-- per zone: counts per recipe (shoulder props by name prefix), nothing with height in the roam area or the hazard throat, the two heroes at least 16
-- over the wall line, no collision on floor plates / toppers / hangers / niches / bands, no lights, no GUI on a fill part, Neon <= 40, Region <= 1,000.
local function topOf(p) return p.Position.Y + p.Size.Y / 2 end
for n = 1, 6 do
	local R = Zones["Z" .. n].Region
	local g = gateZ(n)
	local box = R.RoamArea
	local lm, hb = R.Landmark, R:FindFirstChild("HeroB")
	local byId, nProps = {}, 0
	for _, p in ipairs(R.Props:GetChildren()) do
		local id = p.Name:match("^(%a%d)_")
		if id then byId[id] = (byId[id] or 0) + 1; nProps += 1 end
	end
	local ids = {}
	for id, c in pairs(byId) do table.insert(ids, id .. "=" .. c) end
	table.sort(ids)
	local want = (n == 1) and "windmill" or nil
	local kindOk = lm:GetAttribute("Kind") == Dr.zones.landmark[n]
	local tops = { lm = -1e9, hb = -1e9 }
	for _, p in ipairs(lm:GetChildren()) do if p:IsA("BasePart") then tops.lm = math.max(tops.lm, topOf(p)) end end
	if hb then for _, p in ipairs(hb:GetChildren()) do if p:IsA("BasePart") then tops.hb = math.max(tops.hb, topOf(p)) end end end
	check(("fill zone %d: %d shoulder prop parts (%s); hero A %s %g and hero B %s %g, both >= 48 (16 over the 32 wall)"):format(n, nProps, table.concat(ids, " "), tostring(lm:GetAttribute("Kind")), tops.lm, hb and tostring(hb:GetAttribute("Kind")) or "?", tops.hb),
		kindOk and tops.lm >= 48 and tops.hb >= 48 and (nProps >= 60 or R:GetAttribute("M6Dressed") == true)) -- M6-B-Z1: a redecorated zone has no M5 shoulder slots (Region.Dress, checks/WorldZ1.lua)
	-- nothing with height in the roam box or the hazard throat, from any fill folder (and the stand-in props are gone)
	local inRoam, inThroat, collide, lights, guis, neon, sway, swayBad = 0, 0, 0, 0, 0, 0, 0, 0
	for _, fname in ipairs({ "Props", "Toppers", "Hangers", "Niches", "Bands", "FloorFill", "Landmark", "HeroB" }) do
		local fo = R:FindFirstChild(fname)
		for _, p in ipairs(fo and fo:GetDescendants() or {}) do
			if p:IsA("BasePart") then
				if topOf(p) > 0.5 then
					local dx = math.abs(p.Position.X - box.Position.X) - (p.Size.X + box.Size.X) / 2
					local dz = math.abs(p.Position.Z - box.Position.Z) - (p.Size.Z + box.Size.Z) / 2
					if dx < -0.01 and dz < -0.01 then inRoam += 1 end
					if fname ~= "Bands" and math.abs(p.Position.X - CX) - p.Size.X / 2 < 19 and p.Position.Z + p.Size.Z / 2 > g and p.Position.Z - p.Size.Z / 2 < g + REG.THROAT_LEN then inThroat += 1 end
				end
				if p.Material == Enum.Material.Neon then neon += 1 end
				if CollectionService:HasTag(p, "HFB_Sway") then sway += 1; if typeof(p:GetAttribute("Hinge")) ~= "Vector3" or typeof(p:GetAttribute("Axis")) ~= "Vector3" then swayBad += 1 end end
				if (fname == "Toppers" or fname == "Hangers" or fname == "Niches" or fname == "Bands" or fname == "FloorFill") and (p.CanCollide or p.CanQuery or p.CanTouch) then collide += 1 end
			elseif p:IsA("Light") then lights += 1
			elseif p:IsA("GuiBase3d") or p:IsA("LayerCollector") then guis += 1 end
		end
	end
	local parts = partsOf(R)
	check(("fill zone %d: none in the roam box (%d), none in the hazard throat (%d), plates / toppers / hangers / niches / bands do not collide (%d), no lights (%d), no GUI (%d), sway parts %d with Hinge + Axis (%d bad), Neon %d <= 40 (spec 2.1; BuildZones trims, M5-G3-a), Region %d <= 1000"):format(n, inRoam, inThroat, collide, lights, guis, sway, swayBad, neon, parts),
		inRoam == 0 and inThroat == 0 and collide == 0 and lights == 0 and guis == 0 and swayBad == 0 and neon <= 40 and parts <= 1000)
	local shadowCast = 0
	for _, p in ipairs(R:GetDescendants()) do if p:IsA("BasePart") and p.CastShadow and p.Transparency < 1 then shadowCast += 1 end end
	print(("INFO World fill zone %d: %d of %d Region parts cast a shadow"):format(n, shadowCast, parts))
end
do
	local sky = workspace:FindFirstChild("Skyline")
	local c = 0
	if sky then c = partsOf(sky) end
	check(("fill: Skyline model Persistent, %d parts (<= 300)"):format(c), sky ~= nil and sky:IsA("Model") and sky.ModelStreamingMode == Enum.ModelStreamingMode.Persistent and c > 0 and c <= 300)
end

-- ============================================================ hazards
do
	local byId = {}
	for _, m in ipairs(CollectionService:GetTagged("HFB_Hazard")) do local id = m:GetAttribute("HazardId"); byId[id] = (byId[id] or 0) + 1 end
	local ok, bad = true, {}
	for id = 1, 6 do
		local g = gateZ(id)
		local found
		for _, m in ipairs(CollectionService:GetTagged("HFB_Hazard")) do if m:GetAttribute("HazardId") == id then found = m end end
		local tr = found and SH.trackOf(found)
		local nameOk = found and found.Name == Models.hazards[id]
		local zc = tr and tr.home.Position.Z
		local tm = found and found.Parent:FindFirstChild("Track_" .. id)
		if not (byId[id] == 1 and nameOk and zc and zc >= g and zc <= g + REG.THROAT_LEN and near(tr.home.Position.X, CX) and tm and found.ModelStreamingMode == Enum.ModelStreamingMode.Atomic) then ok = false; table.insert(bad, id) end
	end
	check("hazards: one tagged HFB_Hazard model per id 1..6, named as Models.hazards, home in its zone's throat on X 206, a Track_<n> beside it, Atomic (SetStreamingModes)", ok, table.concat(bad, ","))
	local trackAtomic = true
	for id = 1, 6 do local tm = Zones["Z" .. id]:FindFirstChild("Track_" .. id); if tm and tm.ModelStreamingMode ~= Enum.ModelStreamingMode.Atomic then trackAtomic = false end end
	check("hazard Track models Atomic too", trackAtomic)
	local m1
	for _, m in ipairs(CollectionService:GetTagged("HFB_Hazard")) do if m:GetAttribute("HazardId") == 1 then m1 = m end end
	check("Rolling Log: 21 parts, none colliding / queried / touched", partsOf(m1) == 21 and (function() for _, p in ipairs(m1:GetChildren()) do if p.CanCollide or p.CanQuery or p.CanTouch then return false end end return true end)(), partsOf(m1))
	local ids = { 2, 3, 4, 6 }
	local ok2 = true
	for _, id in ipairs(ids) do
		local m
		for _, h in ipairs(CollectionService:GetTagged("HFB_Hazard")) do if h:GetAttribute("HazardId") == id then m = h end end
		local v = SH.volumes(id, SH.trackOf(m), if id == 2 then 0.5 else 0)[1]
		local want = if v.shape == "ball" then Vector3.one * 2 * v.r else Vector3.new(2 * v.ha, 2 * v.hy, 2 * v.hl)
		local body = m:FindFirstChild("Body")
		if not (body and (body.Size - want).Magnitude <= 0.1) then ok2 = false end
	end
	local lava = 0
	for _, h in ipairs(CollectionService:GetTagged("HFB_Hazard")) do if h:GetAttribute("HazardId") == 5 then for k = 1, 6 do if h:FindFirstChild("Tile_" .. k) then lava += 1 end end end end
	check("hazards 2, 3, 4, 6: Body = the server volume within 0.1; hazard 5 has Tile_1..6", ok2 and lava == 6)
end

-- ============================================================ bags
do
	local BM = SSS:FindFirstChild("BagModels")
	local names = true
	for t = 1, 6 do if not (BM and BM:FindFirstChild(Models.bags[t]) and BM[Models.bags[t]]:GetAttribute("Tier") == t and partsOf(BM[Models.bags[t]]) <= 16) then names = false end end
	check("bags: six models in ServerStorage.BagModels by Models.bags, Tier 1..6, each <= 16 parts", names)
	local inStep, proxy, nPads = 0, 0, 0
	for _, plot in ipairs(Plots:GetChildren()) do
		if plot:IsA("Model") then
			local bag = plot:FindFirstChild("Bag")
			local look = bag and bag:FindFirstChild("Look")
			local tier = math.clamp(plot:GetAttribute("BagTier") or (bag and bag:GetAttribute("BagTier")) or 1, 1, 6)
			if look and look:GetAttribute("Tier") == tier and look.Name == "Look" then inStep += 1 end
			if bag and bag:FindFirstChild("Body") and bag.Body.Transparency == 1 then proxy += 1 end
			if plot:FindFirstChild("BagPad") and CollectionService:HasTag(plot.BagPad, "HFB_BagPad") then nPads += 1 end
		end
	end
	check(("bags: Look in step with BagTier on %d of 8 plots, Body proxy kept %d, bag pads found by tag %d"):format(inStep, proxy, nPads), inStep == 8 and proxy == 8 and nPads == 8)
	local sss = game:GetService("ServerScriptService")
	local sw = sss:FindFirstChild("Systems") and sss.Systems:FindFirstChild("BagSwap")
	check("bags: Systems/BagSwap module present (clones the tier model on BagTier change) and no place-only Workspace.BagSwap", sw ~= nil and sw:IsA("ModuleScript") and workspace:FindFirstChild("BagSwap") == nil)
	local atomic = true
	for _, p in ipairs(Plots:GetChildren()) do if p:IsA("Model") and p.ModelStreamingMode ~= Enum.ModelStreamingMode.Atomic then atomic = false end end
	check("plots Atomic (SetStreamingModes)", atomic)
end

-- ============================================================ budget, stud audit, z-fighting
do
	local total = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Terrain" then
			-- the world: zones, hub, plots (what BuildZones counts), not characters, bosses or temporary folders
			local a, mine = d, false
			while a and a ~= workspace do if a == Zones or a == Hub or a == Plots then mine = true break end a = a.Parent end
			if mine then total += 1 end
		end
	end
	local zones, hub, plots = partsOf(Zones), Hub and partsOf(Hub) or 0, partsOf(Plots)
	-- BASE: measured in the place before W1-A built anything (Zones = every part under Workspace.Zones incl. pads and the old hazards: 2,439; BuildZones' 5,757
	-- counts only the zone Regions: 2,323 + hub 2,186 + plots 1,248)
	local base = 2439 + 2186 + 1248
	local regions = 0
	for n = 1, 6 do regions += partsOf(Zones["Z" .. n].Region) end
	-- M5-Z-1: the zones are 2.3x the floor; the budget is per zone (<= 1,000 each at this stage, the rest left for the wave-3 fill) and the world total is reported
	local perZone, worst = {}, 0
	for n = 1, 6 do perZone[n] = partsOf(Zones["Z" .. n].Region); worst = math.max(worst, perZone[n]) end
	check(("part budget: Regions %s (worst %d <= 1000, headroom %d); regions %d + hub %d + plots %d = %d; every part under Zones + hub + plots %d"):format(table.concat(perZone, " / "), worst, 1000 - worst, regions, hub, plots, regions + hub + plots, zones + hub + plots),
		worst <= 1000)
	local nBad = 0
	for _, root in ipairs({ Zones, Plots }) do
		local function inBoss(d) local x = d.Parent while x and x ~= workspace do if x.Name:match("^Boss_") then return true end x = x.Parent end return false end -- the voxel bosses are atlas meshes, no stud material by design
		local a = StudLook.audit(root, { smoothNames = { Sign = true, LavaCore = true, BagSign = true, NameBoard = true }, skip = function(d) return inBoss(d) or d:GetAttribute("HFB_Kit") == true or d:GetAttribute("HFB_Smooth") == true end }) -- M6: kit meshes and smooth flat plates are by design (WorldHub skips them too)
		for _, d in ipairs(a.bad) do
			if d.Material ~= Enum.Material.Neon and d.Name ~= "Sign" and d.Name:sub(1, 6) ~= "Shadow" and not (d:IsA("Part") and d.Shape == Enum.PartType.Cylinder) then nBad += 1; if nBad <= 5 then print("World: stud audit bad " .. d:GetFullName()) end end
		end
	end
	check("stud audit over Zones and Plots: 0 parts break the recipe (Neon, signs and the meteor's flat shadow are by design)", nBad == 0, nBad)
	local zf, nboxes, nskip = WK.zfight(0.1)
	for i, pr in ipairs(zf) do if i <= 20 then print(("World: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
	check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
	check("no Baseplate", workspace:FindFirstChild("Baseplate") == nil)
end
print(("World: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
workspace:SetAttribute("HFB_WorldLog", table.concat(LOG, "\n") .. ("\nWorld: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
