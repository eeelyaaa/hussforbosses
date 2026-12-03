if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- LiveSafetyProbe (scripter-presave2, 2026-12-03; M7R2-G 2026-12-02): the CLIENT half of FlagsOffM7's O10 ("the Live flag set = what a Live player gets").
-- Installed by hand as StarterPlayerScripts.HFB_LiveSafetyProbe (guard line stripped: a client may run before the attribute replicates)
-- together with FlagsOffM7; removed after. 12 s after the character loads it reads what this client has and reports ONE line through
-- Profile.TestReport { name = "liveSafety", json } (Studio only); FlagsOffM7 O10 reads TestHooks.reports.liveSafety. Reads only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local lp = Players.LocalPlayer
lp.CharacterAdded:Wait()
task.wait(12)
local r = {}
-- the giant: no world model anywhere in this client's Workspace, no template taken
local giantModels = 0
for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Model") and (d.Name == "Boss_sp_giant" or d:GetAttribute("CreatureId") == "sp_giant") then giantModels += 1 end
end
r.giantModels = giantModels
local tagged = 0
for _, m in ipairs(CollectionService:GetTagged("HFB_Boss")) do
	if m:GetAttribute("CreatureId") == "sp_giant" then tagged += 1 end
end
r.giantTagged = tagged
local sps = lp:WaitForChild("PlayerScripts")
local function mod(path)
	local at = sps
	for seg in string.gmatch(path, "[^%.]+") do at = at and at:FindFirstChild(seg, true) end
	if not at then return nil end
	local ok, m = pcall(require, at)
	return ok and m or nil
end
local BV = mod("Controllers.BossVisuals")
r.giantTemplate = BV and BV.templateId and BV.templateId("sp_giant") or "none"
-- UI of the M7 features
local function snap(name)
	local M = mod("Ui." .. name)
	if not (M and M.snapshot) then return "nomod" end
	local ok, s = pcall(M.snapshot)
	if not ok then return "err" end
	return { built = s.built == true, root = s.root ~= nil, visible = s.visible == true } -- built = its build() ran (with the flag off it makes no root)
end
r.meter = snap("MeterBar")
r.zoneGoal = snap("ZoneGoal")
r.eventChip = snap("EventChip")
local CH = mod("Ui.CouldHave")
r.couldHaveOn = CH and CH.on and CH.on() or false
local BC = mod("Ui.BonusChips")
r.bonusChipsOn = BC and BC.on and BC.on() or false
local pg = lp:FindFirstChild("PlayerGui")
local named = {}
if pg then
	for _, d in ipairs(pg:GetDescendants()) do
		if d.Name == "HussMeterBar" or d.Name == "ZoneGoalChip" then table.insert(named, d.Name) end
	end
end
r.namedUi = named
r.flagWorld = workspace:FindFirstChild("FlagWorld") ~= nil
r.meterFolder = ReplicatedStorage:FindFirstChild("HussMeter") ~= nil
r.carryLimit = lp:GetAttribute("CarryLimit")
-- the client copy of the flags: every flag off in this run false. REL75: expected = the run's HFB_Flag_ hook, else the Live value
local Config = require(ReplicatedStorage.Shared.Config)
local function expectOn(name, row)
	local h = workspace:GetAttribute("HFB_Flag_" .. name)
	if h == "on" then return true elseif h == "off" then return false end
	return row.Live == true
end
local onNames = {}
for name, row in pairs(Config.Features.FLAGS) do
	if not expectOn(name, row) and Config.Features.client(name) then table.insert(onNames, name) end
end
r.clientOn = onNames
-- M7R2-G: every flag on in this run true in the client copy, and no FlagWorld piece of a flag that is off (REL75)
local offLive = {}
for name, row in pairs(Config.Features.FLAGS) do
	if expectOn(name, row) and not Config.Features.client(name) then table.insert(offLive, name) end
end
r.clientOffLive = offLive
local fwOff = {}
local fw = workspace:FindFirstChild("FlagWorld")
if fw then
	for _, c in ipairs(fw:GetChildren()) do
		local row = Config.Features.FLAGS[c.Name]
		if not (row and Config.Features.client(c.Name)) then table.insert(fwOff, c.Name) end
	end
end
r.flagWorldOff = fwOff
-- Shop.CouldHave from this client, over the real remote: the server answers ok = false, reason 'off'
local Net0 = require(ReplicatedStorage.Shared.Net)
local reply = nil
local okR, remote = pcall(Net0.get, "Shop", "CouldHave")
if okR and remote then
	local conn = remote.OnClientEvent:Connect(function(p) if type(p) == "table" and p.pet == "pet_cash" then reply = p end end)
	remote:FireServer({ pet = "pet_cash" })
	local t0 = os.clock()
	while not reply and os.clock() - t0 < 4 do task.wait(0.1) end
	conn:Disconnect()
end
r.couldHaveReply = reply and { ok = reply.ok, reason = reply.reason } or "none"
local json = HttpService:JSONEncode(r)
print("LIVESAFETY " .. json)
local Net = require(ReplicatedStorage.Shared.Net)
pcall(function() Net.get("Profile", "TestReport"):FireServer({ name = "liveSafety", json = json:sub(1, 1000) }) end)
