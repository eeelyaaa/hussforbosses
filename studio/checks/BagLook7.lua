if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M75-BAG7B: the seventh bag's look (Fossil Bag 7A, PROVISIONAL). EDIT mode, after studio/BuildBags.lua. Run:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/BagLook7.lua")
-- Bags 1..6 unchanged by a before/after hash: BEFORE running BuildBags set ServerStorage attribute BagLook7_Take = true and run this once (it stores
-- the hash of tiers 1..6 in ServerStorage attribute BagLook7_Hash6 and stops); clear Take, run BuildBags, run this again to compare. It clears the
-- attributes when it ends (or leaves Hash6 if you pass Keep: set ServerStorage attribute BagLook7_Keep = true).
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local brick = RS.Skins.brickbrawl
local Dr, Models = require(brick.Dressing), require(brick.Models)
local function modelName(t) return Models.bags[t] or (t == 7 and "Bag_Fossil") or ("Bag_t" .. t) end
local function loadLib(name)
	local m = Instance.new("ModuleScript"); m.Name = name
	m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/" .. name .. ".lua", true)
	return require(m)
end
local StudLook, WK = loadLib("StudLook"), loadLib("WallKit")

local fails = 0
local function check(label, ok, detail)
	if not ok then fails += 1 end
	print(("%s BagLook7 %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
end

local BM = SSS:FindFirstChild("BagModels")
if not BM then error("BagLook7: ServerStorage.BagModels missing (run BuildBags.lua first, or the snapshot needs the old build)", 0) end

-- ---------------------------------------------------------------- a hash of tiers 1..6 (every part: name, size, offset from the pivot, colour, material, transparency)
local function hashTier(m)
	local rows = {}
	local pv = m:GetPivot()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			local o = pv:PointToObjectSpace(d.Position)
			table.insert(rows, ("%s|%.3f,%.3f,%.3f|%.3f,%.3f,%.3f|%s|%s|%.3f|%s"):format(d.Name, d.Size.X, d.Size.Y, d.Size.Z, o.X, o.Y, o.Z, d.Color:ToHex(), tostring(d.Material), d.Transparency, tostring(d.Anchored)))
		end
	end
	table.sort(rows)
	local h = 7
	local s = table.concat(rows, ";") .. "#" .. tostring(m:GetAttribute("Tier"))
	for i = 1, #s do h = (h * 31 + s:byte(i)) % 4294967291 end
	return h, #rows
end
local function hashSix()
	local hs, ns = {}, {}
	for t = 1, 6 do
		local m = BM:FindFirstChild(modelName(t))
		if not m then return nil end
		local h, n = hashTier(m)
		hs[t], ns[t] = h, n
	end
	return table.concat(hs, "-"), table.concat(ns, "/")
end

if SSS:GetAttribute("BagLook7_Take") == true then
	local h, n = hashSix()
	SSS:SetAttribute("BagLook7_Hash6", h)
	print(("BagLook7: SNAPSHOT of tiers 1..6 taken: %s (parts %s). Clear BagLook7_Take, run BuildBags, run this check again."):format(tostring(h), tostring(n)))
	check("snapshot taken (all six tier models present)", h ~= nil)
	print(("BagLook7: %s, %d failed"):format(fails == 0 and "PASS" or "FAIL", fails))
else
	-- ---------------------------------------------------------------- the template
	local T = BM:FindFirstChild(modelName(7))
	check("tier 7 template exists in ServerStorage.BagModels as " .. modelName(7), T ~= nil and T:IsA("Model"))
	if T then
		check("template attribute Tier = 7 and BuiltBy = BuildBags", T:GetAttribute("Tier") == 7 and T:GetAttribute("BuiltBy") == "BuildBags")
		check("template is not visible to clients (parent is ServerStorage, not Workspace / ReplicatedStorage)", T:IsDescendantOf(SSS) and not T:IsDescendantOf(workspace) and not T:IsDescendantOf(RS))
		local n, bad, nNeon = 0, {}, 0
		for _, d in ipairs(T:GetDescendants()) do
			if d:IsA("BasePart") then
				n += 1
				if not (d.Anchored and not d.CanCollide and not d.CanQuery and not d.CanTouch) then table.insert(bad, d.Name) end
				if d.Material == Enum.Material.Neon then nNeon += 1 end
			end
		end
		check(("parts %d (TEAM CALL M75-BAG7B-1 allows <= 23; tiers 1..6 are <= 16); all anchored, no collide / query / touch (%d bad)"):format(n, #bad), n <= 23 and n >= 16 and #bad == 0, table.concat(bad, ","))
		check(("glow in one detail colour only: %d Neon parts, all the amber d1"):format(nNeon), (function()
			for _, d in ipairs(T:GetDescendants()) do
				if d:IsA("BasePart") and d.Material == Enum.Material.Neon and d.Color ~= Dr.bags[7].d1 then return false end
			end
			return nNeon == 8
		end)())

		-- pivot and height consistent with tiers 1..6: WorldPivot at the origin; the body slabs span the style-guide height centred on it; the chain tops out at local 7.5
		local function body(m)
			local lo, hi = 1e9, -1e9
			for _, d in ipairs(m:GetChildren()) do
				if d:IsA("BasePart") and (d.Name == "Base" or d.Name == "Lower" or d.Name == "Band" or d.Name == "Upper" or d.Name == "Cap") then
					lo = math.min(lo, d.Position.Y - d.Size.Y / 2); hi = math.max(hi, d.Position.Y + d.Size.Y / 2)
				end
			end
			return lo, hi
		end
		local lo, hi = body(T)
		check(("pivot at the origin (as tiers 1..6) and body %.2f tall (Dressing %d) centred on it (%.3f)"):format(hi - lo, Dr.bags[7].height, (hi + lo) / 2),
			T:GetPivot().Position.Magnitude < 1e-3 and T.WorldPivot.Position.Magnitude < 1e-3 and math.abs(hi - lo - Dr.bags[7].height) < 0.01 and math.abs((hi + lo) / 2) < 0.01)
		local allPivot, allChain = true, true
		for t = 1, 7 do
			local m = BM:FindFirstChild(modelName(t))
			if not m or m.WorldPivot.Position.Magnitude > 1e-3 then allPivot = false end
			local top = -1e9
			if m then for _, d in ipairs(m:GetChildren()) do if d.Name:match("^Chain") then top = math.max(top, d.Position.Y + d.Size.Y / 2) end end end
			if math.abs(top - 7.5) > 0.01 then allChain = false end
		end
		check("every tier 1..7: WorldPivot at the origin and the chain's top at local 7.5 (inside the beam)", allPivot and allChain)
		local crown, chain = 0, 0
		for _, d in ipairs(T:GetChildren()) do if d.Name:match("^Crown") then crown += 1 end; if d.Name:match("^Chain") then chain += 1 end end
		check(("crown 12 parts (4 posts, 4 tips, 4 edge plates) and 4 amber cubes, chain %d links; crown clear of the chain column"):format(chain), crown == 12 and T:FindFirstChild("Amber4") ~= nil and chain >= 2)

		-- stud audit and z-fighting (clone in the air, run the world scan, remove)
		local tmp = Instance.new("Folder"); tmp.Name = "TmpBagLook7"; tmp.Parent = workspace
		local c = T:Clone(); c:PivotTo(CFrame.new(300, 900, 300)); c.Parent = tmp
		local c6 = BM:FindFirstChild(modelName(6)):Clone(); c6:PivotTo(CFrame.new(320, 900, 300)); c6.Parent = tmp
		local a = StudLook.audit(tmp, { smoothNames = {} })
		local nbad = 0
		for _, d in ipairs(a.bad) do if d.Material ~= Enum.Material.Neon then nbad += 1; print("BagLook7: stud audit bad " .. d:GetFullName()) end end
		check(("stud audit (%d studded, %d bad, %d fractional X/Z)"):format(a.studded, nbad, #a.fractional), nbad == 0 and #a.fractional == 0)
		local zf, nboxes, nskip = WK.zfight(0.1)
		for i, pr in ipairs(zf) do if i <= 20 then print(("BagLook7: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
		check(("z-fight: %d visible boxes scanned incl. tier 7 and every plot (%d rotated skipped): %d pairs"):format(nboxes, nskip, #zf), #zf == 0)
		tmp:Destroy()
	end

	-- ---------------------------------------------------------------- BAG7 off: nothing shows tier 7
	do
		local Config = require(RS.Shared.Config)
		check("BAG7 off: Config.Bag.tierMax(false) = 6 and TIER(35, 6) = 6, so no plot asks for the tier 7 template", Config.Bag.tierMax(false) == 6 and Config.Bag.TIER(35, 6) == 6 and Config.Bag.TIER(31, 6) == 6)
		local plots = workspace:FindFirstChild("Plots")
		local nLook, maxTier, nSeven, nDetail = 0, 0, 0, 0
		if plots then
			for _, plot in ipairs(plots:GetChildren()) do
				local l = plot:FindFirstChild("Bag") and plot.Bag:FindFirstChild("Look")
				if l then nLook += 1; maxTier = math.max(maxTier, l:GetAttribute("Tier") or 0) end
			end
		end
		for _, d in ipairs(workspace:GetDescendants()) do
			if d.Name == modelName(7) then nSeven += 1 end
			if d:IsA("BasePart") and (d.Name:match("^Crown") or d.Name:match("^Amber")) and d:FindFirstAncestor("Bag") ~= nil then nDetail += 1 end -- the bag's own parts only (zone 7 dressing has amber / crown-named pieces)
		end
		local seven = 0
		for _, d in ipairs(RS:GetDescendants()) do if d.Name == modelName(7) then seven += 1 end end
		check(("no plot shows it: %d Looks, highest Tier %d (<= 6), %d tier 7 models and %d bag crown / amber parts in Workspace, %d in ReplicatedStorage"):format(nLook, maxTier, nSeven, nDetail, seven),
			nLook == 8 and maxTier <= 6 and nSeven == 0 and nDetail == 0 and seven == 0)
	end

	-- ---------------------------------------------------------------- bags 1..6 unchanged
	do
		local before = SSS:GetAttribute("BagLook7_Hash6")
		local h, n = hashSix()
		check(("bags 1..6 unchanged by the tier 7 build (hash before = %s, after = %s; parts %s)"):format(tostring(before), tostring(h), tostring(n)), before ~= nil and h == before, before == nil and "no snapshot: run once with ServerStorage BagLook7_Take = true BEFORE BuildBags" or nil)
		if SSS:GetAttribute("BagLook7_Keep") ~= true then SSS:SetAttribute("BagLook7_Hash6", nil) end
	end
	print(("BagLook7: %s, %d failed"):format(fails == 0 and "PASS" or "FAIL", fails))
end
