--!strict
-- Systems/Events: Titan and Rare Rush, one server (F10). Filled by M4-F10-1 (scripter, opus, 2026-11-28) from the
-- M3-FC-1 stub. Spec: requirements/m3-feedback-design.md section 6 (D 6.1, 6.2; 6.3 is M5); contract:
-- requirements/m3-feedback-contract.md sections 0, 1, 6; evidence: verification/m4-f10-events-server.md.
--
-- The server decides everything, on the server clock (Zones.now): when a Titan is announced and spawns, which zone and
-- creature, when it leaves, who has beaten it, when a Rare Rush runs and where. Nothing c2s: no client can start, end,
-- extend or shape an event (the two s2c remotes get a sink that only counts what a client sends them).
--
-- Schedule (TEAM CALL M4-F10-1-1): the clock starts at the FIRST PLAYER'S ARRIVAL on the server (an empty server
-- schedules nothing), so the first Titan comes no earlier than TITAN.MIN_GAP_S (15 min) of that player's session: by
-- then a new player has fought in zone 1 (the first room) for several minutes, and the Titan's zone is the highest
-- HOME zone any present player has beaten (1 if none). Then (D 6.1) every ROLL_EVERY_S the server rolls ROLL_CHANCE
-- once MIN_GAP_S has passed since the last Titan SPAWNED; at SURE_AT_S since it, one comes for sure. A roll that hits
-- announces titanSoon {zone} and the Titan spawns SOON_S later. Rare Rush (D 6.2): first at RUSH.FIRST_S (5 min, W5-FIX-A,
-- the orchestrator's TEAM CALL; was 20 +/- 5) after the first arrival, then every EVERY_S +/- JITTER_S start to start, in a random zone from the union of the present
-- players' zonesBeaten; no such zone = retried every ROLL_EVERY_S.
--
-- A Titan (D 6.1, TEAM CALL M3-R4): Roam.spawnTitan(zone, z<Z>_t4|t5|t6 at TIER_ODDS, LIFE_S) makes roamer 'z<Z>_titan'
-- with variant 'titan' (Roam: Power x POWER_MULT, so health = HEALTH_PER_POWER x 2 x Power; box x SCALE). Every player
-- may fight it, each their own fight; a win is recorded per UserId by Roam (Roam.isBeaten: 'beaten' on a second start,
-- also after a rejoin on this server) and counted here once per UserId per Titan. The fight carries variant 'titan' to
-- Carry, Base saves it on the boss, Income pays x INCOME_MULT, a sale is 20 x that income. At endsAt the Titan CLOSES:
-- new starts are refused 'closed' (one line in Fight.canStartRoamer); a fight already running finishes and pays
-- (its creature and variant were taken at its start); Roam takes the Titan away at endsAt, or when the last fight on it
-- releases (at most ROAM.FIGHT_EXTEND_MAX_S later). titanGone is announced when it has actually left.
-- A Rare Rush: Roam.setRush(zone, endsAt): every roll in that zone until endsAt uses the rush tables (Zones.mixRow /
-- oddsRow); at endsAt setRush(zone, nil) and rushEnd.
--
-- Remotes sent: Events.State (all; on join to that player, again after the first character, and on every change),
-- Events.Announce (all; one per announcement, keys from Ids.EVENT_ANNOUNCES, ids only: the client builds the text from
-- the skin's Names.events and shows {player} as the display name of userId).
-- Saved: nothing here (contract section 0: no per-player event record; a Titan carried home is saved as the boss's
-- variant by Base). The per-Titan win list lives for the server's life of that Titan, keyed by UserId.
--
-- Test hooks (Studio only, team/test-hooks.md): EventStart (state) 'titan[,zone=Z][,creature=zZ_tT][,now=1]' | 'rush[,zone=Z]';
-- EventStop (state) 'titan' | 'rush' | 'all'; EventTimes (config) 'key=seconds,...' shortens the timers (keys below).
--
-- API: Events.titan() -> { zone, creatureId, roamerId, endsAt }? (while it can be fought), Events.rush() ->
-- { zone, endsAt }?, Events.state() (the State payload), Events.announceGlobal(payload) (M5 seam: no-op),
-- Events.stats (checks), Events.timing() (the timers in force), Events.start().
--
-- M7 (scripter A, W1; requirements/m7-contract.md sections 1 and 4; m7-spec 4.1; m7-numbers 1.3). Calendar time is Systems/Giant.calNow()
-- (the server's os.time() + the Studio hook CalendarOffset); the windows come from Shared/Calendar (scripter B). Times sent are on the
-- real clock (calendar time minus the offset), so clients count against GetServerTimeNow and agree.
--   * Titan Hours (flag CALENDAR): titanRule answers Config.Events.GLOBAL.TITAN_HOUR's ROLL_CHANCE and MIN_GAP_S while
--     Calendar.titanHour(now) is live (01:00, 11:00, 19:00 UTC, LEN_S); the normal rule otherwise. titanHourStart is announced at
--     each window's start (not when a server starts inside one).
--   * Rush Weekend (flag CALENDAR): while Calendar.rushWeekend(now) is live the gap between Rare Rushes is RUSH_WEEKEND.EVERY_S +/-
--     JITTER_S (start to start) instead of RUSH.EVERY_S +/- JITTER_S; an EventTimes hook that sets rushEvery / rushJitter wins in Studio.
--     rushWeekendStart is announced at its start.
--   * Events.State grows (contract 1): giant { hour, endsAt, roamerId }? and giantNext? (GIANT and BOSS_HOURS, from Systems/Giant);
--     titanHour { endsAt }?, titanHourNext?, rushWeekend { endsAt }?, rushWeekendNext? (CALENDAR). With the flags off none of these
--     keys exists (the M6 payload). Events.sendStateAll() / Events.announceKey(payload) are Systems/Giant's way in.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local TestHooks = require(Shared.TestHooks)
local Session = require(script.Parent.Parent.Data.Session)
local Zones = require(script.Parent.Zones)
local Roam = require(script.Parent.Roam)
local Fight = require(script.Parent.Fight)
local Giant = require(script.Parent.Giant) -- M7: the Boss Hours clock and the giant (Giant requires this module lazily)

local Events = {}

-- What checks read (bounded logs).
Events.stats = {
	announces = {} :: { any },
	states = 0,
	titans = 0,
	rushes = 0,
	rolls = 0,
	rollHits = 0,
	wins = 0,
	c2sIgnored = 0,
	globals = 0,
	log = {} :: { any },
}

local function push(list: { any }, e: any, max: number)
	table.insert(list, e)
	if #list > max then
		table.remove(list, 1)
	end
end

local function logEvent(e: any)
	e.at = Zones.now()
	push(Events.stats.log, e, 200)
end

-- ---------------------------------------------------------------- timers (Config.Events; EventTimes shortens them)
local TIMER_KEYS = {
	titanRoll = true, titanChance = true, titanGap = true, titanSure = true, titanLife = true, titanSoon = true,
	titanLeaving = true, rushEvery = true, rushJitter = true, rushLife = true, moreBatch = true, rushFirst = true,
}

local function overrides(): { [string]: number }
	local v = TestHooks.get("EventTimes")
	local out = {}
	if typeof(v) ~= "string" then
		return out
	end
	for k, n in string.gmatch(v, "(%w+)%s*=%s*([%d%.]+)") do
		local x = tonumber(n)
		if TIMER_KEYS[k] and x and Net.isNumber(x, 0, 7200) then
			out[k] = x
		end
	end
	return out
end

-- The timers in force (Config values unless the EventTimes hook replaces one). Never yields.
function Events.timing(): any
	local T, R = Config.Events.TITAN, Config.Events.RUSH
	local o = overrides()
	return {
		titanRoll = math.max(o.titanRoll or T.ROLL_EVERY_S, 0.25),
		titanChance = math.clamp(o.titanChance or T.ROLL_CHANCE, 0, 1),
		titanGap = o.titanGap or T.MIN_GAP_S,
		titanSure = o.titanSure or T.SURE_AT_S,
		titanLife = math.max(o.titanLife or T.LIFE_S, 1),
		titanSoon = o.titanSoon or T.SOON_S,
		titanLeaving = o.titanLeaving or T.LEAVING_S,
		rushEvery = o.rushEvery or R.EVERY_S,
		rushJitter = o.rushJitter or R.JITTER_S,
		rushLife = math.max(o.rushLife or R.LIFE_S, 1),
		-- W5-FIX-A: the first Rare Rush after the first arrival (RUSH.FIRST_S). An EventTimes that sets rushEvery / rushJitter and not
		-- rushFirst keeps the old first-rush rule (EVERY +/- JITTER), so the checks that quiet or speed the rush are unchanged.
		rushFirst = if o.rushFirst then o.rushFirst elseif (o.rushEvery or o.rushJitter) then nil else R.FIRST_S,
		moreBatch = o.moreBatch or T.MORE_BATCH_S,
		rushHooked = o.rushEvery ~= nil or o.rushJitter ~= nil, -- M7: the hook's rush timers win over Rush Weekend
		titanHooked = o.titanChance ~= nil or o.titanGap ~= nil, -- M7: the hook's Titan roll wins over a Titan Hour window
	}
end

-- ---------------------------------------------------------------- M7: the calendar windows (flag CALENDAR)
-- Calendar.titanHour / rushWeekend (Shared/Calendar, scripter B) at calendar time t: (live, endsAt?, nextAt?). While the module is
-- missing: nothing is live and there is no next (the M6 rules run), said once.
local function calendarWindow(name: string, t: number): (boolean, number?, number?)
	local c = Giant.calendar()
	if not c or type(c[name]) ~= "function" then
		return false, nil, nil
	end
	local ok, live, endsAt, nextAt = pcall(c[name], t)
	if not ok then
		warn("[HFB] Events: Calendar." .. name .. " failed: " .. tostring(live))
		return false, nil, nil
	end
	return live == true, endsAt, nextAt
end
Events.calendarWindow = calendarWindow

local function calendarOn(): boolean
	return Config.Features.on("CALENDAR")
end

-- Is a Titan Hour live now (CALENDAR on)? (live, endsAt?, nextAt?) in calendar time.
function Events.titanHour(): (boolean, number?, number?)
	if not calendarOn() then
		return false, nil, nil
	end
	return calendarWindow("titanHour", Giant.calNow())
end

-- Is Rush Weekend live now (CALENDAR on)? (live, endsAt?, nextAt?) in calendar time.
function Events.rushWeekend(): (boolean, number?, number?)
	if not calendarOn() then
		return false, nil, nil
	end
	return calendarWindow("rushWeekend", Giant.calNow())
end

-- M5 seam (D 6.3 Titan Hour), filled by M7 (scripter A, W1): the roll chance and gap for server time t. Inside a Titan Hour window
-- (flag CALENDAR; Config.Events.GLOBAL.TITAN_HOUR) the window's chance and gap; otherwise the normal rule. An EventTimes hook that sets
-- titanChance / titanGap wins in Studio (the M4 checks keep their timers).
local function titanRule(_t: number, tm: any): (number, number)
	if not tm.titanHooked and Events.titanHour() then
		local TH = Config.Events.GLOBAL.TITAN_HOUR
		return TH.ROLL_CHANCE, TH.MIN_GAP_S
	end
	return tm.titanChance, tm.titanGap
end
Events.titanRule = titanRule

-- ---------------------------------------------------------------- state
local rng = Random.new()
local clockFrom: number? = nil -- server time of the first player's arrival (the schedule starts there)
local lastTitanAt = 0 -- spawn time of the last Titan (or clockFrom)
local nextRollAt = math.huge
local nextRushAt = math.huge
local serial = 0 -- one per Titan

-- soon: announced, not spawned yet
local soon: { at: number, zone: number, creatureId: string? }? = nil
-- the current Titan: phase 'up' (can be fought) -> 'closed' (endsAt passed or stopped; running fights finish) -> 'gone'
type TitanRec = {
	serial: number,
	zone: number,
	creatureId: string,
	roamerId: string,
	startedAt: number, -- Zones.now()
	startedReal: number, -- workspace:GetServerTimeNow() (Fight's clock for f.startedAt)
	endsAt: number,
	phase: string,
	wins: { [number]: boolean }, -- UserId -> true (once per player per Titan)
	nWins: number,
	moreN: number, -- wins after the named ones, not announced yet
	moreAt: number?,
	leavingSent: boolean,
}
local titanRec: TitanRec? = nil
local rush: { zone: number, endsAt: number }? = nil

function Events.titan(): any
	local r = titanRec
	if r and r.phase == "up" then
		return { zone = r.zone, creatureId = r.creatureId, roamerId = r.roamerId, endsAt = r.endsAt }
	end
	return nil
end

function Events.rush(): any
	return if rush then { zone = rush.zone, endsAt = rush.endsAt } else nil
end

-- For checks: the raw Titan record (read only).
function Events.raw(): any
	return { titan = titanRec, soon = soon, rush = rush, clockFrom = clockFrom, lastTitanAt = lastTitanAt, nextRollAt = nextRollAt, nextRushAt = nextRushAt }
end

function Events.state(): any
	local s: any = { titan = Events.titan(), soonAt = if soon then soon.at else nil, rush = Events.rush() }
	-- M7 (contract 1): the giant's keys only while GIANT and BOSS_HOURS are on; the calendar's only while CALENDAR is on
	local g, gNext = Giant.statePayload()
	if g ~= nil or gNext ~= nil then
		s.giant = g
		s.giantNext = gNext
	end
	if calendarOn() then
		local t = Giant.calNow()
		local thLive, thEnds, thNext = calendarWindow("titanHour", t)
		local rwLive, rwEnds, rwNext = calendarWindow("rushWeekend", t)
		s.titanHour = if thLive and thEnds then { endsAt = Giant.toReal(thEnds) } else nil
		s.titanHourNext = Giant.toReal(thNext)
		s.rushWeekend = if rwLive and rwEnds then { endsAt = Giant.toReal(rwEnds) } else nil
		s.rushWeekendNext = Giant.toReal(rwNext)
	end
	return s
end

local function sendState(player: Player?)
	local payload = Events.state()
	Events.stats.states += 1
	if player then
		if player.Parent == Players then
			Net.fire("Events", "State", player, payload)
		end
	else
		Net.fireAll("Events", "State", payload)
	end
end

local function announce(payload: any)
	assert(Net.isOneOf(payload.key, Ids.EVENT_ANNOUNCES), "Events: unknown announcement " .. tostring(payload.key))
	push(Events.stats.announces, table.clone(payload), 100)
	Net.fireAll("Events", "Announce", payload)
end

-- M7: Systems/Giant's way in (the giant banners and a State to everyone when the giant comes or goes)
function Events.announceKey(payload: any)
	announce(payload)
end
function Events.sendStateAll()
	sendState()
end

-- M5 seam (D 6.3, M5-F10-4): a cross-server announcement through MessagingService. A no-op now; the M5 task publishes
-- here (topic, at most one shown per server per GLOBAL.SHOW_EVERY_S, display name only, roblox-server-data skill).
function Events.announceGlobal(_payload: any)
	Events.stats.globals += 1
end

-- ---------------------------------------------------------------- picks
-- The highest HOME zone in any present player's zonesBeaten (1 if none). D 6.1.
local function titanZone(): number
	local z = 1
	for _, p in ipairs(Players:GetPlayers()) do
		local prof = Session.get(p) :: any
		for _, h in ipairs(prof and prof.zonesBeaten or {}) do
			if Config.Zones.isLive(h) and h > z then -- M7.5: zone 7 only while ZONE7 is on
				z = h
			end
		end
	end
	return z
end

-- M7.5 (M75-ZONES; m7.5-contract.md 1.1): a tier with two creatures (zone 7's tier 4: z7_t4 / z7_t4b) picks one of them at
-- Config.Zones.Z7.SECOND_SHARE (50 / 50) with one more draw, made ONLY when the tier has two (the six zones' draws are unchanged).
local function secondOf(zone: number, tier: number, u: number | () -> number): string
	local ids = Ids.tierCreatures(zone, tier)
	if #ids < 2 then
		return ids[1]
	end
	local x = if type(u) == "function" then (u :: () -> number)() else u :: number
	return if x < Config.Zones.Z7.SECOND_SHARE then ids[2] else ids[1]
end

local function titanCreature(zone: number): string
	local odds = Config.Events.TITAN.TIER_ODDS
	local total = 0
	for tier = 4, 6 do
		total += odds[tier] or 0
	end
	local x = rng:NextNumber() * total
	local acc = 0
	local draw = function(): number
		return rng:NextNumber()
	end
	for tier = 4, 6 do
		acc += odds[tier] or 0
		if x < acc then
			return secondOf(zone, tier, draw)
		end
	end
	return Ids.creature(zone, 6)
end
-- For the distribution check (r in [0, 1)). r2 (M7.5): the second-creature draw; nil = r's position inside the tier's own weight.
Events.titanCreatureWith = function(zone: number, r: number, r2: number?): string
	local odds = Config.Events.TITAN.TIER_ODDS
	local total = (odds[4] or 0) + (odds[5] or 0) + (odds[6] or 0)
	local x, acc = r * total, 0
	for tier = 4, 6 do
		local w = odds[tier] or 0
		if x < acc + w then
			return secondOf(zone, tier, if r2 ~= nil then r2 else (if w > 0 then (x - acc) / w else 0))
		end
		acc += w
	end
	return Ids.creature(zone, 6)
end

-- A random zone from the union of the present players' zonesBeaten, or nil. D 6.2.
local function rushZone(): number?
	local set, list = {}, {}
	for _, p in ipairs(Players:GetPlayers()) do
		local prof = Session.get(p) :: any
		for _, h in ipairs(prof and prof.zonesBeaten or {}) do
			if Config.Zones.isLive(h) and not set[h] then -- M7.5: zone 7 only while ZONE7 is on
				set[h] = true
				table.insert(list, h)
			end
		end
	end
	if #list == 0 then
		return nil
	end
	table.sort(list)
	return list[rng:NextInteger(1, #list)]
end

local function rushGap(tm: any): number
	-- M7: Rush Weekend (CALENDAR) shortens the gap, unless the EventTimes hook set the rush timers (Studio)
	if Events.rushWeekend() and not tm.rushHooked then
		local W = Config.Events.RUSH_WEEKEND
		return math.max(1, W.EVERY_S + (rng:NextNumber() * 2 - 1) * W.JITTER_S)
	end
	return math.max(1, tm.rushEvery + (rng:NextNumber() * 2 - 1) * tm.rushJitter)
end

-- ---------------------------------------------------------------- Titan
local function beginSoon(t: number, zone: number, creatureId: string?, tm: any)
	soon = { at = t + tm.titanSoon, zone = zone, creatureId = creatureId }
	logEvent({ kind = "titanSoon", zone = zone })
	announce({ key = "titanSoon", zone = zone })
	sendState()
end

local function spawnTitan(t: number, tm: any)
	local s = soon :: any
	soon = nil
	local zone = s.zone
	local cid = s.creatureId or titanCreature(zone)
	local id = Roam.spawnTitan(zone, cid, tm.titanLife)
	lastTitanAt = t -- also on a failed spawn, so the schedule never spins
	if not id then
		warn(("[HFB] Events: Roam.spawnTitan(%d, %s) refused; no Titan this time"):format(zone, cid))
		sendState()
		return
	end
	local info = Roam.get(id)
	serial += 1
	titanRec = {
		serial = serial,
		zone = zone,
		creatureId = cid,
		roamerId = id,
		startedAt = t,
		startedReal = workspace:GetServerTimeNow(),
		endsAt = if info and info.endsAt then info.endsAt else t + tm.titanLife,
		phase = "up",
		wins = {},
		nWins = 0,
		moreN = 0,
		moreAt = nil,
		leavingSent = false,
	}
	Events.stats.titans += 1
	logEvent({ kind = "titanHere", zone = zone, creatureId = cid, roamerId = id, serial = serial })
	announce({ key = "titanHere", zone = zone, creatureId = cid })
	sendState()
end

local function flushMore(r: TitanRec)
	if r.moreN > 0 then
		announce({ key = "titanMore", count = r.moreN })
		r.moreN = 0
	end
	r.moreAt = nil
end

local function closeTitan(r: TitanRec, why: string)
	if r.phase ~= "up" then
		return
	end
	r.phase = "closed"
	logEvent({ kind = "titanClosed", why = why, serial = r.serial })
	sendState()
end

local function goneTitan(r: TitanRec)
	if r.phase == "gone" then
		return
	end
	r.phase = "gone"
	flushMore(r)
	logEvent({ kind = "titanGone", serial = r.serial, wins = r.nWins })
	announce({ key = "titanGone", creatureId = r.creatureId })
	sendState()
end

-- A fight on the Titan ended (Fight.onEnd). A win counts once per UserId per Titan, also when it finishes after the
-- Titan closed or left (the fight was started while it was up).
local function onFightEnd(player: Player, f: any, state: string)
	local r = titanRec
	if state ~= "win" or (f :: any).variant ~= "titan" or not r or f.padId ~= r.roamerId then
		return
	end
	if typeof(f.startedAt) == "number" and f.startedAt < r.startedReal - 0.01 then
		return -- a fight on an earlier Titan of the same zone (cannot run 15 minutes, but never counted twice)
	end
	if r.wins[player.UserId] then
		return
	end
	r.wins[player.UserId] = true
	r.nWins += 1
	Events.stats.wins += 1
	logEvent({ kind = "titanWin", userId = player.UserId, serial = r.serial, n = r.nWins })
	if r.nWins <= Config.Events.TITAN.NAMED_WINS then
		announce({ key = "titanBeaten", userId = player.UserId, creatureId = r.creatureId })
	else
		r.moreN += 1
		if not r.moreAt then
			r.moreAt = Zones.now() + Events.timing().moreBatch
		end
	end
	local z, tier = Ids.parseCreature(r.creatureId)
	local G = Config.Events.GLOBAL
	if z and tier and z >= G.BEATEN_MIN_ZONE and tier == G.BEATEN_TIER then
		Events.announceGlobal({ key = "titanBeatenGlobal", userId = player.UserId, creatureId = r.creatureId })
	end
end

Events._onFightEndForCheck = onFightEnd -- studio/checks/Events.lua C4 (stand-in winners; Studio has one player)

local function stepTitan(t: number, tm: any)
	local r = titanRec
	if r and r.phase ~= "gone" then
		local info = Roam.get(r.roamerId)
		if not info or info.variant ~= "titan" then
			closeTitan(r, "left")
			goneTitan(r)
			return
		end
		if r.phase == "up" and not r.leavingSent and t >= r.endsAt - tm.titanLeaving then
			r.leavingSent = true
			announce({ key = "titanLeaving", seconds = math.max(0, math.ceil(r.endsAt - t)) })
		end
		if r.phase == "up" and t >= r.endsAt then
			closeTitan(r, "time")
		end
		if r.moreAt and t >= (r.moreAt :: number) then
			flushMore(r)
		end
		return
	end
	if r and r.moreAt then
		flushMore(r)
	end
	if soon then
		if t >= (soon :: any).at then
			spawnTitan(t, tm)
		end
		return
	end
	if t < nextRollAt then
		return
	end
	nextRollAt = t + tm.titanRoll
	if #Players:GetPlayers() == 0 then
		return
	end
	local chance, gap = titanRule(t, tm)
	local since = t - lastTitanAt
	if since < gap then
		return
	end
	Events.stats.rolls += 1
	local hit = since >= tm.titanSure or rng:NextNumber() < chance
	if hit then
		Events.stats.rollHits += 1
		beginSoon(t, titanZone(), nil, tm)
	end
end

-- ---------------------------------------------------------------- Rare Rush
local function startRush(t: number, zone: number, tm: any)
	rush = { zone = zone, endsAt = t + tm.rushLife }
	Roam.setRush(zone, (rush :: any).endsAt)
	Events.stats.rushes += 1
	logEvent({ kind = "rushStart", zone = zone, endsAt = (rush :: any).endsAt })
	announce({ key = "rushStart", zone = zone, minutes = math.max(1, math.floor(tm.rushLife / 60 + 0.5)) })
	sendState()
end

local function endRush(why: string)
	local r = rush
	if not r then
		return
	end
	rush = nil
	Roam.setRush(r.zone, nil)
	logEvent({ kind = "rushEnd", zone = r.zone, why = why })
	announce({ key = "rushEnd", zone = r.zone })
	sendState()
end

local function stepRush(t: number, tm: any)
	if rush then
		if t >= (rush :: any).endsAt then
			endRush("time")
		end
		return
	end
	if t < nextRushAt then
		return
	end
	local zone = rushZone()
	if not zone then
		nextRushAt = t + tm.titanRoll -- nobody has beaten a boss yet: try again in a minute
		return
	end
	nextRushAt = t + rushGap(tm) -- start to start
	startRush(t, zone, tm)
end

-- ---------------------------------------------------------------- M7: window starts (CALENDAR)
-- titanHourStart / rushWeekendStart when a window opens while the server runs (a server that starts inside one only sends State);
-- a State to everyone at every open and close so the chip follows. Rush Weekend's first rush comes at the weekend's gap from its start.
local windowWas: { [string]: boolean } = {}
local function stepWindows(t: number, tm: any)
	if not calendarOn() then
		if next(windowWas) ~= nil then
			table.clear(windowWas)
			sendState()
		end
		return
	end
	local changed = false
	for _, w in ipairs({ { name = "titanHour", key = "titanHourStart" }, { name = "rushWeekend", key = "rushWeekendStart" } }) do
		local live = calendarWindow(w.name, Giant.calNow())
		local was = windowWas[w.name]
		if was ~= nil and was ~= live then
			changed = true
			logEvent({ kind = w.name, live = live })
			if live then
				announce({ key = w.key })
				if w.name == "rushWeekend" and not rush and nextRushAt > t + Config.Events.RUSH_WEEKEND.EVERY_S + Config.Events.RUSH_WEEKEND.JITTER_S then
					nextRushAt = t + rushGap(tm)
				end
			end
		elseif was == nil then
			changed = true
		end
		windowWas[w.name] = live
	end
	if changed then
		sendState()
	end
end

-- ---------------------------------------------------------------- the loop
local function step()
	local t = Zones.now()
	local tm = Events.timing()
	if not clockFrom then
		if #Players:GetPlayers() == 0 then
			return
		end
		clockFrom = t
		lastTitanAt = t
		nextRollAt = t + tm.titanRoll
		nextRushAt = t + (tm.rushFirst or rushGap(tm)) -- W5-FIX-A: the first one at RUSH.FIRST_S (5 min)
		logEvent({ kind = "clockStart", firstRushIn = nextRushAt - t })
	end
	-- a shorter interval in force (EventTimes) applies from now, not after the long one already scheduled
	if nextRollAt > t + tm.titanRoll then
		nextRollAt = t + tm.titanRoll
	end
	if nextRushAt > t + tm.rushEvery + tm.rushJitter then
		nextRushAt = t + rushGap(tm)
	end
	stepTitan(t, tm)
	stepRush(t, tm)
	stepWindows(t, tm)
end
Events.step = step

-- ---------------------------------------------------------------- hooks
local function parseArgs(v: string): (string, { [string]: string })
	local parts = string.split(v, ",")
	local o = {}
	for i = 2, #parts do
		local k, val = parts[i]:match("^%s*(%w+)%s*=%s*(.-)%s*$")
		if k then
			o[k] = val
		end
	end
	return (parts[1] or ""):match("^%s*(.-)%s*$") or "", o
end

local function onStart(v: any)
	if typeof(v) ~= "string" then
		return
	end
	local kind, o = parseArgs(v)
	local t = Zones.now()
	local tm = Events.timing()
	local zone = tonumber(o.zone)
	if kind == "titan" then
		if (titanRec and titanRec.phase ~= "gone") or soon then
			warn("[HFB] hook EventStart titan ignored: a Titan is already coming or up")
			return
		end
		local z = if zone and Config.Zones.isLive(zone) then zone else titanZone()
		local cid = o.creature
		if cid ~= nil and not Ids.parseCreature(cid) then
			warn("[HFB] hook EventStart titan: bad creature " .. tostring(cid))
			return
		end
		beginSoon(t, z, cid, tm)
		if o.now == "1" then
			(soon :: any).at = t
			spawnTitan(t, tm)
		end
	elseif kind == "rush" then
		if rush then
			endRush("hook")
		end
		local z = if zone and Config.Zones.isLive(zone) then zone else (rushZone() or 1)
		nextRushAt = t + rushGap(tm) -- start to start, as a scheduled one
		startRush(t, z, tm)
	else
		warn("[HFB] hook EventStart ignored: " .. v)
	end
end

local function onStop(v: any)
	if typeof(v) ~= "string" then
		return
	end
	local what = v:match("^%s*(%a+)") or ""
	if what == "titan" or what == "all" then
		if soon then
			soon = nil
			lastTitanAt = Zones.now()
			sendState()
		end
		local r = titanRec
		if r and r.phase ~= "gone" then
			closeTitan(r, "stop")
			Roam.removeTitan() -- now, even mid-fight: that fight keeps its creature and variant and still pays
		end
	end
	if what == "rush" or what == "all" then
		endRush("stop")
	end
end

-- ---------------------------------------------------------------- start
local started = false
function Events.start()
	if started then
		return
	end
	started = true
	Fight.onEnd(onFightEnd)

	-- late joiners: the running events (and again once the character is in, as Roam does for its legs)
	local function onJoin(p: Player)
		sendState(p)
		p.CharacterAdded:Connect(function()
			task.wait(1)
			sendState(p)
		end)
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(onJoin, p)
	end

	-- nothing c2s: a client firing these at the server is counted and dropped (and the queue never fills)
	for _, name in ipairs({ "State", "Announce" }) do
		Net.get("Events", name).OnServerEvent:Connect(function()
			Events.stats.c2sIgnored += 1
		end)
	end

	TestHooks.onSet("EventStart", onStart)
	TestHooks.onSet("EventStop", onStop)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.25 then
			acc = 0
			step()
		end
	end)
end

return Events
