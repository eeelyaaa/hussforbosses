if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Ends FightCamWall (edit mode, play stopped): removes the probe and clears every HFB_ Workspace attribute.
local n = 0
for k in pairs(workspace:GetAttributes()) do
	if k:sub(1, 4) == "HFB_" then workspace:SetAttribute(k, nil) n += 1 end
end
local s = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("HFB_FightCamWallProbe")
if s then s:Destroy() end
local left = 0
for k in pairs(workspace:GetAttributes()) do if k:sub(1, 4) == "HFB_" then left += 1 end end
print(("FightCamWallEnd: %s %d attributes cleared, probe %s, %d HFB_ attributes left"):format(left == 0 and "PASS" or "FAIL", n, s and "removed" or "was not there", left))
