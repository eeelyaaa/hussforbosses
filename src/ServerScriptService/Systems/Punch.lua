--!strict
-- Systems/Punch: the release huss on the server (M3-03; team/requirements/m3-contract.md sections B, C, E, F, G;
-- numbers m3-release-huss-numbers.md). The manager's words (decisions.md, notes after M2, item 3): tap = one huss;
-- press and hold fills a bar; let go in the perfect zone = three hussies and PERFECT; a near miss = two; further = one.
-- The server owns the bar's timing from the press and judges the release.
--
-- One c2s remote, Punch.Huss { seq, phase 'down'|'up', at, context?, auto?, takeover? } (TEAM CALL M3-02-1), answered
-- by Punch.Hold (one per down) and Punch.Result (one per accepted up, refused up, expiry or cancel). Per player:
--   idle -> (down accepted) holding -> (up accepted, refused, expired or cancelled) idle; the busy time after a punch
--   is a clock (busyEnd), not a state: a down during it is KEPT and its hold starts when the busy time ends.
-- Two clocks, never mixed (TEAM CALL M3-03-1): the CLAIMED clock (the client's GetServerTimeNow stamps `at`, each
-- bounded to [receipt - TAP_TIME_PAST_S, receipt + TAP_TIME_FUTURE_S], else the receipt time) and the RECEIPT clock
-- (the server's GetServerTimeNow when the edge arrived). Hold start = max(down, busy end) on each clock; the judged
-- hold is the claimed one unless it differs from the receipt one by more than HOLD_SLACK_S (then the receipt one,
-- stats.holdMismatch += 1, never a refusal). With a steady latency the two agree exactly, chained holds included.
--   down  refused (Punch.Hold accepted=false): 'state' (no character, dead, carrying, knocked down), 'place' (bag: not on
--         the own bag pad, or a fight running; fight: no fight running), 'holding' (a hold is open), 'seq' (not greater
--         than the last accepted down's), then auto: Systems/AutoPunch.refuse ('place' | 'pass' | 'rate').
--   up    only for the open hold's seq (else dropped unanswered, stats.noHold). Place and state re-checked
--         ('cancelled'). Judged h < 0 = press and release both inside the busy time: 'busy', no punch. Gap: the up's
--         receipt at least RATE_TOLERANCE x (busyAfter(previous grade) + minHold(this grade)) after the previous
--         accepted release's receipt, else 'rate', no punch. The hold closes either way.
--   expiry no up by startAt + barEnd + OVERHOLD_SLACK_S (receipt clock, Heartbeat): accepted, grade 'one', how 'over'
--         (an auto hold: its auto grade, TEAM CALL M3-03-3).
--   cancel Result 'cancelled', no punch: fight start (a bag hold), fight end (a fight hold), death, carry start, leaving
--         the game (state dropped). Knockdown follows a fight's loss, so the fight end cancels it.
-- Beats: one Heartbeat queue (never task.delay), hussies beats at t0 + BEAT[n], t0 = the up's receipt. Values: bag
-- Bag.value (HUSS_VALUE x Strength x Bag.mult, BIG_MULT on beat 3), fight Power x HUSS_VALUE (x BIG_MULT on beat 3).
-- Fights (section E): a slot opens at fight start and at each busy end after a landed fight release.
-- M5-F-1 (P3, m5-design.md 1.2-1.8; Systems/Fight "attacks" owns the schedule and the judging): each slot opening goes
-- to Fight.attackSlot (the first slot, then every GAP[band] + 1-th, is an attack); a landed fight release goes to
-- Fight.attackRelease with the time its hold was judged on (counter = every beat x COUNTER_MULT, Result counter=true);
-- a free slot with no down by slot open + barEnd + STALL_SLACK_S becomes an attack (Fight.stallAttack); at strikeAt +
-- RESOLVE_S with no counter the strike cancels an open fight hold (Result 'cancelled', why 'hit'), busy HIT_BUSY_S,
-- one heart 'hit' (Fight.strike), next slot. Taps never cost a heart.
-- Legacy (HFB_FightAttack false, Studio only; the M3/M4 checks): no attacks; a stalled slot is a Miss (heart 'stall',
-- busy BURST_LEN, next slot) and a one-huss release from Config.Fight.ONE_HUSS_HEART_FROM up costs a heart ('one').
-- Auto (section G): an auto hold's result is exactly its auto grade; takeover = max(hand, auto). Auto releases mark
-- no funnel event. Funnel: FirstBagPunch on the first accepted hand bag release, FirstPerfectLanded on the first
-- hand three (a takeover's hand must judge three itself).
-- M5-GD-11 (W5-FIX-A): the fight clock. A fight down or up RECEIVED at or after the fight's endsAt is refused 'over' (Punch.Hold /
-- Punch.Result); past endsAt the Heartbeat lands no expiry, opens no slot, resolves no strike, and calls Fight.clockTick once no
-- burst of that fight is still landing. SF1: land passes Punch.lagAllow(player) (measured ping, HFB_PingOverride) to
-- Fight.attackRelease.
-- A malformed payload is dropped and counted (stats.dropped), never answered and never an error.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local Session = require(script.Parent.Parent.Data.Session)
local Bag = require(script.Parent.Bag)
local Fight = require(script.Parent.Fight)
local Funnel = require(script.Parent.Funnel)
local AutoPunch = require(script.Parent.AutoPunch)
local Boosts = require(script.Parent.Boosts) -- M3-FC-1: zone (focus track x pet_focus)
local TestHooks = require(Shared.TestHooks) -- W5-FIX-A: HFB_PingOverride (nil outside Studio)
local History = require(script.Parent.History) -- M7-R0: stats.perfects (batched, silent; Systems/History)

-- Other players who see a burst (Punch.Burst: unreliable, 150 studs, not the owner).
local BURST_SEEN_STUDS = 150
local RANK = { one = 1, two = 2, three = 3 }

type Zone = { T: number, w3: number, w2: number, barEnd: number, centre: number }

type Burst = {
	seq: number,
	context: string,
	grade: string,
	how: string,
	offMs: number,
	hussies: number,
	t0: number,
	nextBeat: number, -- 1..hussies, the next beat to apply; hussies + 1 = done
	fightId: number,
	dead: boolean, -- B22: the fight was won on an earlier beat
	heartAfter: boolean, -- legacy (attacks off): a one-huss release from ONE_HUSS_HEART_FROM up: a heart once it lands
	auto: boolean,
	counter: boolean, -- M5-F-1: the release countered the boss's wind-up (every beat x COUNTER_MULT)
}

type Hold = {
	seq: number,
	context: string,
	fightId: number,
	auto: string?, -- the auto grade ('two'|'three') for an auto hold, nil for a hand hold
	zone: Zone,
	speed: number,
	pressAt: number, -- receipt clock
	claimedPress: number, -- claimed clock (bounded)
	startRx: number, -- max(pressAt, busyEndRx)
	startAt: number, -- max(claimedPress, busyEndAt); sent in Punch.Hold
}

type State = {
	lastDownSeq: number?,
	hold: Hold?,
	busyEndRx: number, -- end of the last busy time, receipt clock
	busyEndAt: number, -- the same on the claimed clock
	lastReleaseRx: number?, -- receipt of the last accepted release
	lastGrade: string?, -- its grade
	bursts: { Burst },
	slotOpen: number?, -- fights: when the current slot opened (receipt clock); nil once it has a press
}

local Punch = {}

local states: { [Player]: State } = {}

-- ---------------------------------------------------------------- SF1 (M5-GD-11, W5-FIX-A): measured ping
-- player:GetNetworkPing() sampled once a second per player in a fight, the last Config.Fight.ATTACK.LAG.PING_WINDOW_S kept;
-- the allowance uses the highest sample, so a ping that just rose does not cut anyone. Cleared on leave.
-- Used as returned: if it is a round trip, the allowance is only more generous, and Config.Fight.lagAllow caps it.
local pings: { [Player]: { { t: number, v: number } } } = {}
local pingAt: { [Player]: number } = {}

local function samplePing(player: Player, now: number)
	local ok, v = pcall(function()
		return (player :: any):GetNetworkPing()
	end)
	if not ok or typeof(v) ~= "number" or v ~= v or v < 0 or v == math.huge then
		return
	end
	local list = pings[player]
	if not list then
		list = {}
		pings[player] = list
	end
	table.insert(list, { t = now, v = v })
	local W = Config.Fight.ATTACK.LAG.PING_WINDOW_S
	while #list > 0 and now - list[1].t > W do
		table.remove(list, 1)
	end
	pingAt[player] = now
end

-- The ping the SF1 allowance uses now (HFB_PingOverride in Studio, else the highest sample over the window; 0 with none).
function Punch.pingFor(player: Player): number
	local o = TestHooks.get("PingOverride")
	if typeof(o) == "number" and o == o then
		return math.clamp(o, 0, 1)
	end
	local list = pings[player]
	if not list or #list == 0 then
		samplePing(player, workspace:GetServerTimeNow())
		list = pings[player]
	end
	local m = 0
	local now = workspace:GetServerTimeNow()
	local W = Config.Fight.ATTACK.LAG.PING_WINDOW_S
	for _, e in ipairs(list or {}) do
		if now - e.t <= W + 1 and e.v > m then
			m = e.v
		end
	end
	return m
end

-- The claimed-lag allowance for this player now (Config.Fight.lagAllow of Punch.pingFor).
function Punch.lagAllow(player: Player): number
	return Config.Fight.lagAllow(Punch.pingFor(player))
end

-- What checks read (server-side truth).
Punch.stats = {
	refused = {} :: { [string]: number }, -- by reason, downs and ups
	dropped = 0, -- malformed payloads
	accepted = 0, -- accepted releases (expiries included)
	downs = 0, -- accepted downs
	stalls = 0,
	holdMismatch = 0,
	autoEarly = 0, -- auto releases sooner than the grade's minimum hold, graded by the receipt hold (M3-06 SF3)
	noHold = 0,
	expired = 0,
	cancelled = 0,
	reportDropped = 0, -- Punch.Report payloads ignored (retiring remote, M3-07 deletes it)
	byGrade = { one = 0, two = 0, three = 0 } :: { [string]: number },
	schedules = 0,
	lastSchedule = {} :: { [number]: any },
	lastResult = {} :: { [number]: any },
	lastHold = {} :: { [number]: any },
	log = {} :: { any }, -- one entry per applied beat: userId, seq, context, grade, how, offMs, n, t0, due, appliedAt, late, value, contact
}
Punch.log = Punch.stats.log

local function logBeat(e: any)
	table.insert(Punch.stats.log, e)
	if #Punch.stats.log > 300 then
		table.remove(Punch.stats.log, 1)
	end
end

local function state(player: Player): State
	local s = states[player]
	if not s then
		s = { busyEndRx = -math.huge, busyEndAt = -math.huge, bursts = {} }
		states[player] = s
	end
	return s
end

local function speedLevel(player: Player): number
	local p = Session.get(player)
	return if p then p.speedLevel else Config.Bag.DEFAULT_SPEED
end

-- The zone the server judges with now (Config.Punch.zone; a fight: the band's zoneMult read at fight start and
-- Config.Fight.W3_FLOOR_MS). Power and rebirths are the server's, at the moment of the call (the press).
function Punch.zoneFor(player: Player, fight: Fight.FightT?): Zone
	local p = Session.get(player)
	local power = if p then p.power else 0
	local rebirths = if p and typeof(p.rebirths) == "number" then p.rebirths else 0
	local lv = speedLevel(player)
	local boost = Boosts.get(player, "zone")
	if fight then
		return Config.Punch.zone(power, rebirths, lv, fight.zoneMult, Config.Fight.W3_FLOOR_MS, boost)
	end
	return Config.Punch.zone(power, rebirths, lv, nil, nil, boost)
end

-- The Punch.Schedule payload (M3): the zone at the player's Power now, in the context the player is in.
-- ringClose and cycle are RETIRING fields for the M2 client until M3-04 lands (M3-07 removes them).
function Punch.schedule(player: Player): any
	local lv = speedLevel(player)
	local fight = Fight.get(player)
	local z = Punch.zoneFor(player, fight)
	return {
		speedLevel = lv,
		T = z.T,
		w3 = z.w3,
		w2 = z.w2,
		barEnd = z.barEnd,
		centre = z.centre,
		oneBusy = Config.Punch.busyAfter("one", lv),
		burstLen = Config.Punch.BURST_LEN,
		context = if fight then "fight" else "bag",
		ringClose = z.T, -- RETIRING (M3-07)
		cycle = Config.Punch.CYCLE(lv), -- RETIRING (M3-07)
	}
end

function Punch.sendSchedule(player: Player)
	if player.Parent ~= Players then
		return
	end
	local payload = Punch.schedule(player)
	Punch.stats.schedules += 1
	Punch.stats.lastSchedule[player.UserId] = payload
	Net.get("Punch", "Schedule"):FireClient(player, payload)
end

local function refusedCount(reason: string)
	Punch.stats.refused[reason] = (Punch.stats.refused[reason] or 0) + 1
end

local function sendHold(player: Player, seq: number, accepted: boolean, reason: string?, h: Hold?)
	if not accepted and reason then
		refusedCount(reason)
	end
	local payload = {
		seq = seq,
		accepted = accepted,
		reason = reason,
		startAt = if h then h.startAt else nil,
		zone = if h then { T = h.zone.T, w3 = h.zone.w3, w2 = h.zone.w2, barEnd = h.zone.barEnd, centre = h.zone.centre } else nil,
	}
	Punch.stats.lastHold[player.UserId] = payload
	if player.Parent == Players then
		Net.get("Punch", "Hold"):FireClient(player, payload)
	end
end

-- Punch.Result for a hold that ends with no punch (refused up, cancel).
-- why (M5-F-1): 'hit' with reason 'cancelled' = the boss's strike cancelled the hold.
local function sendNoPunch(player: Player, h: Hold, reason: string, heldS: number?, why: string?)
	if reason == "cancelled" then
		Punch.stats.cancelled += 1
	end
	refusedCount(reason)
	local s = states[player]
	local payload = {
		seq = h.seq,
		accepted = false,
		reason = reason,
		context = h.context,
		heldS = heldS,
		auto = if h.auto then true else nil,
		busyUntil = if s then s.busyEndAt else nil,
		why = why,
	}
	Punch.stats.lastResult[player.UserId] = payload
	if player.Parent == Players then
		Net.get("Punch", "Result"):FireClient(player, payload)
	end
end

-- Applies every due beat of the player's bursts, in order (a late Heartbeat applies every missed beat).
local function drain(player: Player, now: number, force: boolean?)
	local s = states[player]
	if not s then
		return
	end
	local i = 1
	while i <= #s.bursts do
		local b = s.bursts[i]
		while b.nextBeat <= b.hussies do
			local n = b.nextBeat
			local due = b.t0 + Config.Punch.BEAT[n]
			if now < due and not force then
				break
			end
			b.nextBeat = n + 1
			local value = 0
			local contact = false
			if not b.dead then
				if b.context == "bag" then
					value = Bag.applyBeat(player, b.grade, n)
					contact = true
				else
					local won
					contact, won = Fight.applyBeat(player, b.fightId, b.seq, b.grade, n, b.counter)
					if won then
						b.dead = true
					end
				end
			end
			logBeat({
				userId = player.UserId,
				seq = b.seq,
				context = b.context,
				grade = b.grade,
				how = b.how,
				offMs = b.offMs,
				auto = b.auto,
				n = n,
				t0 = b.t0,
				due = due,
				appliedAt = now,
				late = now - due,
				value = value,
				contact = contact,
			})
			-- the one-huss heart lands after the punch (Q1), never after the winning punch
			if n == b.hussies and b.heartAfter and not b.dead then
				local f = Fight.get(player)
				if f and f.fightId == b.fightId then
					Fight.miss(player, "one")
				end
			end
		end
		if b.nextBeat > b.hussies then
			table.remove(s.bursts, i)
		else
			i += 1
		end
	end
end

local function showOthers(player: Player, context: string, grade: string, hussies: number, t0: number, auto: boolean)
	local r = Bag.root(player)
	if r then
		Net.fireNear("Punch", "Burst", r.Position, BURST_SEEN_STUDS, player, {
			userId = player.UserId,
			context = context,
			grade = grade,
			hussies = hussies,
			auto = if auto then true else nil,
			t0 = t0,
		})
	end
end

-- 'state' when the player cannot punch at all now (no character, dead, carrying, knocked down), else nil.
local function stateWhy(player: Player): string?
	local r = Bag.root(player)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not r or not hum or hum.Health <= 0 then
		return "state"
	end
	local p = Session.get(player)
	-- M7 CARRY_STACK (W2 merge): a carrier who is in a fight may punch (flag off: no fight starts while carrying)
	if not p or (p.carry ~= nil and not (p.carry.state == "carrying" and Fight.get(player) ~= nil)) then
		return "state"
	end
	if Fight.knockedDown(player) then
		return "state"
	end
	return nil
end

-- 'place' when the player is not in this context now (bag: on the own bag pad with no fight; fight: a running fight,
-- the same one as the hold's when fightId is given), else nil.
local function placeWhy(player: Player, context: string, fightId: number?): string?
	local f = Fight.get(player)
	if context == "bag" then
		if f or not Bag.onOwnPad(player) then
			return "place"
		end
	else
		if not f or (fightId and f.fightId ~= fightId) then
			return "place"
		end
	end
	return nil
end

-- Bounded claimed time of an edge: the client's stamp if within the sanity window of the receipt, else the receipt.
local function claimed(at: number, rx: number): number
	if at - rx > Config.Punch.TAP_TIME_FUTURE_S or rx - at > Config.Punch.TAP_TIME_PAST_S then
		return rx
	end
	return at
end

-- M7 W1 (scripter B, contract requirements/m7-contract.md section 4): Punch.onPaid(fn(player, info)), info = { context = 'bag',
-- grade = 'one'|'two'|'three', auto = boolean }: once per bag release the server accepted and pays Power for (land, below). Fight
-- punches never fire it. Each listener runs in its own thread, so a listener's error never reaches the release. Systems/Meter is
-- the first listener (the Server Huss Meter counts only these).
local paidFns: { (Player, any) -> () } = {}
function Punch.onPaid(fn: (Player, any) -> ())
	table.insert(paidFns, fn)
end
local function firePaid(player: Player, info: any)
	for _, fn in ipairs(paidFns) do
		task.spawn(fn, player, table.clone(info))
	end
end
-- Studio checks only (studio/checks/Meter*.lua): what a paid bag release sends, without a client.
if RunService:IsStudio() then
	Punch._firePaidForTest = firePaid
end

-- Ends the open hold with a punch (an accepted up or an expiry): value, beats, busy, funnel, slot, heart rule.
-- hand = a hand release (a hand hold, or a takeover of an auto hold); handThree = the hand itself judged three.
-- at = the release time the hold was judged with (claimed, or the receipt after a mismatch): M5-F-1 judges the
-- counter on it. expiry = the server ended the hold (Heartbeat): never a counter and never moves an attack.
local function land(player: Player, s: State, h: Hold, rx: number, at: number, grade: string, how: string, heldS: number, hand: boolean, handThree: boolean, expiry: boolean?)
	s.hold = nil
	local hussies = Config.Punch.HUSSIES[grade]
	local busy = Config.Punch.busyAfter(grade, h.speed)
	s.busyEndRx = rx + busy
	s.busyEndAt = at + busy
	s.lastReleaseRx = rx
	s.lastGrade = grade
	Punch.stats.accepted += 1
	Punch.stats.byGrade[grade] = (Punch.stats.byGrade[grade] or 0) + 1
	local isAuto = h.auto ~= nil
	if isAuto then
		AutoPunch.stats.accepted += 1
	end
	if hand then
		if h.context == "bag" then
			Funnel.mark(player, "FirstBagPunch")
		end
		if handThree then
			Funnel.mark(player, "FirstPerfectLanded")
			History.perfect(player) -- M7-R0: counted in memory, folded into the profile by the next History flush
		end
	end
	local offMs = (heldS - h.zone.centre) * 1000
	local gains: { number } = {}
	local fight = Fight.get(player)
	local counter = false
	local attacks = fight ~= nil and fight.attack ~= nil
	if h.context == "bag" then
		gains = Bag.gains(player, grade)
		firePaid(player, { context = "bag", grade = grade, auto = isAuto }) -- M7: Punch.onPaid (the meter)
	elseif fight then
		-- M5-F-1: judged against the boss's attack first (counter / moved), then the next slot (maybe an attack)
		if attacks then
			counter = Fight.attackRelease(player, at, rx, h.startAt, h.startRx, expiry == true, Punch.lagAllow(player)) -- SF1
		end
		local cm = if counter then Config.Fight.ATTACK.COUNTER_MULT else 1
		local gv = Config.Punch.HUSS_VALUE[grade]
		for n = 1, hussies do
			gains[n] = fight.playerPower * gv * (if n == 3 then Config.Punch.BIG_MULT else 1) * cm * (fight.dmgMult or 1) -- REL-FIGHT-1
		end
		s.slotOpen = s.busyEndRx -- the next slot opens when this busy time ends
		if attacks then
			Fight.attackSlot(player, s.busyEndRx)
		end
	end
	-- a burst still queued (never with the gap rule's numbers) lands its remaining beats first
	drain(player, rx, true)
	table.insert(s.bursts, {
		seq = h.seq,
		context = h.context,
		grade = grade,
		how = how,
		offMs = offMs,
		hussies = hussies,
		t0 = rx,
		nextBeat = 1,
		fightId = h.fightId,
		dead = false,
		-- M5-F-1: a tap never costs a heart with attacks on; the M3 one-huss heart only on the legacy path
		heartAfter = h.context == "fight" and grade == "one" and fight ~= nil and not attacks and Config.Fight.oneHussCostsHeart(fight.band),
		auto = isAuto,
		counter = counter,
	})
	local payload = {
		seq = h.seq,
		accepted = true,
		context = h.context,
		grade = grade,
		how = how,
		hussies = hussies,
		heldS = heldS,
		offMs = offMs,
		auto = if isAuto then true else nil,
		gains = gains,
		t0 = rx,
		busyUntil = s.busyEndAt,
		counter = if counter then true else nil,
	}
	Punch.stats.lastResult[player.UserId] = payload
	if player.Parent == Players then
		Net.get("Punch", "Result"):FireClient(player, payload)
	end
	showOthers(player, h.context, grade, hussies, rx, isAuto)
	drain(player, rx) -- beat 1 (BEAT[1] = 0) applies at once
end

local function onDown(player: Player, p: any, rx: number, at: number)
	local seq: number = p.seq
	local context: string = p.context
	local s = state(player)
	local why = stateWhy(player) or placeWhy(player, context)
	if not why and context == "fight" and Fight.timeUp(player, rx) then
		why = "over" -- M5-GD-11: no down is accepted after the fight clock's end
	end
	if not why and s.hold then
		why = "holding"
	end
	if not why and s.lastDownSeq and seq <= s.lastDownSeq then
		why = "seq"
	end
	local autoGrade: string? = nil
	if not why and p.auto == true then
		why = AutoPunch.refuse(player, context, rx)
		if why then
			AutoPunch.stats.refused[why] = (AutoPunch.stats.refused[why] or 0) + 1
		else
			autoGrade = AutoPunch.release(player)
		end
	end
	if why then
		return sendHold(player, seq, false, why)
	end
	local fight = Fight.get(player)
	local h: Hold = {
		seq = seq,
		context = context,
		fightId = if fight then fight.fightId else 0,
		auto = autoGrade,
		zone = Punch.zoneFor(player, if context == "fight" then fight else nil),
		speed = speedLevel(player),
		pressAt = rx,
		claimedPress = at,
		startRx = math.max(rx, s.busyEndRx),
		startAt = math.max(at, s.busyEndAt),
	}
	s.hold = h
	s.lastDownSeq = seq
	s.slotOpen = nil -- a held press is never a Miss
	Punch.stats.downs += 1
	if autoGrade then
		AutoPunch.noteDown(player, rx)
	end
	sendHold(player, seq, true, nil, h)
end

local function onUp(player: Player, p: any, rx: number, at: number)
	local s = states[player]
	local h = s and s.hold
	if not s or not h or p.seq ~= h.seq then
		Punch.stats.noHold += 1
		return
	end
	-- place and state again: off the pad, the fight gone (or another one), dead, carrying = cancelled
	if stateWhy(player) or placeWhy(player, h.context, if h.context == "fight" then h.fightId else nil) then
		s.hold = nil
		if h.context == "fight" then
			s.slotOpen = math.max(rx, s.busyEndRx)
		end
		return sendNoPunch(player, h, "cancelled")
	end
	if h.context == "fight" and Fight.timeUp(player, rx) then
		-- M5-GD-11: an up received after the clock's end is refused (the time loss follows on the next Heartbeat)
		s.hold = nil
		return sendNoPunch(player, h, "over")
	end
	local claimedH = at - h.startAt
	local receiptH = rx - h.startRx
	local hHeld = claimedH
	local mismatch = math.abs(claimedH - receiptH) > Config.Punch.HOLD_SLACK_S
	if mismatch then
		Punch.stats.holdMismatch += 1
		hHeld = receiptH
	end
	if hHeld < 0 then
		-- press and release both inside the busy time: nothing (button squish only)
		s.hold = nil
		if h.context == "fight" then
			s.slotOpen = s.busyEndRx
		end
		return sendNoPunch(player, h, "busy", hHeld)
	end
	local judged, how = Config.Punch.judge(hHeld, h.zone)
	local grade = judged
	local autoEarly = false
	if h.auto then
		if p.takeover == true and RANK[judged] > RANK[h.auto] then
			grade = judged -- a hand release never makes it worse (with Perfect Auto nothing is better)
		elseif receiptH < Config.Punch.minHold(h.auto, h.zone) - Config.Punch.HOLD_SLACK_S then
			-- M3-06 SF3: an auto grade needs its designed minimum hold on the SERVER's clock. A release sooner than that
			-- (a modified client sending the up straight after the down) is graded by the real elapsed time instead, so
			-- it can never beat the honest auto rate. The honest AutoHold releases at the centre, far inside this.
			grade, how = Config.Punch.judge(receiptH, h.zone)
			hHeld = receiptH
			autoEarly = true
			Punch.stats.autoEarly += 1
		else
			grade = h.auto
			how = if p.takeover == true then how else "zone"
		end
	end
	-- the gap rule (numbers 6.3), on receipt time
	if s.lastReleaseRx then
		local need = Config.Punch.RATE_TOLERANCE * (Config.Punch.busyAfter(s.lastGrade or "one", h.speed) + Config.Punch.minHold(grade, h.zone))
		if rx - s.lastReleaseRx < need then
			s.hold = nil
			if h.context == "fight" then
				s.slotOpen = math.max(rx, s.busyEndRx)
			end
			return sendNoPunch(player, h, "rate", hHeld)
		end
	end
	local hand = h.auto == nil or p.takeover == true
	land(player, s, h, rx, if mismatch or autoEarly then rx else at, grade, how, hHeld, hand, hand and judged == "three")
end

-- The Punch.Huss handler after Net's limiter (8 a second). Shape first; then the phase's rules; no yield anywhere.
local function handleHuss(player: Player, p: any)
	if not Net.isInt(p.seq, 0, 2 ^ 31) or (p.phase ~= "down" and p.phase ~= "up") or not Net.isNumber(p.at) then
		Punch.stats.dropped += 1
		return
	end
	if (p.auto ~= nil and typeof(p.auto) ~= "boolean") or (p.takeover ~= nil and typeof(p.takeover) ~= "boolean") then
		Punch.stats.dropped += 1
		return
	end
	if p.phase == "down" and not Net.isOneOf(p.context, Ids.CONTEXTS) then
		Punch.stats.dropped += 1
		return
	end
	if p.phase == "up" and p.context ~= nil and not Net.isOneOf(p.context, Ids.CONTEXTS) then
		Punch.stats.dropped += 1
		return
	end
	local rx = workspace:GetServerTimeNow()
	local at = claimed(p.at, rx)
	if p.phase == "down" then
		onDown(player, p, rx, at)
	else
		onUp(player, p, rx, at)
	end
end

-- Cancels the player's open hold with no punch (Result 'cancelled'). only = 'bag' | 'fight' cancels only that kind.
function Punch.cancel(player: Player, only: string?)
	local s = states[player]
	local h = s and s.hold
	if not s or not h or (only and h.context ~= only) then
		return
	end
	s.hold = nil
	sendNoPunch(player, h, "cancelled")
end

-- Heartbeat: due beats, the server's expiry of a forgotten hold, and the fight's stall rule.
local function tick(player: Player, s: State, now: number)
	if #s.bursts > 0 then
		drain(player, now)
	end
	-- M5-GD-11: the fight clock. Past endsAt nothing else of the fight runs here (no expiry lands, no slot, no strike); the loss
	-- 'time' waits only for a burst of this fight that was received before endsAt and is still landing (it may win).
	local fc = Fight.get(player)
	if fc then
		if (pingAt[player] or -math.huge) <= now - 1 then
			samplePing(player, now)
		end
		if fc.endsAt and now >= (fc.endsAt :: number) then
			local inFlight = false
			for _, b in ipairs(s.bursts) do
				if b.fightId == fc.fightId and not b.dead and b.nextBeat <= b.hussies then
					inFlight = true
				end
			end
			Fight.clockTick(player, now, inFlight)
			return
		end
	end
	local h = s.hold
	if h and now >= h.startRx + h.zone.barEnd + Config.Punch.OVERHOLD_SLACK_S then
		if stateWhy(player) or placeWhy(player, h.context, if h.context == "fight" then h.fightId else nil) then
			s.hold = nil
			sendNoPunch(player, h, "cancelled")
		else
			Punch.stats.expired += 1
			local heldS = now - h.startRx
			local grade = h.auto or "one" -- TEAM CALL M3-03-3: an auto hold's result is its auto grade, expiry too
			land(player, s, h, now, now, grade, "over", heldS, h.auto == nil, false, true)
		end
	end
	if s.slotOpen then
		local f = Fight.get(player)
		if not f then
			s.slotOpen = nil
		elseif not s.hold then
			local z = Punch.zoneFor(player, f)
			if f.attack then
				-- M5-F-1: a free slot with no press becomes an attack at once (never an unseen heart); an attack slot
				-- (one waiting) never stalls: its strike answers the idle player
				if not f.attack.cur and now >= s.slotOpen + z.barEnd + Config.Fight.STALL_SLACK_S then
					Punch.stats.stalls += 1
					s.slotOpen = nil
					Fight.stallAttack(player, now)
				end
			elseif now >= s.slotOpen + z.barEnd + Config.Fight.STALL_SLACK_S then
				-- legacy (HFB_FightAttack false): a Miss: one heart and the boss's attack, busy BURST_LEN, then the next slot
				Punch.stats.stalls += 1
				s.busyEndRx = math.max(s.busyEndRx, now + Config.Punch.BURST_LEN)
				s.busyEndAt = math.max(s.busyEndAt, now + Config.Punch.BURST_LEN)
				s.slotOpen = now + Config.Punch.BURST_LEN
				Fight.miss(player, "stall")
			end
		end
	end
	-- M5-F-1: the boss's strike at strikeAt + RESOLVE_S
	local fh = s.hold
	local outcome, atk = Fight.attackTick(player, now, if fh and fh.context == "fight" then math.min(fh.startAt, fh.startRx) else nil)
	if outcome == "hit" and atk then
		local K = Config.Fight.ATTACK
		if fh and fh.context == "fight" and s.hold == fh then
			s.hold = nil
			sendNoPunch(player, fh, "cancelled", nil, "hit")
		end
		s.busyEndRx = math.max(s.busyEndRx, now + K.HIT_BUSY_S)
		s.busyEndAt = math.max(s.busyEndAt, now + K.HIT_BUSY_S)
		Fight.strike(player, atk)
		if Fight.get(player) then
			s.slotOpen = s.busyEndRx -- the next slot (the first free one of the gap) opens when the hit busy ends
			Fight.attackSlot(player, s.busyEndRx)
		end
	elseif outcome == "dodged" and not s.hold then
		-- dodge mode, nothing held: the next slot (the first free one of the gap) opens now (no busy)
		s.slotOpen = math.max(now, s.busyEndRx)
		Fight.attackSlot(player, s.slotOpen :: number)
	end
end

function Punch.state(player: Player): State?
	return states[player]
end

-- Check seam (contract H): the Punch.Huss handler after Net's limiter (checks call it with forged downs and ups).
Punch.huss = handleHuss

-- RETIRING (M3-07 deletes): the M2 Punch.Report seam. The ring is gone; every report is ignored, counted, and answered
-- nowhere (lastResult says why, for the M2 checks M3-07 has not moved yet).
function Punch.report(player: Player, _p: any)
	Punch.stats.reportDropped += 1
	Punch.stats.lastResult[player.UserId] = { accepted = false, reason = "retired" }
end

function Punch.start()
	Net.onServerEvent("Punch", "Huss", handleHuss)
	-- the old client may still send Punch.Report until M3-04 lands: listened to (no queue warning) and ignored
	Net.onServerEvent("Punch", "Report", Punch.report)

	Fight.onStart(function(player, _f)
		local s = state(player)
		Punch.cancel(player, "bag")
		samplePing(player, workspace:GetServerTimeNow()) -- SF1: a sample before the first release
		s.slotOpen = workspace:GetServerTimeNow()
		Punch.sendSchedule(player)
		Fight.attackSlot(player, s.slotOpen :: number) -- M5-F-1: the first slot is always an attack (OPEN_LEAD_S)
	end)
	Fight.onEnd(function(player, _f, _state)
		local s = states[player]
		if s then
			Punch.cancel(player, "fight")
			s.slotOpen = nil
		end
		if player.Parent == Players then
			Punch.sendSchedule(player)
		end
	end)
	Bag.onEnter(Punch.sendSchedule)
	Session.onJoin(Punch.sendSchedule)
	Session.onChanged(function(player, key, v)
		if key == "speedLevel" or key == "rebirths" then
			Punch.sendSchedule(player)
		elseif key == "carry" and v ~= nil then
			Punch.cancel(player)
		end
	end)
	local function watchCharacter(player: Player)
		player.CharacterAdded:Connect(function(c)
			Punch.cancel(player)
			local hum = c:WaitForChild("Humanoid", 5) :: Humanoid?
			if hum then
				hum.Died:Connect(function()
					Punch.cancel(player)
				end)
			end
		end)
	end
	Players.PlayerAdded:Connect(watchCharacter)
	for _, pl in ipairs(Players:GetPlayers()) do
		watchCharacter(pl)
	end
	Players.PlayerRemoving:Connect(function(pl)
		states[pl] = nil
		pings[pl] = nil
		pingAt[pl] = nil
	end)

	RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		for player, s in pairs(states) do
			tick(player, s, now)
		end
	end)
end

return Punch
