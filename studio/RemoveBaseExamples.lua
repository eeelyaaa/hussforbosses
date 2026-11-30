if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Takes the Studio-only base examples out of the place (M6-BX; run before publishing; BuildBaseExamples.lua puts them back).
local o = workspace:FindFirstChild("BaseExamples") if o then o:Destroy() end
local g = game.ServerScriptService:FindFirstChild("HFB_BaseExamplesGuard") if g then g:Destroy() end
print(("RemoveBaseExamples: %s base examples removed"):format((workspace:FindFirstChild("BaseExamples") == nil and game.ServerScriptService:FindFirstChild("HFB_BaseExamplesGuard") == nil) and "PASS" or "FAIL"))
