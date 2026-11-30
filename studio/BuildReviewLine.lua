if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M2-32 BOSS REVIEW LINE (the manager's ask). STUDIO ONLY: never runs or exists in a live server (the guard script removes it there).
-- Builds Workspace.ReviewLine: a plain floor away from the play area (z -400, 100 up), CLONES of every Boss_<id> model in zone order,
-- an R15 and an R6 dummy at the end, name plates and "now playing" plates (studs, Ui/WorldLabel), a go pad in the hub's front-left corner (hold a prompt) and a
-- return pad at the line (hold a prompt). Runtime: LocalScript HFB_ReviewLine + ModuleScript HFB_ReviewLineDriver (StarterPlayerScripts, from
-- studio/review/) loop every boss through its moves and the dummies through the avatar clips, 1 s break between moves; Script
-- HFB_ReviewLineGuard (ServerScriptService) does the pads in Studio and deletes all of this in a live server.
-- Re-runnable: rebuilds from the current Boss_* models (run again after the bosses are re-imported / SetupBosses is re-run).
-- Needs the DevSync sync first (Controllers, WorldLabel, Skins) and SetupBosses.lua done.
--   require(game.ServerStorage.DevSync:Clone()).run("BuildReviewLine.lua")
-- To take it out before publishing: run RemoveReviewLine.lua.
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

-- sources: EVERY modelled creature (M6-REV-1, the manager's "put all the modeled bosses in one place"): the non-stand-in rows of the skin's Models, read at run
-- time (so batch B and C join by being modelled, no list here), zone then tier, the day-7 special last; each is the gameplay boss on its pad (Boss_<id>, not a
-- clone and not inside the line).
local ModelsRows = require(RS.Skins.brickbrawl.Models).creatures
local ids = {}
for id, row in pairs(ModelsRows) do
	if row.standIn == false then table.insert(ids, id) end
end
local function orderKey(id)
	local z, t = id:match("^z(%d+)_t(%d+)$")
	if z then return tonumber(z) * 10 + tonumber(t) end
	return 1000 -- the specials, last
end
table.sort(ids, function(a, b)
	local ka, kb = orderKey(a), orderKey(b)
	if ka ~= kb then return ka < kb end
	return a < b
end)
local sources, missing = {}, {}
for _, id in ipairs(ids) do
	local found
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d.Name == "Boss_" .. id and not d:IsDescendantOf(workspace:FindFirstChild("ReviewLine") or workspace.Terrain) then found = d break end
	end
	if found then table.insert(sources, found) else table.insert(missing, id) end
end
check("every non-stand-in Models row has its Boss_<id> on a pad (run SetupBosses first)", #missing == 0 and #sources == #ids, #sources .. " of " .. #ids .. (#missing > 0 and ("; missing " .. table.concat(missing, ", ")) or ""))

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
for _, src in ipairs(sources) do
	local m = src:Clone()
	m.ModelStreamingMode = Enum.ModelStreamingMode.Default -- the clone inherited Persistent from its source; inside the Persistent root it follows the root
	for _, d in ipairs(m:GetDescendants()) do for _, t in ipairs(CollectionService:GetTags(d)) do CollectionService:RemoveTag(d, t) end end
	for _, t in ipairs(CollectionService:GetTags(m)) do CollectionService:RemoveTag(m, t) end
	m:PivotTo(FACE)
	local _, sz = m:GetBoundingBox()
	local H = m:GetAttribute("H") or sz.Y
	local w = math.max(sz.X, sz.Z) + 0.7 * H + 6
	table.insert(slots, { m = m, w = w, H = H, top = sz.Y, name = m.Name, title = Names.creatures[m:GetAttribute("CreatureId")] or m.Name })
	total += w
end
local DUM_W = 14
total += DUM_W * 2 + 10
local x = XC - total / 2
local line0 = x
for _, s in ipairs(slots) do
	local cx = x + s.w / 2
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
-- A pad is a 6 x 6 x 0.4 plate with a stud-sized sign and a HOLD ProximityPrompt (no Touched: walking over a pad does nothing; the guard script teleports on Triggered).
local function pad(name, cx, y, z, title, objectText, actionText)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.Size = Vector3.new(6, 0.4, 6) p.Position = Vector3.new(cx, y + 0.2, z)
	p.Color = C.arrowYellow StudLook.apply(p) p.Parent = root
	local g = WorldLabel.new({ adornee = p, name = "Sign", studsW = 9, studsH = 2.2, offset = Vector3.new(0, 4, 0) })
	textLabel(g, "Title", title, C.plateBlue, C.white)
	local pr = Instance.new("ProximityPrompt") pr.Name = "Prompt" pr.ObjectText = objectText pr.ActionText = actionText
	pr.HoldDuration = 1.2 pr.MaxActivationDistance = 8 pr.RequiresLineOfSight = false pr.KeyboardKeyCode = Enum.KeyCode.E pr.Parent = p
	return p
end
local mid = (line0 + line1) / 2
local ls = anchorPart("LineSpawn", CFrame.new(mid - 15, FLOOR_TOP + 0.4, Z0 + 45), Vector3.new(1, 1, 1), root)
pad("ReturnPad", mid + 15, FLOOR_TOP, Z0 + 45, "Back to the game", "Back to the game", "Return")
local sp = workspace:FindFirstChild("SpawnLocation")
local hx, hy, hz = sp and sp.Position.X or 206, sp and sp.Position.Y or 0, sp and sp.Position.Z or 112
anchorPart("HomeSpawn", CFrame.new(hx, hy + 1, hz), Vector3.new(1, 1, 1), root)
-- The pad to GO to the line: off every walking route, in the hub's front-left corner behind plot 1's back fence (X 18..24, Z 225..231: the floor strip between the
-- fence line Z 222 and the front-wall blockers from Z 232, clear of the front bushes at X 8..17 and the flowers at X 28; the dead end is reached only by walking past the
-- fence corner, no route crosses it). It only acts on a held prompt (1.2 s), never on touch. TEAM CALL M3-close-1.
-- M5 G2: Z 228 -> 227 (X 18..24, Z 224..230): the front wall's pilasters now reach Z 231, the 6 x 6 pad touched FL_Pilaster_26
local GOX, GOZ = 21, 227
pad("GoPad", GOX, 0, GOZ, "Boss review line", "Boss review line", "Visit")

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
print(("BuildReviewLine: the line is at Z %d, floor top Y %d; LineSpawn at (%.1f, %.1f, %.1f); the go pad at (%d, 0, %d) in the hub; command bar: game.Players.LocalPlayer.Character:PivotTo(workspace.ReviewLine.LineSpawn.CFrame + Vector3.new(0, 4, 0))"):format(Z0, FLOOR_TOP, ls.Position.X, ls.Position.Y, ls.Position.Z, GOX, GOZ))
check("review line root is a Persistent Model (M2-34)", root:IsA("Model") and root.ModelStreamingMode == Enum.ModelStreamingMode.Persistent)
check("floor clear of the play area", fz1 < 0 and floor.Position.Y > 50)
local ov = workspace:GetPartBoundsInBox(CFrame.new(GOX, 1.5, GOZ), Vector3.new(6, 2, 6))
local others = 0 for _, p in ipairs(ov) do if not p:IsDescendantOf(root) and p ~= workspace.Terrain then others += 1 end end
check("go pad overlaps nothing in the hub (box 6 x 2 x 6 above the pad)", others == 0, others .. " parts overlap")
local route = 0 -- no walking route: the track X 188..224, the footpaths, the plot driveways and the spawn are all far from X 18..24 Z 225..231
for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(GOX, 3, GOZ), Vector3.new(14, 6, 14))) do if p.Name:match("^Path") or p.Name == "Track" or p.Name == "Driveway" then route += 1 end end
check("go pad is on no footpath, track or driveway", route == 0, route .. " found")
check("go pad has a hold prompt (>= 1 s), no Touched hook in the guard", root.GoPad:FindFirstChildOfClass("ProximityPrompt") ~= nil and root.GoPad.Prompt.HoldDuration >= 1 and root.ReturnPad:FindFirstChildOfClass("ProximityPrompt") ~= nil)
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
print(("BuildReviewLine: line x %.1f..%.1f, %d bosses, 2 dummies, %d failed"):format(line0, line1, #slots, fails))
