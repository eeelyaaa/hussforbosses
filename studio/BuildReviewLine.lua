if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M2-32 BOSS REVIEW LINE, extended at M75-LAB into the BOSS LAB (the manager: "make a lab area with all the bosses lined up ... a teleport pad in the middle
-- somewhere so I can step on it"). STUDIO ONLY: never runs or exists in a live server (the guard script removes it there).
-- Builds Workspace.ReviewLine (ONE Persistent Model; RemoveReviewLine.lua deletes it, and the three scripts below): a plain floor away from the play area (z -400,
-- 100 up), CLONES of every Boss_<id> in the game (zones 1-6 by tier with the b-variants, zone 7's ten, then the specials: Champ Roo, the giant, Rascal Ringtail),
-- in groups under big ZONE signs, an R15 and an R6 dummy at the end, name plates and "now playing" plates (studs, Ui/WorldLabel), a BOSS LAB pad on the hub floor
-- (step on it) and a hub pad in the lab (step on it), plus two jump pads in the lab to zone 7 and to the specials. Runtime: LocalScript HFB_ReviewLine +
-- ModuleScript HFB_ReviewLineDriver (StarterPlayerScripts, from studio/review/) loop every boss through its moves and the dummies through the avatar clips, 1 s break
-- between moves; Script HFB_ReviewLineGuard (ServerScriptService) does the pads (Touched, server side, Studio) and deletes all of this in a live server.
-- Re-runnable: rebuilds from the current Boss_* models (run again after the bosses are re-imported / SetupBosses is re-run).
-- Needs the DevSync sync first (Controllers, WorldLabel, Skins) and SetupBosses.lua done.
--   require(game.ServerStorage.DevSync:Clone()).run("BuildReviewLine.lua")
-- To take it out before publishing: run RemoveReviewLine.lua. Check: checks/ReviewLine.lua.
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local SSS = game:GetService("ServerScriptService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local BASE = "http://127.0.0.1:34874/studio/review/"
local FLOOR_TOP, Z0, XC = 100, -400, 206
local fails = 0
local function check(l, ok, x) print(("BuildReviewLine: %s %s%s"):format(ok and "PASS" or "FAIL", l, x and (" (" .. x .. ")") or "")) if not ok then fails += 1 end end

-- clear the old line and scripts
for _, n in ipairs({ "ReviewLine" }) do local o = workspace:FindFirstChild(n) if o then o:Destroy() end end
for _, p in ipairs({ { SPS, "HFB_ReviewLine" }, { SPS, "HFB_ReviewLineDriver" }, { SSS, "HFB_ReviewLineGuard" } }) do
	local o = p[1]:FindFirstChild(p[2]) if o then o:Destroy() end
end

local Tokens = require(RS.Skins.brickbrawl.Tokens)
local Names = require(RS.Skins.brickbrawl.Names)
local C = Tokens.colors
local StudLook = (function() local m = Instance.new("ModuleScript") m.Name = "StudLook" -- the one stud-look helper (studio/lib/StudLook.lua, M3-11)
	m.Source = game:GetService("HttpService"):GetAsync("http://127.0.0.1:34874/studio/lib/StudLook.lua", true)
	return require(m) end)()
local WorldLabel = require(SPS.Ui.WorldLabel)

-- sources: EVERY boss in the game (M75-LAB): the ids the rules know (Ids.ALL_CREATURES: the 36 + the bag boss + the specials; Ids.CREATURES_Z7: zone 7's ten) plus any
-- non-stand-in Models row, zone then tier (a b-variant right after its tier), zone 7, then the specials last. The template is the gameplay Boss_<id>: on a pad in the
-- Workspace, or while its flag is off in ServerStorage (FlagWorld.ZONE7.Z7Templates, HFB_FlagTemplates). Never moved or edited: the lab uses clones.
local Ids = require(RS.Shared.Ids)
local ModelsRows = require(RS.Skins.brickbrawl.Models).creatures
local wantIds, ids = {}, {}
local function addId(id) if not wantIds[id] then wantIds[id] = true table.insert(ids, id) end end
for _, id in ipairs(Ids.ALL_CREATURES) do addId(id) end
for _, id in ipairs(Ids.CREATURES_Z7) do addId(id) end
for id, row in pairs(ModelsRows) do if row.standIn == false then addId(id) end end
local function orderKey(id)
	local z, t, b = id:match("^z(%d+)_t(%d+)(b?)$")
	if z then return tonumber(z) * 100 + tonumber(t) * 2 + (b == "b" and 1 or 0) end
	local si = table.find(Ids.SPECIALS, id)
	return 10000 + (si or 99) -- the specials, last, in the rotation's order
end
local function groupOf(id)
	local z = id:match("^z(%d+)_t")
	if z then return "z" .. z, "ZONE " .. z end
	return "sp", "SPECIALS"
end
table.sort(ids, function(a, b)
	local ka, kb = orderKey(a), orderKey(b)
	if ka ~= kb then return ka < kb end
	return a < b
end)
local labRoot = workspace:FindFirstChild("ReviewLine")
local searchRoots = { workspace, game.ServerStorage:FindFirstChild("FlagWorld"), game.ServerStorage:FindFirstChild("HFB_FlagTemplates"), game.ServerStorage:FindFirstChild("BossStandIns") }
local function findSource(id)
	for _, r in ipairs(searchRoots) do
		for _, d in ipairs(r:GetDescendants()) do
			if d:IsA("Model") and d.Name == "Boss_" .. id and not (labRoot and d:IsDescendantOf(labRoot)) then return d end
		end
	end
end
local sources, missing = {}, {}
for _, id in ipairs(ids) do
	local found = findSource(id)
	if found then table.insert(sources, found) else table.insert(missing, id) end
end
check("every boss id (Ids.ALL_CREATURES, Ids.CREATURES_Z7, every non-stand-in Models row) has its Boss_<id> template (run SetupBosses first)", #missing == 0 and #sources == #ids, #sources .. " of " .. #ids .. (#missing > 0 and ("; missing " .. table.concat(missing, ", ")) or ""))

-- M2-34 streaming: the root is ONE Persistent Model (a Folder cannot carry a streaming mode), so the whole showcase (bosses, dummies, plates,
-- floor) reaches the client at join and is never streamed out. It is Studio-only and far from spawn, which is exactly what Default would drop. TEAM CALL M2-34-1.
local root = Instance.new("Model") root.Name = "ReviewLine" root.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
local bossesF, dumF, plateF, standF = Instance.new("Folder"), Instance.new("Folder"), Instance.new("Folder"), Instance.new("Folder")
bossesF.Name, dumF.Name, plateF.Name, standF.Name = "Bosses", "Dummies", "Plates", "Stands"
bossesF.Parent, dumF.Parent, plateF.Parent, standF.Parent = root, root, root, root

local function anchorPart(name, cf, size, parent, col)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CFrame = cf p.Size = size
	p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Transparency = 1 p.Parent = parent
	return p
end
local function textLabel(parent, name, text, bg, fg)
	local f = Instance.new("Frame") f.Name = name f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = bg f.BorderSizePixel = 0 f.Parent = parent
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.2, 0) c.Parent = f
	local t = Instance.new("TextLabel") t.Name = "Label" t.Size = UDim2.fromScale(0.94, 0.8) t.Position = UDim2.fromScale(0.03, 0.1)
	t.BackgroundTransparency = 1 t.TextScaled = true t.Text = text t.TextColor3 = fg
	t.FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy) t.Parent = f
	return f
end
-- two studs-sized plates on one anchor: the name, and below it "now playing"
-- y = height above the floor of the plate pair's centre: above the figure (head, halo and a rearing move), never in front of it
local function makePlate(name, title, x, z, width, y)
	local a = anchorPart("Plate_" .. name, CFrame.new(x, FLOOR_TOP + y, z), Vector3.new(1, 1, 1), plateF)
	local g1 = WorldLabel.new({ adornee = a, name = "Name", studsW = width, studsH = 2.6, offset = Vector3.new(0, 1.1, 0) })
	textLabel(g1, "Title", title, C.plateBlue, C.white)
	local g2 = WorldLabel.new({ adornee = a, name = "Now", studsW = width, studsH = 1.8, offset = Vector3.new(0, -1.1, 0) })
	textLabel(g2, "NowBox", "starting...", C.ink, C.flashYellow)
	-- M6-ORC-REV: WorldLabel.new in edit mode binds its per-frame step to the EDIT camera, which writes Size 0 when the camera looks away; that
	-- zero was then saved and played (labels gone, seen 2026-11-30). The stud size is kept on the gui and the driver restores it at start.
	g1:SetAttribute("StudsW", width) g1:SetAttribute("StudsH", 2.6)
	g2:SetAttribute("StudsW", width) g2:SetAttribute("StudsH", 1.8)
	return a
end

-- bosses: clones, no tags, facing +Z (rotated 180 degrees) so the viewer in front sees zone 1 on the left
local FACE = CFrame.Angles(0, math.pi, 0)
local slots, total = {}, 0
local GROUP_GAP = 24 -- extra room before each group (zone 1..7, specials) for its sign
local lastGroup
for _, src in ipairs(sources) do
	local m = src:Clone()
	m.ModelStreamingMode = Enum.ModelStreamingMode.Default -- the clone inherited Persistent from its source; inside the Persistent root it follows the root
	for _, d in ipairs(m:GetDescendants()) do for _, t in ipairs(CollectionService:GetTags(d)) do CollectionService:RemoveTag(d, t) end end
	for _, t in ipairs(CollectionService:GetTags(m)) do CollectionService:RemoveTag(m, t) end
	m:PivotTo(FACE)
	local _, sz = m:GetBoundingBox()
	local H = m:GetAttribute("H") or sz.Y
	local w = math.max(sz.X, sz.Z) + 0.7 * H + 6
	local gk, gtitle = groupOf(src.Name:sub(6))
	local gap = (gk ~= lastGroup) and GROUP_GAP or 0
	lastGroup = gk
	table.insert(slots, { m = m, w = w, H = H, top = sz.Y, name = m.Name, id = src.Name:sub(6), group = gk, groupTitle = gtitle, gap = gap, title = Names.creatures[m:GetAttribute("CreatureId")] or m.Name })
	total += w + gap
end
local DUM_W = 14
total += DUM_W * 2 + 10
local x = XC - total / 2
local line0 = x
local groupStart, groupOrder = {}, {}
for _, s in ipairs(slots) do
	x += s.gap
	if not groupStart[s.group] then groupStart[s.group] = { x = x, title = s.groupTitle, top = 0 } table.insert(groupOrder, s.group) end
	groupStart[s.group].top = math.max(groupStart[s.group].top, s.top)
	local cx = x + s.w / 2
	s.cx = cx
	s.m:PivotTo(CFrame.new(cx, FLOOR_TOP, Z0) * FACE)
	s.m.Parent = bossesF
	makePlate(s.name, s.title, cx, Z0, math.min(s.w - 1, 16), s.top + 0.25 * s.H + 3)
	-- the stand in front of the boss: E holds the move that is playing (again and again, until released), F skips to the next move (the driver listens)
	local _, szS = s.m:GetBoundingBox()
	local stand = Instance.new("Part") stand.Name = "Stand_" .. s.name stand.Anchored = true stand.CanCollide = false stand.Size = Vector3.new(5, 0.4, 3)
	stand.Position = Vector3.new(cx, FLOOR_TOP + 0.2, Z0 + szS.Z / 2 + 5) stand.Color = C.arrowYellow StudLook.apply(stand) stand.Parent = standF
	local hp = Instance.new("ProximityPrompt") hp.Name = "HoldPrompt" hp.ObjectText = s.title hp.ActionText = "Hold / release this move" hp.KeyboardKeyCode = Enum.KeyCode.E
	hp.HoldDuration = 0 hp.MaxActivationDistance = 12 hp.RequiresLineOfSight = false hp.Parent = stand
	local np = Instance.new("ProximityPrompt") np.Name = "NextPrompt" np.ObjectText = s.title np.ActionText = "Next move" np.KeyboardKeyCode = Enum.KeyCode.F
	np.HoldDuration = 0 np.MaxActivationDistance = 12 np.RequiresLineOfSight = false np.UIOffset = Vector2.new(0, 70) np.Parent = stand
	x += s.w
end
x += 10
-- zone signs: one big sign above the first boss of every group (ZONE 1 .. ZONE 7, SPECIALS), in studs, high enough to read from far down the line
local signF = Instance.new("Folder") signF.Name = "Signs" signF.Parent = root
for _, gk in ipairs(groupOrder) do
	local g = groupStart[gk]
	local a = anchorPart("Sign_" .. gk, CFrame.new(g.x + 8, FLOOR_TOP + 34, Z0), Vector3.new(1, 1, 1), signF)
	local gui = WorldLabel.new({ adornee = a, name = "Zone", studsW = 22, studsH = 6, offset = Vector3.new(0, 0, 0) })
	textLabel(gui, "Title", g.title, gk == "z7" and C.flashYellow or (gk == "sp" and C.flashYellow or C.plateBlue), (gk == "z7" or gk == "sp") and C.ink or C.white)
	gui:SetAttribute("StudsW", 22) gui:SetAttribute("StudsH", 6)
end
-- dummies
for _, kind in ipairs({ "R15", "R6" }) do
	local rig = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType[kind])
	rig.Name = kind
	local hum = rig:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	rig.HumanoidRootPart.Anchored = true
	local cx = x + DUM_W / 2
	rig:PivotTo(CFrame.new(cx, FLOOR_TOP + (rig:GetExtentsSize().Y / 2) + 0.05, Z0) * FACE)
	-- stand the feet on the floor
	local cf, sz = rig:GetBoundingBox()
	rig:PivotTo(rig:GetPivot() + Vector3.new(0, FLOOR_TOP - (cf.Y - sz.Y / 2), 0))
	rig.Parent = dumF
	makePlate(kind, kind == "R15" and "R15 Avatar" or "R6 Avatar", cx, Z0, 12, rig:GetExtentsSize().Y + 4)
	x += DUM_W
end
local line1 = x

-- floor and pads
local fx0, fx1, fz0, fz1 = line0 - 20, line1 + 20, Z0 - 25, Z0 + 70
local floor = Instance.new("Part") floor.Name = "Floor" floor.Anchored = true
floor.Size = Vector3.new(fx1 - fx0, 2, fz1 - fz0) floor.Position = Vector3.new((fx0 + fx1) / 2, FLOOR_TOP - 1, (fz0 + fz1) / 2)
floor.Color = C.laneGrey StudLook.apply(floor) floor.Parent = root
-- A pad (M75-LAB): a 8 x 0.4 x 8 stud plate on a slightly larger dark base, a stud-sized sign, and the attribute LabTarget (the name of the part to land on): the guard
-- script moves anyone who STEPS on it (Touched, server side; no prompt). The plate sinks 0.05 into the floor so no face is coplanar with it. Landing spots are 12+ studs off.
local function pad(name, cx, y, z, title, target)
	local base = Instance.new("Part") base.Name = name .. "Base" base.Anchored = true base.CanCollide = false base.CanTouch = false
	base.Size = Vector3.new(10, 0.3, 10) base.Position = Vector3.new(cx, y + 0.12, z) base.Color = C.ink StudLook.apply(base) base.Parent = root
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = true p.Size = Vector3.new(8, 0.4, 8) p.Position = Vector3.new(cx, y + 0.15, z)
	p.Color = C.arrowYellow StudLook.apply(p) p:SetAttribute("LabTarget", target) p.Parent = root
	local g = WorldLabel.new({ adornee = p, name = "Sign", studsW = 12, studsH = 3, offset = Vector3.new(0, 5, 0) })
	textLabel(g, "Title", title, C.plateBlue, C.white)
	g:SetAttribute("StudsW", 12) g:SetAttribute("StudsH", 3)
	return p
end
-- the lab's arrival: in front of zone 1 (the line's start); the return pad and the two jump pads sit 14+ studs apart, the landing spots are on the line side of them
local AZ = Z0 + 45
local function spot(name, cx) return anchorPart(name, CFrame.new(cx, FLOOR_TOP + 0.4, AZ - 16), Vector3.new(1, 1, 1), root) end
local ls = spot("LineSpawn", line0 + 14)
pad("ReturnPad", line0 + 42, FLOOR_TOP, AZ, "BACK TO THE HUB", "HomeSpawn")
if groupStart.z7 then
	spot("Spawn_z7", groupStart.z7.x + 14)
	pad("JumpZ7", line0 + 68, FLOOR_TOP, AZ, "TO ZONE 7", "Spawn_z7")
end
if groupStart.sp then
	spot("Spawn_sp", groupStart.sp.x + 14)
	pad("JumpSp", line0 + 94, FLOOR_TOP, AZ, "TO THE SPECIALS", "Spawn_sp")
end

-- The hub pad: "in the middle somewhere ... on the floor, clearly marked". Searched around the hub's spawn, nearest first (16..60 studs out, every 15 degrees): the spot
-- is flat floor (five rays at the same height), with nothing but floor in a 12 x 4 x 12 box above it, and the pad plate clear of the spawn (the return lands on the spawn, 14+ studs off).
local sp = workspace:FindFirstChild("SpawnLocation")
local hx, hy, hz = sp and sp.Position.X or 206, sp and (sp.Position.Y - sp.Size.Y / 2) or 0, sp and sp.Position.Z or 112
anchorPart("HomeSpawn", CFrame.new(hx, hy + 1, hz), Vector3.new(1, 1, 1), root)
local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = { root }
local function floorAt(px, pz)
	local r = workspace:Raycast(Vector3.new(px, hy + 40, pz), Vector3.new(0, -80, 0), rp)
	return r and r.Position.Y, r and r.Instance
end
local GOX, GOY, GOZ
for r = 16, 60, 4 do
	for ang = 0, 345, 15 do
		local px, pz = hx + r * math.cos(math.rad(ang)), hz + r * math.sin(math.rad(ang))
		local y0 = floorAt(px, pz)
		if y0 and math.abs(y0 - hy) < 1 then
			local flat = true
			for _, o in ipairs({ { 5, 5 }, { -5, 5 }, { 5, -5 }, { -5, -5 } }) do
				local y1 = floorAt(px + o[1], pz + o[2])
				if not y1 or math.abs(y1 - y0) > 0.05 then flat = false end
			end
			if flat then
				local clear = true
				for _, part in ipairs(workspace:GetPartBoundsInBox(CFrame.new(px, y0 + 2.4, pz), Vector3.new(12, 4, 12), (function() local q = OverlapParams.new() q.FilterType = Enum.RaycastFilterType.Exclude q.FilterDescendantsInstances = { root } return q end)())) do
					if part ~= workspace.Terrain and part.CanCollide and part.Position.Y > y0 + 0.2 then clear = false break end
					if part.Name:match("^Path") or part.Name == "Track" or part.Name == "Driveway" then clear = false break end
				end
				if clear then GOX, GOY, GOZ = px, y0, pz break end
			end
		end
	end
	if GOX then break end
end
check("a flat, clear spot for the hub pad was found around the spawn", GOX ~= nil)
if GOX then pad("GoPad", GOX, GOY, GOZ, "BOSS LAB", "LineSpawn") end

-- scripts
local function mkScript(cls, name, file, parent)
	local s = Instance.new(cls) s.Name = name
	-- The runtime copies drop the place-guard first line: it is for build scripts, and on a client it ran before the workspace
	-- attribute had replicated and killed the launcher (found at M2-32, plates stuck on "starting..."). They gate on IsStudio instead.
	local text = HttpService:GetAsync(BASE .. file, true)
	local nl = text:find("\n", 1, true)
	-- M6-SEC L1: only ever drop the place-guard line; a file that starts with anything else is not installed
	assert(nl and text:sub(1, nl - 1):gsub("\r$", "") == 'if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end',
		"BuildReviewLine: " .. file .. " does not start with the place-guard line; refusing to install it")
	s.Source = text:sub(nl + 1)
	s.Parent = parent
	return s
end
local mod = mkScript("ModuleScript", "HFB_ReviewLineDriver", "Driver.lua", SPS)
local ls2 = mkScript("LocalScript", "HFB_ReviewLine", "Launcher.lua", SPS)
local gs = mkScript("Script", "HFB_ReviewLineGuard", "Guard.lua", SSS)
root.Parent = workspace

-- checks
print(("BuildReviewLine: the lab is at Z %d, floor top Y %d, x %.0f..%.0f; LineSpawn at (%.1f, %.1f, %.1f); the BOSS LAB pad at (%.1f, %.2f, %.1f) in the hub; command bar: game.Players.LocalPlayer.Character:PivotTo(workspace.ReviewLine.LineSpawn.CFrame + Vector3.new(0, 4, 0))"):format(Z0, FLOOR_TOP, line0, line1, ls.Position.X, ls.Position.Y, ls.Position.Z, GOX or 0, GOY or 0, GOZ or 0))
check("review line root is a Persistent Model (M2-34)", root:IsA("Model") and root.ModelStreamingMode == Enum.ModelStreamingMode.Persistent)
check("floor clear of the play area", fz1 < 0 and floor.Position.Y > 50)
-- nothing of the map (any zone, lane, plot, FlagWorld piece) overlaps the lab's volume: the floor's footprint, from 10 below to 80 above, plus 10 studs round
local lop = OverlapParams.new() lop.FilterType = Enum.RaycastFilterType.Exclude lop.FilterDescendantsInstances = { root }
local fp = workspace:GetPartBoundsInBox(CFrame.new((fx0 + fx1) / 2, FLOOR_TOP + 35, (fz0 + fz1) / 2), Vector3.new(fx1 - fx0 + 20, 90, fz1 - fz0 + 20), lop)
local inLab = 0 for _, p in ipairs(fp) do if p ~= workspace.Terrain then inLab += 1 end end
check("no part of the map inside the lab's volume (floor footprint + 10, Y -10..+80)", inLab == 0, inLab .. " parts")
if GOX then
	local ov = workspace:GetPartBoundsInBox(CFrame.new(GOX, GOY + 2.4, GOZ), Vector3.new(10, 4, 10), lop)
	local others = 0 for _, p in ipairs(ov) do if p ~= workspace.Terrain and p.CanCollide and p.Position.Y > GOY + 0.2 then others += 1 end end
	check("hub pad: nothing solid stands on it (box 10 x 4 x 10 above the floor)", others == 0, others .. " parts overlap")
	check("hub pad is 14+ studs from the spawn (the return lands there)", (Vector3.new(GOX, 0, GOZ) - Vector3.new(hx, 0, hz)).Magnitude >= 14)
	check("hub pad has no ProximityPrompt (stepping on it does it) and carries its LabTarget", root.GoPad:FindFirstChildOfClass("ProximityPrompt") == nil and root.GoPad:GetAttribute("LabTarget") == "LineSpawn")
end
check("every pad target exists", (function() for _, d in ipairs(root:GetChildren()) do local t = d:GetAttribute("LabTarget") if t and not root:FindFirstChild(t, true) then return false end end return true end)())
check("a zone sign per group (zones in the line + SPECIALS)", #signF:GetChildren() == #groupOrder and #groupOrder >= 2, #groupOrder .. " groups")
-- M6-SEC L1 (team/audits/m6-security.md): on a live server the guard purges the line FIRST, whatever the place marker says. The
-- installed Source runs in a sandbox: no HussForBosses marker, RunService:IsStudio() false. It must destroy ReviewLine, both client
-- scripts and itself, and not error. (`Workspace.HussForBosses` is never read by the installed copy: mkScript drops the guard line.)
local function liveRun(src)
	local fn, cerr = loadstring(src)
	if not fn then return false, {}, "compile: " .. tostring(cerr) end
	local destroyed = {}
	local function obj(n) return { Name = n, Destroy = function() table.insert(destroyed, n) end } end
	local ws = { GetAttribute = function() return nil end, FindFirstChild = function(_, n) return if n == "ReviewLine" then obj(n) else nil end, WaitForChild = function() return nil end }
	local sps = { FindFirstChild = function(_, n) return obj(n) end }
	local fakeGame = { GetService = function(_, n) return if n == "RunService" then { IsStudio = function() return false end } else {} end, StarterPlayer = { StarterPlayerScripts = sps } }
	setfenv(fn, setmetatable({ workspace = ws, game = fakeGame, script = obj("script") }, { __index = getfenv(1) }))
	local ok, err = pcall(fn)
	return ok, destroyed, err
end
local okL, gone, errL = liveRun(gs.Source)
local want = { ReviewLine = true, HFB_ReviewLine = true, HFB_ReviewLineDriver = true, script = true }
local n = 0
for _, g in ipairs(gone) do if want[g] then n += 1 end end
check("M6-SEC L1 the installed guard on a live server with NO place marker: purges ReviewLine, both client scripts and itself, no error", okL and n == 4, ("ok=%s destroyed=%s err=%s"):format(tostring(okL), table.concat(gone, ","), tostring(errL)))
check("M6-SEC L1 the installed guard never reads the place marker (no HussForBosses in its Source)", not gs.Source:find("HussForBosses", 1, true))
for _, s in ipairs(slots) do
	local cf, sz = s.m:GetBoundingBox()
	check(s.name .. " feet on floor", math.abs((cf.Y - sz.Y / 2) - FLOOR_TOP) < 0.1, ("%.3f"):format(cf.Y - sz.Y / 2 - FLOOR_TOP))
end
check("a Stand with a hold and a next prompt per boss", #standF:GetChildren() == #slots and standF:FindFirstChildOfClass("Part"):FindFirstChild("HoldPrompt") ~= nil)
local hasStand = {}
for _, st in ipairs(standF:GetChildren()) do hasStand[st.Name] = true end
local noStand = {}
for id in pairs(wantIds) do if not hasStand["Stand_Boss_" .. id] then table.insert(noStand, id) end end
check("every boss id has a stand", #noStand == 0, table.concat(noStand, ", "))
print(("BuildReviewLine: line x %.1f..%.1f, %d bosses, 2 dummies, %d failed"):format(line0, line1, #slots, fails))
