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
		if not inside then table.insert(out.bad, sub.name) end
	end
	-- facing: the avatar toward its target (bag / boss), or toward the camera for the base
	local c = lp.Character
	local hrp = c and c:FindFirstChild("HumanoidRootPart")
	if hrp then
		local target
		if shot == "base" then target = cam.CFrame.Position
		elseif shot == "punch" then for _, sub in ipairs(S.subjects) do if sub.kind == "bag" then target = sub.point end end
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

local lastAsk = nil
local function onAsk()
	local ask = lp:GetAttribute("HFB_ProbeAsk")
	if typeof(ask) ~= "string" or ask == lastAsk then return end
	lastAsk = ask
	local shot, v = ask:match("^(%a+):(%d):")
	if shot and v then task.spawn(measure, shot, tonumber(v)) end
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
