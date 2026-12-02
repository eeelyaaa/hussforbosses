if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-T-1 (scripter-t1, 2026-11-29): the tutorial's server flow (m5-design.md 8; Systems/Tutorial). PLAY MODE on the
-- gate's stand-in profile (GateRun: StandIn first; it wipes the STAND-IN record, never the manager's). Installed into
-- ServerStorage.TmpChecks next to CheckLib. One phase per call (each under the MCP's 60 s):
--   require(game.ServerStorage.TmpChecks.Tutorial)({ phase = "a" })   pure rules: decideJoin, the v3 migration seed,
--        validators, the Bag Brute is per player (another player's win / capture never hides it), Analytics drops
--   { phase = "b" }  a fresh stand-in profile (Wipe -> TutorialStep 1): T1 walk to the bag, T2 first huss, T3 hold (one
--        huss releases counted, a two completes it), T4 Power 10; Auto Punch refused, badges / offer / daily held back
--   { phase = "c" }  (after b) T5: walk over gate 1 (EnteredZone1), the Bag Brute fight: T6 with a 2.0 s wind-up, the
--        honest player's counter (FirstCounter), T7 the win
--   { phase = "d" }  (after c) T8 carry home past the log, T9 place (the pad starts with $200 since PACE-3, once), T10 collect, T11 the
--        boss upgrade, T12/T13 Advance (early / stale / bad refused), T14 CLAIM: $100 + 2x Power 10 min once;
--        the onboarding funnel 1..15 each once and in order (Analytics.log, the test seam); the script's time
--   { phase = "e" }  HFB_TutorialReset: a fresh IN-MEMORY profile (temp, the stored record byte-identical before and
--        after), skip (before T5 'early', bad payload, then done with no reward, TutorialSkipped), back to the stand-in
--   { phase = "f" }  rejoin mid-tutorial: T6 -> resumes at T5; T9 with nothing carried -> T8 -> back to T5; a pre-M5 save
--        (step 0, FirstBossPlaced) rejoins done and is never shown it; the Wipe hook's profile has no tutorial
--   { phase = "g" }  wandering / out of order: fight, win, carry and place at T1, then the bag steps: T4..T9 complete at
--        once and the script stops at T10 (collect)
--   { phase = "h" }  a lost fight at T6 (holding through every strike): back to T4 with the goal at the Frog's Power 25
--        and the 'winLost' line; Power 30 -> T5 keeps it
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
ARGS.fightAttack = true
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Punch, Fight, Carry, Session, Zones, Base, Income, Net, Roam = L.Config, L.Punch, L.Fight, L.Carry, L.Session, L.Zones, L.Base, L.Income, L.Net, L.Roam
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local Tutorial = require(SSS.Systems.Tutorial)
local Funnel = require(SSS.Systems.Funnel)
local Analytics = require(SSS.Systems.Analytics)
local AutoPunch = require(SSS.Systems.AutoPunch)
local Upgrades = require(SSS.Systems.Upgrades)
local Boosts = require(SSS.Systems.Boosts)
local Migrations = require(SSS.Data.Migrations)
local s = L.s
local phase = ARGS.phase or "a"
local ctx = L.begin("Tutorial", ARGS)
local p, hrp = ctx.p, ctx.hrp
L.rootY(ctx)
L.hook(ctx, "FightAttack", true)
local plot = workspace.Plots.Plot1
local TC = Config.Tutorial
local STEP = {}
for i, row in ipairs(TC.STEPS) do STEP[row.id] = i end
local BAG, FROG = "z1_anchor2", "z1_anchor"
local function C(label, ok, detail) return L.check(ctx, label, ok, detail) end
local function prof() return Session.get(p) end
local function step() return Tutorial.step(p) end
local function waitStep(n, secs) return L.waitFor(function() return step() == n end, secs or 3) end
local function setPower(v) ctx.expect = "hook"; L.hook(ctx, "SetPower", v); L.waitFor(function() return L.power(ctx) == v end, 2); ctx.expect = nil end

-- every Tutorial.State / Tutorial.Result the server sends this player
local sent = {}
local origFire = Net.fire
Net.fire = function(family, name, player, payload)
	if player == p and family == "Tutorial" then table.insert(sent, { name = name, payload = payload, at = os.clock() }) end
	return origFire(family, name, player, payload)
end
local function lastState() for i = #sent, 1, -1 do if sent[i].name == "State" then return sent[i].payload end end end
local function lastResult() for i = #sent, 1, -1 do if sent[i].name == "Result" then return sent[i].payload end end end

local function stepTo(to, speed, maxS, stopFn)
	local t0, last = os.clock(), os.clock()
	while os.clock() - t0 < maxS do
		if stopFn and stopFn() then return true end
		local dt = os.clock() - last
		last = os.clock()
		local go = Vector3.new(to.X - hrp.Position.X, 0, to.Z - hrp.Position.Z)
		if go.Magnitude < 0.5 then return true end
		local len = math.min(go.Magnitude, speed * dt)
		ctx.char:PivotTo(CFrame.new(Vector3.new(hrp.Position.X, to.Y, hrp.Position.Z) + go.Unit * len))
		task.wait()
	end
	return false
end
-- one bag release by the real client (TestClient AutoRelease: tap = one, near = two, perfect = three)
local function release(mode)
	local log0 = #Punch.stats.log
	L.hook(ctx, "AutoRelease", mode)
	local b = L.waitFor(function() for _, x in ipairs(L.burstsSince(ctx, log0, "bag")) do return x end end, 6)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	task.wait(1.2)
	return b
end
local function fightLog(fid, kind, state)
	local out = {}
	for _, e in ipairs(Fight.stats.log) do
		if e.fightId == fid and e.kind == kind and (state == nil or e.state == state or e.why == state) then table.insert(out, e) end
	end
	return out
end
local function startOn(id, timeout)
	local flog0 = #Fight.stats.log
	local started
	local t = os.clock()
	while not started and os.clock() - t < (timeout or 8) do
		if Roam.get(id) then L.tp(ctx, L.nearBoss(ctx, id)) end
		started = L.waitFor(function()
			for i = flog0 + 1, #Fight.stats.log do local e = Fight.stats.log[i]; if e.kind == "started" then return e end end
		end, 0.7)
	end
	return Fight.get(p), flog0
end
local function fightResult(f, flog0, timeout)
	return L.waitFor(function()
		for i = flog0 + 1, #Fight.stats.log do local e = Fight.stats.log[i]; if f and e.fightId == f.fightId and (e.kind == "win" or e.kind == "loss" or e.kind == "run") then return e end end
	end, timeout or 20)
end
-- the onboarding steps Analytics was asked to log for this player since clock t0 (the stub's log: the test seam)
local function onboardingSince(t0)
	local out = {}
	for _, e in ipairs(Analytics.log) do
		if e.kind == "onboarding" and e.userId == p.UserId and e.t >= t0 then table.insert(out, tonumber(tostring(e.extra):match("step=(%d+)"))) end
	end
	return out
end
local function customSince(t0, name)
	local n = 0
	for _, e in ipairs(Analytics.log) do if e.kind == "custom" and e.name == name and e.userId == p.UserId and e.t >= t0 then n += 1 end end
	return n
end
-- a fresh stand-in profile with the tutorial at step `n` (the Wipe hook's profile is marked done: then TutorialStep)
local function freshAt(n)
	if Carry.get(p) then Carry.lose(p, "check") end
	local f = Fight.get(p)
	if f then Fight.finish(p, f, "run") end
	ctx.expect = "hook"
	pcall(Analytics.reset, p) -- M5 G3: a wiped profile is a new player for Systems/Analytics (AN-1 de-dupes per player per server)
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return L.power(ctx) == 0 and workspace:GetAttribute("HFB_Wipe") == nil end, 3)
	L.waitFor(function() return prof().tutorialDone == true end, 2)
	L.passesOff(ctx)
	Boosts.refresh(p)
	L.hook(ctx, "TutorialStep", n)
	local ok = waitStep(n, 3)
	ctx.expect = nil
	return ok
end
local function walkOntoBag()
	local sp = plot.SpawnPoint
	L.tp(ctx, Vector3.new(sp.Position.X, L.onPart(ctx, plot.BagPad).Y, sp.Position.Z))
	return stepTo(L.onPart(ctx, plot.BagPad), 24, 6)
end
local function intoZone1()
	local gz = Config.Zones.gateZ(1)
	local y = L.onPart(ctx, plot.BagPad).Y
	L.tp(ctx, Vector3.new(206, y, gz - 14))
	task.wait(0.3)
	stepTo(Vector3.new(206, y, gz + 24), 24, 4)
	task.wait(0.4)
end
local function cleanup()
	if Carry.get(p) then Carry.lose(p, "check") end
	local f = Fight.get(p)
	if f then Fight.finish(p, f, "run") end
	workspace:SetAttribute("HFB_AutoRelease", nil)
	workspace:SetAttribute("HFB_AutoInteract", nil)
end

local function phaseA()
	-- decideJoin (pure)
	local d1, s1 = Tutorial.decideJoin({ tutorialStep = 0, tutorialDone = false, flags = {} }, true)
	local d2 = Tutorial.decideJoin({ tutorialStep = 0, tutorialDone = false, flags = { Joined = true } }, false)
	local d3 = Tutorial.decideJoin({ tutorialStep = 0, tutorialDone = false, flags = { FirstBossPlaced = true } }, true)
	local d4 = Tutorial.decideJoin({ tutorialStep = 6, tutorialDone = true, flags = {} }, false)
	local _, r6 = Tutorial.decideJoin({ tutorialStep = 6, tutorialDone = false, flags = {} }, false)
	local _, r7 = Tutorial.decideJoin({ tutorialStep = 7, tutorialDone = false, flags = {} }, false)
	local _, r9 = Tutorial.decideJoin({ tutorialStep = 9, tutorialDone = false, flags = {} }, false)
	local _, r3 = Tutorial.decideJoin({ tutorialStep = 3, tutorialDone = false, flags = {} }, false)
	C("a1 a brand-new profile starts at T1", d1 == "start" and s1 == 1, d1)
	C("a2 step 0 on a profile that is not new (a save from before M5) is marked done, never shown", d2 == "done", d2)
	C("a3 a profile with FirstBossPlaced is never shown it, even fresh", d3 == "done", d3)
	C("a4 a done profile: nothing", d4 == "none", d4)
	C("a5 rejoin: T6 and T7 resume at T5, T9 at T8, T3 stays T3", r6 == 5 and r7 == 5 and r9 == 8 and r3 == 3, ("%s %s %s %s"):format(r6, r7, r9, r3))
	-- the v3 -> v4 seed (Migrations, M5-C-1): everyone from before M5 who placed a boss
	local rec = Migrations.steps[3]({ version = 3, flags = { FirstBossPlaced = true, Joined = true }, zonesBeaten = { 1 } })
	local rec2 = Migrations.steps[3]({ version = 3, flags = { Joined = true } })
	C("a6 v3 save with FirstBossPlaced migrates done (step 14, welcome cash given)", rec.tutorialDone == true and rec.tutorialStep == 14 and rec.welcomePadCash == true)
	C("a7 v3 save without it migrates to step 0 (the join then marks it done: not new)", rec2.tutorialDone == false and rec2.tutorialStep == 0 and Tutorial.decideJoin(rec2, false) == "done")
	-- validators
	local V = Tutorial.VALIDATE
	-- TUT-FIX: step 0 is the client's state request (accepted by the shape check; Tutorial.advance answers it with a State)
	C("a8 Advance: int 0..14 only (0 = state request)", V.Advance({ step = 12 }) and V.Advance({ step = 0 }) and not V.Advance({ step = -1 }) and not V.Advance({ step = 15 }) and not V.Advance({ step = 1.5 }) and not V.Advance({ step = "12" }))
	C("a9 Skip: confirmed exactly true", V.Skip({ confirmed = true }) and not V.Skip({ confirmed = 1 }) and not V.Skip({}))
	-- REL-BOSS-1 (the manager, 2026-12-01): every boss is shared now. a10-a12 were "another player's win and capture do not hide the
	-- Bag Brute from this one; the T5 target is still the Bag Brute". Now another player's capture takes it for everyone, and this
	-- player's T5 target moves at once to a free Bag Brute (a spare spawned for them). BossLock/t covers the rest.
	local other = { UserId = -77, Name = "Other77", Parent = nil }
	local okM = pcall(Roam.markBeaten, other, BAG)
	pcall(Roam.captureForCheck, BAG, -77)
	local info = Roam.get(BAG)
	C("a10 (REL-BOSS-1) another player's win on the Bag Brute captures it for everyone (gone for this player too)",
		okM and info == nil and Roam.isBeaten(other, BAG) == true, info and ("captured %s"):format(tostring(info.captured)) or "gone")
	freshAt(STEP.goToBoss)
	local st = L.waitFor(function() local x = Tutorial.state(p); return x.target and x.target.roamerId and x end, 2)
	local tid = st and st.target.roamerId
	local tinfo = tid and Roam.get(tid)
	C("a11 (REL-BOSS-1) ... the T5 target is another free Bag Brute (a spare or the respawned one), never the captured roll", tinfo ~= nil and tinfo.creatureId == TC.TARGET_CREATURE and not tinfo.captured, tid)
	C("a12 and Fight.canStartRoamer does not refuse the target 'beaten' or 'taken'", tid ~= nil and Fight.canStartRoamer(p, tid) ~= "beaten" and Fight.canStartRoamer(p, tid) ~= "taken", tid and Fight.canStartRoamer(p, tid))
	-- windupOverride only in T6 (and T5 with a fight running)
	C("a13 windupOverride nil at T5 with no fight", Tutorial.windupOverride(p) == nil)
	L.hook(ctx, "TutorialStep", STEP.counter)
	waitStep(STEP.counter)
	C("a14 windupOverride = TUTORIAL_WINDUP_S (2.0) at T6", Tutorial.windupOverride(p) == Config.Fight.ATTACK.TUTORIAL_WINDUP_S)
	-- Analytics validates names (the stub; AN-1 keeps the API)
	pcall(Analytics.reset, p) -- M5 G3: AN-1 logs each onboarding step once per player per server (the session may have logged FirstHuss)
	local n0 = #Analytics.log
	Analytics.onboarding(p, 3)
	C("a15 Analytics.onboarding(step 3) logged as FirstHuss", (#Analytics.log == n0 + 1 or n0 >= 200) and Analytics.log[#Analytics.log].name == "FirstHuss") -- (the log is capped at 200: AN-1)
	freshAt(0)
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return prof().tutorialDone == true end, 2)
	C("a16 cleanup: the wiped stand-in has no tutorial (done, inactive)", Tutorial.isActive(p) == false and prof().tutorialDone == true)
end

local function phaseB()
	local w0 = os.clock()
	_G.HFB_TUT_W0 = w0
	local ok = freshAt(1)
	_G.HFB_TUT_T0 = os.clock()
	local fl = prof().flags
	local nf = 0
	for _ in pairs(fl) do nf += 1 end
	C("b1 fresh stand-in profile: Power 0, tutorial at T1 (not done), flags only Joined + the funnel's enrol flag", ok and L.power(ctx) == 0 and prof().tutorialDone == false and fl.Joined == true and fl[Funnel.ENROLL_FLAG] == true and nf == 2, ("%d flags, saving %s%s"):format(nf, tostring(Session.isSaving(p)), Session.isSaving(p) and "" or " (temp profile: run through GateRun with the StandIn swap)"))
	local ob = onboardingSince(w0)
	C("b2 onboarding step 1 (Joined) logged once", #ob == 1 and ob[1] == 1, table.concat(ob, ","))
	local stt = lastState()
	C("b3 Tutorial.State sent: step 1, not done, not skippable", stt and stt.step == 1 and stt.done == false and stt.skippable == false, stt and stt.step)
	C("b4 while it runs: Auto Punch refused 'tutorial', badges / Starter offer / daily pop-up held back",
		AutoPunch.refuse(p, "bag", workspace:GetServerTimeNow()) == "tutorial" and AutoPunch.release(p) == nil
		and Tutorial.holdsBack(p, "badges") and Tutorial.holdsBack(p, "starterOffer") and Tutorial.holdsBack(p, "dailyPopup") and Tutorial.holdsBack(p, "autoPunch"))
	C("b5 T1 done when the player walks onto the own bag pad", walkOntoBag() and waitStep(2, 2) ~= nil, step())
	local b1 = release("tap")
	C("b6 T2 done on the first accepted bag release (a one)", b1 ~= nil and waitStep(3, 2) ~= nil, step())
	release("tap"); release("tap")
	local st3 = lastState()
	C("b7 T3 stays on one-huss releases and counts them for the ghost fill (Tutorial.State ones)", step() == 3 and st3 and (st3.ones or 0) >= 2, st3 and st3.ones)
	local b2 = release("near")
	C("b8 T3 done on a two release; T4 shows the goal 10", b2 ~= nil and waitStep(4, 2) ~= nil and (lastState() or {}).goal == 10, ("step %d goal %s power %s"):format(step(), tostring((lastState() or {}).goal), s(L.power(ctx))))
	local b3 = release("perfect")
	-- M5 G3 (M5-G3-c): with the goal met T4 stays until it has shown 1.5 s and the player walked 8 studs toward gate 1
	local held = step() == 4 and L.power(ctx) >= 10
	local g1 = Config.Zones.LANE.origin + Vector3.new(Config.Zones.LANE.axis.X, 0, Config.Zones.LANE.axis.Z).Unit * Config.Zones.gateZ(1)
	local dir = Vector3.new(g1.X - hrp.Position.X, 0, g1.Z - hrp.Position.Z).Unit
	local tWalk = os.clock()
	stepTo(hrp.Position + dir * 12, 16, 2)
	local done5 = waitStep(5, 3) ~= nil
	local t4in, t4out
	for _, e in ipairs(Tutorial.stats.log) do
		if e.userId == p.UserId and e.step == 4 then t4in = e.at end
		if e.userId == p.UserId and e.step == 5 and t4in then t4out = e.at end
	end
	local t4 = (t4in and t4out) and (t4out - t4in) or -1
	C("b9 T4 passes at once with the goal already met (TUT-FIX-2: no dwell, no walk needed), then T5 (FirstGoodRelease and ReachedFirstBossPower marked)",
		b3 ~= nil and done5 and t4 >= Config.Tutorial.POWER_GOAL_MIN_S and Funnel.has(p, "FirstGoodRelease") and Funnel.has(p, "ReachedFirstBossPower"),
		("power %s held %s T4 %.2f s, done %.2f s after the walk began"):format(s(L.power(ctx)), tostring(held), t4, os.clock() - tWalk))
	print(("TUT time T4 shown %.2f s"):format(t4))
	local st5 = lastState()
	C("b10 T5 State: skippable from here, target the Bag Brute", st5 and st5.skippable == true and st5.target and st5.target.roamerId == BAG, st5 and st5.target and st5.target.roamerId)
	print(("TUT time T1..T5 %.1f s"):format(os.clock() - _G.HFB_TUT_T0))
end

local function phaseC()
	C("c0 the run continues from phase b (T5)", step() == STEP.goToBoss, step())
	intoZone1()
	C("c1 walked over gate 1: EnteredZone1 marked, still T5", Funnel.has(p, "EnteredZone1") and step() == STEP.goToBoss)
	L.hook(ctx, "AutoRelease", "react")
	local f, flog0 = startOn(BAG)
	C("c2 a fight on the Bag Brute starts T6 (counter step), target the fight's roamer", f ~= nil and f.creatureId == "z1_t0" and waitStep(STEP.counter, 2) ~= nil and ((lastState() or {}).target or {}).roamerId == BAG, f and f.creatureId)
	local wu = f and L.waitFor(function() return fightLog(f.fightId, "attack", "windup")[1] end, 4)
	C("c3 the first wind-up is the tutorial's 2.0 s", wu ~= nil and math.abs((wu.strikeAt - wu.windupAt) - Config.Fight.ATTACK.TUTORIAL_WINDUP_S) < 1e-6, wu and s(wu.strikeAt - wu.windupAt))
	local co = f and L.waitFor(function() return fightLog(f.fightId, "attack", "countered")[1] end, 8)
	C("c4 the release countered it: FirstCounter marked, T6 -> T7", co ~= nil and L.waitFor(function() return step() >= STEP.win end, 2) ~= nil and Funnel.has(p, "FirstCounter"), step())
	local won = f and fightResult(f, flog0, 25)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	C("c5 the fight is won: T7 -> T8 (carry home), carrying z1_t0", won ~= nil and won.kind == "win" and waitStep(STEP.carryHome, 3) ~= nil and L.waitFor(function() return L.carryState(ctx) == "carrying" end, 3) ~= nil, won and won.kind)
	local st8 = lastState()
	C("c6 T8 State target = the first empty spot (1)", st8 and st8.target and st8.target.spotIndex == 1, st8 and st8.target and st8.target.spotIndex)
	print(("TUT time T1..T8 %.1f s"):format(os.clock() - (_G.HFB_TUT_T0 or os.clock())))
end

local function phaseD()
	C("d0 the run continues from phase c (T8, carrying)", step() == STEP.carryHome and L.carryState(ctx) == "carrying", step())
	local track = L.Hazards.track(1)
	local speed = Carry.speed(p) * 0.92
	local y = hrp.Position.Y
	local hazardHint = false
	if track then
		local home = track.home.Position
		L.hook(ctx, "LogForce", "clear")
		stepTo(Vector3.new(home.X, y, home.Z) - track.along * 24, speed, 25)
		hazardHint = L.waitFor(function() return (lastState() or {}).sub == "carryHazard" end, 1) ~= nil
		stepTo(Vector3.new(home.X, y, home.Z) + track.along * 20, speed, 8)
		workspace:SetAttribute("HFB_LogForce", nil)
	end
	C("d1 near the log the line is the hazard hint (sub carryHazard)", hazardHint)
	local spot = plot.Spot_1
	stepTo(spot.Position + Vector3.new(0, spot.Size.Y / 2 + L.rootY(ctx), 0), speed, 30)
	C("d2 inside the own plot while carrying: T8 -> T9 (CarriedHome)", waitStep(STEP.place, 2) ~= nil and Funnel.has(p, "CarriedHome"), step())
	L.hook(ctx, "AutoInteract", true)
	local placed = L.waitFor(function() return prof().spots[1] ~= nil end, 5)
	workspace:SetAttribute("HFB_AutoInteract", nil)
	-- M5 G2: the spots view carries no padCash; read the saved boss on spot 1
	local b1 = nil
	for _, b in ipairs(prof().bosses or {}) do if b.spot == 1 then b1 = b end end
	local pad = (placed and b1) and Income.onPad(prof(), b1) or 0
	C("d3 placed by the client: T9 -> T10, the pad starts with $200 welcome cash (PACE-3), welcomePadCash saved", placed ~= nil and waitStep(STEP.collect, 2) ~= nil and pad >= TC.PAD_WELCOME_CASH and prof().welcomePadCash == true, ("pad %s"):format(s(pad)))
	local c0 = prof().cash
	L.tp(ctx, L.onPart(ctx, plot.CashPad_1))
	C("d4 walked over the cash: T10 -> T11 (+$200 at least, PACE-3)", waitStep(STEP.bossUpgrade, 4) ~= nil and prof().cash >= c0 + TC.PAD_WELCOME_CASH, ("cash %s"):format(s(prof().cash)))
	local st11 = lastState()
	local boss = prof().bosses[1]
	C("d5 T11 State target = the placed boss (uid, spot 1)", st11 and st11.target and st11.target.uid == boss.uid and st11.target.spotIndex == 1)
	L.tp(ctx, L.onPart(ctx, plot.Spot_1))
	task.wait(0.2)
	Upgrades.tryUpgrade(p, boss.uid)
	C("d6 the boss upgrade ($15) -> T12", prof().bosses[1].level == 2 and waitStep(STEP.upgradesScreen, 2) ~= nil, step())
	-- PACE-3 section 7: when T12 points at the Strength row its level 2 is affordable from the welcome alone
	C("d6b PACE-3: at T12 the player holds at least Strength level 2's cost (Config.Bag.STRENGTH_COST[2])", prof().cash >= Config.Bag.STRENGTH_COST[2], ("cash %s, Strength 2 %s"):format(s(prof().cash), s(Config.Bag.STRENGTH_COST[2])))
	Tutorial.advance(p, { step = 12 })
	C("d7 Advance T12 at once is refused 'early'", (lastResult() or {}).reason == "early" and step() == 12)
	task.wait(TC.ADVANCE_MIN_S[12] + 0.1)
	Tutorial.advance(p, { step = 13 })
	local stale = (lastResult() or {}).reason
	Tutorial.advance(p, { step = 99 })
	local bad = (lastResult() or {}).reason
	-- W5-FIX-A (SF3): the dwell alone no longer completes T12; the server must have received Profile.ScreenOpened 'upgrades'
	Tutorial.advance(p, { step = 12 })
	local noScreen = (lastResult() or {}).reason
	C("d7b SF3: Advance T12 with no server-received ScreenOpened 'upgrades' is refused 'bad', still T12, OpenedUpgrades not marked", noScreen == "bad" and step() == 12 and not Funnel.has(p, "OpenedUpgrades"), tostring(noScreen))
	Tutorial.screenOpened(p, "rebirth")
	Tutorial.advance(p, { step = 12 })
	C("d7c SF3: a ScreenOpened 'rebirth' does not count", (lastResult() or {}).reason == "bad" and step() == 12, tostring((lastResult() or {}).reason))
	Tutorial.screenOpened(p, "upgrades") -- the Profile.ScreenOpened handler's call after its limiter (Ui/Upgrades fires it on open)
	Tutorial.advance(p, { step = 12 })
	C("d8 a wrong step is 'stale', a bad one 'bad'; after ScreenOpened 'upgrades' the right one moves on (OpenedUpgrades)", stale == "stale" and bad == "bad" and step() == 13 and Funnel.has(p, "OpenedUpgrades"), ("%s %s step %d"):format(tostring(stale), tostring(bad), step()))
	task.wait(TC.ADVANCE_MIN_S[13] + 0.1)
	Tutorial.advance(p, { step = 13 })
	C("d9 T13 -> T14", step() == 14)
	task.wait(TC.ADVANCE_MIN_S[14] + 0.1)
	local cash0 = prof().cash
	Tutorial.advance(p, { step = 14 })
	local live = Boosts.timedLive(prof())
	local left = (live.power2x or 0) - os.time()
	C("d10 CLAIM: +$100, tutorialDone, 2x Power for 10 minutes", prof().tutorialDone == true and prof().cash == cash0 + TC.REWARD.cash and left > TC.REWARD.seconds - 5 and left <= TC.REWARD.seconds, ("cash +%s boost %s s"):format(s(prof().cash - cash0), s(left)))
	Tutorial.advance(p, { step = 14 })
	C("d11 a second CLAIM is refused (stale) and pays nothing", (lastResult() or {}).reason == "stale" and prof().cash == cash0 + TC.REWARD.cash)
	local stD = lastState()
	C("d12 Tutorial.State done; nothing held back any more", stD and stD.done == true and not Tutorial.isActive(p) and not Tutorial.holdsBack(p, "autoPunch") and AutoPunch.refuse(p, "bag", workspace:GetServerTimeNow()) ~= "tutorial")
	local ob = onboardingSince(_G.HFB_TUT_W0 or 0)
	local ordered, seen, dup = true, {}, false
	for i, n in ipairs(ob) do
		if seen[n] then dup = true end
		seen[n] = true
		if i > 1 and n <= ob[i - 1] then ordered = false end
	end
	C("d13 onboarding funnel: steps 1..15 each logged once, in order (Analytics.log)", #ob == 15 and ob[1] == 1 and ob[15] == 15 and ordered and not dup, table.concat(ob, ","))
	local el = os.clock() - (_G.HFB_TUT_T0 or os.clock())
	print(("TUT time T1..T14 %.1f s (scripted: teleports to the bag, the gate and the cash pad, no hesitation; target 1:40, under 2:30)"):format(el))
	C("d14 the scripted script ran T1 to T14 in under 150 s", el < 150, s(el))
	cleanup()
end

local function phaseE()
	local TT = Session._test
	local raw0 = HttpService:JSONEncode(TT.rawRead(p.UserId) or {})
	local t0 = os.clock()
	L.hook(ctx, "TutorialReset", true)
	local ok = L.waitFor(function() return Session.state(p) == "temp" and step() == 1 end, 8)
	local fl = prof() and prof().flags or {}
	C("e1 TutorialReset: a temp (never saved) fresh profile, Power 0, tutorial at T1, Joined + enrol flag, onboarding step 1",
		-- TUT-FIX: Analytics logs each onboarding step once per player per SERVER (as AnalyticsService counts it), and the play-start
		-- join (HFB_SaveOff's fresh temp profile) already logged step 1 in this server: so step 1 logged since t0 OR earlier here
		ok ~= nil and L.power(ctx) == 0 and fl.Joined == true and fl[Funnel.ENROLL_FLAG] == true and (onboardingSince(t0)[1] == 1 or onboardingSince(0)[1] == 1), ("%s step %d"):format(tostring(Session.state(p)), step()))
	ctx.char = p.Character or ctx.char
	Tutorial.skip(p, { confirmed = true })
	C("e2 Skip before T5 is refused 'early'", (lastResult() or {}).reason == "early" and step() == 1)
	L.hook(ctx, "TutorialStep", STEP.goToBoss)
	waitStep(STEP.goToBoss)
	Tutorial.skip(p, { confirmed = 1 })
	C("e3 Skip with confirmed ~= true is 'bad'", (lastResult() or {}).reason == "bad" and step() == STEP.goToBoss)
	local cash0 = prof().cash
	Tutorial.skip(p, { confirmed = true })
	C("e4 Skip from T5: done, no reward, TutorialSkipped logged once, nothing held back",
		prof().tutorialDone == true and prof().cash == cash0 and customSince(t0, "TutorialSkipped") == 1 and not Tutorial.holdsBack(p, "autoPunch") and (Boosts.timedLive(prof()).power2x == nil))
	Tutorial.advance(p, { step = 5 })
	C("e5 Advance after a skip: stale", (lastResult() or {}).reason == "stale")
	local raw1 = HttpService:JSONEncode(TT.rawRead(p.UserId) or {})
	C("e6 the stored stand-in record was never written by the reset or the in-memory session", raw0 == raw1)
	-- back to the stand-in record (Leave writes nothing for a temp session; Rejoin loads the store)
	L.hook(ctx, "Leave", true)
	L.waitFor(function() return Session.get(p) == nil end, 10)
	L.hook(ctx, "Rejoin", true)
	local back = L.waitFor(function() return Session.state(p) == "live" end, 15)
	task.wait(0.5)
	C("e7 Leave + Rejoin: back on the live stand-in record (the in-memory profile is gone)", back ~= nil and Funnel.has(p, "Joined"), tostring(Session.state(p)))
end

local function phaseF()
	freshAt(STEP.counter)
	L.hook(ctx, "ForceSave", true); task.wait(1)
	L.hook(ctx, "Leave", true); L.waitFor(function() return Session.get(p) == nil end, 10)
	L.hook(ctx, "Rejoin", true); L.waitFor(function() return Session.state(p) == "live" end, 15)
	C("f1 rejoin at T6 resumes at T5 (the walking step), saved, State sent", waitStep(STEP.goToBoss, 4) ~= nil and prof().tutorialStep == STEP.goToBoss and (lastState() or {}).step == STEP.goToBoss, step())
	L.hook(ctx, "TutorialStep", STEP.place)
	waitStep(STEP.place)
	L.hook(ctx, "ForceSave", true); task.wait(1)
	L.hook(ctx, "Leave", true); L.waitFor(function() return Session.get(p) == nil end, 10)
	L.hook(ctx, "Rejoin", true); L.waitFor(function() return Session.state(p) == "live" end, 15)
	local at8 = waitStep(STEP.carryHome, 4)
	local back5 = L.waitFor(function() return step() == STEP.goToBoss end, TC.CARRY_GONE_S + 2)
	C("f2 rejoin at T9 resumes at T8, and with nothing carried goes back to T5", at8 ~= nil and back5 ~= nil, step())
	-- a pre-M5 save: step 0, not done, FirstBossPlaced
	Session.mutate(p, function(q) q.tutorialStep = 0; q.tutorialDone = false; q.flags.FirstBossPlaced = true end, Session.claim("Tutorial"))
	L.hook(ctx, "ForceSave", true); task.wait(1)
	local old0 = Tutorial.stats.doneOld
	local started0 = Tutorial.stats.started
	L.hook(ctx, "Leave", true); L.waitFor(function() return Session.get(p) == nil end, 10)
	L.hook(ctx, "Rejoin", true); L.waitFor(function() return Session.state(p) == "live" end, 15)
	task.wait(0.6)
	C("f3 a pre-M5 save (step 0, FirstBossPlaced) rejoins done and is never shown the tutorial", prof().tutorialDone == true and not Tutorial.isActive(p) and Tutorial.stats.started == started0 and Tutorial.stats.doneOld == old0 + 1 and (lastState() or {}).done == true)
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return workspace:GetAttribute("HFB_Wipe") == nil end, 3)
	task.wait(0.4)
	C("f4 the Wipe hook's fresh profile has no tutorial (the older checks' profile): done, Auto Punch not held", prof().tutorialDone == true and not Tutorial.isActive(p) and AutoPunch.refuse(p, "bag", workspace:GetServerTimeNow()) ~= "tutorial")
end

local function phaseG()
	freshAt(1)
	setPower(30)
	intoZone1()
	L.hook(ctx, "AutoRelease", "react")
	local f, flog0 = startOn(FROG)
	local won = f and fightResult(f, flog0, 25)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	C("g1 wandering: at T1 the player fights the Frog and wins; the script stays at T1 (no bag yet)", won ~= nil and won.kind == "win" and step() == 1, step())
	L.waitFor(function() return L.carryState(ctx) == "carrying" end, 3)
	L.tp(ctx, L.onPart(ctx, plot.Spot_1))
	L.hook(ctx, "AutoInteract", true)
	local placed = L.waitFor(function() return prof().spots[1] ~= nil end, 5)
	workspace:SetAttribute("HFB_AutoInteract", nil)
	C("g2 ... carries it home and places it, still T1", placed ~= nil and step() == 1, step())
	walkOntoBag()
	release("tap")
	release("near")
	-- (the walk to the bag may cross the cash pad, whose $25 welcome cash then completes T10 too)
	C("g3 then the bag steps: T4 to T9 complete (latched; T4 standing still waits POWER_GOAL_WALK_CAP_S, M5-G3-c), the script waits at T10 (collect) or T11", L.waitFor(function() return step() == STEP.collect or step() == STEP.bossUpgrade end, 3 + Config.Tutorial.POWER_GOAL_WALK_CAP_S + 1) ~= nil, step())
	cleanup()
end

local function phaseH()
	freshAt(STEP.goToBoss)
	setPower(30)
	intoZone1()
	setPower(1)
	L.hook(ctx, "AutoRelease", "over")
	local f, flog0 = startOn(FROG)
	C("h1 T5 -> T6 on the Frog (Power 25) at Power 1", f ~= nil and waitStep(STEP.counter, 2) ~= nil, f and f.creatureId)
	local res = f and fightResult(f, flog0, 30)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	local st = lastState()
	C("h2 holding through every strike loses: back to T4, goal = the Frog's Power 25, line 'winLost'", res ~= nil and res.kind == "loss" and waitStep(STEP.powerGoal, 3) ~= nil and (lastState() or {}).goal == 25 and (lastState() or {}).sub == "winLost",
		("%s step %d goal %s sub %s"):format(res and res.kind or "-", step(), tostring(st and st.goal), tostring(st and st.sub)))
	setPower(30)
	C("h3 Power 30 -> T5 (T4 standing still: POWER_GOAL_WALK_CAP_S, M5-G3-c), the 'winLost' line kept until a fight starts", waitStep(STEP.goToBoss, 2 + Config.Tutorial.POWER_GOAL_WALK_CAP_S + 1) ~= nil and (lastState() or {}).sub == "winLost", tostring((lastState() or {}).sub))
	cleanup()
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return workspace:GetAttribute("HFB_Wipe") == nil end, 3)
end

-- M5 G3 (TEAM CALL M5-G3-b): a strong first release cannot beat the tutorial's boss before one counter; the counter wins it
local function phaseI()
	freshAt(STEP.goToBoss)
	setPower(500)
	intoZone1()
	L.hook(ctx, "AutoRelease", "tap") -- a quick one-huss release lands before the first wind-up (500 x one > the Brute's 100 health)
	local f, flog0 = startOn(BAG)
	C("i1 a tutorial fight on the Bag Brute at Power 500 (T6)", f ~= nil and f.creatureId == "z1_t0" and waitStep(STEP.counter, 2) ~= nil, f and f.creatureId)
	local floorH = f and f.maxHealth * Config.Tutorial.FIRST_FIGHT_FLOOR or 0
	local b = f and L.waitFor(function()
		for _, e in ipairs(fightLog(f.fightId, "beat")) do if not e.counter then return e end end
	end, 8)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	C("i2 a release that out-damages the boss before any counter stops at the floor (10 % health) and the fight goes on", b ~= nil and math.abs(b.health - floorH) < 1e-3 and Fight.get(p) == f and not f.over,
		b and ("health %s of %s (floor %s)"):format(s(b.health), s(f.maxHealth), s(floorH)) or "no non-counter beat")
	L.hook(ctx, "AutoRelease", "react")
	local co = f and L.waitFor(function() return fightLog(f.fightId, "attack", "countered")[1] end, 12)
	local won = f and fightResult(f, flog0, 15)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	C("i3 the counter's release beats it: won, T8 (carry home)", co ~= nil and won ~= nil and won.kind == "win" and waitStep(STEP.carryHome, 3) ~= nil, won and won.kind or "no result")
	C("i4 Tutorial.fightFloor is nil once past T6 (outside the tutorial nothing changes)", Tutorial.fightFloor(p) == nil, step())
	cleanup()
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return workspace:GetAttribute("HFB_Wipe") == nil end, 3)
end

-- W5-FIX-A: friction #5 (T2 / T3 off the pad: sub walkToBag), friction #2 (a tutorial loss with enough Power: sub counterLost,
-- not winLost), M5-GD-11 (the tutorial fight has no clock: Tutorial.fightClockOff, Fight endsAt nil)
local function phaseJ()
	freshAt(STEP.firstHuss)
	walkOntoBag()
	task.wait(0.3)
	C("j1 T2 on the own bag pad: no sub (the step's own line)", step() == STEP.firstHuss and (lastState() or {}).sub == nil, tostring((lastState() or {}).sub))
	local sp = plot.SpawnPoint
	L.tp(ctx, Vector3.new(sp.Position.X + 30, L.onPart(ctx, plot.BagPad).Y, sp.Position.Z))
	local off = L.waitFor(function() local st = lastState(); return st and st.step == STEP.firstHuss and st.sub == "walkToBag" and st.line == "walkToBag" end, 2)
	C("j2 T2 off the pad: sub and line 'walkToBag' (F6)", off ~= nil, tostring((lastState() or {}).sub))
	walkOntoBag()
	local back = L.waitFor(function() local st = lastState(); return st and st.sub == nil end, 2)
	C("j3 back on the pad: the sub clears", back ~= nil and step() == STEP.firstHuss, tostring((lastState() or {}).sub))
	-- the counter lesson lost with enough Power
	freshAt(STEP.goToBoss)
	setPower(30)
	intoZone1()
	C("j4 Tutorial.fightClockOff is true at T5 (the fight that starts now has no clock)", Tutorial.fightClockOff(p) == true)
	L.hook(ctx, "AutoRelease", "over") -- holds through every strike: never a counter
	local f, flog0 = startOn(BAG)
	C("j5 the tutorial fight on the Bag Brute at Power 30: no clock (endsAt nil), no newcomer ramp", f ~= nil and f.endsAt == nil and f.newcomer == nil, f and tostring(f.endsAt))
	local res = f and fightResult(f, flog0, 40)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	local st = lastState()
	C("j6 lost with Power 30 >= the Brute's 10 (a missed counter): T4 passes at once to T5 with sub 'counterLost', not 'winLost' (F2)",
		res ~= nil and res.kind == "loss" and res.reason ~= "time" and (step() == STEP.goToBoss or waitStep(STEP.goToBoss, 3) ~= nil) and (lastState() or {}).sub == "counterLost", -- TUT-FIX-2: Power 30 already meets the T4 goal, so T4 passes at once and T5 carries the sub
		("%s step %d sub %s"):format(res and res.kind or "-", step(), tostring(st and st.sub)))
	C("j7 ... and T5 keeps 'counterLost' until a fight starts", waitStep(STEP.goToBoss, 2 + Config.Tutorial.POWER_GOAL_WALK_CAP_S + 1) ~= nil and (lastState() or {}).sub == "counterLost", tostring((lastState() or {}).sub))
	C("j8 POWER_GOAL_WALK_CAP_S is 0 (TUT-FIX-2: T4 ends the moment the goal is met)", Config.Tutorial.POWER_GOAL_WALK_CAP_S == 0 and Config.Tutorial.POWER_GOAL_MIN_S == 0)
	cleanup()
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return workspace:GetAttribute("HFB_Wipe") == nil end, 3)
end

local runs = { a = phaseA, b = phaseB, c = phaseC, d = phaseD, e = phaseE, f = phaseF, g = phaseG, h = phaseH, i = phaseI, j = phaseJ }
local ok, err = xpcall(function()
	assert(runs[phase], "Tutorial: no phase " .. tostring(phase))
	runs[phase]()
end, debug.traceback)
if not ok then C("the check ran to the end", false, tostring(err):sub(1, 500)) end
-- M5 G2: b -> c -> d are one tutorial run: c ends carrying the Bag Brute and d starts from that carry, so b and c keep it
-- (the shared cleanup dropped it with Carry.lose 'check', and the tutorial rightly went back to T5)
if (phase ~= "b" and phase ~= "c") or not ok then
	pcall(cleanup)
else
	workspace:SetAttribute("HFB_AutoRelease", nil)
	workspace:SetAttribute("HFB_AutoInteract", nil)
end
Net.fire = origFire
L.finish(ctx)
