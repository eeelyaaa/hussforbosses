if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- LoadedParts (M6-B-Z3 / Z4, builder, 2026-11-30): how many BaseParts a client has loaded (StreamingEnabled, as shipped) when it stands in the middle of a zone's room (u 100, on the lane axis),
-- counted by folder, 15 s after the character was put there. A CLIENT probe for play mode, installed in EDIT mode as the LocalScript StarterPlayer.StarterPlayerScripts.HFB_LoadProbe
-- (guard line stripped) and removed after the run: Studio only. Workspace attribute LoadProbe = "3,4" (zone numbers, in order; cleared by the probe) runs it once.
-- The character is teleported, not walked (PerfHub walked: zone 3 mid read 7,045..7,058 there, stream-out of the far hub having happened), so the hub and plots may still be fully loaded: the
-- line says which folders hold what. Reports Profile.TestReport "loaded_z<n>" { rows = { { id, ok, detail } } }; ok is parts <= 6000 (the plan's line at one place).
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local Config = require(RS.Shared:WaitForChild("Config"))
local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local function parts(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end
local function measure(n)
	local G = Config.Zones.gateZ
	local pos = Vector3.new(206, 0.5, G(n) + 100)
	if n == 0 then pos = Vector3.new(206, 0.5, 232) end -- M6-B-SKY: 0 = the hub gate view (206, 14, 232) looking at (206, 8, 125), the PERF-H spot
	local ch = lp.Character or lp.CharacterAdded:Wait()
	local r = ch:WaitForChild("HumanoidRootPart", 20)
	if r then r.Anchored = true r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end
	task.spawn(pcall, function() lp:RequestStreamAroundAsync(pos, 5) end)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(pos + Vector3.new(0, 8, 0), pos + Vector3.new(0, 10, 160))
	if n == 0 then cam.CFrame = CFrame.lookAt(Vector3.new(206, 14, 232), Vector3.new(206, 8, 125)) end
	task.wait(15)
	local by = {}
	local total = 0
	for _, ch2 in ipairs(workspace:GetChildren()) do
		local c = parts(ch2) + (ch2:IsA("BasePart") and 1 or 0)
		if c > 0 then by[ch2.Name] = c total += c end
	end
	local z = workspace:FindFirstChild("Zones")
	local zs = {}
	if z then for _, zf in ipairs(z:GetChildren()) do local reg = zf:FindFirstChild("Region") table.insert(zs, zf.Name .. "=" .. (reg and parts(reg) or 0)) end end
	table.sort(zs)
	local names = {}
	for k, v in pairs(by) do if v >= 50 then table.insert(names, k .. " " .. v) end end
	table.sort(names)
	local rows = { { "loaded_z" .. n, total <= 6000, ("%d parts; %s"):format(total, table.concat(names, ", ")):sub(1, 150) }, { "regions", true, table.concat(zs, " "):sub(1, 120) } }
	local ok, json = pcall(HttpService.JSONEncode, HttpService, { rows = rows })
	if ok then Net.get("Profile", "TestReport"):FireServer({ name = "loaded_z" .. n, json = json:sub(1, 1000) }) end
	print("LoadProbe " .. (ok and json or "encode failed"))
end
local function run()
	for s in tostring(workspace:GetAttribute("LoadProbe")):gmatch("%d+") do measure(tonumber(s)) end
	workspace:SetAttribute("LoadProbe", nil)
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if r then r.Anchored = false end
	cam.CameraType = Enum.CameraType.Custom
end
workspace:GetAttributeChangedSignal("LoadProbe"):Connect(function() if workspace:GetAttribute("LoadProbe") ~= nil then task.spawn(run) end end)
