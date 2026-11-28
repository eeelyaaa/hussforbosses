if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F8 (tech-lead): removes the plot parts of the retired lock (the pad and the board, tags HFB_LockPad / HFB_LockBoard)
-- from every plot in the place. BuildSlice.lua no longer builds them. Edit mode, studio lock held:
--   require(game.ServerStorage.DevSync:Clone()).run("RemoveRetiredPlotParts.lua")
-- Safe to run again (prints PASS when none is left). Save the place afterwards.
local CollectionService = game:GetService("CollectionService")
local removed = 0
for _, tag in ipairs({ "HFB_LockPad", "HFB_LockBoard" }) do
	for _, o in ipairs(CollectionService:GetTagged(tag)) do
		if o:IsDescendantOf(workspace) then
			o:Destroy()
			removed += 1
		end
	end
end
local plots = workspace:FindFirstChild("Plots")
if plots then
	for _, o in ipairs(plots:GetDescendants()) do
		if o.Name == "LockPad" or o.Name == "LockBoard" then
			o:Destroy()
			removed += 1
		end
	end
end
local left = #CollectionService:GetTagged("HFB_LockPad") + #CollectionService:GetTagged("HFB_LockBoard")
print(("RemoveRetiredPlotParts: removed %d; %s %d left"):format(removed, if left == 0 then "PASS" else "FAIL", left))
