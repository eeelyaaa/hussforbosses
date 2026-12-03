if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M2-10: bag training, Punch Strength and Punch Speed, the six bag tiers, Auto Punch and Perfect Auto Punch, Power
-- (gate rows S2, S3; brief systems 2, 3; m2-contract.md C "Bag" and "Punch.Report with auto"). PLAY MODE, one call
-- per phase, installed into ServerStorage.TmpChecks next to CheckLib:
--   { phase = "a" }  costs (30 / 10 levels, the brief's tables and totals), buying through the handlers (cash, cap,
--                    anywhere: no pad rule since the 2026-11-28 fix-up, one level per call, cash taken by the server), the bag tier attribute, Bag.State costs
--                    (nil at the cap), Punch.Schedule resent on a Speed buy, the funnel marks, Power untouched (S3).
--   { phase = "b" }  Auto Punch toggles need the pass (PassOwned hook), Perfect Auto Punch alone (the web buyer), Bag.State
--                    flags, the rebirth and 2x Power multipliers through Bag.value on the release grades. The auto burst
--                    rules of the ring era moved to Huss/d, d2 (M4 integration, TEAM CALL M4-INT-1).
--   { phase = "c" }  Power a second for M2-26: auto Good and auto Perfect at Speed 1 and Speed 10, 6 cycles each.
-- Forged reports go through Punch.report with the real client's reports held off (L.muteClient), as Punch2.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Punch, Bag, Session = L.Config, L.Punch, L.Bag, L.Session
local SSS = game:GetService("ServerScriptService")
local AutoPunch = require(SSS.Systems.AutoPunch)
local Funnel = require(SSS.Systems.Funnel)
local s = L.s

local ctx = L.begin("Bag", ARGS)
local p = ctx.p
local plot = workspace.Plots.Plot1
L.rootY(ctx)
local SV = Config.Bag.STRENGTH_VALUE

local function near(a, b) return math.abs(a - b) < 1e-6 * math.max(1, math.abs(b)) end
local function same(a, b)
	if type(a) ~= "table" or #a ~= #b then return false end
	for i = 1, #a do if not near(a[i], b[i]) then return false end end
	return true
end
local function setv(name, v) L.hook(ctx, name, v); task.wait(0.15) end
local function res() return Bag.stats.lastResult[p.UserId] end
local function st() return Bag.stats.lastState[p.UserId] end
local function onPad() L.tp(ctx, L.onPart(ctx, plot.BagPad)); task.wait(0.2) end
local function waitSince(t, sec) local left = sec - (os.clock() - t); if left > 0 then task.wait(left) end end

-- ------------------------------------------------------------------ phase a: costs and buying
local function phaseA()
	local B = Config.Bag
	local sum = 0
	for _, c in ipairs(B.STRENGTH_COST) do sum += c end
	local sum2 = 0
	for _, c in ipairs(B.SPEED_COST) do sum2 += c end
	L.check(ctx, "S2 + LVL-1 Strength: 35 levels, value 1.35^(L-1) (L30 = 6,000, L35 = 27,000 to two figures)", B.STRENGTH_MAX == 35 and #B.STRENGTH_COST == 35 and near(SV(2), 1.35) and math.abs(SV(30) - 6000) / 6000 < 0.05 and math.abs(SV(35) - 27000) / 27000 < 0.05, s(SV(35)))
	-- PACE-3 (decisions.md PACE-3, requirements/pace-3-slower-economy.md 3.1): L6+ = 2,700 x 1.8^(L-5) (was 1,800); L1-5 unchanged
	L.check(ctx, "S2 + LVL-1 + PACE-3 Strength costs: L2 150, L5 1,800, L6 4,900, L15 960,000, L30 6.5B, L31 12B, L35 120B; total 273.59B", B.STRENGTH_COST[2] == 150 and B.STRENGTH_COST[5] == 1800 and B.STRENGTH_COST[6] == 4900 and B.STRENGTH_COST[15] == 960000 and B.STRENGTH_COST[30] == 6.5e9 and B.STRENGTH_COST[31] == 12e9 and B.STRENGTH_COST[35] == 120e9 and sum == 273592573850, s(sum))
	local formulaOk = true
	for lv = 6, 35 do
		local f = 2700 * 1.8 ^ (lv - 5) -- PACE-3
		local mag = 10 ^ (math.floor(math.log10(f)) - 1)
		if math.floor(f / mag + 0.5) * mag ~= B.STRENGTH_COST[lv] then formulaOk = false end
	end
	L.check(ctx, "S2 + PACE-3 Strength costs from L6 = 2,700 x 1.8^(L-5) rounded to two figures", formulaOk)
	L.check(ctx, "S2 + LVL-1 Speed: 12 levels, costs 100 400 1,600 6,500 26,000 100,000 400,000 1.6M 6.5M 26M 100M (total 134.63M)", B.SPEED_MAX == 12 and same(B.SPEED_COST, { 0, 100, 400, 1600, 6500, 26000, 100000, 400000, 1.6e6, 6.5e6, 26e6, 100e6 }) and sum2 == 134634600, s(sum2))
	-- M75-BAG7S rebase: BAG7 is on in Studio, so this phase (today's six bags) runs with the flag forced OFF; the seventh bag is Bag7.lua's.
	-- L.hook records the hook so the check's end clears it; the explicit clear at the end of phase a is belt and braces.
	setv("Flag_BAG7", "off")
	local tiers = {}
	for lv = 1, 35 do tiers[lv] = B.TIER(lv) end
	L.check(ctx, "S2 six bag tiers (BAG7 off): 1-5 -> 1, 6-10 -> 2, 11-15 -> 3, 16-20 -> 4, 21-25 -> 5, 26-35 -> 6 (LVL-1: the clamp)", B.tierMax() == 6 and tiers[35] == 6 and tiers[1] == 1 and tiers[5] == 1 and tiers[6] == 2 and tiers[10] == 2 and tiers[11] == 3 and tiers[16] == 4 and tiers[21] == 5 and tiers[25] == 5 and tiers[26] == 6 and tiers[30] == 6)

	setv("Wipe", true)
	task.wait(0.2)
	onPad()
	local power0 = L.power(ctx)
	-- no cash
	setv("SetCash", 0)
	Bag.buyStrength(p, {})
	local r = res()
	L.check(ctx, "S2 BuyStrength with $0 refused 'cash', level stays 1", r and r.action == "buyStrength" and not r.ok and r.reason == "cash" and L.prof(ctx).strengthLevel == 1, r and r.reason)
	-- exactly the cost
	setv("SetCash", 150)
	Bag.buyStrength(p, {})
	r = res()
	local pr = L.prof(ctx)
	L.check(ctx, "S2 BuyStrength with $150: ok, level 2, cash 0 (the server took 150)", r and r.ok and r.level == 2 and pr.strengthLevel == 2 and pr.cash == 0, r and (tostring(r.reason) .. " lv " .. tostring(pr.strengthLevel) .. " cash " .. s(pr.cash)))
	L.check(ctx, "S2 Bag.State after the buy: strength 2, nextStrengthCost 400, tier 1, nextSpeedCost 100", st() and st().strengthLevel == 2 and st().nextStrengthCost == 400 and st().tier == 1 and st().nextSpeedCost == 100)
	local function hasMark(name)
		for _, e in ipairs(L.TestHooks.reports.funnel or {}) do if e.name == name and e.userId == p.UserId then return true end end
		return false
	end
	L.check(ctx, "funnel FirstStrengthBought marked on the first accepted BuyStrength", hasMark("FirstStrengthBought"))
	-- one call = one level, whatever the cash
	setv("SetCash", 1e6)
	Bag.buyStrength(p, {})
	pr = L.prof(ctx)
	L.check(ctx, "S2 one BuyStrength = one level (cash 1,000,000 -> level 3, cash 999,600)", pr.strengthLevel == 3 and pr.cash == 1e6 - 400, s(pr.cash))
	-- anywhere (fix-up TEAM CALL 2026-11-28: the Upgrades screen buys Strength and Speed with no pad rule)
	L.tp(ctx, L.onPart(ctx, plot.BagPad, 110, 0))
	task.wait(0.15)
	local before = pr.cash
	Bag.buyStrength(p, {})
	r = res()
	L.check(ctx, "S2 BuyStrength 110 studs from the bag pad (Upgrades screen, anywhere) accepted, one level, cash taken", r and r.ok and L.prof(ctx).strengthLevel == 4 and L.prof(ctx).cash < before, r and r.reason)
	onPad()
	-- tier change at 6
	setv("SetStrength", 5)
	setv("SetCash", 4900) -- PACE-3: L6 costs 4,900 (was 3,200)
	Bag.buyStrength(p, {})
	L.check(ctx, "S2 Strength 5 -> 6 for $4,900 (PACE-3): the bag tier becomes 2 (plot BagTier and Bag.State)", L.prof(ctx).strengthLevel == 6 and plot:GetAttribute("BagTier") == 2 and st() and st().tier == 2, tostring(plot:GetAttribute("BagTier")))
	-- all the way to 35 with exactly the total (LVL-1)
	setv("SetStrength", 1)
	setv("SetCash", 273592573850) -- PACE-3: the whole table (was 184,469,146,250)
	local n = 0
	for _ = 1, 36 do
		Bag.buyStrength(p, {})
		if res().ok then n += 1 end
	end
	pr = L.prof(ctx)
	L.check(ctx, "S2 + LVL-1 + PACE-3 the whole table: $273,592,573,850 buys exactly 34 levels to 35, cash 0, then 'cap'", n == 34 and pr.strengthLevel == 35 and math.abs(pr.cash) < 1e-3 and res().reason == "cap", ("%d levels, cash %s, last %s"):format(n, s(pr.cash), tostring(res().reason)))
	L.check(ctx, "S2 at the cap: Bag.State nextStrengthCost nil, tier 6", st() and st().nextStrengthCost == nil and st().tier == 6 and plot:GetAttribute("BagTier") == 6)
	-- speed
	setv("SetCash", 100)
	local sched0 = Punch.stats.schedules
	L.tp(ctx, L.onPart(ctx, plot.BagPad, 110, 0)) -- off the pad: the Upgrades screen buys anywhere
	task.wait(0.15)
	Bag.buySpeed(p, {})
	r = res()
	L.check(ctx, "S2 BuySpeed with $100, 110 studs off the pad: ok, Speed 2, cash 0", r and r.ok and r.action == "buySpeed" and L.prof(ctx).speedLevel == 2 and L.prof(ctx).cash == 0, r and r.reason)
	onPad()
	task.wait(0.2)
	local sch = Punch.stats.lastSchedule[p.UserId]
	L.check(ctx, "S2 a Speed buy re-sends Punch.Schedule at the new ring (0.98 s)", Punch.stats.schedules > sched0 and sch and sch.speedLevel == 2 and near(sch.ringClose, 0.98), sch and s(sch.ringClose))
	setv("SetCash", 134634600 - 100)
	n = 0
	for _ = 1, 13 do Bag.buySpeed(p, {}); if res().ok then n += 1 end end
	pr = L.prof(ctx)
	L.check(ctx, "S2 + LVL-1 Speed 2 -> 12 costs exactly the rest of the table ($134,634,500), then 'cap', nextSpeedCost nil", n == 10 and pr.speedLevel == 12 and math.abs(pr.cash) < 1e-3 and res().reason == "cap" and st().nextSpeedCost == nil, ("%d, cash %s"):format(n, s(pr.cash)))
	L.check(ctx, "S3 Power untouched by every buy and refusal (never spent)", L.power(ctx) == power0, s(L.power(ctx)) .. " vs " .. s(power0))
	-- a dead player cannot buy (state)
	setv("SetCash", 1e6)
	setv("SetStrength", 1)
	-- milestone
	setv("SetPower", 25)
	task.wait(0.2)
	L.check(ctx, "S3 funnel ReachedFirstBossPower at Power >= 25 (the zone 1 fixed pad's boss)", hasMark("ReachedFirstBossPower"))
	-- the remotes carry no price, level or amount (shape: an empty table; extra keys are ignored)
	setv("SetCash", 150)
	Bag.buyStrength(p, { level = 30, cost = 0, amount = 1e9 })
	L.check(ctx, "S2 a forged { level = 30, cost = 0 } payload buys one level at the server's price", L.prof(ctx).strengthLevel == 2 and L.prof(ctx).cash == 0)
	workspace:SetAttribute("HFB_Flag_BAG7", nil)
end

-- ------------------------------------------------------------------ phase b: Auto Punch toggles and the multipliers
-- M4 integration (scripter-integ2, 2026-11-28, TEAM CALL M4-INT-1): the ring-era auto burst rows (L.forge -> the retired
-- Punch.report, which now answers 'retired' to every report) are gone; the release huss's auto rules (pass, place, rate,
-- two/three, takeover, Power a second) are Huss/d and d2. What stays here is Bag's own: the toggles, Bag.State and
-- Bag.value / Bag.gains with the rebirth and 2x Power multipliers on the release grades.
local function phaseB()
	setv("Wipe", true)
	workspace:SetAttribute("HFB_PassOwned", nil)
	task.wait(0.2)
	L.note(ctx, ("ROBLOX ownership for %d: auto=%s perfect=%s 2xPower=%s"):format(p.UserId, tostring(Bag.owns(p, "pass_auto_punch")), tostring(Bag.owns(p, "pass_perfect_auto_punch")), tostring(Bag.owns(p, "pass_2x_power"))))
	setv("PassOwned", "pass_auto_punch=off,pass_perfect_auto_punch=off,pass_2x_power=off")
	onPad()
	AutoPunch.autoToggle(p, { on = true })
	local r = res()
	L.check(ctx, "S2 AutoToggle on without Auto Punch refused 'pass'", r and r.action == "auto" and not r.ok and r.reason == "pass" and Bag.toggles(p).auto == false, r and r.reason)
	AutoPunch.autoToggle(p, { on = "yes" })
	L.check(ctx, "S2 AutoToggle { on = 'yes' } dropped (not a boolean)", Bag.toggles(p).auto == false)
	setv("PassOwned", "pass_auto_punch=on,pass_perfect_auto_punch=off,pass_2x_power=off")
	L.check(ctx, "S2 Bag.State autoOwned true, perfectOwned false with the PassOwned hook", st() and st().autoOwned == true and st().perfectOwned == false)
	AutoPunch.autoToggle(p, { on = true })
	L.check(ctx, "S2 AutoToggle on with Auto Punch: ok, Bag.State autoOn", res().ok and Bag.toggles(p).auto and st().autoOn == true)
	AutoPunch.perfectToggle(p, { on = true })
	L.check(ctx, "S2 PerfectToggle on without Perfect Auto Punch refused 'pass'", not res().ok and res().reason == "pass" and Bag.toggles(p).perfect == false)
	AutoPunch.autoToggle(p, { on = false })
	setv("PassOwned", "pass_auto_punch=off,pass_perfect_auto_punch=on,pass_2x_power=off")
	L.check(ctx, "S2 Perfect Auto Punch alone: Bag.State autoOwned and perfectOwned true", st() and st().autoOwned == true and st().perfectOwned == true)
	AutoPunch.perfectToggle(p, { on = true })
	L.check(ctx, "S2 PerfectToggle on with Perfect Auto Punch alone: ok", res().ok and Bag.toggles(p).perfect == true and st().perfectOn == true)
	setv("PassOwned", "pass_auto_punch=off,pass_perfect_auto_punch=off,pass_2x_power=off")
	AutoPunch.perfectToggle(p, { on = false })
	L.check(ctx, "S2 toggling off needs no pass", res().ok and Bag.toggles(p).perfect == false)
	setv("PassOwned", "pass_auto_punch=off,pass_perfect_auto_punch=off,pass_2x_power=on")
	Session.set(p, "rebirths", 2)
	ctx.expect = "rebirths"
	task.wait(0.2)
	local m = Config.Rebirth.POWER_MULT(2) * 2
	local v = Bag.value(p, "one", 1)
	local g = Bag.gains(p, "three")
	L.check(ctx, ("S2 Bag.value with 2 rebirths and 2x Power: one = 1 x %s; three = 2/2/4 x %s"):format(s(m), s(m)), near(v, m) and same(g, { 2 * m, 2 * m, 4 * m }), s(v) .. " " .. s(g[1]) .. "/" .. s(g[3]))
	Session.set(p, "rebirths", 0)
	ctx.expect = nil
	workspace:SetAttribute("HFB_PassOwned", nil)
end

-- ------------------------------------------------------------------ phase c: Power a second (M2-26)
local function runAuto(speed, grade, cycles)
	setv("SetSpeed", speed)
	setv("SetStrength", 1)
	task.wait(0.3)
	local cyc = Config.Punch.CYCLE(speed)
	local refused = 0
	local t0 = os.clock()
	local pw0 = L.power(ctx)
	for k = 0, cycles - 1 do
		waitSince(t0, k * cyc)
		local r = L.forge(ctx, "bag", grade, { auto = true })
		if not (r and r.accepted) then refused += 1 end
	end
	waitSince(t0, cycles * cyc)
	local gained = L.power(ctx) - pw0
	local elapsed = os.clock() - t0
	return gained / elapsed, refused, gained, elapsed
end

local function phaseC()
	setv("Wipe", true)
	task.wait(0.2)
	onPad()
	setv("PassOwned", "pass_auto_punch=on,pass_perfect_auto_punch=on,pass_2x_power=off")
	AutoPunch.autoToggle(p, { on = true })
	AutoPunch.perfectToggle(p, { on = true })
	L.muteClient(ctx, true)
	task.wait(1.6)
	local want = { [1] = { good = 2.41, perfect = 4.82 }, [10] = { good = 3.92, perfect = 7.84 } }
	for _, speed in ipairs({ 1, 10 }) do
		for _, grade in ipairs({ "good", "perfect" }) do
			local rate, refused, gained, el = runAuto(speed, grade, 6)
			local w = want[speed][grade]
			L.check(ctx, ("S26 auto %s at Speed %d: %.2f Power a second (paper %.2f, within 5%%), 0 refused"):format(grade, speed, rate, w), math.abs(rate - w) / w < 0.05 and refused == 0, ("+%s in %.2f s, %d refused"):format(s(gained), el, refused))
			L.note(ctx, ("POWER_PER_SECOND speed=%d grade=%s auto rate=%.3f gained=%s seconds=%.3f"):format(speed, grade, rate, s(gained), el))
			task.wait(Config.Punch.CYCLE(speed))
		end
	end
	AutoPunch.autoToggle(p, { on = false })
	AutoPunch.perfectToggle(p, { on = false })
	workspace:SetAttribute("HFB_PassOwned", nil)
	L.muteClient(ctx, false)
end

local ok, err = pcall(function()
	if ctx.phase == "a" then phaseA()
	elseif ctx.phase == "b" then phaseB()
	elseif ctx.phase == "c" then phaseC()
	else L.check(ctx, "known phase", false, ctx.phase) end
end)
if not ok then L.check(ctx, "phase ran without a Lua error", false, tostring(err)) end
L.finish(ctx)
