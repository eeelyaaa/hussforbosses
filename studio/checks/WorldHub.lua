if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- WorldHub (M5-WF-1 rows kept where they still apply; rewritten for M6-B-HUB, builder, 2026-11-29 to requirements/m6-map-build-spec.md 3.1 to 3.3, 4, 5).
-- Edit mode, after BuildHub.lua and BuildPlots.lua (the kit imported into ServerStorage.KitScratch first):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/WorldHub.lua")
-- Rows: parts (hub <= 2,450, plots <= 960), every group of the hub dressing with its count, the kit pieces by recipe, the tag contract (Sway / Path / Flow / Emit /
-- Light attributes), lights (hub 10, plots 8, all built off), Neon (hub 12), no GUI, nothing with height on the track, the footpaths or in a plot's aisle / spots /
-- pads / driveway / the spawn-to-crate way, collision and shadow rules, DoubleSided, KITFLAT, the stud audit, ZFIGHT 0, triangles vs the spec budgets (BUDGET rows:
-- the as-modelled kit is bigger than the spec's caps, see m6-b-hub.md), loaded parts at the hub gate view <= 6,000.
-- Result in Workspace attribute HFB_WorldHubLog.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local fails, passes, LOG = 0, 0, {}
local function check(label, ok, detail)
	if ok then passes += 1 else fails += 1 end
	local l = ("%s WorldHub %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or "")
	print(l)
	table.insert(LOG, l)
end
local function loadLib(name)
	local m = Instance.new("ModuleScript"); m.Name = name
	m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/" .. name .. ".lua", true)
	return require(m)
end
local StudLook, WK, FK = loadLib("StudLook"), loadLib("WallKit"), loadLib("FillKit")
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end
local function topOf(p) return p.Position.Y + p.Size.Y / 2 end
local function botOf(p) return p.Position.Y - p.Size.Y / 2 end
local function overlapXZ(p, x0, z0, x1, z1)
	return p.Position.X - p.Size.X / 2 < x1 - 0.01 and p.Position.X + p.Size.X / 2 > x0 + 0.01 and p.Position.Z - p.Size.Z / 2 < z1 - 0.01 and p.Position.Z + p.Size.Z / 2 > z0 + 0.01
end
-- the world bounding box of one part (turned or not): min/max corners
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

local Hub, Plots = workspace:FindFirstChild("Hub"), workspace:FindFirstChild("Plots")
local Fill = Hub and Hub:FindFirstChild("Fill")
check("Hub, Hub.Fill and Plots exist", Hub ~= nil and Fill ~= nil and Plots ~= nil)
if not (Hub and Fill and Plots) then
	workspace:SetAttribute("HFB_WorldHubLog", table.concat(LOG, "\n"))
	return
end
local Scenery, Gate = Hub:FindFirstChild("Scenery"), Hub:FindFirstChild("Gate")
local nHub, nPlots, nFill = partsOf(Hub), partsOf(Plots), partsOf(Fill)
-- the bags are not counted in the plots budget (they are swapped in at run time); the plots here are the template
-- M6-G2: the spec's 960 is "bags not counted, as today" (m6-map-build-spec.md 4.2 and the 1,272 -> 944 sum above it, m5-world-fill.md 1,272 "bags not counted"):
-- the Bag.Look models BuildBags puts on every plot (BuiltBy = "BuildBags", the same clones Systems/BagSwap swaps in play) are counted apart, not in the 960
local nBags = 0
for _, d in ipairs(Plots:GetDescendants()) do
	if d:IsA("BasePart") then
		local a = d:FindFirstAncestorWhichIsA("Model")
		while a and a ~= Plots do
			if a:GetAttribute("BuiltBy") == "BuildBags" then
				nBags += 1
				break
			end
			a = a.Parent
		end
	end
end
local nPlotsNoBags = nPlots - nBags
check(("parts: hub %d <= 2,450 (the fill is %d of them; planters included); plots %d <= 960 without the bag looks (M6 budget 4.2, bags not counted; %d bag parts apart, %d in all; was 2,590 and 1,272)"):format(nHub, nFill, nPlotsNoBags, nBags, nPlots), nHub <= 2450 and nPlotsNoBags <= 960)

-- ---- every group of the hub dressing with its count (3.1) ----
local function count(name) local f = Fill:FindFirstChild(name) return f and partsOf(f) or -1 end
local want = { Ring = 20, Glove = 9, Gantry = 11, Stalls = 0, Benches = 24, Lamps = 24, Lawns = 30, GymCorner = 8, Flowers = 30, Pond = 13, DirtPaths = 6, Bunting = 16,
	Critters = 8, Air = 2, Edges = 17, Planters = 32, Swags = 16 }
local bad = {}
for k, v in pairs(want) do if count(k) ~= v then table.insert(bad, ("%s %d/%d"):format(k, count(k), v)) end end
check(("fill groups: ring 20, glove 9 (+cuff band), gantry 11, stalls 0 (LB-W-10: all four spots are leaderboards), benches 24, lamps 24 (8 x 3), lawns 30 (6 trees x 2 + 6 clusters x 3), gym 8, flowers 30 (22 kerb + 8 drifts), pond 13, dirt paths 6, lamp bunting 16, critters 8, air 2, edges 17, planters 32, swags 16 (%s)"):format(#bad == 0 and "all as specified" or table.concat(bad, ", ")), #bad == 0)
-- M6-HP-1: a mound is a Folder (HFB_StepHill "mound") of one studded block now, not a Mound_Step mesh; nMounds counts the folders
local function mounds() local f = Fill:FindFirstChild("Mounds") local c = 0 if f then for _, d in ipairs(f:GetChildren()) do if d:IsA("Folder") and d:GetAttribute("HFB_StepHill") == "mound" then c += 1 end end end return c end
local nTops, nVines, nMounds = count("Toppers"), count("Vines"), mounds()
check(("wall pieces: band %d (>= 20), vines %d (12..22), cap trees %d parts (even, 24..34), mounds %d (6..10)"):format(count("Band"), nVines, nTops, nMounds),
	count("Band") >= 20 and nVines >= 12 and nVines <= 22 and nTops % 2 == 0 and nTops >= 24 and nTops <= 34 and nMounds >= 6 and nMounds <= 10)
check(("scenery: 6 terrace trees x 2 + 16 bushes + 14 flower patches = 42 parts (%d)"):format(Scenery and partsOf(Scenery) or -1), Scenery ~= nil and partsOf(Scenery) == 42)
do
	local g = {}
	for _, n in ipairs({ "Crown1", "Crown2", "LanternBracket1", "LanternBracket2", "Lantern1", "Lantern2" }) do if not (Gate and Gate:FindFirstChild(n)) then table.insert(g, n) end end
	local old = 0
	for _, d in ipairs(Gate and Gate:GetChildren() or {}) do if d.Name:find("^Crown%d_") then old += 1 end end
	check(("hub gate: 2 crowns, 2 brackets, 2 lantern balls (missing: %s), no M5 crown boxes (%d)"):format(table.concat(g, ","), old), #g == 0 and old == 0)
end

-- ---- the kit pieces by recipe (KitPiece attribute set by FillKit.mesh) ----
local function pieces(root, skipFolder)
	local t = {}
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("MeshPart") and isKit(d) and not (skipFolder and d:FindFirstAncestor(skipFolder)) then
			local k = d:GetAttribute("KitPiece")
			t[k] = (t[k] or 0) + 1
		end
	end
	return t
end
local hubP = pieces(Hub, "Planters")
do
	local blobs = (hubP.Blob_A or 0) + (hubP.Blob_B or 0)
	local wantBlobs = 12 + 16 + 6 + nTops // 2 + 2 -- trees, bushes, moss, cap trees, crowns
	local ok = hubP.Rock_B == 6 and hubP.Rock_A == 11 and hubP.Tyre == 3 and (hubP.Awning_Round or 0) == 0 and hubP.Bunting_Run == 38 and hubP.Tuft == 3 and hubP.Flower_Heads == 44
		and hubP.Critter_Bird == 4 and hubP.Critter_Butterfly == 4 and hubP.Critter_Fish == 1 and hubP.Vine_Hang == nVines and hubP.Mound_Step == nil and count("Mounds") == nMounds and blobs == wantBlobs
	check(("kit pieces placed per recipe: Rock_B %s/6, Rock_A %s/11, Tyre %s/3, Awning_Round %s/0 (LB-W-10: no stalls left), Bunting_Run %s/38, Tuft %s/3, Flower_Heads %s/44, birds %s/4, butterflies %s/4, fish %s/1, Vine_Hang %s/%d, Mound_Step meshes %s (none: M6-HP-1), mound parts %d / mound folders %d (one block each), Blob_A+B %d/%d"):format(
		tostring(hubP.Rock_B), tostring(hubP.Rock_A), tostring(hubP.Tyre), tostring(hubP.Awning_Round), tostring(hubP.Bunting_Run), tostring(hubP.Tuft), tostring(hubP.Flower_Heads),
		tostring(hubP.Critter_Bird), tostring(hubP.Critter_Butterfly), tostring(hubP.Critter_Fish), tostring(hubP.Vine_Hang), nVines, tostring(hubP.Mound_Step), count("Mounds"), nMounds, blobs, wantBlobs), ok)
	local pl = pieces(Plots)
	local plk = (pl.Blob_A or 0) == 8 and (pl.Blob_B or 0) == 8 and pl.Tyre == 8 and pl.Awning_Round == 16 and pl.Flower_Heads == 8 and pl.Bunting_Run == 16 and pl.Critter_Bird == 8
	local pfl = pieces(Fill:FindFirstChild("Planters") or Fill)
	check(("plot kit pieces: 8 plots x (Blob_A canopy, Blob_B bush, Tyre, 2 Awning_Round, Flower_Heads, 2 Bunting_Run, Critter_Bird); planter meshes Blob_A %s/8 Flower_Heads %s/8"):format(tostring(pfl.Blob_A), tostring(pfl.Flower_Heads)),
		plk and pfl.Blob_A == 8 and pfl.Flower_Heads == 8, ("Blob_A %s B %s Tyre %s Awn %s Flw %s Bun %s Bird %s"):format(tostring(pl.Blob_A), tostring(pl.Blob_B), tostring(pl.Tyre), tostring(pl.Awning_Round), tostring(pl.Flower_Heads), tostring(pl.Bunting_Run), tostring(pl.Critter_Bird)))
	-- Blob_A in plots = 8 canopies (planter Blob_A are in the hub's Planters folder, not counted here)
end

-- ---- the tag contract (m6-amb1-ambient.md): attributes the controller needs ----
do
	local PATHS = { circle = true, flutter = true, hop = true, line = true, jump = true }
	local sway, swayBad, path, pathBad, flow, flowBad, emit, emitBad, rate, light, lightBad, oldSway = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	local logical = 0
	local function scan(root)
		for _, d in ipairs(root:GetDescendants()) do
			for _, t in ipairs(d:GetTags()) do
				if t == "HFB_AmbSway" then
					sway += 1
					local ax, hg = d:GetAttribute("Axis"), d:GetAttribute("Hinge")
					local deg = d:GetAttribute("Deg")
					if not (typeof(hg) == "Vector3" and typeof(ax) == "Vector3" and math.abs(ax.Magnitude - 1) < 1e-3 and type(deg) == "number" and deg > 0 and deg <= 8) then swayBad += 1 end
					if not d.Name:find("_B$") then logical += 1 end -- the second copy of a two-colour bunting is one piece with the first
				elseif t == "HFB_AmbPath" then
					path += 1; logical += 1
					local pt = d:GetAttribute("Path")
					if not (PATHS[pt] and typeof(d:GetAttribute("Home")) == "Vector3" and (pt ~= "line" or typeof(d:GetAttribute("Span")) == "Vector3")
						and ((pt ~= "circle" and pt ~= "flutter") or type(d:GetAttribute("Radius")) == "number")) then pathBad += 1 end
				elseif t == "HFB_AmbFlow" then
					flow += 1; logical += 1
					if not (type(d:GetAttribute("SpeedU")) == "number" and type(d:GetAttribute("SpeedV")) == "number") then flowBad += 1 end
				elseif t == "HFB_AmbEmit" then
					emit += 1
					local pe = d:FindFirstChildOfClass("ParticleEmitter")
					if not (pe and type(d:GetAttribute("Range")) == "number") then emitBad += 1 else rate += pe.Rate end
				elseif t == "HFB_AmbLight" then
					light += 1
					local pl = d:FindFirstChildOfClass("PointLight")
					if not (pl and pl.Enabled == false and pl.Shadows == false and pl.Range <= 14 and pl.Brightness <= 0.8 + 1e-6) then lightBad += 1 end
				elseif t == "HFB_Sway" then oldSway += 1 end
			end
		end
	end
	scan(Hub)
	check(("hub tags: Sway %d (all with Hinge, unit Axis, Deg <= 8; bad %d), Path %d = 9 (4 birds, 4 butterflies, 1 fish; bad %d), Flow %d = 1 (bad %d), Emit %d = 2 with an emitter, summed Rate %d <= 20 (bad %d), Light %d = 10 built off (bad %d), M5 HFB_Sway %d = 0"):format(
		sway, swayBad, path, pathBad, flow, flowBad, emit, rate, emitBad, light, lightBad, oldSway),
		sway >= 53 and swayBad == 0 and path == 9 and pathBad == 0 and flow == 1 and flowBad == 0 and emit == 2 and emitBad == 0 and rate <= 20 and light == 10 and lightBad == 0 and oldSway == 0)
	check(("hub tagged moving pieces %d <= 75 (spec 4.2; a two-colour bunting counts once)"):format(logical), logical <= 75)
	local fish = Fill.Pond:FindFirstChild("Fish")
	local fb = fish and fish:FindFirstChild("FishBody")
	check("the fish is an Atomic Model facing -Z with its mesh turned 90 degrees inside (its box is long on X; Ambient poses by lookAt, so it leaps nose-first)",
		fish ~= nil and fish:IsA("Model") and fish.ModelStreamingMode == Enum.ModelStreamingMode.Atomic and math.abs(fish:GetPivot().LookVector.Z + 1) < 1e-3
		and fb ~= nil and math.abs(math.abs(fb.CFrame.LookVector.X) - 1) < 1e-3 and CollectionService:HasTag(fish, "HFB_AmbPath"))
	-- plots: one light each, the swing is an Atomic Model of 2 parts tagged Sway, 8 tagged Path birds
	local pl, pb, ps, pp = 0, 0, 0, 0
	for _, plot in ipairs(Plots:GetChildren()) do
		local nl = 0
		for _, d in ipairs(plot:GetDescendants()) do
			if d:IsA("PointLight") then nl += 1; if d.Enabled or d.Shadows then pb += 1 end end
			if CollectionService:HasTag(d, "HFB_AmbPath") then pp += 1 end
		end
		if nl == 1 then pl += 1 end
		local sw = plot:FindFirstChild("Swing")
		if sw and sw:IsA("Model") and sw.ModelStreamingMode == Enum.ModelStreamingMode.Atomic and partsOf(sw) == 2 and CollectionService:HasTag(sw, "HFB_AmbSway")
			and typeof(sw:GetAttribute("Hinge")) == "Vector3" and typeof(sw:GetAttribute("Axis")) == "Vector3" then ps += 1 end
	end
	check(("plot tags: exactly one light in each of 8 plots (%d), all off (bad %d); 8 Atomic Swing models of 2 parts with Hinge + Axis (%d); 8 hopping birds (%d)"):format(pl, pb, ps, pp), pl == 8 and pb == 0 and ps == 8 and pp == 8)
end

-- ---- Neon, no GUI ----
do
	local neon, lights, guis = 0, 0, 0
	for _, d in ipairs(Hub:GetDescendants()) do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon then neon += 1 end
		if d:IsA("Light") then lights += 1 end
		if d:IsA("LayerCollector") or d:IsA("GuiBase3d") then guis += 1 end
	end
	check(("hub Neon parts %d = 12 (8 lamp posts, 2 gantry, 2 gate); lights %d = 10; GUI objects %d = 0 (no BillboardGui, SurfaceGui or text on dressing)"):format(neon, lights, guis), neon == 12 and lights == 10 and guis == 0)
	local pg = 0
	for _, d in ipairs(Plots:GetDescendants()) do
		if (d:IsA("LayerCollector") or d:IsA("GuiBase3d")) and not (d.Parent and (d.Parent.Name == "NameBoard" or d.Parent.Name == "BagSign")) then pg += 1 end
	end
	check(("plots: no GUI object except the NameBoard and BagSign SurfaceGuis that were there (%d other)"):format(pg), pg == 0)
end

-- ---- nothing with height on the track, the footpaths or in a plot's fence box ----
do
	local onTrack, onPath = 0, 0
	local paths = { { 119, 118, 187, 124 }, { 225, 118, 293, 124 }, { 100, 140, 187, 146 }, { 100, 194, 187, 200 }, { 225, 140, 312, 146 }, { 225, 194, 312, 200 } }
	for _, root in ipairs({ Fill, Scenery }) do
		for _, p in ipairs(root:GetDescendants()) do
			if p:IsA("BasePart") and p.Transparency < 1 and not p:FindFirstAncestor("Planters") then
				local lo, hi = aabb(p)
				if hi.Y > 0.5 then
					-- the track and its kerbs: nothing below 12 (a carried boss tops out at 11.5; the gantry buntings hang to 12.7)
					if lo.X < 224 and hi.X > 188 and lo.Z < 239 and hi.Z > 118 and lo.Y < 12 then onTrack += 1; if onTrack <= 3 then print("WorldHub: on the track: " .. p:GetFullName()) end end
					-- the kerbs (X 187..188 and 224..225): ground cover only, nothing taller than 1.6
					if ((lo.X < 188 and hi.X > 187) or (lo.X < 225 and hi.X > 224)) and lo.Z < 231 and hi.Z > 118 and hi.Y > 1.6 and lo.Y < 12 then onTrack += 1; if onTrack <= 3 then print("WorldHub: on a kerb: " .. p:GetFullName()) end end
					-- a footpath: nothing below avatar height (6.5). The lamp-post buntings (spec H-16) cross the two side paths at Y 6.7..10, above heads.
					for _, r in ipairs(paths) do if lo.X < r[3] and hi.X > r[1] and lo.Z < r[4] and hi.Z > r[2] and lo.Y < 6.5 then onPath += 1; print("WorldHub: on a footpath: " .. p:GetFullName()) end end
				end
			end
		end
	end
	check(("nothing below Y 12 over the track, nothing taller than 1.6 on the kerbs (%d) and nothing below Y 6.5 over a footpath (%d)"):format(onTrack, onPath), onTrack == 0 and onPath == 0)
	local hits = {}
	for _, plot in ipairs(Plots:GetChildren()) do
		if plot:IsA("Model") and plot:FindFirstChild("Fence") then
			local x0, z0, x1, z1 = 1e9, 1e9, -1e9, -1e9
			for _, d in ipairs(plot.Fence:GetChildren()) do
				x0 = math.min(x0, d.Position.X - d.Size.X / 2); x1 = math.max(x1, d.Position.X + d.Size.X / 2)
				z0 = math.min(z0, d.Position.Z - d.Size.Z / 2); z1 = math.max(z1, d.Position.Z + d.Size.Z / 2)
			end
			for _, p in ipairs(Fill:GetDescendants()) do
				if p:IsA("BasePart") and p.Transparency < 1 and topOf(p) > 0.5 and botOf(p) < 10 and not p:FindFirstAncestor("Planters") and overlapXZ(p, x0, z0, x1, z1) then table.insert(hits, plot.Name .. ":" .. p.Name) end
			end
		end
	end
	check(("no hub dressing below Y 10 inside a plot's fence box (%d; wall vines and cap trees hang above plots on the side walls; the planters stand outside)"):format(#hits), #hits == 0, table.concat(hits, ",", 1, math.min(#hits, 4)))
end
-- plots: no dressing below Y 10 in the aisle (x 14..36, y 12..78), on a spot, cash pad, the bag pad, the driveway, the entrance, the spawn, or the way from the spawn to the crate
do
	local hits = {}
	for _, plot in ipairs(Plots:GetChildren()) do
		local s1, s2, s9 = plot:FindFirstChild("Spot_1"), plot:FindFirstChild("Spot_2"), plot:FindFirstChild("Spot_9")
		if s1 and s2 and s9 then
			local function fl(v) return Vector3.new(v.X, 0, v.Z) end
			local exv, eyv = (fl(s2.Position - s1.Position) / 40).Unit, (fl(s9.Position - s1.Position) / 40).Unit
			local o = fl(s1.Position) - exv * 5 - eyv * 22
			local function lbox(p)
				local lo, hi = aabb(p)
				local x0, x1, y0, y1 = 1e9, -1e9, 1e9, -1e9
				for _, cx in ipairs({ lo.X, hi.X }) do for _, cz in ipairs({ lo.Z, hi.Z }) do
					local d = Vector3.new(cx, 0, cz) - o
					local lx, ly = d:Dot(exv), d:Dot(eyv)
					x0, x1, y0, y1 = math.min(x0, lx), math.max(x1, lx), math.min(y0, ly), math.max(y1, ly)
				end end
				return x0, x1, y0, y1, lo.Y, hi.Y
			end
			local obstacles = { { "aisle", 14, 36, 12, 78 }, { "spawn way", 8, 30, 6.5, 13.5 } }
			for _, d in ipairs(plot:GetChildren()) do
				if d:IsA("BasePart") and (d.Name:find("^Spot_") or d.Name:find("^CashPad_") or d.Name == "BagPad" or d.Name == "Driveway" or d.Name == "SpawnPoint") then
					local x0, x1, y0, y1 = lbox(d)
					table.insert(obstacles, { d.Name, x0, x1, y0, y1 })
				end
			end
			for _, d in ipairs(plot:GetDescendants()) do
				if d:IsA("BasePart") and (isKit(d) or d.Name == "SwingTrunk" or d.Name == "Rope" or d.Name == "LanternBracket" or d.Name:find("^Dumbbell") or d.Name == "Kettlebell") then
					local x0, x1, y0, y1, ylo = lbox(d)
					if ylo < 10 then
						for _, ob in ipairs(obstacles) do
							if x0 < ob[3] - 0.05 and x1 > ob[2] + 0.05 and y0 < ob[5] - 0.05 and y1 > ob[4] + 0.05 then table.insert(hits, plot.Name .. ":" .. d.Name .. " in " .. ob[1]) end
						end
					end
				end
			end
		end
	end
	check(("plot dressing below Y 10 stays out of the aisle, spots, cash pads, bag pad, driveway, spawn and the spawn-to-crate way (%d hits)"):format(#hits), #hits == 0, table.concat(hits, "; ", 1, math.min(#hits, 3)))
end

-- ---- collision, shadow, DoubleSided ----
do
	local collide, query, shadow, shadowOk, nKit, ds, dsBad = 0, 0, 0, true, 0, 0, 0
	local DS = { Frond_Fan = true, Tuft = true, Vine_Hang = true, Bunting_Run = true, Cloth_Banner = true, Critter_Butterfly = true }
	for _, root in ipairs({ Hub, Plots }) do
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("MeshPart") and isKit(d) then
				nKit += 1
				local pc = d:GetAttribute("KitPiece")
				if d.CanCollide and not (pc == "Rock_B" or pc == "Boat") then collide += 1 end
				if (d.CanQuery or d.CanTouch) and not (pc == "Rock_B" or pc == "Boat") then query += 1 end
				if not d.Anchored then collide += 1 end
				if d.CastShadow then
					shadow += 1
					if not (d.Name:find("_Canopy$") and d:FindFirstAncestor("Lawns")) then shadowOk = false end
				end
				if DS[pc] then
					local ok, v = pcall(function() return d.DoubleSided end)
					ds += 1
					if not (ok and v == true) then dsBad += 1 end
				end
			end
		end
	end
	check(("%d kit meshes: none collides or answers a raycast except Rock_B (collide %d, query/touch %d), all anchored; CastShadow on exactly the 6 lawn canopies (%d, only those: %s); DoubleSided on all %d thin pieces (%d without)"):format(
		nKit, collide, query, shadow, tostring(shadowOk), ds, dsBad), collide == 0 and query == 0 and shadow == 6 and shadowOk and dsBad == 0)
	local flat = 0
	for _, fname in ipairs({ "Band", "Vines", "Toppers", "Mounds", "Swags", "DirtPaths", "Pond", "Bunting", "Critters", "Air", "Edges" }) do
		local fo = Fill:FindFirstChild(fname)
		for _, p in ipairs(fo and fo:GetDescendants() or {}) do
			if p:IsA("BasePart") and (p.CanCollide or p.CanQuery or p.CanTouch) then flat += 1 end
		end
	end
	for _, n in ipairs({ "Crown1", "Crown2", "LanternBracket1", "LanternBracket2", "Lantern1", "Lantern2" }) do
		local p = Gate and Gate:FindFirstChild(n)
		if p and (p.CanCollide or p.CanQuery or p.CanTouch) then flat += 1 end
	end
	check(("band, vines, cap trees, mounds, swags, dirt, pond, bunting, critters, air, edges and the gate's crowns and lanterns do not collide, answer a ray or touch (%d)"):format(flat), flat == 0)
end

-- ---- KITFLAT in the built place: no two flat plates / discs overlap in area ----
do
	local list = {}
	for _, fname in ipairs({ "DirtPaths", "Pond" }) do
		for _, p in ipairs(Fill[fname]:GetChildren()) do
			if p:IsA("BasePart") and p.Size.Y <= 0.3 + 1e-3 or (p:IsA("Part") and p.Shape == Enum.PartType.Cylinder and p.Size.X <= 0.3) then
				local lo, hi = aabb(p)
				table.insert(list, { n = p.Name, x0 = lo.X, x1 = hi.X, z0 = lo.Z, z1 = hi.Z, y0 = lo.Y, y1 = hi.Y })
			end
		end
	end
	local badp = {}
	for i = 1, #list do
		for j = i + 1, #list do
			local a, b = list[i], list[j]
			if a.y0 < b.y1 - 1e-3 and b.y0 < a.y1 - 1e-3 and math.min(a.x1, b.x1) - math.max(a.x0, b.x0) > 0.01 and math.min(a.z1, b.z1) - math.max(a.z0, b.z0) > 0.01 then
				table.insert(badp, a.n .. "<->" .. b.n)
			end
		end
	end
	check(("KITFLAT %s: %d flat plates and discs (6 dirt paths, water, 3 lily pads), no two overlap in area at one height"):format(#badp == 0 and "PASS" or "FAIL", #list), #badp == 0 and #list == 10, table.concat(badp, ",", 1, math.min(#badp, 3)))
end

-- ---- triangles vs the budgets (TEAM CALL in decisions.md: hub dressing kit <= 110,000, plots <= 5,000 a plot) ----
do
	local function trisOf(root, skip)
		local kit, boxes, round = 0, 0, 0
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("MeshPart") and isKit(d) then kit += FK.KIT_TRIS[d:GetAttribute("KitPiece")] or 0
			elseif d:IsA("Part") and d.Transparency < 1 and not (skip and skip(d)) then
				if d.Shape == Enum.PartType.Block then boxes += 12 else round += 96 end
			end
		end
		return kit, boxes, round
	end
	local hk, hb, hr = trisOf(Hub)
	local pk, pb, pr = trisOf(Plots)
	print(("WorldHub: triangles hub kit %d + boxes %d + round %d; plots kit %d + boxes %d + round %d"):format(hk, hb, hr, pk, pb, pr))
	check(("BUDGET hub dressing kit triangles %d <= 110,000 (TEAM CALL, M6; planters included; hub total with boxes %d)"):format(hk, hk + hb + hr), hk <= 110000)
	check(("BUDGET plot kit triangles %d a plot <= 5,000 (TEAM CALL, M6; %d all 8 plots, plots total with boxes %d)"):format(pk // 8, pk, pk + pb + pr), pk // 8 <= 5000)
end

-- ---- loaded parts at the hub gate view: <= 6,000 (spec 4.1) ----
do
	local P0, R = Vector3.new(206, 8, 232), 448
	local Players = game:GetService("Players")
	local atomicNear, counted, total = {}, 0, 0
	local function root(p)
		local m = p.Parent
		local atom, persist
		while m and m ~= workspace do
			if m:IsA("Model") then
				if m.ModelStreamingMode == Enum.ModelStreamingMode.Persistent then persist = true
				elseif m.ModelStreamingMode == Enum.ModelStreamingMode.Atomic then atom = atom or m end
			end
			m = m.Parent
		end
		return atom, persist
	end
	local all = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Terrain" and not d:IsA("Terrain") then
			local skip = false
			for _, pl in ipairs(Players:GetPlayers()) do if pl.Character and d:IsDescendantOf(pl.Character) then skip = true end end
			if not skip then
				total += 1
				local atom, persist = root(d)
				local near = (d.Position - P0).Magnitude <= R
				table.insert(all, { atom = atom, persist = persist, near = near })
				if near and atom then atomicNear[atom] = true end
			end
		end
	end
	for _, e in ipairs(all) do
		if e.persist or e.near or (e.atom and atomicNear[e.atom]) then counted += 1 end
	end
	check(("loaded parts at the hub gate view (radius %d from (206, 8, 232); Atomic models whole, Persistent always): %d of %d in the workspace <= 6,000 (spec 4.1: 6,142 before M6, about 5,400 expected after every lever)"):format(R, counted, total), counted <= 6000)
end

-- ---- the stud audit and ZFIGHT ----
do
	local a = StudLook.audit(Hub, { smoothNames = {}, skip = function(d) return d.Material == Enum.Material.Neon or d:GetAttribute("HFB_Kit") == true or d:GetAttribute("HFB_Smooth") == true end })
	check(("stud audit of the hub (%d parts, %d studded, %d bad; Neon lanterns, kit meshes and smooth flat plates by design)"):format(a.parts, a.studded, #a.bad), #a.bad == 0)
	local zf, nboxes, nskip = WK.zfight(0.1)
	for i, pr in ipairs(zf) do if i <= 20 then print(("WorldHub: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
	check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
end
print(("WorldHub: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
workspace:SetAttribute("HFB_WorldHubLog", table.concat(LOG, "\n") .. ("\nWorldHub: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
