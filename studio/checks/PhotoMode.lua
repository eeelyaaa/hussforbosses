if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Photo helper check, EDIT MODE: arms the stand-in guard (HFB_SaveOff, HFB_AgentGuard), sets HFB_Photo (and HFB_PhotoVariant) and installs the probe
-- (StarterPlayerScripts.HFB_PhotoProbe) and the play driver (ServerStorage.TmpChecks.PhotoModePlay). Then, per shot:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/PhotoMode.lua")        -- arms for the shot named in _G.HFB_PHOTO_SHOT (default base)
--   run_script_in_play_mode(start_play): require(game.ServerStorage.TmpChecks.PhotoModePlay)({ shot = "base" })
-- Finish with checks/PhotoModeEnd.lua (removes the probe and the driver, clears every hook, asserts the attributes are HussForBosses only).
local HttpService = game:GetService("HttpService")
local BASE = "http://127.0.0.1:34874/studio/checks/"
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SS = game:GetService("ServerStorage")
local TH = require(game.ReplicatedStorage.Shared.TestHooks)
assert(game.ServerScriptService:FindFirstChild("HFB_PhotoModeServer") and SPS:FindFirstChild("HFB_PhotoModeClient"), "PhotoMode: run BuildPhotoMode.lua first")
local tmp = SS:FindFirstChild("TmpChecks")
if not tmp then tmp = Instance.new("Folder") tmp.Name = "TmpChecks" tmp.Parent = SS end
local old = tmp:FindFirstChild("PhotoModePlay") if old then old:Destroy() end
local m = Instance.new("ModuleScript") m.Name = "PhotoModePlay"
m.Source = "return function(...)\n" .. HttpService:GetAsync(BASE .. "PhotoModePlay.lua", true) .. "\nend"
m.Parent = tmp
local pr = SPS:FindFirstChild("HFB_PhotoProbe") if pr then pr:Destroy() end
pr = Instance.new("LocalScript") pr.Name = "HFB_PhotoProbe"
pr.Source = HttpService:GetAsync(BASE .. "PhotoProbe.client.lua", true)
pr.Parent = SPS
local shot = _G.HFB_PHOTO_SHOT or "base"
workspace:SetAttribute("HFB_SaveOff", true)
workspace:SetAttribute("HFB_AgentGuard", os.time() + 3600)
workspace:SetAttribute("HFB_Photo", shot)
print(("PhotoMode check armed for %s: SaveOff, AgentGuard, HFB_Photo set; probe and driver installed (hooks known: %s)"):format(shot, tostring(TH.HOOKS.Photo ~= nil)))
