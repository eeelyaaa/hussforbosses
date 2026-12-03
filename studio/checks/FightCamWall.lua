if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- FightCamWall (scripter-fightcam, REL75-CAM-1, 2026-12-03). EDIT MODE, holding the studio lock, after a DevSync sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/FightCamWall.lua")
-- Installs StarterPlayer.StarterPlayerScripts.HFB_FightCamWallProbe from checks/FightCamWallProbe.client.lua and sets HFB_SaveOff and the agent guard
-- (stand-in profile only). Then start Play (separate call) and read the console for "FCW|" rows; the last one is "FCW|SUMMARY pass N fail M".
-- To end: stop Play, then run("checks/FightCamWallEnd.lua").
local HttpService = game:GetService("HttpService")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local GUARD = 'if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end'
local old = SPS:FindFirstChild("HFB_FightCamWallProbe")
if old then old:Destroy() end
local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/FightCamWallProbe.client.lua", true)
local nl = text:find("\n", 1, true)
assert(nl and text:sub(1, nl - 1):gsub("\r$", "") == GUARD, "FightCamWall: the probe does not start with the place-guard line; refusing to install it")
local s = Instance.new("LocalScript")
s.Name = "HFB_FightCamWallProbe"
s.Source = text:sub(nl + 1)
s.Parent = SPS
workspace:SetAttribute("HFB_SaveOff", true)
workspace:SetAttribute("HFB_AgentGuard", os.time() + 1800)
print("FightCamWall: ready (probe " .. s:GetFullName() .. ", SaveOff true, guard armed). Start Play; rows are 'FCW|'.")
