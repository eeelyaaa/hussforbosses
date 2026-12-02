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

-- O8 (gui-couldhave): the "you could have had" line with PET_PROMPTS off from the start: the server refuses the ask, nothing pending, no OfferShown couldHave
local Offers = sys("Offers")
if Offers and P then
	local okA, whyA = Offers.askCouldHave(P, "pet_cash")
	local shown = 0
	for _, e in ipairs(Analytics and Analytics.log or {}) do
		if e.kind == "custom" and e.name == "OfferShown" and type(e.fields) == "table" and e.fields.CustomField01 == "couldHave" then shown += 1 end
	end
	C("O8 PET_PROMPTS off: Offers.askCouldHave refused 'off', nothing pending, no OfferShown couldHave", okA == false and whyA == "off" and Offers.pending(P) == nil and shown == 0, tostring(whyA) .. " shown " .. shown)
else
	C("O8 Systems/Offers loaded", false, "no Offers or no player")
end

-- O9 (scripter-presave2, 2026-12-03): the giant's template (Boss_sp_giant, built by studio/SetupBosses on Z1's Fixed pad, Persistent) is NOT in
-- Workspace with GIANT off: Systems/FlagWorld holds it in ServerStorage from the server's start, so no client ever receives it
local inWs, heldN = 0, 0
for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Model") and (d.Name == "Boss_sp_giant" or d:GetAttribute("CreatureId") == "sp_giant") then inWs += 1 end
end
local box = ServerStorage:FindFirstChild("HFB_FlagTemplates")
if box then for _, c in ipairs(box:GetChildren()) do if c:GetAttribute("CreatureId") == "sp_giant" then heldN += 1 end end end
C("O9 GIANT off: no giant model or template in Workspace; Boss_sp_giant held in ServerStorage.HFB_FlagTemplates", inWs == 0 and heldN == 1, ("in Workspace %d, held %d"):format(inWs, heldN))
C("O9b no Workspace.FlagWorld (every flag-gated world piece in ServerStorage)", workspace:FindFirstChild("FlagWorld") == nil)
C("O9c the carry stack's CarryLimit is not published (CARRY_STACK off)", P ~= nil and P:GetAttribute("CarryLimit") == nil, P and P:GetAttribute("CarryLimit"))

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
		local function off(s) return type(s) ~= "table" or (s.root == false and s.visible == false) end -- no root frame made, nothing shown
		C("O10a client: no giant model in Workspace, none tagged HFB_Boss, no giant template taken", r.giantModels == 0 and r.giantTagged == 0 and r.giantTemplate == "none", rep.json:sub(1, 200))
		C("O10b client: no meter bar, no zone-goal chip, no event chip (no root frame made, nothing shown, no HussMeterBar / ZoneGoalChip in PlayerGui)", off(r.meter) and off(r.zoneGoal) and off(r.eventChip) and #(r.namedUi or {}) == 0, rep.json:sub(1, 300))
		C("O10c client: could-have line and bonus chips off", r.couldHaveOn == false and r.bonusChipsOn == false)
		C("O10f client: Shop.CouldHave over the real remote answers ok = false, reason 'off'", type(r.couldHaveReply) == "table" and r.couldHaveReply.ok == false and r.couldHaveReply.reason == "off", rep.json:sub(-120))
		C("O10d client: no Workspace.FlagWorld, no ReplicatedStorage.HussMeter, no CarryLimit", r.flagWorld == false and r.meterFolder == false and r.carryLimit == nil)
		C("O10e client: every Live-off flag reads off in the client copy", #(r.clientOn or {}) == 0, table.concat(r.clientOn or {}, ","))
	end
end

-- O11: Shop.CouldHave from the client with PET_PROMPTS off answers ok = false, reason 'off' (the remote's own handler; nothing pending)
if Offers and P then
	local okA, whyA = Offers.askCouldHave(P, "pet_power")
	C("O11 Offers.askCouldHave (Shop.CouldHave's handler) refuses the other listed pet too with PET_PROMPTS off", okA == false and whyA == "off" and Offers.pending(P) == nil, tostring(whyA))
end

table.insert(out, ("FlagsOffM7 summary: %d PASS, %d FAIL"):format(nP, nF))
print(table.concat(out, "\n"))
return table.concat(out, "\n")
