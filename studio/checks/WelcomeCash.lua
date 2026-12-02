if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- PACE-3 section 6 leftover (scripter-gate, 2026-12-02; requirements/pace-3-slower-economy.md, decisions.md PACE-3-W): the first
-- boss pad's welcome cash covers ANY first zone 1 boss: max(Config.Tutorial.PAD_WELCOME_CASH, Config.Upgrades.COST(base, 1) +
-- Config.Bag.STRENGTH_COST[2]), once per account (welcomePadCash). A boss outside zone 1 (a crate or a later zone) gets PAD_WELCOME_CASH only.
-- PLAY MODE on the gate's stand-in profile, installed into ServerStorage.TmpChecks (Gate MODULES):
--   require(game.ServerStorage.TmpChecks.WelcomeCash)({ phase = "a" })
-- W1 Bag Brute (z1_t0) 200; W2 Chomp Frog (z1_t1) 200; W3 z1_t3 ($4/s) 270 (120 + 150) and T11 + T12 both affordable from it;
-- W4 z1_t6 1,950; W5 a z3_t1 (outside zone 1) 200; W6 once per account (a second place adds nothing).
-- The old code (a flat PAD_WELCOME_CASH) fails W3 and W4.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Carry, Base, Income, Session = L.Config, L.Carry, L.Base, L.Income, L.Session
local s = L.s

local ctx = L.begin("WelcomeCash", ARGS)
local p = ctx.p
L.rootY(ctx)
local function prof() return Session.get(p) end
local plot = Session.plot(p)
local function spot(i) return Base.spotPart(plot, i) end
local function standAt(part) L.tp(ctx, L.onPart(ctx, part)); task.wait(0.05) end
local function at(i) return (Base.bossAt(prof(), i)) end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end

L.passesOff(ctx)

local function expected(id)
	local w = Config.Tutorial.PAD_WELCOME_CASH
	if id:sub(1, 3) == "z1_" then
		w = math.max(w, Config.Upgrades.COST(Config.Zones.INCOME[id], 1) + Config.Bag.STRENGTH_COST[2])
	end
	return w
end

-- one fresh first place: wipe, welcome not given yet, carry `id` with `origin`, place on spot 1; the pad right after the place
local function firstPlace(id, origin)
	clearCarry()
	L.hook(ctx, "Wipe", true)
	task.wait(0.4)
	Session.mutate(p, function(q) q.welcomePadCash = false end, Session.claim("Tutorial"))
	task.wait(0.05)
	Carry.begin(p, id, { origin = origin or "fight" })
	standAt(spot(1))
	local r = Base.tryPlace(p, 1)
	local b = at(1)
	local pad = b and Income.onPad(prof(), b) or -1
	return r, pad, prof().welcomePadCash
end

L.check(ctx, "W0 Config: PAD_WELCOME_CASH 200, Strength level 2 $150, boss level 2 = 30 x base", Config.Tutorial.PAD_WELCOME_CASH == 200 and Config.Bag.STRENGTH_COST[2] == 150 and Config.Upgrades.COST(1, 1) == 30)
for i, c in ipairs({ { "z1_t0", "fight", 200 }, { "z1_t1", "fight", 200 }, { "z1_t3", "fight", 270 }, { "z1_t6", "fight", 1950 }, { "z3_t1", "fight", 200 } }) do
	local r, pad, flag = firstPlace(c[1], c[2])
	local want = c[3]
	L.check(ctx, ("W%d first place of %s (%s): pad starts with $%s (expected() %s), welcomePadCash set"):format(i, c[1], c[2], s(want), s(expected(c[1]))),
		r == nil and expected(c[1]) == want and pad >= want - 0.01 and pad < want + 2 * Config.Zones.INCOME[c[1]] + 1 and flag == true, ("result %s pad %s flag %s"):format(tostring(r), s(pad), tostring(flag)))
	if c[1] == "z1_t3" then
		local up = Config.Upgrades.COST(Config.Zones.INCOME.z1_t3, 1)
		L.check(ctx, ("W3b with the z1_t3 welcome: T11 boss level 2 ($%s) then T12 Strength level 2 ($150) both affordable"):format(s(up)), pad >= up + Config.Bag.STRENGTH_COST[2], s(pad))
	end
end
-- W6: once per account: a second first-zone boss placed on spot 2 gets nothing
do
	firstPlace("z1_t1", "fight")
	Carry.begin(p, "z1_t3", { origin = "fight" })
	standAt(spot(2))
	local r = Base.tryPlace(p, 2)
	local b2 = at(2)
	local pad2 = b2 and Income.onPad(prof(), b2) or -1
	L.check(ctx, "W6 once per account: the second boss placed (z1_t3 on spot 2) starts with $0 on its pad", r == nil and b2 ~= nil and pad2 < 1, ("result %s pad %s"):format(tostring(r), s(pad2)))
end

clearCarry()
L.hook(ctx, "Wipe", true)
task.wait(0.3)
workspace:SetAttribute("HFB_PassOwned", nil)
L.finish(ctx)
