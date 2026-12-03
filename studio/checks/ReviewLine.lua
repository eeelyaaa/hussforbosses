if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ReviewLine check (M75-LAB, animator-vfx). EDIT MODE, studio lock held. Runs the WHOLE cycle and leaves the lab BUILT:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ReviewLine.lua")
-- A  built (builds it if absent): every boss id (Ids.ALL_CREATURES, Ids.CREATURES_Z7, Ids.SPECIALS) has a stand, a clone and a plate; one root Model (Persistent) holds
--    everything; the three scripts exist; the hub pad is on the hub floor, flat, and its LabTarget lands in the lab; the return pad lands at the hub spawn; no pad has a
--    prompt; the lab clears the map; templates untouched (same count, same pivots as before).
-- B  removed (runs RemoveReviewLine.lua): no ReviewLine, no HFB_ReviewLine* script anywhere, no part named like a lab piece left, and the hub is unchanged: a digest of
--    every BasePart in the Workspace (name, position, size) taken before the removal (outside the root) equals the digest after.
-- C  built again (BuildReviewLine.lua), A repeated. Ends with the lab built.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SPS = game.StarterPlayer.StarterPlayerScripts
local passed, failed = 0, 0
local function C(label, ok, detail)
	if ok then passed += 1 else failed += 1 end
	print(("ReviewLine: %s %s%s"):format(ok and "PASS" or "FAIL", label, (not ok and detail ~= nil) and (" (" .. tostring(detail) .. ")") or ""))
end
local Ids = require(RS.Shared.Ids)
local function run(f) require(SS.DevSync:Clone()).run(f) end

local function digest(skip)
	local n, h = 0, 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and not (skip and d:IsDescendantOf(skip)) then
			n += 1
			local p, s = d.Position, d.Size
			h = (h * 31 + #d.Name + math.floor(p.X * 10 + 0.5) * 7 + math.floor(p.Y * 10 + 0.5) * 13 + math.floor(p.Z * 10 + 0.5) * 17 + math.floor(s.X * 10 + 0.5) * 3 + math.floor(s.Y * 10 + 0.5) * 5 + math.floor(s.Z * 10 + 0.5) * 11) % 2147483647
		end
	end
	return n, h
end
local function templatePivots()
	local out, n = {}, 0
	for _, r in ipairs({ workspace, SS:FindFirstChild("FlagWorld"), SS:FindFirstChild("HFB_FlagTemplates") }) do
		if r then
			for _, d in ipairs(r:GetDescendants()) do
				local lab = workspace:FindFirstChild("ReviewLine")
				if d:IsA("Model") and d.Name:match("^Boss_") and not (lab and d:IsDescendantOf(lab)) then
					n += 1
					out[d:GetFullName()] = tostring(d:GetPivot())
				end
			end
		end
	end
	return n, out
end

local function builtChecks(tag)
	local root = workspace:FindFirstChild("ReviewLine")
	C(tag .. " Workspace.ReviewLine is one Persistent Model", root ~= nil and root:IsA("Model") and root.ModelStreamingMode == Enum.ModelStreamingMode.Persistent)
	if not root then return end
	local need = {}
	for _, id in ipairs(Ids.ALL_CREATURES) do need[id] = true end
	for _, id in ipairs(Ids.CREATURES_Z7) do need[id] = true end
	for _, id in ipairs(Ids.SPECIALS) do need[id] = true end
	local cnt, bad = 0, {}
	for id in pairs(need) do
		cnt += 1
		local nm = "Boss_" .. id
		local ok = root.Stands:FindFirstChild("Stand_" .. nm) and root.Bosses:FindFirstChild(nm) and root.Plates:FindFirstChild("Plate_" .. nm)
		if not ok then table.insert(bad, id) end
		local st = root.Stands:FindFirstChild("Stand_" .. nm)
		if st and not (st:FindFirstChild("HoldPrompt") and st:FindFirstChild("NextPrompt")) then table.insert(bad, id .. "(prompts)") end
	end
	C(("%s every boss id (%d: zones 1-6 + bag boss + zone 7's ten + the specials) has a stand, a clone and a plate"):format(tag, cnt), #bad == 0, table.concat(bad, ", "))
	C(tag .. " the specials and zone 7 are in the line", root.Bosses:FindFirstChild("Boss_sp_champ") and root.Bosses:FindFirstChild("Boss_sp_giant") and root.Bosses:FindFirstChild("Boss_sp_scrap") and root.Bosses:FindFirstChild("Boss_z7_t6b") == nil and root.Bosses:FindFirstChild("Boss_z7_t4b") ~= nil)
	C(tag .. " only clones: no lab boss carries a tag", (function() for _, d in ipairs(root.Bosses:GetDescendants()) do if #game:GetService("CollectionService"):GetTags(d) > 0 then return false end end return true end)())
	for _, n in ipairs({ { SPS, "HFB_ReviewLine" }, { SPS, "HFB_ReviewLineDriver" }, { game.ServerScriptService, "HFB_ReviewLineGuard" } }) do
		C(tag .. " script " .. n[2], n[1]:FindFirstChild(n[2]) ~= nil)
	end
	local go, back = root:FindFirstChild("GoPad"), root:FindFirstChild("ReturnPad")
	C(tag .. " GoPad (hub) and ReturnPad (lab) exist, no prompt, LabTarget set", go ~= nil and back ~= nil and not go:FindFirstChildWhichIsA("ProximityPrompt") and not back:FindFirstChildWhichIsA("ProximityPrompt") and go:GetAttribute("LabTarget") == "LineSpawn" and back:GetAttribute("LabTarget") == "HomeSpawn")
	if go then
		local sp = workspace:FindFirstChild("SpawnLocation")
		C(tag .. " GoPad is on the hub floor (same level as the spawn) and 14+ studs from it", sp ~= nil and math.abs((go.Position.Y - 0.15 - 0) - (sp.Position.Y - sp.Size.Y / 2)) < 1 and (Vector3.new(go.Position.X, 0, go.Position.Z) - Vector3.new(sp.Position.X, 0, sp.Position.Z)).Magnitude >= 14, ("%.1f, %.1f, %.1f"):format(go.Position.X, go.Position.Y, go.Position.Z))
		local ls = root:FindFirstChild("LineSpawn")
		C(tag .. " LineSpawn is in the lab (Y > 90, Z < -300) and 12+ studs from every pad in it", ls ~= nil and ls.Position.Y > 90 and ls.Position.Z < -300 and (function() for _, d in ipairs(root:GetChildren()) do if d:GetAttribute("LabTarget") and d ~= go and (d.Position - ls.Position).Magnitude < 12 then return false end end return true end)())
	end
	local floor = root:FindFirstChild("Floor")
	local lop = OverlapParams.new() lop.FilterType = Enum.RaycastFilterType.Exclude lop.FilterDescendantsInstances = { root }
	local n = 0
	if floor then for _, p in ipairs(workspace:GetPartBoundsInBox(floor.CFrame * CFrame.new(0, 35, 0), floor.Size + Vector3.new(20, 90, 20), lop)) do if p ~= workspace.Terrain then n += 1 end end end
	C(tag .. " the lab is clear of the map (no foreign part in its volume)", floor ~= nil and n == 0, n)
	-- no coplanar same-facing faces among the lab's own big parts: the floor top (Y 100) vs every part's top: nothing else has a top at 100
	local z = 0
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") and d ~= floor and d.Transparency < 1 and math.abs((d.Position.Y + d.Size.Y / 2) - 100) < 0.002 and d.Size.X > 3 and d.Position.Y > 90 then z += 1 end end
	C(tag .. " no part has its top face coplanar with the lab floor", z == 0, z)
end

-- A: built (build it if absent)
if not workspace:FindFirstChild("ReviewLine") then run("BuildReviewLine.lua") end
local tn, tp = templatePivots()
builtChecks("A")
local root = workspace.ReviewLine
local n1, h1 = digest(root)
-- B: removed
run("RemoveReviewLine.lua")
C("B no Workspace.ReviewLine", workspace:FindFirstChild("ReviewLine") == nil)
local left = {}
for _, p in ipairs({ { SPS, "HFB_ReviewLine" }, { SPS, "HFB_ReviewLineDriver" }, { game.ServerScriptService, "HFB_ReviewLineGuard" } }) do
	if p[1]:FindFirstChild(p[2]) then table.insert(left, p[2]) end
end
for _, d in ipairs(game:GetDescendants()) do
	if d.Name:match("^HFB_ReviewLine") or d.Name == "ReviewLine" or d.Name == "GoPad" or d.Name == "ReturnPad" or d.Name == "LineSpawn" or d.Name == "HomeSpawn" or d.Name:match("^Stand_Boss_") or d.Name:match("^Plate_Boss_") then
		if d ~= script and not d:IsDescendantOf(game:GetService("Players")) then table.insert(left, d:GetFullName()) end
	end
end
C("B nothing of the lab is left anywhere in the DataModel", #left == 0, table.concat(left, ", "))
local n2, h2 = digest(nil)
C(("B the hub is unchanged: %d parts and the same digest as before the removal (digest %d vs %d, parts %d vs %d)"):format(n2, h1, h2, n1, n2), n1 == n2 and h1 == h2)
C("B the start switch is cleared", workspace:GetAttribute("HFB_StartAtReviewLine") == nil)
local tn2, tp2 = templatePivots()
local moved = {}
for k, v in pairs(tp) do if tp2[k] ~= v then table.insert(moved, k) end end
C(("B the %d boss templates are untouched (same pivots)"):format(tn), tn == tn2 and #moved == 0, table.concat(moved, ", "))
-- C: built again
run("BuildReviewLine.lua")
builtChecks("C")
print(("ReviewLine: SUMMARY %d PASS, %d FAIL (lab left BUILT)"):format(passed, failed))
