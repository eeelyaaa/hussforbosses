if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6 PERF-H (performance-optimizer, 2026-11-30): what drives the shadow draw calls in the hub (plot5 read 149-152 and the hub centre
-- 55 at Studio QualityLevel 5 against the 120 budget; M5's hub centre was 10-21). Suspect: the six lawn canopies that both sway
-- (HFB_AmbSway) and CastShadow, so the shadow map is redrawn while they move. Installed like PerfHub (ReplicatedFirst.HFB_PerfProbe,
-- Perf136Srv listens). At each spot, 8 s windows, all on THIS CLIENT only:
--   built        as built, Ambient running (desktop: lights on)
--   still        Ambient's Reduced motion override on (every piece back at its built pose, nothing moves)
--   canopyOff    motion back on, the six swaying canopies CastShadow false
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local RS = game:GetService("ReplicatedStorage")
local CS = game:GetService("CollectionService")
if not RunService:IsStudio() then return end
local ev = RS:WaitForChild("PerfProbe", 60)
local function send(line) if ev then ev:FireServer(line) end end
local lp = Players.LocalPlayer
local s = { n = 0, sh = 0, shMax = 0, dc = 0, tri = 0, dt = 0 }
RunService.RenderStepped:Connect(function(dt)
	s.n += 1 s.dt += dt
	local sh = Stats.ShadowsDrawcallCount
	s.sh += sh if sh > s.shMax then s.shMax = sh end
	s.dc += Stats.SceneDrawcallCount s.tri += Stats.SceneTriangleCount
end)
local function window(name, extra)
	s = { n = 0, sh = 0, shMax = 0, dc = 0, tri = 0, dt = 0 }
	task.wait(8)
	send(("SHADOW %s frames=%d meanMs=%.2f shadow=%.0f/max%d draw=%.0f tri=%.0f %s"):format(name, s.n, s.dt / s.n * 1000, s.sh / s.n, s.shMax, s.dc / s.n, s.tri / s.n, extra or ""))
end
local Amb = require(lp:WaitForChild("PlayerScripts"):WaitForChild("Controllers"):WaitForChild("Ambient"))
local canopies = {}
for _, i in ipairs(CS:GetTagged("HFB_AmbSway")) do
	if i:IsA("BasePart") and i.CastShadow then table.insert(canopies, i) end
end
task.wait(10)
send("START perfhubshadow2 canopies=" .. #canopies)
send("HOOK TutorialStep=0")
workspace:SetAttribute("HFB_FxQuality", 1)
local ch = lp.Character or lp.CharacterAdded:Wait()
local r = ch:WaitForChild("HumanoidRootPart", 20)
local cam = workspace.CurrentCamera
-- run 3: steady state at plot5, then casters off by top-level group (wait 4 s after each toggle so the shadow map settles)
local function off(name)
	local n = 0
	local root = workspace:FindFirstChild(name)
	for _, d in ipairs(root and root:GetDescendants() or {}) do
		if d:IsA("BasePart") and d.CastShadow then d.CastShadow = false n += 1 end
	end
	return n
end
local sp = { "plot5", Vector3.new(228, 0.5, 104), Vector3.new(240, 6, 60) }
r.Anchored = true r.CFrame = CFrame.new(sp[2] + Vector3.new(0, 3, 0))
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 70
cam.CFrame = CFrame.lookAt(sp[2] + Vector3.new(0, 8, 0), sp[3])
task.wait(8)
window("plot5_built")
for _, g in ipairs({ "ReviewLine", "Skyline", "Zones", "Hub", "Plots" }) do
	local n = off(g)
	task.wait(4)
	window("plot5_" .. g .. "Off", "n=" .. n)
end
for _, c in ipairs(canopies) do c.CastShadow = true end
Amb._override.reduced = nil
workspace:SetAttribute("HFB_FxQuality", nil)
send("DONE")
