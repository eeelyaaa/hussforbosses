if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-T-1 (scripter-t1, 2026-11-29): the first-session marks, rewritten for the tutorial (was M2-21's 12-event walk with
-- the arrow; the arrow and the guided walk are now the tutorial's: checks/Tutorial.lua b-d drives T1..T14 with the real
-- client, and T-2's TutorialClient check reads the voxel arrow). PLAY MODE on the gate's stand-in profile (GateRun:
-- StandIn first; the Wipe hook here wipes the STAND-IN record only). One call:
--   require(game.ServerStorage.TmpChecks.FirstSession)({ phase = "all" })
-- What it checks (Systems/Funnel): a fresh profile is enrolled in the 19-step onboarding funnel with step 1 logged once;
-- the brief's 12 older names still mark once each (the older systems call them); FirstBagPunch also marks its onboarding
-- name FirstHuss; every onboarding name goes to Analytics.onboarding once and only for an enrolled player; repeats log
-- nothing; the flags survive Leave + Rejoin (no Joined again, no tutorial started: Funnel.onJoined fresh = false) and a
-- rebirth; a profile that is not enrolled (a save from before M5) logs no onboarding step.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Ids = require(RS.Shared.Ids)
local Config, Session, Carry = L.Config, L.Session, L.Carry
local Funnel = require(SSS.Systems.Funnel)
local Analytics = require(SSS.Systems.Analytics)
local Tutorial = require(SSS.Systems.Tutorial)
local Rebirth = require(SSS.Systems.Rebirth)

local ctx = L.begin("FirstSession", ARGS)
local p = ctx.p
local function C(label, ok, detail) return L.check(ctx, label, ok, detail) end
local function prof() return Session.get(p) end
local ONB = Config.Analytics.ONBOARDING
local function names()
	local out = {}
	for _, e in ipairs(L.TestHooks.reports.funnel or {}) do if e.userId == p.UserId then table.insert(out, e.name) end end
	return out
end
local function onboardingSince(t0)
	local out = {}
	for _, e in ipairs(Analytics.log) do
		if e.kind == "onboarding" and e.userId == p.UserId and e.t >= t0 then table.insert(out, e.name) end
	end
	return out
end
local function count(list, name) local n = 0; for _, x in ipairs(list) do if x == name then n += 1 end end; return n end

local ok, err = xpcall(function()
	L.waitFor(function() return Session.get(p) ~= nil and Session.state(p) == "live" end, 20)
	if Carry.get(p) then Carry.lose(p, "check") end
	L.TestHooks.reports.funnel = nil
	local t0 = os.clock()
	-- M5 G3: Systems/Analytics (AN-1) logs each onboarding step once per player per server; the play start's join already logged
	-- Joined for this player, so the wiped profile starts a fresh analytics state here (as a new player's session would)
	pcall(Analytics.reset, p)
	ctx.expect = "hook"
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return L.power(ctx) == 0 and workspace:GetAttribute("HFB_Wipe") == nil end, 3)
	L.waitFor(function() return prof().tutorialDone == true end, 2)
	ctx.expect = nil
	C("1 wiped stand-in: Joined marked once and the onboarding enrol flag set in the same write", count(names(), "Joined") == 1 and prof().flags.Joined == true and prof().flags[Funnel.ENROLL_FLAG] == true, table.concat(names(), ","))
	C("2 onboarding step 1 (Joined) logged once", count(onboardingSince(t0), "Joined") == 1 and #onboardingSince(t0) == 1, table.concat(onboardingSince(t0), ","))
	C("3 the Wipe hook's profile gets no tutorial (the older checks keep their rules)", prof().tutorialDone == true and not Tutorial.isActive(p))
	-- the brief's 12, each once (called as the older systems call them)
	for _, n in ipairs(Ids.FUNNEL) do Funnel.mark(p, n) end
	local got = names()
	local all = true
	for _, n in ipairs(Ids.FUNNEL) do if count(got, n) ~= 1 or prof().flags[n] ~= true then all = false end end
	C("4 the brief's 12 names mark once each and are saved flags", all, table.concat(got, ","))
	C("5 FirstBagPunch also marked its onboarding name FirstHuss once", count(got, "FirstHuss") == 1 and prof().flags.FirstHuss == true)
	local ob = onboardingSince(t0)
	-- the 12 that are onboarding names under the same name: Joined, ReachedFirstBossPower, FirstFightStarted,
	-- FirstBossBeaten, FirstBossPlaced, FirstCashCollected, FirstBossUpgraded, Zone2BossPlaced (+ FirstHuss by alias)
	local expect = { "Joined", "FirstHuss", "ReachedFirstBossPower", "FirstFightStarted", "FirstBossBeaten", "FirstBossPlaced", "FirstCashCollected", "FirstBossUpgraded", "Zone2BossPlaced" }
	local same = #ob == #expect
	for _, n in ipairs(expect) do if count(ob, n) ~= 1 then same = false end end
	C("6 Analytics got exactly the onboarding names among them, once each (9)", same, table.concat(ob, ","))
	-- every onboarding name once; repeats log nothing
	for _, n in ipairs(ONB) do Funnel.mark(p, n) end
	local ob2 = onboardingSince(t0)
	local once = #ob2 == #ONB
	for _, n in ipairs(ONB) do if count(ob2, n) ~= 1 then once = false end end
	C("7 all 19 onboarding names logged once each", once, #ob2)
	local n0, a0 = #names(), #onboardingSince(t0)
	for _, n in ipairs(Ids.FUNNEL) do Funnel.mark(p, n) end
	for _, n in ipairs(ONB) do Funnel.mark(p, n) end
	C("8 marking every name again logs nothing (log and Analytics)", #names() == n0 and #onboardingSince(t0) == a0)
	-- saved and kept: Leave, Rejoin (not fresh: no Joined again, no tutorial)
	local started0 = Tutorial.stats.started
	L.hook(ctx, "ForceSave", true)
	task.wait(1)
	L.hook(ctx, "Leave", true)
	L.waitFor(function() return Session.get(p) == nil end, 10)
	L.hook(ctx, "Rejoin", true)
	L.waitFor(function() return Session.get(p) ~= nil and Session.state(p) == "live" end, 15)
	task.wait(1)
	local kept = true
	for _, n in ipairs(ONB) do if not prof() or prof().flags[n] ~= true then kept = false end end
	C("9 after Leave and Rejoin the flags are there, nothing fired again, no tutorial started", kept and #names() == n0 and #onboardingSince(t0) == a0 and Tutorial.stats.started == started0 and not Tutorial.isActive(p))
	ctx.expect = "hook"
	L.hook(ctx, "SetPower", Config.Rebirth.REQUIRED[1] + 1)
	task.wait(0.3)
	ctx.expect = nil
	local hadFR = prof().flags.FirstRebirth == true -- REL-AN-2: a player's first rebirth is itself a first-time mark (FirstRebirth, once ever)
	local fr0 = count(names(), "FirstRebirth")
	local rr = Rebirth.request(p, { confirmed = true })
	task.wait(0.5)
	local kept2 = true
	for _, n in ipairs(ONB) do if prof().flags[n] ~= true then kept2 = false end end
	local frNew = count(names(), "FirstRebirth") - fr0
	C("10 the flags survive a rebirth and nothing fires again (only FirstRebirth, the first time ever: REL-AN-2)", rr and rr.ok and kept2 and frNew == (if hadFR then 0 else 1) and #names() == n0 + frNew and #onboardingSince(t0) == a0, rr and tostring(rr.reason) .. " frNew " .. frNew)
	-- a profile that is not enrolled (a save from before M5): its later marks log no onboarding step
	ctx.expect = "hook"
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return workspace:GetAttribute("HFB_Wipe") == nil and prof().flags.Joined == true end, 3)
	ctx.expect = nil
	Session.mutate(p, function(q) q.flags[Funnel.ENROLL_FLAG] = nil end)
	local t1 = os.clock()
	Funnel.mark(p, "FirstBossPlaced")
	Funnel.mark(p, "Zone2BossPlaced")
	C("11 not enrolled: the marks save but no onboarding step is logged (no funnel without its step 1)", prof().flags.FirstBossPlaced == true and #onboardingSince(t1) == 0)
end, debug.traceback)
if not ok then C("the check ran to the end", false, tostring(err):sub(1, 500)) end
pcall(function()
	if Carry.get(p) then Carry.lose(p, "check") end
	workspace:SetAttribute("HFB_Wipe", true)
	task.wait(0.4)
end)
L.finish(ctx)
