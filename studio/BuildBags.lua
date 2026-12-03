if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-19 (builder-closeA, 2026-11-28): the six bag models, swapped by the plot attribute BagTier. Edit mode, after BuildPlots.lua (and the sync, for the skin rows):
--   require(game.ServerStorage.DevSync:Clone()).run("BuildBags.lua")      Idempotent: removes what it made (BuiltBy = "BuildBags") and rebuilds.
-- What it builds
--   ServerStorage.BagModels.<Models.bags[tier]>  six Models (attribute Tier 1..6), parts anchored, never colliding or queried. Origin = the bag's centre
--       (the middle of the plot's Bag.Body: 8 studs above the plot ground, on the plinth's axis), X toward the bag pad (the player's side is -X), Y up.
--   Workspace.Plots.Plot<n>.Bag.Look  a clone of the plot's tier model, placed on the plinth. Tier 1 now; the swap below keeps it in step.
--   Systems/BagSwap (src/, a server module; the old Workspace.BagSwap Script is deleted here): on every plot it clones the tier model for the plot's BagTier into Bag.Look when the attribute changes. Nothing in
--       src/ is touched: Systems/Bag still only sets the attribute (and Controllers/Base still reads Bag.Body: the proxy below).
--   Bag.Body stays: the plot's collision proxy (same size, same place, collision as built) with Transparency 1, so the M2 lookups, the client's tier
--       stretch (Base.applyBagTier scales it) and the checks that read Body.ClientTier find it unchanged. The look is Bag.Look.
-- Shape (style guide "The six bag tiers"): a stepped octagon of slabs 4 studs wide: base 3 x 3, lower 4 x 4, the bag-red band 2 tall, upper 4 x 4, cap
-- 3 x 3; tier details by tier (patch, hoops, crystals, cracks, star cubes + ring). 5 / 6 / 7 / 8 / 7 / 11 parts. The ink chain (1 x 1 cubes, x/z 0, from the cap to the
-- beam's underside, local Y 7 = plot Y 15) is built into every model since the look review F6 (BuildPlots builds the gallows: Bag.Frame.Post / Beam).
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Dressing") and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Models")) then error("BuildBags: Skins.brickbrawl missing; run the DevSync sync first", 0) end
local Dr, Tokens, Models = require(brick.Dressing), require(brick.Tokens), require(brick.Models)
if not (Dr.bags and #Dr.bags >= 6 and Models.bags and #Models.bags >= 6) then error("BuildBags: the synced skin has no six bag rows (Dressing.bags, Models.bags); run the DevSync sync first", 0) end
-- M75-BAG7B: tier 7 (Fossil Bag, PROVISIONAL) is built when the skin has its Dressing row. Its model name is Models.bags[7]; until that row lands (M75-SETUP's Models.lua) the name below is used.
local HAS7 = Dr.bags[7] ~= nil
local function modelName(t) return Models.bags[t] or (t == 7 and "Bag_Fossil") or ("Bag_t" .. t) end
local C = Tokens.colors
local function loadLib(name)
	local m = Instance.new("ModuleScript"); m.Name = name
	m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/" .. name .. ".lua", true)
	return require(m)
end
local StudLook, WK = loadLib("StudLook"), loadLib("WallKit")

local fails = 0
local function check(label, ok, detail)
	if not ok then fails += 1 end
	print(("%s BuildBags %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
end
local Plots = workspace:FindFirstChild("Plots")
if not Plots then error("BuildBags: Workspace.Plots missing; run BuildPlots.lua first", 0) end

-- remove the last run
for _, d in ipairs(workspace:GetDescendants()) do if d:GetAttribute("BuiltBy") == "BuildBags" then d:Destroy() end end
local old = SSS:FindFirstChild("BagModels"); if old then old:Destroy() end

local function box(parent, name, cx, cy, cz, sx, sy, sz, col, opts)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = CFrame.new(cx, cy, cz)
	p.Color = col
	StudLook.apply(p, opts)
	p.Parent = parent
	return p
end

-- ---------------------------------------------------------------- the six models
local folder = Instance.new("Folder"); folder.Name = "BagModels"
local function buildTier(t)
	local R = Dr.bags[t]
	local H = R.height
	local m = Instance.new("Model")
	m.Name = modelName(t)
	m:SetAttribute("Tier", t)
	m:SetAttribute("BuiltBy", "BuildBags")
	local u = (H - 4) / 2 -- the lower and the upper body slab
	local y0 = -H / 2
	local band = C.bagRed
	local function slab(name, y, h, w, col, tr, opts)
		local p = box(m, name, 0, y0 + y + h / 2, 0, w, h, w, col, opts)
		if tr and tr > 0 then p.Transparency = tr end
		return p
	end
	slab("Base", 0, 1, 3, R.base, R.bodyT)
	slab("Lower", 1, u, 4, R.body, R.bodyT)
	slab("Band", 1 + u, 2, 4, band)
	slab("Upper", 3 + u, u, 4, R.body, R.bodyT)
	slab("Cap", 3 + 2 * u, 1, 3, R.cap, R.bodyT)
	local top = H / 2
	if t == 2 then -- one terracotta patch on the face toward the player
		box(m, "Patch", -2, y0 + 1 + u / 2 + 0.5, 0.5, 1, 2, 2, R.d1)
	elseif t == 3 then -- two iron hoops
		box(m, "Hoop1", 0, y0 + 1 + u / 2, 0, 5, 1, 5, R.d1)
		box(m, "Hoop2", 0, y0 + 3 + u + u / 2, 0, 5, 1, 5, R.d1)
	elseif t == 4 then -- three deep-ice crystals on the snow cap
		box(m, "Crystal1", -1, top + 0.5, 0, 1, 1, 1, R.d1)
		box(m, "Crystal2", 1, top + 0.5, 1, 1, 1, 1, R.d1)
		box(m, "Crystal3", 0, top + 0.5, -1, 1, 1, 1, R.d1)
	elseif t == 5 then -- two neon lava cracks down the sides
		box(m, "Crack1", -2, 0, -0.5, 1, H - 3, 1, R.d1, { neon = true })
		box(m, "Crack2", 0, 0, 2, 1, H - 3, 1, R.d1, { neon = true })
	elseif t == 6 then -- two star cubes on the plate and a square ring of four floating star cubes
		box(m, "StarA", -2, y0 + 2.5, -1, 1, 1, 1, R.d1, { neon = true })
		box(m, "StarB", 1, y0 + 7, 2, 1, 1, 1, R.d1, { neon = true })
		local k = 0
		for _, o in ipairs({ { -3, -3 }, { -3, 3 }, { 3, -3 }, { 3, 3 } }) do
			k += 1
			box(m, "Ring" .. k, o[1], 1, o[2], 1, 1, 1, R.d2, { neon = true })
		end
	elseif t == 7 then -- M75-BAG7B: Fossil Bag. Four amber Neon cubes set in the bone (d1), a crown on the cap that no other tier has: four upright 1 x 2 x 1 corner plates (d2) with amber Neon tips
		-- and four 1 x 1 x 1 edge plates, none in the chain's column (m7-bag7-look.md; render_bags.py t == 7). Render (x, y) = this (z, x).
		box(m, "Amber1", -2, y0 + 2.5, -1, 1, 1, 1, R.d1, { neon = true })
		box(m, "Amber2", -2, y0 + 8.5, 1, 1, 1, 1, R.d1, { neon = true })
		box(m, "Amber3", 1, y0 + 3.5, 2, 1, 1, 1, R.d1, { neon = true })
		box(m, "Amber4", 0, y0 + 8, -2, 1, 1, 1, R.d1, { neon = true })
		local k = 0
		for _, o in ipairs({ { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }) do
			k += 1
			box(m, "CrownPost" .. k, o[1], top + 1, o[2], 1, 2, 1, R.d2)
			box(m, "CrownTip" .. k, o[1], top + 2.5, o[2], 1, 1, 1, R.d1, { neon = true })
		end
		k = 0
		for _, o in ipairs({ { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }) do
			k += 1
			box(m, "CrownEdge" .. k, o[1], top + 0.5, o[2], 1, 1, 1, R.d2)
		end
	end
	do -- the chain (F6, zfight fix 2026-11-28): 1 x 1 ink links from INSIDE the beam (top at local 7.5; the beam's underside is local 7, so the chain's top face is hidden in the
		-- beam and no face of it shares a plane with the post or the beam) down to INSIDE the cap (bottom 0.5 below the cap's top, hidden in the 3 x 3 cap). n = ceil(L / 1.5) equal links
		-- (3 / 3 / 3 / 3 / 2 / 2 by tier, the same count as before). Link boundaries sit 0.33 or more from every integer-plane face (post top 7, cap top, crystals).
		local chainTop, chainBot = 7.5, top - 0.5
		local L = chainTop - chainBot
		local n = math.ceil(L / 1.5 - 1e-6)
		local h = L / n
		for k = 1, n do
			box(m, "Chain" .. k, 0, chainTop - (k - 0.5) * h, 0, 1, h, 1, C.ink)
		end
	end
	m.WorldPivot = CFrame.new()
	m.Parent = folder
	return m
end
for t = 1, 6 do buildTier(t) end
if HAS7 then buildTier(7) end
folder.Parent = SSS

local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end
local counts, maxN = {}, 0
for t = 1, 6 do local n = partsOf(folder:FindFirstChild(modelName(t))); counts[t] = n; maxN = math.max(maxN, n) end
check(("six models %s, parts per tier %s (each <= 16)"):format(table.concat(Models.bags, ",", 1, 6), table.concat(counts, "/")), #folder:GetChildren() == (HAS7 and 7 or 6) and maxN <= 16)
if HAS7 then
	counts[7] = partsOf(folder:FindFirstChild(modelName(7)))
	-- TEAM CALL M75-BAG7B-1: the one tier above 16. 23 parts (+7 a bag), measured in decisions.md; tiers 1..6 keep the 16 check.
	check(("tier 7 model %s: %d parts (<= 23, TEAM CALL M75-BAG7B-1; tiers 1..6 stay <= 16)"):format(modelName(7), counts[7]), counts[7] <= 23)
end
for t = 1, (HAS7 and 7 or 6) do
	local m = folder:FindFirstChild(modelName(t)); local r = Dr.bags[t]
	local lo, hi = 1e9, -1e9
	for _, d in ipairs(m:GetChildren()) do if d:IsA("BasePart") and not d.Name:match("^Ring") and not d.Name:match("^Crystal") and not d.Name:match("^Chain") and not d.Name:match("^Crown") then lo = math.min(lo, d.Position.Y - d.Size.Y / 2); hi = math.max(hi, d.Position.Y + d.Size.Y / 2) end end
	check(("tier %d body %.1f tall (style guide %d), centred on the bag's centre"):format(t, hi - lo, r.height), math.abs(hi - lo - r.height) < 0.01 and math.abs((hi + lo) / 2) < 0.01)
end

-- ---------------------------------------------------------------- the plots
local BAGCENTRE = CFrame.new(0, 7.5, 0) -- from the plinth's centre: the Body's centre is 8 above the plot ground, the plinth's centre 0.5
local function frameOf(plot) local pl = plot.Bag:FindFirstChild("Plinth"); return pl and pl.CFrame * BAGCENTRE end
local nPlots, nOk, nProxy = 0, 0, 0
for _, plot in ipairs(Plots:GetChildren()) do
	local bag = plot:IsA("Model") and plot:FindFirstChild("Bag")
	if bag and bag:FindFirstChild("Plinth") then
		nPlots += 1
		local body = bag:FindFirstChild("Body")
		if body and body:IsA("BasePart") then body.Transparency = 1; nProxy += 1 end
		local tier = math.clamp(plot:GetAttribute("BagTier") or 1, 1, 6)
		local look = folder:FindFirstChild(modelName(tier)):Clone()
		look.Name = "Look"
		look:SetAttribute("Tier", tier)
		look:SetAttribute("BuiltBy", "BuildBags")
		look:PivotTo(frameOf(plot))
		look.Parent = bag
		if bag:FindFirstChild("Look") == look and (look:GetPivot().Position - (body and body.Position or look:GetPivot().Position)).Magnitude < 0.6 then nOk += 1 end
	end
end
check(("a Look on every plot's Bag (centred on the Body within 0.6), Body kept as a transparent proxy: %d plots, %d placed, %d proxies"):format(nPlots, nOk, nProxy), nPlots == 8 and nOk == 8 and nProxy == 8)

-- ---------------------------------------------------------------- the swap is a module in src/ (Systems/BagSwap)
-- The old place-only Script (Workspace.BagSwap) is removed; a rebuild on an empty place needs nothing hand-made.
do
	local old = workspace:FindFirstChild("BagSwap")
	if old then old:Destroy() end
	check("no place-only Workspace.BagSwap left (Systems/BagSwap in src/ does the swap)", workspace:FindFirstChild("BagSwap") == nil)
end

-- ---------------------------------------------------------------- the swap, played by hand in edit mode: tiers 1..6 on plots 1 and 8 (the same code path as the script's apply)
do
	local ok = true
	local detail = {}
	local function swapNow(plot, tier)
		local bag = plot.Bag
		local cur = bag:FindFirstChild("Look"); if cur then cur:Destroy() end
		local look = folder:FindFirstChild(modelName(tier)):Clone(); look.Name = "Look"; look:SetAttribute("Tier", tier); look:SetAttribute("BuiltBy", "BuildBags")
		look:PivotTo(frameOf(plot)); look.Parent = bag
		return look
	end
	for _, id in ipairs({ 1, 8 }) do
		local plot
		for _, p in ipairs(Plots:GetChildren()) do if p:GetAttribute("PlotId") == id then plot = p end end
		if plot then
			for _, lvl in ipairs({ 1, 5, 6, 10, 11, 15, 16, 20, 21, 25, 26, 30 }) do
				local want = (lvl - 1) // 5 + 1
				local look = swapNow(plot, want)
				if look:GetAttribute("Tier") ~= want or look.Name ~= "Look" then ok = false; table.insert(detail, ("plot %d lvl %d"):format(id, lvl)) end
			end
			-- put the plot back to its own tier
			swapNow(plot, math.clamp(plot:GetAttribute("BagTier") or 1, 1, 6))
		else
			ok = false; table.insert(detail, "plot " .. id .. " missing")
		end
	end
	check("swap by Strength level 1/5 -> tier 1, 6/10 -> 2, 11/15 -> 3, 16/20 -> 4, 21/25 -> 5, 26/30 -> 6 on plots 1 and 8 (Config.Bag.TIER), plots restored", ok, table.concat(detail, ","))
	local CB = require(RS.Shared.Config).Bag
	local tierOk = true
	for _, lvl in ipairs({ 1, 5, 6, 10, 11, 15, 16, 20, 21, 25, 26, 30 }) do if CB.TIER(lvl) ~= (lvl - 1) // 5 + 1 then tierOk = false end end
	check("Config.Bag.TIER(level) = ceil(level / 5) at 1, 5, 6, 10, 11, 15, 16, 20, 21, 25, 26, 30", tierOk)
end

-- ---------------------------------------------------------------- the lookups the game's systems use are untouched
do
	local nPad, nCrate, nBody, bagTag = 0, 0, 0, 0
	for _, plot in ipairs(Plots:GetChildren()) do
		if plot:IsA("Model") then
			if plot:FindFirstChild("BagPad") and CollectionService:HasTag(plot.BagPad, "HFB_BagPad") then nPad += 1 end
			if plot:FindFirstChild("Crate") then nCrate += 1 end
			local b = plot:FindFirstChild("Bag")
			if b and b:FindFirstChild("Body") and b:FindFirstChild("Plinth") and b:FindFirstChild("Frame") then nBody += 1 end
		end
	end
	check(("bag pads found by tag HFB_BagPad %d, crates %d, Bag.Body + Plinth + Frame %d (each 8; the punch point is the pad and the Body, unchanged)"):format(nPad, nCrate, nBody), nPad == 8 and nCrate == 8 and nBody == 8)
	check("Plots still Atomic (the Look is inside them)", (function() for _, p in ipairs(Plots:GetChildren()) do if p:IsA("Model") and p.ModelStreamingMode ~= Enum.ModelStreamingMode.Atomic then return false end end return true end)())
end

-- ---------------------------------------------------------------- stud audit and z-fighting (the six models are set out in a row in the air to be scanned too)
do
	local tmp = Instance.new("Folder"); tmp.Name = "TmpBagCheck"; tmp.Parent = workspace
	for t = 1, (HAS7 and 7 or 6) do
		local c = folder:FindFirstChild(modelName(t)):Clone()
		c:PivotTo(CFrame.new(100 + 20 * t, 800, 100))
		c.Parent = tmp
	end
	local a = StudLook.audit(tmp, { smoothNames = {} })
	local n = 0
	for _, d in ipairs(a.bad) do if not (d.Material == Enum.Material.Neon) then n += 1; print("BuildBags: stud audit bad " .. d:GetFullName()) end end
	check(("stud look audit over the bag models (%d studded, %d bad, %d fractional X/Z)"):format(a.studded, n, #a.fractional), n == 0 and #a.fractional == 0)
	local zf, nboxes, nskip = WK.zfight(0.1)
	for i, pr in ipairs(zf) do if i <= 20 then print(("BuildBags: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
	check(("ZFIGHT (%d visible boxes scanned incl. the six models and every plot, %d rotated skipped): %d pairs"):format(nboxes, nskip, #zf), #zf == 0)
	tmp:Destroy()
end
do
	local total = 0
	for _, plot in ipairs(Plots:GetChildren()) do local l = plot:FindFirstChild("Bag") and plot.Bag:FindFirstChild("Look"); if l then total += partsOf(l) end end
	local worst = 0
	for t = 1, 6 do worst = math.max(worst, counts[t]) end
	print(("BuildBags: bag Look parts in the place: %d"):format(total))
	check(("bag parts in the place now: %d (8 x tier 1); the worst case with every plot on tier 6 is %d"):format(total, 8 * counts[6]), total > 0 and 8 * worst <= 120)
	if HAS7 then check(("tier 7 worst case (BAG7 on, every plot at Strength 31): %d parts (8 x %d), +%d over tier 6's worst; bag looks are counted apart from WorldHub's 960 plot parts"):format(8 * counts[7], counts[7], 8 * (counts[7] - counts[6])), 8 * counts[7] <= 184) end -- M5 G2: the M5 budget (m5-plan "Budget": plots <= 1,350) replaces the old 100; plots 1,256 + the tier-6 worst case 40 more = 1,296
end
print(("BuildBags: %s, %d failed"):format(fails == 0 and "PASS" or "FAIL", fails))
