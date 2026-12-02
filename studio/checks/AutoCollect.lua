if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Auto Collect pass (requirements/auto-collect-pass.md, "Scripted checks" 1-8; scripter-autocollect, 2026-12-01). PLAY MODE, installed
-- into ServerStorage.TmpChecks next to CheckLib (Gate "install"), run through GateRun { ids = { "AutoCollect/a", "AutoCollect/b" } } on
-- the stand-in profile (HFB_SaveOff = true in edit mode before Play). Check 9 (repo scans) runs outside Studio.
--   { phase = "a" }  5 FirstCashCollected unset: nothing (run first in a fresh play session); 1 flag off: no loop, nothing collected,
--                    the buy refused; 2 owner, 3 placed bosses, clock +60 s: within one EVERY_S (10 s, the real value) cash rises by
--                    exactly what was on the pads, pads 0, one Base.AutoCollected; 3 not owned: nothing; 4 a second (stand-in)
--                    player's pads untouched, a crate boss and a boss carried off its spot not collected; 7 the pass turned on
--                    mid-session: one collect at once; 10 the purchase path (id 0 = no prompt; a real id prompts and confirms).
--   { phase = "b" }  6 LeaveAt 3 h: summary pending, nothing auto collected while it is younger than OFFLINE_WAIT_S, then paid once
--                    through Offline.collect, total = summary + later fill; 8 the rate: EVERY_S 0.5 for 10 s, collects and events at
--                    most one per tick, analytics at most one per ANALYTICS_EVERY_S.
-- Runtime overrides of Config.AutoCollect are restored; every hook is cleared by L.finish.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Carry, Base, Income, Session, Zones, Shop = L.Config, L.Carry, L.Base, L.Income, L.Session, L.Zones, L.Shop
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Offline = require(SSS.Systems.Offline)
local Passes = require(SSS.Systems.Passes)
local Funnel = require(SSS.Systems.Funnel)
local AC = require(SSS.Systems.AutoCollect)
local TestHooks = L.TestHooks
local s = L.s

local ctx = L.begin("AutoCollect", ARGS)
local p = ctx.p
local AC_CFG = Config.AutoCollect
local saved = table.clone(AC_CFG)
local savedId = Config.Shop.IDS.pass_auto_collect

local function prof() return Session.get(p) end
local function cash() return prof().cash end
local off = 0
local function adv(n) off += n; L.hook(ctx, "ClockOffset", off); task.wait(0.05) end
local function own(on) L.passesOff(ctx, { pass_auto_collect = on and "on" or "off" }) end
local function grant(v) L.hook(ctx, "GrantBoss", v); task.wait(0.3) end
local function placed()
	local t = {}
	for _, b in ipairs(prof().bosses) do if typeof(b.spot) == "number" then t[b.spot] = b end end
	return t
end
local function padsSum()
	local now, mult, sum = Zones.now(), Income.mult(p), 0
	for _, b in ipairs(prof().bosses) do
		if typeof(b.spot) == "number" then sum += Income.onPad(prof(), b, now, mult) end
	end
	return sum
end
local function ratesSum()
	local mult, sum = Income.mult(p), 0
	for _, b in ipairs(prof().bosses) do
		if typeof(b.spot) == "number" then sum += Income.rate(prof(), b, mult) end
	end
	return sum
end
local function collectsSince(n0, why)
	local out = {}
	for i = n0 + 1, #AC.stats.collects do
		local c = AC.stats.collects[i]
		if c.userId == p.UserId and (why == nil or c.why == why) then table.insert(out, c) end
	end
	return out
end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
-- the character parked high above its own plot: no walk-over collect can run (PAD_HEIGHT 8)
local plot = Session.plot(p)
local park = (plot and plot:GetPivot().Position or ctx.hrp.Position) + Vector3.new(0, 80, 0)
local function parkChar() L.tp(ctx, park); ctx.hrp.Anchored = true end
local function fresh()
	clearCarry()
	L.hook(ctx, "Wipe", true)
	task.wait(0.5)
	workspace:SetAttribute("HFB_Wipe", nil)
	Offline.cancel(p)
	AC._reset(p)
	for k, v in pairs(saved) do AC_CFG[k] = v end
	parkChar()
end
local function setup3(firstCollect)
	grant("z1_t1,to=1"); grant("z1_t2,to=2,level=2"); grant("z1_t3,to=3,level=3")
	if firstCollect then Funnel.mark(p, "FirstCashCollected") end
end

fresh()
L.check(ctx, "setup: Offline.ready for this join, plot owned, flag on in Studio", Offline.ready(p) and plot ~= nil and plot:GetAttribute("OwnerUserId") == p.UserId and AC.enabled() and AC.running())

if ctx.phase == "a" then
	-- 5 FirstCashCollected unset
	own(true)
	setup3(false)
	adv(60)
	local had = Funnel.has(p, "FirstCashCollected")
	if had then
		L.note(ctx, "FirstCashCollected was already set in memory for this session (an earlier check collected): row 5 needs a fresh play session")
	end
	local c0, n0 = cash(), #AC.stats.collects
	local a5, r5 = AC.tryCollect(p, "check")
	L.check(ctx, "5 FirstCashCollected unset: no auto collect (reason firstCollect), cash unchanged, pads keep their cash", (not had) and a5 == 0 and r5 == "firstCollect" and cash() == c0 and #collectsSince(n0) == 0 and padsSum() > 0, ("had=%s reason=%s"):format(tostring(had), tostring(r5)))
	Funnel.mark(p, "FirstCashCollected")
	AC._reset(p)

	-- 1 flag off
	L.hook(ctx, "Flag_AUTO_COLLECT", "off")
	task.wait(0.2)
	AC_CFG.EVERY_S = 1
	local c1, s1, t1 = cash(), AC.stats.sent, AC.stats.ticks
	adv(60)
	task.wait(3.2)
	local folder = RS:FindFirstChild(Config.Features.FOLDER)
	local refuse = Shop.buy(p, { key = "pass_auto_collect" })
	Config.Shop.IDS.pass_auto_collect = 4242
	local refuseReal = Shop.buy(p, { key = "pass_auto_collect" })
	Config.Shop.IDS.pass_auto_collect = savedId
	L.check(ctx, "1 flag off (3 s at EVERY_S 1 = 3 ticks): the loop is stopped, no tick, nothing collected or sent, pads keep filling", not AC.running() and AC.stats.ticks == t1 and cash() == c1 and AC.stats.sent == s1 and padsSum() > 0 and select(2, AC.tryCollect(p, "check")) == "off")
	L.check(ctx, "1 flag off: the clients' copy says off (no card) and Shop.Buy is refused 'unknown' even with a real id", folder ~= nil and folder:GetAttribute("AUTO_COLLECT") == false and refuse == "unknown" and refuseReal == "unknown", ("%s/%s"):format(tostring(refuse), tostring(refuseReal)))
	workspace:SetAttribute("HFB_Flag_AUTO_COLLECT", nil)
	task.wait(0.3)
	AC_CFG.EVERY_S = saved.EVERY_S
	L.check(ctx, "1 flag back on: the loop runs again", AC.running() and folder:GetAttribute("AUTO_COLLECT") == true)

	-- 2 owner, 3 placed bosses, clock +60 s, the real EVERY_S (10 s)
	AC._reset(p)
	adv(60)
	local before, rates = padsSum(), ratesSum()
	local c2, n2, sent2 = cash(), #AC.stats.collects, AC.stats.sent
	local got = L.waitFor(function() return #collectsSince(n2) > 0 end, saved.EVERY_S + 1.5, 0.05)
	task.wait(0.1)
	local cs = collectsSince(n2)
	local col = cs[1]
	local pl = placed()
	local padsZero = pl[1] and pl[1].padCash == 0 and pl[2] and pl[2].padCash == 0 and pl[3] and pl[3].padCash == 0
	L.check(ctx, "2 owner: one collect within EVERY_S (10 s) of the loop, spots {1,2,3}", got ~= nil and #cs == 1 and col.why == "tick" and #col.spots == 3 and col.spots[1] == 1 and col.spots[3] == 3, col and ("%d spots, why %s"):format(#col.spots, col.why))
	L.check(ctx, "2 cash rose by exactly the collected amount = what was on the pads (the onPad sum before + at most the fill while waiting)", col ~= nil and math.abs((cash() - c2) - col.amount) < 1e-6 and col.amount >= before - 1e-6 and col.amount <= before + rates * (saved.EVERY_S + 2), col and ("+%s, pads had %s, rate %s/s"):format(s(col.amount), s(before), s(rates)))
	L.check(ctx, "2 every pad 0 at the collect; one Base.AutoCollected sent", padsZero and AC.stats.sent == sent2 + 1)
	-- the same amounts a walk-over would pay: the stats rows carry the per-spot amounts
	local rows, sumRows = 0, 0
	for i = #Income.stats.collects, 1, -1 do
		local r = Income.stats.collects[i]
		if r.auto and r.userId == p.UserId and rows < 3 then rows += 1; sumRows += r.amount end
	end
	L.check(ctx, "2 Income.stats rows (auto) per spot add up to the amount; FirstCashCollected still set", rows == 3 and col and math.abs(sumRows - col.amount) < 1e-6 and Funnel.has(p, "FirstCashCollected"))

	-- 3 not owned
	own(false)
	AC_CFG.EVERY_S = 1
	AC._reset(p)
	local c3, n3 = cash(), #AC.stats.collects
	adv(60)
	task.wait(2.5)
	L.check(ctx, "3 not owned: pads keep filling, cash unchanged, no collect", cash() == c3 and #collectsSince(n3) == 0 and padsSum() > 0 and AC.stats.skips.notOwned ~= nil)

	-- 4 another player's pads; a crate boss; a boss carried off its spot
	own(true)
	AC_CFG.EVERY_S = 60 -- the check drives the collects by hand here
	local fake = Session.standIn(-4242)
	task.wait(0.5)
	local fnow = Zones.now()
	local okF = Session.mutate(fake, function(q)
		table.insert(q.bosses, { uid = "-4242-1", creatureId = "z1_t3", level = 5, spot = 1, padCash = 0, padStamp = fnow - 600 })
	end)
	local fb = Session.get(fake) and Session.get(fake).bosses[1]
	local fCash0, fPad0, fStamp0 = Session.get(fake) and Session.get(fake).cash, fb and fb.padCash, fb and fb.padStamp
	grant("z1_t1,to=crate")
	local crateN = #prof().crate
	local crate0 = prof().crate[crateN] and prof().crate[crateN].uid
	-- pick the boss on spot 3 up (stand by its spot), then park again
	local sp = plot and Base.spotPart(plot, 3)
	ctx.hrp.Anchored = false
	if sp then L.tp(ctx, sp.Position + Vector3.new(0, L.rootY(ctx), 0)) end
	task.wait(0.2)
	adv(30)
	local why = Base.tryPickUp(p, 3)
	task.wait(0.2)
	parkChar()
	local cr = Carry.get(p)
	local carriedUid = prof().carry and prof().carry.uid
	local carriedB
	for _, b in ipairs(prof().bosses) do if b.uid == carriedUid then carriedB = b end end
	local cPad0 = carriedB and carriedB.padCash
	adv(60)
	local c4 = cash()
	task.wait(0.2)
	AC._reset(p) -- own(true) above already ran the purchase collect; drop its gap so this hand-driven collect runs
	local a4, r4 = AC.tryCollect(p, "check")
	if r4 then L.note(ctx, "4 tryCollect reason " .. tostring(r4)) end
	local col4 = AC.stats.collects[#AC.stats.collects]
	local fb2 = Session.get(fake) and Session.get(fake).bosses[1]
	do
		local rowsTxt = {}
		for i = math.max(1, #Income.stats.collects - 3), #Income.stats.collects do
			local r = Income.stats.collects[i]
			table.insert(rowsTxt, ("%s:%s:%s"):format(tostring(r.spotIndex), s(r.amount), tostring(r.auto)))
		end
		L.note(ctx, ("4 debug: a4 %s, col4 why %s amount %s; income rows %s; carriedUid %s"):format(s(a4), tostring(col4 and col4.why), s(col4 and col4.amount), table.concat(rowsTxt, " "), tostring(carriedUid)))
	end
	-- read the carried boss again from the live profile (a mutate may replace the tables)
	local carry = prof().carry
	carriedB = nil
	for _, b in ipairs(prof().bosses) do if b.uid == carriedUid then carriedB = b end end
	L.note(ctx, ("4 setup: standIn mutate %s, pickUp %s, carry %s origin %s spot %s, carried in bosses %s (spot %s), crate %d"):format(tostring(okF), tostring(why), tostring(cr and cr.state), tostring(carry and carry.origin), tostring(carry and carry.spot), tostring(carriedB ~= nil), tostring(carriedB and carriedB.spot), crateN))
	L.check(ctx, "4 the stand-in player's pad, stamp and cash untouched by the owner's collect; the loop cannot take a non-Player", fb2 ~= nil and fb2.padCash == fPad0 and fb2.padStamp == fStamp0 and Session.get(fake).cash == fCash0 and select(2, AC.tryCollect(fake, "check")) == "gone")
	L.check(ctx, "4 the crate boss is not collected (still in the crate) and the collect lists only placed spots", crate0 ~= nil and prof().crate[crateN] and prof().crate[crateN].uid == crate0 and col4 and table.find(col4.spots, 3) == nil and a4 > 0 and math.abs(cash() - c4 - a4) < 1e-6, col4 and table.concat(col4.spots, ","))
	L.check(ctx, "4 the boss carried off spot 3 pays nothing (its pad cash untouched, not in the spots)", why == nil and carriedB == nil or (carriedB ~= nil and carriedB.padCash == cPad0), ("pickUp=%s pad %s -> %s"):format(tostring(why), s(cPad0), s(carriedB and carriedB.padCash)))
	clearCarry()
	Session.removeStandIn(fake)
	task.wait(0.3)

	-- 7 the pass turned on mid-session (PassOwned hook = a confirmed purchase, fresh = false): one collect at once
	own(false)
	AC._reset(p)
	AC_CFG.EVERY_S = saved.EVERY_S
	adv(60)
	local n7, c7 = #AC.stats.collects, cash()
	own(true)
	local got7 = L.waitFor(function() return #collectsSince(n7, "purchase") > 0 end, 1.5, 0.03)
	local cs7 = collectsSince(n7)
	L.check(ctx, "7 pass on mid-session: one collect at once (why purchase, within 1.5 s), cash +amount", got7 ~= nil and #cs7 == 1 and cs7[1].why == "purchase" and math.abs(cash() - c7 - cs7[1].amount) < 1e-6, cs7[1] and s(cs7[1].amount))

	-- 10 the purchase path: id 0 opens nothing; a real id prompts as a pass and its Finished confirms through Passes like Auto Punch
	own(false)
	local np = #ctx.prompts
	Config.Shop.IDS.pass_auto_collect = 0
	local r0 = Shop.buy(p, { key = "pass_auto_collect" })
	L.check(ctx, "10 stand-in id 0: Shop.Buy refused 'unknown', no prompt, Passes asks Roblox nothing", r0 == "unknown" and #ctx.prompts == np and Passes.id("pass_auto_collect") == 0)
	Config.Shop.IDS.pass_auto_collect = savedId
	L.check(ctx, "10 Config.ShopIds holds the created pass id 2105488880", savedId == 2105488880, savedId)
	Config.Shop.IDS.pass_auto_collect = 4242
	local r1 = Shop.buy(p, { key = "pass_auto_collect" })
	local pr = ctx.prompts[#ctx.prompts]
	L.check(ctx, "10 a real id: the pass prompt opens (kind pass, that id); Passes.keyFor maps the id back to the key", r1 == nil and pr and pr.kind == "pass" and pr.id == 4242 and Passes.keyFor(4242) == "pass_auto_collect", tostring(r1))
	Shop.promptClosed(p, 4242, false)
	Config.Shop.IDS.pass_auto_collect = savedId
end

if ctx.phase == "b" then
	-- 6 the offline summary: wait, then paid once through Offline.collect
	own(true)
	setup3(true)
	AC_CFG.EVERY_S = 1
	AC_CFG.OFFLINE_WAIT_S = 4
	adv(60)
	AC.tryCollect(p, "check") -- pads empty first
	local c6 = cash()
	local n6, o6 = #AC.stats.collects, #AC.stats.offlinePaid
	workspace:SetAttribute("HFB_LeaveAt", nil)
	L.hook(ctx, "LeaveAt", 3 * 3600)
	task.wait(0.3)
	local rep = TestHooks.reports.offline
	local total = rep and rep.summary and rep.summary.total
	L.check(ctx, "6 LeaveAt 3 h: a summary is pending (capped pads)", total ~= nil and total > 0 and Offline.pending(p) ~= nil, total)
	task.wait(2.5)
	L.check(ctx, "6 while the summary is younger than OFFLINE_WAIT_S: no auto collect, cash unchanged", #collectsSince(n6) == 0 and cash() == c6 and #AC.stats.offlinePaid == o6 and (AC.stats.skips.offlinePending or 0) > 0)
	local paidOk = L.waitFor(function() return #AC.stats.offlinePaid > o6 end, 4, 0.05)
	task.wait(1.6)
	local op = AC.stats.offlinePaid[o6 + 1]
	local later = 0
	for _, c in ipairs(collectsSince(n6)) do later += c.amount end
	local paid = op and op.paid
	L.check(ctx, "6 then paid ONCE through Offline.collect: the summary's total, nothing pending, a second collect pays nothing", paidOk ~= nil and paid ~= nil and math.abs(paid - total) <= 1 and Offline.pending(p) == nil and #AC.stats.offlinePaid == o6 + 1 and Offline.collect(p) == nil, ("paid %s of %s"):format(s(paid), s(total)))
	L.check(ctx, "6 total cash = summary + later fill, never more (auto collects after it only take the fill since)", paid ~= nil and math.abs((cash() - c6) - (paid + later)) < 1e-6 and later <= ratesSum() * 8 + 1, ("+%s = %s + %s"):format(s(cash() - c6), s(paid), s(later)))

	-- 8 the rate: EVERY_S 0.5 for 10 s
	AC._reset(p)
	AC_CFG.OFFLINE_WAIT_S = saved.OFFLINE_WAIT_S
	AC_CFG.EVERY_S = 0.5
	AC_CFG.ANALYTICS_EVERY_S = 4
	local n8, s8, f8 = #AC.stats.collects, AC.stats.sent, #AC.stats.flushes
	local t0 = os.clock()
	task.wait(10)
	AC_CFG.EVERY_S = saved.EVERY_S
	local cs8 = collectsSince(n8)
	local minGap = math.huge
	for i = 2, #cs8 do minGap = math.min(minGap, cs8[i].at - cs8[i - 1].at) end
	local fl = {}
	for i = f8 + 1, #AC.stats.flushes do if AC.stats.flushes[i].userId == p.UserId then table.insert(fl, AC.stats.flushes[i]) end end
	local flGap = math.huge
	for i = 2, #fl do flGap = math.min(flGap, fl[i].at - fl[i - 1].at) end
	L.check(ctx, "8 10 s at EVERY_S 0.5: at most one collect per tick (<= 21), each >= 0.9 x EVERY_S apart; events = collects (10 min at 10 s: <= 60)", #cs8 >= 10 and #cs8 <= 21 and minGap >= 0.45 - 0.02 and AC.stats.sent - s8 == #cs8, ("%d collects, min gap %s"):format(#cs8, s(minGap)))
	L.check(ctx, "8 analytics auto_collect at most one per ANALYTICS_EVERY_S (4 s here: 1..3 events in 10 s, >= 4 s apart; 60 s live)", #fl >= 1 and #fl <= 3 and flGap >= 4 - 0.05, ("%d events, min gap %s"):format(#fl, s(flGap)))
	L.check(ctx, "8 the config: EVERY_S 10, OFFLINE_WAIT_S 30, NEEDS_FIRST_COLLECT, FEEDBACK_MIN_S 10, SOUND_MIN_S 60, ANALYTICS_EVERY_S 60, the analytics sku", saved.EVERY_S == 10 and saved.OFFLINE_WAIT_S == 30 and saved.NEEDS_FIRST_COLLECT == true and saved.FEEDBACK_MIN_S == 10 and saved.SOUND_MIN_S == 60 and saved.ANALYTICS_EVERY_S == 60 and Config.Analytics.ECONOMY.auto_collect ~= nil)
	local _ = t0
end

for k, v in pairs(saved) do AC_CFG[k] = v end
Config.Shop.IDS.pass_auto_collect = savedId
ctx.hrp.Anchored = false
clearCarry()
L.hook(ctx, "Wipe", true)
task.wait(0.4)
L.finish(ctx)
