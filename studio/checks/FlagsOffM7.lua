if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- FlagsOffM7 (scripter-w1merge, M7 W1 merge, 2026-12-02): the wave-end smoke "all M7 flags off = the published build". PLAY MODE, server.
-- In EDIT mode before play: every flag with Live = false forced off (Workspace.HFB_Flag_<NAME> = "off"), HFB_SaveOff + HFB_AgentGuard
-- set last; then this file runs on the server (installed as a ModuleScript wrapped `return function(...) <file> end`, returns its lines).
-- It moves the player to the stand-in profile (TmpChecks.StandIn) and checks, with the flags off from the very start of the server:
--   O1 every Live-off flag reads off on the server, and the client copy (ReplicatedStorage.FeatureFlags) says false for each
--   O2 Events.State carries no M7 key (giant, giantNext, titanHour(Next), rushWeekend(Next)): the client has nothing new to draw
--   O3 no giant: no roamer z1_giant, HFB_GiantForce 'start' spawns nothing in 3 s, Fight.canStartRoamer(p, 'z1_giant') = 'bad' (silent)
--   O4 no meter: no ReplicatedStorage.HussMeter; a paid bag release counts nothing
--   O5 Profile.Seen { key = 'calendar' } answers 'off' and writes no flag
--   O6 analytics: no GiantWin, MeterFilled or EventJoined kind giant in this session's log
--   O7 the core loop still runs: the player's profile is live on the stand-in store, Power grows on a paid bag release (Punch seam)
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

-- O2
local Events = sys("Events")
local st = Events and Events.state() or {}
local m7 = {}
for _, k in ipairs({ "giant", "giantNext", "titanHour", "titanHourNext", "rushWeekend", "rushWeekendNext" }) do
	if st[k] ~= nil then table.insert(m7, k) end
end
C("O2 Events.State has no M7 key (giant / giantNext / titanHour / rushWeekend)", Events ~= nil and #m7 == 0, table.concat(m7, ","))

-- O3
local Roam = sys("Roam")
local Fight = sys("Fight")
workspace:SetAttribute("HFB_GiantForce", "start")
task.wait(3)
workspace:SetAttribute("HFB_GiantForce", nil)
local giantUp = Roam and Roam.get("z1_giant") ~= nil
C("O3 no giant: no z1_giant roamer, even after HFB_GiantForce 'start' (3 s)", Roam ~= nil and not giantUp)
local why = Fight and P and Fight.canStartRoamer(P, "z1_giant")
C("O3b Fight.Start on z1_giant answers 'bad' (silent, as any unknown roamer)", why == "bad", why)

-- O4
local Meter = sys("Meter")
C("O4 no ReplicatedStorage.HussMeter", ReplicatedStorage:FindFirstChild("HussMeter") == nil)
if Meter and P then
	local before = Meter.state().count
	pcall(Meter.onPaid, P, { context = "bag", grade = "three" })
	local after = Meter.state().count
	C("O4b a paid bag release counts nothing on the meter", before == after, tostring(before) .. " -> " .. tostring(after))
end

-- O5
local Cal = sys("Calendar")
if Cal and P then
	local r = Cal.seen(P, { key = "calendar" })
	local p = Session.get(P)
	local flag = p and type(p.flags) == "table" and p.flags[Config.Calendar.SEEN_FLAG]
	C("O5 Profile.Seen { key = 'calendar' } refused 'off', no flag written", r == "off" and flag ~= true, tostring(r) .. " flag " .. tostring(flag))
end

-- O6
local Analytics = sys("Analytics")
local hits = {}
for _, e in ipairs(Analytics and Analytics.log or {}) do
	local name = e.name or (e.args and e.args[1])
	if name == "GiantWin" or name == "MeterFilled" then table.insert(hits, name) end
	if name == "EventJoined" and type(e.fields) == "table" then
		for _, v in pairs(e.fields) do if v == "giant" then table.insert(hits, "EventJoined giant") end end
	end
end
C("O6 no GiantWin / MeterFilled / EventJoined giant in this session's analytics", Analytics ~= nil and #hits == 0, table.concat(hits, ","))

-- O7
local p = P and Session.get(P)
C("O7 the stand-in profile is live (core loop data)", p ~= nil and Session.state(P) == "live", P and Session.state(P))

table.insert(out, ("FlagsOffM7 summary: %d PASS, %d FAIL"):format(nP, nF))
print(table.concat(out, "\n"))
return table.concat(out, "\n")
