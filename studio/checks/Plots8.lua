if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Plots8 (M3-22 wiring + G4, W2-A, scripter-closeA, 2026-11-28). Edit mode, headless:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/Plots8.lua")
-- G4: 8 plots, each 17 spots (HFB_Spot) with a cash pad each, one crate, one spots-full sign, one name board, a bag pad, an entrance,
--     the spawn faces the bag (look vector dot > 0.7), nothing unexpected (no tag or part beyond the base layout's list).
-- Wiring: the fill order Config.Base.PLOT_FILL_ORDER is what Plots.pick hands out (8 fakes taken one by one); every invisible
--     collider tagged HFB_Blocker is CanQuery false AND is on the fight rays' exclude list (tag), every other invisible collider
--     is a known proxy (Bag.Body); fences, walls and wall caps are visible and queryable (a ray stops at them); and from the
--     inside edge of each zone's roam area a fight-spot ray (excluding the same tags as Systems/Fight.roamSpot) to the left and
--     right hits a real wall within the shoulder + 12 studs (so a spot placed near a region wall is stopped short of it).
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local fails, passes = 0, 0
local function check(label, ok, detail)
	if ok then passes += 1 else fails += 1 end
	print(("%s Plots8 %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
end
local Config = require(RS.Shared.Config)
local Plots = workspace:FindFirstChild("Plots")
local list = {}
for _, m in ipairs(Plots and Plots:GetChildren() or {}) do if m:IsA("Model") then table.insert(list, m) end end
check("8 plots under Workspace.Plots", #list == 8, #list)
local function tagged(plot, tag)
	local n = 0
	for _, d in ipairs(CollectionService:GetTagged(tag)) do if d:IsDescendantOf(plot) then n += 1 end end
	return n
end
for _, plot in ipairs(list) do
	local id = plot:GetAttribute("PlotId")
	local pad = plot:FindFirstChild("BagPad")
	local sp = plot:FindFirstChild("SpawnPoint")
	local faces = false
	if pad and sp then
		local to = Vector3.new(pad.Position.X - sp.Position.X, 0, pad.Position.Z - sp.Position.Z).Unit
		local lk = Vector3.new(sp.CFrame.LookVector.X, 0, sp.CFrame.LookVector.Z).Unit
		faces = lk:Dot(to) > 0.7
	end
	-- nothing unexpected on the plot: every tag and every part name is one the base layout lists (so no retired base-protection part is left)
	local KNOWN_TAGS = { HFB_Spot = true, HFB_CashPad = true, HFB_Crate = true, HFB_SpotsFullSign = true, HFB_NameBoard = true, HFB_BagPad = true, HFB_PlotEntrance = true, HFB_PlotSpawn = true, HFB_Blocker = true,
		HFB_AmbSway = true, HFB_AmbPath = true, HFB_AmbLight = true } -- M6-B-HUB: the plot dressing tags (spec 2.5): canopy and swing sway, a bird hops, the lantern
	local KNOWN_NAMES = { "Fence", "Blocker_", "NameBoard", "Driveway", "Entrance", "SpawnPoint", "BagPad", "Bag", "BagSign", "BagSignPost", "Crate", "SpotsFull", "Spot_", "CashPad_", "Plinth", "Frame", "Body", "Look",
		"Swing", "GallowsAwning", "Lantern", "Dumbbell", "Kettlebell" } -- M6-B-HUB: the plot dressing (3.2 P-3 .. P-9; FenceBush / FenceFlowers / FenceBunting / FenceBird start with "Fence")
	local lock = 0 -- count of unexpected tags or direct children
	for _, d in ipairs(plot:GetDescendants()) do
		for _, t in ipairs(d:GetTags()) do if not KNOWN_TAGS[t] then lock += 1 end end
	end
	for _, c in ipairs(plot:GetChildren()) do
		local known = false
		for _, k in ipairs(KNOWN_NAMES) do if c.Name:sub(1, #k) == k then known = true end end
		if not known then lock += 1 end
	end
	local ok = tagged(plot, "HFB_Spot") == 17 and tagged(plot, "HFB_CashPad") == 17 and tagged(plot, "HFB_Crate") == 1 and tagged(plot, "HFB_SpotsFullSign") == 1
		and tagged(plot, "HFB_NameBoard") == 1 and tagged(plot, "HFB_BagPad") == 1 and tagged(plot, "HFB_PlotEntrance") == 1 and tagged(plot, "HFB_PlotSpawn") == 1 and faces and lock == 0
	check(("plot %s: 17 spots + 17 cash pads, crate, spots-full sign, name board, bag pad, entrance, spawn faces the bag (%s), unexpected tags or parts %d"):format(tostring(id), tostring(faces), lock), ok)
end

-- fill order
do
	local okReq, PlotsSys = pcall(function() return require(SSS.Systems.Plots) end)
	if okReq and PlotsSys and PlotsSys.pick then
		local fakes = {}
		for i = 1, 8 do table.insert(fakes, { PlotId = i, OwnerUserId = 0 }) end
		local got = {}
		for _ = 1, 8 do
			local p = PlotsSys.pick(fakes)
			if not p then break end
			table.insert(got, p.PlotId)
			p.OwnerUserId = -p.PlotId
		end
		check("Plots.pick hands plots out in Config.Base.PLOT_FILL_ORDER", table.concat(got, ",") == table.concat(Config.Base.PLOT_FILL_ORDER, ","), table.concat(got, ","))
	else
		check("Systems/Plots loads in edit mode", false, tostring(PlotsSys))
	end
end

-- invisible colliders and the fight rays' exclude list
local EXCL = { "HFB_Blocker", "HFB_Boss", Config.Zones.ROAM_AREA_TAG, Config.Zones.ROAM_BLOCK_TAG }
do
	local bad, blockers, proxies, other = 0, 0, 0, {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency >= 1 and d.CanCollide then
			if CollectionService:HasTag(d, "HFB_Blocker") then
				blockers += 1
				if d.CanQuery then bad += 1 end
			elseif d.Name == "Body" and d.Parent and d.Parent.Name == "Bag" then
				proxies += 1
			elseif workspace:FindFirstChild("ReviewLine") and d:IsDescendantOf(workspace.ReviewLine) then
				-- review-only
			else
				table.insert(other, d:GetFullName())
			end
		end
	end
	check(("invisible blockers: %d tagged HFB_Blocker, all CanQuery false (%d not); fight rays exclude the tags %s"):format(blockers, bad, table.concat(EXCL, ",")), blockers > 0 and bad == 0)
	check(("every other invisible collider is a known proxy (Bag.Body x %d), unknown: %d"):format(proxies, #other), #other == 0, other[1])
end

-- fences, walls and caps: visible and queryable and not on the exclude list
do
	local n, bad = 0, {}
	local function scan(root)
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("BasePart") and not CollectionService:HasTag(d, "HFB_Blocker") then -- the invisible blockers are checked above
				n += 1
				local excluded = false
				for _, t in ipairs(EXCL) do if CollectionService:HasTag(d, t) then excluded = true end end
				if d.Transparency >= 1 or not d.CanQuery or excluded then table.insert(bad, d:GetFullName()) end
			end
		end
	end
	for _, p in ipairs(list) do local f = p:FindFirstChild("Fence") if f then scan(f) end end
	local hub = workspace:FindFirstChild("Hub")
	for _, w in ipairs({ "BackWall", "LeftWall", "RightWall", "FrontWall" }) do local m = hub and hub:FindFirstChild(w) if m then scan(m) end end
	check(("plot fences and hub walls: %d parts, all visible and queryable and not excluded from rays (bad %d)"):format(n, #bad), n > 0 and #bad == 0, bad[1])
end

-- fight spots near region walls: rays from the roam area's inside edge toward the side walls
do
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, t in ipairs(EXCL) do for _, b in ipairs(CollectionService:GetTagged(t)) do table.insert(ex, b) end end
	params.FilterDescendantsInstances = ex
	local shoulder = Config.Zones.REGION.SHOULDER
	local areas = CollectionService:GetTagged(Config.Zones.ROAM_AREA_TAG)
	check("six roam areas", #areas == 6, #areas)
	for _, a in ipairs(areas) do
		local zn = a:GetFullName():match("Z%d") or a.Name
		local worst, desc = 0, ""
		local allHit = true
		for _, side in ipairs({ -1, 1 }) do
			for _, f in ipairs({ -0.4, 0, 0.4 }) do
				local o = a.Position + Vector3.new(side * (a.Size.X / 2 - 1), 3, f * a.Size.Z / 2)
				local hit = workspace:Raycast(o, Vector3.new(side * (shoulder + 12), 0, 0), params)
				if hit then worst = math.max(worst, hit.Distance) else allHit = false desc = ("no wall: side %d z-frac %.1f"):format(side, f) end
			end
		end
		check(("%s: rays from the roam area's side edges hit a real wall within shoulder + 12 (%d + 12); farthest %.1f"):format(zn, shoulder, worst), allHit, desc)
	end
end
print(("Plots8: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
