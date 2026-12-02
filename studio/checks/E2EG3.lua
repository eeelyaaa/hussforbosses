if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 G3 (scripter-g3, 2026-11-29): the normal loop after the tutorial with the fun layer on, end to end on the gate's stand-in
-- profile (it wipes the STAND-IN record, never the manager's), one call in a fresh session (GateRun / GateAuto):
--   require(game.ServerStorage.TmpChecks.E2EG3)({})
-- N1 two upgrades by the real client (Upgrades.Buy, the button's payload): each answered ok once -> N2 daily day 1 claimed ->
-- N3 into zones 1, 2 and 3 over their gates (an inward card each, none on the way out) -> N4 the Bag Brute with a counter, won ->
-- N5 carried home past the log, placed, income collected -> N6 a rolling roamer won = captured, a new roll 6 s later -> N7 a
-- Titan forced (the event) -> N8 pets: none, then all seven following, then none -> N9 rebirth on the stand-in (reset as the
-- table says) -> N10 leave + rejoin: saved. Through the whole session the Analytics module is in its published mode with a
-- recorder as the sender (nothing reaches AnalyticsService): every design-9 event the run triggers is counted, the once-only
-- ones exactly once.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
ARGS.fightAttack = true
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Session, Zones, Income, Roam = L.Config, L.Fight, L.Carry, L.Session, L.Zones, L.Income, L.Roam
local SSS = game:GetService("ServerScriptService")
local Boosts = require(SSS.Systems.Boosts)
local Events = require(SSS.Systems.Events)
local Rewards = require(SSS.Systems.Rewards)
local Rebirth = require(SSS.Systems.Rebirth)
local Pets = require(SSS.Systems.Pets)
local Analytics = require(SSS.Systems.Analytics)
local s = L.s
local ctx = L.begin("E2EG3", ARGS)
local p, hrp = ctx.p, ctx.hrp
L.rootY(ctx)
L.hook(ctx, "FightAttack", true)
local plot = workspace.Plots.Plot1
local function prof() return Session.get(p) end
local function C(label, ok, detail) return L.check(ctx, label, ok, detail) end
local BAG = "z1_anchor2"

-- the recorder (as checks/Analytics.lua): published mode, nothing sent
local sent = {}
local o1, o2, o3 = Analytics.sender, Analytics.testLive, Analytics.testSaveOff
local function rec(kind) return function(_player, ...) table.insert(sent, { kind = kind, args = { ... } }) end end
local function restoreAnalytics() Analytics.sender, Analytics.testLive, Analytics.testSaveOff = o1, o2, o3 end

local function stepTo(to, speed, maxS)
	local t0, last = os.clock(), os.clock()
	while os.clock() - t0 < maxS do
		local dt = os.clock() - last
		last = os.clock()
		local go = Vector3.new(to.X - hrp.Position.X, 0, to.Z - hrp.Position.Z)
		if go.Magnitude < 0.5 then return true end
		ctx.char:PivotTo(CFrame.new(Vector3.new(hrp.Position.X, to.Y, hrp.Position.Z) + go.Unit * math.min(go.Magnitude, speed * dt)))
		task.wait()
	end
	return false
end
local function fightLog(fid, kind, state)
	local out = {}
	for _, e in ipairs(Fight.stats.log) do if e.fightId == fid and e.kind == kind and (state == nil or e.state == state or e.why == state) then table.insert(out, e) end end
	return out
end
local function startOn(id, timeout)
	local flog0, started, t = #Fight.stats.log, nil, os.clock()
	while not started and os.clock() - t < (timeout or 8) do
		if Roam.get(id) then L.tp(ctx, L.nearBoss(ctx, id)) end
		started = L.waitFor(function() for i = flog0 + 1, #Fight.stats.log do if Fight.stats.log[i].kind == "started" then return true end end end, 0.7)
	end
	return Fight.get(p), flog0
end
local function result(f, flog0, timeout)
	return L.waitFor(function()
		for i = flog0 + 1, #Fight.stats.log do local e = Fight.stats.log[i]; if f and e.fightId == f.fightId and (e.kind == "win" or e.kind == "loss" or e.kind == "run") then return e end end
	end, timeout or 20)
end
local function setPower(v) ctx.expect = "hook"; L.hook(ctx, "SetPower", v); L.waitFor(function() return L.power(ctx) == v end, 2); ctx.expect = nil end
local function setCash(v) ctx.expect = "hook"; L.hook(ctx, "SetCash", v); L.waitFor(function() return prof().cash == v end, 2); ctx.expect = nil end

local ok, err = xpcall(function()
	-- N0 a fresh stand-in, tutorial done (the Wipe profile), the recorder in
	ctx.expect = "hook"
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return L.power(ctx) == 0 and workspace:GetAttribute("HFB_Wipe") == nil end, 3)
	L.waitFor(function() return prof().tutorialDone == true end, 2)
	L.passesOff(ctx)
	Boosts.refresh(p)
	ctx.expect = nil
	Analytics.sender = { onboarding = rec("onboarding"), funnel = rec("funnel"), economy = rec("economy"), custom = rec("custom") }
	Analytics.testLive, Analytics.testSaveOff = true, false
	Analytics.reset(p)
	C("N0 a fresh stand-in profile (tutorial done), live, the gate's store", Session.state(p) == "live" and prof().tutorialDone == true and tostring(Config.Data.STORE_BASE) == "GateStandIn", tostring(Config.Data.STORE_BASE))

	-- N1 two upgrades from the client (the screen's button payload through HFB_CheckProbe)
	setCash(5000)
	local c0 = prof().cash
	for _, tr in ipairs({ "walk", "carry" }) do
		workspace:SetAttribute("HFB_CheckProbe", nil)
		task.wait(0.05)
		L.hook(ctx, "CheckProbe", "buy:" .. tr .. ":1")
		L.waitFor(function() return (prof().upgrades[tr] or 1) == 2 end, 4)
		workspace:SetAttribute("HFB_CheckProbe", nil)
		task.wait(0.4)
	end
	C("N1 Run Speed and Carry Speed bought by the client: both level 2, cash spent once each", prof().upgrades.walk == 2 and prof().upgrades.carry == 2 and prof().cash == c0 - Config.Training.cost("walk", 1) - Config.Training.cost("carry", 1),
		("walk %s carry %s cash %s -> %s"):format(s(prof().upgrades.walk), s(prof().upgrades.carry), s(c0), s(prof().cash)))

	-- N2 daily day 1
	local q = Rewards.quote(p)
	local r = Rewards._test.claimDaily(p, { quoteKey = q and q.quoteKey or "x" })
	C("N2 daily: day 1 claimable and claimed (day 1's cash granted)", q ~= nil and q.index == 1 and r ~= nil and r.ok == true and prof().daily.lastDay == Rewards.today(), r and (tostring(r.ok) .. " " .. tostring(r.reason)))

	-- N3 zones 1..3 over their gates: in (a card each), out (none)
	local y = L.onPart(ctx, plot.BagPad).Y
	setPower(5000)
	for z = 1, 3 do
		local gz = Config.Zones.gateZ(z)
		local e0 = #Zones.stats.entered
		L.tp(ctx, Vector3.new(206, y, gz - 14))
		task.wait(0.3)
		stepTo(Vector3.new(206, y, gz + 24), 26, 4)
		local inn = L.waitFor(function() for i = e0 + 1, #Zones.stats.entered do local e = Zones.stats.entered[i]; if e.userId == p.UserId and e.zone == z then return e end end end, 2)
		local e1 = #Zones.stats.entered
		stepTo(Vector3.new(206, y, gz - 14), 26, 4)
		task.wait(0.6)
		local outCount = 0
		for i = e1 + 1, #Zones.stats.entered do if Zones.stats.entered[i].userId == p.UserId then outCount += 1 end end
		C(("N3 zone %d: the card on the way in (first %s), nothing on the way out"):format(z, tostring(inn and inn.first)), inn ~= nil and inn.first == true and outCount == 0, ("out %d"):format(outCount))
	end

	-- N4 the Bag Brute with a counter (the honest 'react' player)
	setPower(30)
	L.hook(ctx, "AutoRelease", "react")
	local f, flog0 = startOn(BAG)
	local won = f and result(f, flog0, 25)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	C("N4 the Bag Brute: wound up, countered by the client's release, won", won ~= nil and won.kind == "win" and #fightLog(f.fightId, "attack", "countered") >= 1, won and won.kind or "no result")

	-- N5 carried home past the log, placed, income collected by walking over the cash pad
	local placed, collected = nil, nil
	if L.waitFor(function() return L.carryState(ctx) == "carrying" end, 3) then
		local track = L.Hazards.track(1)
		L.hook(ctx, "LogForce", "clear")
		local speed = Carry.speed(p) * 0.92
		local yy = hrp.Position.Y
		if track then
			stepTo(Vector3.new(track.home.Position.X, yy, track.home.Position.Z) - track.along * 20, speed, 25)
			stepTo(Vector3.new(track.home.Position.X, yy, track.home.Position.Z) + track.along * 20, speed, 8)
		end
		stepTo(plot.Spot_1.Position + Vector3.new(0, plot.Spot_1.Size.Y / 2 + L.rootY(ctx), 0), speed, 30)
		workspace:SetAttribute("HFB_LogForce", nil)
		L.tp(ctx, L.onPart(ctx, plot.Spot_1))
		task.wait(0.3)
		L.hook(ctx, "AutoInteract", true)
		placed = L.waitFor(function() return prof().spots[1] ~= nil end, 4)
		workspace:SetAttribute("HFB_AutoInteract", nil)
	end
	C("N5 carried home past the zone 1 log and placed on spot 1", placed ~= nil and prof().spots[1] and prof().spots[1].creatureId == "z1_t0")
	if placed then
		L.hook(ctx, "ClockOffset", 60)
		task.wait(0.3)
		local cashBefore = prof().cash
		local pad
		for _, d in ipairs(plot:GetDescendants()) do if d:IsA("BasePart") and d:GetAttribute("SpotIndex") == 1 and d.Name:find("Cash") then pad = d end end
		if pad then L.tp(ctx, L.onPart(ctx, pad)) end
		collected = L.waitFor(function() return prof().cash > cashBefore end, 4)
		workspace:SetAttribute("HFB_ClockOffset", nil)
		C("N5 income: 60 s on the pad collected by walking over it", collected == true, ("cash %s -> %s"):format(s(cashBefore), s(prof().cash)))
		L.tp(ctx, L.onPart(ctx, plot.BagPad))
	end

	-- N6 a rolling roamer won = captured, a new roll RESPAWN_S (3, REL-BOSS-3) later
	setPower(1e6)
	local rid
	for _, id in ipairs({ "z1_roam1", "z1_roam2" }) do if Roam.get(id) and not Roam.get(id).captured then rid = id break end end
	local roll0 = rid and Roam.get(rid).rollId
	L.hook(ctx, "AutoRelease", "react")
	local fr, fr0 = nil, nil
	if rid then fr, fr0 = startOn(rid) end
	local wr = fr and result(fr, fr0, 20)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	if Carry.get(p) then Carry.lose(p, "check") end
	local leftAt = rid and L.waitFor(function() return Roam.get(rid) == nil and os.clock() end, 6)
	local backR = leftAt and L.waitFor(function() local x = Roam.get(rid); return x and x.rollId ~= roll0 and os.clock() end, 10)
	-- GATE-REBASE (2026-12-02): REL-BOSS-3 (12-01) cut the respawn from 6 s to Config.Zones.M5.RESPAWN_S (3); the row reads the config
	local rs = Config.Zones.M5.RESPAWN_S
	C(("N6 a rolling roamer won, captured, a new roll %.1f s later (RESPAWN_S %s)"):format((leftAt and backR) and backR - leftAt or -1, tostring(rs)), wr ~= nil and wr.kind == "win" and backR ~= nil and (backR - leftAt) >= rs - 0.4 and (backR - leftAt) <= rs + 1, rid)

	-- N7 a Titan (the event the arrow points at)
	ctx.expect = "hook"
	L.hook(ctx, "EventTimes", "titanSoon=1,titanLife=60,titanLeaving=5")
	L.hook(ctx, "EventStart", "titan,zone=2,now=1")
	local t = L.waitFor(function() return Events.titan() end, 5)
	ctx.expect = nil
	C("N7 a Titan up in zone 2 (EventJoined counted when it is fought; the arrow is the client's, on the look list)", t ~= nil and t.zone == 2, t and t.creatureId)
	pcall(function() Events.stopAll() end)
	workspace:SetAttribute("HFB_EventTimes", nil)
	workspace:SetAttribute("HFB_EventStart", nil)

	-- N8 pets: none -> all seven following -> none
	local all = { "pet_power", "pet_cash", "pet_zoom", "pet_brawler", "pet_guard", "pet_focus", "pet_vault" }
	local on = {}
	for _, id in ipairs(all) do on[Config.Pets.PASS[id]] = "on" end
	L.passesOff(ctx, on)
	Boosts.refresh(p)
	task.wait(0.3)
	local r1 = Pets.show(p, { shown = {} })
	task.wait(0.2)
	local none1 = #Pets.shown(p)
	-- "all": every slot the follow limit allows (FOLLOW_MAX), from the seven owned; more than the limit is refused 'tooMany'
	local rTooMany = Pets.show(p, { shown = all })
	local pick = {}
	for i = 1, Config.Pets.FOLLOW_MAX do pick[i] = all[i] end
	local r2 = Pets.show(p, { shown = pick })
	task.wait(0.2)
	local nAll = #Pets.shown(p)
	local r3 = Pets.show(p, { shown = {} })
	task.wait(0.2)
	C(("N8 pets: none (%d), all seven asked = refused '%s', the full follow limit (%d of %d), none again (%d)"):format(none1, tostring(rTooMany), nAll, Config.Pets.FOLLOW_MAX, #Pets.shown(p)),
		none1 == 0 and rTooMany == "tooMany" and nAll == Config.Pets.FOLLOW_MAX and #Pets.shown(p) == 0, ("%s %s %s"):format(tostring(r1), tostring(r2), tostring(r3)))
	L.passesOff(ctx)
	Boosts.refresh(p)

	-- N9 rebirth on the stand-in
	local need = Rebirth.required(0) or 1e7
	-- GATE-REBASE (2026-12-02): PACE-2 made the first rebirth 1M, which is exactly the Power N6 set (1e6). setPower waits for "Power == v", so
	-- it returned at once, the rebirth reset Power to 0, and the still-pending SetPower hook then put 1e6 back (N9 read 1000000, not reset).
	-- Start from a value that is not the current Power: need + 1 (the rebirth needs >= need).
	setPower(need + 1)
	local rr = Rebirth.request(p, { confirmed = true })
	task.wait(0.5)
	C(("N9 rebirth (stand-in only): ok, rebirths 1, Power reset (%s), the placed boss kept by the rules"):format(s(L.power(ctx))), type(rr) == "table" and rr.ok == true and (prof().rebirths or 0) == 1 and L.power(ctx) < need,
		type(rr) == "table" and (tostring(rr.ok) .. " " .. tostring(rr.reason)) or tostring(rr))

	-- N10 leave + rejoin
	local want = { rebirths = prof().rebirths, power = L.power(ctx), cash = prof().cash, walk = prof().upgrades.walk, carry = prof().upgrades.carry, day = prof().daily.lastDay }
	L.TestHooks.reports.leave = nil
	L.hook(ctx, "Leave", true)
	local lv = L.waitFor(function() local x = L.TestHooks.reports.leave; return x and x.userId == p.UserId and x end, 15)
	L.hook(ctx, "Rejoin", true)
	L.waitFor(function() return Session.state(p) == "live" and Session.get(p) ~= nil end, 20)
	task.wait(0.6)
	local g = prof()
	C("N10 leave + rejoin: rebirths, Power, cash, the two upgrades and the daily day came back; still the stand-in store",
		lv ~= nil and lv.status == "saved" and g and g.rebirths == want.rebirths and g.power == want.power and g.cash == want.cash and g.upgrades.walk == want.walk and g.upgrades.carry == want.carry and g.daily.lastDay == want.day and tostring(Config.Data.STORE_BASE) == "GateStandIn",
		g and ("rb %s/%s pw %s/%s cash %s/%s"):format(s(g.rebirths), s(want.rebirths), s(g.power), s(want.power), s(g.cash), s(want.cash)) or "no profile")

	-- the analytics of the whole session (published mode, the recorder)
	task.wait(1.2) -- the pad flush tick
	local byKey, lines = {}, {}
	for _, e in ipairs(sent) do
		local k
		if e.kind == "funnel" then k = ("F:%s.%s"):format(tostring(e.args[1]), tostring(e.args[4]))
		elseif e.kind == "economy" then k = "E:" .. tostring(e.args[6])
		elseif e.kind == "custom" then k = "C:" .. tostring(e.args[1])
		else k = "O:" .. tostring(e.args[2]) end
		byKey[k] = (byKey[k] or 0) + 1
	end
	for k, n in pairs(byKey) do table.insert(lines, k .. "=" .. n) end
	table.sort(lines)
	print("E2EG3 analytics " .. table.concat(lines, " "))
	local function n(k) return byKey[k] or 0 end
	-- (a funnel step counts once per funnel session: the two buys share one Upgrade session, no screen was opened in between)
	-- REL-AN-1 (2026-11-30): Upgrade.Bought is logged only after the Upgrades screen's Opened on this visit (an orphan step 2 would
	-- complete step 1 on the dashboard), so Bought = 1 exactly when Opened was logged, else 0
	C("N11 analytics: Upgrade.Bought once if the screen's Opened was logged (else none), upg_walk + upg_carry SKUs once each", n("F:Upgrade.Bought") == math.min(1, n("F:Upgrade.Opened")) and n("E:upg_walk") == 1 and n("E:upg_carry") == 1, ("%d %d %d"):format(n("F:Upgrade.Bought"), n("E:upg_walk"), n("E:upg_carry")))
	C("N11 analytics: the daily claim once (Rewards.DailyClaimed, daily_d1, custom DailyClaimed)", n("F:Rewards.DailyClaimed") == 1 and n("E:daily_d1") == 1 and n("C:DailyClaimed") == 1, ("%d %d %d"):format(n("F:Rewards.DailyClaimed"), n("E:daily_d1"), n("C:DailyClaimed")))
	-- REL-AN-1: Trip steps only inside a trip that started with LeftBase (the run teleports; the 0.5 s tick may not see the plot left)
	local tripN = n("F:Trip.EnteredZone") + n("F:Trip.FightStarted") + n("F:Trip.FightWon") + n("F:Trip.PastHazard") + n("F:Trip.BossPlaced")
	local tripOk = if n("F:Trip.LeftBase") == 0 then tripN == 0 else (n("F:Trip.EnteredZone") >= 1 and n("F:Trip.FightStarted") >= 1 and n("F:Trip.FightWon") >= 1 and n("F:Trip.BossPlaced") <= 1)
	C("N11 analytics: the trip steps only inside trips that left the base (none without a LeftBase), FightEnd per fight", tripOk and n("C:FightEnd") >= 2,
		("left %d entered %d started %d won %d past %d placed %d end %d"):format(n("F:Trip.LeftBase"), n("F:Trip.EnteredZone"), n("F:Trip.FightStarted"), n("F:Trip.FightWon"), n("F:Trip.PastHazard"), n("F:Trip.BossPlaced"), n("C:FightEnd")))
	C("N11 analytics: the capture and the pad collect (BossCaptured, pad_collect)", n("C:BossCaptured") >= 1 and n("E:pad_collect") >= 1, ("%d %d"):format(n("C:BossCaptured"), n("E:pad_collect")))
	C("N11 analytics: the rebirth once (Rebirth.Rebirthed, rebirth_reset) and SessionEnd once at the leave", n("F:Rebirth.Rebirthed") == 1 and n("E:rebirth_reset") <= 1 and n("C:SessionEnd") == 1, ("%d %d %d"):format(n("F:Rebirth.Rebirthed"), n("E:rebirth_reset"), n("C:SessionEnd")))
	local dup = 0
	for k, c in pairs(byKey) do if k:sub(1, 2) == "O:" and c > 1 then dup += 1 end end
	C("N11 analytics: no onboarding step twice; no errors in the module", dup == 0 and Analytics.counts.errors == 0, ("dup %d errors %s"):format(dup, s(Analytics.counts.errors)))
end, debug.traceback)
restoreAnalytics()
if not ok then C("the check ran to the end", false, tostring(err):sub(1, 400)) end
if Carry.get(p) then Carry.lose(p, "check") end
for _, k in ipairs({ "EventStart", "EventTimes", "AutoRelease", "AutoInteract", "PassOwned", "LogForce", "ClockOffset", "CheckProbe" }) do workspace:SetAttribute("HFB_" .. k, nil) end
L.finish(ctx)
