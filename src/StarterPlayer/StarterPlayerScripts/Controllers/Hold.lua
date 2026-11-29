--!nonstrict
-- Controllers/Hold: the release-timing huss on the client (M3-04; m3-contract.md sections B, C, E, G, I; numbers
-- m3-release-huss-numbers.md). Replaces Controllers/Ring (a Ring shim stays for Ui/BagPanel until M3-31).
--
-- The player presses the Huss input (key F, click, right trigger, the button), the bar fills, and the RELEASE is timed:
--   a tap (h < TAP_MAX_S) = one huss; in the perfect zone = three (PERFECT); a near miss = two; anything else = one.
-- This module:
--   * on the press edge (Main routes Input.onPunch here when the press is not a fight start) takes
--     t = os.clock() and sends Punch.Huss { phase = 'down' } with at = GetServerTimeNow() at the input;
--   * starts the bar at max(press, the local busy end) from its own Config.Punch.zone (Power, rebirths and Speed from
--     Profile.Changed, the fight band's zoneMult from Fight.State), snaps the drawn zone to Punch.Hold.zone on its arrival;
--   * on the release edge of the SAME press (Input's rawId: the touch's own TouchEnded, not the button's InputEnded) judges
--     with Config.Punch.judge, plays that grade at once (BurstClock: one, two or three hussies in the release's frame),
--     sends Punch.Huss { phase = 'up' } and corrects to the server's Punch.Result when it differs;
--   * auto-releases at the bar's end (grade one, 'over'), as the server does at barEnd + OVERHOLD_SLACK_S;
--   * in a fight keeps the slot rhythm: a slot (fight start, each busy end) with no press by its barEnd draws a Miss.
-- It decides nothing: Power on screen stays the server's Profile.Changed.
--
-- The bar view (Ui/HussBar through the HussButton, M3-05) is driven through these calls, every one pcall'd:
--   view.holdStart(zone, startAt)  zone = { T, w3, w2, barEnd, centre } in seconds; startAt = SERVER time (GetServerTimeNow
--                                  scale, M3-05-2) the bar starts: later than now when the press came during a busy time
--                                  (the bar waits). Called again with the same startAt when the server's zone differs.
--   view.holdEnd(grade, how)       a release: grade 'one'|'two'|'three', how 'tap'|'early'|'late'|'over'|'zone'
--   view.cancelHold()              the hold ended with no punch (busy, cancelled, left the pad, refused): the bar drops at once
--   view.setZone(zone)             the idle bar's bands (on the pad or in a fight, when the zone changes)
--   view.setHoldHint(on)           the press-and-hold glyph, on until the first two- or three-huss release of the session
--   view.setSpent(on)              the one-huss busy (the bar dims until the next hold can start)
--   view.landed(grade)             'three' floats PERFECT, 'two' and 'one' the small pops
--   view.missed()                  a fight slot with no press (the Miss)
--
-- API:
--   Hold.init(view?)                   Heartbeat step, Punch.Hold / Punch.Result / Punch.Schedule / Profile.Changed
--   Hold.setView(view)
--   Hold.press(source, t, rawId?)      the press edge (Main's Input.onPunch handler calls it)
--   Hold.release(source, t, rawId?)    the release edge (Input.onPunchRelease)
--   Hold.autoDown(t, perfect) / Hold.autoUp(t)   Controllers/AutoHold drives Auto Punch / Perfect Auto Punch
--   Hold.setFight(info?)               Controllers/Fight: { zoneMult, band, fightId } on the fight's start, nil at its end
--   Hold.cancel(reason)                end an open hold with no punch (death, fight start, left the pad, 'hit': the boss's strike)
--   Hold.holding() -> boolean          a hold is open (the bar is filling or waiting)
--   Hold.heldAt(serverT) -> number?    seconds the open hold has been held at that SERVER time (negative while it still waits
--                                      for a busy time); nil with no open hold. M5-F-3's strike line reads it at strikeAt.
--   Hold.fillAt(serverT) -> number?    the same as a share of the bar (held / barEnd), 0..1; hold.zone has T, w3, w2, centre
--   Hold.hitBusy(s)                    the boss's strike: busy for s seconds (the server's HIT_BUSY_S), the next slot opens after
--   events: 'released' meta = { cause, at } (at = the release's SERVER-time stamp, as sent), 'counter' { seq } when the
--   server's Punch.Result says the release countered (M5), 'refused' also carries why (the strike's cancel says why = 'hit')
--   Hold.onBagPad() -> boolean         the player stands on the own bag pad (same radius as the server's test)
--   Hold.current() -> state            { phase 'idle'|'busy'|'holding', context, seq, startLocal, zone, auto, busyUntil, ... }
--   Hold.busyEnd() -> number           local os.clock() the last huss's busy time ends
--   Hold.onEvent(fn)                   fn(kind, data): 'start' 'released' 'corrected' 'refused' 'cancelled' 'ignored' 'miss' 'takeover'
--   Hold.forgeDown(opts?)              TEST HOOK path only: sends a second down (seq + 1) without a hold, for 'double'
--   Hold.log, Hold.counts, Hold.sentLog, Hold.results, Hold.testNoBarUp (test hook 'over': no up is sent at the bar's end)
-- Seams: Hold.setSender(fn(payload)) (default Net Punch.Huss), Hold.setBagPadTest(fn), Hold.applyHold / applyResult /
-- applySchedule (the server's answers, for the edit-mode probe).
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local TestHooks = require(Shared:WaitForChild("TestHooks"))
local BoostRead = require(Shared:WaitForChild("BoostRead")) -- M3-FC-1: the zone boost the server judges with
local BurstClock = require(script.Parent:WaitForChild("BurstClock"))

local P = Config.Punch
local LOG_MAX = 80
local RANK = { one = 1, two = 2, three = 3 }

local Hold = {}
Hold.log = {} :: { any }
Hold.results = {} :: { any }
Hold.sentLog = {} :: { any }
Hold.counts = {
	downs = 0, ups = 0, sentDown = 0, sentUp = 0, holdingIgnored = 0, wrongRaw = 0, noHold = 0, off = 0, busy = 0,
	one = 0, two = 0, three = 0, taps = 0, over = 0, upgraded = 0, downgraded = 0, refused = 0, cancelled = 0, takeovers = 0,
	misses = 0, forged = 0, unmatched = 0, perfectDowngraded = 0, holdAnswers = 0, zoneSnapped = 0,
}

-- what the zone needs (Profile.Changed, Punch.Schedule)
local power = 0
local rebirths = 0
local speed = Config.Bag.DEFAULT_SPEED

local hold: any = nil -- the open hold
local busyUntil = 0 -- local os.clock() the last huss's busy time ends
local spentOn = false
local idleZoneKey: string? = nil
local hintOn = false
local fight: any = nil -- { fightId, zoneMult, band }
local slot: any = nil -- the fight's slot: { open, consumed }
local seq = 0
local pending: { [number]: any } = {} -- seq -> { grade, hussies, burstId, how, t0, ctx }
local view: any = nil
local events: { (string, any) -> () } = {}

-- ---------------------------------------------------------------------------------------------- plumbing
local function emit(kind: string, data: any)
	for _, fn in ipairs(table.clone(events)) do
		task.spawn(fn, kind, data)
	end
end
function Hold.onEvent(fn: (string, any) -> ()): () -> ()
	table.insert(events, fn)
	return function()
		local i = table.find(events, fn)
		if i then
			table.remove(events, i)
		end
	end
end

local function callView(method: string, ...: any)
	if view and type(view[method]) == "function" then
		local ok, err = pcall(view[method], ...)
		if not ok then
			warn("[HFB] Hold view." .. method .. " failed: " .. tostring(err))
		end
	end
end
function Hold.setView(v: any)
	view = v
end
function Hold.getView(): any
	return view
end

local function pushLog(entry: any)
	table.insert(Hold.log, entry)
	if #Hold.log > LOG_MAX then
		table.remove(Hold.log, 1)
	end
end

local function serverNow(t: number): number
	return workspace:GetServerTimeNow() - (os.clock() - t)
end
local function toServer(localT: number): number -- a local os.clock() time on the server-time scale the bar reads
	return workspace:GetServerTimeNow() + (localT - os.clock())
end

-- SendLag hook (Studio only): 'pressMs,releaseMs'. A delayed edge never overtakes an earlier one.
local function sendLagS(phase: string): number
	local v = TestHooks.get("SendLag")
	if typeof(v) ~= "string" then
		return 0
	end
	local a, b = string.match(v, "^%s*(%d+%.?%d*)%s*,%s*(%d+%.?%d*)%s*$")
	if not a then
		return 0
	end
	return (tonumber(if phase == "down" then a else b) or 0) / 1000
end

local sender: ((any) -> ())? = nil
function Hold.setSender(fn: ((any) -> ())?)
	sender = fn
end
local function fireNow(payload: any)
	if sender then
		sender(payload)
		return
	end
	local Net = require(Shared:WaitForChild("Net"))
	Net.get("Punch", "Huss"):FireServer(payload)
end
local lastDue = 0
local function sendHuss(payload: any)
	if payload.phase == "down" then
		Hold.counts.sentDown += 1
	else
		Hold.counts.sentUp += 1
	end
	table.insert(Hold.sentLog, { seq = payload.seq, phase = payload.phase, at = payload.at, auto = payload.auto, takeover = payload.takeover, sentAt = os.clock() })
	if #Hold.sentLog > LOG_MAX then
		table.remove(Hold.sentLog, 1)
	end
	local now = os.clock()
	local due = math.max(now + sendLagS(payload.phase), lastDue)
	lastDue = due
	if due <= now then
		local ok, err = pcall(fireNow, payload)
		if not ok then
			warn("[HFB] Hold send failed: " .. tostring(err))
		end
	else
		task.delay(due - now, function()
			local ok, err = pcall(fireNow, payload)
			if not ok then
				warn("[HFB] Hold send failed: " .. tostring(err))
			end
		end)
	end
end

-- ---------------------------------------------------------------------------------------------- the place
-- The own bag pad: the plot whose OwnerUserId is ours, its BagPad, horizontal distance <= Config.Bag.PAD_RADIUS.
local cachedPad: BasePart? = nil
local cachedAt = -math.huge
local function ownBagPad(): BasePart?
	local now = os.clock()
	if cachedPad and cachedPad.Parent and now - cachedAt < 1 then
		return cachedPad
	end
	cachedAt = now
	cachedPad = nil
	local plots = workspace:FindFirstChild("Plots") -- stream-ok: re-read every second until found
	local me = Players.LocalPlayer
	if not plots or not me then
		return nil
	end
	for _, plot in ipairs(plots:GetChildren()) do
		if plot:GetAttribute("OwnerUserId") == me.UserId then
			local pad = plot:FindFirstChild("BagPad")
			if pad and pad:IsA("BasePart") then
				cachedPad = pad
			end
			break
		end
	end
	return cachedPad
end

local bagPadTest: () -> boolean = function()
	local pad = ownBagPad()
	local char = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not pad or not root then
		return false
	end
	local d = root.Position - pad.Position
	return Vector2.new(d.X, d.Z).Magnitude <= Config.Bag.PAD_RADIUS
end
function Hold.setBagPadTest(fn: () -> boolean)
	bagPadTest = fn
end
function Hold.onBagPad(): boolean
	return bagPadTest()
end

local function currentContext(): string?
	if fight then
		return "fight"
	end
	if bagPadTest() then
		return "bag"
	end
	return nil
end

-- ---------------------------------------------------------------------------------------------- the zone
local function zoneFor(context: string): any
	if context == "fight" then
		local zm = fight and fight.zoneMult
		if typeof(zm) ~= "number" then
			zm = if fight and fight.band then Config.Fight.ZONE_MULT[fight.band] else nil
		end
		return P.zone(power, rebirths, speed, zm or 1, Config.Fight.W3_FLOOR_MS, BoostRead.get("zone"))
	end
	return P.zone(power, rebirths, speed, nil, nil, BoostRead.get("zone"))
end

local function sane(z: any): boolean
	if typeof(z) ~= "table" then
		return false
	end
	for _, k in ipairs({ "T", "w3", "w2", "barEnd", "centre" }) do
		local v = z[k]
		if typeof(v) ~= "number" or v ~= v or v <= 0 or v > 10 then
			return false
		end
	end
	return z.w3 < z.w2 and z.barEnd > z.centre
end

-- ---------------------------------------------------------------------------------------------- state reads
function Hold.busyEnd(): number
	return busyUntil
end

function Hold.current()
	local now = os.clock()
	local h = hold
	return {
		phase = if h then "holding" elseif now < busyUntil then "busy" else "idle",
		context = if h then h.context else currentContext(),
		seq = h and h.seq,
		rawId = h and h.rawId,
		startLocal = h and h.startLocal,
		zone = h and h.zone,
		auto = h and h.auto == true,
		handTaken = h and h.handTaken == true,
		busyUntil = busyUntil,
		fight = fight,
		slot = slot,
		power = power,
		rebirths = rebirths,
		speed = speed,
	}
end

local function setSpent(on: boolean)
	if spentOn ~= on then
		spentOn = on
		callView("setSpent", on)
	end
end

-- ---------------------------------------------------------------------------------------------- the punch played
local function adoptBusy(untilT: number)
	busyUntil = untilT
	if slot and fight then
		slot.open = math.max(slot.open, busyUntil)
	end
	-- a queued hold (pressed during the busy time) starts when the busy time really ends
	local h = hold
	if h and h.startLocal > os.clock() then
		local want = math.max(h.pressT, busyUntil)
		if math.abs(want - h.startLocal) > 0.002 then
			h.startLocal = want
			callView("holdStart", h.zone, toServer(h.startLocal))
		end
	end
end

local function play(grade: string, how: string, context: string, theSeq: number, t: number, meta: any)
	local hussies = P.HUSSIES[grade]
	local id, t0 = BurstClock.start(grade, context, { seq = theSeq }, hussies)
	busyUntil = t0 + P.busyAfter(grade, speed)
	callView("holdEnd", grade, how)
	callView("landed", grade)
	if grade == "one" then
		setSpent(true)
	end
	if context == "fight" then
		slot = { open = busyUntil, consumed = false }
	end
	pending[theSeq] = { grade = grade, hussies = hussies, burstId = id, how = how, t0 = t0, ctx = context }
	Hold.counts[grade] += 1
	if how == "tap" then
		Hold.counts.taps += 1
	elseif how == "over" then
		Hold.counts.over += 1
	end
	emit("released", { seq = theSeq, grade = grade, how = how, context = context, burstId = id, t0 = t0, meta = meta })
	return id, t0
end

local function better(a: string, b: string): string
	return if RANK[a] >= RANK[b] then a else b
end

-- End the open hold at t (os.clock()): judge, play, send the up.
local function finish(t: number, cause: string)
	local h = hold
	if not h then
		return
	end
	hold = nil
	local d = t - h.startLocal
	local payload = { seq = h.seq, phase = "up", at = serverNow(t) }
	if h.handTaken then
		payload.takeover = true
	end
	if d < 0 then
		-- press and release both inside a busy time: nothing (the server closes its hold and answers 'busy')
		sendHuss(payload)
		Hold.counts.busy += 1
		callView("cancelHold")
		callView("refused") -- M4-Q1 fix 4: a swallowed tap answers with a small shake
		if slot and fight then
			slot.consumed = false
		end
		emit("cancelled", { seq = h.seq, reason = "busy" })
		return
	end
	local grade, how = P.judge(d, h.zone)
	if h.auto then
		if h.handTaken then
			local g = better(grade, h.autoGrade)
			if g ~= grade then
				grade, how = g, "zone"
			end
		else
			grade, how = h.autoGrade, "zone"
		end
	end
	if cause == "bar" and Hold.testNoBarUp == true then
		Hold.counts.suppressedUp = (Hold.counts.suppressedUp or 0) + 1 -- TestClient 'over': the server's expiry resolves it
	else
		sendHuss(payload)
	end
	local id, t0 = play(grade, how, h.context, h.seq, t, { cause = cause, at = payload.at })
	pushLog({
		seq = h.seq, ctx = h.context, grade = grade, how = how, auto = h.auto, takeover = h.handTaken,
		h = d, offMs = (d - h.zone.centre) * 1000, w3 = h.zone.w3, w2 = h.zone.w2, centre = h.zone.centre,
		barEnd = h.zone.barEnd, cause = cause, t0 = t0, power = power,
	})
end

function Hold.cancel(reason: string?)
	local h = hold
	if not h then
		return
	end
	hold = nil
	Hold.counts.cancelled += 1
	callView("cancelHold")
	emit("cancelled", { seq = h.seq, reason = reason })
end

function Hold.holding(): boolean
	return hold ~= nil
end

function Hold.heldAt(serverT: number): number?
	local h = hold
	if not h then
		return nil
	end
	return (os.clock() + (serverT - workspace:GetServerTimeNow())) - h.startLocal
end

function Hold.fillAt(serverT: number): number?
	local held = Hold.heldAt(serverT)
	if held == nil or not hold then
		return nil
	end
	return math.clamp(held / hold.zone.barEnd, 0, 1)
end

-- The boss's strike landed (Controllers/Fight, M5): the next hold waits `s` seconds and the fight's slot reopens after it, as the
-- server's busy time does; the server's Punch.Result busyUntil then corrects it if it differs.
function Hold.hitBusy(s: number)
	busyUntil = math.max(busyUntil, os.clock() + s)
	if fight then
		slot = { open = busyUntil, consumed = false }
	end
end

-- ---------------------------------------------------------------------------------------------- the press edge
local function openHold(source: string, t: number, rawId: string?, context: string, auto: boolean?, autoGrade: string?): boolean
	seq += 1
	local startLocal = math.max(t, busyUntil)
	local zone = zoneFor(context)
	hold = {
		seq = seq, rawId = rawId, source = source, context = context, pressT = t, startLocal = startLocal, zone = zone,
		auto = auto == true, autoGrade = autoGrade, handTaken = false,
	}
	Hold.counts.downs += 1
	if slot and fight then
		slot.consumed = true
	end
	local payload = { seq = seq, phase = "down", at = serverNow(t), context = context }
	if auto then
		payload.auto = true
	end
	sendHuss(payload)
	callView("holdStart", zone, toServer(startLocal))
	emit("start", { seq = seq, context = context, startLocal = startLocal, queued = startLocal > t, auto = auto == true, zone = zone })
	return true
end

function Hold.press(source: string, t: number, rawId: string?)
	local h = hold
	if h then
		if h.auto and not h.handTaken and currentContext() == "bag" then
			-- a hand press takes the auto hold: no new down; the hand's release sends the up with takeover (contract G)
			h.handTaken = true
			h.rawId = rawId
			h.source = source
			Hold.counts.takeovers += 1
			emit("takeover", { seq = h.seq })
			return
		end
		Hold.counts.holdingIgnored += 1
		emit("ignored", { why = "holding", source = source })
		return
	end
	local context = currentContext()
	if not context then
		Hold.counts.off += 1
		emit("ignored", { why = "off", source = source })
		return
	end
	openHold(source, t, rawId, context)
end

function Hold.release(source: string, t: number, rawId: string?)
	local h = hold
	if not h then
		Hold.counts.noHold += 1
		return
	end
	if h.auto and not h.handTaken then
		-- an auto hold ends only at its own time (AutoHold) unless a hand took it
		Hold.counts.wrongRaw += 1
		return
	end
	if rawId ~= nil and h.rawId ~= nil and h.rawId ~= rawId then
		Hold.counts.wrongRaw += 1 -- another finger or key lifted
		return
	end
	Hold.counts.ups += 1
	finish(t, "input")
end

function Hold.autoDown(t: number, perfect: boolean): boolean
	if hold then
		return false
	end
	local context = currentContext()
	if context ~= "bag" then
		return false
	end
	return openHold("auto", t, "auto", context, true, if perfect then Config.AutoPunch.PERFECT_RELEASE else Config.AutoPunch.RELEASE)
end

function Hold.autoUp(t: number)
	local h = hold
	if h and h.auto and not h.handTaken then
		Hold.counts.ups += 1
		finish(t, "auto")
	end
end

-- TEST HOOK path (AutoRelease = double): a second down while a hold is open, sent as a forged client would
function Hold.forgeDown(opts: any?)
	seq += 1
	Hold.counts.forged += 1
	sendHuss({ seq = seq, phase = "down", at = serverNow(os.clock()), context = (opts and opts.context) or (hold and hold.context) or "bag" })
	return seq
end

-- ---------------------------------------------------------------------------------------------- the fight
function Hold.setFight(info: any?)
	if info then
		Hold.cancel("fightStart") -- a bag hold is cancelled by the server at the fight's start
		fight = { fightId = info.fightId, zoneMult = info.zoneMult, band = info.band, attackMode = info.attackMode }
		slot = { open = os.clock(), consumed = false }
	else
		if fight then
			Hold.cancel("fightEnd")
		end
		fight = nil
		slot = nil
	end
end

-- ---------------------------------------------------------------------------------------------- the step
function Hold.step(now: number)
	local h = hold
	if h then
		if h.context == "bag" and not fight and not bagPadTest() then
			Hold.cancel("left")
		elseif now >= h.startLocal + h.zone.barEnd then
			-- the bar is full: it lets go by itself (one huss, 'over')
			finish(h.startLocal + h.zone.barEnd, "bar")
		end
	end
	if spentOn and now >= busyUntil then
		setSpent(false)
	end
	-- the idle bar's bands follow Power, rebirths, Speed and the band; the hold glyph shows until the first two or three
	if not hold then
		local ctx = currentContext()
		if ctx then
			local z = zoneFor(ctx)
			local key = string.format("%.4f|%.4f|%.4f|%.4f", z.w3, z.w2, z.centre, z.barEnd)
			if key ~= idleZoneKey then
				idleZoneKey = key
				callView("setZone", z)
			end
		else
			idleZoneKey = nil
		end
		local wantHint = ctx ~= nil and Hold.counts.two + Hold.counts.three == 0
		if wantHint ~= hintOn then
			hintOn = wantHint
			callView("setHoldHint", wantHint)
		end
	end
	local s = slot
	-- M5: with attacks (attackMode set by Fight.State) an idle slot is no Miss: the server turns it into a telegraphed attack the
	-- player can still counter with a tap, and a client Miss's busy time would swallow that tap. Old servers keep the Miss.
	if s and fight and not fight.attackMode and not hold and not s.consumed and now >= math.max(s.open, busyUntil) + zoneFor("fight").barEnd then
		-- a slot with no press by its bar's end: the Miss (the server takes the heart; the boss's attack is Fight.Heart's)
		Hold.counts.misses += 1
		callView("missed")
		busyUntil = now + P.BURST_LEN
		slot = { open = busyUntil, consumed = false }
		emit("miss", { at = now })
	end
end

-- ---------------------------------------------------------------------------------------------- the server's answers
local function onHoldAnswer(p: any)
	if typeof(p) ~= "table" or typeof(p.seq) ~= "number" then
		return
	end
	Hold.counts.holdAnswers += 1
	local h = hold
	if p.accepted == false then
		Hold.counts.refused += 1
		table.insert(Hold.results, { kind = "hold", seq = p.seq, accepted = false, reason = p.reason })
		if h and h.seq == p.seq then
			hold = nil
			callView("cancelHold")
			if slot and fight then
				slot.consumed = false
			end
			emit("refused", { seq = p.seq, reason = p.reason, phase = "down", auto = h.auto })
		else
			emit("refused", { seq = p.seq, reason = p.reason, phase = "down", stale = true })
		end
		return
	end
	if h and h.seq == p.seq and sane(p.zone) then
		local z = p.zone
		local zz = h.zone
		if math.abs(z.centre - zz.centre) > 0.0005 or math.abs(z.w3 - zz.w3) > 0.0005 or math.abs(z.w2 - zz.w2) > 0.0005 or math.abs(z.barEnd - zz.barEnd) > 0.0005 then
			Hold.counts.zoneSnapped += 1
			h.zone = { T = z.T, w3 = z.w3, w2 = z.w2, barEnd = z.barEnd, centre = z.centre }
			callView("holdStart", h.zone, toServer(h.startLocal))
		end
		if typeof(p.startAt) == "number" then
			h.serverStartDiff = (os.clock() + (p.startAt - workspace:GetServerTimeNow())) - h.startLocal
		end
	end
end
Hold.applyHold = onHoldAnswer

local function onResult(p: any)
	if typeof(p) ~= "table" or typeof(p.seq) ~= "number" then
		return
	end
	table.insert(Hold.results, { kind = "result", seq = p.seq, accepted = p.accepted, reason = p.reason, grade = p.grade, how = p.how, hussies = p.hussies, offMs = p.offMs })
	if #Hold.results > LOG_MAX then
		table.remove(Hold.results, 1)
	end
	local rec = pending[p.seq]
	local h = hold
	if p.accepted == false then
		Hold.counts.refused += 1
		if rec then
			pending[p.seq] = nil
			BurstClock.cancel(rec.burstId, "refused") -- F fades 30 ms; beats not yet fired do not fire
			busyUntil = math.min(busyUntil, os.clock())
			setSpent(false)
		elseif h and h.seq == p.seq then
			hold = nil -- the server cancelled the open hold (fight start or end, left the pad, died, carrying...)
			callView("cancelHold")
		end
		emit("refused", { seq = p.seq, reason = p.reason, why = p.why, burstId = rec and rec.burstId, phase = "up" })
		return
	end
	if not RANK[p.grade] then
		return
	end
	if not rec then
		if h and h.seq == p.seq then
			-- the server resolved the hold itself (no release by barEnd + slack): it is one huss, 'over'
			hold = nil
			play(p.grade, if typeof(p.how) == "string" then p.how else "over", h.context, h.seq, os.clock(), { cause = "server" })
			rec = pending[p.seq]
		else
			Hold.counts.unmatched += 1
			return
		end
	end
	pending[p.seq] = nil
	if p.counter == true then
		emit("counter", { seq = p.seq, grade = p.grade }) -- M5: the release countered the boss's attack (Controllers/Fight confirms the telegraph)
	end
	local sh = P.HUSSIES[p.grade]
	local changed = nil
	if sh ~= rec.hussies then
		changed = BurstClock.adjust(rec.burstId, sh)
		if sh < rec.hussies then
			Hold.counts.downgraded += 1
			if rec.grade == "three" then
				Hold.counts.perfectDowngraded += 1 -- the PERFECT float is not retracted (contract I)
			end
		else
			Hold.counts.upgraded += 1
		end
		emit("corrected", { seq = p.seq, from = rec.grade, to = p.grade, change = changed, burstId = rec.burstId })
		if p.grade == "one" and rec.grade ~= "one" then
			setSpent(true)
		end
	end
	for i = #Hold.log, 1, -1 do
		local e = Hold.log[i]
		if e.seq == p.seq then
			e.serverGrade = p.grade
			e.serverHow = p.how
			e.serverOffMs = p.offMs
			e.change = changed
			break
		end
	end
	if typeof(p.busyUntil) == "number" then
		local lb = os.clock() + (p.busyUntil - workspace:GetServerTimeNow())
		-- the server's busy end is the one the next hold starts from; trust it within a sane distance of ours
		if math.abs(lb - busyUntil) <= 1 then
			adoptBusy(lb)
		end
	elseif changed then
		adoptBusy(rec.t0 + P.busyAfter(p.grade, speed))
	end
end
Hold.applyResult = onResult

local function onSchedule(p: any)
	if typeof(p) == "table" and typeof(p.speedLevel) == "number" then
		speed = math.clamp(math.floor(p.speedLevel), 1, #P.HOLD_T)
	end
end
Hold.applySchedule = onSchedule

local function onProfile(p: any)
	if typeof(p) ~= "table" then
		return
	end
	if typeof(p.power) == "number" then
		power = p.power
	end
	if typeof(p.rebirths) == "number" then
		rebirths = p.rebirths
	end
	if typeof(p.speedLevel) == "number" then
		speed = math.clamp(math.floor(p.speedLevel), 1, #P.HOLD_T)
	end
end
Hold.applyProfile = onProfile

local started = false
function Hold.init(v: any?)
	if started then
		return
	end
	started = true
	if v then
		view = v
	end
	local Net = require(Shared:WaitForChild("Net"))
	Net.get("Punch", "Hold").OnClientEvent:Connect(onHoldAnswer)
	Net.get("Punch", "Result").OnClientEvent:Connect(onResult)
	Net.get("Punch", "Schedule").OnClientEvent:Connect(onSchedule)
	Net.get("Profile", "Changed").OnClientEvent:Connect(onProfile)
	RunService.Heartbeat:Connect(function()
		Hold.step(os.clock())
	end)
	local me = Players.LocalPlayer
	if me then
		me.CharacterRemoving:Connect(function()
			Hold.cancel("died")
		end)
	end
end

return Hold
