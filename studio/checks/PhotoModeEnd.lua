if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Photo helper check, EDIT MODE, last: removes the probe and the play driver, clears every HFB_ hook this check or the helper left, and says what remains.
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local pr = SPS:FindFirstChild("HFB_PhotoProbe") if pr then pr:Destroy() end
local tmp = game.ServerStorage:FindFirstChild("TmpChecks")
local d = tmp and tmp:FindFirstChild("PhotoModePlay") if d then d:Destroy() end
if tmp and #tmp:GetChildren() == 0 then tmp:Destroy() end
require(game.ReplicatedStorage.Shared.TestHooks).clearAll()
local left = {}
for k in pairs(workspace:GetAttributes()) do if k ~= "HussForBosses" then table.insert(left, k) end end
print(("PhotoModeEnd: %s Workspace attributes besides HussForBosses: %s"):format(#left == 0 and "PASS" or "FAIL", #left == 0 and "none" or table.concat(left, ",")))
