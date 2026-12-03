--!nonstrict
-- Systems/BagSwap: keeps each plot's Bag.Look (a model from ServerStorage.BagModels, built by studio/BuildBags.lua) in step with
-- the plot attribute BagTier (set by Systems/Bag). It was a Script that existed only in the place (Workspace.BagSwap, M3-17/18/19);
-- moved into src/ at the M3 close so a rebuild on an empty place works. Visual only: no rule reads Look; Bag.Body stays the
-- transparent proxy. Started by Main.server (any Systems module with start()).
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local BagSwap = {}
-- For checks: swaps done, tier-7-template fallbacks, the last swap { tier = wanted, used = look shown }.
BagSwap.stats = { swaps = 0, fallbacks = 0, last = nil :: any }
-- Re-run the swap for one plot now (checks; the attribute watcher calls the same function).
BagSwap.refresh = nil :: any

local function frameOf(bag: Instance): CFrame?
	local pl = bag:FindFirstChild("Plinth")
	return pl and pl.CFrame * CFrame.new(0, 7.5, 0)
end

local function apply(plot: Instance, models: Instance)
	local bag = plot:FindFirstChild("Bag")
	if not bag then
		return
	end
	local tier = plot:GetAttribute("BagTier")
	-- M75-BAG7S: 1..Bag.tierMax() (7 while BAG7 is on, else 6: a stale 7 on a plot reads as 6 with the flag off)
	tier = if typeof(tier) == "number" and tier == tier then math.clamp(math.floor(tier), 1, Config.Bag.tierMax()) else 1
	local cur = bag:FindFirstChild("Look")
	if cur and cur:GetAttribute("Tier") == tier then
		return
	end
	local src
	local used = tier
	for _, m in ipairs(models:GetChildren()) do
		if m:GetAttribute("Tier") == tier then
			src = m
		end
	end
	-- the tier 7 template is not built yet (BuildBags, M75-BAG7B): fall back to tier 6's look, no error
	if not src and tier > 6 then
		used = 6
		for _, m in ipairs(models:GetChildren()) do
			if m:GetAttribute("Tier") == 6 then
				src = m
			end
		end
		BagSwap.stats.fallbacks += 1 -- counted per request for tier 7 that tier 6's look answered
		if cur and cur:GetAttribute("Tier") == 6 then
			return -- already showing tier 6's look
		end
	end
	local at = frameOf(bag)
	if not (src and at) then
		return
	end
	if cur then
		cur:Destroy()
	end
	local look = src:Clone()
	look.Name = "Look"
	look:SetAttribute("Tier", used) -- the tier of the look shown (6 when tier 7's template is missing)
	BagSwap.stats.swaps += 1
	BagSwap.stats.last = { tier = tier, used = used }
	look:SetAttribute("BuiltBy", "BuildBags")
	look:PivotTo(at)
	look.Parent = bag
end

function BagSwap.start()
	task.spawn(function()
		local models = ServerStorage:WaitForChild("BagModels", 30)
		local plots = workspace:WaitForChild("Plots", 30)
		if not (models and plots) then
			warn("[HFB] BagSwap: no ServerStorage.BagModels or Workspace.Plots (run studio/BuildBags.lua)")
			return
		end
		BagSwap.refresh = function(plot: Instance)
			apply(plot, models)
		end
		local function watch(plot: Instance)
			if not plot:IsA("Model") then
				return
			end
			apply(plot, models)
			plot:GetAttributeChangedSignal("BagTier"):Connect(function()
				apply(plot, models)
			end)
		end
		for _, p in ipairs(plots:GetChildren()) do
			watch(p)
		end
		plots.ChildAdded:Connect(watch)
	end)
end

return BagSwap
