if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 PERF-1 (scripter-g3, 2026-11-29): parts loaded on this client at the hub, zone 1, zone 3 and zone 6 (the plan's "<= 6,000 at any
-- one place" line), at the place's StreamingTargetRadius. Installed like PerfZones (ReplicatedFirst.HFB_PerfProbe, Perf136Srv listens).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ev = RS:WaitForChild("PerfProbe", 60)
local function send(line) if ev then ev:FireServer(line) end end
local lp = Players.LocalPlayer
local ZC = require(RS:WaitForChild("Shared"):WaitForChild("Config")).Zones
local function count()
	local n, byTop = 0, {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
			local top = d
			while top.Parent and top.Parent ~= workspace do top = top.Parent end
			byTop[top.Name] = (byTop[top.Name] or 0) + 1
		end
	end
	local bits = {}
	for k, v in pairs(byTop) do if v >= 50 then table.insert(bits, k .. "=" .. v) end end
	table.sort(bits)
	return n, table.concat(bits, ",")
end
task.wait(12)
send("STREAM start (the radius is read in edit mode: the client may not read StreamingTargetRadius)")
local places = { { "hub", Vector3.new(206, 3, 130) }, { "z1", Vector3.new(206, 3, ZC.gateZ(1) + 100) }, { "z3", Vector3.new(206, 3, ZC.gateZ(3) + 100) }, { "z6", Vector3.new(206, 3, ZC.gateZ(6) + 100) }, { "hub_back", Vector3.new(206, 3, 130) } }
for _, pl in ipairs(places) do
	local ch = lp.Character or lp.CharacterAdded:Wait()
	local r = ch:WaitForChild("HumanoidRootPart", 20)
	r.Anchored = true
	r.CFrame = CFrame.new(pl[2])
	pcall(function() lp:RequestStreamAroundAsync(pl[2], 8) end)
	task.wait(8)
	local n, bits = count()
	send(("STREAM %s parts=%d | %s"):format(pl[1], n, bits))
end
local ch = lp.Character
if ch and ch:FindFirstChild("HumanoidRootPart") then ch.HumanoidRootPart.Anchored = false end
send("DONE")
