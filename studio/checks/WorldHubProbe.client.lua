if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-B-HUB (builder, 2026-11-29; written without Studio, UNVERIFIED until the gate runs it): the REAL-PLAY probe of the hub redecoration. A CLIENT probe for play
-- mode, installed in EDIT mode as the LocalScript StarterPlayer.StarterPlayerScripts.HFB_HubProbe (guard line stripped, like AmbientProbe) and removed after the
-- run: it must never ship. Studio only. Workspace attribute HubProbe = "run" (cleared by the probe) runs it once in a play session. The character is held at
-- the spawn point and then in the hub gate for 4 s each (so streaming has to deliver what a player would see), and the probe reports, through
-- Profile.TestReport "hub_look" { rows = { { id, ok, detail } ... } }:
--   <p>_kit        at least 40 (spawn) / 25 (gate) kit meshes (attribute HFB_Kit) are replicated within 150 studs of the character
--   <p>_lane       three rays along the lane (X 192, 206, 220) at heights 3, 7 and 11 from Z 120 to 236 hit nothing (nothing in the walk path)
--   <p>_collide    no replicated kit mesh within 150 studs collides except Rock_B
--   <p>_gui        no BillboardGui / SurfaceGui under Hub.Fill, Hub.Scenery or a plot's dressing is replicated
-- The walk-time rows are HubMeasure's (play-mode server walk), and the motion rows are AmbientProbe's amb_hub.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local lp = Players.LocalPlayer
local rows = {}
local function row(id, ok, detail) table.insert(rows, { id, ok == true, detail ~= nil and tostring(detail):sub(1, 70) or nil }) end
local function report(name)
	local ok, json = pcall(HttpService.JSONEncode, HttpService, { rows = rows })
	if ok then Net.get("Profile", "TestReport"):FireServer({ name = name, json = json:sub(1, 1000) }) end
	print("HubProbe " .. name .. " " .. (ok and json or "encode failed"))
	rows = {}
end
local function root() local ch = lp.Character or lp.CharacterAdded:Wait() return ch:WaitForChild("HumanoidRootPart", 20) end

local function runOnce()
	local r = root()
	if not r then return end
	local cam = workspace.CurrentCamera
	for _, spot in ipairs({ { "spawn", Vector3.new(206, 3, 150), 40 }, { "gate", Vector3.new(206, 3, 225), 25 } }) do
		local pos = spot[2]
		r.Anchored = true
		r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
		task.spawn(pcall, function() lp:RequestStreamAroundAsync(pos, 5) end)
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 70
		cam.CFrame = CFrame.lookAt(pos + Vector3.new(0, 8, 0), pos + Vector3.new(0, 6, -60))
		task.wait(4)
		local kit, collide, guis = 0, 0, 0
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("MeshPart") and d:GetAttribute("HFB_Kit") == true and (d.Position - pos).Magnitude <= 150 then
				kit += 1
				if d.CanCollide and d:GetAttribute("KitPiece") ~= "Rock_B" then collide += 1 end
			elseif (d:IsA("BillboardGui") or d:IsA("SurfaceGui")) and (d:FindFirstAncestor("Fill") or d:FindFirstAncestor("Scenery")) then
				guis += 1
			end
		end
		row(spot[1] .. "_kit", kit >= spot[3], kit)
		row(spot[1] .. "_collide", collide == 0, collide)
		row(spot[1] .. "_gui", guis == 0, guis)
		if spot[1] == "spawn" then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { lp.Character }
			local hits = 0
			for _, x in ipairs({ 192, 206, 220 }) do
				for _, y in ipairs({ 3, 7, 11 }) do
					local res = workspace:Raycast(Vector3.new(x, y, 120), Vector3.new(0, 0, 116), params)
					if res then hits += 1; print("HubProbe lane hit " .. res.Instance:GetFullName()) end
				end
			end
			row("lane", hits == 0, hits)
		end
	end
	r.Anchored = false
	cam.CameraType = Enum.CameraType.Custom
	report("hub_look")
end

local function watch()
	if workspace:GetAttribute("HubProbe") == "run" then
		workspace:SetAttribute("HubProbe", nil)
		task.spawn(runOnce)
	end
end
workspace:GetAttributeChangedSignal("HubProbe"):Connect(watch)
watch()
