if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Leaderboards (scripter-leaderboards 2026-12-01; team/verification/leaderboards.md). EDIT MODE, after a sync, holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/Leaderboards.lua")
-- STAND-IN STORES ONLY: profiles are stand-ins (user ids -9741..-9749, Config.Data.STORE_BASE "LeaderboardsCheck"); the boards use the
-- memory OrderedDataStore stand-in (Leaderboards._test.memory = true): no real OrderedDataStore, no Live store, the manager's profile is
-- never touched. Fake clock (_test.clockFn, shared with the playtime clock). Sets HFB_Flag_LEADERBOARDS, HFB_LbWeek, HFB_LbFake,
-- HFB_DailyDay and clears them.
--   A the contract (family, rate, passive, count), the flag and its gate entry, the week maths, the clamp
--   B flag off: nothing tracked, read, written or sent; the request refused
--   C time: playtime source follows the active clock (idle stops it), jumps clamped; connected source, stalled tick clamped
--   D power: the week's peak; a rebirth does not lower it; the store only rises (UpdateAsync max)
--   E cash: earned counts; Robux cash (a pack, the starter pack) never; spends never subtract; fractions carried
--   F a client cannot raise a score (no c2s that writes; the request only re-sends; cooldown 10 s)
--   G rejoin and server hop: increments, never a stale total; no double count
--   H names: unresolved (banned or deleted) -> the cached name or "", the list still builds
--   I week rollover while online: old week flushed, new week from 0, no carry; endsAt moves
--   J DataStore failure: the last list stays, deltas kept and retried, nothing lost beyond the failed flush
--   R the player's own rank: 11..100 from the fetched 100, beyond (100+) past it, none at 0; names only for the 10 shown
--   S bosses captured: a won fight carried off counts once per uid; loss, run, crate/spot/grants, other creature do not; Titan = 1;
--     flush and rejoin do not double count
--   K payload shape and size; LbFake hook; budget maths
-- Summary line: "Leaderboards summary: <n> PASS, <m> FAIL".
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s Leaderboards %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil and not ok) and (" | " .. tostring(detail)) or ""))
end
local function j(v)
	local ok, s = pcall(HttpService.JSONEncode, HttpService, v)
	return ok and s or tostring(v)
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then check(label .. " (errored)", false, err) end
end

local Config = require(RS.Shared.Config) :: any
local Net = require(RS.Shared.Net) :: any
local Session = require(SSS.Data.Session) :: any
local PR = require(SSS.Systems.PlaytimeRewards) :: any
local LB = require(SSS.Systems.Leaderboards) :: any
local ST = Session._test
local T = LB._test
local PT = PR._test
local C = Config.Leaderboards

local guard = workspace:GetAttribute("HFB_AgentGuard")
check("0a the AgentGuard is armed (the manager's profile cannot load)", type(guard) == "number" and guard > os.time(), guard)
check("0b Studio env and the seams exist", Config.Env == "Studio" and ST ~= nil and T ~= nil and type(T.join) == "function" and type(Session.onEarned) == "function")
if fail > 0 then
	print(("Leaderboards summary: %d PASS, %d FAIL (stopped: preconditions)"):format(pass, fail))
	error("Leaderboards: preconditions failed", 0)
end

local saved = { base = Config.Data.STORE_BASE, src = C.TIME_SOURCE }
Config.Data.STORE_BASE = "LeaderboardsCheck"
T.memory = true
for k in pairs(T.memStores) do T.memStores[k] = nil end
T.hook()
local ids, players = {}, {}
local function stand(id)
	if not table.find(ids, id) then table.insert(ids, id) end
	local p = Session.standIn(id)
	table.insert(players, p)
	return p
end
local clk = 5000
T.clockFn = function() return clk end
PT.clockFn = function() return clk end
local W = LB.weekId()
local function flag(v) workspace:SetAttribute("HFB_Flag_LEADERBOARDS", v) end
local function stored(board, week, uid) return (T.memStores[LB.storeName(board, week)] or {})["player_" .. uid] or 0 end
local function storeCount() local n = 0; for _, s in pairs(T.memStores) do for _ in pairs(s) do n += 1 end end; return n end
local function pend(p, b) return T.mem[p] and T.mem[p].bucket.pending[b] end

local ok, err = pcall(function()
	try("A", function()
		local fam = Net.FAMILIES.Leaderboards
		local n = 0
		for _ in pairs(fam or {}) do n += 1 end
		check("A1 the contract: family Leaderboards = { State } only (both, rate 1, passive: not playtime activity); FAMILY_COUNT 19",
			fam and n == 1 and fam.State.dir == "both" and Net.rateFor("Leaderboards", "State") == 1 and fam.State.passive == true and Net.FAMILY_COUNT == 19, n)
		local F = Config.Features
		check("A2 the flag LEADERBOARDS = { Studio = true, Live = true } (released on Live in the 2026-12-01 evening build, e62ec45) with a GATES entry; on in Studio", F.FLAGS.LEADERBOARDS and F.FLAGS.LEADERBOARDS.Studio == true and F.FLAGS.LEADERBOARDS.Live == true
			and F.GATES.LEADERBOARDS == "team/verification/leaderboards.md" and LB.enabled() == true and #F.audit(F.FLAGS, F.GATES) == 0)
		local e = LB.endsAt(W)
		local d = os.date("!*t", e)
		check("A3 the week: weekOf(Mon 1970-01-05) = 0, this week's end is a Monday 00:00 UTC within 7 days, the previous Monday is its start",
			LB.weekOf(345600) == 0 and LB.weekOf(345599) == -1 and d.wday == 2 and d.hour == 0 and d.min == 0 and e > os.time() and e - os.time() <= 7 * 86400 and LB.weekOf(e) == W + 1 and LB.weekOf(e - 1) == W, ("W=%d ends %s"):format(W, os.date("!%Y-%m-%d %H:%M", e)))
		check("A4 store names carry the env and the week: " .. LB.storeName("cash", W), LB.storeName("cash", W) == ("HFB_Studio_LB_cash_%d"):format(W))
		check("A5 values: floor, 0..2^53 (NaN 0, negative 0, 1e20 -> 2^53)", LB.clampValue(12.7) == 12 and LB.clampValue(0 / 0) == 0 and LB.clampValue(-5) == 0 and LB.clampValue(1e20) == 2 ^ 53 and LB.clampValue(math.huge) == 2 ^ 53)
	end)

	try("B", function()
		flag("off")
		local A = stand(-9741)
		T.join(A)
		Session.addCash(A, 500, false)
		Session.set(A, "power", 777)
		local r = T.request(A)
		local before = storeCount()
		T.refresh() -- (the loop would not run; called directly it still only reads)
		check("B1 flag off: join tracks nothing, earned cash and power are ignored, state() nil, the request refused, nothing written",
			T.mem[A] == nil and LB.state(A) == nil and r == false and T.lastState[A] == nil and storeCount() == before and before == 0, storeCount())
		flag(nil)
		ST.leave(A, "check")
	end)

	local A
	try("C", function()
		A = stand(-9742)
		-- the playtime clock (PLAYTIME_REWARDS on in Studio) drives the time board
		C.TIME_SOURCE = "playtime"
		PT.join(A)
		T.join(A)
		check("C0 join: tracked, a State was sent, week = this week, values 0", T.mem[A] ~= nil and T.lastState[A] ~= nil and T.lastState[A].weekId == W and LB.valueOf(A, "time") == 0)
		local function play(n, active)
			for _ = 1, math.floor(n / 5 + 0.5) do
				clk += 5
				if active then PT.touch(A) end
				PT.step(A)
				T.sample(A)
			end
		end
		T.sample(A) -- baseline
		play(60, true)
		local t1 = pend(A, "time")
		check("C1 60 s active on the playtime clock -> 60 s on the time board", math.abs(t1 - 60) < 0.01, t1)
		play(Config.PlaytimeRewards.IDLE_S + 120, false)
		local t2 = pend(A, "time")
		check(("C2 AFK: still for IDLE_S (%d s) + 120 s counts only the first %d s, then the board stops with the playtime clock"):format(Config.PlaytimeRewards.IDLE_S, Config.PlaytimeRewards.IDLE_S),
			math.abs(t2 - (60 + Config.PlaytimeRewards.IDLE_S)) < 0.01, t2)
		-- a jump in the playtime clock (a record swapped in with hours more, the hook) is clamped to one sample's worth
		PT.setSeconds(A, PR.secondsToday(A) + 3600)
		clk += 5
		T.sample(A)
		local jump = pend(A, "time") - t2
		check("C3 a 3600 s jump of the playtime clock adds at most (5 + 5) x 1.5 = 15 s", jump <= 15 and jump >= 0, jump)
		-- connected source: wall time, a stalled tick clamped to TICK_S x 1.5
		C.TIME_SOURCE = "connected"
		T.sample(A)
		local t3 = pend(A, "time")
		clk += 5
		T.sample(A)
		local t4 = pend(A, "time")
		clk += 500
		T.sample(A)
		local t5 = pend(A, "time")
		check("C4 connected source: 5 s -> +5; a 500 s stalled tick -> +7.5 at most", math.abs((t4 - t3) - 5) < 0.01 and t5 - t4 <= 7.5 + 1e-6, ("%.2f %.2f"):format(t4 - t3, t5 - t4))
		C.TIME_SOURCE = saved.src
	end)

	try("D", function()
		Session.set(A, "power", 1e6)
		check("D1 a Power change raises the week's peak at once (Session.onChanged)", T.mem[A].bucket.peak == 1e6 and LB.valueOf(A, "power") == 1e6, T.mem[A].bucket.peak)
		-- a rebirth: Power (and cash) back to the start
		Session.mutate(A, function(q) q.power = 0; q.cash = 0 end)
		T.sample(A)
		check("D2 a rebirth (Power 0) does not lower the board's power", LB.valueOf(A, "power") == 1e6 and T.mem[A].bucket.peak == 1e6)
		T.flush(A)
		check("D3 the flush stores the peak (UpdateAsync max) = 1e6", stored("power", W, -9742) == 1e6, stored("power", W, -9742))
		-- a stale server's lower peak never lowers the store
		local stale = { week = W, userId = -9742, pending = { time = 0, cash = 0 }, peak = 4e5, storedPower = 0 }
		T.flushBucket(stale, nil, 1)
		check("D4 a lower peak from another server leaves the store at 1e6 (max, never overwrite)", stored("power", W, -9742) == 1e6)
		local writes = T.calls.max
		T.flush(A)
		check("D5 no power write when the peak has not risen since the last write", T.calls.max == writes)
	end)

	try("E", function()
		local p0 = pend(A, "cash")
		Session.addCash(A, 1000, false)
		check("E1 earned cash (income, sells, rewards: ops.addCash earned) counts", pend(A, "cash") - p0 == 1000, pend(A, "cash") - p0)
		Session.addCash(A, 5000, true)
		check("E2 Robux cash (addCash bought = true, as a cash pack's receipt) does not count", pend(A, "cash") - p0 == 1000)
		Session.mutate(A, function(q) Session.ops.addCash(q, 2500, true) end, Session.claim("StarterPack"))
		check("E3 the starter pack's cash (ops.addCash bought = true in a claimed mutate) does not count", pend(A, "cash") - p0 == 1000)
		Session.spendCash(A, 7000)
		check("E4 a spend (which also lowers boughtCash) never subtracts or adds", pend(A, "cash") - p0 == 1000)
		Session.mutate(A, function(q) Session.ops.addCash(q, 250, false); Session.ops.addCash(q, 100, true) end, Session.claim("StarterPack"))
		check("E5 one mutate with 250 earned + 100 bought counts 250", pend(A, "cash") - p0 == 1250, pend(A, "cash") - p0)
		Session.addCash(A, 0.6, false)
		Session.addCash(A, 0.6, false)
		T.flush(A)
		check("E6 fractions carry: 1251.2 pending -> 1251 written, 0.2 kept", stored("cash", W, -9742) == 1251 and math.abs(pend(A, "cash") - 0.2) < 1e-6, ("%s %s"):format(stored("cash", W, -9742), pend(A, "cash")))
		Session.mutate(A, function(q) q.cash = 0; q.boughtCash = 0 end, Session.claim("StarterPack"))
		check("E7 a rebirth's cash reset subtracts nothing", stored("cash", W, -9742) == 1251 and math.abs(pend(A, "cash") - 0.2) < 1e-6)
	end)

	try("F", function()
		local before = j({ LB.valueOf(A, "time"), LB.valueOf(A, "power"), LB.valueOf(A, "cash") })
		clk += 20
		local r1 = T.request(A, { value = 1e15, board = "cash", top = { { userId = -9742, value = 1e15 } } })
		local r2 = T.request(A, {})
		clk += 10
		local r3 = T.request(A, {})
		local after = j({ LB.valueOf(A, "time"), LB.valueOf(A, "power"), LB.valueOf(A, "cash") })
		check("F1 the request only re-sends: a payload with values changes nothing; one answer per 10 s (2nd refused, 3rd after 10 s ok)",
			r1 == true and r2 == false and r3 == true and before == after, before .. " / " .. after)
		local writers = 0
		for name, s in pairs(Net.FAMILIES.Leaderboards) do
			if (s.dir == "c2s" or s.dir == "both") and name ~= "State" then writers += 1 end
		end
		check("F2 no c2s remote of the family can change a score (State is the only c2s and it never writes)", writers == 0)
	end)

	try("G", function()
		C.TIME_SOURCE = "connected"
		T.sample(A) -- takes up the clock moved by F (clamped), so the leave below counts exactly the next 5 s
		T.flush(A)
		local t0, c0 = stored("time", W, -9742), stored("cash", W, -9742)
		clk += 5
		T.sample(A)
		Session.addCash(A, 300, false)
		ST.leave(A, "check") -- leave: last sample, background flush (memory store: done now), memory forgotten
		local t1, c1 = stored("time", W, -9742), stored("cash", W, -9742)
		check("G1 leave flushes what was pending (time +5, cash +300 incl. the 0.2 carried) and forgets the player",
			T.mem[A] == nil and t1 - t0 == 5 and c1 - c0 == 300, ("%d %d"):format(t1 - t0, c1 - c0))
		-- rejoin (same or another server): the join reads the stored totals, counts only new play
		A = stand(-9742)
		T.join(A)
		check("G2 rejoin: the join read shows the stored totals; nothing pending; no double count", LB.valueOf(A, "time") == t1 and LB.valueOf(A, "cash") == c1 and pend(A, "time") == 0 and pend(A, "cash") == 0
			and LB.valueOf(A, "power") == 1e6, j({ LB.valueOf(A, "time"), LB.valueOf(A, "cash") }))
		clk += 5
		T.sample(A)
		T.flush(A)
		check("G3 after 5 s more the store has exactly +5", stored("time", W, -9742) == t1 + 5)
		-- two servers with the player in a row, the first one's flush late: both send deltas, the total is their sum
		local s1 = { week = W, userId = -9742, pending = { time = 30, cash = 40 }, peak = 0, storedPower = 0 }
		local s2 = { week = W, userId = -9742, pending = { time = 7, cash = 8 }, peak = 0, storedPower = 0 }
		T.flushBucket(s2, nil, 1)
		T.flushBucket(s1, nil, 1)
		check("G4 a server hop with a late flush: increments add up (+37 s, +48 cash), no stale total overwrites",
			stored("time", W, -9742) == t1 + 5 + 37 and stored("cash", W, -9742) == c1 + 48)
		C.TIME_SOURCE = saved.src
	end)

	try("H", function()
		-- top list with real-looking user ids (memory store): one resolves, one is "banned" (no answer), one cached from before
		local name = LB.storeName("power", W)
		T.memStores[name]["player_111"] = 5e6
		T.memStores[name]["player_222"] = 4e6
		T.memStores[name]["player_333"] = 3e6
		T.names[333] = { name = "OldName", at = clk }
		T.nameFn = function(need) local out = {}; for _, id in ipairs(need) do if id == 111 then out[id] = "Alpha" end end; return out end
		T.refresh()
		local top = T.tops.power
		local by = {}
		for _, r in ipairs(top) do by[r.userId] = r end
		check("H1 names: resolved -> display name; banned/deleted (no answer) -> \"\"; cached -> the cached name; the list builds in rank order",
			by[111] and by[111].name == "Alpha" and by[111].rank == 1 and by[222] and by[222].name == "" and by[333] and by[333].name == "OldName" and top[#top].rank == #top, j(top))
		T.nameFn = function() error("UserService down") end
		T.names[111].at = clk - C.NAME_CACHE_S - 1 -- stale: will be asked again
		T.refresh()
		by = {}
		for _, r in ipairs(T.tops.power) do by[r.userId] = r end
		check("H2 the name service failing: the list still builds, stale names fall back to the last known one", by[111] and by[111].name == "Alpha" and by[222].name == "")
		T.nameFn = nil
		T.names[111], T.names[222], T.names[333] = nil, nil, nil
		local s = LB.state(A)
		check("H3 you.rank only when in the fetched top: A (Power 1e6) is 4th on power; you.value 1e6", s.boards.power.you.rank == 4 and s.boards.power.you.value == 1e6, j(s.boards.power.you))
		T.memStores[name]["player_111"], T.memStores[name]["player_222"], T.memStores[name]["player_333"] = nil, nil, nil
	end)

	try("I", function()
		local tOld, cOld = stored("time", W, -9742), stored("cash", W, -9742)
		C.TIME_SOURCE = "connected"
		clk += 5
		T.sample(A)
		Session.addCash(A, 50, false)
		Session.set(A, "power", 2e5)
		workspace:SetAttribute("HFB_LbWeek", W + 1)
		T.tick() -- samples (+5 s to the old week), rolls over, spawns the old bucket's flush (memory: done)
		local s = LB.state(A)
		check("I1 week rollover while online: the old week's deltas went to the old week (+5 s +50 cash)", stored("time", W, -9742) == tOld + 5 and stored("cash", W, -9742) == cOld + 50,
			("%d %d"):format(stored("time", W, -9742) - tOld, stored("cash", W, -9742) - cOld))
		check("I2 the new week starts from nothing (time 0, cash 0, no carry), power = the Power held now (2e5, not last week's 1e6), weekId and endsAt move",
			T.mem[A].bucket.week == W + 1 and LB.valueOf(A, "time") == 0 and LB.valueOf(A, "cash") == 0 and LB.valueOf(A, "power") == 2e5 and s.weekId == W + 1 and s.endsAt == LB.endsAt(W) + 7 * 86400,
			j({ LB.valueOf(A, "time"), LB.valueOf(A, "cash"), LB.valueOf(A, "power"), s.weekId }))
		check("I3 the new week's lists are empty until fetched (the old week's never shown as this week's)", #s.boards.power.top == 0)
		clk += 5
		T.sample(A)
		T.flush(A)
		check("I4 new play lands in the new week's store only", stored("time", W + 1, -9742) == 5 and stored("time", W, -9742) == tOld + 5)
		workspace:SetAttribute("HFB_LbWeek", nil)
		T.tick() -- back to the real week (the check's own undo)
		C.TIME_SOURCE = saved.src
	end)

	try("J", function()
		C.TIME_SOURCE = "connected"
		T.refresh()
		local listBefore = j(T.tops.time)
		check("J0 a list to keep: time top has A", #T.tops.time >= 1, listBefore)
		T.failNext = 3
		T.refresh()
		check("J1 a failed fetch keeps the last cached list", j(T.tops.time) == listBefore)
		local w = LB.weekId()
		local before = stored("time", w, -9742)
		clk += 5
		T.sample(A)
		Session.addCash(A, 70, false)
		T.failNext = 10
		local okF = T.flush(A)
		check("J2 a failed flush keeps the deltas (time 5, cash 70 still pending)", okF == false and pend(A, "time") >= 5 and pend(A, "cash") >= 70)
		T.failNext = 0
		T.flush(A)
		check("J3 the next flush sends them: nothing lost", stored("time", w, -9742) == before + 5 and pend(A, "time") < 1 and pend(A, "cash") < 1)
		C.TIME_SOURCE = saved.src
	end)

	try("R", function()
		-- the player's own rank (the manager: "maybe at bottom it shows the rank of the player themselves"): top 100 fetched, 10 sent
		local w = LB.weekId()
		local name = LB.storeName("time", w)
		T.memStores[name] = T.memStores[name] or {}
		local st = T.memStores[name]
		for i = 1, 150 do st["player_" .. (500000 + i)] = 1000000 - i * 100 end
		local asked = 0
		T.nameFn = function(need) asked += #need; return {} end
		local key = "player_-9742"
		local function at(v) st[key] = v; T.refresh(); return LB.state(A).boards.time end
		local b = at(1000000 - 10 * 100 - 50) -- between rows 10 and 11
		check("R1 rank 11 (just outside the ten shown): you.rank 11, beyond false, top still 10 rows, names asked for the 10 shown only",
			b.you.rank == 11 and b.you.beyond == false and #b.top == 10 and asked <= 10 and T.fetched.time == 100, ("rank %s beyond %s top %d asked %d fetched %d"):format(tostring(b.you.rank), tostring(b.you.beyond), #b.top, asked, T.fetched.time))
		b = at(1000000 - 99 * 100 - 50) -- between rows 99 and 100
		check("R2 rank 100: you.rank 100, beyond false", b.you.rank == 100 and b.you.beyond == false, tostring(b.you.rank))
		b = at(1000000 - 120 * 100) -- would be about 121st
		check("R3 rank 101+: you.rank nil, beyond true (the board shows 100+); you.value is the live value (> 0)", b.you.rank == nil and b.you.beyond == true and b.you.value > 0, j(b.you))
		local B = stand(-9743)
		T.join(B)
		local bb = LB.state(B).boards.time
		check("R4 a value of 0: no rank, beyond false", bb.you.value == 0 and bb.you.rank == nil and bb.you.beyond == false, j(bb.you))
		ST.leave(B, "check")
		for i = 1, 150 do st["player_" .. (500000 + i)] = nil end
		b = at(5)
		local short = LB.state(A).boards.time
		check("R5 a short list (fewer than 100 rows): in it = its rank; beyond only after a full 100", short.you.rank == 1 and short.you.beyond == false, j(short.you))
		st[key] = nil
		T.refresh()
		short = LB.state(A).boards.time
		check("R6 not yet written (value > 0, absent from a short list): rank nil, beyond false until the next refresh", short.you.rank == nil and short.you.beyond == false and short.you.value > 0, j(short.you))
		T.nameFn = nil
	end)

	try("S", function()
		-- bosses captured this week (TEAM CALL LB-4): Fight.onEnd "win" + the boss on the head (Carry.get), one per carried uid
		C.TIME_SOURCE = "connected"
		local carry = nil
		T.carryGet = function(p) return if p == A then carry else nil end
		local w = LB.weekId()
		local b0 = LB.valueOf(A, "bosses")
		local f1 = { creatureId = "z1_t1" }
		carry = { state = "carrying", origin = "fight", creatureId = "z1_t1", uid = "-9742-901" }
		T.onFightEnd(A, f1, "win")
		check("S1 a won fight whose boss is on the head counts 1", LB.valueOf(A, "bosses") == b0 + 1, LB.valueOf(A, "bosses") - b0)
		T.onFightEnd(A, f1, "win")
		T.captureFrom(A, f1)
		check("S2 the same carried boss again (a second call, a re-grab after a drop) does not count again", LB.valueOf(A, "bosses") == b0 + 1)
		T.onFightEnd(A, { creatureId = "z1_t2" }, "loss")
		T.onFightEnd(A, { creatureId = "z1_t2" }, "run")
		check("S3 a lost or run-away fight counts nothing", LB.valueOf(A, "bosses") == b0 + 1)
		carry = { state = "carrying", origin = "crate", creatureId = "z1_t3", uid = "-9742-902" }
		T.onFightEnd(A, { creatureId = "z1_t3" }, "win")
		carry = { state = "carrying", origin = "fight", creatureId = "z2_t1", uid = "-9742-903" }
		T.onFightEnd(A, { creatureId = "z1_t4" }, "win")
		carry = nil
		T.onFightEnd(A, { creatureId = "z1_t5" }, "win")
		task.wait() -- the deferred second look finds nothing either
		check("S4 no count when the head holds a crate/spot/granted boss, another creature, or nothing (the carry was refused)", LB.valueOf(A, "bosses") == b0 + 1)
		carry = { state = "carrying", origin = "fight", creatureId = "z3_t2", uid = "-9742-904", variant = "titan" }
		T.onFightEnd(A, { creatureId = "z3_t2", variant = "titan" }, "win")
		check("S5 a Titan win counts as one", LB.valueOf(A, "bosses") == b0 + 2)
		carry = { state = "carrying", origin = "fight", creatureId = "z1_t1", uid = "-9742-905" }
		local f6 = { creatureId = "z1_t1" }
		local saved = carry
		carry = nil
		T.onFightEnd(A, f6, "win") -- the carry is not there yet ...
		carry = saved -- ... it lands before the deferred look
		task.wait()
		check("S6 the carry landing a moment after the win is still counted (one deferred look)", LB.valueOf(A, "bosses") == b0 + 3)
		local s0 = stored("bosses", w, -9742)
		T.flush(A)
		check("S7 the flush adds the captures to the week's bosses store (IncrementAsync of the delta)", stored("bosses", w, -9742) == s0 + 3 and pend(A, "bosses") == 0, stored("bosses", w, -9742))
		local wrote = T.calls.incr
		T.flush(A)
		check("S8 nothing new: no bosses write", T.calls.incr == wrote)
		-- rejoin: the store value is read, nothing pending, no double count
		ST.leave(A, "check")
		A = stand(-9742)
		T.join(A)
		check("S9 rejoin: bosses shows the stored total, nothing pending", LB.valueOf(A, "bosses") == s0 + 3 and pend(A, "bosses") == 0, LB.valueOf(A, "bosses"))
		T.carryGet = nil
		C.TIME_SOURCE = saved.src
	end)

	try("K", function()
		workspace:SetAttribute("HFB_LbFake", 10)
		T.refresh()
		local s = LB.state(A)
		local size = #j(s)
		local okRows = #C.BOARDS == 4 and #s.boards.time.top == 10 and #s.boards.power.top == 10 and #s.boards.cash.top == 10 and #s.boards.bosses.top == 10
		for _, b in ipairs(C.BOARDS) do
			for i, r in ipairs(s.boards[b].top) do
				if r.rank ~= i or typeof(r.userId) ~= "number" or typeof(r.name) ~= "string" or typeof(r.value) ~= "number" or r.value % 1 ~= 0 then okRows = false end
				if i > 1 and r.value > s.boards[b].top[i - 1].value then okRows = false end
			end
		end
		check(("K1 LbFake 10: four boards (time, power, cash, bosses), ten rows each, ranks 1..10, values whole and descending; payload %d bytes as JSON"):format(size), okRows and size < 4000, size)
		check("K2 the payload's keys: weekId, endsAt, boards.time/power/cash, each { top, you = { value } }", typeof(s.weekId) == "number" and typeof(s.endsAt) == "number"
			and s.boards.time.you and typeof(s.boards.cash.you.value) == "number" and s.boards.power.you.rank == nil and typeof(s.boards.power.you.beyond) == "boolean")
		workspace:SetAttribute("HFB_LbFake", nil)
		T.refresh()
		check("K3 LbFake cleared: the real lists are back", #T.tops.power >= 1 and T.tops.power[1].userId == -9742)
		-- budget maths (per server, defaults): ordered writes 30 + 5 x players / min; lists 5 + 2 x players / min
		local P = 8
		local writeBudget, listBudget, readBudget = 30 + 5 * P, 5 + 2 * P, 60 + 40 * P
		local nB = #C.BOARDS -- 4 writes per player per flush at most (time, cash, bosses increments; power only when its peak rose)
		local writesFlush = P * nB * 60 / C.FLUSH_S
		local writesChurn = P * nB -- every player leaving (and a new one joining) in the same minute
		local lists = nB * 60 / C.REFRESH_S
		local reads = P * nB
		local one = nB * 60 / C.FLUSH_S + nB
		check(("K4 budget at %d players, %d boards, FLUSH_S %d: writes %.1f + %d = %.1f <= %d, lists %.1f <= %d, join reads %d <= %d per minute; with 1 player %.1f <= %d writes, %.1f <= %d lists"):format(
			P, nB, C.FLUSH_S, writesFlush, writesChurn, writesFlush + writesChurn, writeBudget, lists, listBudget, reads, readBudget, one, 30 + 5, lists, 5 + 2),
			writesFlush + writesChurn <= writeBudget and lists <= listBudget and reads <= readBudget and one <= 35 and lists <= 7)
		check("K5 the live budget call answers (GetRequestBudgetForRequestType for ordered writes)", typeof(T.budget("write")) == "number", T.budget("write"))
	end)
	ST.leave(A, "check")
end)
if not ok then check("the check ran to the end", false, tostring(err)) end

-- cleanup (always)
T.clockFn = nil
PT.clockFn = nil
T.failNext = 0
T.nameFn = nil
C.TIME_SOURCE = saved.src
for _, p in ipairs(players) do pcall(T.leave, p); pcall(PT.forget, p) end
for _, p in ipairs(players) do if ST.session(p) then pcall(ST.leave, p, "check") end end
for k in pairs(T.memStores) do T.memStores[k] = nil end
T.memory = false
workspace:SetAttribute("HFB_Flag_LEADERBOARDS", nil)
workspace:SetAttribute("HFB_LbWeek", nil)
workspace:SetAttribute("HFB_LbFake", nil)
workspace:SetAttribute("HFB_DailyDay", nil)
local okClean = Config.Data.STORE_BASE == "LeaderboardsCheck"
for _, id in ipairs(ids) do
	pcall(ST.rawRemove, id)
	local okR, okRead, r = pcall(ST.rawRead, id)
	if not okR or not okRead or r ~= nil then okClean = false end
end
Config.Data.STORE_BASE = saved.base
check("Z1 cleanup: stand-in keys removed, STORE_BASE back, memory boards emptied, hooks cleared, the fake clocks gone",
	okClean and Config.Data.STORE_BASE == saved.base and next(T.memStores) == nil and T.clockFn == nil and workspace:GetAttribute("HFB_LbWeek") == nil
	and workspace:GetAttribute("HFB_Flag_LEADERBOARDS") == nil)
print(("Leaderboards summary: %d PASS, %d FAIL"):format(pass, fail))
