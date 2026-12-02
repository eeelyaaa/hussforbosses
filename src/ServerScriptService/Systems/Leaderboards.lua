--!strict
-- Systems/Leaderboards: the three weekly boards, server side (scripter-leaderboards, 2026-12-01; the manager: "now lets add 3
-- different leaderboards that we can publish right away. time played, most power, and most cash earned. this week.").
-- Contract, budget maths and checks: team/verification/leaderboards.md. Definitions: TEAM CALLs LB-1..3, LB-S-n (team/decisions.md).
-- Behind Config.Features LEADERBOARDS: while it is off on this server nothing is read, written or sent, the c2s request is refused
-- (no answer) and no timer runs.
--
-- Boards (ids Config.Leaderboards.BOARDS), each week (the UTC week, Monday 00:00 to Monday 00:00) its own OrderedDataStore
-- "HFB_<Env>_LB_<board>_<weekId>", key "player_<userId>", whole values 0..2^53:
--   time  = seconds played this week: deltas of the playtime rewards' active clock (PlaytimeRewards.secondsToday; idle 180 s stops
--           it) while PLAYTIME_REWARDS is on, else wall seconds in the server; a sample adds at most (wall + 5 s) x 1.5 (playtime)
--           or 7.5 s (connected), so no jump and no stalled-server burst counts.
--   power = the highest Power held this week (every Profile power change and every tick sample; a rebirth never lowers it).
--   bosses = bosses captured this week (TEAM CALL LB-4): a won fight whose boss went onto the player's head, once per carried uid.
--   cash  = cash EARNED this week: Session.onEarned (each mutate's cash rise minus its boughtCash rise), so Robux cash packs and the
--           starter pack's cash never count, spends never subtract.
-- Writers (one path per value, safe for a player on two servers in a row): time and cash = IncrementAsync of this server's own
-- unsent delta (never a total, so a stale server cannot overwrite); power = UpdateAsync that only ever raises (max). Flushed every
-- FLUSH_S per player (staggered), at leave, at the week rollover and at shutdown. A failed write keeps the delta for the next flush.
-- Reading: one fetch of the top RANK_N (100; TOP_N 10 sent and named, the rest give own ranks) of each board every REFRESH_S (+ jitter) per server, names resolved and cached; each player's
-- own three values read once at join (display only; the increments' return values keep them current).
--
-- API: start(), enabled(), weekId(), endsAt(week?), state(player) -> payload?, send(player), valueOf(player, board),
--   storeName(board, week). Test seam Leaderboards._test (studio/checks/Leaderboards.lua).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local UserService = game:GetService("UserService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local TestHooks = require(Shared.TestHooks)
local Session = require(script.Parent.Parent.Data.Session)

local Leaderboards = {}
local FLAG = "LEADERBOARDS"
local isStudio = RunService:IsStudio()

local function CFG(): any
	return (Config :: any).Leaderboards
end

-- PlaytimeRewards and Rewards are required lazily (so a failure there never stops the boards).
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

local captureFrom: (any, any) -> boolean
local counted: { [any]: string } = {} -- player -> the uid of the last boss counted as a capture (bosses board)

-- ---------------------------------------------------------------- types and state
type Bucket = {
	week: number,
	userId: number,
	pending: { time: number, cash: number, bosses: number }, -- unsent deltas (floats; whole parts are sent)
	peak: number, -- the highest Power seen this week on this server
	storedPower: number, -- the highest power value known to be in the store (no write unless peak is above it)
}
type Mem = {
	bucket: Bucket,
	base: { time: number, power: number, cash: number, bosses: number }, -- the store's values as last known (join read, write results)
	baseRead: boolean,
	readAt: number,
	ptDay: number?, -- the playtime clock's last sample (UTC day, seconds that day)
	ptSec: number,
	lastWall: number,
	lastFlush: number,
	flushing: boolean,
}
export type Row = { rank: number, userId: number, name: string, value: number }

local mem: { [any]: Mem } = {} -- player (or stand-in) -> state; strong keys, swept on leave
local tops: { [string]: { Row } } = { time = {}, power = {}, cash = {}, bosses = {} }
local topsWeek: number? = nil -- the week the cached tops belong to
-- the manager, 2026-12-01: "maybe at bottom it shows the rank of the player themselves": each refresh fetches the top RANK_N (100);
-- only the first TOP_N rows are sent (and named), the rest give the players' own ranks. ranks[board][userId] = rank; fetched[board] = rows.
local ranks: { [string]: { [number]: number } } = { time = {}, power = {}, cash = {}, bosses = {} }
local fetched: { [string]: number } = { time = 0, power = 0, cash = 0, bosses = 0 }
local names: { [number]: { name: string, at: number } } = {}
local lastRequest: { [any]: number } = {}
local inflight = 0

local T = {
	clockFn = nil :: (() -> number)?,
	memory = false, -- true: the memory stand-in stores whatever the environment (checks)
	failNext = 0, -- the next n backend calls fail (any kind)
	calls = { get = 0, incr = 0, max = 0, top = 0, names = 0 } :: { [string]: number },
	lastState = {} :: { [any]: any },
	sends = {} :: { [any]: number },
	refused = 0,
	refreshes = 0,
	captures = 0,
	nameFn = nil :: ((ids: { number }) -> { [number]: string })?,
	carryGet = nil :: ((any) -> any)?, -- replaces Carry.get (edit-mode checks: no real carry) -- replaces UserService (checks: a failing or partial resolver)
	mem = mem,
	tops = tops,
	names = names,
	memStores = {} :: { [string]: { [string]: number } },
}
Leaderboards._test = T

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

local function userIdOf(player: any): number
	return (player :: any).UserId
end

function Leaderboards.enabled(): boolean
	return (Config :: any).Features.on(FLAG)
end

-- ---------------------------------------------------------------- the week
function Leaderboards.weekOf(unix: number): number
	local C = CFG()
	return math.floor((unix - C.WEEK_EPOCH) / C.WEEK_S)
end

-- The current week id (the LbWeek hook replaces it in Studio).
function Leaderboards.weekId(): number
	local h = TestHooks.get("LbWeek")
	if typeof(h) == "number" and h == h and h >= 0 and h < 1e7 then
		return math.floor(h)
	end
	return Leaderboards.weekOf(os.time())
end

-- Unix time the week ends (next Monday 00:00 UTC).
function Leaderboards.endsAt(week: number?): number
	local C = CFG()
	local w = week or Leaderboards.weekId()
	return C.WEEK_EPOCH + (w + 1) * C.WEEK_S
end

function Leaderboards.storeName(board: string, week: number): string
	return ("HFB_%s_%s_%s_%d"):format(Config.Env, CFG().STORE_BASE, board, week)
end

local function key(userId: number): string
	return CFG().KEY_PREFIX .. tostring(userId)
end

local function userFromKey(k: string): number?
	local prefix = CFG().KEY_PREFIX
	if string.sub(k, 1, #prefix) ~= prefix then
		return nil
	end
	local n = tonumber(string.sub(k, #prefix + 1))
	if n and n % 1 == 0 then
		return n
	end
	return nil
end

-- A whole number 0..VALUE_MAX (NaN and inf to 0 / the cap).
local function clampValue(v: any): number
	if typeof(v) ~= "number" or v ~= v then
		return 0
	end
	local cap = CFG().VALUE_MAX
	if v >= cap then
		return cap
	end
	if v <= 0 then
		return 0
	end
	return math.floor(v)
end
Leaderboards.clampValue = clampValue

-- ---------------------------------------------------------------- backends (the OrderedDataStores, or the memory stand-in)
local function agentGuarded(): boolean
	local g = TestHooks.get("AgentGuard")
	return type(g) == "number" and g > os.time()
end

-- Memory when a check asks, for stand-ins (user id <= 0), and in Studio while saving is off or the agent guard is armed.
local function useMemory(userId: number?): boolean
	if not isStudio then
		return false
	end
	return T.memory or (userId ~= nil and userId <= 0) or TestHooks.get("SaveOff") == true or agentGuarded()
end

local storeCache: { [string]: OrderedDataStore } = {}
local function ods(name: string): OrderedDataStore
	local s = storeCache[name]
	if not s then
		s = DataStoreService:GetOrderedDataStore(name)
		storeCache[name] = s
	end
	return s :: OrderedDataStore
end

local function memStore(name: string): { [string]: number }
	local t = T.memStores[name]
	if not t then
		t = {}
		T.memStores[name] = t
	end
	return t
end

-- The request budget left for one of these request types (the first enum name this engine knows); huge when none is known.
local BUDGET_NAMES = {
	write = { "OrderedWrite", "SetIncrementSortedAsync" },
	read = { "OrderedRead", "GetAsync" },
	list = { "OrderedList", "GetSortedAsync" },
}
local budgetEnum: { [string]: any } = {}
local function budget(kind: string): number
	local e = budgetEnum[kind]
	if e == nil then
		e = false
		for _, n in ipairs(BUDGET_NAMES[kind]) do
			local ok, item = pcall(function()
				return (Enum.DataStoreRequestType :: any)[n]
			end)
			if ok and item then
				e = item
				break
			end
		end
		budgetEnum[kind] = e
	end
	if not e then
		return math.huge
	end
	local ok, n = pcall(DataStoreService.GetRequestBudgetForRequestType, DataStoreService, e)
	if ok and typeof(n) == "number" then
		return n
	end
	return math.huge
end
T.budget = budget

local function injected(): boolean
	if T.failNext > 0 then
		T.failNext -= 1
		return true
	end
	return false
end

-- Each returns (ok, result). Never errors.
local function bGet(board: string, week: number, userId: number): (boolean, number)
	T.calls.get += 1
	if injected() then
		return false, 0
	end
	local name = Leaderboards.storeName(board, week)
	if useMemory(userId) then
		return true, memStore(name)[key(userId)] or 0
	end
	if budget("read") < 1 then
		return false, 0
	end
	local ok, v = pcall(function()
		return ods(name):GetAsync(key(userId))
	end)
	if not ok then
		warn("[HFB] Leaderboards read " .. name .. ": " .. tostring(v))
		return false, 0
	end
	return true, if typeof(v) == "number" then v else 0
end

local function bIncr(board: string, week: number, userId: number, n: number): (boolean, number)
	T.calls.incr += 1
	if injected() then
		return false, 0
	end
	local name = Leaderboards.storeName(board, week)
	if useMemory(userId) then
		local s = memStore(name)
		local k = key(userId)
		s[k] = math.min(CFG().VALUE_MAX, (s[k] or 0) + n)
		return true, s[k]
	end
	if budget("write") < 1 then
		return false, 0
	end
	local ok, v = pcall(function()
		return ods(name):IncrementAsync(key(userId), n)
	end)
	if not ok then
		warn("[HFB] Leaderboards increment " .. name .. ": " .. tostring(v))
		return false, 0
	end
	return true, if typeof(v) == "number" then v else 0
end

-- Raises the stored value to v if it is lower; never lowers it. Returns (ok, the stored value after).
local function bMax(board: string, week: number, userId: number, v: number): (boolean, number)
	T.calls.max += 1
	if injected() then
		return false, 0
	end
	local name = Leaderboards.storeName(board, week)
	if useMemory(userId) then
		local s = memStore(name)
		local k = key(userId)
		if (s[k] or 0) < v then
			s[k] = v
		end
		return true, s[k]
	end
	if budget("write") < 1 then
		return false, 0
	end
	local seen = 0
	local ok, r = pcall(function()
		return ods(name):UpdateAsync(key(userId), function(old: any)
			seen = if typeof(old) == "number" then old else 0
			if seen >= v then
				return nil -- cancel: the stored peak is already as high
			end
			return v
		end)
	end)
	if not ok then
		warn("[HFB] Leaderboards max " .. name .. ": " .. tostring(r))
		return false, 0
	end
	return true, if typeof(r) == "number" then r else math.max(seen, v)
end

-- The top n, highest first: { { userId, value } }.
local function bTop(board: string, week: number, n: number): (boolean, { { userId: number, value: number } })
	T.calls.top += 1
	if injected() then
		return false, {}
	end
	local name = Leaderboards.storeName(board, week)
	local out = {}
	if useMemory(nil) then
		for k, v in pairs(memStore(name)) do
			local id = userFromKey(k)
			if id and v > 0 then
				table.insert(out, { userId = id, value = v })
			end
		end
		table.sort(out, function(a, b)
			if a.value ~= b.value then
				return a.value > b.value
			end
			return a.userId < b.userId
		end)
		while #out > n do
			table.remove(out)
		end
		return true, out
	end
	if budget("list") < 1 then
		return false, {}
	end
	local ok, page = pcall(function()
		return ods(name):GetSortedAsync(false, n):GetCurrentPage()
	end)
	if not ok then
		warn("[HFB] Leaderboards top " .. name .. ": " .. tostring(page))
		return false, {}
	end
	for _, e in ipairs(page :: any) do
		local id = userFromKey(e.key)
		if id and typeof(e.value) == "number" and e.value > 0 then
			table.insert(out, { userId = id, value = e.value })
		end
	end
	return true, out
end
T.bGet, T.bIncr, T.bMax, T.bTop = bGet, bIncr, bMax, bTop

-- ---------------------------------------------------------------- per-player state
local function newBucket(week: number, userId: number, power: number): Bucket
	return { week = week, userId = userId, pending = { time = 0, cash = 0, bosses = 0 }, peak = power, storedPower = 0 }
end

local function powerNow(player: any): number
	local p = Session.get(player) :: any
	return if p and typeof(p.power) == "number" then p.power else 0
end

-- This player's value on a board as they see it now (the store's last known value + what this server has not sent yet).
function Leaderboards.valueOf(player: any, board: string): number
	local m = mem[player]
	if not m then
		return 0
	end
	local b = m.bucket
	if board == "power" then
		return clampValue(math.max(m.base.power, b.peak))
	end
	return clampValue(m.base[board] + b.pending[board])
end

-- Reads the player's three stored values for the bucket's week (display only). Retried later on failure.
local function readBase(player: any)
	local m = mem[player]
	if not m then
		return
	end
	local week = m.bucket.week
	local uid = userIdOf(player)
	local all = true
	for _, board in ipairs(CFG().BOARDS) do
		local ok, v = bGet(board, week, uid)
		local m2 = mem[player]
		if m2 ~= m or m.bucket.week ~= week then
			return -- left or rolled over while reading
		end
		if ok then
			m.base[board] = math.max(m.base[board], v)
			if board == "power" then
				m.bucket.storedPower = math.max(m.bucket.storedPower, v)
			end
		else
			all = false
		end
	end
	m.baseRead = all
	m.readAt = clock()
end

local sendTo: (any) -> ()

-- Starts tracking a player with a profile (join, a late listener, the flag turning on). Idempotent. Yields (the join read).
local function join(player: any)
	if not Leaderboards.enabled() or mem[player] then
		return
	end
	if not Session.get(player) then
		return
	end
	local t = clock()
	local m: Mem = {
		bucket = newBucket(Leaderboards.weekId(), userIdOf(player), powerNow(player)),
		base = { time = 0, power = 0, cash = 0, bosses = 0 },
		baseRead = false,
		readAt = t,
		ptDay = nil,
		ptSec = 0,
		lastWall = t,
		lastFlush = t - math.random() * CFG().FLUSH_S, -- staggered first flush
		flushing = false,
	}
	mem[player] = m
	readBase(player)
	if mem[player] == m then
		sendTo(player)
	end
end
T.join = join

-- Sync (no yield): start tracking without the read, for listeners that fire before the join's own call (offline cash at join).
local function ensure(player: any): Mem?
	local m = mem[player]
	if m then
		return m
	end
	if not Leaderboards.enabled() or not Session.get(player) then
		return nil
	end
	task.spawn(join, player)
	return mem[player]
end

-- ---------------------------------------------------------------- writing
-- Sends a bucket's whole deltas and raised peak. tries > 1 waits 3 s between tries (leave, rollover, shutdown: nothing retries later).
local function flushBucket(b: Bucket, m: Mem?, tries: number): boolean
	inflight += 1
	local allOk = true
	for attempt = 1, tries do
		allOk = true
		for _, board in ipairs({ "time", "cash", "bosses" }) do
			local n = math.floor(b.pending[board] or 0) -- a bucket made before a board existed has no entry for it
			if n >= 1 then
				local ok, total = bIncr(board, b.week, b.userId, n)
				if ok then
					b.pending[board] -= n
					if m and m.bucket == b then
						m.base[board] = math.max(m.base[board] + n, total)
					end
				else
					allOk = false
				end
			end
		end
		local v = clampValue(b.peak)
		if v > b.storedPower and v > 0 then
			local ok, stored = bMax("power", b.week, b.userId, v)
			if ok then
				b.storedPower = math.max(v, stored)
				if m and m.bucket == b then
					m.base.power = math.max(m.base.power, stored, v)
				end
			else
				allOk = false
			end
		end
		if allOk or attempt == tries then
			break
		end
		task.wait(3)
	end
	inflight -= 1
	return allOk
end
T.flushBucket = flushBucket

local function flush(player: any): boolean
	local m = mem[player]
	if not m or m.flushing then
		return false
	end
	m.flushing = true
	m.lastFlush = clock()
	local ok = flushBucket(m.bucket, m, 1)
	m.flushing = false
	return ok
end
T.flush = flush

-- ---------------------------------------------------------------- sampling
local function sample(player: any)
	local m = mem[player]
	if not m then
		return
	end
	local C = CFG()
	local t = clock()
	local wall = math.max(0, t - m.lastWall)
	m.lastWall = t
	-- the playtime clock ticks on its own 5 s grid, so one of our samples may see up to about two of its ticks: the cap allows the
	-- wall time plus one tick, never a jump (a profile swapped in with hours more, the PlaytimeSeconds hook)
	local cap = (wall + C.TICK_S) * C.MAX_TICK_MULT
	local d = 0
	local PR = sys("PlaytimeRewards")
	local Rw = sys("Rewards")
	if C.TIME_SOURCE == "playtime" and PR and Rw and PR.enabled() then
		local day = Rw.today()
		local s = PR.secondsToday(player)
		if m.ptDay == nil then
			d = 0 -- the first sample is the baseline
		elseif m.ptDay == day then
			d = s - m.ptSec
		else
			d = s -- a new UTC day: the clock restarted at 0
		end
		m.ptDay, m.ptSec = day, s
	else
		m.ptDay = nil
		d = math.min(wall, C.TICK_S * C.MAX_TICK_MULT) -- connected time; a stalled server never adds a burst
	end
	m.bucket.pending.time += math.clamp(d, 0, cap)
	local pw = powerNow(player)
	if pw > m.bucket.peak then
		m.bucket.peak = pw
	end
end
T.sample = sample

-- The week turned while the player is here: the old week's bucket is flushed to the old week's stores (retried), the new week
-- starts from nothing (no carry) with the player's Power now as its first peak, and the new week's stored values are read.
local function rollover(player: any, week: number)
	local m = mem[player]
	if not m or m.bucket.week == week then
		return
	end
	local old = m.bucket
	m.bucket = newBucket(week, userIdOf(player), powerNow(player))
	m.base = { time = 0, power = 0, cash = 0, bosses = 0 }
	m.baseRead = false
	task.spawn(flushBucket, old, nil, 3)
	task.spawn(readBase, player)
end
T.rollover = rollover

-- Leave (Session.onLeaving, before the final profile write, and PlayerRemoving): last sample, then the bucket is flushed in the
-- background with retries; the memory goes at once. Never yields.
local function leave(player: any)
	counted[player] = nil
	local m = mem[player]
	if not m then
		return
	end
	pcall(sample, player)
	mem[player] = nil
	lastRequest[player] = nil
	T.lastState[player] = nil
	T.sends[player] = nil
	task.spawn(flushBucket, m.bucket, nil, 3)
end
T.leave = leave

-- ---------------------------------------------------------------- reading the top lists
local function resolveNames(ids: { number }): { [number]: string }
	local out: { [number]: string } = {}
	local need = {}
	local now = clock()
	for _, id in ipairs(ids) do
		local c = names[id]
		local here = id > 0 and Players:GetPlayerByUserId(id)
		if here then
			out[id] = here.DisplayName
			names[id] = { name = here.DisplayName, at = now }
		elseif c and now - c.at < CFG().NAME_CACHE_S then
			out[id] = c.name
		elseif id > 0 then
			table.insert(need, id)
		end
	end
	if #need > 0 then
		T.calls.names += 1
		local got: { [number]: string } = {}
		local fn = T.nameFn
		if fn then
			local ok, r = pcall(fn, need)
			if ok and type(r) == "table" then
				got = r
			end
		else
			local ok, infos = pcall(function()
				return UserService:GetUserInfosByUserIdsAsync(need)
			end)
			if ok and type(infos) == "table" then
				for _, info in ipairs(infos) do
					if type(info) == "table" and typeof(info.Id) == "number" then
						local n = if typeof(info.DisplayName) == "string" and info.DisplayName ~= "" then info.DisplayName else info.Username
						if typeof(n) == "string" and n ~= "" then
							got[info.Id] = n
						end
					end
				end
			end
		end
		for _, id in ipairs(need) do
			local n = got[id]
			if typeof(n) == "string" and n ~= "" then
				out[id] = string.sub(n, 1, 40)
				names[id] = { name = out[id], at = now }
			else
				-- unresolved (banned, deleted, the service down): the last name we had, else "" (the client shows the skin's word)
				out[id] = if names[id] then names[id].name else ""
			end
		end
	end
	for _, id in ipairs(ids) do
		if out[id] == nil then
			out[id] = if names[id] then names[id].name else ""
		end
	end
	return out
end
T.resolveNames = resolveNames

-- Studio: HFB_LbFake = 1..10 fake rows per board (the display agent's look hook; nothing is written).
local function fakeRows(n: number): { [string]: { Row } }
	local out = { time = {}, power = {}, cash = {}, bosses = {} }
	for i = 1, n do
		local id = -(1000 + i)
		table.insert(out.time, { rank = i, userId = id, name = ("Tester%d"):format(i), value = (11 - i) * 3 * 3600 + 17 * i })
		table.insert(out.power, { rank = i, userId = id, name = ("Tester%d"):format(i), value = math.floor(2.5e12 / i) })
		table.insert(out.cash, { rank = i, userId = id, name = ("Tester%d"):format(i), value = math.floor(9.87e14 / (i * i)) })
		table.insert(out.bosses, { rank = i, userId = id, name = ("Tester%d"):format(i), value = 1250 - 100 * i })
	end
	return out
end

-- Fetches the three top lists of the current week. A failed board keeps its last list (unless the week changed: then empty).
local function refresh(): boolean
	local week = Leaderboards.weekId()
	if topsWeek ~= week then
		for _, board in ipairs(CFG().BOARDS) do
			tops[board] = {}
			ranks[board] = {}
			fetched[board] = 0
		end
		topsWeek = week
	end
	T.refreshes += 1
	local fake = TestHooks.get("LbFake")
	if typeof(fake) == "number" and fake >= 1 then
		local f = fakeRows(math.clamp(math.floor(fake), 1, CFG().TOP_N))
		for _, board in ipairs(CFG().BOARDS) do
			tops[board] = f[board]
			local rk = {}
			for _, r in ipairs(f[board]) do
				rk[r.userId] = r.rank
			end
			ranks[board] = rk
			fetched[board] = #f[board]
		end
		return true
	end
	local allOk = true
	for _, board in ipairs(CFG().BOARDS) do
		local ok, rows = bTop(board, week, CFG().RANK_N)
		if ok then
			local ids = {}
			local rk = {}
			for i, r in ipairs(rows) do
				rk[r.userId] = i
				if i <= CFG().TOP_N then
					table.insert(ids, r.userId)
				end
			end
			local nm = resolveNames(ids) -- only the rows shown are named
			local list: { Row } = {}
			for i, r in ipairs(rows) do
				if i > CFG().TOP_N then
					break
				end
				table.insert(list, { rank = i, userId = r.userId, name = nm[r.userId] or "", value = clampValue(r.value) })
			end
			if topsWeek == week then
				tops[board] = list
				ranks[board] = rk
				fetched[board] = #rows
			end
		else
			allOk = false
		end
	end
	return allOk
end
T.refresh = refresh
T.ranks, T.fetched = ranks, fetched

-- ---------------------------------------------------------------- the payload
-- { weekId, endsAt, boards = { [board] = { top = { Row } (TOP_N), you = { value, rank?, beyond } } } } for this player (nil while off).
function Leaderboards.state(player: any): any?
	if not Leaderboards.enabled() then
		return nil
	end
	local week = Leaderboards.weekId()
	local uid = userIdOf(player)
	local boards = {}
	for _, board in ipairs(CFG().BOARDS) do
		local cur = topsWeek == week
		local top = if cur then tops[board] else {}
		local m = mem[player]
		local value = if m and m.bucket.week == week then Leaderboards.valueOf(player, board) else 0
		-- rank: from the last fetched top RANK_N (may lag the live value by one refresh); beyond: a value > 0 and not in a FULL fetch
		-- of RANK_N (a shorter list means the player's value is not written yet: no rank until the next refresh, beyond false)
		local rank: number? = if cur and value > 0 then ranks[board][uid] else nil
		local beyond = cur and value > 0 and rank == nil and fetched[board] >= CFG().RANK_N
		boards[board] = { top = top, you = { value = value, rank = rank, beyond = beyond } }
	end
	return { weekId = week, endsAt = Leaderboards.endsAt(week), boards = boards }
end

function sendTo(player: any)
	local s = Leaderboards.state(player)
	if not s then
		return
	end
	T.lastState[player] = s
	T.sends[player] = (T.sends[player] or 0) + 1
	if isReal(player) then
		Net.fire("Leaderboards", "State", player, s)
	end
end
Leaderboards.send = sendTo

local function sendAll()
	for player in pairs(mem) do
		pcall(sendTo, player)
	end
end
T.sendAll = sendAll

-- The c2s request: "send me the board again". Re-sends the cached payload; at most one answer per REQUEST_COOLDOWN_S.
local function request(player: any): boolean
	if not Leaderboards.enabled() or not mem[player] then
		T.refused += 1
		return false
	end
	local t = clock()
	local last = lastRequest[player]
	if last and t - last < CFG().REQUEST_COOLDOWN_S then
		T.refused += 1
		return false
	end
	lastRequest[player] = t
	sendTo(player)
	return true
end
T.request = request

-- ---------------------------------------------------------------- the loop
local loopGen = 0
local nextRefresh = 0

local function tick()
	local C = CFG()
	local t = clock()
	local week = Leaderboards.weekId()
	local list = {}
	for player in pairs(mem) do
		table.insert(list, player)
	end
	local rolled = false
	for _, player in ipairs(list) do
		local m = mem[player]
		if m then
			local ok, err = pcall(function()
				sample(player)
				if m.bucket.week ~= week then
					rollover(player, week)
					rolled = true
				elseif t - m.lastFlush >= C.FLUSH_S then
					task.spawn(flush, player)
				elseif not m.baseRead and t - m.readAt >= C.READ_RETRY_S then
					m.readAt = t
					task.spawn(readBase, player)
				end
			end)
			if not ok then
				warn("[HFB] Leaderboards tick: " .. tostring(err))
			end
		end
	end
	if rolled or topsWeek ~= week then
		nextRefresh = t + 5 -- the new week's lists soon (after the rollover's reads)
	end
	if t >= nextRefresh then
		nextRefresh = t + C.REFRESH_S + math.random() * C.REFRESH_JITTER_S
		task.spawn(function()
			refresh()
			sendAll()
		end)
	end
end
T.tick = tick

local function runLoop()
	loopGen += 1
	local gen = loopGen
	T.loopRunning = true
	nextRefresh = clock() + 2 + math.random() * CFG().REFRESH_JITTER_S
	task.spawn(function()
		while gen == loopGen do
			task.wait(CFG().TICK_S)
			if gen ~= loopGen then
				break
			end
			tick()
		end
	end)
end

local function turnOn()
	for _, player in ipairs(Players:GetPlayers()) do
		if Session.get(player) then
			task.spawn(join, player)
		end
	end
	runLoop()
	-- first lists without waiting a whole refresh
	task.spawn(function()
		refresh()
		sendAll()
	end)
end

local function turnOff()
	loopGen += 1
	T.loopRunning = false
	local list = {}
	for player in pairs(mem) do
		table.insert(list, player)
	end
	for _, player in ipairs(list) do
		leave(player) -- flushes in the background, forgets
	end
end

-- One capture for a won fight once its boss is on the player's head (origin "fight", same creature, a uid not counted before).
function captureFrom(player: any, f: any): boolean
	if not Leaderboards.enabled() then
		return true -- nothing to count; no retry
	end
	local Carry = sys("Carry")
	local c = if T.carryGet then T.carryGet(player) else (Carry and Carry.get(player))
	if type(c) ~= "table" or c.state ~= "carrying" or c.origin ~= "fight" or c.creatureId ~= f.creatureId or type(c.uid) ~= "string" then
		return false
	end
	if counted[player] == c.uid then
		return true
	end
	counted[player] = c.uid
	local m = mem[player] or ensure(player)
	if m then
		m.bucket.pending.bosses += 1
		T.captures += 1
	end
	return true
end
T.captureFrom = captureFrom
function T.onFightEnd(player: any, f: any, state: string)
	if state ~= "win" or type(f) ~= "table" then
		return
	end
	if not captureFrom(player, f) then
		task.defer(captureFrom, player, f)
	end
end

-- Listeners (connected once; each ignores players it does not track and does nothing while off).
local hooked = false
local function hook()
	if hooked then
		return
	end
	hooked = true
	Session.onEarned(function(player: any, n: number)
		if not Leaderboards.enabled() or typeof(n) ~= "number" or n ~= n or n <= 0 or n == math.huge then
			return
		end
		local m = mem[player] or ensure(player)
		if m then
			m.bucket.pending.cash += n
		end
	end)
	Session.onChanged(function(player: any, k: string, value: any)
		if k ~= "power" or typeof(value) ~= "number" or value ~= value or not Leaderboards.enabled() then
			return
		end
		local m = mem[player] or ensure(player)
		if m and value > m.bucket.peak then
			m.bucket.peak = value
		end
	end)
	Session.onLeaving(function(player: any)
		leave(player)
	end)
	-- bosses (TEAM CALL LB-4): a won fight whose boss went onto the player's head = one capture (Fight.onEnd "win" + Carry.get, both
	-- public; no edit to Fight or Carry). Carry's own onEnd listener (Carry.begin, sync) is registered first and Fight spawns the
	-- listeners in order, so the carry is normally there already; else one deferred look. The carry's uid is counted once, so a
	-- re-grab after a drop never counts again. GrantBoss, crate, spot and bought bosses never pass through a fight win.
	local Fight = sys("Fight")
	if Fight and type(Fight.onEnd) == "function" then
		Fight.onEnd(function(player: any, f: any, state: string)
			T.onFightEnd(player, f, state)
		end)
	end
end
T.hook = hook

local started = false
function Leaderboards.start()
	if started then
		return
	end
	started = true
	hook()
	-- The request is connected even while off, so an off feature refuses (sends nothing) instead of erroring.
	Net.onServerEvent("Leaderboards", "State", function(player, _payload)
		request(player)
	end)
	Session.onJoin(function(player: Player)
		if typeof(player) == "Instance" and Leaderboards.enabled() then
			join(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		leave(player)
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
		TestHooks.onSet("LbRefresh", function(_v)
			if Leaderboards.enabled() then
				refresh()
				sendAll()
			end
		end)
	end
	-- shutdown: every tracked player's bucket goes out; wait for the writes in flight (Session's own BindToClose runs too)
	game:BindToClose(function()
		local list = {}
		for player in pairs(mem) do
			table.insert(list, player)
		end
		for _, player in ipairs(list) do
			leave(player)
		end
		local t0 = os.clock()
		task.wait()
		while inflight > 0 and os.clock() - t0 < CFG().SHUTDOWN_WAIT_S do
			task.wait(0.25)
		end
	end)
	if Leaderboards.enabled() then
		turnOn()
	end
end

return Leaderboards
