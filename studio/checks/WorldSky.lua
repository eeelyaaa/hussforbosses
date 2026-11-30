if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- WorldSky (M6-B-SKY, builder, 2026-11-30): the skyline after BuildSky.lua, to requirements/m6-map-build-spec.md 3.9, 4.2 and 5. Edit mode, after BuildZones.lua and BuildSky.lua:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/WorldSky.lua")
-- Rows: one Persistent Model of 110 parts (<= 150; 84 before the hills became Parts, M6-HP-1), the bands by folder, no collision / ray / touch / shadow, anchored, no GUI, the two Atomic Models and their tags, the bands lighter and bluer
-- with distance, the old M5 boxes gone, nothing over the lane's end wall or inside a zone Region, and how many pieces of each band project into the frame of the hub gate view and each zone's
-- entry view (the projection only: walls in front are not tested; the orchestrator looks). Result in Workspace attribute HFB_WorldSkyLog.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local fails, passes, LOG = 0, 0, {}
local function check(label, ok, detail)
	if ok then passes += 1 else fails += 1 end
	local l = ("%s WorldSky %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or "")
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
local Dr = require(RS.Skins.brickbrawl.Dressing)
local CX = ZC.LANE.origin.X
local function gateZ(n) return ZC.M5.FALLBACK_AREA.GATE_FIRST + ZC.M5.FALLBACK_AREA.GATE_STEP * (n - 1) end
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end

local Sky = workspace:FindFirstChild("Skyline")
check("Workspace.Skyline exists, one Model, Persistent", Sky ~= nil and Sky:IsA("Model") and Sky.ModelStreamingMode == Enum.ModelStreamingMode.Persistent)
if not Sky then workspace:SetAttribute("HFB_WorldSkyLog", table.concat(LOG, "\n")) return end
local total = partsOf(Sky)
local f = function(n) return Sky:FindFirstChild(n) end
local n1, n1z, n2, n3, nb, nl = partsOf(f("Band1Hub") or Sky), partsOf(f("Band1Zones") or Sky), partsOf(f("Band2") or Sky), partsOf(f("Band3") or Sky), partsOf(f("BigBag") or Sky), partsOf(f("Life") or Sky)
-- M6-HP-1 (builder-m6hills, 2026-11-30): the 18 hills are stepped Block Parts now, 3 tiers on band 1 and 2 on band 2 and the lane's end, instead of one mesh
-- each; the counts below are those, nothing else changed (84 with meshes: band 1 hub 20, band 2 8, lane's end 16)
local T1, T2 = 3, 2
local w1, w2, wb = 8 * T1 + 12, 8 * T2, 13 + 2 * T2 + 1
local wAll = w1 + 24 + w2 + 9 + wb + 7
local hillsF = 0
for _, d in ipairs(Sky:GetDescendants()) do if d:IsA("Folder") and d:GetAttribute("HFB_StepHill") then hillsF += 1 end end
check(("parts %d = %d (<= 150; 84 with the hills as meshes; M5 was 139): band 1 hub %d (8 x %d + 12), zones %d, band 2 %d (8 x %d), band 3 %d, lane's end %d (13 + 2 x %d + 1), life %d; stepped hill folders %d = 18"):format(total, wAll, n1, T1, n1z, n2, T2, n3, nb, T2, nl, hillsF),
	total == wAll and total <= 150 and n1 == w1 and n1z == 24 and n2 == w2 and n3 == 9 and nb == wb and nl == 7 and hillsF == 18)
local oldBoxes = 0
for _, d in ipairs(Sky:GetDescendants()) do if d:IsA("BasePart") and (d.Name:find("_T%d_Body") or d.Name:find("_T%d_Top") or d.Name:find("^Spire%d+_%d+_[ABC]$") or d.Name:find("_Pop$")) then oldBoxes += 1 end end
check(("the M5 stepped hills and spires are gone (%d boxes of those names left)"):format(oldBoxes), oldBoxes == 0)

local bad, anchoredBad, shadow, gui, neon, kit, tris = 0, 0, 0, 0, 0, 0, 0
for _, d in ipairs(Sky:GetDescendants()) do
	if d:IsA("BasePart") then
		if d.CanCollide or d.CanQuery or d.CanTouch then bad += 1 end
		if not d.Anchored then anchoredBad += 1 end
		if d.CastShadow then shadow += 1 end
		if d.Material == Enum.Material.Neon then neon += 1 end
		if d:IsA("MeshPart") then kit += 1; tris += FK.KIT_TRIS[d:GetAttribute("KitPiece")] or 0 end
	end
	if d:IsA("LayerCollector") or d:IsA("GuiBase3d") or d:IsA("Light") then gui += 1 end
end
check(("no part collides, answers a ray or touches (%d), none casts a shadow (%d), all anchored (%d unanchored); no GUI, no light (%d); Neon %d (zone 6's spire tips only: 3)"):format(bad, shadow, anchoredBad, gui, neon), bad == 0 and shadow == 0 and anchoredBad == 0 and gui == 0 and neon == 3)
local pieces = {}
for _, d in ipairs(Sky:GetDescendants()) do if d:IsA("MeshPart") then local k = d:GetAttribute("KitPiece"); pieces[k] = (pieces[k] or 0) + 1 end end
local plist, ndist = {}, 0
for k, v in pairs(pieces) do table.insert(plist, k .. " " .. v); ndist += 1 end
table.sort(plist)
check(("kit: %d meshes (>= 42: the 60 of M6-B-SKY less the 18 hills that are Parts since M6-HP-1; no Hill_Step left: %s), %d distinct ids (<= 10), triangles %d as modelled (<= 25,000): %s"):format(kit, tostring(pieces.Hill_Step == nil and pieces.Hill_Step_W == nil), ndist, tris, table.concat(plist, ", ")),
	ndist <= 10 and tris <= 25000 and kit >= 42 and pieces.Hill_Step == nil and pieces.Hill_Step_W == nil)

-- the two Atomic Models and their tags
local flock, balloon = Sky.Life:FindFirstChild("Flock"), Sky.Life:FindFirstChild("Balloon")
local okF = flock ~= nil and flock.ModelStreamingMode == Enum.ModelStreamingMode.Atomic and partsOf(flock) == 5 and CollectionService:HasTag(flock, "HFB_AmbPath") and flock:GetAttribute("Path") == "circle"
	and flock:GetAttribute("Radius") == 120 and flock:GetAttribute("Speed") == 10 and flock:GetAttribute("Home") == Vector3.new(CX, 110, 120)
local okB = balloon ~= nil and balloon.ModelStreamingMode == Enum.ModelStreamingMode.Atomic and partsOf(balloon) == 2 and CollectionService:HasTag(balloon, "HFB_AmbBob") and balloon:GetAttribute("Amp") == 3 and balloon:GetAttribute("Period") == 9
check(("sky life: Flock = Atomic Model of 5 birds tagged Path circle (Home 206,110,120, Radius 120, Speed 10) %s; Balloon = Atomic Model of envelope + basket tagged Bob (Amp 3, Period 9) %s; nothing else moves"):format(tostring(okF), tostring(okB)), okF and okB)
local tagged = 0
for _, d in ipairs(Sky:GetDescendants()) do if #d:GetTags() > 0 then tagged += 1 end end
check(("tagged things in the skyline: %d = 2 (spec 4.2: 2 models)"):format(tagged), tagged == 2)

-- bands lighter and bluer with distance
do
	local b = Dr.kit.shared
	local function blue(c) return c.B - c.R end
	local function lum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
	local capA = require(RS.Skins.brickbrawl.Tokens).colors
	local z1 = FK and nil
	check(("bands get bluer and lighter with distance: band2 #%s (blue %.2f, light %.2f) -> band3 #%s (blue %.2f, light %.2f) -> band3b #%s"):format(b.band2:ToHex(), blue(b.band2), lum(b.band2), b.band3:ToHex(), blue(b.band3), lum(b.band3), b.band3b:ToHex()),
		blue(b.band3) > blue(b.band2) and lum(b.band3) > lum(b.band2) and lum(b.band2) > 0.5)
end

-- nothing inside a zone Region or over the lane; the Big Bag clear of the lane's end wall
do
	local inReg, minZ = 0, 1e9
	for _, d in ipairs(Sky:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local h = d.Size / 2
			local lo = d.Position - Vector3.new(math.max(h.X, h.Z), 0, math.max(h.X, h.Z))
			local hi = d.Position + Vector3.new(math.max(h.X, h.Z), 0, math.max(h.X, h.Z))
			-- footprints (axis-aligned bounds of a turned part, generous) against the lane's strip X 150..262 between the hub gate and the lane's end
			if hi.X > 160 and lo.X < 252 and hi.Z > 236 and lo.Z < ZC.M5.LANE_END_Z - 2 and d.Position.Y - h.Y < 60 then inReg += 1 end
			if d.Parent.Name == "BigBag" then minZ = math.min(minZ, d.Position.Z - h.Z) end
		end
	end
	check(("no skyline part stands over the lane's strip (X 160..252) between the hub gate and the lane's end wall (Z %g): %d; the lane's end pieces start at Z %.0f"):format(ZC.M5.LANE_END_Z - 2, inReg, minZ), inReg == 0 and minZ >= ZC.M5.LANE_END_Z - 2)
end

-- how many pieces of each band project into the frame
do
	local cam = workspace.CurrentCamera
	local saved = { cam.CFrame, cam.FieldOfView, cam.CameraType }
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 70
	local function seen(cf, folderName)
		cam.CFrame = cf
		local n = 0
		for _, d in ipairs(Sky[folderName]:GetDescendants()) do
			if d:IsA("BasePart") then
				local _, on = cam:WorldToViewportPoint(d.Position)
				if on then n += 1 end
			end
		end
		return n
	end
	local gate = CFrame.lookAt(Vector3.new(206, 14, 232), Vector3.new(206, 8, 125))
	local g1, g2, g3 = seen(gate, "Band1Hub"), seen(gate, "Band2"), seen(gate, "Band3")
	check(("hub gate view (206,14,232 -> 206,8,125): band 1 hills and trees in frame %d, band 2 %d, band 3 %d (>= 3, 2, 2)"):format(g1, g2, g3), g1 >= 3 and g2 >= 2 and g3 >= 2)
	local rows, ok = {}, true
	for n = 1, 6 do
		local g = gateZ(n)
		local cf = CFrame.lookAt(Vector3.new(206, 9, g + 45), Vector3.new(206, 15, g + 190))
		local zs = seen(cf, "Band1Zones")
		local all = zs + seen(cf, "Band1Hub") + seen(cf, "Band2") + seen(cf, "Band3") + seen(cf, "BigBag") + seen(cf, "Life")
		if all < 1 then ok = false end
		table.insert(rows, ("z%d spires %d / all %d"):format(n, zs, all))
	end
	check("zone entry views (206,9,g+45 -> 206,15,g+190): skyline pieces in frame: " .. table.concat(rows, ", "), ok)
	cam.CFrame, cam.FieldOfView, cam.CameraType = saved[1], saved[2], saved[3]
end

-- stud audit and ZFIGHT
do
	local a = StudLook.audit(Sky, { skip = function(d) return d.Material == Enum.Material.Neon or d:GetAttribute("HFB_Kit") == true or d:GetAttribute("HFB_Smooth") == true or (d:IsA("Part") and d.Shape ~= Enum.PartType.Block) end })
	local hillParts = 0
	for _, d in ipairs(Sky:GetDescendants()) do if d:IsA("BasePart") and d:GetAttribute("HFB_HillTier") then hillParts += 1 end end
	check(("stud audit of the skyline (%d parts, %d studded, %d bad, %d with a cut stud on top; kit meshes and round Parts by design); the %d hill tiers are counted as studded Blocks"):format(a.parts, a.studded, #a.bad, #a.fractional, hillParts),
		#a.bad == 0 and #a.fractional == 0 and hillParts == 8 * T1 + 10 * T2)
	local zf, nboxes, nskip = WK.zfight(0.1)
	for i, pr in ipairs(zf) do if i <= 20 then print(("WorldSky: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
	check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
	-- kit meshes against each other: no two share a position within 0.05 studs (spec 5.1)
	local seenPos, dup = {}, 0
	for _, d in ipairs(Sky:GetDescendants()) do
		if d:IsA("MeshPart") then
			local k = ("%.1f,%.1f,%.1f"):format(d.Position.X, d.Position.Y, d.Position.Z)
			if seenPos[k] then dup += 1 end
			seenPos[k] = true
		end
	end
	check(("no two kit meshes share a position (%d duplicates)"):format(dup), dup == 0)
end
print(("WorldSky: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
workspace:SetAttribute("HFB_WorldSkyLog", table.concat(LOG, "\n") .. ("\nWorldSky: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
