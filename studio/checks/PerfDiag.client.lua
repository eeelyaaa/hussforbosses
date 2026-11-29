if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 PERF-1 (scripter-g3, 2026-11-29): what drives the triangles in view in a zone. A client probe like PerfZones (Perf136Srv is the
-- listener; installed by hand as ReplicatedFirst.HFB_PerfProbe, removed by Perf136 "remove"). For zones 1 and 5, from 40 studs into
-- the room looking down the lane: the full scene, then one group at a time made Transparency 1 ON THIS CLIENT ONLY (a local change,
-- restored right after): the roaming bosses and the client fx (auras), the zone fills (props, toppers, hangers, niches, bands, floor
-- fill, landmarks), the room walls and floors, the mountains, the skyline. Each window's SceneTriangleCount minus the full one = that
-- group's share. LocalTransparencyModifier did not change the count in the PerfZones run, Transparency is used here.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local RS = game:GetService("ReplicatedStorage")
local ev = RS:WaitForChild("PerfProbe", 60)
local function send(line) if ev then ev:FireServer(line) end end
local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local function stat(k) local ok, v = pcall(function() return (Stats :: any)[k] end) return ok and type(v) == "number" and v or -1 end
local function sample(secs)
	local n, tri, dc, sh = 0, 0, 0, 0
	local t0 = os.clock()
	while os.clock() - t0 < secs do
		RunService.RenderStepped:Wait()
		n += 1
		tri += stat("SceneTriangleCount") dc += stat("SceneDrawcallCount") sh += stat("ShadowsDrawcallCount")
	end
	return tri / n, dc / n, sh / n
end
local Controllers = lp:WaitForChild("PlayerScripts"):WaitForChild("Controllers", 30)
local okB, bv = pcall(require, Controllers:WaitForChild("BossVisuals"))
local ZC = require(RS.Shared.Config).Zones
local function hide(list)
	local held = {}
	for _, root in ipairs(list) do
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("BasePart") and d.Transparency < 1 then table.insert(held, { d, d.Transparency }) d.Transparency = 1 end
			end
		end
	end
	return function() for _, h in ipairs(held) do if h[1].Parent then h[1].Transparency = h[2] end end end, #held
end
task.wait(6)
send("START perfdiag")
for _, z in ipairs({ 1, 5 }) do
	local g = ZC.gateZ(z)
	local pos = Vector3.new(206, 0.5, g + 40)
	local ch = lp.Character or lp.CharacterAdded:Wait()
	local r = ch:WaitForChild("HumanoidRootPart", 20)
	r.Anchored = true
	r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(pos + Vector3.new(0, 8, 0), Vector3.new(206, 10, g + 200))
	task.wait(3)
	local full = sample(2)
	local R = workspace.Zones:FindFirstChild("Z" .. z)
	R = R and R:FindFirstChild("Region")
	local groups = {}
	local bossRoots = {}
	if okB and bv.roamIds then for _, id in ipairs(bv.roamIds()) do local m = bv.roamBoss(id) if m then table.insert(bossRoots, m) end end end
	if okB and bv.fx then table.insert(bossRoots, bv.fx()) end
	table.insert(groups, { "bosses+fx", bossRoots })
	local fill = {}
	for zz = 1, 6 do
		local RR = workspace.Zones:FindFirstChild("Z" .. zz)
		RR = RR and RR:FindFirstChild("Region")
		if RR then for _, n in ipairs({ "Props", "Toppers", "Hangers", "Niches", "Bands", "FloorFill", "Landmark", "HeroB", "Shoulder" }) do table.insert(fill, RR:FindFirstChild(n)) end end
	end
	table.insert(groups, { "fill(all zones)", fill })
	local walls = {}
	for zz = 1, 6 do
		local RR = workspace.Zones:FindFirstChild("Z" .. zz)
		RR = RR and RR:FindFirstChild("Region")
		if RR then for _, c in ipairs(RR:GetChildren()) do if c.Name == "Walls" or c.Name == "Floor" or c.Name == "Lane" or c.Name == "Dirt" or c.Name == "Gate" or c.Name == "Guards" then table.insert(walls, c) end end end
	end
	table.insert(groups, { "walls+floor+lane+gates", walls })
	local mts = {}
	for zz = 1, 6 do
		local RR = workspace.Zones:FindFirstChild("Z" .. zz)
		RR = RR and RR:FindFirstChild("Region")
		if RR then table.insert(mts, RR:FindFirstChild("Mountains")) end
	end
	table.insert(groups, { "mountains", mts })
	table.insert(groups, { "skyline", { workspace:FindFirstChild("Skyline") } })
	table.insert(groups, { "hub+plots", { workspace:FindFirstChild("Hub"), workspace:FindFirstChild("Plots") } })
	local out = { ("z%d full tri=%.0f"):format(z, full) }
	local total = 0
	for _, gp in ipairs(groups) do
		local restore, n = hide(gp[2])
		task.wait(0.4)
		local t = sample(1.5)
		restore()
		task.wait(0.3)
		total += (full - t)
		table.insert(out, ("%s(parts %d)=-%.0f"):format(gp[1], n, full - t))
	end
	table.insert(out, ("rest=%.0f"):format(full - total))
	send("DIAG " .. table.concat(out, " "))
end
cam.CameraType = Enum.CameraType.Custom
local ch = lp.Character
if ch and ch:FindFirstChild("HumanoidRootPart") then ch.HumanoidRootPart.Anchored = false end
send("DONE")
