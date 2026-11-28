--!nonstrict
-- Systems/BagSwap: keeps each plot's Bag.Look (a model from ServerStorage.BagModels, built by studio/BuildBags.lua) in step with
-- the plot attribute BagTier (set by Systems/Bag). It was a Script that existed only in the place (Workspace.BagSwap, M3-17/18/19);
-- moved into src/ at the M3 close so a rebuild on an empty place works. Visual only: no rule reads Look; Bag.Body stays the
-- transparent proxy. Started by Main.server (any Systems module with start()).
local ServerStorage = game:GetService("ServerStorage")

local BagSwap = {}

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
	tier = if typeof(tier) == "number" then math.clamp(math.floor(tier), 1, 6) else 1
	local cur = bag:FindFirstChild("Look")
	if cur and cur:GetAttribute("Tier") == tier then
		return
	end
	local src
	for _, m in ipairs(models:GetChildren()) do
		if m:GetAttribute("Tier") == tier then
			src = m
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
	look:SetAttribute("Tier", tier)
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
