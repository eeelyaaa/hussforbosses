if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- WorldHub (M5-WF-1, builder-wf, 2026-11-29): the hub and plot rows of the world fill-in (requirements/m5-world-fill.md section 5, 8). Edit mode:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/WorldHub.lua")
-- Rows: hub <= 2,700 parts and plots <= 1,350 (bags not counted, as before), triangle estimate under 60k, every fill group present with its count,
-- nothing with height on the track or the footpaths, nothing inside a plot's fence box, scenery that is not a prop does not collide, nine swaying pennants,
-- no lights or GUI in Hub.Fill, ZFIGHT 0 over the whole Workspace, stud audit of the hub (Neon lamps by design). Result in Workspace attribute HFB_WorldHubLog.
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
local StudLook, WK = loadLib("StudLook"), loadLib("WallKit")
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end
local function topOf(p) return p.Position.Y + p.Size.Y / 2 end
local function botOf(p) return p.Position.Y - p.Size.Y / 2 end
local function overlapXZ(p, x0, z0, x1, z1)
	return p.Position.X - p.Size.X / 2 < x1 - 0.01 and p.Position.X + p.Size.X / 2 > x0 + 0.01 and p.Position.Z - p.Size.Z / 2 < z1 - 0.01 and p.Position.Z + p.Size.Z / 2 > z0 + 0.01
end

local Hub, Plots = workspace:FindFirstChild("Hub"), workspace:FindFirstChild("Plots")
local Fill = Hub and Hub:FindFirstChild("Fill")
check("Hub, Hub.Fill and Plots exist", Hub ~= nil and Fill ~= nil and Plots ~= nil)
if not (Hub and Fill and Plots) then
	workspace:SetAttribute("HFB_WorldHubLog", table.concat(LOG, "\n"))
	return
end
local nHub, nPlots, nFill = partsOf(Hub), partsOf(Plots), partsOf(Fill)
-- the bags are not counted in the plots budget (they are swapped in at run time); the plots here are the template
check(("hub %d parts <= 2,700 (the fill is %d of them); plots %d <= 1,350; boxes x 12 = %d triangles <= 60,000 for the hub"):format(nHub, nFill, nPlots, nHub * 12), nHub <= 2700 and nPlots <= 1350 and nHub * 12 <= 60000)

local function count(name) local f = Fill:FindFirstChild(name) return f and partsOf(f) or -1 end
local want = { Ring = 20, Glove = 8, Gantry = 14, Stalls = 64, Benches = 32, Lamps = 32 }
local bad = {}
for k, v in pairs(want) do if count(k) ~= v then table.insert(bad, ("%s %d/%d"):format(k, count(k), v)) end end
check(("fill groups: ring 20, glove 8, gantry 14, stalls 64 (16 x 4), benches 32 (4 x 8), lamps 32 (4 x 8) (%s)"):format(#bad == 0 and "all as specified" or table.concat(bad, ", ")), #bad == 0)
local lawns = count("Lawns")
check(("lawns: 6 trees (9) + 6 rocks (3) + 4 bush pairs (4) = 88, + the gym corner 8 (%d lawn parts, %d gym)"):format(lawns, count("GymCorner")), lawns == 88 and count("GymCorner") == 8)
check(("flowers: 10 clusters x 3 + 16 petal scatters x 2 = 62 (%d); edges: 2 track strips + 12 path edges + 3 threshold = 17 (%d)"):format(count("Flowers"), count("Edges")), count("Flowers") == 62 and count("Edges") == 17)
check(("walls: band %d, vines %d, cap trees %d parts"):format(count("Band"), count("Vines"), count("Toppers")), count("Band") >= 20 and count("Vines") >= 20 and count("Toppers") >= 30)
check(("entrance planters: 8 plots x 6 = 48 (%d); the gallows foot, brace and cap: 3 a plot = 24 (%d)"):format(count("Planters"), (function() local c = 0 for _, d in ipairs(Plots:GetDescendants()) do if d.Name == "Foot" or d.Name == "Brace" or d.Name == "PostCap" then c += 1 end end return c end)()),
	count("Planters") == 48)
do -- the Frame parts of every plot
	local c = 0
	for _, d in ipairs(Plots:GetDescendants()) do if d.Name == "Foot" or d.Name == "Brace" or d.Name == "PostCap" then c += 1 end end
	check("gallows: 24 parts (Foot, Brace, PostCap in each plot's Frame)", c == 24, c)
end

-- nothing with height on the track, the start line corridor or a footpath (the gantry hangs 14 up and the posts stand outside the kerbs)
do
	local onTrack, onPath = 0, 0
	local paths = { { 119, 118, 187, 124 }, { 225, 118, 293, 124 }, { 100, 140, 187, 146 }, { 100, 194, 187, 200 }, { 225, 140, 312, 146 }, { 225, 194, 312, 200 } }
	for _, p in ipairs(Fill:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 and topOf(p) > 0.5 and botOf(p) < 13 then
			if overlapXZ(p, 187, 118, 225, 240) then onTrack += 1 end
			for _, r in ipairs(paths) do if overlapXZ(p, r[1], r[2], r[3], r[4]) then onPath += 1 end end
		end
	end
	check(("nothing with height on the track (%d) or a footpath (%d)"):format(onTrack, onPath), onTrack == 0 and onPath == 0)
end
-- nothing from the fill inside a plot's fence box (the planters stand outside, on the yard side)
do
	local hits = {}
	for _, plot in ipairs(Plots:GetChildren()) do
		if plot:IsA("Model") and plot:FindFirstChild("Fence") then
			local x0, z0, x1, z1 = 1e9, 1e9, -1e9, -1e9
			for _, d in ipairs(plot.Fence:GetChildren()) do
				x0 = math.min(x0, d.Position.X - d.Size.X / 2); x1 = math.max(x1, d.Position.X + d.Size.X / 2)
				z0 = math.min(z0, d.Position.Z - d.Size.Z / 2); z1 = math.max(z1, d.Position.Z + d.Size.Z / 2)
			end
			for _, p in ipairs(Fill:GetDescendants()) do
				if p:IsA("BasePart") and p.Transparency < 1 and topOf(p) > 0.5 and overlapXZ(p, x0, z0, x1, z1) then table.insert(hits, plot.Name .. ":" .. p.Name) end
			end
		end
	end
	check(("no fill part inside a plot's fence box (%d)"):format(#hits), #hits == 0, table.concat(hits, ",", 1, math.min(#hits, 4)))
end
do
	local collide, lights, guis, sway, swayBad = 0, 0, 0, 0, 0
	for _, d in ipairs(Fill:GetDescendants()) do
		if d:IsA("BasePart") then
			local f = d.Parent.Name
			if (f == "Band" or f == "Vines" or f == "Toppers" or f == "Edges" or (f == "Flowers" and d.Name:find("^Petal"))) and (d.CanCollide or d.CanQuery or d.CanTouch) then collide += 1 end
			if CollectionService:HasTag(d, "HFB_Sway") then sway += 1; if typeof(d:GetAttribute("Hinge")) ~= "Vector3" or typeof(d:GetAttribute("Axis")) ~= "Vector3" then swayBad += 1 end end
		elseif d:IsA("Light") then lights += 1
		elseif d:IsA("LayerCollector") or d:IsA("GuiBase3d") then guis += 1 end
	end
	check(("belt, vines, cap trees, edges and flat plates do not collide (%d); no lights (%d), no GUI (%d); %d swaying pennants with Hinge + Axis (%d bad; want 9)"):format(collide, lights, guis, sway, swayBad),
		collide == 0 and lights == 0 and guis == 0 and sway == 9 and swayBad == 0)
end
do
	local a = StudLook.audit(Hub, { smoothNames = {}, skip = function(d) return d.Material == Enum.Material.Neon end })
	check(("stud audit of the hub (%d parts, %d studded, %d bad; Neon lanterns by design)"):format(a.parts, a.studded, #a.bad), #a.bad == 0)
	local zf, nboxes, nskip = WK.zfight(0.1)
	for i, pr in ipairs(zf) do if i <= 20 then print(("WorldHub: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
	check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
end
print(("WorldHub: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
workspace:SetAttribute("HFB_WorldHubLog", table.concat(LOG, "\n") .. ("\nWorldHub: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
