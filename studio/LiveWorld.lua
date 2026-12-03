if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- LiveWorld (REL75-WORLD-1, scripter-rel75b, 2026-12-03). The manager, 2026-12-03: "let's just make my studio look the way it would look for
-- a player. like no flags, nothign, ready to publish." EDIT MODE, holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua")                                   show (the default)
--   workspace:SetAttribute("LiveWorldMode", "hide"); require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua")   hide
-- show: the place gets every flag world exactly as a Live server makes it: a fresh copy of Systems/FlagWorld whose rule reads each flag's
--       CONFIGURED Live value (no test hooks; FlagWorld.ruleFn) runs reconcile() (everything back to storage) and then refresh(). So every
--       Live = true flag's pieces stand in Workspace.FlagWorld.<FLAG>, its Hide directives' parts wait in ServerStorage.FlagWorld._held, its
--       Shift directives' parts are moved, with the same FW_ records a server writes; a Live = false flag's world stays in ServerStorage.
--       Idempotent (reconcile first). This is the state the place is SAVED in (checks/PreSaveFlagWorld.lua says SAFE TO SAVE only then).
-- hide: reconcile() only: every flag world back in ServerStorage (the built state). The build scripts (BuildZone7, BuildLaneEnd,
--       BuildHazards, BuildZone7Tease, BuildMeterTube, SetupBosses) and the edit checks that flip flag worlds themselves (WorldZ7, Z7Setup) run
--       hide first and show last, so they keep working from the built state and leave the place in the saved state.
-- A server start needs nothing from this: Systems/FlagWorld.start() reconciles and refreshes by the server's own flags.
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")

local mode = workspace:GetAttribute("LiveWorldMode")
workspace:SetAttribute("LiveWorldMode", nil)
if mode ~= "hide" then
	mode = "show"
end
local src = SSS:FindFirstChild("Systems") and SSS.Systems:FindFirstChild("FlagWorld")
assert(src, "LiveWorld: Systems/FlagWorld missing (sync first)")
local box = Instance.new("Folder")
box.Name = "_LiveWorldTmp"
box.Parent = SS
local ok, err = pcall(function()
	local copy = src:Clone()
	copy.Parent = box
	local FW = require(copy :: any) -- a fresh copy: its own empty record, never started (no listeners)
	local F = require(RS.Shared.Config).Features
	FW.ruleFn = function(name: string): boolean
		return F.configured(name, "Live")
	end
	local n = FW.reconcile()
	local shown = {}
	if mode == "show" then
		FW.refresh()
		for flag, st in pairs(FW.state()) do
			if st.shown then
				table.insert(shown, ("%s (pieces %d, held %d, shifted %d, tagged %d)"):format(flag, st.pieces, st.held, st.shifted, st.tagged))
			end
		end
		table.sort(shown)
	end
	print(("PASS LiveWorld %s: reconcile put back %d pieces, %d held, %d shifted, %d tags%s"):format(mode, n.pieces, n.unheld, n.shifted, n.tags,
		if mode == "show" then "; shown by the Live rule: " .. (if #shown > 0 then table.concat(shown, "; ") else "none") else ""))
	if n.stuck > 0 then
		print(("FAIL LiveWorld: %d held parts had no FW_HeldFrom record and stay in ServerStorage.FlagWorld._held"):format(n.stuck))
	end
end)
box:Destroy()
if not ok then
	print("FAIL LiveWorld: " .. tostring(err))
end
