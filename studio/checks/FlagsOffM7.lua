if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- FlagsOffM7 (scripter-w1merge, M7 W1 merge, 2026-12-02; REBASED M7R2-G, scripter-m7r2, 2026-12-02): "the Live flag set = the published build".
-- The manager, 2026-12-02: "just enalbe all the flags. i will ship them with my next publish." Since then the Live set is: PLAYTIME_REWARDS,
-- AUTO_COLLECT, LEADERBOARDS + the ten M7 part-one flags (GIANT, BOSS_HOURS, CALENDAR, ZONE_GOALS, UNDERDOG, HUSS_METER, PET_PROMPTS,
-- DAY7_ROTATION, ZONE7_TEASE, CARRY_STACK). ZONE7, RED_PANDA, BAG7, BASE_RARITY and every M8+ flag stay off. PLAY MODE, server.
-- In EDIT mode before play the caller forces EVERY flag to its Live value (HFB_Flag_<NAME> = "on" / "off"), then HFB_SaveOff + HFB_AgentGuard
-- last; this file runs on the server (installed as a ModuleScript wrapped `return function(...) <file> end`, returns its lines).
-- It moves the player to the stand-in profile (TmpChecks.StandIn) and checks, with the Live values from the very start of the server:
--   O1 every Live-off flag reads off on the server and in the client copy; O1c every Live-on flag reads ON on the server and in the copy
--   O2 Events.State carries the giant's schedule (giant or giantNext) and the calendar keys
--   O3 the giant works: HFB_GiantForce 'start' spawns z1_giant; Fight.canStartRoamer does not answer 'bad'; 'stop' removes it
--   O4 the meter works: ReplicatedStorage.HussMeter exists; a paid PERFECT bag release counts Config.Meter.COUNT.three
--   O5 Profile.Seen { key = 'calendar' } is not refused 'off'
--   O7 the core loop data: the stand-in profile is live
--   O8 PET_PROMPTS on: Offers.askCouldHave is not refused 'off'
--   O9 world pieces: Boss_sp_giant is in Workspace (not held); Workspace.FlagWorld holds only Live-on flags' pieces (ZONE7_TEASE, HUSS_METER),
--      none of an off flag; Carry.limit answers (CarryLimit itself is published only while carrying)
--   O10 the client (LiveSafetyProbe): the ten on and drawn (meter bar, zone goal, FlagWorld, HussMeter), every Live-off flag off
--       in the client copy, no FlagWorld piece of an off flag, Shop.CouldHave not refused 'off'
-- Nothing is left set (the edit-mode HFB_Flag_* attributes are cleared by the caller after play stops; play changes are thrown away).
local out = {}
local nP, nF = 0, 0
local function C(label, ok, detail)
	if ok then
		nP += 1
		table.insert(out, "PASS FlagsOffM7 " .. label)
	else
		nF += 1
		table.insert(out, "FAIL FlagsOffM7 " .. label .. (detail ~= nil and (" -- " .. tostring(detail)) or ""))
	end
end

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

pcall(function()
	require(ServerStorage.TmpChecks.StandIn)()
end)
local Config = require(ReplicatedStorage.Shared.Config)
local F = Config.Features
local Sys = ServerScriptService:FindFirstChild("Systems", true)
local function sys(n)
	local ok, m = pcall(require, Sys:FindFirstChild(n))
	return ok and m or nil
end
local Session = require(ServerScriptService:FindFirstChild("Data", true).Session)
local P = Players:GetPlayers()[1]

-- O1
local offNames, badServer, badClient = {}, {}, {}
local copy = ReplicatedStorage:FindFirstChild("FeatureFlags")
for name, row in pairs(F.FLAGS) do
	if row.Live == false then
		table.insert(offNames, name)
		if F.on(name) then table.insert(badServer, name) end
		local v = copy and (copy:GetAttribute(name) ~= nil and copy:GetAttribute(name) or (copy:FindFirstChild(name) and copy[name].Value))
		if v == true then table.insert(badClient, name) end
	end
end
C(("O1 the %d Live-off flags read off on the server"):format(#offNames), #badServer == 0, table.concat(badServer, ","))
C("O1b the client copy (ReplicatedStorage.FeatureFlags) says none of them is on", copy ~= nil and #badClient == 0, copy and table.concat(badClient, ",") or "no FeatureFlags")

-- O1c (M7R2-G): every Live-on flag reads ON on the server and in the client copy
local onNames, offServer, offClient = {}, {}, {}
for name, row in pairs(F.FLAGS) do
	if row.Live == true then
		table.insert(onNames, name)
		if not F.on(name) then table.insert(offServer, name) end
		if not (copy and copy:GetAttribute(name) == true) then table.insert(offClient, name) end
	end
end
table.sort(onNames)
C(("O1c the %d Live-on flags read ON on the server (%s)"):format(#onNames, table.concat(onNames, ",")), #offServer == 0 and #onNames == 13, table.concat(offServer, ","))
C("O1d ... and in the client copy", copy ~= nil and #offClient == 0, table.concat(offClient, ","))

-- O2
local Events = sys("Events")
local st = Events and Events.state() or {}
C("O2 Events.State carries the giant's schedule (giant or giantNext) and a Titan Hour key", Events ~= nil and (st.giant ~= nil or st.giantNext ~= nil) and (st.titanHour ~= nil or st.titanHourNext ~= nil),
	tostring(st.giantNext) .. " / " .. tostring(st.titanHourNext))

-- O3
local Roam = sys("Roam")
local Fight = sys("Fight")
workspace:SetAttribute("HFB_GiantForce", "start,s=120")
task.wait(3)
local giantUp = Roam and Roam.get("z1_giant") ~= nil
C("O3 the giant works: HFB_GiantForce 'start' puts z1_giant up within 3 s", Roam ~= nil and giantUp)
local why = Fight and P and Fight.canStartRoamer(P, "z1_giant")
C("O3b Fight.Start on z1_giant is not refused 'bad' (the giant is a real roamer now)", why ~= "bad", why)
workspace:SetAttribute("HFB_GiantForce", "stop")
task.wait(1)
workspace:SetAttribute("HFB_GiantForce", nil)
C("O3c HFB_GiantForce 'stop' removes it", Roam ~= nil and Roam.get("z1_giant") == nil)

-- O4
local Meter = sys("Meter")
C("O4 ReplicatedStorage.HussMeter exists", ReplicatedStorage:FindFirstChild("HussMeter") ~= nil)
if Meter and P then
	local before = Meter.state().count
	pcall(Meter.onPaid, P, { context = "bag", grade = "three" })
	local after = Meter.state().count
	C("O4b a paid PERFECT bag release counts COUNT.three (" .. tostring(Config.Meter.COUNT.three) .. ")", after == before + Config.Meter.COUNT.three, tostring(before) .. " -> " .. tostring(after))
end

-- O5
local Cal = sys("Calendar")
if Cal and P then
	local r = Cal.seen(P, { key = "calendar" })
	C("O5 Profile.Seen { key = 'calendar' } is not refused 'off'", r ~= "off", tostring(r))
end

-- O7
local p = P and Session.get(P)
C("O7 the stand-in profile is live (core loop data)", p ~= nil and Session.state(P) == "live", P and Session.state(P))

-- O8
local Offers = sys("Offers")
if Offers and P then
	local okA, whyA = Offers.askCouldHave(P, "pet_cash")
	C("O8 PET_PROMPTS on: Offers.askCouldHave is not refused 'off'", whyA ~= "off", tostring(okA) .. " " .. tostring(whyA))
else
	C("O8 Systems/Offers loaded", false, "no Offers or no player")
end

-- O9
local inWs, heldN = 0, 0
for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Model") and (d.Name == "Boss_sp_giant" or d:GetAttribute("CreatureId") == "sp_giant") then inWs += 1 end
end
local box = ServerStorage:FindFirstChild("HFB_FlagTemplates")
if box then for _, c in ipairs(box:GetChildren()) do if c:GetAttribute("CreatureId") == "sp_giant" then heldN += 1 end end end
C("O9 GIANT on: Boss_sp_giant is in Workspace, none held in ServerStorage.HFB_FlagTemplates", inWs >= 1 and heldN == 0, ("in Workspace %d, held %d"):format(inWs, heldN))
local fw = workspace:FindFirstChild("FlagWorld")
local kids, badKids = {}, {}
if fw then
	for _, c in ipairs(fw:GetChildren()) do
		table.insert(kids, c.Name)
		local row = F.FLAGS[c.Name]
		if not (row and row.Live == true) then table.insert(badKids, c.Name) end
	end
end
table.sort(kids)
C("O9b Workspace.FlagWorld holds ZONE7_TEASE and HUSS_METER and nothing of an off flag", fw ~= nil and #badKids == 0 and table.find(kids, "ZONE7_TEASE") ~= nil and table.find(kids, "HUSS_METER") ~= nil,
	table.concat(kids, ",") .. " bad: " .. table.concat(badKids, ","))
local CarryS = sys("Carry")
local lim = CarryS and P and CarryS.limit and CarryS.limit(P)
C("O9c CARRY_STACK on: Carry.limit answers from the rebirth table (1 at 0 rebirths; CarryLimit is published only while carrying)", type(lim) == "number" and lim >= 1, lim)

-- O10: the client (studio/checks/LiveSafetyProbe.client.lua, installed as StarterPlayerScripts.HFB_LiveSafetyProbe) reports what it has
local TH = require(ReplicatedStorage.Shared.TestHooks)
local rep
local t0 = os.clock()
while os.clock() - t0 < 30 do
	rep = TH.reports and TH.reports.liveSafety
	if rep then break end
	task.wait(0.5)
end
if not rep then
	C("O10 the client probe reported (HFB_LiveSafetyProbe installed?)", false, "no report in 30 s")
else
	local okJ, r = pcall(function() return game:GetService("HttpService"):JSONDecode(rep.json) end)
	if not okJ then
		C("O10 the client report decodes", false, rep.json)
	else
		C("O10a client: the giant's template is in its Workspace", (r.giantModels or 0) >= 1, rep.json:sub(1, 200))
		C("O10b client: the meter bar and the zone-goal chip are built (root frames made)", type(r.meter) == "table" and r.meter.root == true and type(r.zoneGoal) == "table" and r.zoneGoal.root == true, rep.json:sub(1, 300))
		C("O10c client: Workspace.FlagWorld and ReplicatedStorage.HussMeter replicated", r.flagWorld == true and r.meterFolder == true)
		C("O10d client: no FlagWorld piece of an off flag", #(r.flagWorldOff or {}) == 0, table.concat(r.flagWorldOff or {}, ","))
		C("O10e client: every Live-off flag reads off in the client copy", #(r.clientOn or {}) == 0, table.concat(r.clientOn or {}, ","))
		C("O10g client: every Live-on flag reads on in the client copy", #(r.clientOffLive or {}) == 0, table.concat(r.clientOffLive or {}, ","))
		C("O10f client: Shop.CouldHave over the real remote is not refused 'off'", type(r.couldHaveReply) ~= "table" or r.couldHaveReply.reason ~= "off", rep.json:sub(-120))
	end
end

table.insert(out, ("FlagsOffM7 summary: %d PASS, %d FAIL"):format(nP, nF))
print(table.concat(out, "\n"))
return table.concat(out, "\n")
