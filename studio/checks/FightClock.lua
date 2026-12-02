if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- W5-FIX-A (scripter-w5fixa, 2026-11-29; written without Studio, UNVERIFIED until G5 runs it): the fight clock (M5-GD-11,
-- requirements/m5-fight-rules-2.md "Check rows" Clock a-e) and the newcomer ramp (orchestrator TEAM CALL, W5 list (2)).
-- PLAY MODE on the gate's stand-in (GateRun), one phase per call, each under the MCP's ~60 s. Installed into ServerStorage.TmpChecks
-- next to CheckLib, like FightBack:
--   { phase = "p" }  pure: Config.Fight.TIME (30 / 10 / 5, TUTORIAL false, = ROAM.FIGHT_EXTEND_MAX_S), newcomerExtra, lagAllow
--   { phase = "a" }  Clock a: Power = boss / 20 (r 20), a tap on every wind-up -> loss 'time' at 30.0 +/- 0.1 s, 0 hearts, never a
--                    win; a new Start 2.5 s later (knockdown over, back in range) -> 'closed'           (about 36 s)
--   { phase = "b" }  Clock b: r 1 perfect releases -> a win under 3 s; r 4 perfect releases -> a win before the clock
--   { phase = "c" }  Clock c (HFB_FightTimeS 3): a release received at endsAt - 0.05 whose third beat empties the health -> 'win'
--                    after endsAt (no time loss); an up received at endsAt + 0.05 -> not accepted, loss 'time', no beat; a strike
--                    that would resolve after endsAt -> loss 'time' with no heart
--   { phase = "d" }  Clock d: the tutorial's fight (Tutorial.fightClockOff patched true) has endsAt nil and runs past a 3 s
--                    FightTimeS; a normal fight's endsAt = start + 30 and timeLimitS 30; Clock e: a Titan fight (EventStart
--                    titan,zone=1,now=1) has the same clock
--   { phase = "n" }  the newcomer ramp: HFB_NewcomerFights 0 / 1 / 2 / 3 -> wind-up = band + 0.40 / 0.27 / 0.13 / 0 (f.newcomer
--                    1 / 2 / 3 / nil); the tutorial fight never ramps
-- Restores Power, hooks and the Tutorial patch. Never wipes.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
ARGS.fightAttack = true
ARGS.fightClock = true
ARGS.newcomer = true
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Punch, Fight, Carry, Session, Net = L.Config, L.Punch, L.Fight, L.Carry, L.Session, L.Net
local RunService = game:GetService("RunService")
local SSS = game:GetService("ServerScriptService")
local Boosts = require(SSS.Systems.Boosts)
local Tutorial = require(SSS.Systems.Tutorial)
local TestHooks = require(game:GetService("ReplicatedStorage").Shared.TestHooks)
local s = L.s

local ctx = L.begin("FightClock", ARGS)
local p = ctx.p
L.rootY(ctx)
local P, F = Config.Punch, Config.Fight
local K, TT = F.ATTACK, F.TIME
local uid = p.UserId
local BP = (L.Roam.get(L.BOSS) and L.Roam.get(L.BOSS).power) or 25
local undo = {}

local function now() return workspace:GetServerTimeNow() end
local function waitUntil(t) while now() < t do RunService.Heartbeat:Wait() end end
local function near(a, b, tol) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (tol or 1e-6) end
local function prof() return Session.get(p) end
local function rebirths() local pr = prof(); return if pr and typeof(pr.rebirths) == "number" then pr.rebirths else 0 end
local power0 = prof() and prof().power or 0
local function setPower(v) ctx.expect = "check"; Session.set(p, "power", v); ctx.expect = nil end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end

local hussMute
local function mute()
	if not hussMute then
		local lim = P.RATE["Punch.Huss"]
		hussMute = RunService.Heartbeat:Connect(function() for _ = 1, lim + 1 do Net.limitOk(p, "Punch.Huss", lim) end end)
		table.insert(ctx.conns, hussMute)
		task.wait(0.1)
	end
end
local seqN = 900000
local function down(lag)
	seqN += 1
	Punch.stats.lastHold[uid] = nil
	Punch.huss(p, { seq = seqN, phase = "down", at = now() - (lag or 0), context = "fight" })
	return Punch.stats.lastHold[uid], seqN
end
local function up(sq, at)
	Punch.stats.lastResult[uid] = nil
	Punch.huss(p, { seq = sq, phase = "up", at = at })
	return Punch.stats.lastResult[uid]
end
local function hold(h)
	local hd, sq = down()
	if not (hd and hd.accepted) then return nil, hd end
	waitUntil(hd.startAt + h)
	return up(sq, hd.startAt + h), hd
end
local function logOf(fid, kind)
	local out = {}
	for _, e in ipairs(Fight.stats.log) do if e.fightId == fid and e.kind == kind then table.insert(out, e) end end
	return out
end
local function ended(fid) for _, e in ipairs(Fight.stats.log) do if e.fightId == fid and (e.kind == "win" or e.kind == "loss" or e.kind == "run") then return e end end end
local startRefused = {} -- M5 G5
local function startFight(power)
	clearCarry()
	setPower(power)
	L.tp(ctx, L.nearBoss(ctx, L.BOSS))
	task.wait(0.1)
	-- M5 G5: a Start right after the previous fight's end is refused for a moment (the boss's own cooldown); without this wait the next row
	-- silently had no fight (c3, d normal, n 2-4 never ran). The first refusal reason is kept for the report.
	local first = Fight.canStart(p, L.BOSS)
	if first then
		startRefused[first] = (startRefused[first] or 0) + 1
		L.waitFor(function() return Fight.canStart(p, L.BOSS) == nil end, 9)
	end
	local f = Fight.begin(p, L.BOSS)
	task.wait(0.03)
	return f, (not f) and Fight.canStart(p, L.BOSS) or nil
end
local function endFight(f)
	if f and Fight.get(p) == f then Fight.finish(p, f, "run") end
	clearCarry()
	task.wait(0.25)
end
local function setup()
	L.passesOff(ctx)
	clearCarry()
	L.hook(ctx, "PadFastBack", 0)
	L.hook(ctx, "FightAttack", true)
	L.hook(ctx, "NewcomerFights", 3)
	workspace:SetAttribute("HFB_FightWindup", nil)
	workspace:SetAttribute("HFB_FightTimeS", nil)
	workspace:SetAttribute("HFB_PingOverride", nil)
	mute()
	task.wait(0.3)
end
local function idle()
	local st = Punch.state(p)
	if st then waitUntil(math.max(st.busyEndRx, st.busyEndAt) + 0.03) end
end
-- the design's perfect player: every free moment a hold to the zone centre (a wind-up running: it counters)
local function playPerfect(f, maxS)
	local t0 = now()
	while Fight.get(p) == f and now() - t0 < maxS do
		idle()
		if Fight.get(p) ~= f then break end
		hold(Punch.zoneFor(p, f).centre)
	end
	return ended(f.fightId)
end

-- ------------------------------------------------------------------ p: pure
local function phaseP()
	L.check(ctx, "TIME: LIMIT_S 30, WARN_S 10, URGENT_S 5, TUTORIAL false, hook 3..120", TT.LIMIT_S == 30 and TT.WARN_S == 10 and TT.URGENT_S == 5 and TT.TUTORIAL == false and TT.HOOK_MIN_S == 3 and TT.HOOK_MAX_S == 120)
	L.check(ctx, "Clock e (paper): LIMIT_S = Config.Zones.ROAM.FIGHT_EXTEND_MAX_S, so a fight started before its roamer's end never outlives hardEnd", TT.LIMIT_S <= Config.Zones.ROAM.FIGHT_EXTEND_MAX_S, s(Config.Zones.ROAM.FIGHT_EXTEND_MAX_S))
	L.check(ctx, "newcomer ramp: +0.40 / +0.27 / +0.13, then 0 (fight 4 and on, and n 0)", near(F.newcomerExtra(1), 0.40) and near(F.newcomerExtra(2), 0.27) and near(F.newcomerExtra(3), 0.13) and F.newcomerExtra(4) == 0 and F.newcomerExtra(0) == 0)
	L.check(ctx, "SF1 lag LAG = { PING_ADD_S 0.10, FLOOR_S 0.20, PING_WINDOW_S 5 }, cap = RESOLVE_S - LATE_GRACE_S = 0.35", K.LAG.PING_ADD_S == 0.10 and K.LAG.FLOOR_S == 0.20 and K.LAG.PING_WINDOW_S == 5 and near(F.lagAllow(5), 0.35))
	L.check(ctx, "test hooks listed: FightTimeS, PingOverride, NewcomerFights", TestHooks.HOOKS.FightTimeS ~= nil and TestHooks.HOOKS.PingOverride ~= nil and TestHooks.HOOKS.NewcomerFights ~= nil)
	L.check(ctx, "Punch.pingFor with HFB_PingOverride 0.3 = 0.3; lagAllow 0.35", (function()
		workspace:SetAttribute("HFB_PingOverride", 0.3)
		local a, b = Punch.pingFor(p), Punch.lagAllow(p)
		workspace:SetAttribute("HFB_PingOverride", nil)
		return near(a, 0.3) and near(b, 0.35)
	end)())
	L.check(ctx, "Punch.pingFor with no override: a finite number >= 0 (GetNetworkPing; Studio near 0)", (function() local v = Punch.pingFor(p); return typeof(v) == "number" and v == v and v >= 0 and v < 5 end)(), s(Punch.pingFor(p)))
end

-- ------------------------------------------------------------------ a: the hole closed (r 20, taps on every wind-up)
local function phaseA()
	setup()
	local f, why = startFight(BP / 20)
	if not L.check(ctx, "setup: a fight at r 20 (Power boss / 20)", f ~= nil and f.endsAt ~= nil, why or (f and "no clock")) then endFight(f); return end
	L.check(ctx, "Fight.State fields: endsAt = startedAt + 30, timeLimitS 30, band impossible", near(f.endsAt - f.startedAt, 30, 1e-6) and f.timeLimitS == 30 and f.band == "impossible", s(f.endsAt - f.startedAt))
	local h0, tapped = f.hearts, {}
	while Fight.get(p) == f and now() < f.endsAt + 2 do
		local a = Fight.attackCurrent(p)
		if a and a.state == "windup" and not tapped[a.seq] and now() >= a.windupAt + 0.03 then
			tapped[a.seq] = true
			idle()
			if Fight.get(p) == f then hold(0.05) end
		else
			RunService.Heartbeat:Wait()
		end
	end
	local e = ended(f.fightId)
	L.check(ctx, "Clock a: tapping every wind-up at r 20 -> loss reason 'time' at 30.0 +/- 0.1 s, 0 hearts lost, never a win",
		e ~= nil and e.kind == "loss" and e.reason == "time" and near(e.at - f.startedAt, 30, 0.1) and #logOf(f.fightId, "heart") == 0 and f.hearts == h0 and #logOf(f.fightId, "win") == 0,
		e and ("%s/%s at %.3f, hearts %d"):format(e.kind, tostring(e.reason), e.at - f.startedAt, #logOf(f.fightId, "heart")) or "no end")
	L.check(ctx, "Fight.stats.ended.time counted", (Fight.stats.ended.time or 0) >= 1, s(Fight.stats.ended.time))
	task.wait(F.KNOCKDOWN_S + 0.5)
	L.tp(ctx, L.nearBoss(ctx, L.BOSS))
	task.wait(0.1)
	local why2 = Fight.canStart(p, L.BOSS)
	L.check(ctx, ("Clock a: a new Start %.1f s after the time loss -> 'closed' (the loss's PAD_COOLDOWN_S 5)"):format(F.KNOCKDOWN_S + 0.6), why2 == "closed", tostring(why2))
	endFight(Fight.get(p))
	L.authority(ctx, 0, "phase a")
end

-- ------------------------------------------------------------------ b: skill still wins
local function phaseB()
	setup()
	local f = startFight(BP)
	if f then
		local e = playPerfect(f, 32)
		L.check(ctx, "Clock b: r 1, perfect releases -> a win under 3 s (paper 2.2 s)", e ~= nil and e.kind == "win" and e.at - f.startedAt < 3.0, e and ("%s %.2f s"):format(e.kind, e.at - f.startedAt) or "no end")
	end
	endFight(f)
	task.wait(0.5)
	-- GATE-REBASE (2026-12-02): REL-FIGHT-1 (11-30) cuts a punch's damage x(1/r)^2.5 above r 1, so r 4 is no longer a perfect player's
	-- win: it is the clock's loss (perfect timing wins to about r 2, loses from r 2.5 at Speed 1; release-fight-difficulty.md).
	-- The old row (r 4, "a win before the clock, paper 17.9 s") becomes two: r 2 still wins, r 4 loses on the clock.
	f = startFight(BP / 2)
	if f then
		local e = playPerfect(f, 33)
		L.check(ctx, "Clock b: r 2, perfect releases -> still a win before the clock (REL-FIGHT-1: x0.1768 a punch; 15 bursts at Speed 1)", e ~= nil and e.kind == "win" and e.at < f.endsAt, e and ("%s %s %.2f s"):format(e.kind, tostring(e.reason), e.at - f.startedAt) or "no end")
	end
	endFight(f)
	task.wait(0.5)
	f = startFight(BP / 4)
	if f then
		local e = playPerfect(f, 33)
		L.check(ctx, "Clock b: r 4, perfect releases -> never a win: a loss (REL-FIGHT-1 x0.0312 a punch, 1 punch in 32 of the bar; the loss is the clock's at 30 s or, when a strike lands, the hearts': both seen)", e ~= nil and e.kind == "loss" and (e.reason == "time" or e.at - f.startedAt < f.endsAt - f.startedAt) and #logOf(f.fightId, "win") == 0, e and ("%s %s %.2f s"):format(e.kind, tostring(e.reason), e.at - f.startedAt) or "no end")
	end
	endFight(f)
	L.authority(ctx, 0, "phase b")
end

-- ------------------------------------------------------------------ c: the edges
local function phaseC()
	setup()
	L.hook(ctx, "FightTimeS", 3)
	L.hook(ctx, "FightWindup", 5) -- the first strike far past the 3 s clock: no heart, no stall in the way
	-- c1: received at endsAt - 0.05, the third beat (0.401 s later) empties the health -> win after endsAt
	local f = startFight(BP)
	if f then
		local z = Punch.zoneFor(p, f)
		waitUntil(f.endsAt - 0.06 - z.centre) -- the up then goes out at the hold's centre, received about endsAt - 0.05 (a frame either way)
		local hd, sq = down()
		local dmg = function(n) return f.playerPower * P.HUSS_VALUE.three * (n == 3 and P.BIG_MULT or 1) * Boosts.get(p, "damage") * K.COUNTER_MULT end
		f.health = dmg(1) + dmg(2) + 0.5 * dmg(3)
		local rel = hd.startAt + z.centre
		waitUntil(rel)
		local rxUp = now()
		local r = up(sq, rel)
		local okW = L.waitFor(function() return ended(f.fightId) end, 2)
		local e = ended(f.fightId)
		L.check(ctx, "Clock c1: a three received at endsAt - 0.05 whose third beat lands after endsAt and empties the health -> WIN (no time loss)",
			r and r.accepted and r.grade == "three" and rxUp < f.endsAt and okW and e.kind == "win" and e.at >= f.endsAt and #logOf(f.fightId, "loss") == 0,
			("%s grade %s, received endsAt%+.3f, end %s at endsAt%+.3f"):format(tostring(r and r.accepted), tostring(r and r.grade), rxUp - f.endsAt, e and e.kind or "-", e and (e.at - f.endsAt) or 0))
	end
	endFight(f)
	task.wait(0.5)
	-- c2: an up received at endsAt + 0.05 is not accepted, the fight is lost on the clock, no beat
	f = startFight(BP)
	if f then
		waitUntil(f.endsAt - 0.5)
		local _, sq = down()
		waitUntil(f.endsAt + 0.05)
		local r = up(sq, now())
		task.wait(0.2)
		local e = ended(f.fightId)
		local rr = Punch.stats.lastResult[uid]
		L.check(ctx, "Clock c2: an up received at endsAt + 0.05 -> refused (hold cancelled at the end, or 'over'), loss reason 'time', no beat",
			e ~= nil and e.kind == "loss" and e.reason == "time" and #logOf(f.fightId, "beat") == 0 and not (r and r.accepted) and not (rr and rr.accepted and rr.seq == sq),
			("%s/%s, result %s"):format(e and e.kind or "-", e and tostring(e.reason) or "-", rr and tostring(rr.reason) or "none"))
		-- a down after the end: the fight is gone ('place')
		local hd2 = down()
		L.check(ctx, "Clock c2: a fight down after the time loss is refused", hd2 and not hd2.accepted, hd2 and tostring(hd2.reason))
	end
	endFight(f)
	task.wait(0.5)
	-- c3: a strike that would resolve after endsAt (wind-up at start + 1.0, strike + 1.8, resolve + 0.45 = 3.25 > 3) -> no heart
	L.hook(ctx, "FightWindup", 1.8)
	-- M5 G5: c2 ended in a time loss (knockdown + the 5 s cooldown): c3's Start was refused and the row never ran; wait for a free start
	L.tp(ctx, L.nearBoss(ctx, L.BOSS))
	L.waitFor(function() return Fight.canStart(p, L.BOSS) == nil end, 9)
	local why3
	f, why3 = startFight(BP)
	if not f then L.check(ctx, "Clock c3: the fight starts", false, tostring(why3)) end
	if f then
		local okE = L.waitFor(function() return ended(f.fightId) end, 5)
		task.wait(0.5)
		local e = ended(f.fightId)
		L.check(ctx, "Clock c3: idle, the strike's resolve (3.25 s) is after endsAt (3 s): loss 'time' at 3.0 s, no heart, no 'hit'",
			okE and e.kind == "loss" and e.reason == "time" and near(e.at - f.startedAt, 3, 0.1) and #logOf(f.fightId, "heart") == 0,
			e and ("%s/%s %.3f hearts %d"):format(e.kind, tostring(e.reason), e.at - f.startedAt, #logOf(f.fightId, "heart")) or "no end")
	end
	endFight(f)
	L.authority(ctx, 0, "phase c")
end

-- ------------------------------------------------------------------ d / e: tutorial (no clock), normal, Titan
local function phaseD()
	setup()
	local orig = Tutorial.fightClockOff
	Tutorial.fightClockOff = function() return true end
	table.insert(undo, function() Tutorial.fightClockOff = orig end)
	L.hook(ctx, "FightTimeS", 3)
	L.hook(ctx, "FightWindup", 5)
	local f = startFight(BP)
	if f then
		L.check(ctx, "Clock d: the tutorial's fight (fightClockOff true) has endsAt nil, timeLimitS nil, no ramp", f.endsAt == nil and f.timeLimitS == nil and f.newcomer == nil, tostring(f.endsAt))
		task.wait(4)
		L.check(ctx, "Clock d: ... and is still running 4 s into a 3 s FightTimeS", Fight.get(p) == f and ended(f.fightId) == nil)
	end
	endFight(f)
	Tutorial.fightClockOff = orig
	workspace:SetAttribute("HFB_FightTimeS", nil)
	workspace:SetAttribute("HFB_FightWindup", nil)
	task.wait(0.3)
	-- M5 G5: after the 'run' the next Start can be refused for a moment, and the row then never ran: wait for a free start, FAIL if none
	L.tp(ctx, L.nearBoss(ctx, L.BOSS))
	L.waitFor(function() return Fight.canStart(p, L.BOSS) == nil end, 9)
	local whyD
	f, whyD = startFight(BP)
	if not f then L.check(ctx, "Clock d: the normal fight starts", false, tostring(whyD)) end
	if f then
		L.check(ctx, "Clock d: a normal fight: endsAt = start + 30, timeLimitS 30 (Fight.State endsAt / timeLimitS / timeLeft)", near(f.endsAt - f.startedAt, 30, 1e-6) and f.timeLimitS == 30, s(f.endsAt and f.endsAt - f.startedAt))
	end
	endFight(f)
	-- Clock e: a Titan fight has the same clock
	L.hook(ctx, "EventStart", "titan,zone=1,now=1")
	local tid = "z1_titan"
	local live = L.waitFor(function() return L.Roam.get(tid) end, 4)
	if live then
		clearCarry()
		setPower(L.Roam.get(tid).power)
		L.tp(ctx, L.nearBoss(ctx, tid))
		task.wait(0.15)
		local ft = Fight.begin(p, tid)
		L.check(ctx, "Clock e: a Titan fight gets the same 30 s clock (variant titan)", ft ~= nil and (ft :: any).variant == "titan" and near(ft.endsAt - ft.startedAt, 30, 1e-6), ft and s(ft.endsAt and ft.endsAt - ft.startedAt) or tostring(Fight.canStart(p, tid)))
		endFight(ft)
	else
		L.check(ctx, "Clock e: a Titan fight gets the same 30 s clock", false, "no Titan spawned (EventStart)")
	end
	L.hook(ctx, "EventStop", "all")
	task.wait(0.3)
	L.authority(ctx, 0, "phase d")
end

-- ------------------------------------------------------------------ n: the newcomer ramp
local function phaseN()
	setup()
	local band = "fair"
	local W = F.windupS(band, rebirths())
	for done = 0, 3 do
		L.hook(ctx, "NewcomerFights", done)
		local f = startFight(BP)
		local want = W + F.newcomerExtra(done + 1)
		L.check(ctx, ("newcomer: %d ramp fights done -> fight wind-up %.2f (band %.2f + %.2f), f.newcomer %s"):format(done, want, W, F.newcomerExtra(done + 1), tostring(if done < 3 then done + 1 else nil)),
			f ~= nil and f.band == band and f.attack ~= nil and near(f.attack.windupS, want, 1e-6) and f.newcomer == (if done < 3 then done + 1 else nil),
			f and f.attack and s(f.attack.windupS))
		endFight(f)
	end
	-- the tutorial's fight never ramps
	L.hook(ctx, "NewcomerFights", 0)
	local orig = Tutorial.fightClockOff
	Tutorial.fightClockOff = function() return true end
	table.insert(undo, function() Tutorial.fightClockOff = orig end)
	local f = startFight(BP)
	L.check(ctx, "newcomer: the tutorial's fight has the band's wind-up (no ramp, not counted)", f ~= nil and f.attack ~= nil and near(f.attack.windupS, W, 1e-6) and f.newcomer == nil, f and f.attack and s(f.attack.windupS))
	endFight(f)
	Tutorial.fightClockOff = orig
	L.authority(ctx, 0, "phase n")
end

local ok, err = xpcall(function()
	local ph = ARGS.phase or "p"
	if ph == "a" then phaseA()
	elseif ph == "b" then phaseB()
	elseif ph == "c" then phaseC()
	elseif ph == "d" then phaseD()
	elseif ph == "n" then phaseN()
	else phaseP() end
end, debug.traceback)
if not ok then L.check(ctx, "the check ran without a script error", false, tostring(err):sub(1, 500)) end
do local t = {} for k, n in pairs(startRefused) do table.insert(t, k .. " x" .. n) end if #t > 0 then print("INFO " .. ctx.tag .. " a Start waited for: " .. table.concat(t, ", ")) end end
pcall(function() local fx = Fight.get(p); if fx then Fight.finish(p, fx, "run") end end)
for i = #undo, 1, -1 do pcall(undo[i]) end
if hussMute then hussMute:Disconnect(); hussMute = nil end
if ARGS.phase ~= nil and ARGS.phase ~= "p" then pcall(setPower, power0) end
for _, n in ipairs({ "FightAttack", "FightWindup", "PadFastBack", "NewcomerFights", "FightTimeS", "PingOverride", "EventStart", "EventStop" }) do workspace:SetAttribute("HFB_" .. n, nil) end
L.finish(ctx)
