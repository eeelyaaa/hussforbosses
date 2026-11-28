if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3 close (builder-closefix, 2026-11-28): removes the M1 leftovers that float in the finished hub (candidates for "a slab over the hub's back wall", F7):
--   Workspace.Sight.WindmillStandIn (BuildSlice's 6 x 6 x 44 tower; BuildZones already removes it when it runs, this catches a place where it did not),
--   Workspace.StudProof (SetupStud's proof strip at Y up to ~50 far from the hub) and StarterGui.StudProofUi (checks/UiStudProof's proof UI), if present.
-- Kept on purpose: Workspace.Sight.BagPadEye (a transparent 0.5 stud marker; checks/GreyboxMeasure reads it). The MaterialService.StudProof_A / _B variants stay too
-- (nothing is drawn with them; remove by hand if wanted).
-- Lookups that still name them (none in src/): studio/checks/GreyboxMeasure.lua reads Sight.WindmillStandIn (an M1 measurement, now not runnable), studio/BuildSlice.lua and
-- studio/SetupStud.lua build them (M1 scripts, not in the M3 run order), studio/checks/StudLookCheck.lua tolerates both missing.
--   require(game.ServerStorage.DevSync:Clone()).run("RemoveM1Leftovers.lua")      Re-runnable; edit mode; save the place afterwards.
local removed = {}
local function take(inst, label)
	if inst then
		local n = 0
		for _, d in ipairs(inst:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
		if inst:IsA("BasePart") then n += 1 end
		table.insert(removed, ("%s (%s, %d parts)"):format(label, inst.ClassName, n))
		inst:Destroy()
	end
end
local sight = workspace:FindFirstChild("Sight")
take(sight and sight:FindFirstChild("WindmillStandIn"), "Workspace.Sight.WindmillStandIn")
take(workspace:FindFirstChild("StudProof"), "Workspace.StudProof")
take(game:GetService("StarterGui"):FindFirstChild("StudProofUi"), "StarterGui.StudProofUi")
for _, l in ipairs(removed) do print("RemoveM1Leftovers: removed " .. l) end
local left = (sight and sight:FindFirstChild("WindmillStandIn")) or workspace:FindFirstChild("StudProof") or game:GetService("StarterGui"):FindFirstChild("StudProofUi")
print(("RemoveM1Leftovers: %s, %d removed%s"):format(left == nil and "PASS" or "FAIL", #removed, #removed == 0 and " (none was present)" or ""))
