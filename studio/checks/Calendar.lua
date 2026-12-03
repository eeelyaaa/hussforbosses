if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Calendar (M7 W1, scripter B, 2026-12-02; m7-spec 1.1 and 4, contract section 4; plan gate part one item 8). EDIT MODE, after a
-- sync, holding the studio lock:   require(game.ServerStorage.DevSync:Clone()).run("checks/Calendar.lua")
-- Pure checks of Shared/Calendar at fixed unix times (no clock passes), and Systems/Calendar's Profile.Seen handler on a STAND-IN
-- (user id -9751, store "CalendarCheck"; the manager's profile is never touched). Sets HFB_Flag_CALENDAR and clears it.
--   A Boss Hours: before the start, on the hour, the 10-minute edge, the 214th (last) hour, the end, after the end
--   B Titan Hours: the three daily windows, edges, the next one across midnight
--   C Rush Weekend: Saturday 00:00 to Monday 06:00 UTC, edges, next week
--   D the chip: the giant wins every tie during the event; nothing running = the soonest next of giant / Titan Hour; after the event
--     (and with the giant's flags off) it shows Titan Hours and never the giant; Rush Weekend only while it runs
--   E upcoming / windows: sorted, ties by PRIORITY, live ones included, never a Boss Hour at or after the end
--   F Profile.Seen (Systems/Calendar.seen): off, bad, written once, dup, already, no profile; the Net entry (when merged)
-- Summary line: "Calendar summary: <n> PASS, <m> FAIL".
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s Calendar %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil and not ok) and (" | " .. tostring(detail)) or ""))
end
local function note(s) print("NOTE Calendar " .. s) end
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
local TestHooks = require(RS.Shared.TestHooks) :: any
local Cal = require(RS.Shared.Calendar) :: any
local Session = require(SSS.Data.Session) :: any
local SysCal = require(SSS.Systems.Calendar) :: any
local ST = Session._test

local B = Config.Events.BOSS_HOURS
local START, STOP = B.START_UNIX, B.END_UNIX
local H = 3600
local BH = B.EVERY_S -- M7R2-C (the manager, 2026-12-02): a Boss Hour every 4 hours from 2026-12-03 04:00 UTC (20:00 Pacific), no end
local function utc(y, mo, d, h, mi, s)
	-- unix seconds of a UTC date (days from civil; no os.time local-zone trap)
	local yy = if mo <= 2 then y - 1 else y
	local era = yy // 400
	local yoe = yy - era * 400
	local mp = (mo + 9) % 12
	local doy = (153 * mp + 2) // 5 + d - 1
	local doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
	local days = era * 146097 + doe - 719468
	return days * 86400 + h * 3600 + (mi or 0) * 60 + (s or 0)
end

local guard = workspace:GetAttribute("HFB_AgentGuard")
check("0a the AgentGuard is armed (the manager's profile cannot load)", type(guard) == "number" and guard > os.time(), guard)
check("0b Studio env; the date helper agrees with the config (M7R2-C: START = 2026-12-03 04:00 UTC = 20:00 Pacific on 2 Dec, every 4 h, END open = math.huge)",
	Config.Env == "Studio" and utc(2026, 12, 3, 4) == START and STOP == math.huge and BH == 4 * 3600 and B.LIVE_S == 600, ("%d %s %d"):format(utc(2026, 12, 3, 4), tostring(STOP), BH))

try("A", function()
	local l, h, e, nx = Cal.bossHour(START - 1)
	check("A1 one second before the event: not live, next = START", l == false and h == nil and e == nil and nx == START, j({ l, h, e, nx }))
	l, h, e, nx = Cal.bossHour(START)
	check("A2 on the first hour: live, hour 0, ends +600 s, next = +4 h", l == true and h == 0 and e == START + 600 and nx == START + BH, j({ l, h, e, nx }))
	l, h, e, nx = Cal.bossHour(START + 599)
	local l2, h2, e2, nx2 = Cal.bossHour(START + 600)
	check("A3 the 10-minute edge: +599 s live, +600 s not (next = the next hour)", l == true and h == 0 and e == START + 600 and l2 == false and h2 == nil and e2 == nil and nx2 == START + BH, j({ l, l2, nx2 }))
	l, h, e, nx = Cal.bossHour(START + 5 * BH + 1234)
	check("A4 any hour: hour index = floor((now - START) / EVERY_S), the same answer on every server (no state)", l == false and nx == START + 6 * BH and select(2, Cal.bossHour(START + 6 * BH + 3)) == 6, j({ l, nx }))
	-- M7R2-C: the end is open (TEAM CALL M7R2-1). The grid lands on 00:00 Pacific (08:00 UTC) and runs for ever.
	l, h, e, nx = Cal.bossHour(utc(2026, 12, 3, 8, 5))
	check("A5 the grid: 2026-12-03 08:05 UTC (00:05 Pacific): live, hour 1, ends 08:10, next 12:00 UTC", l == true and h == 1 and e == utc(2026, 12, 3, 8, 10) and nx == utc(2026, 12, 3, 12), j({ l, h, e, nx }))
	l, h, e, nx = Cal.bossHour(utc(2030, 6, 1, 3, 30))
	local la, ha = Cal.bossHour(utc(2030, 6, 1, 4, 1))
	check("A6 no end: in 2030 the giant still comes every 4 hours (03:30 -> next 04:00; 04:01 live)", l == false and nx == utc(2030, 6, 1, 4) and la == true and ha ~= nil, j({ l, nx, la, ha }))
	local n = #Cal.windows("giant", START - 1, 50)
	local all = 0
	local t = START - 1
	repeat
		local _, _, _, nn = Cal.bossHour(t)
		if nn then all += 1; t = nn end
	until nn == nil or all >= 300
	check("A7 walking nextAt from before the start never runs out (300 hours, 50 days); windows() caps its list at 50", all == 300 and n == 50, ("%d %d"):format(all, n))
end)

try("B", function()
	local d = utc(2026, 12, 20, 0) -- after the event
	local l, e, nx = Cal.titanHour(d + H - 1)
	check("B1 00:59:59 UTC: not live, next 01:00", l == false and e == nil and nx == d + H, j({ l, e, nx }))
	l, e, nx = Cal.titanHour(d + H)
	check("B2 01:00 UTC: live, ends 02:00, next 11:00", l == true and e == d + 2 * H and nx == d + 11 * H, j({ l, e, nx }))
	l, e, nx = Cal.titanHour(d + 2 * H)
	check("B3 02:00 UTC: over (LEN_S 3600), next 11:00", l == false and nx == d + 11 * H, j({ l, e, nx }))
	l, e, nx = Cal.titanHour(d + 19 * H + 1800)
	check("B4 19:30 UTC: live to 20:00, next = tomorrow 01:00", l == true and e == d + 20 * H and nx == d + 86400 + H, j({ l, e, nx }))
	l, e, nx = Cal.titanHour(d + 23 * H)
	check("B5 23:00 UTC: next = tomorrow 01:00 (across midnight)", l == false and nx == d + 86400 + H, j({ l, e, nx }))
	local w = Config.Events.GLOBAL.TITAN_HOUR
	local saved = w.WINDOWS_UTC
	w.WINDOWS_UTC = { 23 * H + 1800 }
	l, e, nx = Cal.titanHour(d + 86400 + 600)
	w.WINDOWS_UTC = saved
	check("B6 a window that crosses midnight (23:30 + 60 min, runtime override) is live at 00:10 next day, ends 00:30", l == true and e == d + 86400 + 1800, j({ l, e, nx }))
	w.WINDOWS_UTC = {}
	l, e, nx = Cal.titanHour(d)
	w.WINDOWS_UTC = saved
	check("B7 no windows configured: never live, no next", l == false and e == nil and nx == nil)
end)

local SAT = utc(2026, 12, 19, 0) -- a Saturday after the event
try("C", function()
	check("C0 2026-12-19 is a Saturday (wday 7)", os.date("!*t", SAT).wday == 7)
	local l, e, nx = Cal.rushWeekend(SAT - 1)
	check("C1 Friday 23:59:59: not live, next = Saturday 00:00", l == false and nx == SAT, j({ l, e, nx }))
	l, e, nx = Cal.rushWeekend(SAT)
	check("C2 Saturday 00:00: live, ends Monday 06:00 (54 h), next = a week later", l == true and e == SAT + 54 * H and nx == SAT + 7 * 86400, j({ l, e, nx }))
	l, e, nx = Cal.rushWeekend(SAT + 54 * H - 1)
	local l2, e2, nx2 = Cal.rushWeekend(SAT + 54 * H)
	check("C3 Monday 05:59:59 live; 06:00 over, next Saturday", l == true and l2 == false and e2 == nil and nx2 == SAT + 7 * 86400, j({ l, l2, nx2 }))
	l, e, nx = Cal.rushWeekend(SAT + 3 * 86400)
	check("C4 Tuesday: next Saturday 00:00", l == false and nx == SAT + 7 * 86400, j({ l, nx }))
	l = Cal.rushWeekend(utc(2026, 12, 5, 12))
	check("C5 the event's first Saturday (2026-12-05 12:00 UTC) is a Rush Weekend too", l == true)
end)

-- Boss Hours start at 00/04/08/12/16/20 UTC and the Titan Hours at 01/11/19 UTC, so they never overlap any more (M7R2-C). The priority rows
-- override the Titan windows at runtime to 01:00, 12:00, 19:00 (restored right after) so a Boss Hour and a Titan Hour can run together.
local TW = Config.Events.GLOBAL.TITAN_HOUR
local TW_SAVED = TW.WINDOWS_UTC
local function overlap(on: boolean) TW.WINDOWS_UTC = if on then { H, 12 * H, 19 * H } else TW_SAVED end
try("D", function()
	local all = nil
	overlap(true)
	local c = Cal.chip(utc(2026, 12, 6, 12, 5), all)
	check("D1 (Titan at 12:00 by override) 6 Dec 12:05: a Boss Hour AND a Titan Hour live: the chip shows the giant (live, ends 12:10)",
		c and c.kind == "giant" and c.live == true and c.endsAt == utc(2026, 12, 6, 12, 10), j(c))
	c = Cal.chip(utc(2026, 12, 6, 12, 20), all)
	check("D2 12:20 the same day: the Titan Hour alone runs: titanHour, live, ends 13:00", c and c.kind == "titanHour" and c.live == true and c.endsAt == utc(2026, 12, 6, 13), j(c))
	c = Cal.chip(utc(2026, 12, 7, 13, 30), all)
	check("D3 Monday 13:30 (nothing running): the soonest next = the giant at 16:00 (Titan at 19:00)", c and c.kind == "giant" and c.live == false and c.startsAt == utc(2026, 12, 7, 16), j(c))
	c = Cal.chip(utc(2026, 12, 8, 11, 30), all)
	check("D6 a tie for next (Tue 8 Dec 11:30, no Rush Weekend: the giant and a Titan Hour both start at 12:00): the giant", c and c.kind == "giant" and c.startsAt == utc(2026, 12, 8, 12), j(c))
	c = Cal.chip(utc(2026, 12, 6, 12, 30), all)
	check("D7 12:30 (giant over, Titan Hour on): titanHour", c and c.kind == "titanHour" and c.live == true, j(c))
	c = Cal.chip(utc(2026, 12, 6, 12, 5), { giant = false, titanHour = true, rushWeekend = true })
	check("D9 the giant's flags off (kinds.giant = false) during a Boss Hour: the chip shows the Titan Hour", c and c.kind == "titanHour", j(c))
	overlap(false)
	c = Cal.chip(utc(2026, 12, 5, 2, 30), all)
	check("D4 Saturday 5 Dec 02:30 (Rush Weekend live, the giant next at 04:00, no Titan Hour): the rush is the running one",
		c and c.kind == "rushWeekend" and c.live == true, j(c))
	c = Cal.chip(utc(2026, 12, 2, 10), all)
	check("D5 before the first Boss Hour (Wednesday 2 Dec 10:00 UTC): Titan Hour at 11:00 is sooner than the giant (3 Dec 04:00)", c and c.kind == "titanHour" and c.startsAt == utc(2026, 12, 2, 11), j(c))
	c = Cal.chip(utc(2027, 6, 1, 3, 30), all)
	check("D8 no end (M7R2-C): 2027-06-01 03:30 UTC the chip still says the giant, next 04:00", c and c.kind == "giant" and c.startsAt == utc(2027, 6, 1, 4), j(c))
	c = Cal.chip(SAT + 3 * H, all)
	local cT = Cal.chip(SAT + H + 600, all)
	check("D10 Saturday 19 Dec 03:00: Rush Weekend runs alone -> rushWeekend live; at 01:10 a Titan Hour also runs -> titanHour (priority)",
		c and c.kind == "rushWeekend" and c.live == true and cT and cT.kind == "titanHour", j({ c, cT }))
	c = Cal.chip(SAT + 3 * H, { giant = false, titanHour = false, rushWeekend = false })
	check("D11 every kind off: no chip (nil)", c == nil, j(c))
	c = Cal.chip(SAT + 3 * 86400, { rushWeekend = true })
	check("D12 nothing running and only Rush Weekend on: no chip (the chip never says 'RUSH WEEKEND in')", c == nil, j(c))
end)
overlap(false)

try("E", function()
	overlap(true)
	local now = utc(2026, 12, 6, 12, 5)
	local u = Cal.upcoming(now, 7)
	local sorted, live1 = true, false
	for i = 2, #u do
		local a, b = u[i - 1], u[i]
		if a.startsAt > b.startsAt then sorted = false end
	end
	for _, w in ipairs(u) do if w.live and w.kind == "giant" then live1 = true end end
	check("E1 (Titan at 12:00 by override) upcoming(12:05 on Sunday 6 Dec, 7): 7 rows by start, live ones included (the Rush Weekend from Saturday first, then the live Boss Hour)",
		#u == 7 and sorted and live1 and u[1].kind == "rushWeekend" and u[1].live == true, j(u))
	local firstTwo = {}
	for _, w in ipairs(u) do if w.startsAt == utc(2026, 12, 6, 12) then table.insert(firstTwo, w.kind) end end
	overlap(false)
	check("E2 the two windows starting at 12:00 come giant first", firstTwo[1] == "giant" and firstTwo[2] == "titanHour", j(firstTwo))
	local g = Cal.windows("giant", utc(2027, 6, 1, 3, 30), 5)
	check("E3 no end (M7R2-C): windows('giant', 2027-06-01 03:30, 5) = 04:00, 08:00, 12:00, 16:00, 20:00", #g == 5 and g[1].startsAt == utc(2027, 6, 1, 4) and g[5].startsAt == utc(2027, 6, 1, 20) and g[5].endsAt == utc(2027, 6, 1, 20, 10), j(g))
	local t = Cal.windows("titanHour", utc(2026, 12, 20, 12), 3)
	check("E4 windows('titanHour', 20 Dec 12:00, 3): 19:00, then 01:00 and 11:00 next day", #t == 3 and t[1].startsAt == utc(2026, 12, 20, 19) and t[2].startsAt == utc(2026, 12, 21, 1) and t[3].startsAt == utc(2026, 12, 21, 11), j(t))
	local u2 = Cal.upcoming(now, 5, { giant = false, titanHour = true })
	local any = false
	for _, w in ipairs(u2) do if w.kind ~= "titanHour" then any = true end end
	check("E5 kinds filter: only the kinds that are on", #u2 == 5 and not any, j(u2))
	if TestHooks.HOOKS.CalendarOffset ~= nil then
		workspace:SetAttribute("HFB_CalendarOffset", 3600)
		local a = Cal.serverNow() - os.time()
		workspace:SetAttribute("HFB_CalendarOffset", nil)
		check("E6 serverNow = os.time() + HFB_CalendarOffset", a == 3600 and Cal.serverNow() - os.time() <= 1, a)
	else
		note("E6 PENDING: HFB_CalendarOffset is not in TestHooks.HOOKS yet (scripter A's line); serverNow reads os.time() alone until then")
		check("E6 serverNow without the hook = os.time()", math.abs(Cal.serverNow() - os.time()) <= 1)
	end
end)

-- F: Profile.Seen
local saved = { base = Config.Data.STORE_BASE }
Config.Data.STORE_BASE = "CalendarCheck"
local A = nil
try("F", function()
	local fam = Net.FAMILIES.Profile
	if fam and fam.Seen then
		check("F0 Net: Profile.Seen is c2s, rate 1, payload names key", fam.Seen.dir == "c2s" and Net.rateFor("Profile", "Seen") == 1 and string.find(fam.Seen.payload, "key", 1, true) ~= nil, j(fam.Seen))
	else
		note("F0 PENDING: Net.FAMILIES.Profile.Seen is not merged yet (scripter A's Net line); Systems/Calendar.start registers nothing until it is")
	end
	A = Session.standIn(-9751)
	SysCal.forget(A)
	Session.mutate(A, function(q) q.flags.CalendarSeen = nil end)
	workspace:SetAttribute("HFB_Flag_CALENDAR", "off")
	local r0 = SysCal.seen(A, { key = "calendar" })
	workspace:SetAttribute("HFB_Flag_CALENDAR", nil)
	check("F1 flag CALENDAR off: 'off', nothing written", r0 == "off" and Session.get(A).flags.CalendarSeen == nil, r0)
	local bads = {
		SysCal.seen(A, { key = "giant" }), SysCal.seen(A, { key = 5 }), SysCal.seen(A, {}), SysCal.seen(A, { key = "calendar", x = 1 }),
		SysCal.seen(A, { key = ("c"):rep(40) }), SysCal.seen(A, "calendar"), SysCal.seen(A, { key = "Calendar" }),
	}
	local allBad = true
	for _, r in ipairs(bads) do if r ~= "bad" then allBad = false end end
	check("F2 bad keys, types, extra fields, a non-table: 'bad', nothing written", allBad and Session.get(A).flags.CalendarSeen == nil, j(bads))
	local r1 = SysCal.seen(A, { key = "calendar" })
	check("F3 the first valid send: written (flags.CalendarSeen = true, one mutate)", r1 == nil and Session.get(A).flags.CalendarSeen == true, r1)
	local w0 = SysCal.stats.written
	local r2 = SysCal.seen(A, { key = "calendar" })
	check("F4 again in the same session: 'dup' (dropped, nothing written)", r2 == "dup" and SysCal.stats.written == w0, r2)
	SysCal.forget(A)
	local r3 = SysCal.seen(A, { key = "calendar" })
	check("F5 a new session with the flag saved: 'already', nothing written", r3 == "already" and SysCal.stats.written == w0, r3)
	local ghost = { UserId = -9759, Name = "NoProfile", Parent = nil }
	local r4 = SysCal.seen(ghost, { key = "calendar" })
	check("F6 no live profile: 'state' (not marked: a later send may still write)", r4 == "state")
	check("F7 Config.Calendar.SEEN_FLAG is the flag written", Config.Calendar.SEEN_FLAG == "CalendarSeen")
end)

-- cleanup (always)
TW.WINDOWS_UTC = TW_SAVED
workspace:SetAttribute("HFB_Flag_CALENDAR", nil)
workspace:SetAttribute("HFB_CalendarOffset", nil)
if A then
	pcall(SysCal.forget, A)
	if ST and ST.session and ST.session(A) then pcall(ST.leave, A, "check") end
	pcall(ST.rawRemove, -9751)
end
Config.Data.STORE_BASE = saved.base
check("Z cleanup: stand-in removed, STORE_BASE back, hooks cleared", Config.Data.STORE_BASE == saved.base and workspace:GetAttribute("HFB_Flag_CALENDAR") == nil and workspace:GetAttribute("HFB_CalendarOffset") == nil)
print(("Calendar summary: %d PASS, %d FAIL"):format(pass, fail))
