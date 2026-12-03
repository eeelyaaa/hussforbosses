if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- RedPanda (M75-PANDA, scripter C, 2026-12-02; requirements/m7.5-contract.md section 5, m7.5-plan.md M75-PANDA; evidence
-- team/verification/m75-red-panda.md). PLAY MODE on the stand-in, installed by checks/RedPandaInstall.lua:
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.RedPanda)({ phase = "a" })
-- Each phase in its own fresh play session (each is under 50 s). The character is parked 80 studs above its plot (no walk-over collect)
-- and every pass is off (no Auto Collect) unless a row says otherwise. HFB_PandaEvery = 2 (the hook) for every timed row.
--   { phase = "a" }  K config and pure rows (every(), dashS, the pick: fullest, ties, own pad, carried, empty; placed(); no Panda remote);
--                    1 no panda placed: no timer, no run; 2 placed: the timer starts, the first run >= every later, PandaRun
--                    "<spot>:<server time>", the collect dashS later through Income.collect (fullest pad, cash +amount, Income.stats row,
--                    pad_collect analytics once, funnel); 3 one run per interval (the hook's 2 s); 4 every pad empty: nothing that
--                    interval; 5 two pandas placed: still one run per interval
--   { phase = "b" }  6 leave (Leave hook): stops at once, nothing while the owner has no profile; rejoin: a fresh timer; 7 a temp profile
--                    (rejoin with HFB_SaveOff): never runs; 8 the panda leaves its spot during the dash: no collect, timer gone, re-placing
--                    starts it fresh; 9 the target boss leaves during the dash: no collect ('moved'); 10 to the crate: stops; 11 rebirth: the
--                    panda is kept on a spot, the runner keeps its interval
--   { phase = "c" }  12 an Auto Collect owner (EVERY_S 1): cash = the sum of every collect row (no pad paid twice), never more than the
--                    pads held + their fill; 13 RED_PANDA off (hook): the loop stops, no PandaRun, nothing collected, the rotation is Champ
--                    Roo alone; on again: the rotation's panda week, the star rule (no second copy), the panda's income (a Rare of B x stars)
--   { phase = "off" } run with EVERY flag at its Live value AND HFB_Flag_RED_PANDA = "off" from server start (REL75; the flags-off session): RED_PANDA off, no loop, no
--                    PandaRun, a placed panda does nothing, the rotation is Champ Roo alone, no Boss_sp_scrap in Workspace
-- Runtime overrides (Config.AutoCollect.EVERY_S, Analytics.padCollect spy, Ids.SPECIALS) are restored; every hook is cleared by L.finish.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Session, Income, Carry, Ids, Zones = L.Config, L.Session, L.Income, L.Carry, L.Ids, L.Zones
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local RP = require(SSS.Systems.RedPanda)
local Analytics = require(SSS.Systems.Analytics)
local Funnel = require(SSS.Systems.Funnel)
local Offline = require(SSS.Systems.Offline)
local Rewards = require(SSS.Systems.Rewards)
local s = L.s
local function j(v) local ok, r = pcall(HttpService.JSONEncode, HttpService, v); return ok and r or tostring(v) end

local ctx = L.begin("RedPanda", ARGS)
local p = ctx.p
local ID = "sp_scrap"
local onStandIn = Config.Data.STORE_BASE == "GateStandIn" or Session.state(p) == "temp"
if not L.check(ctx, "runs on the stand-in profile, never the manager's", onStandIn, "store=" .. tostring(Config.Data.STORE_BASE)) then
	L.finish(ctx)
	return
end

local function prof() return Session.get(p) end
local function cash() return prof().cash end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
local plot = Session.plot(p)
local park = (plot and plot:GetPivot().Position or ctx.hrp.Position) + Vector3.new(0, 80, 0)
local function parkChar() ctx.hrp.Anchored = false; L.tp(ctx, park); ctx.hrp.Anchored = true end
-- the placed set: { { spot, creatureId, padCash, stampAhead? } }; stampAhead > 0 puts the pad stamp in the future (the pad does not fill)
local function setBosses(list)
	local now = Zones.now()
	local uids = {}
	for i = 1, #list do uids[i] = Session.newUid(p) end
	local ok = Session.mutate(p, function(q)
		q.bosses = {}
		for i, e in ipairs(list) do
			table.insert(q.bosses, { uid = uids[i], creatureId = e[2], level = 1, spot = e[1], padCash = e[3] or 0, padStamp = now + (e[4] or 0) })
		end
		table.sort(q.bosses, function(a, b) return a.spot < b.spot end)
	end)
	task.wait(0.05)
	return ok
end
local function bossOn(spot) for _, b in ipairs(prof().bosses) do if b.spot == spot then return b end end return nil end
local function runsSince(t0)
	local out = {}
	for _, r in ipairs(RP.stats.runs) do if r.userId == p.UserId and r.at >= t0 then table.insert(out, r) end end
	return out
end
local function collectsSince(t0)
	local out = {}
	for _, r in ipairs(Income.stats.collects) do if r.userId == p.UserId and r.at >= t0 then table.insert(out, r) end end
	return out
end
local function padsSum()
	local now, mult, sum = Zones.now(), Income.mult(p), 0
	for _, b in ipairs(prof().bosses) do sum += Income.onPad(prof(), b, now, mult) end
	return sum
end
local function ratesSum()
	local mult, sum = Income.mult(p), 0
	for _, b in ipairs(prof().bosses) do sum += Income.rate(prof(), b, mult) end
	return sum
end
-- PandaRun changes as they happen
local attrLog = {}
table.insert(ctx.conns, p:GetAttributeChangedSignal(RP.ATTR):Connect(function()
	table.insert(attrLog, { v = p:GetAttribute(RP.ATTR), at = os.clock(), st = workspace:GetServerTimeNow() })
end))
local function attrsSince(t0)
	local out = {}
	for _, e in ipairs(attrLog) do if e.at >= t0 and e.v ~= nil then table.insert(out, e) end end
	return out
end
local function fresh()
	clearCarry()
	L.hook(ctx, "Wipe", true)
	task.wait(0.5)
	workspace:SetAttribute("HFB_Wipe", nil)
	Offline.cancel(p)
	RP._reset(p)
	L.passesOff(ctx)
	parkChar()
end

local EVERY = 2
L.hook(ctx, "PandaEvery", EVERY)
fresh()
-- M75-MERGE: phase "off" runs with RED_PANDA OFF from server start (REL75: RED_PANDA is Live now, so the caller forces it off by hook on top of
-- the Live flag set), so its setup row asks for the loop OFF (O1 says the rest)
if ctx.phase == "off" then
	L.check(ctx, "setup (RED_PANDA forced off from server start): RED_PANDA off, the loop not running, plot owned, profile live, Offline.ready", not RP.enabled() and not RP.running() and plot ~= nil and plot:GetAttribute("OwnerUserId") == p.UserId and Session.isSaving(p) and Offline.ready(p))
else
	L.check(ctx, "setup: RED_PANDA on in Studio, the loop runs, plot owned, profile live, Offline.ready", RP.enabled() and RP.running() and plot ~= nil and plot:GetAttribute("OwnerUserId") == p.UserId and Session.isSaving(p) and Offline.ready(p))
end

-- the analytics spy (pad_collect through Income.collect's record)
local pcCalls = {}
local realPC = Analytics.padCollect
Analytics.padCollect = function(pl, amount) if pl == p then table.insert(pcCalls, { amount = amount, at = os.clock() }) end; return realPC(pl, amount) end
local savedAC = table.clone(Config.AutoCollect)
local hadScrap = table.find(Ids.SPECIALS, ID) ~= nil

local okBody, errBody = pcall(function()
if ctx.phase == "a" then
	-- K: config and pure rows
	local row = Config.Specials.ROWS[ID]
	L.check(ctx, "K1 ROWS.sp_scrap: collectEveryS 45, dashS 0.6, incomeMult 1.0, height 6, flag RED_PANDA; Ids.SPECIAL_TIERS.sp_scrap 3 (a Rare); isSpecial", row.collectEveryS == 45 and row.dashS == 0.6 and row.incomeMult == 1.0 and row.height == 6 and row.flag == "RED_PANDA" and Ids.SPECIAL_TIERS[ID] == 3 and Ids.isSpecial(ID))
	L.check(ctx, "K2 every(): the hook 2 -> 2", RP.every() == 2)
	L.hook(ctx, "PandaEvery", 3); local e3 = RP.every()
	L.hook(ctx, "PandaEvery", 0); local e0 = RP.every()
	L.hook(ctx, "PandaEvery", 99999); local eBig = RP.every()
	workspace:SetAttribute("HFB_PandaEvery", nil); local eNone = RP.every()
	L.hook(ctx, "PandaEvery", EVERY)
	L.check(ctx, "K3 PandaEvery 3 -> 3; out of range (0, 99999) and unset -> 45 (the row)", e3 == 3 and e0 == 45 and eBig == 45 and eNone == 45, j({ e3, e0, eBig, eNone }))
	local now = Zones.now()
	local function fp(list, carryUid)
		local t = { bosses = {} }
		for _, e in ipairs(list) do table.insert(t.bosses, { uid = e[1], creatureId = e[2], level = 1, spot = e[3], padCash = e[4], padStamp = now + 1000 }) end
		if carryUid then t.carry = { origin = "spot", uid = carryUid } end
		return t
	end
	local s1 = RP.pick(fp({ { "a", "z1_t1", 1, 3000 }, { "b", "z1_t2", 2, 3000 }, { "c", ID, 3, 100 } }), now, 1)
	local s2 = RP.pick(fp({ { "a", "z1_t1", 1, 3000 }, { "b", "z1_t2", 2, 3000 }, { "c", ID, 3, 9000 } }), now, 1)
	local s3 = RP.pick(fp({ { "a", "z1_t1", 1, 3000 }, { "b", "z1_t2", 2, 5000 }, { "c", ID, 3, 0 } }, "b"), now, 1)
	local s4 = RP.pick(fp({ { "a", "z1_t1", 1, 0 }, { "c", ID, 3, 0 } }), now, 1)
	L.check(ctx, "K4 pick: a tie -> the lowest spot (1); its own pad when fullest (3); the carried boss skipped (1, not 2 with 5000); every pad empty -> nil", s1 == 1 and s2 == 3 and s3 == 1 and s4 == nil, j({ s1, s2, s3, s4 }))
	local pl1 = RP.placed(fp({ { "c", ID, 3, 0 } }))
	local pl2 = RP.placed(fp({ { "c", ID, 3, 0 } }, "c"))
	local pl3 = RP.placed({ bosses = {}, crate = { { uid = "c", creatureId = ID, level = 1 } } })
	local pl4 = RP.placed(fp({ { "a", "z1_t1", 1, 0 } }))
	L.check(ctx, "K5 placed(): on a spot yes; carried off its spot no; in the crate no; none no", pl1 and not pl2 and not pl3 and not pl4)
	local remotes = RS:FindFirstChild("Remotes")
	local panda = {}
	if remotes then for _, d in ipairs(remotes:GetDescendants()) do if d.Name:lower():find("panda") then table.insert(panda, d:GetFullName()) end end end
	L.check(ctx, "K6 no remote for the panda (ReplicatedStorage.Remotes has no *Panda*): a client can neither move nor time it", remotes ~= nil and #panda == 0, table.concat(panda, ","))

	-- 1 no panda placed
	setBosses({ { 1, "z1_t1", 1000 }, { 2, "z1_t2", 5000 } })
	RP._reset(p)
	local t1, c1 = os.clock(), cash()
	task.wait(EVERY + 0.6)
	L.check(ctx, "1 no panda placed: no timer, no run, no PandaRun, cash unchanged (" .. (EVERY + 0.6) .. " s)", RP.timerOf(p) == nil and #runsSince(t1) == 0 and #attrsSince(t1) == 0 and p:GetAttribute(RP.ATTR) == nil and cash() == c1)

	-- 2 placed: the first run
	table.clear(pcCalls)
	local t2 = os.clock()
	setBosses({ { 1, "z1_t1", 1000 }, { 2, "z1_t2", 5000 }, { 3, ID, 0 } })
	local c2 = cash()
	local started = L.waitFor(function() return RP.timerOf(p) end, 1, 0.02)
	local tStart = RP.timerOf(p)
	local run1 = L.waitFor(function() return runsSince(t2)[1] end, EVERY + 2, 0.02)
	task.wait(0.1)
	local a1 = attrsSince(t2)[1]
	L.check(ctx, "2a placing the panda starts its timer within 0.5 s (a poll)", started ~= nil and tStart - t2 <= 0.5, tStart and s(tStart - t2))
	L.check(ctx, "2b the first run comes >= every after the start (2.0 .. 2.6 s): PandaRun = '2:<server time>' (the fullest pad, spot 2)",
		a1 ~= nil and tStart ~= nil and a1.at - tStart >= EVERY - 0.05 and a1.at - tStart <= EVERY + 0.6 and tostring(a1.v):match("^2:") ~= nil and math.abs((tonumber(tostring(a1.v):match(":(.+)$")) or 0) - a1.st) < 0.5,
		a1 and ("%s at +%s"):format(tostring(a1.v), s(a1.at - (tStart or 0))))
	L.check(ctx, "2c the collect dashS (0.6 s) after the signal: spot 2, amount >= 5000 (its pad) and < 5000 + 10 s of fill; cash rose by exactly that",
		run1 ~= nil and a1 ~= nil and run1.at - a1.at >= 0.55 and run1.at - a1.at <= 0.95 and run1.spot == 2 and run1.aborted == nil and run1.amount >= 5000 and run1.amount < 5000 + Income.rate(prof(), bossOn(2), Income.mult(p)) * 10 + 1 and math.abs(cash() - c2 - run1.amount) < 1e-6,
		run1 and ("spot %s amount %s after %s s"):format(tostring(run1.spot), s(run1.amount), s(run1.at - (a1 and a1.at or 0))))
	local cs = collectsSince(t2)
	local last = cs[#cs]
	L.check(ctx, "2d the walk-over path: one Income.stats row (spot 2, the amount, not auto), pad_collect analytics once with the amount, FirstCashCollected marked, pad 2 at 0",
		run1 ~= nil and #cs == 1 and last.spotIndex == 2 and last.auto == nil and math.abs(last.amount - run1.amount) < 1e-6 and #pcCalls == 1 and math.abs(pcCalls[1].amount - run1.amount) < 1e-6 and Funnel.has(p, "FirstCashCollected") and bossOn(2).padCash == 0,
		("%d rows, %d analytics"):format(#cs, #pcCalls))

	-- 3 one run per interval
	local t3 = os.clock()
	task.wait(3 * EVERY + 0.5)
	local r3 = runsSince(t3)
	local all = runsSince(t2)
	local minGap, maxGap = math.huge, 0
	for i = 2, #all do local g = all[i].at - all[i - 1].at; minGap = math.min(minGap, g); maxGap = math.max(maxGap, g) end
	L.check(ctx, "3 one run per interval: " .. (3 * EVERY + 0.5) .. " s at every 2 -> 3 runs (2..4), runs >= 1.95 s and <= 2.6 s apart, each a PandaRun",
		#r3 >= 2 and #r3 <= 4 and minGap >= EVERY - 0.05 and maxGap <= EVERY + 0.6 and #attrsSince(t2) == #all, ("%d runs, gaps %s..%s"):format(#r3, s(minGap), s(maxGap)))

	-- 4 every pad empty (stamps in the future: nothing fills)
	setBosses({ { 1, "z1_t1", 0, 1000 }, { 2, "z1_t2", 0, 1000 }, { 3, ID, 0, 1000 } })
	RP._reset(p)
	local t4, c4, e4 = os.clock(), cash(), RP.stats.skips.empty or 0
	task.wait(2 * EVERY + 0.6)
	L.check(ctx, "4 every pad empty: no run and no PandaRun over two intervals, cash unchanged, counted 'empty'", #runsSince(t4) == 0 and #attrsSince(t4) == 0 and cash() == c4 and (RP.stats.skips.empty or 0) >= e4 + 1, ("empty %d -> %d"):format(e4, RP.stats.skips.empty or 0))

	-- 5 two pandas
	setBosses({ { 1, "z1_t1", 2000 }, { 2, ID, 0 }, { 3, ID, 0 } })
	RP._reset(p)
	local t5 = os.clock()
	task.wait(2 * EVERY + 1.0)
	local r5 = runsSince(t5)
	local g5 = math.huge
	for i = 2, #r5 do g5 = math.min(g5, r5[i].at - r5[i - 1].at) end
	L.check(ctx, "5 two pandas placed (a second copy held by mistake): still ONE runner, 1..2 runs in 5 s, >= 1.95 s apart (never doubled)", #r5 >= 1 and #r5 <= 2 and (#r5 < 2 or g5 >= EVERY - 0.05), ("%d runs, gap %s"):format(#r5, s(g5)))
end

if ctx.phase == "b" then
	-- 6 leave and rejoin
	setBosses({ { 1, "z1_t1", 3000 }, { 2, ID, 0 } })
	RP._reset(p)
	L.waitFor(function() return RP.timerOf(p) end, 1, 0.02)
	local tl = os.clock()
	L.hook(ctx, "Leave", true)
	local gone = L.waitFor(function() return Session.get(p) == nil end, 8, 0.05)
	task.wait(0.4)
	L.check(ctx, "6a leave: the profile is gone and the runner stopped within a poll (timer nil, PandaRun nil)", gone ~= nil and RP.timerOf(p) == nil and p:GetAttribute(RP.ATTR) == nil)
	task.wait(EVERY + 0.5)
	L.check(ctx, "6b nothing while the owner has no profile (" .. (EVERY + 0.5) .. " s)", #runsSince(tl) == 0 and #attrsSince(tl) == 0 and RP.timerOf(p) == nil)
	local tr = os.clock()
	L.hook(ctx, "Rejoin", true)
	local live = L.waitFor(function() return Session.state(p) == "live" end, 12, 0.05)
	local st = L.waitFor(function() return RP.timerOf(p) end, 2, 0.02)
	local tStart = RP.timerOf(p)
	local run = L.waitFor(function() return runsSince(tr)[1] end, EVERY + 6, 0.05)
	L.check(ctx, "6c rejoin: the saved panda is on its spot, a FRESH timer (started after the rejoin), the first run >= every after it, collecting spot 1",
		live ~= nil and st ~= nil and tStart >= tr and bossOn(2) ~= nil and bossOn(2).creatureId == ID and run ~= nil and run.at - tStart >= EVERY - 0.05 and run.spot == 1 and run.amount > 0,
		run and ("+%s s, spot %s, %s"):format(s(run.at - tStart), tostring(run.spot), s(run.amount)))

	-- 7 a temp profile (rejoin with SaveOff): never runs
	L.hook(ctx, "Leave", true)
	L.waitFor(function() return Session.get(p) == nil end, 8, 0.05)
	L.hook(ctx, "SaveOff", true)
	L.hook(ctx, "Rejoin", true)
	L.waitFor(function() return Session.get(p) ~= nil end, 8, 0.05)
	local stTemp = Session.state(p)
	workspace:SetAttribute("HFB_SaveOff", nil)
	setBosses({ { 1, "z1_t1", 3000 }, { 2, ID, 0 } })
	local t7 = os.clock()
	task.wait(EVERY + 0.8)
	L.check(ctx, "7 a temp profile (state 'temp', nothing saved) with a placed panda: no timer, no run, no PandaRun, counted 'notLive'",
		stTemp == "temp" and RP.timerOf(p) == nil and #runsSince(t7) == 0 and #attrsSince(t7) == 0 and (RP.stats.skips.notLive or 0) > 0, stTemp)
	L.hook(ctx, "Leave", true)
	L.waitFor(function() return Session.get(p) == nil end, 8, 0.05)
	L.hook(ctx, "Rejoin", true)
	L.waitFor(function() return Session.state(p) == "live" end, 12, 0.05)
	task.wait(0.3)
	parkChar()

	-- 8 the panda leaves its spot during the dash
	setBosses({ { 1, "z1_t1", 4000 }, { 2, ID, 0 } })
	RP._reset(p)
	local t8 = os.clock()
	local sig = L.waitFor(function() return attrsSince(t8)[1] end, EVERY + 2, 0.01)
	local c8 = cash()
	Session.mutate(p, function(q) local keep = {}; for _, b in ipairs(q.bosses) do if b.creatureId ~= ID then table.insert(keep, b) end end; q.bosses = keep end)
	task.wait(RP.dash() + 0.4)
	local r8 = runsSince(t8)[1]
	L.check(ctx, "8a the panda leaves its spot during the dash (as a sale does): the run aborts 'notPlaced', nothing collected (cash, pad 1 kept), timer and PandaRun gone",
		sig ~= nil and r8 ~= nil and r8.aborted == "notPlaced" and r8.amount == 0 and cash() == c8 and bossOn(1).padCash >= 4000 and RP.timerOf(p) == nil and p:GetAttribute(RP.ATTR) == nil, r8 and tostring(r8.aborted))
	local t8b = os.clock()
	setBosses({ { 1, "z1_t1", 4000 }, { 3, ID, 0 } })
	L.waitFor(function() return RP.timerOf(p) end, 1, 0.02)
	local ts8 = RP.timerOf(p)
	task.wait(EVERY - 0.4)
	L.check(ctx, "8b placed again: the timer starts FRESH (after the re-place), no run before every", ts8 ~= nil and ts8 >= t8b and #runsSince(t8b) == 0)

	-- 9 the target leaves during the dash
	local t9 = os.clock()
	local sig9 = L.waitFor(function() return attrsSince(t9)[1] end, EVERY + 2, 0.01)
	local c9 = cash()
	Session.mutate(p, function(q) local keep = {}; for _, b in ipairs(q.bosses) do if b.spot ~= 1 then table.insert(keep, b) end end; q.bosses = keep end)
	task.wait(RP.dash() + 0.4)
	local r9 = runsSince(t9)[1]
	L.check(ctx, "9 the target boss leaves its spot during the dash: aborted 'moved', nothing collected, the runner goes on (timer kept)", sig9 ~= nil and tostring(sig9.v):match("^1:") ~= nil and r9 ~= nil and r9.aborted == "moved" and cash() == c9 and RP.timerOf(p) ~= nil, r9 and tostring(r9.aborted))

	-- 10 to the crate
	Session.mutate(p, function(q)
		local keep = {}
		for _, b in ipairs(q.bosses) do
			if b.creatureId == ID then table.insert(q.crate, { uid = b.uid, creatureId = b.creatureId, level = b.level }) else table.insert(keep, b) end
		end
		q.bosses = keep
	end)
	task.wait(0.4)
	L.check(ctx, "10 the panda to the crate: the runner stops (timer nil, PandaRun nil)", RP.timerOf(p) == nil and p:GetAttribute(RP.ATTR) == nil and RP.placed(prof()) == false)

	-- 11 rebirth: kept on a spot (DAY7.KEEP_ON_REBIRTH), the runner keeps its interval
	local Rebirth = require(SSS.Systems.Rebirth)
	Session.mutate(p, function(q) q.crate = {} end)
	setBosses({ { 1, "z1_t1", 1000 }, { 2, ID, 0 } })
	RP._reset(p)
	L.waitFor(function() return RP.timerOf(p) end, 1, 0.02)
	local ts11 = RP.timerOf(p)
	L.hook(ctx, "SetPower", Rebirth.required(prof().rebirths))
	task.wait(0.3)
	local t11 = os.clock()
	local res = Rebirth.request(p, { confirmed = true })
	task.wait(0.3)
	local kept = RP.placed(prof())
	local tAfter = RP.timerOf(p)
	-- the next tick (a run, or 'empty': the rebirth set every pad to 0) moves the timer on
	local tNext = L.waitFor(function() local t = RP.timerOf(p); return t ~= nil and t ~= ts11 and t end, EVERY + 1.5, 0.02)
	L.check(ctx, "11 rebirth: accepted; the panda is kept on a spot (KEEP_ON_REBIRTH), so the runner keeps the same interval (timer unchanged), its next tick >= every after the start",
		res and res.ok == true and kept and tAfter == ts11 and tNext ~= nil and ts11 ~= nil and tNext - ts11 >= EVERY - 0.05 and Config.Rewards.DAY7.KEEP_ON_REBIRTH == true and t11 > 0,
		j({ res and res.ok, res and res.reason, kept, tNext and ts11 and (tNext - ts11) }))
end

if ctx.phase == "c" then
	-- 12 an Auto Collect owner
	local AC = require(SSS.Systems.AutoCollect)
	L.passesOff(ctx, { pass_auto_collect = "on" })
	Funnel.mark(p, "FirstCashCollected")
	AC._reset(p)
	-- M75-MERGE: pads fill in WHOLE seconds (Income.secondsOn floors), so a 1 s sweep left no whole second on any pad when the panda
	-- looked (measured: 0 runs, skips empty 3). A 3 s sweep still runs both side by side and keeps 12b's no-double-pay proof.
	Config.AutoCollect.EVERY_S = 3
	setBosses({ { 1, "z1_t3", 3000 }, { 2, "z1_t4", 3000 }, { 3, ID, 0 } })
	RP._reset(p)
	local now0 = Zones.now()
	local t12, c12, pads0, rates0 = os.clock(), cash(), padsSum(), ratesSum()
	task.wait(3 * EVERY + 0.6)
	local elapsed = os.clock() - t12
	local rows = collectsSince(now0)
	local sum, nAuto, nWalk = 0, 0, 0
	for _, r in ipairs(rows) do sum += r.amount; if r.auto then nAuto += 1 else nWalk += 1 end end
	local runs12 = runsSince(t12)
	L.check(ctx, "12a an Auto Collect owner (sweep every 3 s here): both run (auto rows and panda runs), the panda still runs once per interval",
		nAuto >= 2 and #runs12 >= 2 and #runs12 <= 4, ("%d auto rows, %d panda runs (%d paid); skips %s; every %s"):format(nAuto, #runs12, nWalk, j(RP.stats.skips), tostring(RP.every())))
	L.check(ctx, "12b no pad paid twice: cash rose by exactly the sum of the collect rows, and never more than the pads held + their fill",
		math.abs((cash() - c12) - sum) < 1e-6 and (cash() - c12) <= pads0 + rates0 * (elapsed + 1) + 1, ("+%s = rows %s; pads %s + fill %s"):format(s(cash() - c12), s(sum), s(pads0), s(rates0 * elapsed)))
	for k, v in pairs(savedAC) do Config.AutoCollect[k] = v end
	L.passesOff(ctx)

	-- 13 flag off by the hook
	setBosses({ { 1, "z1_t1", 3000 }, { 2, ID, 0 } })
	RP._reset(p)
	L.waitFor(function() return RP.timerOf(p) end, 1, 0.02)
	if not hadScrap then table.insert(Ids.SPECIALS, ID) end
	L.hook(ctx, "Flag_RED_PANDA", "off")
	task.wait(0.4)
	local t13, c13 = os.clock(), cash()
	local folder = RS:FindFirstChild(Config.Features.FOLDER)
	task.wait(EVERY + 0.6)
	local st13 = Rewards.state(p)
	L.check(ctx, "13a RED_PANDA off: the loop stopped, no PandaRun, no timer, no run over an interval, cash and pad 1 unchanged; the clients' copy says off",
		not RP.running() and p:GetAttribute(RP.ATTR) == nil and RP.timerOf(p) == nil and #runsSince(t13) == 0 and cash() == c13 and bossOn(1).padCash >= 3000 and folder ~= nil and folder:GetAttribute("RED_PANDA") == false)
	L.check(ctx, "13b off (even with sp_scrap given skin rows for the run): the rotation is Champ Roo alone, nextSpecial nil (COMING SOON)", j(Rewards.day7Active()) == j({ "sp_champ" }) and (st13 == nil or st13.nextSpecial == nil), j(Rewards.day7Active()))
	workspace:SetAttribute("HFB_Flag_RED_PANDA", nil)
	task.wait(0.4)
	local active = Rewards.day7Active()
	L.check(ctx, "13c on again: the loop runs, the rotation is { sp_champ, sp_scrap }", RP.running() and j(active) == j({ "sp_champ", ID }), j(active))
	-- the star rule: owned and placed -> 'star', never a second copy
	local rw = Session.claim("Rewards")
	local tut = Session.claim("Tutorial")
	Session.mutate(p, function(x) x.tutorialDone = true; x.tutorialStep = 14 end, tut)
	Session.mutate(p, function(x) x.specials[ID] = { got = os.time(), stars = 0 } end, rw)
	L.hook(ctx, "DailyDay", 41000)
	Session.mutate(p, function(x) x.daily = { lastDay = 40999, nextIndex = 7, weeks = 1 } end, rw)
	task.wait(0.1)
	local d = Rewards.day7Of(prof(), 1)
	local held0 = Rewards.holds(prof(), ID)
	local q = Rewards.quote(p)
	local r = if q then Rewards._test.claimDaily(p, { quoteKey = q.quoteKey }) else { ok = false, reason = "noQuote" }
	task.wait(0.1)
	L.check(ctx, "13d week 1 = the panda; owned and placed: card 'star' (stars 1); the claim gives the star, NO second panda (held stays 1)",
		d.special == ID and d.give == "star" and d.stars == 1 and q ~= nil and q.cards[7].give == "star" and r.ok and Rewards.holds(prof(), ID) == held0 and held0 == 1 and prof().specials[ID].stars == 1, j({ d.give, r.ok, r.reason, held0, Rewards.holds(prof(), ID) }))
	-- the panda's income: a Rare of B x incomeMult x stars
	local INC = Config.Zones.INCOME
	local b1 = Income.baseOf(ID, 1, 0)
	local b3s2 = Income.baseOf(ID, 3, 2)
	L.check(ctx, "13e the panda earns like a Rare of B: base(B 1) = INCOME[z1_t3]; base(B 3, 2 stars) = INCOME[z3_t3] x 1.5; the placed one's base uses the profile's stars (1)",
		b1 == INC["z1_t3"] and math.abs(b3s2 - INC["z3_t3"] * 1.5) < 1e-6 and math.abs(Income.baseFor(prof(), bossOn(2)) - INC["z1_t3"] * 1.25) < 1e-6, j({ b1, b3s2 }))
	workspace:SetAttribute("HFB_DailyDay", nil)
end

if ctx.phase == "off" then
	-- RED_PANDA forced off from server start (REL75: the caller sets the Live flag set and HFB_Flag_RED_PANDA = "off" in edit mode)
	local folder = RS:FindFirstChild(Config.Features.FOLDER)
	L.check(ctx, "O1 RED_PANDA reads off (forced by hook) on the server and in the clients' copy; the runner's loop never started", Config.Features.on("RED_PANDA") == false and folder ~= nil and folder:GetAttribute("RED_PANDA") == false and not RP.running())
	setBosses({ { 1, "z1_t1", 3000 }, { 2, ID, 0 } })
	local t0, c0 = os.clock(), cash()
	task.wait(3)
	L.check(ctx, "O2 a placed panda (a Studio-made record) does nothing: no timer, no PandaRun, no run, cash and pad unchanged", RP.timerOf(p) == nil and p:GetAttribute(RP.ATTR) == nil and #runsSince(t0) == 0 and #attrsSince(t0) == 0 and cash() == c0 and bossOn(1).padCash >= 3000)
	L.check(ctx, "O3 the rotation is Champ Roo alone (nextSpecial nil = COMING SOON)", j(Rewards.day7Active()) == j({ "sp_champ" }) and Rewards.day7Of(prof(), 1).nextSpecial == nil, j(Rewards.day7Active()))
	L.check(ctx, "O4 no Boss_sp_scrap template in Workspace (held while RED_PANDA is off)", workspace:FindFirstChild("Boss_sp_scrap", true) == nil)
end
end)

Analytics.padCollect = realPC
for k, v in pairs(savedAC) do Config.AutoCollect[k] = v end
local has = table.find(Ids.SPECIALS, ID)
if not hadScrap and has then table.remove(Ids.SPECIALS, has) end
L.check(ctx, "the phase ran to the end; spy, Config.AutoCollect and Ids.SPECIALS restored", okBody and Analytics.padCollect == realPC and (table.find(Ids.SPECIALS, ID) ~= nil) == hadScrap, okBody and nil or tostring(errBody):sub(1, 400))
ctx.hrp.Anchored = false
clearCarry()
RP._reset(p)
if Session.get(p) then
	L.hook(ctx, "Wipe", true)
	task.wait(0.4)
end
L.finish(ctx)
