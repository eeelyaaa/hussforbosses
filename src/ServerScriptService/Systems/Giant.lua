--!strict
-- Systems/Giant: the giant and the Boss Hours, M7 part one (scripter A, W1, 2026-12-02). Spec: requirements/roadmap/m7-spec.md 1.1-1.5;
-- numbers: requirements/m7-numbers.md 1.1-1.2 and 3 (they win over the spec); contract: requirements/m7-contract.md sections 0, 1, 4, 8.
-- Evidence: team/verification/m7-giant.md.
--
-- Runs only while the flags GIANT and BOSS_HOURS are BOTH on (Config.Features; off on Live until the release). Off: no roamer, no
-- banner, no Events.State keys, no attribute, every giant Fight.Start refused 'bad' (Systems/Fight), nothing written.
--
-- THE CLOCK (spec 1.1). Calendar time = the server's os.time() + the Studio hook CalendarOffset (Giant.calNow). A Boss Hour is every
-- EVERY_S from START_UNIX, live for its first LIVE_S, hour index h = floor((t - START_UNIX) / EVERY_S), none at or after END_UNIX (open since
-- M7R2-C: END_UNIX = math.huge, every 4 hours). Every server computes the same hour from its own clock with no messaging (Shared/Calendar.bossHour, scripter B; a local copy
-- of the same formula answers only if that module is missing, and says so once). A server that starts mid-hour shows the giant only
-- with more than LATE_START_MIN_S left, with the right time left. Times sent to clients are on the REAL clock (calendar time minus the
-- offset), so a client counts down against workspace:GetServerTimeNow() and two clients agree to the server's tick.
-- Banners (Events.Announce): giantSoon SOON_S before a start, giantHere at the arrival, giantLeaving LEAVING_S before the end, giantGone.
--
-- THE ROAMER: Roam.spawnGiant (one 'z1_giant' on a fixed loop in zone 1's far half; shared like the Titan; never captured). It leaves at
-- the hour's end; a fight already running finishes and counts for the hour it STARTED in (Fight sets f.giantHour at start).
--
-- THE FIGHT (Systems/Fight calls): Giant.enabled(), Giant.canFight(player) -> 'tutorial' | 'closed' | 'wonThisHour' | nil (in that order),
-- Giant.powerFor(player) = max(POWER_FLOOR, POWER_MULT x Power), Giant.currentHour(), Giant.resolveWin(player, fight).
--
-- THE WIN (spec 1.3; Giant.resolveWin): ONE Session.mutate under claim Events writes events.giant = { window = the fight's hour, wins = n }
-- and the grant. M7R2-I (the manager, 2026-12-02: "I would think it's okay for someone to have multiple giants in their lobby"): EVERY win
-- puts one more giant in the crate (a new uid), in the same write, whatever the player already owns; a player may own and place several.
-- On top of that giant: no specials entry yet = specials.sp_giant { got = now, stars = 0 } ('first'); wins STAR_WINS[1]..[2] below
-- STARS_MAX = one more star (stars stay per player, so they show on every giant the player owns: TEAM CALL M7R2-3), every placed giant's
-- pad settled at the old rate first ('star'); otherwise 'boost': the timed power2x
-- (Boosts.addTimed, its own write right after, with no yield: the Boosts claim owns `boosts`). A mutate that fails (refused, errored, a
-- second win in the same hour on the stored record) grants NOTHING and does not use the hour. Then: History giantWins +1, the
-- attributes, the crate notice, analytics. The reveal { win, first, stars, boost, back } rides the win's Fight.State (Fight.decorate).
--
-- Player attributes (contract 4): GiantWins (number), GiantWonHour (hour index or -1), on join, on every events change, and cleared
-- while the flags are off.
-- Test hooks (Studio only, team/test-hooks.md): CalendarOffset (config), GiantForce (state: 'start[,s=<seconds left>]' | 'soon' |
-- 'stop'), SetGiant (state: 'wins=<n>,window=<hour>|none'), SetSpecial (state: '<specialId>,stars=<0..4>,got=1|0').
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
local Boosts = require(script.Parent.Boosts)
local Income = require(script.Parent.Income)
local History = require(script.Parent.History)
local Analytics = require(script.Parent.Analytics)

local Giant = {}

local G = Config.Giant
local B = Config.Events.BOSS_HOURS

-- What checks read (bounded logs).
Giant.stats = { spawns = 0, gone = 0, wins = 0, refusedWins = 0, grants = { first = 0, star = 0, back = 0, boost = 0 }, log = {} :: { any } }
local function logEvent(e: any)
	e.at = os.time()
	table.insert(Giant.stats.log, e)
	if #Giant.stats.log > 200 then
		table.remove(Giant.stats.log, 1)
	end
end

-- ---------------------------------------------------------------- the clock
-- Seconds added to the calendar clock (the Studio hook; 0 on Live).
function Giant.offset(): number
	local v = TestHooks.get("CalendarOffset")
	return if Net.isNumber(v, -1e9, 1e9) then v else 0
end

-- Calendar time now: the server's os.time() + CalendarOffset. Every Boss Hour, Titan Hour and Rush Weekend rule reads this.
function Giant.calNow(): number
	return os.time() + Giant.offset()
end

-- A calendar time on the real clock (what clients count against).
function Giant.toReal(t: number?): number?
	return if t then t - Giant.offset() else nil
end

-- Shared/Calendar (scripter B), or nil while it is missing.
local calMod: any = nil
local calWarned = false
function Giant.calendar(): any?
	if calMod == nil then
		local m = Shared:FindFirstChild("Calendar")
		local ok, c = false, nil
		if m then
			ok, c = pcall(require, m :: any)
		end
		calMod = if ok and type(c) == "table" and type(c.bossHour) == "function" then c else false
		if not calMod and not calWarned then
			calWarned = true
			warn("[HFB] Giant: Shared/Calendar is missing; using the local copy of the Boss Hour formula (Config.Events.BOSS_HOURS)")
		end
	end
	return if calMod then calMod else nil
end

-- The local copy of the Boss Hour formula (only when Shared/Calendar is missing; checks compare the two when both exist).
function Giant.bossHourLocal(t: number): (boolean, number?, number?, number?)
	if t < B.START_UNIX then
		return false, nil, nil, B.START_UNIX
	end
	if t >= B.END_UNIX then
		return false, nil, nil, nil
	end
	local h = math.floor((t - B.START_UNIX) / B.EVERY_S)
	local hs = B.START_UNIX + h * B.EVERY_S
	local nextStart: number? = hs + B.EVERY_S
	if (nextStart :: number) >= B.END_UNIX then
		nextStart = nil
	end
	if t - hs < B.LIVE_S then
		return true, h, hs + B.LIVE_S, nextStart
	end
	return false, nil, nil, nextStart
end

-- (live, hour?, endsAt?, nextAt?) for calendar time t, from the calendar (no hook).
function Giant.bossHour(t: number): (boolean, number?, number?, number?)
	local c = Giant.calendar()
	if c then
		return c.bossHour(t)
	end
	return Giant.bossHourLocal(t)
end

-- ---------------------------------------------------------------- flags
function Giant.enabled(): boolean
	return Config.Features.on("GIANT") and Config.Features.on("BOSS_HOURS")
end

-- ---------------------------------------------------------------- state
-- forced: a GiantForce window (ignores the calendar); soonForced: a GiantForce 'soon' start time
local forced: { hour: number, endsAt: number }? = nil
local soonForced: number? = nil
-- the giant that is up: its hour, calendar end, roamer, banners sent
local cur: { hour: number, endsAt: number, roamerId: string, leavingSent: boolean }? = nil
local shownHour: number? = nil -- the last hour shown (or stopped): never shown twice
local soonSentFor: number? = nil -- the start time a giantSoon was sent for
local wasEnabled = false

-- The hour index a forced window uses: the calendar's while inside the event, else the unix hour (never one of the event's 0..213).
local function forcedHourIndex(t: number): number
	if t >= B.START_UNIX and t < B.END_UNIX then
		return math.floor((t - B.START_UNIX) / B.EVERY_S)
	end
	return math.floor(t / B.EVERY_S)
end

-- The window in force at calendar time t: (live, hour?, endsAt?, nextAt?), a GiantForce window first.
function Giant.window(t: number): (boolean, number?, number?, number?)
	local live, hour, endsAt, nextAt = Giant.bossHour(t)
	if soonForced and (nextAt == nil or (soonForced :: number) < (nextAt :: number)) then
		nextAt = soonForced
	end
	local f = forced
	if f and t < f.endsAt then
		return true, f.hour, f.endsAt, nextAt
	end
	return live, hour, endsAt, nextAt
end

-- { hour, endsAt, next } (calendar times) for Events.State; nil fields when none. Contract 4.
function Giant.state(): any
	if not Giant.enabled() then
		return nil
	end
	local t = Giant.calNow()
	local _, _, _, nextAt = Giant.window(t)
	return {
		hour = if cur then cur.hour else nil,
		endsAt = if cur then cur.endsAt else nil,
		roamerId = if cur then cur.roamerId else nil,
		next = nextAt,
	}
end

-- The Events.State keys (real clock): giant { hour, endsAt, roamerId } while it is up, giantNext. nil = no keys (flags off).
function Giant.statePayload(): (any?, number?)
	local s = Giant.state()
	if not s then
		return nil, nil
	end
	local g = if s.hour ~= nil then { hour = s.hour, endsAt = Giant.toReal(s.endsAt), roamerId = s.roamerId } else nil
	return g, Giant.toReal(s.next)
end

function Giant.currentHour(): number?
	return if cur then cur.hour else nil
end

-- The raw state (checks).
function Giant.raw(): any
	return { cur = cur, forced = forced, soonForced = soonForced, shownHour = shownHour, soonSentFor = soonSentFor }
end

-- ---------------------------------------------------------------- Events (lazy: Events requires this module)
local function Ev(): any
	return require(script.Parent.Events) :: any
end
local function announce(payload: any)
	local ok, err = pcall(function()
		Ev().announceKey(payload)
	end)
	if not ok then
		warn("[HFB] Giant: announce failed: " .. tostring(err))
	end
end
local function sendState()
	pcall(function()
		Ev().sendStateAll()
	end)
end

-- ---------------------------------------------------------------- the fight
function Giant.powerFor(player: Player): number
	local p = Session.get(player)
	local pw = if p and typeof(p.power) == "number" then p.power else 0
	return math.max(G.POWER_FLOOR, G.POWER_MULT * pw)
end

-- Fight.Start's giant refusals, in the spec's order; nil = it may go on to the usual checks.
function Giant.canFight(player: Player): string?
	local p = Session.get(player) :: any
	if G.NEEDS_TUTORIAL_DONE and not (p and p.tutorialDone == true) then
		return "tutorial"
	end
	local c = cur
	if not c or Giant.calNow() >= c.endsAt or not Roam.get(c.roamerId) then
		return "closed"
	end
	local ev = p and type(p.events) == "table" and p.events.giant
	if type(ev) == "table" and ev.window == c.hour then
		return "wonThisHour"
	end
	return nil
end

-- ---------------------------------------------------------------- attributes
local function setAttrs(player: Player)
	if player.Parent ~= Players then
		return
	end
	if not Giant.enabled() then
		player:SetAttribute("GiantWins", nil)
		player:SetAttribute("GiantWonHour", nil)
		return
	end
	local p = Session.get(player) :: any
	local ev = p and type(p.events) == "table" and p.events.giant
	player:SetAttribute("GiantWins", if type(ev) == "table" and typeof(ev.wins) == "number" then ev.wins else 0)
	player:SetAttribute("GiantWonHour", if type(ev) == "table" and typeof(ev.window) == "number" then ev.window else -1)
end
Giant.setAttrs = setAttrs

-- ---------------------------------------------------------------- the win
local eventsClaim: any = nil
local function claim(): any
	eventsClaim = eventsClaim or Session.claim("Events")
	return eventsClaim
end

local function holds(q: any, id: string): boolean
	for _, list in ipairs({ q.bosses or {}, q.crate or {} }) do
		for _, b in ipairs(list) do
			if type(b) == "table" and b.creatureId == id then
				return true
			end
		end
	end
	return false
end

-- Checks only: the next win's mutate errors (a failed save write: nothing granted, the hour not used). Never set on Live.
Giant._failNextWrite = false

-- The reward rule (pure; checks call it): what win n gives ON TOP of the crate giant to a profile view q. ('first' | 'star' | 'boost').
-- M7R2-I: every win also delivers a giant to the crate (resolveWin), so 'back' (a sold giant returned) no longer exists: the giant comes
-- with every win. holds() stays for the checks.
function Giant.rewardFor(q: any, n: number): string
	local sp = type(q.specials) == "table" and q.specials[G.CREATURE] or nil
	if type(sp) ~= "table" then
		return "first"
	end
	local stars = if typeof(sp.stars) == "number" then sp.stars else 0
	if n >= G.STAR_WINS[1] and n <= G.STAR_WINS[2] and stars < Config.Specials.STARS_MAX then
		return "star"
	end
	return "boost"
end

-- A giant fight was WON (Systems/Fight.finish, before the win's Fight.State). Grants and marks the hour in ONE mutate; stores the reveal
-- on the fight for the decorate. Returns the reveal or nil (nothing granted).
function Giant.resolveWin(player: Player, f: any): any?
	local hour = f.giantHour
	if typeof(hour) ~= "number" then
		return nil
	end
	local view = Session.get(player) :: any
	if not view then
		return nil
	end
	local now = os.time()
	-- a crate entry needs a uid: taken BEFORE the claimed mutate (nextUid is the Session's), only when the grant may need one
	-- M7R2-I: every win needs a crate uid (one more giant each win)
	local uid: string? = Session.newUid(player)
	if not uid then
		Giant.stats.refusedWins += 1
		logEvent({ kind = "winRefused", why = "uid", userId = player.UserId })
		return nil
	end
	local mult = Income.mult(player, view)
	local capS = Income.capSeconds(player)
	local raced, kind, n, stars = false, "boost", 0, 0
	local ok = Session.mutate(player, function(x: any)
		if Giant._failNextWrite and RunService:IsStudio() then -- M7 security L1: a check seam, inert outside Studio
			Giant._failNextWrite = false
			error("Giant: a failed write (check)")
		end
		x.events = if type(x.events) == "table" then x.events else {}
		x.specials = if type(x.specials) == "table" then x.specials else {}
		local ev = x.events.giant
		if type(ev) == "table" and ev.window == hour then
			raced = true -- the stored record already has a win this hour: nothing
			return
		end
		n = (if type(ev) == "table" and typeof(ev.wins) == "number" then ev.wins else 0) + 1
		kind = Giant.rewardFor(x, n)
		x.events.giant = { window = hour, wins = n }
		-- M7R2-I: one giant to the crate on EVERY win (same write as the hour mark: both or neither). The crate has no cap.
		table.insert(x.crate, { uid = uid, creatureId = G.CREATURE, level = 1 })
		if kind == "first" then
			x.specials[G.CREATURE] = { got = now, stars = 0 }
		elseif kind == "star" then
			-- settle the giant's pads at the OLD rate first (the star raises its income from now on, never for time already past)
			for _, b in ipairs(x.bosses) do
				if b.creatureId == G.CREATURE then
					Income.settleOp(x, b, Zones.now(), mult, capS)
				end
			end
			local sp = x.specials[G.CREATURE]
			sp.stars = math.min(Config.Specials.STARS_MAX, (sp.stars or 0) + 1)
		end
		local sp = x.specials[G.CREATURE]
		stars = if type(sp) == "table" and typeof(sp.stars) == "number" then sp.stars else 0
	end, claim())
	if raced or not ok then
		Giant.stats.refusedWins += 1
		logEvent({ kind = "winRefused", why = if raced then "sameHour" else "write", userId = player.UserId, hour = hour })
		return nil
	end
	local boostGiven = false
	if kind == "boost" then
		local L = G.LATER_BOOST
		boostGiven = Boosts.addTimed(player, L.key, L.seconds) and true or false
		if not boostGiven then
			-- M7 security M1 (W2 merge): the hour is used, but the reveal never shows a boost that was not given
			warn(("[HFB] Giant: win %d boost %s not added for %d"):format(n, tostring(L.key), player.UserId))
			logEvent({ kind = "winRefused", why = "boost", userId = player.UserId, hour = hour })
		end
	end
	Giant.stats.wins += 1
	Giant.stats.grants[kind] = (Giant.stats.grants[kind] or 0) + 1
	logEvent({ kind = "win", reward = kind, n = n, stars = stars, hour = hour, userId = player.UserId })
	pcall(History.add, player, "giantWins", 1)
	setAttrs(player)
	if player.Parent == Players then -- M7R2-I: every win delivers a giant
		Net.fire("Profile", "Notice", player, { kind = "crateDelivered" })
	end
	-- spec 8: GiantWin, value = the win number (capped at 9); rebirthBucket; dayOfEvent = the Boss Hour's day of the event (1..9 from
	-- START_UNIX), "forced" for a GiantForce hour outside the event (TEAM CALL M7-MERGE-2)
	-- M7R2-C: the end is open (END_UNIX = math.huge), so days are capped at 60 ("60+" after) to keep the field's values few; a forced
	-- hour before START_UNIX has a unix-hour index (tens of thousands of days) and stays "forced".
	local open = B.END_UNIX == math.huge
	local evDays = if open then 3650 else math.ceil((B.END_UNIX - B.START_UNIX) / 86400)
	local day = math.floor(hour * B.EVERY_S / 86400) + 1
	Analytics.custom(player, "GiantWin", math.min(n, 9), {
		rebirthBucket = Analytics.bucket(if typeof(view.rebirths) == "number" then view.rebirths else 0),
		dayOfEvent = if day >= 1 and day <= evDays then (if open and day > 60 then "60+" else tostring(day)) else "forced",
	})
	local reveal = { win = n, first = kind == "first", stars = stars, boost = kind == "boost" and boostGiven, back = false } -- M7R2-I: 'back' is gone (every win delivers a giant); the key stays for the clients
	f.giantReveal = reveal
	return reveal
end

-- ---------------------------------------------------------------- the loop
local function spawnFor(t: number, hour: number, endsAt: number)
	local roamEnds = Zones.now() + (endsAt - t)
	local id = Roam.spawnGiant(roamEnds)
	shownHour = hour
	if not id then
		warn("[HFB] Giant: Roam.spawnGiant refused; no giant this hour")
		logEvent({ kind = "spawnRefused", hour = hour })
		return
	end
	cur = { hour = hour, endsAt = endsAt, roamerId = id, leavingSent = false }
	Giant.stats.spawns += 1
	logEvent({ kind = "here", hour = hour, endsAt = endsAt, left = endsAt - t })
	announce({ key = "giantHere", zone = G.ZONE })
	sendState()
end

local function goneNow(why: string)
	local c = cur
	if not c then
		return
	end
	cur = nil
	if Roam.get(c.roamerId) then
		Roam.removeGiant()
	end
	Giant.stats.gone += 1
	logEvent({ kind = "gone", why = why, hour = c.hour })
	announce({ key = "giantGone", zone = G.ZONE })
	sendState()
end

function Giant.step()
	local on = Giant.enabled()
	if on ~= wasEnabled then
		wasEnabled = on
		for _, p in ipairs(Players:GetPlayers()) do
			setAttrs(p)
		end
		if not on then
			forced, soonForced = nil, nil
			goneNow("off")
		end
		sendState()
	end
	if not on then
		return
	end
	local t = Giant.calNow()
	if forced and t >= (forced :: any).endsAt then
		forced = nil
	end
	if soonForced and t >= (soonForced :: number) then
		local s = soonForced :: number
		soonForced = nil
		forced = { hour = forcedHourIndex(t), endsAt = s + B.LIVE_S }
	end
	local live, hour, endsAt, nextAt = Giant.window(t)
	-- the 60 s warning (once per start)
	if nextAt and soonSentFor ~= nextAt and (nextAt :: number) - t <= B.SOON_S and (nextAt :: number) > t then
		soonSentFor = nextAt
		announce({ key = "giantSoon", zone = G.ZONE, seconds = math.max(1, math.ceil((nextAt :: number) - t)) })
	end
	local c = cur
	if c then
		if t >= c.endsAt or (not live) or hour ~= c.hour or not Roam.get(c.roamerId) then
			goneNow(if t >= c.endsAt then "time" else "left")
			return
		end
		if not c.leavingSent and c.endsAt - t <= B.LEAVING_S then
			c.leavingSent = true
			announce({ key = "giantLeaving", zone = G.ZONE, seconds = math.max(1, math.ceil(c.endsAt - t)) })
		end
		return
	end
	if live and hour ~= nil and endsAt ~= nil and shownHour ~= hour and (endsAt :: number) - t > B.LATE_START_MIN_S then
		spawnFor(t, hour :: number, endsAt :: number)
	end
end

-- ---------------------------------------------------------------- hooks
local function parseKv(v: string): (string, { [string]: string })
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

local function onForce(v: any)
	if typeof(v) ~= "string" then
		return
	end
	if not Giant.enabled() then
		warn("[HFB] hook GiantForce ignored: GIANT and BOSS_HOURS must both be on")
		return
	end
	local what, o = parseKv(v)
	local t = Giant.calNow()
	if what == "start" then
		local secs = tonumber(o.s)
		secs = if secs and Net.isNumber(secs, 1, 3600) then secs else B.LIVE_S
		goneNow("force")
		local h = forcedHourIndex(t)
		forced = { hour = h, endsAt = t + (secs :: number) }
		soonForced = nil
		shownHour = nil
		logEvent({ kind = "force", hour = h, s = secs })
		Giant.step()
	elseif what == "soon" then
		soonForced = t + B.SOON_S
		soonSentFor = nil
		Giant.step()
		sendState()
	elseif what == "stop" then
		forced, soonForced = nil, nil
		if cur then
			shownHour = (cur :: any).hour
		end
		goneNow("stop")
	else
		warn("[HFB] hook GiantForce ignored: " .. v)
	end
end

local function eachPlayer(fn: (Player) -> ())
	for _, p in ipairs(Players:GetPlayers()) do
		if Session.get(p) then
			fn(p)
		end
	end
end

local function onSetGiant(v: any)
	if typeof(v) ~= "string" then
		return
	end
	local o = {}
	for k, val in string.gmatch(v, "(%w+)%s*=%s*([%w%-]+)") do
		o[k] = val
	end
	local wins, window = tonumber(o.wins), if o.window == "none" then "none" else tonumber(o.window)
	if window ~= "none" and not (Net.isInt(wins, 0, 1e6) and Net.isInt(window, 0, 1e11)) then
		warn("[HFB] hook SetGiant ignored: " .. v)
		return
	end
	eachPlayer(function(p)
		Session.mutate(p, function(x: any)
			x.events = if type(x.events) == "table" then x.events else {}
			if window == "none" then
				x.events.giant = nil
			else
				x.events.giant = { window = window, wins = wins }
			end
		end, claim())
		setAttrs(p)
	end)
end

local function onSetSpecial(v: any)
	if typeof(v) ~= "string" then
		return
	end
	local id, o = parseKv(v)
	local stars, got = tonumber(o.stars or "0"), o.got
	if not (table.find(Ids.SAVE_SPECIALS, id) and Net.isInt(stars, 0, Config.Specials.STARS_MAX) and (got == "1" or got == "0")) then
		warn("[HFB] hook SetSpecial ignored: " .. v)
		return
	end
	eachPlayer(function(p)
		Session.mutate(p, function(x: any)
			x.specials = if type(x.specials) == "table" then x.specials else {}
			if got == "1" then
				local was = x.specials[id]
				x.specials[id] = { got = if type(was) == "table" and was.got ~= nil then was.got else os.time(), stars = stars }
			else
				x.specials[id] = nil
			end
		end, claim())
	end)
end

-- ---------------------------------------------------------------- start
local started = false
function Giant.start()
	if started then
		return
	end
	started = true
	wasEnabled = Giant.enabled()
	-- the reveal rides the win's Fight.State
	Fight.decorate(function(_player: Player, f: any, state: string, payload: any)
		if f and state == "win" and f.giant and f.giantReveal then
			payload.giant = f.giantReveal
		end
	end)
	-- The giant is never carried (spec 1.2: the first win sends it to the crate): Systems/Carry's win listener skips a giant fight
	-- (`not f.giant`, W1 merge), so the safety net that took such a carry off is gone.
	-- EventJoined kind giant: the first giant fight of a player per Boss Hour
	Fight.onStart(function(player: Player, f: any)
		if f.giant then
			Analytics.custom(player, "EventJoined", 1, { kind = "giant", zone = G.ZONE }, "giant" .. tostring(f.giantHour))
		end
	end)
	Session.onJoin(function(player)
		setAttrs(player)
	end)
	Session.onChanged(function(player, key, _value)
		if key == "events" then
			setAttrs(player)
		end
	end)
	for _, p in ipairs(Players:GetPlayers()) do
		if Session.get(p) then
			setAttrs(p)
		end
	end
	TestHooks.onSet("GiantForce", onForce)
	TestHooks.onSet("SetGiant", onSetGiant)
	TestHooks.onSet("SetSpecial", onSetSpecial)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal(TestHooks.PREFIX .. "CalendarOffset"):Connect(function()
			soonSentFor = nil
			sendState() -- the calendar jumped: every client's times follow
		end)
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.25 then
			acc = 0
			local ok, err = pcall(Giant.step)
			if not ok then
				warn("[HFB] Giant.step: " .. tostring(err))
			end
		end
	end)
end

return Giant
