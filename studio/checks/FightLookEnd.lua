if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Ends FightLook (edit mode, play stopped): removes ServerScriptService.HFB_FightLookServer and clears every HFB_ Workspace attribute.
local n = 0
for _, a in ipairs({ workspace }) do
	for k in pairs(a:GetAttributes()) do
		if k:sub(1, 4) == "HFB_" then a:SetAttribute(k, nil) n += 1 end
	end
end
local s = game:GetService("ServerScriptService"):FindFirstChild("HFB_FightLookServer")
if s then s:Destroy() end
local left = 0
for k in pairs(workspace:GetAttributes()) do if k:sub(1, 4) == "HFB_" then left += 1 end end
print(("FightLookEnd: %s %d attributes cleared, script %s, %d HFB_ attributes left"):format(left == 0 and "PASS" or "FAIL", n, s and "removed" or "was not there", left))
