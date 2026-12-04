if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M2-14: gate row S11 (brief system 11: offline earnings) and the build plan's M2 exit check "offline with the clock
-- hook at 30 s (nothing shown), 10 minutes, 3 hours (capped at 2 h a pad)". PLAY MODE, installed into
-- ServerStorage.TmpChecks next to CheckLib:
--   { phase = "a" }  LeaveAt 30 s: nothing; 10 min: the pads' fill, per boss, summary sent; Collect pays exactly that
--                    once (a second Collect 'none'); 3 h: each pad capped at 2 h with the cash already on it counting;
--                    [M2-02 M9] no double pay: a pad walked over first pays only what is left, a boss moved off its
--                    spot pays 0, the total paid never exceeds the pads' fill; rebirth multiplier; no bosses: nothing.
--   { phase = "b" }  the real path: Leave (saves leftAt), ClockOffset +15 min, Rejoin: the summary from the SAVED
--                    leave time; Collect; cash survives a second leave and rejoin.
-- Every pass forced off with PassOwned first. Leaves the profile wiped and every hook cleared.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Carry, Base, Income, Session, Zones = L.Config, L.Carry, L.Base, L.Income, L.Session, L.Zones
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Offline = require(SSS.Systems.Offline)
local Ids = require(RS.Shared.Ids)
local HttpService = game:GetService("HttpService")
local s = L.s
local TestHooks = L.TestHooks

local ctx = L.begin("Offline", ARGS)
local p = ctx.p

local function passesOff()
	local parts = {}
	for _, k in ipairs(Ids.SHOP_KEYS) do
		if Ids.isPass(k) then table.insert(parts, k .. "=off") end
	end
	L.hook(ctx, "PassOwned", table.concat(parts, ","))
	task.wait(0.1)
end
local function prof() return Session.get(p) end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
local function grant(v) L.hook(ctx, "GrantBoss", v); task.wait(0.25) end
local function at(i) return (Base.bossAt(prof(), i)) end
local function fresh()
	clearCarry()
	L.hook(ctx, "Wipe", true)
	task.wait(0.5)
	workspace:SetAttribute("HFB_ClockOffset", nil)
	workspace:SetAttribute("HFB_LeaveAt", nil)
	passesOff()
	Offline.cancel(p)
end
local function leaveAt(n)
	workspace:SetAttribute("HFB_LeaveAt", nil)
	task.wait(0.05)
	L.hook(ctx, "LeaveAt", n)
	task.wait(0.3)
	return TestHooks.reports.offline
end
local function rate(i) local b = at(i); return Income.rate(prof(), b, Income.mult(p)) end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) end

fresh()

if ctx.phase == "a" then
	-- no bosses: nothing to show even after 10 minutes
	local r0 = leaveAt(600)
	L.check(ctx, "away 10 min with no bosses: nothing shown (earned 0)", r0 and r0.shown == false and Offline.pending(p) == nil, r0 and r0.away)

	grant("z1_t1,to=1")
	grant("z1_t3,to=2,level=3")
	local r1, r2 = rate(1), rate(2)
	L.check(ctx, "two bosses on spots 1 and 2 earning", r1 > 0 and r2 > 0, ("%s/s and %s/s"):format(s(r1), s(r2)))

	-- 30 s: nothing
	local a = leaveAt(30)
	L.check(ctx, "LeaveAt 30 s: nothing shown (under 60 s)", a and a.shown == false and a.away >= 30 and a.away < 60 and Offline.pending(p) == nil, a and a.away)

	-- 10 minutes
	local cash0 = prof().cash
	local b = leaveAt(600)
	local sum = b and b.summary
	local exp1, exp2 = math.floor(600 * r1), math.floor(600 * r2)
	L.check(ctx, "LeaveAt 10 min: summary shown, seconds 600", b and b.shown == true and sum and sum.seconds >= 600 and sum.seconds <= 601, sum and sum.seconds)
	local u1, u2 = at(1).uid, at(2).uid
	L.check(ctx, "10 min: per boss = 600 s x its income (whole cash), total = their sum",
		sum and near(sum.perBoss[u1], exp1, r1 + 1) and near(sum.perBoss[u2], exp2, r2 + 1) and sum.total == sum.perBoss[u1] + sum.perBoss[u2],
		sum and HttpService:JSONEncode(sum))
	L.check(ctx, "10 min: no cash was paid by the summary itself (the money is on the pads)", prof().cash == cash0, prof().cash)
	local padBefore = Income.onPad(prof(), at(1), Zones.now(), Income.mult(p)) + Income.onPad(prof(), at(2), Zones.now(), Income.mult(p))
	local paid = Offline.collect(p)
	L.check(ctx, "Collect pays exactly the summary's total, as earned cash", paid == sum.total and near(prof().cash, cash0 + sum.total) and prof().boughtCash == 0, ("paid %s cash %s"):format(s(paid), s(prof().cash)))
	local padAfter = Income.onPad(prof(), at(1), Zones.now(), Income.mult(p)) + Income.onPad(prof(), at(2), Zones.now(), Income.mult(p))
	L.check(ctx, "[M9] the collect came off the pads: pads before - pads after = paid (no new money)", near(padBefore - padAfter, paid, r1 + r2 + 1), ("%s - %s vs %s"):format(s(padBefore), s(padAfter), s(paid)))
	L.check(ctx, "a second Collect is refused (nothing pending, nothing paid)", Offline.collect(p) == nil and near(prof().cash, cash0 + sum.total), prof().cash)

	-- [M9] walk-over first: the pad already collected pays only what is left
	local c = leaveAt(600)
	local cashA = prof().cash
	local got1 = Income.collect(p, 1) -- what walking onto CashPad_1 does
	local paid2 = Offline.collect(p)
	local per2 = c.summary.perBoss[u2]
	L.check(ctx, "[M9] pad 1 walked over first: Collect pays pad 2's share and at most what is left on pad 1 (never twice)",
		got1 > 0 and paid2 ~= nil and paid2 <= per2 + 1 and near(prof().cash, cashA + got1 + paid2),
		("walk %s, collect %s, pad 2 share %s"):format(s(got1), s(paid2), s(per2)))

	-- [M9] a boss moved off its spot pays 0
	local d = leaveAt(600)
	Session.mutate(p, function(q)
		for _, bb in ipairs(q.bosses) do if bb.uid == u2 then bb.spot = 5 end end
	end)
	local cashB = prof().cash
	local paid3 = Offline.collect(p)
	L.check(ctx, "[M9] a boss no longer on the spot it was summarised on pays 0; the other pays its share",
		paid3 ~= nil and near(paid3, d.summary.perBoss[u1], 1) and near(prof().cash, cashB + paid3), ("paid %s, boss 1 share %s"):format(s(paid3), s(d.summary.perBoss[u1])))
	Session.mutate(p, function(q)
		for _, bb in ipairs(q.bosses) do if bb.uid == u2 then bb.spot = 2 end end
	end)

	-- 3 hours: capped at 2 h a pad, cash already on the pad counting toward the cap
	fresh()
	grant("z1_t1,to=1")
	grant("z1_t2,to=2")
	Session.mutate(p, function(q)
		for _, bb in ipairs(q.bosses) do if bb.spot == 1 then bb.padCash = 100 end end
	end)
	local q1, q2 = rate(1), rate(2)
	local e = leaveAt(3 * 3600)
	local es = e and e.summary
	local cap1, cap2 = Config.Base.PAD_CAP_S * q1, Config.Base.PAD_CAP_S * q2
	L.check(ctx, "LeaveAt 3 h: shown, seconds 10,800", e and e.shown and es.seconds >= 10800 and es.seconds <= 10801, es and es.seconds)
	L.check(ctx, "3 h: pad 2 capped at PAD_CAP_S of its income (1,800 s x rate since REL75-OFF-1), not 3 h", near(es.perBoss[at(2).uid], math.floor(cap2), 1), ("%s vs cap %s (3 h would be %s)"):format(s(es.perBoss[at(2).uid]), s(cap2), s(10800 * q2)))
	L.check(ctx, "3 h: pad 1 had $100 on it: earned = cap - 100 (the cash on the pad counts toward the cap)", near(es.perBoss[at(1).uid], math.floor(cap1 - 100), 1), ("%s vs %s"):format(s(es.perBoss[at(1).uid]), s(cap1 - 100)))
	local cashC = prof().cash
	local paid4 = Offline.collect(p)
	L.check(ctx, "3 h: Collect pays the capped total; pad 1 keeps its old $100 (only the offline share moves)",
		paid4 == es.total and near(prof().cash, cashC + es.total) and near(Income.onPad(prof(), at(1), Zones.now(), Income.mult(p)), 100, q1 + 1),
		("paid %s, pad 1 now %s"):format(s(paid4), s(Income.onPad(prof(), at(1), Zones.now(), Income.mult(p)))))

	-- the rebirth multiplier applies (2 rebirths: x2)
	fresh()
	grant("z1_t1,to=1")
	L.hook(ctx, "SetRebirths", 2)
	task.wait(0.2)
	local f = leaveAt(600)
	local base = Income.perSecond("z1_t1", 1)
	L.check(ctx, "2 rebirths: the offline amount follows the income multiplier (x2)", f and f.shown and near(f.summary.total, math.floor(600 * base * 2), 2), f and f.summary and f.summary.total)
	Offline.cancel(p)
	L.check(ctx, "Offline.cancel (rebirth): nothing pending, a Collect then pays nothing", Offline.pending(p) == nil and Offline.collect(p) == nil)
	L.check(ctx, "Auto Punch and Power never run offline: Power unchanged by the away time", prof().power == 0, prof().power)
elseif ctx.phase == "r" then
	-- REL75-CASH (requirements/rel75-cash.md section 7 items 3 and 4; scripter-cash 2026-12-03): the measurements against the sheet
	local ES = Config.Income.EARN_SCALE
	grant("z5_t1,to=1")
	local f = leaveAt(2 * 3600)
	local want = math.floor(Config.Zones.INCOME.z5_t1 * ES * Config.Base.PAD_CAP_S)
	L.note(ctx, ("REL75 offline 2 h on one z5_t1 L1: total %s (REL75-OFF-1: capped at 30 min = $5,280,000; was $21,120,000 at the 2 h cap)"):format(s(f and f.summary and f.summary.total)))
	L.check(ctx, "REL75 item 4 + REL75-OFF-1: 2 h away on one z5_t1 L1 (no Vault Hamster) pays the 30 min cap = $5,280,000 (4,400 x EARN_SCALE x 1,800)", f and f.shown and near(f.summary.total, want, 2) and near(want, 5280000, 1), f and f.summary and f.summary.total)
	Offline.cancel(p)
	fresh()
	grant("z3_t1,to=1")
	local Shop = require(SSS.Systems.Shop)
	local small = Shop.amountFor(p, "product_cash_small")
	L.note(ctx, ("REL75 pack small with one z3_t1 L1: %s/s -> $%s (sheet $61,200)"):format(s(Shop.incomePerSecond(p)), s(small)))
	L.check(ctx, "REL75 item 3: Shop.amountFor(small) with one z3_t1 L1, no passes = $61,200 (today's dollars, REL75-CASH-4)", small == 61200, small)
elseif ctx.phase == "b" then
	grant("z1_t2,to=1")
	local r = rate(1)
	Session.save(p, "check")
	L.hook(ctx, "Leave", true)
	local lv = L.waitFor(function() local x = TestHooks.reports.leave; return x and x.userId == p.UserId and x end, 15)
	L.check(ctx, "Leave: final save written with leftAt", lv and lv.status == "saved", lv and lv.status)
	local _, rec = Session._test.rawRead(p.UserId)
	L.check(ctx, "the saved record holds leftAt (server time)", type(rec) == "table" and type(rec.leftAt) == "number" and rec.leftAt > 0, rec and rec.leftAt)
	L.hook(ctx, "ClockOffset", 900)
	task.wait(0.1)
	TestHooks.reports.offline = nil
	L.hook(ctx, "Rejoin", true)
	local rj = L.waitFor(function() local x = TestHooks.reports.offline; return x and x.userId == p.UserId and x end, 20)
	local sum = rj and rj.summary
	L.check(ctx, "Rejoin after 15 min (clock hook): the summary comes from the saved leave time (about 900 s)", rj and rj.shown and sum.seconds >= 899 and sum.seconds <= 905, sum and sum.seconds)
	L.check(ctx, "and it is the pad's fill for that time (900 s x income)", sum and near(sum.total, math.floor(900 * r), r * 5 + 1), sum and sum.total)
	local sent = L.waitFor(function() return Offline.pending(p) ~= nil end, 3)
	L.check(ctx, "the summary is held for the client (resent at 2, 6 and 15 s until collected)", sent == true)
	local cash0 = prof().cash
	local paid = Offline.collect(p)
	L.check(ctx, "Collect after the rejoin pays it once", paid == sum.total and near(prof().cash, cash0 + paid), paid)
	Session.save(p, "check")
	workspace:SetAttribute("HFB_Leave", nil)
	workspace:SetAttribute("HFB_Rejoin", nil)
	task.wait(0.1)
	L.hook(ctx, "Leave", true)
	L.waitFor(function() local x = TestHooks.reports.leave; return x and x ~= lv and x end, 15)
	workspace:SetAttribute("HFB_ClockOffset", nil)
	TestHooks.reports.offline = nil
	L.hook(ctx, "Rejoin", true)
	local rj2 = L.waitFor(function() local x = TestHooks.reports.offline; return x and x.userId == p.UserId and x end, 20)
	L.check(ctx, "the collected cash survives a second leave and rejoin; rejoining at once shows nothing (under 60 s)",
		near(prof().cash, cash0 + paid) and rj2 and rj2.shown == false, ("cash %s, shown %s"):format(s(prof() and prof().cash), tostring(rj2 and rj2.shown)))
	workspace:SetAttribute("HFB_Leave", nil)
	workspace:SetAttribute("HFB_Rejoin", nil)
elseif ctx.phase == "c" then
	-- M6-PET-1 (the manager, 2026-11-30: "check the vault hamster"): a REAL join's order. The pass answers come from Roblox
	-- after the join (measured 0.39 s) and a profile can be live first (0.35 s). The summary must count Vault Hamster's
	-- +4 h pad cap and Penny Pig's 2x. Each round: pads emptied, Leave (saves leftAt), ClockOffset + away, the pass cache
	-- emptied (Passes.refetch) with answers that take 1 s (Passes.setAskFn), Rejoin.
	local Passes = require(SSS.Systems.Passes)
	local origWait = Config.Offline.PASS_WAIT_S
	local ok, err = pcall(function()
		grant("z1_t1,to=1")
		local r = rate(1) -- every pass off (hook): the 1x rate, base cap
		local off = 0
		local function join(ownedKeys, awayS)
			local ids = {}
			for _, k in ipairs(ownedKeys) do ids[Passes.id(k)] = true end
			ctx.expect = "check"
			Session.mutate(p, function(q) for _, b in ipairs(q.bosses) do b.padCash = 0; b.padStamp = Zones.now() end end)
			ctx.expect = nil
			Session.save(p, "check")
			workspace:SetAttribute("HFB_Leave", nil)
			workspace:SetAttribute("HFB_Rejoin", nil)
			task.wait(0.05)
			TestHooks.reports.leave = nil
			L.hook(ctx, "Leave", true)
			L.waitFor(function() local x = TestHooks.reports.leave; return x and x.userId == p.UserId and x end, 15)
			off += awayS
			L.hook(ctx, "ClockOffset", off)
			workspace:SetAttribute("HFB_PassOwned", nil) -- Roblox's answer (the seam below), not the hook
			Passes.setAskFn(function(_pl, id)
				task.wait(1.0)
				return true, ids[id] == true
			end)
			Passes.refetch(p) -- a join's state: no answer yet, each comes 1 s later
			task.wait(0.1)
			TestHooks.reports.offline = nil
			L.hook(ctx, "Rejoin", true)
			local rj = L.waitFor(function() local x = TestHooks.reports.offline; return x and x.userId == p.UserId and x end, 20)
			return rj
		end
		local function total(rj) return rj and rj.summary and rj.summary.total or 0 end
		-- c0: the old order (no wait for the answers) reproduced: Vault Hamster owned, 3 h away, summary capped at 2 h
		Config.Offline.PASS_WAIT_S = 0
		local a = join({ "pass_pet_vault" }, 10800)
		L.check(ctx, "PET c0 the race (PASS_WAIT_S 0 = before M6-PET-1): Vault Hamster owned, 3 h away, the summary stops at 2 h (the base cap)",
			a and a.shown and near(total(a), math.floor(r * Config.Base.PAD_CAP_S), r + 1), ("total %s, 2 h %s, 3 h %s"):format(s(total(a)), s(r * 7200), s(r * 10800)))
		if Offline.pending(p) then Offline.collect(p) end
		Config.Offline.PASS_WAIT_S = origWait
		-- c1: the fix: the join waits for the answers; Vault Hamster owned -> 3 h counted (cap 2 h + 4 h)
		local b = join({ "pass_pet_vault" }, 10800)
		L.check(ctx, "PET c1 Vault Hamster owned, answers 1 s after the join: the summary counts the full 3 h (cap 6 h)",
			b and b.shown and near(total(b), math.floor(r * 10800), r + 1) and b.capSeconds == Config.Base.PAD_CAP_S + Config.Pets.BENEFITS.pet_vault.padCap.add,
			("total %s want %s, cap %s, waited %s s"):format(s(total(b)), s(r * 10800), s(b and b.capSeconds), s(b and b.waited)))
		L.check(ctx, "PET c1 it waited for the answers (about 1 s, under PASS_WAIT_S) and every pass had answered", b and b.answered == true and (b.waited or 0) >= 0.5 and (b.waited or 99) < (origWait or 0), s(b and b.waited))
		local cash0 = prof().cash
		local paid = Offline.collect(p)
		L.check(ctx, "PET c1 Collect pays the 3 h shown, once", paid == total(b) and near(prof().cash, cash0 + total(b)) and Offline.collect(p) == nil, paid)
		-- c2: a player without the pet: 2 h, nothing granted
		local c = join({}, 10800)
		L.check(ctx, "PET c2 no Vault Hamster: 3 h away pays the base 2 h (nothing granted to a non-owner)", c and c.shown and near(total(c), math.floor(r * Config.Base.PAD_CAP_S), r + 1) and c.capSeconds == Config.Base.PAD_CAP_S, ("%s, cap %s"):format(s(total(c)), s(c and c.capSeconds)))
		if Offline.pending(p) then Offline.collect(p) end
		-- c3: Penny Pig (2x income) is counted too (1 h away, under every cap)
		local d = join({ "pass_2x_cash" }, 3600)
		L.check(ctx, "PET c3 Penny Pig owned, answers after the join: 1 h away counts at 2x", d and d.shown and near(total(d), math.floor(2 * r * 3600), 2 * r + 1), ("%s want %s"):format(s(total(d)), s(2 * r * 3600)))
		if Offline.pending(p) then Offline.collect(p) end
	end)
	if not ok then L.check(ctx, "PET c ran to the end", false, tostring(err)) end
	Config.Offline.PASS_WAIT_S = origWait
	Passes.setAskFn(nil)
	workspace:SetAttribute("HFB_Leave", nil)
	workspace:SetAttribute("HFB_Rejoin", nil)
	workspace:SetAttribute("HFB_ClockOffset", nil)
	Passes.refetch(p) -- Roblox's own answers again
	task.wait(0.6)
end

clearCarry()
fresh()
workspace:SetAttribute("HFB_SetRebirths", nil)
L.finish(ctx)
