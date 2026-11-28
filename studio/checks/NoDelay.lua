if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M1-16 (script) / M1-20 (run, look): no fight move delays the ring (build plan M1 exit check 6;
-- team/requirements/m1-core-loop-gate.md). PLAY MODE, one call: require(...TmpChecks.NoDelay)({ phase = "a" })
-- Misses and big husses back to back at Speed 10 (SetSpeed 10, AutoTap = "mix", AutoMix 40,30,30), the real client
-- fighting Chomp Frog at Power 20 (r = 1.25), fight after fight for about 45 s (PadFastBack 0; a win's carry is dropped by the
-- check; a loss waits out its knockdown and cooldown).
-- M3-03 (release huss, m3-contract.md E): AutoRelease = "mix" (AutoMix perfect,near,far,tap 40,30,20,10) replaces
-- AutoTap; the ring assertion becomes the server's: every accepted fight hold starts no later than the busy end before
-- it (Punch.Hold startAt vs the previous Result's busyUntil, +/- 35 ms when the press was queued), and every beat lands
-- on the queue within 35 ms however the boss moves. Needs M3-04's client.
-- M1 asserted: every fight ring after a burst or a miss starts 0.61 s after it (client ring log, +/- 35 ms), and every
-- BossMoves.play that lands on a running overlay cuts it at once (the check probe's BossMoves log: the overlay after
-- the call is the new move). The probe (HFB_CheckProbe = "moves") wraps the client's BossMoves.play.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Fight, Carry, Session = L.Fight, L.Carry, L.Session
local s = L.s

local ctx = L.begin("NoDelay", ARGS)
local p = ctx.p
local ringPart = workspace.Zones.Z1.Pads.Fixed.Ring
-- M3 gate fix (2026-11-28): the MCP stops a play call near 60 s, so the run is 30 s of play (was 45). To keep the same
-- sample (>= 10 fight releases, >= 4 hearts, >= 3 hitBig, >= 2 attacks) the check removes dead time between fights, not
-- what is measured: the pad cooldown after a loss or a run is overridden to PAD_COOLDOWN_S below (restored at the end;
-- the knockdown and its lastHeart move are untouched). The thresholds are unchanged.
local DURATION = tonumber(ARGS.seconds) or 30
local PAD_COOLDOWN_S = 0.3
local POWER = 20 -- r = 1.25 (hard, zone 60/150 ms); a win takes 2 threes or 4 twos; far and tap cost a heart (Q1)
L.rootY(ctx)

local cooldown0 = L.Config.Fight.PAD_COOLDOWN_S
local ok, err = xpcall(function()
	L.Config.Fight.PAD_COOLDOWN_S = PAD_COOLDOWN_S
	L.hook(ctx, "Wipe", true)
	task.wait(0.3)
	L.hook(ctx, "ReportBeats", true)
	L.hook(ctx, "SetSpeed", 10)
	L.hook(ctx, "PadFastBack", 0)
	task.wait(0.3)
	local r0 = #ctx.reports
	workspace:SetAttribute("HFB_CheckProbe", "moves")
	local armed = L.waitFor(function()
		for _, r in ipairs(L.reportsSince(ctx, r0, "probe")) do if r.data.done == "moves" then return true end end
	end, 4)
	L.check(ctx, "the probe wrapped BossMoves.play on the client", armed == true)
	L.hook(ctx, "AutoMix", "40,30,20,10")
	L.hook(ctx, "AutoRelease", "mix")
	-- the server's holds and results, in order (Punch.Hold / Punch.Result as the server sent them)
	local holds, lastBusy, plog0 = {}, nil, #L.Punch.stats.log
	local seenHold, seenRes = nil, nil
	table.insert(ctx.conns, game:GetService("RunService").Heartbeat:Connect(function()
		local h = L.Punch.stats.lastHold[p.UserId]
		if h and h ~= seenHold then
			seenHold = h
			if h.accepted and Fight.get(p) then table.insert(holds, { startAt = h.startAt, busyBefore = lastBusy }) end
		end
		local r = L.Punch.stats.lastResult[p.UserId]
		if r and r ~= seenRes then
			seenRes = r
			if r.busyUntil then lastBusy = r.busyUntil end
		end
	end))
	local flog0 = #Fight.stats.log
	local t0 = os.clock()
	local wins, losses, lastHearts = 0, 0, 0
	local trace, lastWhy = {}, "-"
	local readySince = nil
	while os.clock() - t0 < DURATION do
		if not Fight.get(p) then
			if Carry.get(p) then Carry.lose(p, "check") end
			local why = Fight.canStart(p, "z1_anchor")
			local w = tostring(why)
			if w ~= lastWhy then lastWhy = w; table.insert(trace, ("%.1f:%s"):format(os.clock() - t0, w)) end
		elseif lastWhy ~= "fight" then
			lastWhy = "fight"; table.insert(trace, ("%.1f:fight"):format(os.clock() - t0))
		end
		if not Fight.get(p) then
			local why = Fight.canStart(p, "z1_anchor")
			if why == "ring" or why == nil then
				Session.set(p, "power", POWER)
				L.tp(ctx, L.nearBoss(ctx, "z1_anchor", ringPart)) -- next to where the boss patrols now (M2-28)
			end
			-- 2026-11-28: the client's start press (TestClient, once a second in a ring) waited up to 16 s while the roam
			-- start routing (M3-F1/F5, in progress) changes; the fight's START is not what this check measures, so the
			-- server starts it once the player has stood startable for 0.5 s
			if why == nil then
				readySince = readySince or os.clock()
				if os.clock() - readySince >= 0.5 then
					Fight.begin(p, "z1_anchor")
					readySince = nil
				end
			else
				readySince = nil
			end
		end
		task.wait(0.25)
	end
	workspace:SetAttribute("HFB_AutoRelease", nil)
	-- M2-06: a fight still running here would lose by misses during the flush wait and its lastHeart report would
	-- land after the count (seen 2026-11-25, run 2); end it now so the counts cover the same fights.
	if Fight.get(p) then Fight.finish(p, Fight.get(p), "run") end
	task.wait(3.2) -- the last ring and moves reports (M1-20: probe flushes 14 a second, give it time)
	for i = flog0 + 1, #Fight.stats.log do
		local e = Fight.stats.log[i]
		if e.kind == "win" then wins += 1 elseif e.kind == "loss" then losses += 1 end
		if e.kind == "heart" and e.hearts == 0 then lastHearts += 1 end
	end
	L.note(ctx, ("server last-heart events %d for %d losses"):format(lastHearts, losses))
	L.note(ctx, "start-state trace (s:why): " .. table.concat(trace, " "):sub(1, 600))
	-- holds (M3): a queued press starts at the busy end; a fresh press no earlier than it
	local n, early, bursts, lateBeats = 0, {}, 0, {}
	for _, h in ipairs(holds) do
		if h.busyBefore then
			n += 1
			if h.startAt < h.busyBefore - 0.035 then table.insert(early, ("%.3f"):format(h.startAt - h.busyBefore)) end
		end
	end
	for i = plog0 + 1, #L.Punch.stats.log do
		local e = L.Punch.stats.log[i]
		if e.userId == p.UserId and e.context == "fight" then
			if e.n == 1 then bursts += 1 end
			if e.late > 0.035 then table.insert(lateBeats, ("%d:%.3f"):format(e.n, e.late)) end
		end
	end
	local misses = 0
	for i = flog0 + 1, #Fight.stats.log do local e = Fight.stats.log[i]; if e.kind == "heart" then misses += 1 end end
	L.note(ctx, ("fights won %d, lost %d; fight holds %d, releases %d, hearts lost %d"):format(wins, losses, #holds, bursts, misses))
	L.check(ctx, "enough mixed play: >= 10 fight releases and >= 4 hearts lost", bursts >= 10 and misses >= 4, ("%d/%d"):format(bursts, misses))
	L.check(ctx, "no fight hold starts before the busy end before it (+/- 35 ms)", n > 0 and #early == 0, #early > 0 and table.concat(early, ", ") or nil)
	L.check(ctx, "every fight beat applied on the queue within 35 ms of its due time (no move delays a punch)", bursts > 0 and #lateBeats == 0, #lateBeats > 0 and table.concat(lateBeats, ", ") or nil)
	-- moves
	local plays, cuts, badCuts, bigs, attacks, names = 0, 0, {}, 0, 0, {}
	for _, r in ipairs(L.reportsSince(ctx, r0, "probe")) do
		for _, m in ipairs(r.data.moves or {}) do
			plays += 1
			names[m[1]] = (names[m[1]] or 0) + 1
			if m[1] == "hitBig" then bigs += 1 elseif m[1] == "attack" then attacks += 1 end
			if m[2] and m[2] ~= false then
				cuts += 1
				if m[3] ~= m[1] then table.insert(badCuts, ("%s over %s -> %s"):format(m[1], tostring(m[2]), tostring(m[3]))) end
			end
		end
	end
	local nm = {}
	for k, v in pairs(names) do table.insert(nm, k .. "=" .. v) end
	table.sort(nm)
	L.note(ctx, ("BossMoves plays %d (%s); cuts %d"):format(plays, table.concat(nm, " "), cuts))
	L.check(ctx, "every last-heart loss played one lastHeart move (M1-20)", (names.lastHeart or 0) == lastHearts, ("lastHeart plays %d, last-heart events %d"):format(names.lastHeart or 0, lastHearts))
	L.check(ctx, "the boss reacted: hitBig and attack (Miss) moves played", bigs >= 3 and attacks >= 2, ("hitBig %d, attack %d"):format(bigs, attacks))
	L.check(ctx, "reactions still running were cut by the next result (>= 1 cut seen)", cuts >= 1, cuts)
	L.check(ctx, "every cut started the new move at once (overlay after the call = the new move)", #badCuts == 0, #badCuts > 0 and table.concat(badCuts, "; ") or nil)
	if Carry.get(p) then Carry.lose(p, "check") end
	if Fight.get(p) then Fight.finish(p, Fight.get(p), "run") end
end, debug.traceback)
if not ok then L.check(ctx, "the check ran without a script error", false, tostring(err):sub(1, 500)) end
L.Config.Fight.PAD_COOLDOWN_S = cooldown0
L.finish(ctx)
