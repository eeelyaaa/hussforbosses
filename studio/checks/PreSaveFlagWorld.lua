if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- PreSaveFlagWorld (M75-MERGE, 2026-12-02; team/audits/m75-security.md M1. REWRITTEN for REL75-WORLD-1, scripter-rel75b, 2026-12-03).
-- EDIT MODE, holding the studio lock, after a sync:   require(game.ServerStorage.DevSync:Clone()).run("checks/PreSaveFlagWorld.lua")
-- RUN IT BEFORE EVERY "Save to Roblox" (release-readiness.md). Since REL75-WORLD-1 (the manager, 2026-12-03: "let's just make my studio look
-- the way it would look for a player ... ready to publish") the place is SAVED with every Live = true flag's world shown, exactly as a Live
-- server makes it (studio/LiveWorld.lua puts it there). SAFE TO SAVE means, for every flag folder in ServerStorage.FlagWorld, by the Live
-- rule (each flag's CONFIGURED Live value and UNLESS; never a test hook):
--   S1 a shown flag: all its pieces in Workspace.FlagWorld.<FLAG> (only directives left in ServerStorage); its Hide directives' parts in
--      ServerStorage.FlagWorld._held.<FLAG>, each with FW_HeldFrom; every part under its Shift directives' Root carries FW_ShiftFrom
--   S2 a flag that is not shown: no Workspace.FlagWorld.<FLAG>, no _held.<FLAG>, its pieces in ServerStorage
--   S3 nothing else: Workspace.FlagWorld holds only shown flags; FW_ShiftFrom / FW_TagAdded only on parts of shown flags' directives;
--      FW_HeldFrom only on held parts; no HFB_* Workspace attribute (no test hook saved with the place)
-- With Workspace.PreSaveFlagWorldProof = true it first runs the PROOF on a place that passes S1..S3 (and leaves it as it found it):
--   P1 a fresh server with every flag world forced OFF (a fresh FlagWorld copy, rule "off") runs reconcile() + refresh(): nothing of any flag
--      world in Workspace, no _held, no FW_ record (this is how a hook-off Studio run and a six-zone check see it)
--   P2 a fresh server by the Live rule runs reconcile() + refresh() from that: every Workspace part back on its exact parent and CFrame
--   P3 a second fresh server by the Live rule over the already-placed world (the normal server start from the saved place): nothing moves
--      (no double shift, no duplicate), and the S rows still pass
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local passes, fails = 0, 0
local function check(label, ok, detail)
	ok = ok == true
	if ok then passes += 1 else fails += 1 end
	print(("%s PreSaveFlagWorld %s%s"):format(ok and "PASS" or "FAIL", label, detail ~= nil and (" | " .. tostring(detail)) or ""))
end

local F = require(RS.Shared.Config).Features
local tmp = Instance.new("Folder")
tmp.Name = "_PreSaveFW"
tmp.Parent = SS
local function freshFW(rule)
	local m = SSS.Systems.FlagWorld:Clone()
	m.Parent = tmp
	local FW = require(m) :: any
	FW.ruleFn = rule
	return FW
end
local function liveRule(name) return F.configured(name, "Live") end
local LIVE = freshFW(liveRule) -- only for the rule (shown); never applied

local function resolve(path)
	if typeof(path) ~= "string" or path == "" then return nil end
	local at = workspace
	for seg in string.gmatch(path, "[^%.]+") do at = at and at:FindFirstChild(seg) end
	return at
end
local function partsUnder(root)
	local out = {}
	if root:IsA("BasePart") then table.insert(out, root) end
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then table.insert(out, d) end end
	return out
end

-- every Workspace part: full path and CFrame (the world's fingerprint)
local function snapshot()
	local t, n = {}, 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			t[d] = { parent = d.Parent, cf = d.CFrame }
			n += 1
		end
	end
	return t, n
end
local function compare(before, nBefore)
	local moved, off = 0, 0
	for part, r in pairs(before) do
		if part.Parent ~= r.parent then off += 1
		elseif (part.CFrame.Position - r.cf.Position).Magnitude > 1e-4 or not part.CFrame.Rotation:FuzzyEq(r.cf.Rotation, 1e-5) then moved += 1 end
	end
	local _, nAfter = snapshot()
	return off, moved, nAfter
end

local function sRows(tag)
	local store = SS:FindFirstChild("FlagWorld")
	local wsRoot = workspace:FindFirstChild("FlagWorld")
	local heldRoot = store and store:FindFirstChild("_held")
	local badShown, badHidden, extra = {}, {}, {}
	local shiftOk, tagOk = {}, {}
	local nShown = 0
	if store then
		for _, f in ipairs(store:GetChildren()) do
			if f.Name ~= "_held" then
				local want = LIVE.shown(f.Name)
				local inWs = wsRoot and wsRoot:FindFirstChild(f.Name)
				local held = heldRoot and heldRoot:FindFirstChild(f.Name)
				local piecesLeft = 0
				for _, c in ipairs(f:GetChildren()) do if not c:IsA("Configuration") then piecesLeft += 1 end end
				if want then
					nShown += 1
					local why = {}
					if piecesLeft > 0 then table.insert(why, piecesLeft .. " pieces still in ServerStorage") end
					if not inWs or #inWs:GetChildren() == 0 then table.insert(why, "nothing in Workspace.FlagWorld") end
					for _, cfg in ipairs(f:GetChildren()) do
						if cfg:IsA("Configuration") then
							if cfg:GetAttribute("Hide") == true then
								local n, noRec = 0, 0
								if held then for _, h in ipairs(held:GetChildren()) do n += 1; if typeof(h:GetAttribute("FW_HeldFrom")) ~= "string" then noRec += 1 end end end
								if n == 0 or noRec > 0 then table.insert(why, cfg.Name .. ": held " .. n .. ", without record " .. noRec) end
							elseif typeof(cfg:GetAttribute("Shift")) == "Vector3" then
								local root = resolve(cfg:GetAttribute("Root"))
								local ps = root and partsUnder(root) or {}
								local miss = 0
								for _, p in ipairs(ps) do if typeof(p:GetAttribute("FW_ShiftFrom")) ~= "CFrame" then miss += 1 end shiftOk[p] = true end
								if #ps == 0 or miss > 0 then table.insert(why, cfg.Name .. ": " .. #ps .. " parts, " .. miss .. " not shifted") end
							elseif typeof(cfg:GetAttribute("Tag")) == "string" then
								local root = resolve(cfg:GetAttribute("Root") or "Skyline.BigBag")
								if root then for _, p in ipairs(partsUnder(root)) do tagOk[p] = true end end
							end
						end
					end
					if #why > 0 then table.insert(badShown, f.Name .. " (" .. table.concat(why, "; ") .. ")") end
				else
					if inWs or held then table.insert(badHidden, f.Name .. (if inWs then " in Workspace" else "") .. (if held then " held parts" else "")) end
				end
			end
		end
	end
	if wsRoot then
		for _, c in ipairs(wsRoot:GetChildren()) do if not LIVE.shown(c.Name) then table.insert(extra, "Workspace.FlagWorld." .. c.Name) end end
	end
	if heldRoot then
		for _, c in ipairs(heldRoot:GetChildren()) do if not LIVE.shown(c.Name) then table.insert(extra, "_held." .. c.Name) end end
	end
	local strayShift, strayTag, strayHeld = 0, 0, 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			if d:GetAttribute("FW_ShiftFrom") ~= nil and not shiftOk[d] then strayShift += 1 end
			if d:GetAttribute("FW_TagAdded") ~= nil and not tagOk[d] then strayTag += 1 end
			if d:GetAttribute("FW_HeldFrom") ~= nil then strayHeld += 1 end
		end
	end
	local hooks = {}
	-- (the profile guard HFB_AgentGuard / HFB_SaveOff is armed by the loader itself for this run: clear it after, before the save)
	for k in pairs(workspace:GetAttributes()) do if k:sub(1, 4) == "HFB_" and k ~= "HFB_AgentGuard" and k ~= "HFB_SaveOff" then table.insert(hooks, k) end end
	check(tag .. "S1 every Live-shown flag world is fully shown with its records (" .. nShown .. " flags)", #badShown == 0, table.concat(badShown, " | "))
	check(tag .. "S2 no world of a flag that is not shown by the Live rule is in Workspace or held", #badHidden == 0, table.concat(badHidden, ", "))
	check(tag .. "S3 nothing else: no stray Workspace.FlagWorld / _held folder, no stray FW_ record, no HFB_ test hook on Workspace (the guard pair excepted)",
		#extra == 0 and strayShift == 0 and strayTag == 0 and strayHeld == 0 and #hooks == 0,
		("extra %s; stray shift %d tag %d held-in-Workspace %d; hooks %s"):format(table.concat(extra, ","), strayShift, strayTag, strayHeld, table.concat(hooks, ",")))
	return #badShown == 0 and #badHidden == 0 and #extra == 0 and strayShift == 0 and strayTag == 0 and strayHeld == 0
end

local proof = workspace:GetAttribute("PreSaveFlagWorldProof") == true
workspace:SetAttribute("PreSaveFlagWorldProof", nil)

local ok, err = pcall(function()
	if proof then
		if not sRows("P0 (before the proof) ") then
			check("P0 the place passes S1..S3 before the proof (else the proof would disturb a world in an unknown state)", false)
		else
			local before, nBefore = snapshot()
			-- P1
			local OFF = freshFW(function() return false end)
			local n1 = OFF.reconcile()
			OFF.refresh()
			local recs = 0
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("BasePart") and (d:GetAttribute("FW_ShiftFrom") ~= nil or d:GetAttribute("FW_TagAdded") ~= nil) then recs += 1 end
			end
			local store = SS:FindFirstChild("FlagWorld")
			local z7 = store and store:FindFirstChild("ZONE7")
			check("P1 every flag world forced off (a fresh server): no Workspace.FlagWorld, no _held, no FW_ record; ZONE7's pieces back in ServerStorage",
				workspace:FindFirstChild("FlagWorld") == nil and (store == nil or store:FindFirstChild("_held") == nil) and recs == 0 and z7 ~= nil and z7:FindFirstChild("Hazard_7") ~= nil and n1.stuck == 0,
				("put back pieces %d held %d shifted %d tags %d stuck %d; records left %d"):format(n1.pieces, n1.unheld, n1.shifted, n1.tags, n1.stuck, recs))
			local endWall = resolve("Zones.Z6.Region.Walls.End")
			check("P1b the six-zone world: zone 6's end wall and its blocker back in Workspace", endWall ~= nil and resolve("Zones.Z6.Region.Guards.End") ~= nil)
			-- P2
			local ON = freshFW(liveRule)
			ON.reconcile()
			ON.refresh()
			local off2, moved2, nAfter2 = compare(before, nBefore)
			check("P2 a fresh server by the Live rule from the six-zone world: every Workspace part on its exact old parent and CFrame (the saved world again)",
				off2 == 0 and moved2 == 0 and nAfter2 == nBefore, ("parts %d -> %d, off parent %d, moved %d"):format(nBefore, nAfter2, off2, moved2))
			-- P3
			local AGAIN = freshFW(liveRule)
			local n3 = AGAIN.reconcile()
			AGAIN.refresh()
			local off3, moved3, nAfter3 = compare(before, nBefore)
			check("P3 a second server start over the already-placed world (reconcile + refresh): nothing moves, no double shift, no duplicate",
				off3 == 0 and moved3 == 0 and nAfter3 == nBefore and n3.stuck == 0, ("parts %d -> %d, off parent %d, moved %d; reconcile pieces %d shifted %d"):format(nBefore, nAfter3, off3, moved3, n3.pieces, n3.shifted))
		end
	end
	sRows("")
end)
if not ok then check("ran without an error", false, err) end
tmp:Destroy()
print(("PreSaveFlagWorld: %d passed, %d failed%s"):format(passes, fails, if fails == 0 then " (SAFE TO SAVE: every Live flag's world shown, nothing of an off flag)" else " (DO NOT SAVE: run studio/LiveWorld.lua, then this again)"))
