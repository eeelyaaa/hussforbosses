--!strict
-- Shared/Calendar (M7 W1, scripter B, 2026-12-02; m7-spec 1.1 and 4.1, contract requirements/m7-contract.md section 4): WHEN the
-- calendar's windows run. Pure: every function takes `now` (unix seconds) and reads Config.Events; nothing here yields, keeps state
-- or reads a flag. The server passes Calendar.serverNow() (os.time() + the Studio hook HFB_CalendarOffset) and decides which kinds
-- are on (flags GIANT + BOSS_HOURS for the giant, CALENDAR for Titan Hours and Rush Weekend); clients never compute their own
-- windows, they format the times Events.State sends.
--   Boss Hours (event only): hour index h = floor((now - START_UNIX) / EVERY_S); live while (now - START_UNIX) % EVERY_S < LIVE_S
--     and START_UNIX <= now < END_UNIX. No hour starts at or after END_UNIX (214 hours, the last 2026-12-14 11:00 UTC).
--   Titan Hours: daily at each WINDOWS_UTC offset (seconds after UTC midnight) for LEN_S. A window that crosses midnight works.
--   Rush Weekend: from START_WDAY (os.date("!*t").wday: Sunday 1 .. Saturday 7) at START_S for LEN_S, every week.
-- Functions (contract section 4):
--   Calendar.bossHour(now)    -> (live, hour?, endsAt?, nextAt?)   hour = index of the live hour (nil when none is live)
--   Calendar.titanHour(now)   -> (live, endsAt?, nextAt?)
--   Calendar.rushWeekend(now) -> (live, endsAt?, nextAt?)
--     nextAt = the start of the next window AFTER now that is not the live one (nil when there is none: after the event, or no
--     Titan windows configured).
--   Calendar.upcoming(now, n, kinds?) -> { { kind, startsAt, endsAt, live } }: the live windows and the next ones, by start time
--     (ties: Config.Calendar.PRIORITY order), at most n. kinds = { giant = bool, titanHour = bool, rushWeekend = bool } (nil = all).
--   Calendar.windows(kind, now, n) -> { { kind, startsAt, endsAt, live } }: one kind's live window (if any) and its next ones.
--   Calendar.chip(now, kinds?) -> { kind, live, startsAt, endsAt }?: what the HUD chip shows. Something running: the first live kind
--     in PRIORITY (the giant wins every tie during the event). Nothing running: the soonest next start among NEXT_KINDS (giant,
--     titanHour; the spec's chip never says "RUSH WEEKEND in"), ties by PRIORITY. After the event the giant has no next window,
--     so the chip switches to Titan Hours by itself.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local TestHooks = require(Shared:WaitForChild("TestHooks")) :: any

local Calendar = {}

local DAY = 86400
local WEEK = 7 * DAY

Calendar.KINDS = { "giant", "titanHour", "rushWeekend" }
Calendar.NEXT_KINDS = { giant = true, titanHour = true } -- kinds the chip names as "<KIND> in <time>" when nothing runs
local DEFAULT_PRIORITY = { "giant", "titanHour", "rushWeekend" }

export type Window = { kind: string, startsAt: number, endsAt: number, live: boolean }

local function int(x: any): number?
	if typeof(x) ~= "number" or x ~= x or math.abs(x) == math.huge then
		return nil
	end
	return math.floor(x)
end

-- The server's calendar clock: os.time() plus the Studio hook CalendarOffset (seconds; nil outside Studio and while the hook is not
-- in TestHooks.HOOKS). Server only in practice (a client never computes windows).
function Calendar.serverNow(): number
	local off = 0
	if TestHooks.HOOKS and TestHooks.HOOKS.CalendarOffset ~= nil then
		off = int(TestHooks.get("CalendarOffset")) or 0
	end
	return os.time() + off
end

local function priority(): { string }
	local C = Config.Calendar
	local p = C and C.PRIORITY
	if type(p) == "table" and #p > 0 then
		return p
	end
	return DEFAULT_PRIORITY
end

local function rank(kind: string): number
	for i, k in ipairs(priority()) do
		if k == kind then
			return i
		end
	end
	return 99
end

-- ------------------------------------------------------------------------------------------------ Boss Hours
local function bossCfg(): (number, number, number, number)
	local B = Config.Events.BOSS_HOURS
	return B.START_UNIX, B.END_UNIX, B.EVERY_S, B.LIVE_S
end

-- start of Boss Hour index h, or nil when it does not exist (h < 0 or it starts at or after END_UNIX)
local function bossStart(h: number): number?
	local start, stop, every = bossCfg()
	if h < 0 then
		return nil
	end
	local s = start + h * every
	if s >= stop then
		return nil
	end
	return s
end

function Calendar.bossHour(now: number): (boolean, number?, number?, number?)
	local start, stop, every, liveS = bossCfg()
	now = int(now) or 0
	if now < start then
		return false, nil, nil, start
	end
	if now >= stop then
		return false, nil, nil, nil
	end
	local h = (now - start) // every
	local s = start + h * every
	local live = now - s < liveS
	local nextAt = bossStart(h + 1)
	if live then
		return true, h, math.min(s + liveS, stop), nextAt
	end
	return false, nil, nil, nextAt
end

-- ------------------------------------------------------------------------------------------------ Titan Hours
local function titanCfg(): ({ number }, number)
	local T = Config.Events.GLOBAL.TITAN_HOUR
	local wins = {}
	if type(T.WINDOWS_UTC) == "table" then
		for _, w in ipairs(T.WINDOWS_UTC) do
			local v = int(w)
			if v then
				table.insert(wins, v)
			end
		end
	end
	table.sort(wins)
	return wins, int(T.LEN_S) or 3600
end

-- every Titan window [s, e) that starts from `fromDay` to `toDay` (UTC day indices), by start
local function titanWindows(fromDay: number, toDay: number): { { number } }
	local wins, len = titanCfg()
	local out = {}
	for d = fromDay, toDay do
		for _, w in ipairs(wins) do
			local s = d * DAY + w
			table.insert(out, { s, s + len })
		end
	end
	table.sort(out, function(a, b)
		return a[1] < b[1]
	end)
	return out
end

function Calendar.titanHour(now: number): (boolean, number?, number?)
	now = int(now) or 0
	local wins, len = titanCfg()
	if #wins == 0 or len <= 0 then
		return false, nil, nil
	end
	local d = now // DAY
	local live, endsAt, liveStart = false, nil :: number?, nil :: number?
	-- windows from up to (len / DAY + 1) days back can still be live
	local back = len // DAY + 1
	for _, wnd in ipairs(titanWindows(d - back, d + 1)) do
		if wnd[1] <= now and now < wnd[2] then
			-- overlapping windows (a config error): the one that ends last
			if not live or wnd[2] > (endsAt :: number) then
				live, endsAt, liveStart = true, wnd[2], wnd[1]
			end
		end
	end
	local nextAt = nil
	for _, wnd in ipairs(titanWindows(d, d + 2)) do
		if wnd[1] > now and wnd[1] ~= liveStart then
			nextAt = wnd[1]
			break
		end
	end
	return live, endsAt, nextAt
end

-- ------------------------------------------------------------------------------------------------ Rush Weekend
local function wdayOf(day: number): number
	-- unix day 0 (1970-01-01) was a Thursday = wday 5 (Sunday 1)
	return ((day + 4) % 7) + 1
end

-- the start of the latest Rush Weekend that started at or before now
local function rushLastStart(now: number): number
	local R = Config.Events.RUSH_WEEKEND
	local d = now // DAY
	local off = (wdayOf(d) - (int(R.START_WDAY) or 7)) % 7
	local s = (d - off) * DAY + (int(R.START_S) or 0)
	if s > now then
		s -= WEEK
	end
	return s
end

function Calendar.rushWeekend(now: number): (boolean, number?, number?)
	now = int(now) or 0
	local R = Config.Events.RUSH_WEEKEND
	local len = int(R.LEN_S) or 0
	if len <= 0 then
		return false, nil, nil
	end
	local s = rushLastStart(now)
	local nextAt = s + WEEK
	if now < s + len then
		return true, s + len, nextAt
	end
	return false, nil, nextAt
end

-- ------------------------------------------------------------------------------------------------ lists and the chip
local function on(kinds: { [string]: boolean }?, kind: string): boolean
	return kinds == nil or kinds[kind] == true
end

-- One kind's live window (if any) and the next ones, at most n.
function Calendar.windows(kind: string, now: number, n: number): { Window }
	now = int(now) or 0
	n = math.clamp(int(n) or 0, 0, 50)
	local out: { Window } = {}
	if n == 0 then
		return out
	end
	if kind == "giant" then
		local start, _, every, liveS = bossCfg()
		local h = if now < start then 0 else (now - start) // every
		while #out < n do
			local s = bossStart(h)
			if not s then
				break
			end
			local e = math.min(s + liveS, Config.Events.BOSS_HOURS.END_UNIX)
			if e > now then
				table.insert(out, { kind = kind, startsAt = s, endsAt = e, live = s <= now })
			end
			h += 1
		end
	elseif kind == "titanHour" then
		local wins, len = titanCfg()
		if #wins == 0 or len <= 0 then
			return out
		end
		local d = now // DAY - (len // DAY + 1)
		while #out < n do
			for _, w in ipairs(wins) do
				local s = d * DAY + w
				if s + len > now and #out < n then
					table.insert(out, { kind = kind, startsAt = s, endsAt = s + len, live = s <= now })
				end
			end
			d += 1
		end
		table.sort(out, function(a, b)
			return a.startsAt < b.startsAt
		end)
	elseif kind == "rushWeekend" then
		local len = int(Config.Events.RUSH_WEEKEND.LEN_S) or 0
		if len <= 0 then
			return out
		end
		local s = rushLastStart(now)
		if s + len <= now then
			s += WEEK
		end
		while #out < n do
			table.insert(out, { kind = kind, startsAt = s, endsAt = s + len, live = s <= now })
			s += WEEK
		end
	end
	return out
end

local function byStartThenPriority(a: Window, b: Window): boolean
	if a.startsAt ~= b.startsAt then
		return a.startsAt < b.startsAt
	end
	return rank(a.kind) < rank(b.kind)
end

-- The live windows and the next ones across the kinds that are on, by start time (ties by PRIORITY), at most n.
function Calendar.upcoming(now: number, n: number, kinds: { [string]: boolean }?): { Window }
	n = math.clamp(int(n) or 0, 0, 50)
	local all: { Window } = {}
	for _, kind in ipairs(Calendar.KINDS) do
		if on(kinds, kind) then
			for _, w in ipairs(Calendar.windows(kind, now, n)) do
				table.insert(all, w)
			end
		end
	end
	table.sort(all, byStartThenPriority)
	local out: { Window } = {}
	for i = 1, math.min(n, #all) do
		out[i] = all[i]
	end
	return out
end

-- What the chip shows (see the header). nil when no kind is on, or nothing is live and nothing is next.
function Calendar.chip(now: number, kinds: { [string]: boolean }?): Window?
	now = int(now) or 0
	local live: { [string]: { number } } = {}
	local nexts: { [string]: { number } } = {}
	if on(kinds, "giant") then
		local l, _, e, nx = Calendar.bossHour(now)
		if l then
			local _, h = Calendar.bossHour(now)
			local s = bossStart(h :: number) :: number
			live.giant = { s, e :: number }
		end
		if nx then
			nexts.giant = { nx, math.min(nx + Config.Events.BOSS_HOURS.LIVE_S, Config.Events.BOSS_HOURS.END_UNIX) }
		end
	end
	if on(kinds, "titanHour") then
		local l, e, nx = Calendar.titanHour(now)
		local _, len = titanCfg()
		if l then
			live.titanHour = { (e :: number) - len, e :: number }
		end
		if nx then
			nexts.titanHour = { nx, nx + len }
		end
	end
	if on(kinds, "rushWeekend") then
		local l, e, nx = Calendar.rushWeekend(now)
		local len = int(Config.Events.RUSH_WEEKEND.LEN_S) or 0
		if l then
			live.rushWeekend = { (e :: number) - len, e :: number }
		end
		if nx then
			nexts.rushWeekend = { nx, nx + len }
		end
	end
	for _, kind in ipairs(priority()) do
		local w = live[kind]
		if w then
			return { kind = kind, live = true, startsAt = w[1], endsAt = w[2] }
		end
	end
	local best: Window? = nil
	for kind, w in pairs(nexts) do
		if Calendar.NEXT_KINDS[kind] then
			local cand: Window = { kind = kind, live = false, startsAt = w[1], endsAt = w[2] }
			if best == nil or byStartThenPriority(cand, best :: Window) then
				best = cand
			end
		end
	end
	return best
end

return Calendar
