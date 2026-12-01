--!strict
-- Systems/PlaytimeRewards: the playtime gifts (requirements/playtime-rewards.md, PTR-2; scripter-playtime 2026-12-01).
-- A row of Config.PlaytimeRewards.GIFTS, each unlocking after N minutes played TODAY (UTC), claimed by a tap.
-- Behind the feature flag Config.Features PLAYTIME_REWARDS: while it is off on this server, start() only connects the remotes
-- (Claim answers 'off', State c2s answers nothing); no loop runs, no State is sent, nothing is read or written.
--
-- Server authority (plan 4): the client never sends a time, an amount or an activity flag.
--   * Day = Systems/Rewards.today() (UTC day from the server clock; HFB_DailyDay moves it in Studio).
--   * Seconds = this server's os.clock() deltas, one per TICK_S tick, each clamped to TICK_S x MAX_TICK_MULT (a stalled server never
--     adds a burst), the total clamped to MAX_SECONDS, counted only while ACTIVE: in the last IDLE_S the root moved MOVE_STUDS between
--     two tick samples, or any contract c2s remote arrived with a table payload (Net.onActivity). Kept in memory, written to the
--     profile (playtime.seconds) every FLUSH_S, at an unlock, a claim, the day change and before the leave's final write
--     (Session.onLeaving), so a rejoin or a server hop continues the day's clock. A crash loses what was not yet in a stored write:
--     up to FLUSH_S (memory -> profile) + Config.Data.AUTOSAVE_S (profile -> store), about 90 s (N-10).
--     The client's own State request (the tab's poll) is NOT activity (SF-2); every other contract c2s remote is, Claim included.
--     Bits of playtime.claimed above #GIFTS are ignored when read (SF-1: the save accepts 0..0xFFFF).
--   * Shown = granted: every State carries a quote (quoteKey, the amounts of every gift from the income NOW, valid QUOTE_S); a Claim
--     grants that quote's amounts. The last QUOTES_KEPT quotes are honoured (TEAM CALL PTR-S-3).
--   * A claim is ONE Session.mutate (claim "PlaytimeRewards") that re-checks the day and the gift's bit on the record copy, sets the
--     bit, adds the cash (earned) and flushes the seconds; then Boosts.addTimed with no yield between. A failed write grants nothing.
--   * The day change (plan 2.3, TEAM CALL PTR-GD-3): gifts unlocked and not claimed on the old day are granted once, automatically
--     (at the turn if online, else at the next join), at that moment's income, in the same mutate that resets the day; the day inside
--     the mutate guards against a second grant.
-- Cash: Rewards.cashFor(Rewards.incomePerSecond(player), minutes x CASH_SCALE, min), the daily rewards' own helpers (no copy).
-- Analytics (plan 8): funnel Playtime (Reached<m>m at each unlock), custom PlaytimeClaimed, economy playtime_g<i>, FirstPlaytimeClaimed.
--
-- API: start(), state(player) -> payload?, claim(player, payload) -> result, sendState(player), enabled(), amounts(gift, income),
--   secondsToday(player). Test seam PlaytimeRewards._test (Studio checks drive stand-ins through it; see studio/checks/PlaytimeRewards.lua).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local TestHooks = require(Shared.TestHooks)
local Session = require(script.Parent.Parent.Data.Session)
local Boosts = require(script.Parent.Boosts)
local Analytics = require(script.Parent.Analytics)
local Rewards = require(script.Parent.Rewards)

local PlaytimeRewards = {}
local FLAG = "PLAYTIME_REWARDS"
local isStudio = RunService:IsStudio()

local function CFG(): any
	return (Config :: any).PlaytimeRewards
end

-- Fight, Carry, Funnel are required lazily (heavy, or might require us later).
local lazy: { [string]: any } = {}
local function sys(name: string): any
	local m = lazy[name]
	if m == nil then
		m = false
		local inst = script.Parent:FindFirstChild(name)
		if inst and inst:IsA("ModuleScript") then
			local ok, M = pcall(require, inst)
			if ok and type(M) == "table" then
				m = M
			end
		end
		lazy[name] = m
	end
	return if m then m else nil
end

-- ---------------------------------------------------------------- runtime state (strong keys, swept on leave)
type Mem = {
	day: number, -- the UTC day `seconds` belongs to
	seconds: number, -- active seconds today (float; the profile holds the floor)
	lastClock: number, -- clock() at the last tick
	lastActive: number, -- clock() of the last activity
	lastPos: Vector3?, -- the root at the last tick sample
	lastFlush: number,
	unlocked: number, -- how many gifts were unlocked at the last tick (for the unlock moment)
	active: boolean, -- as last sent
	ref: any, -- the Session profile table this clock belongs to (a new session = a new table: the clock starts again from the record)
}
type Quote = { quoteKey: string, expiresAt: number, day: number, amounts: { [number]: { cash: number?, boost: string?, seconds: number? } } }

local mem: { [any]: Mem } = {}
local quotes: { [any]: { Quote } } = {}
local claimBusy: { [any]: boolean } = {}
local rollBusy: { [any]: boolean } = {}
local stateQueued: { [any]: boolean } = {}

local T = {
	clockFn = nil :: (() -> number)?, -- checks replace the clock (os.clock otherwise)
	failNext = false, -- checks: the next grant's mutate errors (a forced write failure)
	last = {} :: { [any]: any }, -- last Result per player
	lastState = {} :: { [any]: any }, -- last State payload per player (sent or not)
	results = {} :: { any }, -- every Result, in order (checks read and clear it)
	mem = mem,
	quotes = quotes,
	claimBusy = claimBusy,
	loopRunning = false,
}
PlaytimeRewards._test = T

local function clock(): number
	local f = T.clockFn
	if f then
		return f()
	end
	return os.clock()
end

local function isReal(player: any): boolean
	return typeof(player) == "Instance" and player:IsA("Player") and player.Parent == Players
end

local ptClaim: any = nil
local function claimToken(): any
	ptClaim = ptClaim or Session.claim("PlaytimeRewards")
	return ptClaim
end

local function maybeFail()
	if T.failNext then
		T.failNext = false
		error("PlaytimeRewards: forced write failure (test seam)")
	end
end

-- ---------------------------------------------------------------- pure helpers
function PlaytimeRewards.enabled(): boolean
	return (Config :: any).Features.on(FLAG)
end

local function bitOf(i: number): number
	return bit32.lshift(1, i - 1)
end
PlaytimeRewards.bitOf = bitOf

local function isClaimed(mask: number, i: number): boolean
	return bit32.btest(mask, bitOf(i))
end

-- The amounts of one gift at an income ($/s, no timed boosts): { cash?, boost?, seconds? }.
function PlaytimeRewards.amounts(gift: any, incomePerS: number): { cash: number?, boost: string?, seconds: number? }
	local out: { cash: number?, boost: string?, seconds: number? } = {}
	if gift.kind == "cash" or gift.kind == "both" then
		out.cash = Rewards.cashFor(incomePerS, gift.minutes * CFG().CASH_SCALE, gift.min)
	end
	if gift.kind == "boost" or gift.kind == "both" then
		out.boost, out.seconds = gift.boost, gift.seconds
	end
	return out
end

local function unlockedCount(seconds: number): number
	local n = 0
	for i, g in ipairs(CFG().GIFTS) do
		if seconds >= g.at then
			n = i
		end
	end
	return n
end

-- Seconds played today for this player: memory when it holds today, else the profile's when it holds today, else 0.
function PlaytimeRewards.secondsToday(player: any): number
	local today = Rewards.today()
	local m = mem[player]
	if m and m.day == today then
		return math.floor(m.seconds)
	end
	local p = Session.get(player)
	local pt = p and (p :: any).playtime
	if type(pt) == "table" and pt.day == today then
		return pt.seconds
	end
	return 0
end

local function claimedMaskToday(p: any): number
	local pt = p and p.playtime
	if type(pt) == "table" and pt.day == Rewards.today() then
		return pt.claimed
	end
	return 0
end

local function held(p: any): boolean
	return p.tutorialDone ~= true and CFG().CLAIM_IN_TUTORIAL ~= true
end

-- ---------------------------------------------------------------- results and state
local function fire(name: string, player: any, payload: any)
	if isReal(player) then
		Net.fire("PlaytimeRewards", name, player, payload)
	end
end

local function result(player: any, action: string, ok: boolean, extra: { [string]: any }?): any
	local r: { [string]: any } = { action = action, ok = ok }
	if extra then
		for k, v in pairs(extra) do
			r[k] = v
		end
	end
	T.last[player] = r
	table.insert(T.results, r)
	if #T.results > 200 then
		table.remove(T.results, 1)
	end
	fire("Result", player, r)
	return r
end

local function newQuote(player: any, day: number, income: number): Quote
	local amounts = {}
	for i, g in ipairs(CFG().GIFTS) do
		amounts[i] = PlaytimeRewards.amounts(g, income)
	end
	local q: Quote = {
		quoteKey = HttpService:GenerateGUID(false),
		expiresAt = os.time() + CFG().QUOTE_S,
		day = day,
		amounts = amounts,
	}
	local list = quotes[player]
	if not list then
		list = {}
		quotes[player] = list
	end
	table.insert(list, q)
	while #list > math.max(1, CFG().QUOTES_KEPT or 1) do
		table.remove(list, 1)
	end
	return q
end

-- The State payload (plan 4.2), with a new quote. nil without a profile or with the flag off.
function PlaytimeRewards.state(player: any): any?
	if not PlaytimeRewards.enabled() then
		return nil
	end
	local p = Session.get(player) :: any
	if not p then
		return nil
	end
	local day = Rewards.today()
	local seconds = PlaytimeRewards.secondsToday(player)
	local mask = claimedMaskToday(p)
	local isHeld = held(p)
	local q = newQuote(player, day, Rewards.incomePerSecond(player))
	local gifts = {}
	local ready = 0
	for i, g in ipairs(CFG().GIFTS) do
		local a = q.amounts[i]
		local st = if isClaimed(mask, i) then "claimed" elseif seconds >= g.at then "ready" else "locked"
		if st == "ready" then
			ready += 1
		end
		gifts[i] = { index = i, at = g.at, kind = g.kind, cash = a.cash, boost = a.boost, seconds = a.seconds, state = st, big = if g.big then true else nil }
	end
	local m = mem[player]
	local now = os.time()
	return {
		enabled = true,
		day = day,
		seconds = seconds,
		active = if m then m.active else true,
		held = isHeld,
		claimable = if isHeld then 0 else ready,
		gifts = gifts,
		quoteKey = q.quoteKey,
		expiresAt = q.expiresAt,
		nextDayAt = Rewards.nextDayAt(now),
		nowUnix = now,
	}
end

function PlaytimeRewards.sendState(player: any)
	local s = PlaytimeRewards.state(player)
	if not s then
		return
	end
	T.lastState[player] = s
	fire("State", player, s)
end

local function queueState(player: any)
	if stateQueued[player] then
		return
	end
	stateQueued[player] = true
	task.delay(CFG().STATE_DEBOUNCE_S, function()
		stateQueued[player] = nil
		if mem[player] then
			PlaytimeRewards.sendState(player)
		end
	end)
end

-- ---------------------------------------------------------------- saving the clock
-- Writes the memory seconds to the profile (never lowers it). Returns whether the profile now holds them.
local function flush(player: any): boolean
	local m = mem[player]
	local p = Session.get(player) :: any
	if not m or not p then
		return false
	end
	m.lastFlush = clock()
	local s = math.clamp(math.floor(m.seconds), 0, CFG().MAX_SECONDS)
	local pt = p.playtime
	if type(pt) ~= "table" or pt.day ~= m.day or pt.seconds >= s then
		return true
	end
	return Session.mutate(player, function(x: any)
		if x.playtime.day == m.day and x.playtime.seconds < s then
			x.playtime.seconds = s
		end
	end, claimToken())
end
PlaytimeRewards.flush = flush

local function bucket(p: any): string
	return Analytics.bucket(if p and typeof(p.rebirths) == "number" then p.rebirths else 0)
end

-- ---------------------------------------------------------------- the day change (2.3: carry-over, then reset)
-- When the profile's day is not today: gifts unlocked and unclaimed on the old day are granted (CARRY_OVER "autoGrant"), and the
-- clock and bits reset to today, in ONE mutate guarded by the old day. force = true resets even on the same day (RESET "session").
-- Returns true if the profile now holds today.
local function rollDay(player: any, force: boolean?): boolean
	local p = Session.get(player) :: any
	if not p or type(p.playtime) ~= "table" then
		return false
	end
	local today = Rewards.today()
	local pt = p.playtime
	if pt.day == today and not force then
		return true
	end
	if rollBusy[player] then
		return false
	end
	rollBusy[player] = true
	local oldDay = pt.day
	local m = mem[player]
	local oldSeconds = pt.seconds
	if m and m.day == oldDay then
		oldSeconds = math.max(oldSeconds, math.floor(m.seconds))
	end
	-- the amounts of every gift at the income now (the carry-over pays at the turn's income, plan 2.3)
	local income = Rewards.incomePerSecond(player)
	local amounts = {}
	for i, g in ipairs(CFG().GIFTS) do
		amounts[i] = PlaytimeRewards.amounts(g, income)
	end
	local carry = CFG().CARRY_OVER == "autoGrant" and oldDay ~= 0
	local granted: { number } = {}
	local cash = 0
	local raced = false
	local ok = Session.mutate(player, function(x: any)
		granted, cash, raced = {}, 0, false
		if x.playtime.day ~= oldDay then
			raced = true -- another roll got there first
			return
		end
		maybeFail()
		if carry then
			for i, g in ipairs(CFG().GIFTS) do
				if oldSeconds >= g.at and not isClaimed(x.playtime.claimed, i) then
					table.insert(granted, i)
					local c = amounts[i].cash
					if typeof(c) == "number" and c > 0 then
						cash += c
					end
				end
			end
		end
		if cash > 0 then
			Session.ops.addCash(x, cash, false)
		end
		x.playtime = { day = today, seconds = 0, claimed = 0 }
	end, claimToken())
	if not ok or raced then
		rollBusy[player] = nil
		return raced
	end
	-- the boosts of the granted gifts (no yield since the mutate)
	local boosts: { [string]: number } = {}
	for _, i in ipairs(granted) do
		local a = amounts[i]
		if a.boost and typeof(a.seconds) == "number" then
			boosts[a.boost] = (boosts[a.boost] or 0) + a.seconds
		end
	end
	for k, secs in pairs(boosts) do
		if not Boosts.addTimed(player, k, secs) then
			warn(("[HFB] PlaytimeRewards: carry-over boost %s not added for %s"):format(k, tostring(player.UserId)))
		end
	end
	if m then
		m.day, m.seconds, m.unlocked, m.lastFlush = today, 0, 0, clock()
	end
	quotes[player] = nil
	rollBusy[player] = nil
	if #granted > 0 then
		local longest, longestS = nil, 0
		for k, s in pairs(boosts) do
			if s > longestS then
				longest, longestS = k, s
			end
		end
		result(player, "carryOver", true, {
			cash = if cash > 0 then cash else nil,
			boost = longest,
			seconds = if longest then longestS else nil,
			boosts = if next(boosts) then boosts else nil,
			indices = granted,
		})
		local after = Session.get(player) :: any
		for _, i in ipairs(granted) do
			local c = amounts[i].cash
			if typeof(c) == "number" and c > 0 and after then
				Analytics.economy(player, "playtime_g" .. i, c, after.cash)
			end
			Analytics.custom(player, "PlaytimeClaimed", i, { how = "carryOver", rebirthBucket = bucket(after) })
		end
	end
	if mem[player] then
		PlaytimeRewards.sendState(player)
	end
	return true
end
PlaytimeRewards._rollDay = rollDay

-- ---------------------------------------------------------------- join, tick, leave
local function onUnlocked(player: any, from: number, to: number, day: number)
	local steps = Config.Analytics.FUNNELS.Playtime.steps
	for i = from + 1, to do
		local step = steps[i]
		if step then
			Analytics.funnel(player, "Playtime", ("%d-%d"):format(player.UserId, day), step)
		end
	end
end

-- Starts the clock for a player with a profile (join, or the flag turning on). Idempotent.
local function join(player: any)
	if not PlaytimeRewards.enabled() then
		return
	end
	local p = Session.get(player) :: any
	if not p or type(p.playtime) ~= "table" then
		return
	end
	local old = mem[player]
	if old and old.ref == p then
		return -- this session's clock already runs
	end
	-- a clock left from an earlier session of this player (a profile swapped in without a leave: the Studio store switch, a temp
	-- profile replaced by the real one) belongs to another record: drop it, start from this record
	mem[player] = nil
	quotes[player] = nil
	local t = clock()
	mem[player] = { day = p.playtime.day, seconds = p.playtime.seconds, lastClock = t, lastActive = t, lastPos = nil, lastFlush = t, unlocked = 0, active = true, ref = p }
	rollDay(player, CFG().RESET == "session")
	local m = mem[player]
	local p2 = Session.get(player) :: any
	if m and p2 then
		m.day, m.seconds = p2.playtime.day, p2.playtime.seconds
		m.unlocked = unlockedCount(m.seconds)
	end
	PlaytimeRewards.sendState(player)
end
T.join = join

-- One tick for one player (the loop calls it every TICK_S; checks call it with their own clock).
local function step(player: any)
	local m = mem[player]
	local p = Session.get(player) :: any
	if not m or not p then
		return
	end
	if m.ref ~= p then
		join(player) -- the profile was replaced (temp -> real, a store switch): restart the clock from the new record
		return
	end
	if p.playtime.day ~= Rewards.today() then
		rollDay(player)
		p = Session.get(player) :: any
		if not p or not mem[player] then
			return
		end
		if p.playtime.day ~= Rewards.today() then
			return -- the roll failed (a write refused): try again next tick, count nothing on a stale day
		end
	end
	local C = CFG()
	local t = clock()
	local dt = math.clamp(t - m.lastClock, 0, C.TICK_S * C.MAX_TICK_MULT)
	m.lastClock = t
	if isReal(player) then
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local pos = root.Position
			if m.lastPos and (pos - (m.lastPos :: Vector3)).Magnitude >= C.MOVE_STUDS then
				m.lastActive = t
			end
			m.lastPos = pos
		end
	end
	local active = C.IDLE_S <= 0 or (t - m.lastActive) <= C.IDLE_S
	if active and (C.COUNT_IN_TUTORIAL or p.tutorialDone == true) then
		m.seconds = math.min(C.MAX_SECONDS, m.seconds + dt)
	end
	local u = unlockedCount(m.seconds)
	local sent = false
	if u > m.unlocked then
		local from = m.unlocked
		m.unlocked = u
		flush(player)
		onUnlocked(player, from, u, m.day)
		m.active = active
		PlaytimeRewards.sendState(player)
		sent = true
	elseif t - m.lastFlush >= C.FLUSH_S then
		flush(player)
	end
	if active ~= m.active then
		m.active = active
		if not sent then
			queueState(player)
		end
	end
end
T.step = step

-- Marks activity (a remote arrived, or a check says so).
-- A playtime write that did not come from this clock (SF-3: the real profile swapped in over a temp one, in the same table; a store
-- switch; the Wipe hook). Another day: memory follows the record (the next tick rolls the day). The same day: the larger count wins,
-- so time played on a temp profile is kept AND gifts reached earlier that day (in the record) stay unlocked; the next flush writes it.
function PlaytimeRewards._followRecord(player: any, value: any)
	local m = mem[player]
	if not m or type(value) ~= "table" or typeof(value.seconds) ~= "number" then
		return
	end
	if value.day ~= m.day then
		m.day, m.seconds = value.day, value.seconds
		m.unlocked = unlockedCount(m.seconds)
		queueState(player)
	elseif value.seconds > m.seconds then
		m.seconds = value.seconds
		local u = unlockedCount(m.seconds)
		if u ~= m.unlocked then
			m.unlocked = u
			queueState(player)
		end
	end
end

local function touch(player: any)
	local m = mem[player]
	if m then
		m.lastActive = clock()
	end
end
T.touch = touch

-- Net.onActivity's callback: a contract c2s remote arrived. SF-2: the client's automatic State request (Ui/Playtime's poll) is not a
-- sign the player is there; Claim and every other remote are.
function T.activity(player: any, family: string, name: string)
	if family == "PlaytimeRewards" and name == "State" then
		return
	end
	touch(player)
end

local forget: (any) -> ()

-- Session.onLeaving (before the final write): the clock reaches the record, then the memory goes (a Leave + Rejoin in the same
-- server, the Studio hooks, starts again from the record like a new server would).
local function leaveFlush(player: any)
	if mem[player] then
		flush(player)
		forget(player)
	end
end
T.leaveFlush = leaveFlush

function forget(player: any)
	mem[player] = nil
	quotes[player] = nil
	claimBusy[player] = nil
	rollBusy[player] = nil
	stateQueued[player] = nil
	T.last[player] = nil
	T.lastState[player] = nil
end
T.forget = forget

-- Studio hook HFB_PlaytimeSeconds / checks: today's seconds become exactly v (memory and profile).
local function setSeconds(player: any, v: number)
	local m = mem[player]
	if not m or not Net.isNumber(v, 0, CFG().MAX_SECONDS) then
		return false
	end
	if not rollDay(player) then
		return false
	end
	local s = math.floor(v)
	m.seconds = s
	local ok = Session.mutate(player, function(x: any)
		x.playtime.seconds = s
	end, claimToken())
	local u = unlockedCount(s)
	if u > m.unlocked then
		onUnlocked(player, m.unlocked, u, m.day)
	end
	m.unlocked = u
	PlaytimeRewards.sendState(player)
	return ok
end
T.setSeconds = setSeconds

-- ---------------------------------------------------------------- claim
local function busyState(player: any, p: any): boolean
	if held(p) then
		return true
	end
	local C = CFG()
	if C.CLAIM_IN_FIGHT ~= true then
		local F = sys("Fight")
		if F and type(F.get) == "function" and F.get(player) ~= nil then
			return true
		end
	end
	if C.CLAIM_WHILE_CARRYING ~= true then
		local Cy = sys("Carry")
		if Cy and type(Cy.get) == "function" and Cy.get(player) ~= nil then
			return true
		end
	end
	return false
end

local function findQuote(player: any, key: string): Quote?
	for _, q in ipairs(quotes[player] or {}) do
		if q.quoteKey == key then
			return q
		end
	end
	return nil
end

function PlaytimeRewards.claim(player: any, payload: any): any
	local C = CFG()
	if type(payload) ~= "table" or not Net.isInt(payload.index, 1, #C.GIFTS) or not Net.isShortString(payload.quoteKey, 64) or #payload.quoteKey == 0 then
		return result(player, "claim", false, { reason = "bad" })
	end
	local index: number = payload.index
	if not PlaytimeRewards.enabled() then
		return result(player, "claim", false, { reason = "off", index = index })
	end
	local p = Session.get(player) :: any
	if not p or not mem[player] or type(p.playtime) ~= "table" or claimBusy[player] or busyState(player, p) then
		return result(player, "claim", false, { reason = "state", index = index })
	end
	local today = Rewards.today()
	if p.playtime.day ~= today then
		rollDay(player) -- the turn came before the tick: pay yesterday's first, then the quote below is of another day
		p = Session.get(player) :: any
		if not p then
			return result(player, "claim", false, { reason = "state", index = index })
		end
	end
	local q = findQuote(player, payload.quoteKey)
	if not q or os.time() > q.expiresAt or q.day ~= today or p.playtime.day ~= today then
		local r = result(player, "claim", false, { reason = "stale", index = index })
		PlaytimeRewards.sendState(player)
		return r
	end
	local gift = C.GIFTS[index]
	local seconds = PlaytimeRewards.secondsToday(player)
	if seconds < gift.at then
		return result(player, "claim", false, { reason = "notYet", index = index })
	end
	if isClaimed(p.playtime.claimed, index) then
		return result(player, "claim", false, { reason = "claimed", index = index })
	end
	local a = q.amounts[index]
	if type(a) ~= "table" then
		local r = result(player, "claim", false, { reason = "stale", index = index })
		PlaytimeRewards.sendState(player)
		return r
	end
	claimBusy[player] = true
	local raced: string? = nil
	local s = math.clamp(seconds, 0, C.MAX_SECONDS)
	local ok = Session.mutate(player, function(x: any)
		raced = nil
		maybeFail()
		local pt = x.playtime
		if pt.day ~= today then
			raced = "stale"
			return
		end
		if isClaimed(pt.claimed, index) then
			raced = "claimed" -- the stored view has the last word
			return
		end
		pt.claimed = bit32.bor(pt.claimed, bitOf(index))
		if pt.seconds < s then
			pt.seconds = s
		end
		if typeof(a.cash) == "number" and a.cash > 0 then
			Session.ops.addCash(x, a.cash, false)
		end
	end, claimToken())
	if raced then
		claimBusy[player] = nil
		local r = result(player, "claim", false, { reason = raced, index = index })
		PlaytimeRewards.sendState(player)
		return r
	end
	if not ok then
		claimBusy[player] = nil
		return result(player, "claim", false, { reason = "save", index = index })
	end
	if a.boost and typeof(a.seconds) == "number" then
		if not Boosts.addTimed(player, a.boost, a.seconds) then
			warn(("[HFB] PlaytimeRewards: gift %d boost %s not added for %s"):format(index, tostring(a.boost), tostring(player.UserId)))
		end
	end
	local m = mem[player]
	if m then
		m.lastFlush = clock()
	end
	claimBusy[player] = nil
	local r = result(player, "claim", true, { index = index, cash = a.cash, boost = a.boost, seconds = a.seconds })
	local after = Session.get(player) :: any
	if typeof(a.cash) == "number" and a.cash > 0 and after then
		Analytics.economy(player, "playtime_g" .. index, a.cash, after.cash)
	end
	Analytics.custom(player, "PlaytimeClaimed", index, { how = "tap", rebirthBucket = bucket(after) })
	local F = sys("Funnel")
	if F and type(F.mark) == "function" then
		F.mark(player, "FirstPlaytimeClaimed")
	end
	PlaytimeRewards.sendState(player)
	return r
end

-- ---------------------------------------------------------------- start
local loopGen = 0
local activityHooked = false

local function runLoop()
	loopGen += 1
	local gen = loopGen
	T.loopRunning = true
	task.spawn(function()
		while gen == loopGen do
			task.wait(CFG().TICK_S)
			if gen ~= loopGen then
				break
			end
			-- N-11: a snapshot, so a step that re-creates a player's clock never disturbs the walk (each step is pcalled)
			local list = {}
			for player in pairs(mem) do
				table.insert(list, player)
			end
			for _, player in ipairs(list) do
				if mem[player] and isReal(player) then
					local ok, err = pcall(step, player)
					if not ok then
						warn("[HFB] PlaytimeRewards tick: " .. tostring(err))
					end
				end
			end
		end
	end)
end

local function stopLoop()
	loopGen += 1
	T.loopRunning = false
end

-- The flag turned on (Studio hook) or was on at start: hook activity once, start the clock for everyone with a profile, run the loop.
local function turnOn()
	if not activityHooked then
		activityHooked = true
		Net.onActivity(function(player: Player, family: string, name: string)
			T.activity(player, family, name)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if Session.get(player) then
			task.spawn(join, player)
		end
	end
	runLoop()
end

-- The flag turned off (Studio hook): flush, forget everyone, stop the loop. Nothing more is sent.
local function turnOff()
	stopLoop()
	for player in pairs(mem) do
		pcall(flush, player)
	end
	for player in pairs(mem) do
		forget(player)
	end
end

local started = false
function PlaytimeRewards.start()
	if started then
		return
	end
	started = true
	-- Remotes are connected even while the flag is off, so an off feature REFUSES ('off') instead of leaving a call unanswered.
	Net.onServerEvent("PlaytimeRewards", "State", function(player, _payload)
		if not PlaytimeRewards.enabled() or not mem[player] then
			return -- flag off (or no clock yet): nothing is sent
		end
		PlaytimeRewards.sendState(player)
	end)
	Net.onServerEvent("PlaytimeRewards", "Claim", function(player, payload)
		PlaytimeRewards.claim(player, payload)
	end)
	Session.onJoin(function(player: Player)
		if typeof(player) == "Instance" and PlaytimeRewards.enabled() then
			join(player)
		end
	end)
	-- before the leave's final write: the clock reaches the record (plan 4.1)
	Session.onLeaving(function(player: Player)
		leaveFlush(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		task.defer(forget, player) -- after Session's leave hooks ran
	end)
	-- the tutorial ending or a rebirth / boss change moves what the tab shows (claimable, amounts): a debounced State
	local WATCH = { tutorialDone = true, bosses = true, rebirths = true, upgrades = true }
	Session.onChanged(function(player: Player, key: string, value: any)
		local m = mem[player]
		if not m or not isReal(player) then
			return
		end
		if key == "playtime" then
			PlaytimeRewards._followRecord(player, value)
		elseif WATCH[key] then
			queueState(player)
		end
	end)
	;(Config :: any).Features.onChanged(function(name: string, on: boolean)
		if name ~= FLAG then
			return
		end
		if on then
			turnOn()
		else
			turnOff()
		end
	end)
	if isStudio then
		TestHooks.onSet("PlaytimeSeconds", function(v)
			if typeof(v) ~= "number" then
				return
			end
			for player in pairs(mem) do
				if isReal(player) then
					setSeconds(player, v)
				end
			end
		end)
	end
	if PlaytimeRewards.enabled() then
		turnOn()
	end
end

return PlaytimeRewards
