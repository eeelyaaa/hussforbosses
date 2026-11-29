if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 G0 (scripter-g0, 2026-11-28): the stand-in profile for play-mode checks, so no check ever touches the manager's
-- Studio profile (STANDING RULE: never wipe or reset it; it holds real progress). Installed by Gate.lua as
-- ServerStorage.TmpChecks.StandIn (wrapped `return function(...) <file> end`); GateRun calls it before its first call.
-- Any other play call starts with:  require(game.ServerStorage.TmpChecks.StandIn)()
--
-- How: set Workspace.HFB_SaveOff = true in EDIT MODE before starting play, so the join at play start makes a temp
-- profile and never reads or writes HFB_Studio_Players. This then leaves that temp session (no write), clears SaveOff,
-- points Config.Data.STORE_BASE at "GateStandIn" and joins again: from here on the player's profile is
-- HFB_Studio_GateStandIn/player_<id>, a real saved record (leave/rejoin/ForceSave checks work) that is only ever the
-- gate's. Checks that move to their own check store (Saving, SkinCheck3) restore to this store, not to the manager's.
-- If SaveOff was NOT set (the real profile loaded live), it still moves over but prints a FAIL line: the real record
-- then got one normal leave save, and ProfileGuard restore puts it back exactly.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Config = require(ReplicatedStorage.Shared.Config)
local Session = require(SSS.Data.Session)
local T = Session._test
local BASE = "GateStandIn"

if Config.Data.STORE_BASE == BASE then
	print("StandIn: already on the stand-in store")
	return true
end
local P = Players:GetPlayers()[1]
local t0 = os.clock()
while not P and os.clock() - t0 < 20 do
	task.wait(0.1)
	P = Players:GetPlayers()[1]
end
assert(P, "StandIn: no player")
t0 = os.clock()
while (Session.state(P) == nil or Session.state(P) == "loading") and os.clock() - t0 < 30 do
	task.wait(0.1)
end
local guarded = Session.agentGuarded and Session.agentGuarded()
local wasOff = workspace:GetAttribute("HFB_SaveOff") == true or guarded
local st0 = Session.state(P)
if st0 == "live" and T.store.storeName() == ("HFB_%s_Players"):format(Config.Env) then
	-- M5 G2: the real profile is live in this session: refuse before anything can change or save it. Stop play now; the
	-- leave save writes leftAt only (nothing else ran); ProfileGuard verify shows it.
	error("PROFILE-GUARD: the REAL profile is live in this play session (HFB_SaveOff and HFB_AgentGuard were both off at play start); refusing to run any check. Stop play, arm the guard (run any checks/ script), start again", 0)
end
local left = T.leave(P, "standin")
workspace:SetAttribute("HFB_SaveOff", nil)
Config.Data.STORE_BASE = BASE
T.join(P)
local st = Session.state(P)
if not wasOff or st0 ~= "temp" then
	print(("StandIn: FAIL the real profile was loaded at play start (HFB_SaveOff %s, state %s, leave %s): run ProfileGuard restore"):format(tostring(wasOff), tostring(st0), tostring(left)))
end
print(("StandIn: OK %s/%s state %s (first session %s, leave %s)"):format(T.store.storeName(), T.store.key(P.UserId), tostring(st), tostring(st0), tostring(left)))
return st == "live"
