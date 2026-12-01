if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Client probe for the photo helper check (studio/checks/PhotoMode.lua installs it as StarterPlayerScripts.HFB_PhotoProbe; the check removes it).
-- Waits for the player attribute HFB_ProbeAsk = "<shot>:<variant>:<n>", switches the helper to that variant, lets frames pass, then measures the real camera
-- (WorldToViewportPoint of every subject the helper named) and sends it as Profile.TestReport photo_<shot>_<variant> (JSON under 1 KB).
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local CollectionService = game:GetService("CollectionService")
local PPS = game:GetService("ProximityPromptService")
local lp = Players.LocalPlayer
local PhotoMode = require(script.Parent:WaitForChild("HFB_PhotoMode"))
local Net = require(RS.Shared:WaitForChild("Net"))
local cam = workspace.CurrentCamera

-- the LTM of the character as the renderer will see it: after every Camera-priority step and the helper's Last step
local ltmMax = 0
RunService:BindToRenderStep("HFB_PhotoProbeLtm", Enum.RenderPriority.Last.Value + 1, function()
	local c = lp.Character
	if not c then return end
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") and d.LocalTransparencyModifier > ltmMax then ltmMax = d.LocalTransparencyModifier end
	end
end)

local function frames(n: number) for _ = 1, n do RunService.RenderStepped:Wait() end end

local function measure(shot: string, v: number)
	local tw = os.clock()
	while not PhotoMode.api and os.clock() - tw < 30 do task.wait(0.2) end
	local S = PhotoMode.state
	local api = PhotoMode.api
	api.setVariant(v)
	S.nudge = 0
	frames(8)
	ltmMax = 0
	frames(6)
	local vp = cam.ViewportSize
	local SAFE = PhotoMode.SAFE
	local out = { s = shot, v = v, vp = { math.floor(vp.X), math.floor(vp.Y) }, ready = S.ready, n = #S.subjects, bad = {}, pos = {} }
	local guis = 0
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	for _, g in ipairs(pg:GetChildren()) do if g:IsA("ScreenGui") and g.Enabled then guis += 1 end end
	out.guis = guis
	if shot == "bagpower" or workspace:GetAttribute("HFB_PhotoHud") == true then
		-- HUD mode: which guis are on, what the HUD shows, whether the Huss button sits inside the safe box, whether the hold bar showed during the sampled seconds
		local names = {}
		for _, g in ipairs(pg:GetChildren()) do if g:IsA("ScreenGui") and g.Enabled then table.insert(names, g.Name) end end
		out.guiNames = table.concat(names, ",")
		local hud = pg:FindFirstChild("HussHud")
		local counters = hud and hud:FindFirstChild("Counters", true)
		local root = counters and counters.Parent
		local function shown(o) return o ~= nil and o:IsA("GuiObject") and o.Visible and o.AbsoluteSize.X > 4 and o.AbsoluteSize.Y > 4 end
		out.counters = shown(counters)
		local huss = root and root:FindFirstChild("HussButton")
		out.huss = shown(huss)
		out.hussIn = huss ~= nil and (huss.AbsolutePosition.X + huss.AbsoluteSize.X) <= SAFE.x1 * vp.X + 2
		local tiles = {}
		for _, n in ipairs({ "Tiles", "TilesR", "TilesS", "Toasts", "Screens", "Prompts", "EventSlot" }) do
			local t = root and root:FindFirstChild(n)
			if t and t:IsA("GuiObject") and t.Visible then table.insert(tiles, n) end
		end
		out.tilesOn = table.concat(tiles, ",")
		local seen = false
		local t0 = os.clock()
		while os.clock() - t0 < 6 and not seen do
			local bar = huss and huss:FindFirstChild("HussBar")
			if bar and bar:IsA("GuiObject") and bar.Visible then seen = true end
			RunService.RenderStepped:Wait()
		end
		out.bar = seen
		local pp = counters and counters:FindFirstChild("PowerPlate", true)
		local tl = pp and pp:FindFirstChildWhichIsA("TextLabel", true)
		out.powerText = tl and tl.Text or "?"
	end
	out.core = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.All) -- true if every core gui is on; the helper turns them off
	out.prompts = PPS.Enabled
	out.ltm = ltmMax
	out.camOk = S.cf ~= nil and (cam.CFrame.Position - S.cf.Position).Magnitude < 0.05 and cam.CameraType == Enum.CameraType.Scriptable
	out.fov = cam.FieldOfView
	for _, sub in ipairs(S.subjects) do
		local p, onScreen = cam:WorldToViewportPoint(sub.point)
		local nx, ny = p.X / vp.X, p.Y / vp.Y
		local inside = onScreen and p.Z > 0 and nx >= SAFE.x0 and nx <= SAFE.x1 and ny >= SAFE.y0 and ny <= SAFE.y1
		table.insert(out.pos, ("%s %.2f,%.2f"):format(sub.name, nx, ny))
		if not inside and sub.kind ~= "soft" then table.insert(out.bad, sub.name) end
	end
	-- facing: the avatar toward its target (bag / boss), or toward the camera for the base
	local c = lp.Character
	local hrp = c and c:FindFirstChild("HumanoidRootPart")
	if hrp then
		local target
		if shot == "base" then target = cam.CFrame.Position
		elseif shot == "punch" or shot == "bagpower" then for _, sub in ipairs(S.subjects) do if sub.kind == "bag" then target = sub.point end end
		elseif shot == "fight" or shot == "icon" then for _, sub in ipairs(S.subjects) do if sub.kind == "boss" then target = sub.point end end end
		if target then
			local a = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z).Unit
			local b = Vector3.new(target.X - hrp.Position.X, 0, target.Z - hrp.Position.Z).Unit
			out.face = math.floor(math.deg(math.acos(math.clamp(a:Dot(b), -1, 1))) * 10) / 10
		end
	end
	out.dist = math.floor((S.dist or 0) * 10) / 10
	local head = c and c:FindFirstChild("Head")
	out.faceDecal = head ~= nil and head:FindFirstChildWhichIsA("Decal") ~= nil or head:FindFirstChildWhichIsA("FaceControls") ~= nil
	local kids = {} if head then for _, k in ipairs(head:GetChildren()) do table.insert(kids, k.ClassName .. ":" .. k.Name) end end out.headKids = table.concat(kids, ",")
	local json = HttpService:JSONEncode(out)
	Net.get("Profile", "TestReport"):FireServer({ name = ("photo_%s_%d"):format(shot, v), json = json:sub(1, 1000) })
end

-- flythrough: restart the path, let it run its full length, report the stats the client collected (speed, roll, loaded parts near the camera)
local function measureFly(v: number)
	local tw = os.clock()
	while not PhotoMode.api and os.clock() - tw < 30 do task.wait(0.2) end
	local S = PhotoMode.state
	local api = PhotoMode.api
	api.setVariant(v)
	frames(3)
	api.restart()
	frames(3)
	local T = (S.fly and S.fly.T) or 12
	local t0 = os.clock()
	while os.clock() - t0 < T + 1.5 do task.wait(0.1) end
	local F = S.fly
	local out = { s = "flythrough", v = v }
	if not F then
		out.err = "no stats"
	else
		local sp = F.speeds
		local mid = {}
		local n = #sp
		for i = math.floor(n * 0.2) + 1, math.floor(n * 0.8) do table.insert(mid, sp[i]) end
		table.sort(mid)
		local function q(a: number): number return mid[math.clamp(math.floor(#mid * a) + 1, 1, math.max(#mid, 1))] or 0 end
		local mx = 0
		for _, x in ipairs(sp) do mx = math.max(mx, x) end
		out.T = F.T
		out.doneAt = F.doneAt and math.floor(F.doneAt * 100) / 100 or -1
		out.n = n
		out.med, out.p5, out.p95, out.max = math.floor(q(0.5)), math.floor(q(0.05)), math.floor(q(0.95)), math.floor(mx)
		out.roll = math.floor(F.rollMax * 10000) / 10000
		out.minParts, out.minT, out.minZ = F.minParts, math.floor(F.minAtT * 10) / 10, math.floor(F.minAtZ)
		out.eyeMinY = math.floor(F.eyeMinY * 10) / 10
		local ps = {}
		for _, p in ipairs(F.parts) do table.insert(ps, ("%s:%d:%d"):format(tostring(p[1]), p[2], p[3])) end
		out.parts = table.concat(ps, ";")
	end
	local json = HttpService:JSONEncode(out)
	Net.get("Profile", "TestReport"):FireServer({ name = ("photo_flythrough_%d"):format(v), json = json:sub(1, 1000) })
end

-- bosses: restart the timeline, wait for the ten cuts and the end, report one compact row per creature
local function measureBosses(v: number)
	local tw = os.clock()
	while not PhotoMode.api and os.clock() - tw < 30 do task.wait(0.2) end
	local S = PhotoMode.state
	local api = PhotoMode.api
	api.setVariant(v)
	frames(3)
	api.restart()
	local beat = tonumber(workspace:GetAttribute("HFB_PhotoBeat")) or 0.93
	local t0 = os.clock()
	while os.clock() - t0 < beat * 10 + 9 and S.bossesDoneAt == nil do task.wait(0.1) end
	task.wait(0.5)
	local out = { s = "bosses", v = v, doneAt = S.bossesDoneAt and math.floor(S.bossesDoneAt * 100) / 100 or -1, rows = {} }
	for i = 1, 10 do
		local r = S.bossRows and S.bossRows[i]
		table.insert(out.rows, r and ("%s|%d|%d|%d|%d|%d|%d|%s|%s"):format(r.id, r.inside and 1 or 0, math.floor(r.worst * 1000), r.playing and 1 or 0, r.tagged and 1 or 0, r.parts, r.dist, tostring(r.move), tostring(r.h)) or ("missing" .. i))
	end
	local f = workspace:FindFirstChild("HFB_PhotoBosses")
	out.left = f and #f:GetDescendants() or 0
	local tagged = 0
	for _, t in ipairs({ "HFB_Boss", "HFB_Hazard", "HFB_Spot" }) do
		for _, o in ipairs(CollectionService:GetTagged(t)) do if o:IsDescendantOf(workspace) and o.Name:find("PhotoBoss", 1, true) then tagged += 1 end end
	end
	out.tagged = tagged
	out.dof = game:GetService("Lighting"):FindFirstChild("HFB_PhotoDof") ~= nil
	local json = HttpService:JSONEncode(out)
	Net.get("Profile", "TestReport"):FireServer({ name = ("photo_bosses_%d"):format(v), json = json:sub(1, 1000) })
end

local lastAsk = nil
local function onAsk()
	local ask = lp:GetAttribute("HFB_ProbeAsk")
	if typeof(ask) ~= "string" or ask == lastAsk then return end
	lastAsk = ask
	local shot, v = ask:match("^(%a+):(%d):")
	if shot == "flythrough" then task.spawn(measureFly, tonumber(v))
	elseif shot == "bosses" then task.spawn(measureBosses, tonumber(v))
	elseif shot and v then task.spawn(measure, shot, tonumber(v)) end
end
lp:GetAttributeChangedSignal("HFB_ProbeAsk"):Connect(onAsk)
onAsk()
print("PhotoProbe: ready")
-- the client console is not visible to the MCP: forward the helper's "Photo:" lines and every client script error to the server log (Profile.TestReport)
local n = 0
local function fwd(text: string)
	n += 1
	if n > 40 then return end
	Net.get("Profile", "TestReport"):FireServer({ name = "photo_log" .. n, json = HttpService:JSONEncode({ t = text:sub(1, 400) }) })
end
game:GetService("LogService").MessageOut:Connect(function(m, t)
	if m:sub(1, 6) == "Photo:" or t == Enum.MessageType.MessageError then task.delay(0.05 * n, fwd, m) end
end)
fwd("probe up")
for _, e in ipairs(game:GetService("LogService"):GetLogHistory()) do
	if e.message:sub(1, 6) == "Photo:" or e.messageType == Enum.MessageType.MessageError then fwd(e.message) end
end
