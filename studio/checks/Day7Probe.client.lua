if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-D7-1 (scripter, 2026-11-29): the day-7 special's income rule in REAL PLAY. A CLIENT probe, installed by the check driver
-- as StarterPlayer.StarterPlayerScripts.HFB_Day7Probe (guard line stripped) and removed after; Studio only, never ships.
-- Display only: reads, sends one Profile.TestReport "day7" (< 1 KB) when the workspace attribute Day7Probe is set to "read".
-- Report: bz = the own plot's BestZone attribute (the server's B), base = Controllers/Base.baseIncome(special, own plot),
-- base1 = baseIncomeAt(special, 1), plain = baseIncomeAt("z2_t3", 6) (another id ignores B), plot = the own plot id or 0.
-- Read by checks/Rewards.lua phase f (row f12).
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Ids = require(Shared:WaitForChild("Ids"))
local BaseCtl = require(script.Parent:WaitForChild("Controllers"):WaitForChild("Base"))

local function ownPlot(): (number, Instance?)
	local folder = workspace:FindFirstChild("Plots") -- stream-ok: read on each request, never cached
	if not folder then return 0, nil end
	for _, m in ipairs(folder:GetChildren()) do
		if m:GetAttribute("OwnerUserId") == Players.LocalPlayer.UserId and typeof(m:GetAttribute("PlotId")) == "number" then
			return m:GetAttribute("PlotId"), m
		end
	end
	return 0, nil
end

local function report()
	local id, model = ownPlot()
	local line = {
		plot = id,
		bz = model and model:GetAttribute("BestZone") or nil,
		base = if id ~= 0 then BaseCtl.baseIncome(Ids.SPECIAL, id) else nil,
		base1 = BaseCtl.baseIncomeAt(Ids.SPECIAL, 1),
		plain = BaseCtl.baseIncomeAt("z2_t3", 6),
	}
	Net.get("Profile", "TestReport"):FireServer({ name = "day7", json = HttpService:JSONEncode(line):sub(1, 900) })
end

workspace:GetAttributeChangedSignal("Day7Probe"):Connect(function()
	if workspace:GetAttribute("Day7Probe") == "read" then pcall(report) end
end)
