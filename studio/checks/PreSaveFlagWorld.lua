if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- PreSaveFlagWorld (M75-MERGE, 2026-12-02; team/audits/m75-security.md M1). EDIT MODE, holding the studio lock, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/PreSaveFlagWorld.lua")
-- RUN IT BEFORE EVERY "Save to Roblox" (release-readiness.md, bug-fix builds). It FAILS while any flag's world is shown in the place:
--   S1 no Workspace.FlagWorld (a shown flag world), S2 no ServerStorage.FlagWorld._held (released parts a Hide directive took out),
--   S3 no part in Workspace carries a FlagWorld record (FW_HeldFrom / FW_ShiftFrom / FW_TagAdded: a Shift or Tag still applied).
-- With Workspace.PreSaveFlagWorldProof = true it first runs the PROOF (the place must pass S1..S3 before it starts):
--   P1 ZONE7 shown by a fresh FlagWorld (hook on): pieces in Workspace.FlagWorld.ZONE7, zone 6's end wall held, the Big Bag shifted
--   P2 a fresh start with ZONE7 forced OFF (REL75: ZONE7 is Live; this proves the reconcile, not the Live value): a second fresh FlagWorld runs reconcile() + apply("ZONE7") as start() does: nothing of
--      zone 7 is left in Workspace (no FlagWorld folder, no Z7Templates, no Hazard_7), the held parts are back under their exact parents,
--      every Workspace part is on its exact old CFrame (the world hash before = after), ServerStorage.FlagWorld._held gone
--   The proof clears its hook and leaves the place as it found it.
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")

local passes, fails = 0, 0
local function check(label, ok, detail)
	ok = ok == true
	if ok then passes += 1 else fails += 1 end
	print(("%s PreSaveFlagWorld %s%s"):format(ok and "PASS" or "FAIL", label, detail ~= nil and (" | " .. tostring(detail)) or ""))
end

local ATTRS = { "FW_HeldFrom", "FW_ShiftFrom", "FW_TagAdded" }
local function records(): number
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			for _, a in ipairs(ATTRS) do
				if d:GetAttribute(a) ~= nil then n += 1 break end
			end
		end
	end
	return n
end
local function heldRoot()
	local s = SS:FindFirstChild("FlagWorld")
	return s and s:FindFirstChild("_held")
end
local function state()
	return workspace:FindFirstChild("FlagWorld") == nil, heldRoot() == nil, records()
end
-- every Workspace part outside Workspace.FlagWorld: parent path and CFrame
local function snapshot()
	local t, n = {}, 0
	local fw = workspace:FindFirstChild("FlagWorld")
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and not (fw and d:IsDescendantOf(fw)) then
			t[d] = { parent = d.Parent, cf = d.CFrame }
			n += 1
		end
	end
	return t, n
end

local proof = workspace:GetAttribute("PreSaveFlagWorldProof") == true
workspace:SetAttribute("PreSaveFlagWorldProof", nil)

if proof then
	local noWs, noHeld, nRec = state()
	if not (noWs and noHeld and nRec == 0) then
		check("P0 the place is clean before the proof (else the proof would disturb a shown world)", false, ("FlagWorld in Workspace %s, _held %s, records %d"):format(tostring(not noWs), tostring(not noHeld), nRec))
	else
		local tmp = Instance.new("Folder")
		tmp.Name = "_PreSaveFW"
		tmp.Parent = SS
		local function freshFW()
			local m = SSS.Systems.FlagWorld:Clone()
			m.Parent = tmp
			return require(m) :: any
		end
		local before, nBefore = snapshot()
		local hadHook = workspace:GetAttribute("HFB_Flag_ZONE7")
		local ok, err = pcall(function()
			-- P1: show ZONE7
			workspace:SetAttribute("HFB_Flag_ZONE7", "on")
			local A = freshFW()
			A.apply("ZONE7")
			local wsZ = workspace:FindFirstChild("FlagWorld") and workspace.FlagWorld:FindFirstChild("ZONE7")
			local held = heldRoot() and heldRoot():FindFirstChild("ZONE7")
			local nHeld = held and #held:GetChildren() or 0
			local nShift = 0
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("BasePart") and typeof(d:GetAttribute("FW_ShiftFrom")) == "CFrame" then nShift += 1 end
			end
			check("P1 ZONE7 shown (as a place saved mid-check would be): pieces in Workspace.FlagWorld.ZONE7 (Z7Templates among them), zone 6's end wall held with its record, the Big Bag shifted with its record",
				wsZ ~= nil and wsZ:FindFirstChild("Z7Templates") ~= nil and nHeld > 0 and nShift > 0, ("pieces %d held %d shifted %d"):format(wsZ and #wsZ:GetChildren() or 0, nHeld, nShift))
			-- P2: a fresh server with the flag forced off, no in-memory record
			workspace:SetAttribute("HFB_Flag_ZONE7", "off")
			local B = freshFW()
			local n = B.reconcile()
			B.apply("ZONE7")
			local leaked = {}
			for _, d in ipairs(workspace:GetDescendants()) do
				if d.Name == "Z7Templates" or d.Name == "Hazard_7" or (d:IsA("Model") and typeof(d:GetAttribute("CreatureId")) == "string" and string.match(d:GetAttribute("CreatureId"), "^z7_")) then
					table.insert(leaked, d:GetFullName())
				end
			end
			check("P2a fresh start with ZONE7 forced off: reconcile put the pieces back (no Workspace.FlagWorld, nothing of zone 7 in Workspace)",
				workspace:FindFirstChild("FlagWorld") == nil and #leaked == 0 and n.pieces > 0, ("counts pieces %d unheld %d stuck %d shifted %d tags %d; leaked %s"):format(n.pieces, n.unheld, n.stuck, n.shifted, n.tags, table.concat(leaked, ","):sub(1, 300)))
			local moved, missing = 0, 0
			for part, r in pairs(before) do
				if part.Parent ~= r.parent then
					missing += 1
				elseif (part.CFrame.Position - r.cf.Position).Magnitude > 1e-4 then
					moved += 1
				end
			end
			local _, nAfter = snapshot()
			check("P2b zone 6's end wall and blocker are back under their exact parents and the Big Bag on its exact CFrame (every Workspace part as before)",
				missing == 0 and moved == 0 and nAfter == nBefore and n.unheld > 0 and n.stuck == 0 and n.shifted > 0, ("parts %d -> %d, off parent %d, moved %d"):format(nBefore, nAfter, missing, moved))
			check("P2c ServerStorage.FlagWorld._held is gone and no part keeps a FlagWorld record", heldRoot() == nil and records() == 0, records())
			check("P2d ZONE7's pieces are all back in ServerStorage.FlagWorld.ZONE7 (Z7Templates included)", SS.FlagWorld:FindFirstChild("ZONE7") ~= nil and SS.FlagWorld.ZONE7:FindFirstChild("Z7Templates") ~= nil)
		end)
		if not ok then check("the proof ran without an error", false, err) end
		workspace:SetAttribute("HFB_Flag_ZONE7", hadHook)
		tmp:Destroy()
	end
end

local noWs, noHeld, nRec = state()
check("S1 no Workspace.FlagWorld (no flag's world is shown in the place to be saved)", noWs)
check("S2 no ServerStorage.FlagWorld._held (no released part is held out of the world)", noHeld)
check("S3 no Workspace part carries a FlagWorld record (FW_HeldFrom / FW_ShiftFrom / FW_TagAdded)", nRec == 0, nRec)
print(("PreSaveFlagWorld: %d passed, %d failed%s"):format(passes, fails, if fails == 0 then " (SAFE TO SAVE)" else " (DO NOT SAVE: switch the flag worlds off first)"))
