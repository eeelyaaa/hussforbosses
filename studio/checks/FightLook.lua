if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- FightLook (scripter-fightcam, 2026-11-30): sets the place up so that after Play a fight against a named boss starts by itself about 10 s
-- after spawn and keeps running (the orchestrator then LOOKS at the fight camera with computer use). EDIT MODE, holding the studio lock:
--   workspace:SetAttribute("HFB_FightLook", "z2_t6")      -- optional: '<creatureId>[,titan]'; default z1_t1 (zone 1's first boss, Chomp Frog)
--   require(game.ServerStorage.DevSync:Clone()).run("checks/FightLook.lua")
--   then start Play. Prints "FightLook: fight running" (server console) once the fight is on and the camera has had its settle time.
-- It sets HFB_SaveOff (no DataStore touched), arms HFB_AgentGuard (DevSync does that for any checks/ run), HFB_AutoRelease redline (the client counters every attack: no hearts lost),
-- HFB_FightTimeS 120 (the clock), HFB_RoamLife 3600, and installs the Studio-only Script ServerScriptService.HFB_FightLookServer from
-- studio/checks/FightLookAuto.server.lua. The player's Power is set to 1/20 of the boss's, so the boss cannot be beaten inside the clock; the fight ends by the clock at 120 s and the next one starts.
-- Live tuning while it runs: workspace:SetAttribute("HFB_FightCamDist", 1.3) / ("HFB_FightCamAz", 25) from the server command bar.
-- To end: stop Play, then run("checks/FightLookEnd.lua") in edit mode (removes the script, clears every HFB_ attribute).
local HttpService = game:GetService("HttpService")
local SSS = game:GetService("ServerScriptService")
local BASE = "http://127.0.0.1:34874/studio/checks/"
local GUARD = 'if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end'
local old = SSS:FindFirstChild("HFB_FightLookServer")
if old then old:Destroy() end
local text = HttpService:GetAsync(BASE .. "FightLookAuto.server.lua", true)
local nl = text:find("\n", 1, true)
assert(nl and text:sub(1, nl - 1):gsub("\r$", "") == GUARD, "FightLook: FightLookAuto.server.lua does not start with the place-guard line; refusing to install it")
local s = Instance.new("Script")
s.Name = "HFB_FightLookServer"
s.Source = text:sub(nl + 1)
s.Parent = SSS
local boss = workspace:GetAttribute("HFB_FightLook")
if typeof(boss) ~= "string" or boss == "" then boss = "z1_t1" end
workspace:SetAttribute("HFB_FightLook", boss)
workspace:SetAttribute("HFB_SaveOff", true)
workspace:SetAttribute("HFB_AgentGuard", os.time() + 1800)
workspace:SetAttribute("HFB_AutoRelease", "redline") -- the client counters every wind-up at its strike moment, so no heart is lost
workspace:SetAttribute("HFB_FightTimeS", 120)
workspace:SetAttribute("HFB_RoamLife", 3600)
print(("FightLook: ready (boss %s, SaveOff %s, guard armed %s, script %s). Start Play, wait about 15 s for 'FightLook: fight running'."):format(
	boss, tostring(workspace:GetAttribute("HFB_SaveOff")), tostring((tonumber(workspace:GetAttribute("HFB_AgentGuard")) or 0) > os.time()), s:GetFullName()))
print("FightLook: to end, stop Play and run(\"checks/FightLookEnd.lua\") in edit mode")
