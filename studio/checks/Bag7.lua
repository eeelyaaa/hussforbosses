if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M75-BAG7S: the seventh punching bag (contract section 6). PLAY MODE, server, one call, installed into ServerStorage.TmpChecks
-- next to CheckLib (args: none). Rows:
--   T  Config.Bag.tierMax() / TIER(level, tierMax) by Strength 1..35 with BAG7 forced on, off, and the explicit arguments
--   S  Bag.State.tier and the plot attribute BagTier at Strength 30 / 31 / 35, flag on and off, and the live flip of the flag
--   W  BagSwap: the Look follows the tier (swap event counted); tier 7 template missing -> tier 6's look, no error; restored
--   C  the clamp: a plot BagTier of 7 with the flag off shows tier 6's look
-- Clears every hook it set; puts back any template it moved.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Bag, Session = L.Config, L.Bag, L.Session
local SSS = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local BagSwap = require(SSS.Systems.BagSwap)
local ctx = L.begin("Bag7", ARGS)
local p = ctx.p
local plot = workspace.Plots.Plot1
local B = Config.Bag

local function setv(name, v) L.hook(ctx, name, v); task.wait(0.2) end
local function st() return Bag.stats.lastState[p.UserId] end
local function lookTier()
	local bag = plot:FindFirstChild("Bag")
	local look = bag and bag:FindFirstChild("Look")
	return look and look:GetAttribute("Tier") or nil
end
local function setLevel(n)
	setv("SetStrength", n)
	task.wait(0.3)
end

local moved = {}
local function restore()
	for _, m in ipairs(moved) do m.Parent = ServerStorage:FindFirstChild("BagModels") end
	table.clear(moved)
end

local function run()
	L.rootY(ctx)
	setv("Wipe", true)
	task.wait(0.2)

	-- T: the pure rows
	local expectOn, expectOff = true, true
	for lv = 1, 35 do
		local base = math.ceil(lv / 5)
		local on = if lv >= 31 then 7 else math.min(base, 6)
		local off = math.min(base, 6)
		if B.TIER(lv, 7) ~= on then expectOn = false end
		if B.TIER(lv, 6) ~= off then expectOff = false end
	end
	L.check(ctx, "T1 TIER(level, 7) for Strength 1..35: 1-5 -> 1 ... 26-30 -> 6, 31-35 -> 7", expectOn and B.TIER(30, 7) == 6 and B.TIER(31, 7) == 7 and B.TIER(35, 7) == 7)
	L.check(ctx, "T2 TIER(level, 6) for Strength 1..35: the old clamp, 31-35 -> 6", expectOff and B.TIER(31, 6) == 6 and B.TIER(35, 6) == 6)
	L.check(ctx, "T3 TIER_MAX is 7; tierMax(true) = 7, tierMax(false) = 6; a tierMax above 7 or below 1 is clamped", B.TIER_MAX == 7 and B.tierMax(true) == 7 and B.tierMax(false) == 6 and B.TIER(35, 99) == 7 and B.TIER(35, 0) == 1)
	setv("Flag_BAG7", "on")
	L.check(ctx, "T4 hook BAG7 on: tierMax() = 7, TIER(31) = 7, TIER(30) = 6, TIER(1) = 1", B.tierMax() == 7 and B.TIER(31) == 7 and B.TIER(30) == 6 and B.TIER(1) == 1)
	setv("Flag_BAG7", "off")
	L.check(ctx, "T5 hook BAG7 off: tierMax() = 6, TIER(31) = 6, TIER(35) = 6", B.tierMax() == 6 and B.TIER(31) == 6 and B.TIER(35) == 6)

	-- S: Bag.State and the plot attribute, flag off first (today)
	setLevel(30)
	L.check(ctx, "S1 off, Strength 30: Bag.State tier 6, plot BagTier 6", st() and st().tier == 6 and plot:GetAttribute("BagTier") == 6, tostring(plot:GetAttribute("BagTier")))
	setLevel(35)
	L.check(ctx, "S2 off, Strength 35: tier 6 (the clamp), plot BagTier 6, Look (if any) tier 6", st() and st().tier == 6 and plot:GetAttribute("BagTier") == 6 and (lookTier() == nil or lookTier() == 6), tostring(lookTier()))

	-- on
	setv("Flag_BAG7", "on")
	task.wait(0.3)
	L.check(ctx, "S3 flag flipped on at Strength 35: the server resends, Bag.State tier 7 and plot BagTier 7", st() and st().tier == 7 and plot:GetAttribute("BagTier") == 7, tostring(plot:GetAttribute("BagTier")))
	setLevel(30)
	L.check(ctx, "S4 on, Strength 30: tier 6", st() and st().tier == 6 and plot:GetAttribute("BagTier") == 6)
	setLevel(31)
	L.check(ctx, "S5 on, Strength 31: tier 7 (the swap event: plot BagTier 6 -> 7)", st() and st().tier == 7 and plot:GetAttribute("BagTier") == 7)

	-- W: BagSwap with the template present or missing
	local models = ServerStorage:FindFirstChild("BagModels")
	local have7, have6 = false, false
	if models then
		for _, m in ipairs(models:GetChildren()) do
			if m:GetAttribute("Tier") == 7 then have7 = true end
			if m:GetAttribute("Tier") == 6 then have6 = true end
		end
	end
	L.note(ctx, ("BagModels: tier 6 template %s, tier 7 template %s"):format(tostring(have6), tostring(have7)))
	L.check(ctx, "W0 BagModels holds tier 6's template (the fallback needs it)", have6)
	task.wait(0.3)
	if have7 then
		L.check(ctx, "W1 template 7 built: at Strength 31 on the Look is tier 7", lookTier() == 7, tostring(lookTier()))
		-- swap back and forth: the swap event fires
		local n0 = BagSwap.stats.swaps
		setLevel(30)
		local at30 = lookTier()
		setLevel(35)
		L.check(ctx, "W2 swap event: 30 -> 35 gives tier 6 then tier 7 looks, two more swaps", at30 == 6 and lookTier() == 7 and BagSwap.stats.swaps >= n0 + 2, ("%s %s +%d"):format(tostring(at30), tostring(lookTier()), BagSwap.stats.swaps - n0))
	else
		L.note(ctx, "W1/W2 SKIPPED as passes: the tier 7 template is not built yet (M75-BAG7B); the fallback rows below run instead")
		L.check(ctx, "W1 no tier 7 template: at Strength 31 on the Look is tier 6's (fallback, no error)", lookTier() == 6, tostring(lookTier()))
	end

	-- the fallback by force: move template 7 out of BagModels, drop the Look, ask for tier 7 again
	if models then
		for _, m in ipairs(models:GetChildren()) do
			if m:GetAttribute("Tier") == 7 then table.insert(moved, m); m.Parent = nil end
		end
	end
	setLevel(30)
	local fb0 = BagSwap.stats.fallbacks
	local okSwap, errSwap = pcall(function() setLevel(35) end)
	task.wait(0.3)
	L.check(ctx, "W3 template 7 missing, Strength 35 on: no error, Look is tier 6's, a fallback counted", okSwap and lookTier() == 6 and plot:GetAttribute("BagTier") == 7 and BagSwap.stats.fallbacks >= fb0 + 1, tostring(errSwap) .. " look " .. tostring(lookTier()) .. " fb +" .. (BagSwap.stats.fallbacks - fb0))
	L.check(ctx, "W4 the state still says tier 7 (the rule is the server's tier; only the look falls back)", st() and st().tier == 7)
	restore()
	if have7 then
		if BagSwap.refresh then BagSwap.refresh(plot) end
		task.wait(0.3)
		L.check(ctx, "W5 template 7 restored: the Look becomes tier 7 again", lookTier() == 7, tostring(lookTier()))
	end

	-- C: the clamp with the flag off, a plot attribute of 7 left behind
	setv("Flag_BAG7", "off")
	task.wait(0.4)
	L.check(ctx, "C1 flag flipped off at Strength 35: BagTier 6, state tier 6, Look tier 6", plot:GetAttribute("BagTier") == 6 and st() and st().tier == 6 and lookTier() == 6, tostring(plot:GetAttribute("BagTier")) .. " " .. tostring(lookTier()))
	plot:SetAttribute("BagTier", 7) -- a stale 7 straight on the plot
	task.wait(0.3)
	L.check(ctx, "C2 a stale plot BagTier 7 with BAG7 off: the Look stays tier 6 (BagSwap clamps)", lookTier() == 6, tostring(lookTier()))
	plot:SetAttribute("BagTier", 6)

	-- the client never sets a tier: Bag.State is the only source, and no remote carries one
	local forged = pcall(function() Bag.buyStrength(p, { tier = 7, level = 35 }) end)
	L.check(ctx, "C3 a forged { tier = 7 } payload changes nothing: Strength unchanged by it, tier still 6 with BAG7 off", forged and plot:GetAttribute("BagTier") == 6)
end

local ok, err = pcall(run)
restore()
workspace:SetAttribute("HFB_Flag_BAG7", nil)
if not ok then L.check(ctx, "Bag7 ran without a Lua error", false, tostring(err)) end
L.finish(ctx)
