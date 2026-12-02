if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-F-1: fights that fight back, server side (m5-design.md 1.2 to 1.8; m5-contract.md section 1; the manager's P3).
-- PLAY MODE (every phase: L.begin waits for the player), one call per phase, each well under the MCP's ~60 s:
--   { phase = "a" }  pure: Config.Fight.ATTACK = the design's table (every band's WINDUP_S and GAP, the other keys),
--                    windupS x the rebirth factor (0, 5, 10, 15 capped), the Speed each band's perfect counter needs
--                    (D 1.4, rebirths 0 and 10), 15 fps arithmetic (every wind-up >= 9 frames; the worst reaction fits).
--   { phase = "b" }  the flow (Fair: the player's Power = the zone 1 anchor's): the first slot is an attack (OPEN_LEAD_S, the band's wind-up),
--                    Fight.State's attack fields, a tap counters (Result counter, Attack 'countered', damage x1.5, no
--                    heart), GAP 1 free slot (no wind-up, a tap there is a normal release), the next attack at busy end +
--                    LEAD_S, an idle player is hit at strikeAt + RESOLVE_S (one heart 'hit'), the hit's busy then a free
--                    slot then the stall -> an attack (no stall heart), a hold open through the strike is cancelled
--                    (Result 'cancelled', why 'hit').
--   { phase = "c" }  the window on the server's clock (HFB_FightWindup 1.0; one fresh fight per row): early edge,
--                    late edge, late by 0.11 = hit, a release stamped in time but received after RESOLVE_S = hit, lag
--                    0.25 and 0.35 s counters, the 15 fps worst case at the shortest wind-up (0.60 s) with and without
--                    lag, an early release moves the attack once then it is pinned (and still counterable).
--   W5-FIX-A: phase a + the SF1 lagAllow row; c5 / c6 / c7 set HFB_PingOverride to their honest lag (c6 is now the honest 300 ms
--   row); c2 + f4b (SF1 a: a steady forged lag of 0.35 s -> hit) and f4c (the same client in time -> counter on its receipt).
--   { phase = "c2" } forged clients: a stamp in the window received before it opened ('future', no counter), a stamp
--                    past HOLD_SLACK_S of the receipt (judged at receipt: moved), the cheat ceiling (a backdate inside
--                    the slack counters up to 0.14 s past the honest deadline), a backdate past the slack = hit, an up
--                    with a NaN stamp dropped (the hold stays and is cancelled by the strike).
--   { phase = "d" }  every band live (Power 50/25/20/14/10/5 v 25): its wind-up, its GAP free slots, the attack
--                    after them; the rebirth factor live (HFB_SetRebirths 10, restored).
--   { phase = "e" }  Auto Punch / Perfect Auto Punch refused in fights ('place', both contexts, AutoPunch.refuse),
--                    taps cost no heart at Hard, counter x brawler (a check provider damage x1.5: x2.25), the tutorial
--                    override (Tutorial.windupOverride patched to 2.0) and HFB_FightWindup outranking it, dodge mode
--                    (MODE 'dodge': idle = dodged, no heart, no bonus; held through = hit), HFB_FightAttack false =
--                    the legacy rules (no attacks, stall heart).
-- Forged edges go through Punch.huss (the handler after Net's limiter) while the real client's Punch.Huss is held off at
-- the limiter. Runs on the gate's stand-in profile (GateRun); restores Power, rebirths, Config overrides, hooks, the
-- Tutorial patch and the Boosts provider at the end. Never wipes. Installed into ServerStorage.TmpChecks next to CheckLib.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Punch, Fight, Carry, Session, Net = L.Config, L.Punch, L.Fight, L.Carry, L.Session, L.Net
local RunService = game:GetService("RunService")
local SSS = game:GetService("ServerScriptService")
local AutoPunch = require(SSS.Systems.AutoPunch)
local Boosts = require(SSS.Systems.Boosts)
local s = L.s

local ctx = L.begin("FightBack", ARGS)
local p = ctx.p
L.rootY(ctx)
local P, F = Config.Punch, Config.Fight
local K = F.ATTACK
local uid = p.UserId
-- the zone 1 anchor's Power (25 at M4; read live so the zone rebuild cannot move the bands)
local BP = (L.Roam.get(L.BOSS) and L.Roam.get(L.BOSS).power) or 25

local restore = {}
local function override(tbl, key, v)
	table.insert(restore, { tbl, key, tbl[key] })
	tbl[key] = v
end
local undo = {} -- functions run at the end

local function now() return workspace:GetServerTimeNow() end
local function waitUntil(t)
	while now() < t do RunService.Heartbeat:Wait() end
end
local function near(a, b, tol) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (tol or 1e-6) end
local function prof() return Session.get(p) end
local function rebirths() local pr = prof(); return if pr and typeof(pr.rebirths) == "number" then pr.rebirths else 0 end
local power0 = prof() and prof().power or 0
local function setPower(v) ctx.expect = "check"; Session.set(p, "power", v); ctx.expect = nil end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end

-- the real client's Punch.Huss held off at Net's limiter (as Huss.lua)
local hussMute
local function mute(on)
	if on and not hussMute then
		local lim = P.RATE["Punch.Huss"]
		hussMute = RunService.Heartbeat:Connect(function()
			for _ = 1, lim + 1 do Net.limitOk(p, "Punch.Huss", lim) end
		end)
		table.insert(ctx.conns, hussMute)
		task.wait(0.1)
	end
end

local seqN = 800000
-- down: stamp = now - lag (+ fwd: a forged future stamp)
local function down(context, lag, extra)
	seqN += 1
	local pl = { seq = seqN, phase = "down", at = now() - (lag or 0), context = context }
	for k, v in pairs(extra or {}) do pl[k] = v end
	Punch.stats.lastHold[uid] = nil
	Punch.huss(p, pl)
	return Punch.stats.lastHold[uid], seqN
end
local function up(sq, at)
	Punch.stats.lastResult[uid] = nil
	Punch.huss(p, { seq = sq, phase = "up", at = at })
	return Punch.stats.lastResult[uid]
end
-- an up sent when the server clock reaches sendAt, stamped `stamp`
local function upAt(sq, sendAt, stamp)
	waitUntil(sendAt)
	return up(sq, stamp)
end
-- a hold of h s (claimed exact, no lag)
local function hold(context, h)
	local hd, sq = down(context)
	if not (hd and hd.accepted) then return nil, hd, sq end
	return upAt(sq, hd.startAt + h, hd.startAt + h), hd, sq
end
local function idle(extra)
	local st = Punch.state(p)
	if st then waitUntil(math.max(st.busyEndRx, st.busyEndAt) + (extra or 0.03)) end
	L.waitFor(function() local t = Punch.state(p); return t == nil or #t.bursts == 0 end, 2)
end
local function resultFor(sq, timeout)
	return L.waitFor(function() local x = Punch.stats.lastResult[uid]; return x and x.seq == sq and x end, timeout or 1)
end

local function attacks(fid)
	local out = {}
	for _, e in ipairs(Fight.stats.log) do if e.kind == "attack" and e.fightId == fid then table.insert(out, e) end end
	return out
end
local function attackEntry(fid, seq, state)
	for _, e in ipairs(Fight.stats.log) do
		if e.kind == "attack" and e.fightId == fid and e.seq == seq and e.state == state then return e end
	end
	return nil
end
local function waitAttack(fid, seq, state, timeout)
	return L.waitFor(function() return attackEntry(fid, seq, state) end, timeout or 3, 0.01)
end
local function count(fid, state)
	local n = 0
	for _, e in ipairs(attacks(fid)) do if not state or e.state == state then n += 1 end end
	return n
end
local function hearts(fid, why)
	local n = 0
	for _, e in ipairs(Fight.stats.log) do if e.kind == "heart" and e.fightId == fid and (not why or e.why == why) then n += 1 end end
	return n
end
local function beats(fid, burstSeq)
	local out = {}
	for _, e in ipairs(Fight.stats.log) do if e.kind == "beat" and e.fightId == fid and e.burstSeq == burstSeq then table.insert(out, e) end end
	return out
end
local function order(fid)
	local o = {}
	for _, e in ipairs(Fight.stats.log) do
		if e.fightId == fid and (e.kind == "attack" or e.kind == "heart" or e.kind == "beat" or e.kind == "win" or e.kind == "loss") then
			table.insert(o, e.kind .. (e.state and ("/" .. e.state .. e.seq) or "") .. (e.why and ("/" .. e.why) or "") .. (e.damage and (":" .. s(e.damage)) or ""))
		end
	end
	return table.concat(o, " ")
end

local function startFight(power)
	clearCarry()
	setPower(power)
	L.tp(ctx, L.nearBoss(ctx, L.BOSS))
	task.wait(0.1)
	local f = Fight.begin(p, L.BOSS)
	task.wait(0.03)
	return f, (not f) and Fight.canStart(p, L.BOSS) or nil
end
local function endFight(f)
	if f and Fight.get(p) == f then Fight.finish(p, f, "run") end
	clearCarry()
	task.wait(0.25)
end
-- a fresh fight and its first attack (the wind-up entry)
local function fresh(power, label)
	local f, why = startFight(power or BP)
	if not L.check(ctx, "setup: " .. label, f ~= nil and f.attack ~= nil, why or (f and "no attack state")) then return nil, nil end
	local a = waitAttack(f.fightId, 1, "windup", 1)
	if not a then L.check(ctx, label .. ": the first attack was scheduled", false, order(f.fightId)); return f, nil end
	return f, a
end

local function setup()
	L.passesOff(ctx)
	clearCarry()
	override(F, "PAD_COOLDOWN_S", 0)
	override(F, "KNOCKDOWN_S", 0.1)
	L.hook(ctx, "PadFastBack", 0)
	L.hook(ctx, "FightAttack", true)
	workspace:SetAttribute("HFB_FightWindup", nil)
	-- W5-FIX-A: the rows below are timed against the band's wind-up and run longer than nothing: no newcomer ramp, a long clock,
	-- and no measured-ping override unless a row sets one (honest lag rows do: Studio's SendLag is invisible to GetNetworkPing)
	L.hook(ctx, "NewcomerFights", 3)
	L.hook(ctx, "FightTimeS", 120)
	workspace:SetAttribute("HFB_PingOverride", nil)
	mute(true)
	task.wait(0.3)
end

-- ------------------------------------------------------------------ phase a: numbers (pure)
local function phaseA()
	local D = { -- m5-design.md 1.3
		easy = { 1.40, 2 }, fair = { 1.20, 1 }, hard = { 1.00, 1 }, veryHard = { 0.85, 1 }, brutal = { 0.70, 1 }, impossible = { 0.60, 1 },
	}
	for _, b in ipairs(F.BANDS) do
		local d = D[b.id]
		L.check(ctx, ("%s: WINDUP_S %.2f, GAP %d (design 1.3)"):format(b.id, d[1], d[2]), d ~= nil and near(K.WINDUP_S[b.id], d[1]) and K.GAP[b.id] == d[2], ("%s / %s"):format(s(K.WINDUP_S[b.id]), s(K.GAP[b.id])))
	end
	L.check(ctx, "keys: MODE counter, LEAD 0.35, OPEN_LEAD 1.0, grace 0.05 / 0.10, RESOLVE 0.45, COUNTER 1.5, HIT_BUSY 0.45, rebirth 0.02 cap 10, tutorial 2.0",
		K.MODE == "counter" and K.LEAD_S == 0.35 and K.OPEN_LEAD_S == 1.0 and K.EARLY_GRACE_S == 0.05 and K.LATE_GRACE_S == 0.10 and K.RESOLVE_S == 0.45
			and K.COUNTER_MULT == 1.5 and K.HIT_BUSY_S == 0.45 and K.WINDUP_REBIRTH == 0.02 and K.WINDUP_REBIRTH_CAP == 10 and K.TUTORIAL_WINDUP_S == 2.0)
	L.check(ctx, "SF1 lagAllow: clamp(ping + 0.10, 0.20, 0.35): ping 0 -> 0.20, 0.15 -> 0.25, 0.30 -> 0.35, 1.0 -> 0.35, NaN -> 0.20; window 5 s",
		near(F.lagAllow(0), 0.20) and near(F.lagAllow(0.15), 0.25) and near(F.lagAllow(0.30), 0.35) and near(F.lagAllow(1.0), 0.35) and near(F.lagAllow(0 / 0), 0.20) and K.LAG.PING_WINDOW_S == 5 and near(K.RESOLVE_S - K.LATE_GRACE_S, 0.35),
		("%s %s %s %s"):format(s(F.lagAllow(0)), s(F.lagAllow(0.15)), s(F.lagAllow(0.30)), s(F.lagAllow(1.0))))
	L.check(ctx, "TEAM CALLs: MOVE_MAX 1, STALL_LEAD_S = LEAD_S, SEND_AHEAD_S = LEAD_S", K.MOVE_MAX == 1 and K.STALL_LEAD_S == K.LEAD_S and K.SEND_AHEAD_S == K.LEAD_S)
	L.check(ctx, "rebirth factor: fair 1.20 / 1.32 / 1.44 / 1.44 at 0 / 5 / 10 / 15 rebirths (cap 10)",
		near(F.windupS("fair", 0), 1.2) and near(F.windupS("fair", 5), 1.32) and near(F.windupS("fair", 10), 1.44) and near(F.windupS("fair", 15), 1.44),
		("%s %s %s %s"):format(s(F.windupS("fair", 0)), s(F.windupS("fair", 5)), s(F.windupS("fair", 10)), s(F.windupS("fair", 15))))
	L.check(ctx, "harder with more boss Power: wind-ups shrink band by band", K.WINDUP_S.easy > K.WINDUP_S.fair and K.WINDUP_S.fair > K.WINDUP_S.hard and K.WINDUP_S.hard > K.WINDUP_S.veryHard and K.WINDUP_S.veryHard > K.WINDUP_S.brutal and K.WINDUP_S.brutal > K.WINDUP_S.impossible)
	-- D 1.4: the Speed level whose hold target T is below the wind-up (perfect counter with a reaction)
	local function speedFor(band, rb)
		local w = F.windupS(band, rb)
		for lv = 1, #P.HOLD_T do if P.T(lv) < w - 1e-9 then return lv end end
		return nil
	end
	local want0 = { easy = 1, fair = 1, hard = 2, veryHard = 4, brutal = 7, impossible = 8 }
	local want10 = { easy = 1, fair = 1, hard = 1, veryHard = 2, brutal = 5, impossible = 6 }
	local got0, got10, ok = {}, {}, true
	for _, b in ipairs(F.BANDS) do
		local a, c = speedFor(b.id, 0), speedFor(b.id, 10)
		table.insert(got0, b.id .. "=" .. s(a)); table.insert(got10, b.id .. "=" .. s(c))
		ok = ok and a == want0[b.id] and c == want10[b.id]
	end
	L.check(ctx, "Punch Speed for a perfect counter (D 1.4): 1, 1, 2, 4, 7, 8; with 10 rebirths 1, 1, 1, 2, 5, 6", ok, table.concat(got0, " ") .. " | " .. table.concat(got10, " "))
	-- 15 fps: the telegraph shows at most one frame late; a 0.30 s reaction rounded up to the next frame still lands
	local frame = 1 / 15
	local worst = frame + math.ceil(0.30 / frame) * frame
	local okF = true
	for _, b in ipairs(F.BANDS) do okF = okF and K.WINDUP_S[b.id] >= 9 * frame - 1e-9 and worst <= K.WINDUP_S[b.id] + K.LATE_GRACE_S end
	L.check(ctx, ("15 fps: every wind-up is >= 9 frames; the worst release (1 frame late + 0.30 s reaction on a frame = %.3f s) is inside every window"):format(worst), okF)
	L.check(ctx, "remote: Fight.Attack exists (s2c), Ids.ATTACK_STATES and HEART_WHY carry hit", pcall(Net.get, "Fight", "Attack") and table.find(L.Ids.HEART_WHY, "hit") ~= nil and #L.Ids.ATTACK_STATES == 4)
end

-- ------------------------------------------------------------------ phase b: the flow
local function phaseB()
	setup()
	local f, a1 = fresh(BP, "a Fair fight (Power = the boss's)")
	if not (f and a1) then endFight(f); return end
	local fid = f.fightId
	local W = F.windupS("fair", rebirths())
	L.check(ctx, ("the first slot is an attack: wind-up at start + OPEN_LEAD_S 1.0 (+/- 0.05), strike %.2f s later (fair x rebirth factor)"):format(W),
		f.band == "fair" and near(a1.windupAt - f.startedAt, K.OPEN_LEAD_S, 0.05) and near(a1.strikeAt - a1.windupAt, W, 1e-6), ("%.3f / %.3f"):format(a1.windupAt - f.startedAt, a1.strikeAt - a1.windupAt))
	L.check(ctx, "Fight.State started carries attackMode 'counter' and windupS (the fight's attack state)", f.attack.mode == "counter" and near(f.attack.windupS, W))
	L.check(ctx, ("Fight.Attack 'windup' goes out >= SEND_AHEAD_S (0.35) before windupAt (sent %.3f s ahead)"):format(a1.windupAt - a1.at), a1.windupAt - a1.at >= K.SEND_AHEAD_S - 0.02)
	local h0 = f.hearts
	-- a tap inside the wind-up counters
	waitUntil(a1.windupAt + 0.03)
	local dmg = Boosts.get(p, "damage")
	local r, _, sq = hold("fight", 0.05)
	task.wait(0.1)
	local bt = beats(fid, sq)
	L.check(ctx, ("a tap in the wind-up COUNTERS: Result counter, Attack 'countered', damage %s x 1 x 1.5 x boosts %s = %s, no heart"):format(s(BP), s(dmg), s(BP * 1.5 * dmg)),
		r and r.accepted and r.grade == "one" and r.counter == true and attackEntry(fid, 1, "countered") ~= nil and #bt == 1 and near(bt[1].damage, f.playerPower * 1.5 * dmg, 1e-6) and bt[1].counter == true and f.hearts == h0,
		order(fid))
	-- GAP 1: the next slot is free
	idle()
	task.wait(0.15)
	L.check(ctx, "GAP 1 (fair): the slot after a counter is free (no wind-up)", count(fid, "windup") == 1, order(fid))
	local r2, _, sq2 = hold("fight", 0.05)
	task.wait(0.1)
	local bt2 = beats(fid, sq2)
	L.check(ctx, "a tap on a free slot is a normal release: damage Power x boosts, no counter, no heart (taps never cost hearts)", r2 and r2.accepted and not r2.counter and #bt2 == 1 and near(bt2[1].damage, f.playerPower * dmg, 1e-6) and f.hearts == h0, order(fid))
	local be = Punch.state(p).busyEndRx
	local a2 = waitAttack(fid, 2, "windup", 2)
	L.check(ctx, "then the next slot is an attack: wind-up at that busy end + LEAD_S 0.35", a2 ~= nil and near(a2.windupAt - be, K.LEAD_S, 0.01), a2 and ("%.3f"):format(a2.windupAt - be))
	if not a2 then endFight(f); return end
	-- idle through it: hit
	local hit = waitAttack(fid, 2, "hit", math.max(0.5, a2.strikeAt + K.RESOLVE_S + 0.5 - now())) -- M5 G1: the windup entry is logged when the slot is scheduled (a busy time before windupAt), so W + 1 from it ran out before the strike
	task.wait(0.05)
	L.check(ctx, "an idle player is HIT at strikeAt + RESOLVE_S (+/- 0.05): Attack 'hit', one heart why 'hit'", hit ~= nil and near(hit.at - a2.strikeAt, K.RESOLVE_S, 0.05) and f.hearts == h0 - 1 and hearts(fid, "hit") == 1, (hit and ("%.3f"):format(hit.at - a2.strikeAt) or "-") .. " " .. order(fid))
	if not hit then endFight(f); return end
	-- after the hit: busy HIT_BUSY_S, a free slot (gap), no press -> the stall makes an attack (never a heart)
	local z = Punch.zoneFor(p, f)
	local a3 = waitAttack(fid, 3, "windup", 4)
	local wantAt = hit.at + K.HIT_BUSY_S + z.barEnd + F.STALL_SLACK_S + K.STALL_LEAD_S
	L.check(ctx, ("after the hit: busy 0.45, a free slot, a stall at barEnd + 0.5 -> an attack (wind-up %.2f s after the hit, +/- 0.06), no 'stall' heart"):format(wantAt - hit.at),
		a3 ~= nil and near(a3.windupAt, wantAt, 0.06) and hearts(fid, "stall") == 0 and hearts(fid) == 1, (a3 and ("%.3f"):format(a3.windupAt - hit.at) or "-") .. " " .. order(fid))
	if not a3 then endFight(f); return end
	-- a hold open through the strike is cancelled by it
	-- M5 G1: press 0.5 s before the strike (was windupAt + 0.3: with the stand-in's rebirths the wind-up is longer than the bar,
	-- so that hold reached its bar end and landed before the strike resolved: a punch, not a cancel)
	-- M5 G2: the un-countered strike resolves at strikeAt + RESOLVE_S (0.45 since W1-FIX); the hold must still be open then,
	-- so it starts no earlier than resolve - barEnd + 0.15 (a hold that reaches its bar end lands as a punch, not a cancel)
	waitUntil(math.max(a3.windupAt + 0.05, a3.strikeAt + K.RESOLVE_S - z.barEnd + 0.15, a3.strikeAt - 0.5))
	local hd = down("fight")
	local rc = resultFor(hd and hd.seq, a3.strikeAt - now() + 1)
	task.wait(0.05)
	L.check(ctx, "still holding when it strikes: Result 'cancelled' why 'hit' (no punch), one heart 'hit'",
		hd and hd.accepted and rc and not rc.accepted and rc.reason == "cancelled" and rc.why == "hit" and hearts(fid, "hit") == 2 and #beats(fid, hd.seq) == 0, (rc and (tostring(rc.reason) .. "/" .. tostring(rc.why)) or "-") .. " " .. order(fid))
	endFight(f)
	L.authority(ctx, 0, "phase b")
end

-- ------------------------------------------------------------------ phase c: the window on the server's clock
local function phaseC()
	setup()
	L.hook(ctx, "FightWindup", 1.0)
	local function counterRow(label, f, sq, expect)
		local rr = resultFor(sq, 2)
		task.wait(0.05)
		local fid = f.fightId
		local okC = if expect then (rr and rr.counter == true and attackEntry(fid, 1, "countered") ~= nil)
			else (attackEntry(fid, 1, "countered") == nil and waitAttack(fid, 1, "hit", 1.5) ~= nil and hearts(fid, "hit") == 1)
		L.check(ctx, label, okC == true, order(fid))
	end
	-- early edge
	local f, a = fresh(BP, "c1 early edge")
	if a then
		waitUntil(a.windupAt - 0.10)
		local hd = down("fight")
		local r = upAt(hd.seq, a.windupAt - 0.04, a.windupAt - 0.04)
		L.check(ctx, "HFB_FightWindup 1.0: strike = wind-up + 1.0", near(a.strikeAt - a.windupAt, 1.0, 1e-6))
		counterRow("released 0.04 s before the wind-up (inside EARLY_GRACE_S 0.05): counter", f, hd.seq, true)
	end
	endFight(f)
	-- late edge
	f, a = fresh(BP, "c2 late edge")
	if a then
		waitUntil(a.strikeAt - 0.2)
		local hd = down("fight")
		upAt(hd.seq, a.strikeAt + 0.09, a.strikeAt + 0.09)
		counterRow("released 0.09 s after the strike (inside LATE_GRACE_S 0.10): counter", f, hd.seq, true)
	end
	endFight(f)
	-- late by 0.11
	f, a = fresh(BP, "c3 late by 0.11")
	if a then
		waitUntil(a.strikeAt - 0.2)
		local hd = down("fight")
		upAt(hd.seq, a.strikeAt + 0.11, a.strikeAt + 0.11)
		counterRow("released 0.11 s after the strike: no counter, the strike lands (heart 'hit')", f, hd.seq, false)
	end
	endFight(f)
	-- stamped in time, received after RESOLVE_S
	f, a = fresh(BP, "c4 received after RESOLVE_S")
	if a then
		waitUntil(a.strikeAt - 0.2)
		local hd = down("fight")
		local nh0 = Punch.stats.noHold
		local rc = resultFor(hd.seq, 2) -- the strike's cancel
		upAt(hd.seq, a.strikeAt + K.RESOLVE_S + 0.06, a.strikeAt + 0.05) -- W1-FIX: was + 0.36 (RESOLVE_S 0.30)
		L.check(ctx, "an up stamped 0.05 s after the strike but received after strikeAt + RESOLVE_S: the hit stands (hold cancelled why 'hit', the up finds no hold)",
			rc and rc.reason == "cancelled" and rc.why == "hit" and hearts(f.fightId, "hit") == 1 and attackEntry(f.fightId, 1, "countered") == nil and Punch.stats.noHold == nh0 + 1, order(f.fightId))
	end
	endFight(f)
	-- lag 0.25: the whole window still counts
	f, a = fresh(BP, "c5 lag 0.25 s")
	if a then
		waitUntil(a.strikeAt - 0.3)
		L.hook(ctx, "PingOverride", 0.25) -- W5-FIX-A (SF1): an honest 250 ms client is measured near 250 ms
		local hd = down("fight", 0.25)
		upAt(hd.seq, a.strikeAt + 0.20, a.strikeAt - 0.05)
		counterRow("lag 0.25 s each way (measured ping 0.25, allow 0.35): released 0.05 s before the strike, received 0.20 s after it: counter (judged on the stamp)", f, hd.seq, true)
		workspace:SetAttribute("HFB_PingOverride", nil)
	end
	endFight(f)
	-- W5-FIX-A (SF1): c6 is the honest 300 ms row (was lag 0.35: at the 0.35 cap a frame of jitter now judges it on receipt,
	-- the doc's stated cost). Measured ping 0.30 -> allow clamp(0.40, 0.20, 0.35) = 0.35 > the 0.30 claimed lag
	f, a = fresh(BP, "c6 honest lag 0.30 s")
	if a then
		L.hook(ctx, "PingOverride", 0.30)
		waitUntil(a.strikeAt - 0.3)
		local hd = down("fight", 0.30)
		upAt(hd.seq, a.strikeAt + 0.25, a.strikeAt - 0.05)
		counterRow("SF1 honest 300 ms: lag 0.30 each way, measured ping 0.30: released 0.05 s before the strike (received +0.25): counter", f, hd.seq, true)
		workspace:SetAttribute("HFB_PingOverride", nil)
	end
	endFight(f)
	-- 15 fps at the shortest wind-up, no lag and 0.25 lag
	L.hook(ctx, "FightWindup", K.WINDUP_S.impossible)
	local frame = 1 / 15
	local tr = frame + math.ceil(0.30 / frame) * frame
	for _, lag in ipairs({ 0, 0.25 }) do
		f, a = fresh(BP, ("c7 15 fps, 0.60 s wind-up, lag %.2f"):format(lag))
		if a then
			if lag > 0 then L.hook(ctx, "PingOverride", lag) else workspace:SetAttribute("HFB_PingOverride", nil) end -- W5-FIX-A (SF1)
			waitUntil(a.windupAt + tr - 0.05 + lag)
			local hd = down("fight", lag)
			upAt(hd.seq, a.windupAt + tr + lag, a.windupAt + tr)
			counterRow(("15 fps worst case: telegraph 1 frame late + 0.30 s reaction on a frame boundary (release at wind-up + %.3f of 0.60), lag %.2f: counter"):format(tr, lag), f, hd.seq, true)
		end
		workspace:SetAttribute("HFB_PingOverride", nil)
		endFight(f)
	end
	-- an early release moves the attack once; then it is pinned and still counterable
	L.hook(ctx, "FightWindup", 1.0)
	-- M5 G2: start c8 idle. c7's lagged releases leave busyEndRx later than busyEndAt (receipt vs claimed clock); a press
	-- inside that window opens a hold at the claimed busy end and its up, before the receipt busy end, is 'busy' (no punch,
	-- so no move). RESOLVE_S 0.45 (W1-FIX) ends c7 later, which is when c8 started landing inside it.
	idle(0.05)
	f, a = fresh(BP, "c8 moved then pinned")
	if a then
		local fid = f.fightId
		local r1, hd1 = hold("fight", 0.05) -- at once: long before windupAt (start + 1.0)
		task.wait(0.05)
		local mv = attackEntry(fid, 1, "moved")
		local be = Punch.state(p).busyEndRx
		local a2 = waitAttack(fid, 2, "windup", 2)
		L.check(ctx, "a release before the wind-up is a normal release; the attack MOVES: 'moved', a new wind-up (seq 2) at the busy end + 0.35",
			r1 and r1.accepted and not r1.counter and mv ~= nil and a2 ~= nil and near(a2.windupAt - be, K.LEAD_S, 0.01), order(fid))
		if a2 then
			waitUntil(be + 0.02)
			local pin0 = Fight.stats.attacks.pinned
			local r2 = hold("fight", 0.05) -- before seq 2's wind-up again
			task.wait(0.05)
			L.check(ctx, "MOVE_MAX 1: a second early release does not move it (pinned, no seq 3), the wind-up stays", r2 and r2.accepted and Fight.stats.attacks.pinned == pin0 + 1 and attackEntry(fid, 2, "moved") == nil and count(fid, "windup") == 2, order(fid))
			idle()
			if now() < a2.strikeAt - 0.1 then
				local r3 = hold("fight", 0.05)
				task.wait(0.05)
				L.check(ctx, "the pinned attack is still counterable after the busy time", r3 and r3.counter == true and attackEntry(fid, 2, "countered") ~= nil, order(fid))
			else
				L.check(ctx, "the pinned attack is still counterable after the busy time", false, "busy ended after the strike")
			end
		end
	end
	endFight(f)
	L.authority(ctx, 0, "phase c")
end

-- ------------------------------------------------------------------ phase c2: forged clients
local function phaseC2()
	setup()
	L.hook(ctx, "FightWindup", 1.0)
	-- a stamp in the window, received before the window opened
	local f, a = fresh(BP, "f1 future stamp")
	if a then
		waitUntil(a.windupAt - 0.30)
		local hd = down("fight", -0.10) -- stamped 0.10 s ahead (inside TAP_TIME_FUTURE_S)
		local fu0 = Fight.stats.attacks.future
		local r = upAt(hd.seq, a.windupAt - 0.25, a.windupAt - 0.01) -- stamped 0.24 ahead: 0.14 more than the down
		task.wait(0.05)
		L.check(ctx, "forged: stamped inside the wind-up, received 0.25 s before it: no counter ('future'), and no move", r and r.accepted and not r.counter and Fight.stats.attacks.future == fu0 + 1 and attackEntry(f.fightId, 1, "moved") == nil and attackEntry(f.fightId, 1, "countered") == nil, order(f.fightId))
	end
	endFight(f)
	-- a stamp past HOLD_SLACK_S of the receipt: judged at receipt
	f, a = fresh(BP, "f2 stamp past the slack")
	if a then
		waitUntil(a.windupAt - 0.40)
		local hd = down("fight")
		local mm0 = Punch.stats.holdMismatch
		local r = upAt(hd.seq, a.windupAt - 0.20, a.windupAt + 0.02) -- 0.22 ahead
		task.wait(0.05)
		L.check(ctx, "forged: a stamp 0.22 s ahead of its receipt (past HOLD_SLACK_S): judged at the receipt (before the wind-up) -> moved, no counter", r and r.accepted and not r.counter and Punch.stats.holdMismatch == mm0 + 1 and attackEntry(f.fightId, 1, "moved") ~= nil, order(f.fightId))
	end
	endFight(f)
	-- the cheat ceiling: a backdate inside the slack
	f, a = fresh(BP, "f3 the ceiling")
	if a then
		waitUntil(a.strikeAt - 0.3)
		local hd = down("fight")
		upAt(hd.seq, a.strikeAt + 0.24, a.strikeAt + 0.10)
		local rr = resultFor(hd.seq, 1)
		L.check(ctx, "CEILING: let go 0.24 s after the strike, stamp backdated 0.14 s (inside HOLD_SLACK_S): counter (0.14 s past the honest deadline, never past strikeAt + RESOLVE_S)", rr and rr.counter == true, order(f.fightId))
	end
	endFight(f)
	f, a = fresh(BP, "f4 past the ceiling")
	if a then
		waitUntil(a.strikeAt - 0.3)
		local hd = down("fight")
		upAt(hd.seq, a.strikeAt + 0.27, a.strikeAt + 0.10)
		waitUntil(a.strikeAt + K.RESOLVE_S + 0.1) -- M5 G2: the hit resolves at strikeAt + RESOLVE_S (0.45), not 0.30
		L.check(ctx, "forged: let go 0.27 s after the strike, stamp backdated 0.17 s (past the slack): judged at the receipt, late -> hit", attackEntry(f.fightId, 1, "countered") == nil and hearts(f.fightId, "hit") == 1, order(f.fightId))
	end
	endFight(f)
	-- W5-FIX-A SF1 (audits/m5-exploit-review.md; requirements/m5-fight-rules-2.md row SF1 a): a 0 ms client that stamps EVERY edge
	-- rx - 0.35 (a steady forged lag: claimed hold = receipt hold, no mismatch). Measured ping 0 -> allow 0.20 < 0.35: judged on the
	-- receipt. Its up received at strikeAt + 0.30 is late (> + 0.10): no counter, the strike lands
	workspace:SetAttribute("HFB_PingOverride", nil)
	f, a = fresh(BP, "f4b SF1 forged steady lag")
	if a then
		local lj0 = Fight.stats.lagJudged
		waitUntil(a.strikeAt - 0.2)
		local hd = down("fight", 0.35)
		upAt(hd.seq, a.strikeAt + 0.30, a.strikeAt + 0.30 - 0.35)
		waitUntil(a.strikeAt + K.RESOLVE_S + 0.1)
		task.wait(0.05)
		L.check(ctx, "SF1 a: every edge stamped rx - 0.35 by a 0 ms client (measured 0, allow 0.20), let go received at strikeAt + 0.30: judged on the receipt -> hit, no counter",
			attackEntry(f.fightId, 1, "countered") == nil and hearts(f.fightId, "hit") == 1 and Fight.stats.lagJudged == lj0 + 1, order(f.fightId))
	end
	endFight(f)
	-- ... the same forged client inside the honest window still counters on its receipt (nobody loses a counter for a late stamp)
	f, a = fresh(BP, "f4c SF1 forged lag, in time")
	if a then
		waitUntil(a.strikeAt - 0.45)
		local hd = down("fight", 0.35)
		upAt(hd.seq, a.strikeAt - 0.10, a.strikeAt - 0.10 - 0.35)
		local rr = resultFor(hd.seq, 1)
		L.check(ctx, "SF1 a2: the forged-lag client letting go 0.10 s before the strike (receipt): judged on the receipt, still a counter", rr and rr.counter == true, order(f.fightId))
	end
	endFight(f)
	-- a NaN stamp
	f, a = fresh(BP, "f5 NaN stamp")
	if a then
		local z5 = Punch.zoneFor(p, f)
		waitUntil(math.max(a.windupAt + 0.1, a.strikeAt + K.RESOLVE_S - z5.barEnd + 0.15)) -- M5 G2: open until the resolve
		local hd = down("fight")
		local dr0 = Punch.stats.dropped
		Punch.huss(p, { seq = hd.seq, phase = "up", at = 0 / 0 })
		Punch.huss(p, { seq = hd.seq, phase = "up", at = math.huge })
		local rc = resultFor(hd.seq, 2)
		L.check(ctx, "forged: ups with a NaN / inf stamp are dropped; the hold stays open and the strike cancels it (why 'hit')", Punch.stats.dropped == dr0 + 2 and rc and rc.reason == "cancelled" and rc.why == "hit" and hearts(f.fightId, "hit") == 1, order(f.fightId))
	end
	endFight(f)
	-- a fight down with auto = true (no pass) never opens a hold
	f = startFight(BP)
	if f then
		local hd = down("fight", 0, { auto = true })
		L.check(ctx, "forged: an auto down in a fight is refused 'place' (no auto hold can open, so no free grade can counter)", hd and not hd.accepted and hd.reason == "place", hd and hd.reason)
	end
	endFight(f)
	L.authority(ctx, 0, "phase c2")
end

-- ------------------------------------------------------------------ phase d: every band live, the rebirth factor
local function phaseD()
	setup()
	local POW = { easy = BP * 2, fair = BP, hard = BP * 0.8, veryHard = BP * 0.56, brutal = BP * 0.4, impossible = BP * 0.2 } -- r 0.5 / 1 / 1.25 / 1.79 / 2.5 / 5
	for _, b in ipairs(F.BANDS) do
		local f, a = fresh(POW[b.id], b.id .. " fight (Power " .. s(POW[b.id]) .. " v " .. s(BP) .. ")")
		if a then
			local fid = f.fightId
			local W = F.windupS(b.id, rebirths())
			local okW = f.band == b.id and near(a.strikeAt - a.windupAt, W, 1e-6)
			waitUntil(a.windupAt + 0.03)
			local r = hold("fight", 0.05)
			local okFree = r and r.counter == true
			for _ = 1, K.GAP[b.id] do
				idle()
				task.wait(0.1)
				okFree = okFree and count(fid, "windup") == 1
				hold("fight", 0.05)
			end
			local be = Punch.state(p).busyEndRx
			local a2 = waitAttack(fid, 2, "windup", 2)
			L.check(ctx, ("%s: wind-up %.3f s, counter, %d free slot(s), then the attack at busy end + 0.35"):format(b.id, W, K.GAP[b.id]),
				okW and okFree and a2 ~= nil and near(a2.windupAt - be, K.LEAD_S, 0.01) and f.hearts == Boosts.get(p, "hearts"), order(fid))
		end
		endFight(f)
	end
	local rb0 = rebirths()
	L.hook(ctx, "SetRebirths", 10)
	table.insert(undo, function() workspace:SetAttribute("HFB_SetRebirths", rb0) end)
	L.waitFor(function() return rebirths() == 10 end, 2)
	local f, a = fresh(BP, "a Fair fight at 10 rebirths")
	if a then
		L.check(ctx, "rebirth a little easier: at 10 rebirths the Fair wind-up is 1.20 x 1.2 = 1.44 s", near(a.strikeAt - a.windupAt, 1.44, 1e-6) and near(f.attack.windupS, 1.44, 1e-6), s(a.strikeAt - a.windupAt))
	end
	endFight(f)
	L.hook(ctx, "SetRebirths", rb0)
	L.waitFor(function() return rebirths() == rb0 end, 2)
	L.check(ctx, "rebirths put back (" .. s(rb0) .. ")", rebirths() == rb0, rebirths())
	L.authority(ctx, 0, "phase d")
end

-- ------------------------------------------------------------------ phase e: auto, taps, brawler, tutorial, dodge, legacy
local function phaseE()
	setup()
	-- Auto Punch and Perfect Auto Punch never act in a fight
	for _, which in ipairs({ "auto", "perfect" }) do
		L.passesOff(ctx, if which == "perfect" then { pass_perfect_auto_punch = "on" } else { pass_auto_punch = "on" })
		if which == "perfect" then AutoPunch.perfectToggle(p, { on = true }) else AutoPunch.autoToggle(p, { on = true }) end
		task.wait(0.1)
		local f = startFight(BP)
		if f then
			local h1 = down("fight", 0, { auto = true })
			local h2 = down("bag", 0, { auto = true })
			local fi0 = AutoPunch.stats.fight
			local why = AutoPunch.refuse(p, "bag", now())
			L.check(ctx, which .. " auto in a fight: auto downs refused 'place' (fight and bag contexts); AutoPunch.refuse in a fight 'place'",
				h1 and not h1.accepted and h1.reason == "place" and h2 and not h2.accepted and h2.reason == "place" and why == "place" and AutoPunch.stats.fight == fi0 + 1, ("%s %s %s"):format(h1 and tostring(h1.reason) or "-", h2 and tostring(h2.reason) or "-", tostring(why)))
		end
		endFight(f)
		AutoPunch.autoToggle(p, { on = false }); AutoPunch.perfectToggle(p, { on = false })
	end
	L.passesOff(ctx)
	-- taps never cost a heart (Hard, where the M3 rule cost one)
	L.hook(ctx, "FightWindup", 1.0)
	local f, a = fresh(BP * 0.8, "a Hard fight (Power 0.8 x the boss) for taps")
	if a then
		local h0 = f.hearts
		waitUntil(a.windupAt + 0.03)
		hold("fight", 0.05)
		idle()
		hold("fight", 0.05)
		task.wait(0.4)
		L.check(ctx, "Hard: two taps (a counter and a free-slot tap) cost no heart (the one-huss heart is retired)", f.band == "hard" and f.hearts == h0 and hearts(f.fightId) == 0, order(f.fightId))
	end
	endFight(f)
	-- counter x brawler
	Boosts.register("fightback_check", function() return { damage = { mult = 1.5 } } end)
	table.insert(undo, function() Boosts.unregister("fightback_check") end)
	f, a = fresh(BP, "a Fair fight with a check damage provider x1.5 (as pet_brawler)")
	if a then
		local dmg = Boosts.get(p, "damage")
		waitUntil(a.windupAt + 0.03)
		local _, _, sq = hold("fight", 0.05)
		task.wait(0.1)
		local bt = beats(f.fightId, sq)
		L.check(ctx, ("counter x brawler: Power x 1 x 1.5 (counter) x %s (damage, incl. the x1.5 provider) = %s"):format(s(dmg), s(f.playerPower * 1.5 * dmg)), #bt == 1 and bt[1].counter and near(bt[1].damage, f.playerPower * 1.5 * dmg, 1e-6) and dmg >= 1.5 - 1e-9, order(f.fightId))
	end
	endFight(f)
	Boosts.unregister("fightback_check")
	-- tutorial override, and the hook outranks it
	workspace:SetAttribute("HFB_FightWindup", nil)
	local Tutorial = require(SSS.Systems.Tutorial)
	local orig = Tutorial.windupOverride
	Tutorial.windupOverride = function() return K.TUTORIAL_WINDUP_S end
	table.insert(undo, function() Tutorial.windupOverride = orig end)
	f, a = fresh(BP, "a fight with Tutorial.windupOverride = 2.0 (T6)")
	if a then L.check(ctx, "the tutorial's T6 wind-up: 2.0 s (Tutorial.windupOverride read at the slot)", near(a.strikeAt - a.windupAt, 2.0, 1e-6), s(a.strikeAt - a.windupAt)) end
	endFight(f)
	L.hook(ctx, "FightWindup", 0.9)
	f, a = fresh(BP, "the same with HFB_FightWindup 0.9")
	if a then L.check(ctx, "HFB_FightWindup outranks the tutorial override: 0.9 s", near(a.strikeAt - a.windupAt, 0.9, 1e-6), s(a.strikeAt - a.windupAt)) end
	endFight(f)
	Tutorial.windupOverride = orig
	-- dodge mode (D 1.8)
	override(K, "MODE", "dodge")
	L.hook(ctx, "FightWindup", 0.8)
	f, a = fresh(BP, "a dodge-mode fight")
	if a then
		local fid = f.fightId
		local h0 = f.hearts
		local d1 = waitAttack(fid, 1, "countered", 3) -- M5 G1: dodged resolves at windupAt (start + 1.0) + 0.8 + RESOLVE 0.3 = 2.1 s after the scheduling entry; 2 s was short
		L.check(ctx, "dodge mode: not holding at the strike = dodged ('countered', mode dodge), no heart", f.attack.mode == "dodge" and d1 ~= nil and f.hearts == h0, order(fid))
		-- GAP 1 then the next attack (stall makes it): hold through it
		local a2 = waitAttack(fid, 2, "windup", 4)
		if a2 then
			waitUntil(math.max(a2.windupAt + 0.05, a2.strikeAt - 0.25)) -- M5 G1: late enough that the bar (short at a high Speed level) is still open at strikeAt + 0.10
			local hd = down("fight")
			local rc = resultFor(hd and hd.seq, 2)
			L.check(ctx, "dodge mode: holding at the strike = hit (hold cancelled why 'hit', one heart)", rc and rc.reason == "cancelled" and rc.why == "hit" and hearts(fid, "hit") == 1, order(fid))
			local a3 = waitAttack(fid, 3, "windup", 4)
			if a3 then
				waitUntil(a3.windupAt + 0.05)
				local _, _, sq = hold("fight", 0.05)
				task.wait(0.1)
				local bt = beats(fid, sq)
				local d3 = waitAttack(fid, 3, "countered", 2)
				L.check(ctx, "dodge mode: a release in the wind-up = dodged at the strike, its damage has no bonus (x1)", d3 ~= nil and #bt == 1 and not bt[1].counter and near(bt[1].damage, f.playerPower * Boosts.get(p, "damage"), 1e-6), order(fid))
			end
		end
	end
	endFight(f)
	for i = #restore, 1, -1 do local r = restore[i]; if r[1] == K and r[2] == "MODE" then K.MODE = r[3] end end
	-- legacy: HFB_FightAttack false
	L.hook(ctx, "FightAttack", false)
	f = startFight(BP)
	if f then
		local fid = f.fightId
		local z = Punch.zoneFor(p, f)
		local got = L.waitFor(function() return hearts(fid) > 0 end, z.barEnd + 1.5)
		L.check(ctx, "HFB_FightAttack false: no attack state, no Fight.Attack, the M3 stall heart at barEnd + 0.5 (why 'stall')", f.attack == nil and count(fid) == 0 and got and hearts(fid, "stall") == 1, order(fid))
	end
	endFight(f)
	L.hook(ctx, "FightAttack", true)
	L.authority(ctx, 0, "phase e")
end

local ok, err = xpcall(function()
	if ARGS.phase == "b" then phaseB()
	elseif ARGS.phase == "c" then phaseC()
	elseif ARGS.phase == "c2" then phaseC2()
	elseif ARGS.phase == "d" then phaseD()
	elseif ARGS.phase == "e" then phaseE()
	else phaseA() end
end, debug.traceback)
if not ok then L.check(ctx, "the check ran without a script error", false, tostring(err):sub(1, 500)) end
pcall(function() local fx = Fight.get(p); if fx then Fight.finish(p, fx, "run") end end)
for i = #restore, 1, -1 do local r = restore[i]; r[1][r[2]] = r[3] end
for i = #undo, 1, -1 do pcall(undo[i]) end
pcall(function() AutoPunch.autoToggle(p, { on = false }); AutoPunch.perfectToggle(p, { on = false }) end)
if hussMute then hussMute:Disconnect(); hussMute = nil end
if ARGS.phase ~= nil and ARGS.phase ~= "a" then pcall(setPower, power0) end
for _, n in ipairs({ "FightAttack", "FightWindup", "PadFastBack", "SetRebirths", "NewcomerFights", "FightTimeS", "PingOverride" }) do workspace:SetAttribute("HFB_" .. n, nil) end
L.finish(ctx)
