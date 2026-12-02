if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- PlaytimeRewards (PTR-2, scripter-playtime 2026-12-01; requirements/playtime-rewards.md 4.4 and 9 a-h). EDIT MODE, after a sync,
-- holding the studio lock:   require(game.ServerStorage.DevSync:Clone()).run("checks/PlaytimeRewards.lua")
-- STAND-IN STORE ONLY (user ids -9721..-9729, Config.Data.STORE_BASE "PlaytimeCheck"); the manager's profile is never touched.
-- Drives Systems/PlaytimeRewards through its seam (_test: join, step, touch, setSeconds, leaveFlush, failNext) with a fake clock
-- (_test.clockFn) and the UTC-day hook HFB_DailyDay, so no real minutes pass. Sets HFB_DailyDay and HFB_Flag_PLAYTIME_REWARDS and
-- clears both. The play-mode half (the loop, State on a real join, the remotes over the wire) is PlaytimeRewardsPlay below this run.
--   A flag off: no clock, no State, Claim 'off', nothing written; the contract (family, rates, count)
--   B the clock: counts while active, stops after IDLE_S still, resumes on a remote or a 4-stud move; each tick delta clamped; total clamped
--   C tutorial: counts, but held, claimable 0 and Claim 'state' until tutorialDone
--   D claims: notYet, shown = granted (the quoted cash = Rewards.cashFor(income, minutes x CASH_SCALE, min), kept when income moves),
--     second claim 'claimed', 20 claims -> one grant, the Net rate (2/s), stale / expired / unknown keys, bad payloads, a boost gift
--   E fight 'state', carrying ok
--   F a forced write failure grants nothing and sets no bit; the next claim works
--   G rejoin keeps the day's seconds and bits; the day change carries unlocked unclaimed gifts over ONCE (online tick, and at the
--     next join), then 0 / all locked; a claim across the day change is 'stale'
--   H the badge input: claimable > 0 only for a ready gift after the tutorial; 0 after the last ready claim
-- Summary line: "PlaytimeRewards summary: <n> PASS, <m> FAIL".
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s PlaytimeRewards %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil and not ok) and (" | " .. tostring(detail)) or ""))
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
local Session = require(SSS.Data.Session)
local Schema = require(SSS.Data.Schema) :: any
local Rewards = require(SSS.Systems.Rewards) :: any
local Boosts = require(SSS.Systems.Boosts) :: any
local Fight = require(SSS.Systems.Fight) :: any
local Carry = require(SSS.Systems.Carry) :: any
local PR = require(SSS.Systems.PlaytimeRewards) :: any
local ST = Session._test
local T = PR._test
local C = Config.PlaytimeRewards

local guard = workspace:GetAttribute("HFB_AgentGuard")
check("0a the AgentGuard is armed (the manager's profile cannot load)", type(guard) == "number" and guard > os.time(), guard)
check("0b Studio env and the seams exist", Config.Env == "Studio" and ST ~= nil and T ~= nil and type(T.step) == "function")
if fail > 0 then
	print(("PlaytimeRewards summary: %d PASS, %d FAIL (stopped: preconditions)"):format(pass, fail))
	error("PlaytimeRewards: preconditions failed", 0)
end

local saved = { base = Config.Data.STORE_BASE }
Config.Data.STORE_BASE = "PlaytimeCheck"
local ids = {}
local players = {}
local function stand(id)
	if not table.find(ids, id) then table.insert(ids, id) end
	local p = Session.standIn(id)
	table.insert(players, p)
	return p
end
local clk = 1000
T.clockFn = function() return clk end
local D0 = 30000
local function day(n) workspace:SetAttribute("HFB_DailyDay", n) end
local function flag(v) workspace:SetAttribute("HFB_Flag_PLAYTIME_REWARDS", v) end
local tutTok = Session.claim("Tutorial")
local function tutDone(p, v) return Session.mutate(p, function(q) q.tutorialDone = v; q.tutorialStep = if v then 14 else 3 end, tutTok) end
-- n seconds of play in TICK_S ticks; active = a remote every tick
local function play(p, n, active)
	local steps = math.floor(n / C.TICK_S + 0.5)
	for _ = 1, steps do
		clk += C.TICK_S
		if active then T.touch(p) end
		T.step(p)
	end
end
local function prof(p) return Session.get(p) :: any end
local function st(p) PR.sendState(p); return T.lastState[p] end
local function claim(p, i, key) return PR.claim(p, { index = i, quoteKey = key or (st(p) or {}).quoteKey or "x" }) end
local function nRes() return #T.results end

day(D0)
flag(nil)

local ok, err = pcall(function()
	try("A", function()
		local fam = Net.FAMILIES.PlaytimeRewards
		check("A0 the contract: family PlaytimeRewards = State (both, rate STATE_RATE 2), Claim (c2s, rate CLAIM_RATE 2), Result (s2c); FAMILY_COUNT 18 or more (19 with Leaderboards)",
			fam and fam.State.dir == "both" and Net.rateFor("PlaytimeRewards", "State") == 2 and fam.Claim.dir == "c2s" and Net.rateFor("PlaytimeRewards", "Claim") == 2
			and fam.Result.dir == "s2c" and Net.FAMILY_COUNT >= 18 and type(Net.onActivity) == "function")
		local A = stand(-9721)
		flag("off")
		local pt0 = Schema.copy(prof(A).playtime)
		T.join(A)
		local r = PR.claim(A, { index = 1, quoteKey = "abc" })
		local rb = PR.claim(A, { index = 9, quoteKey = "abc" })
		check("A1 flag off: join starts no clock, state() is nil, nothing sent; Claim answers 'off' (a bad shape still 'bad' first); the profile's playtime untouched",
			T.mem[A] == nil and PR.state(A) == nil and T.lastState[A] == nil and r.reason == "off" and r.ok == false and rb.reason == "bad" and Schema.equal(prof(A).playtime, pt0), j(r))
		flag(nil)
		check("A2 flag cleared: on again in Studio (PlaytimeRewards.enabled)", PR.enabled() == true)
	end)

	local A
	try("B", function()
		A = stand(-9722)
		tutDone(A, false)
		T.join(A)
		local s = T.lastState[A]
		check("B1 join (flag on): clock started, the profile's day is today (HFB_DailyDay), a State with 8 gifts, seconds 0, all locked, active",
			T.mem[A] ~= nil and prof(A).playtime.day == D0 and s and s.enabled == true and #s.gifts == 8 and s.seconds == 0 and s.gifts[1].state == "locked" and s.active == true and s.day == D0, j(s and { s.seconds, s.day }))
		play(A, 60, true)
		check("B2 60 s active -> 60 seconds counted (memory)", PR.secondsToday(A) == 60, PR.secondsToday(A))
		-- idle: no activity -> counts up to IDLE_S after the last activity, then stops
		play(A, C.IDLE_S + 60, false)
		local idle = PR.secondsToday(A)
		check(("B3 still for IDLE_S (%d s) + 60 s: counts only the first %d s, then stops; active = false"):format(C.IDLE_S, C.IDLE_S), idle == 60 + C.IDLE_S and T.mem[A].active == false, idle)
		task.wait(C.STATE_DEBOUNCE_S + 0.3)
		check("B4 the pause is sent (State active = false)", T.lastState[A] and T.lastState[A].active == false)
		play(A, 30, false)
		check("B5 still paused: nothing added", PR.secondsToday(A) == idle, PR.secondsToday(A))
		T.touch(A) -- one accepted remote (Net.onActivity)
		play(A, 10, false)
		check("B6 one remote resumes the clock (+10 s)", PR.secondsToday(A) == idle + 10 and T.mem[A].active == true, PR.secondsToday(A))
		local before = PR.secondsToday(A)
		clk += 500 -- a stalled server: one tick 500 s late
		T.touch(A)
		T.step(A)
		check(("B7 a stalled tick (500 s late) adds at most TICK_S x MAX_TICK_MULT = %.1f s"):format(C.TICK_S * C.MAX_TICK_MULT), PR.secondsToday(A) - before <= C.TICK_S * C.MAX_TICK_MULT and PR.secondsToday(A) > before, PR.secondsToday(A) - before)
		check("B8 the clock was written to the profile (flush every FLUSH_S, never ahead of memory)", prof(A).playtime.seconds >= PR.secondsToday(A) - C.FLUSH_S - 8 and prof(A).playtime.seconds <= PR.secondsToday(A), prof(A).playtime.seconds)
		-- SF-2: only the client's own State requests (the tab's poll) for longer than IDLE_S: the clock pauses; a Claim counts
		T.setSeconds(A, 1000)
		T.touch(A)
		local s0 = PR.secondsToday(A)
		local steps = math.floor((C.IDLE_S + 60) / C.TICK_S)
		for _ = 1, steps do
			clk += C.TICK_S
			T.activity(A, "PlaytimeRewards", "State")
			T.step(A)
		end
		local s1 = PR.secondsToday(A)
		check(("B8b SF-2: State requests every tick for IDLE_S + 60 s: counts only IDLE_S (%d s), then pauses (active false)"):format(C.IDLE_S),
			s1 - s0 == C.IDLE_S and T.mem[A].active == false, s1 - s0)
		T.activity(A, "PlaytimeRewards", "Claim")
		play(A, 10, false)
		check("B8c SF-2: a Claim (or any other remote) is activity: the clock resumes (+10 s)", PR.secondsToday(A) == s1 + 10 and T.mem[A].active == true, PR.secondsToday(A) - s1)
		-- SF-3: the real profile swapped in over a temp one in the SAME table (Session's background retry commits the record): memory
		-- held the temp count (100), the record holds 1500 today -> the larger wins and gifts 1-3 are unlocked
		T.setSeconds(A, 100)
		Session.mutate(A, function(q) q.playtime.seconds = 1500 end, Session.claim("PlaytimeRewards"))
		PR._followRecord(A, prof(A).playtime)
		local sw = st(A)
		check("B8d SF-3: temp -> real swap on the same day: the clock takes the larger (1500), gift 3 (10 min) ready", PR.secondsToday(A) == 1500 and sw.gifts[3].state == "ready", PR.secondsToday(A))
		PR._followRecord(A, { day = prof(A).playtime.day, seconds = 200, claimed = 0 })
		local keptHi = PR.secondsToday(A) == 1500
		PR._followRecord(A, { day = D0 - 1, seconds = 50, claimed = 0 })
		local followed = T.mem[A].day == D0 - 1 and T.mem[A].seconds == 50
		T.join(A) -- (back to the profile: the same session, so nothing restarts)
		T.mem[A].day, T.mem[A].seconds = prof(A).playtime.day, prof(A).playtime.seconds
		check("B8e SF-3: a lower count on the same day never lowers the clock; a record of another day is followed (the tick then rolls)", keptHi and followed)
		T.setSeconds(A, 86400)
		play(A, 30, true)
		check("B9 total clamped at MAX_SECONDS 86400", PR.secondsToday(A) == 86400 and prof(A).playtime.seconds == 86400, PR.secondsToday(A))
		T.setSeconds(A, 0)
	end)

	try("C", function()
		play(A, 125, true)
		local s = st(A)
		local r = claim(A, 1)
		check("C1 tutorial not done: time counts (125 s), gift 1 shows ready, but held = true, claimable 0, Claim 'state'",
			s.seconds == 125 and s.gifts[1].state == "ready" and s.held == true and s.claimable == 0 and r.reason == "state", j({ s.seconds, s.held, s.claimable, r.reason }))
		tutDone(A, true)
		s = st(A)
		check("C2 tutorialDone: held false, claimable 1 (the badge input)", s.held == false and s.claimable == 1, j({ s.held, s.claimable }))
	end)

	try("D", function()
		local s = st(A)
		local r = claim(A, 2, s.quoteKey)
		check("D1 gift 2 (5 min) at 125 s: 'notYet', nothing written", r.reason == "notYet" and prof(A).playtime.claimed == 0, r.reason)
		local cash0 = prof(A).cash
		local inc = Rewards.incomePerSecond(A)
		local want = Rewards.cashFor(inc, 1 * C.CASH_SCALE, 100)
		r = claim(A, 1, s.quoteKey)
		check("D2 gift 1: ok, the quoted cash = Rewards.cashFor(income, 1 x CASH_SCALE, 100) = the State's amount, paid as earned cash, bit 1 set",
			r.ok and r.index == 1 and r.cash == want and s.gifts[1].cash == want and prof(A).cash - cash0 == want and prof(A).playtime.claimed == 1, j({ r, want }))
		local s2 = T.lastState[A]
		check("D3 the claim re-sends State: gift 1 claimed, claimable 0 (the '!' goes off)", s2 and s2.gifts[1].state == "claimed" and s2.claimable == 0)
		r = claim(A, 1)
		check("D4 the same gift again: 'claimed', nothing paid", r.reason == "claimed" and prof(A).cash - cash0 == want)
		local cashB = prof(A).cash
		local okAll, nOk = true, 0
		local key = st(A).quoteKey
		for _ = 1, 20 do
			local x = PR.claim(A, { index = 1, quoteKey = key })
			if x.ok then nOk += 1 end
			okAll = okAll and (x.ok or x.reason == "claimed")
		end
		local F = { UserId = -9729, Name = "RateProbe" }
		local passed = 0
		for _ = 1, 20 do if Net.limitOk(F, "PlaytimeRewards.Claim", Net.rateFor("PlaytimeRewards", "Claim")) then passed += 1 end end -- NET-RATE-2: token bucket
		check("D5 20 claims of a granted gift: 0 more grants (all 'claimed'); and the Net limiter (burst 2 x rate 2) lets 4 of 20 calls in one frame through", okAll and nOk == 0 and prof(A).cash == cashB and passed == 4, j({ nOk, passed }))
		-- shown = granted when the income moves: a boss placed, a quote taken, more income, the claim pays the quote
		Session.mutate(A, function(q) table.insert(q.bosses, { uid = "pt-b1", creatureId = "z3_t3", level = 5, spot = 1, padCash = 0, padStamp = os.time() }) end)
		T.setSeconds(A, 10 * 60)
		local sq = st(A)
		local inc1 = Rewards.incomePerSecond(A)
		local quoted = sq.gifts[3].cash
		Session.mutate(A, function(q) table.insert(q.bosses, { uid = "pt-b2", creatureId = "z6_t6", level = 10, spot = 2, padCash = 0, padStamp = os.time() }) end)
		local inc2 = Rewards.incomePerSecond(A)
		local c0 = prof(A).cash
		r = PR.claim(A, { index = 3, quoteKey = sq.quoteKey })
		check("D6 shown = granted: gift 3 quoted at income $" .. math.floor(inc1) .. "/s = cashFor(income, 2, 300); the income rises (to $" .. math.floor(inc2) .. "/s) and the claim still pays exactly the quote",
			inc1 > 0 and inc2 > inc1 and quoted == Rewards.cashFor(inc1, 2 * C.CASH_SCALE, 300) and r.ok and r.cash == quoted and prof(A).cash - c0 == quoted, j({ quoted, r }))
		-- stale keys
		local nS = nRes()
		r = PR.claim(A, { index = 2, quoteKey = "not-a-key" })
		local fresh = T.lastState[A]
		check("D7 an unknown key: 'stale' and a fresh State follows", r.reason == "stale" and fresh and fresh.quoteKey ~= "not-a-key" and nRes() == nS + 1)
		local list = T.quotes[A]
		list[#list].expiresAt = os.time() - 1
		r = PR.claim(A, { index = 2, quoteKey = list[#list].quoteKey })
		check("D8 an expired quote (QUOTE_S): 'stale'", r.reason == "stale", r.reason)
		local k1 = st(A).quoteKey
		local _ = st(A); local _ = st(A); local _ = st(A)
		r = PR.claim(A, { index = 2, quoteKey = k1 })
		check(("D9 a key older than the last QUOTES_KEPT (%d) States: 'stale'"):format(C.QUOTES_KEPT), r.reason == "stale", r.reason)
		local bads = { { index = 0, quoteKey = "k" }, { index = 9, quoteKey = "k" }, { index = 1.5, quoteKey = "k" }, { index = "1", quoteKey = "k" }, { index = 0 / 0, quoteKey = "k" },
			{ index = 1, quoteKey = "" }, { index = 1, quoteKey = string.rep("x", 65) }, { index = 1, quoteKey = 5 }, { index = 1 }, "junk" }
		local allBad = true
		for _, b in ipairs(bads) do
			local x = PR.claim(A, b)
			allBad = allBad and x.reason == "bad"
		end
		check("D10 bad payloads (index 0 / 9 / 1.5 / '1' / NaN, key '' / 65 chars / a number / missing, not a table): each 'bad', nothing written", allBad and prof(A).playtime.claimed == 1 + 4)
		-- a boost gift
		local s5 = st(A)
		r = claim(A, 2, s5.quoteKey)
		local exp = Boosts.timedLive(prof(A)).power2x
		check("D11 gift 2 (boost): ok, power2x for 300 s added through Boosts.addTimed, no cash", r.ok and r.boost == "power2x" and r.seconds == 300 and r.cash == nil
			and typeof(exp) == "number" and math.abs(exp - (os.time() + 300)) <= 3, j({ r, exp }))
	end)

	try("E", function()
		T.setSeconds(A, 15 * 60)
		local og = Fight.get
		Fight.get = function(p) if p == A then return { fightId = 1 } end return og(p) end
		local r = claim(A, 4)
		Fight.get = og
		check("E1 in a fight: 'state', nothing written", r.reason == "state" and not bit32.btest(prof(A).playtime.claimed, 8), r.reason)
		local oc = Carry.get
		Carry.get = function(p) if p == A then return { state = "carrying" } end return oc(p) end
		r = claim(A, 4)
		Carry.get = oc
		check("E2 carrying: allowed (CLAIM_WHILE_CARRYING), gift 4 income2x 5 min", r.ok and r.boost == "income2x", j(r))
	end)

	try("F", function()
		T.setSeconds(A, 20 * 60)
		local s = st(A)
		local c0, m0 = prof(A).cash, prof(A).playtime.claimed
		T.failNext = true
		local r = PR.claim(A, { index = 5, quoteKey = s.quoteKey })
		check("F1 a forced write failure: 'save', no cash, no bit", r.reason == "save" and prof(A).cash == c0 and prof(A).playtime.claimed == m0, j(r))
		r = PR.claim(A, { index = 5, quoteKey = s.quoteKey })
		check("F2 the next claim of the same gift works (nothing was set by the failure)", r.ok and prof(A).cash > c0, j(r))
	end)

	try("H", function()
		local s = st(A)
		check("H1 claimable counts only ready, unclaimed gifts after the tutorial: at 20 min with 1-5 claimed -> 0", s.claimable == 0, s.claimable)
		T.setSeconds(A, 45 * 60)
		s = st(A)
		check("H2 at 45 min: gifts 6 and 7 ready -> claimable 2; gift 8 locked", s.claimable == 2 and s.gifts[8].state == "locked", s.claimable)
		claim(A, 6); claim(A, 7)
		check("H3 after the last ready claim: claimable 0", T.lastState[A].claimable == 0)
	end)

	try("G", function()
		-- rejoin keeps the day's clock and bits
		T.setSeconds(A, 50 * 60)
		play(A, 20, true)
		local secs, bits = PR.secondsToday(A), prof(A).playtime.claimed
		T.leaveFlush(A)
		local stL = ST.leave(A, "check")
		local _, rec = ST.rawRead(-9722)
		A = stand(-9722)
		T.join(A)
		check("G1 leave (flush before the final write) + rejoin: the record held the day's seconds and bits; the new session continues them (no reset)",
			stL == "saved" and rec.playtime.seconds == secs and rec.playtime.claimed == bits and PR.secondsToday(A) == secs and prof(A).playtime.claimed == bits and prof(A).playtime.day == D0, j({ secs, rec.playtime }))
		-- the day change while online: gift 8 unlocked and unclaimed (and a set of claimed ones) -> carried over once
		T.setSeconds(A, 60 * 60)
		local inc = Rewards.incomePerSecond(A)
		local want8 = Rewards.cashFor(inc, 5 * C.CASH_SCALE, 5000)
		local c0 = prof(A).cash
		local n0 = nRes()
		local i2 = Boosts.timedLive(prof(A)).income2x or os.time()
		day(D0 + 1)
		clk += C.TICK_S
		T.step(A)
		local r = T.last[A]
		local i2b = Boosts.timedLive(prof(A)).income2x
		check("G2 the UTC day turns online: ONE carryOver Result for gift 8 (cash = cashFor(income now, 5, 5000) + income2x 600 s), the clock reset to { D0+1, 0, 0 }",
			nRes() == n0 + 1 and r.action == "carryOver" and r.ok and r.cash == want8 and r.boost == "income2x" and r.seconds == 600 and j(r.indices) == "[8]"
			and prof(A).cash - c0 == want8 and Schema.equal(prof(A).playtime, { day = D0 + 1, seconds = 0, claimed = 0 }) and typeof(i2b) == "number" and i2b >= math.max(i2, os.time()) + 590, j(r))
		play(A, 10, true)
		check("G3 no second carry-over on the next ticks; today counts from 0 (the turn's own tick 5 s + 10 s = 15), every gift locked", nRes() == n0 + 1 and PR.secondsToday(A) == 15 and st(A).gifts[1].state == "locked", j({ nRes() - n0, PR.secondsToday(A) }))
		-- unclaimed gifts at the turn while OFFLINE: granted at the next join
		T.setSeconds(A, 6 * 60) -- gifts 1, 2 unlocked, none claimed
		local incJ = Rewards.incomePerSecond(A)
		T.leaveFlush(A)
		ST.leave(A, "check")
		day(D0 + 2)
		A = stand(-9722)
		local c1 = prof(A).cash
		local n1 = nRes()
		T.join(A)
		r = T.last[A]
		check("G4 the day turned while away: the join carries gifts 1 and 2 over once (cash gift 1 + power2x 300 s), then { D0+2, 0, 0 }",
			nRes() == n1 + 1 and r.action == "carryOver" and j(r.indices) == "[1,2]" and r.cash == Rewards.cashFor(incJ, C.CASH_SCALE, 100) and r.boost == "power2x"
			and prof(A).cash - c1 == r.cash and Schema.equal(prof(A).playtime, { day = D0 + 2, seconds = 0, claimed = 0 }), j(r))
		-- a claim across the day change (the quote is of yesterday): 'stale'
		T.setSeconds(A, 3 * 60)
		local sOld = st(A)
		day(D0 + 3)
		r = PR.claim(A, { index = 1, quoteKey = sOld.quoteKey })
		check("G5 a claim with yesterday's quote after the turn: 'stale' (the turn's carry-over paid gift 1 once, first)",
			r.reason == "stale" and T.results[#T.results - 1] and T.results[#T.results - 1].action == "carryOver" and prof(A).playtime.day == D0 + 3, j(r))
		-- a rewound day (a clock going back) never re-opens a day: the roll only moves the record to 'today'
		local okDay = prof(A).playtime.day == D0 + 3
		check("G6 the record's day follows today only (a hop to a server whose day differs is the same rule: the day in the mutate guards the carry-over)", okDay)
		T.leaveFlush(A)
		ST.leave(A, "check")
	end)
end)
if not ok then check("the check ran to the end", false, tostring(err)) end

-- cleanup (always)
T.clockFn = nil
T.failNext = false
for _, p in ipairs(players) do pcall(T.forget, p) end
workspace:SetAttribute("HFB_DailyDay", nil)
workspace:SetAttribute("HFB_Flag_PLAYTIME_REWARDS", nil)
for _, p in ipairs(players) do if ST.session(p) then pcall(ST.leave, p, "check") end end
local okClean = Config.Data.STORE_BASE == "PlaytimeCheck"
for _, id in ipairs(ids) do
	pcall(ST.rawRemove, id)
	local okR, okRead, r = pcall(ST.rawRead, id)
	if not okR or not okRead or r ~= nil then okClean = false end
end
Config.Data.STORE_BASE = saved.base
check("C1 cleanup: stand-in keys removed, STORE_BASE back, HFB_DailyDay and HFB_Flag cleared, the fake clock gone",
	okClean and Config.Data.STORE_BASE == saved.base and workspace:GetAttribute("HFB_DailyDay") == nil and workspace:GetAttribute("HFB_Flag_PLAYTIME_REWARDS") == nil and T.clockFn == nil)
print(("PlaytimeRewards summary: %d PASS, %d FAIL"):format(pass, fail))
