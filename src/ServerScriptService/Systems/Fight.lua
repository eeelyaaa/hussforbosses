--!strict
-- Systems/Fight: boss fights (brief system 4; m1-contract.md sections C, D, E).
-- r and the band at start, boss health (10 x boss Power), 3 hearts, damage per beat (from Systems/Punch's beat
-- queue), win on the beat that empties the bar (B22), loss on the last heart (2 s knockdown, that pad closed to the
-- player for 5 s), Run, and the player held in place for the fight (B13, server half).
--
-- c2s: Fight.Start { padId }, Fight.Run {}. s2c: Fight.State, Fight.Beat, Fight.Heart, Fight.Attack (owner only),
-- Fight.Watch (nearby, M5-F-1: kinds windup / countered / attack, one per WATCH_GAP_S per boss).
-- M5-F-1 (P3, m5-design.md 1.2-1.8): the boss's attacks. This module owns the attack schedule and judges releases
-- against it; Systems/Punch owns holds, busy times and slots and calls the attack API below (section "attacks").
-- M5-GD-11 (W5-FIX-A, requirements/m5-fight-rules-2.md): every non-tutorial fight has a clock (Config.Fight.TIME, f.endsAt in
-- Fight.State); Punch's Heartbeat calls Fight.clockTick, and at endsAt the boss wins (loss, reason 'time'). SF1: attackRelease
-- judges on the receipt when the claimed lag passes Config.Fight.lagAllow(measured ping) (Punch passes it). The newcomer ramp
-- (the first three non-tutorial fights of an M5 profile) lengthens the wind-up by Config.Fight.ATTACK.NEWCOMER_EXTRA_S.
-- REL-FIGHT-1 (2026-11-30): every punch's damage x f.dmgMult = Config.Fight.overPowerMult(r) (1 at or above the boss's Power and
-- in the tutorial's fight; (1 / r) ^ 2.5 under it), so perfect timing alone cannot beat a boss far above the player's Power.
-- Other systems: Fight.onStart(fn(player, fight)), Fight.onEnd(fn(player, fight, state)) (M1-11's Carry
-- listens for state == "win" to put the boss on the player's head).
-- M7 CARRY_STACK (scripter E, W2; requirements/m7-carry-stack.md 2.2): Fight.Start while carrying is refused 'carrying' only when the
-- stack is at Carry.limit (1 with the flag off: the old refusal); the win goes on top of the stack (Carry's onEnd listener), a loss or a
-- run leaves it. Fight.isFrozen(player) tells Systems/Carry the fight holds the player still (speed and movement check are Fight's).
-- M7 (scripter A, W1; requirements/m7-contract.md sections 1 and 4; m7-spec 1.2-1.5; m7-numbers 1.1):
--   * Fight.decorate(fn(player, fight?, state, payload)): every listener runs (pcall, no yield expected) before EVERY Fight.State send
--     (started, refused, win, loss, run) and may add its M7 field to the payload (the giant's reveal, W2's offer and underdog).
--     fight is nil on a refusal. W2 registers here without editing this file.
--   * The giant ('z1_giant', kind 'giant', Systems/Giant): refused FIRST in the order tutorial, closed, wonThisHour (Giant.canFight;
--     a giant that is not up is 'closed'), then every usual refusal. Its Power is Giant.powerFor(player) = max(POWER_FLOOR, POWER_MULT x
--     the player's Power), read ONCE at start; the band is always Config.Giant.BAND ('hard') whatever the ratio; REL-FIGHT-1's damage cut
--     is read at the fixed ratio POWER_MULT (2 since M7R2-H), never the real one (m7-numbers 1.1). f.giant = true, f.giantHour = the Boss Hour the
--     fight started in: a win counts for that hour even after it closed (the Titan's rule). On a win Fight calls Giant.resolveWin (the
--     grant and the saved hour in ONE mutate) before the win's Fight.State, so its decorate adds `giant` to that same send. Nothing is
--     granted on a loss, a run, a leave or a timeout. With GIANT or BOSS_HOURS off a giant id is refused 'bad' (silent, nothing written).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Session = require(script.Parent.Parent.Data.Session)
local Zones = require(script.Parent.Zones)
local Bag = require(script.Parent.Bag)
local Funnel = require(script.Parent.Funnel)
local Boosts = require(script.Parent.Boosts) -- M3-FC-1: hearts (hearts track, pet_guard), damage (pet_brawler)
local Ids = require(Shared.Ids) -- M3-F1-1+F5-1 start entry: roamer ids
local TestHooks = require(Shared.TestHooks) -- M5-F-1: HFB_FightAttack, HFB_FightWindup (nil outside Studio)

export type FightT = {
	fightId: number,
	padId: string,
	creatureId: string,
	bossPower: number,
	playerPower: number,
	ratio: number,
	band: string,
	zoneMult: number, -- M3: the band's Config.Fight.ZONE_MULT, read at start (the release zone in this fight)
	goodMs: number, -- RETIRING (M3-07 deletes): the M2 ring windows, still sent in Fight.State for the old client
	perfectMs: number,
	health: number,
	maxHealth: number,
	hearts: number,
	startedAt: number,
	over: boolean,
	spot: Vector3?, -- where the server stood the player for the fight (M1-26b), sent in Fight.State started
	bossPos: Vector3?, -- where the boss stood (froze) for this fight (contract E), sent in Fight.State started
	attack: AttackState?, -- M5-F-1: nil = no attacks (HFB_FightAttack false: the M3/M4 rules)
	endsAt: number?, -- M5-GD-11: the fight clock's end (server time); nil = no clock (the tutorial fight)
	timeLimitS: number?, -- the limit it was started with (Config.Fight.TIME.LIMIT_S or HFB_FightTimeS)
	clockHint: boolean?, -- the profile's first clocked fight (the client's "Hurry!" line at WARN_S shows only then)
	newcomer: number?, -- the newcomer ramp's fight number (1..3) when its extra wind-up applies, else nil
	dmgMult: number, -- REL-FIGHT-1: Config.Fight.overPowerMult(ratio) at start (1 at or above the boss's Power, and in the tutorial's fight)
}

-- M5-F-1: one attack (Fight.Attack). Times on the server clock.
export type Attack = {
	seq: number,
	windupAt: number,
	strikeAt: number,
	state: string, -- 'windup' until it resolves: 'countered' | 'hit' | 'moved'
	pinned: boolean, -- moved MOVE_MAX times already: an early release no longer moves it
	watched: boolean, -- Fight.Watch 'windup' sent (at windupAt)
}
export type AttackState = {
	mode: string, -- Config.Fight.ATTACK.MODE at fight start
	windupS: number, -- the band's wind-up x the rebirth factor at fight start (Fight.State started)
	gap: number, -- GAP[band]
	seq: number,
	free: number, -- free slots left before the next attack slot (0 = the next slot is an attack)
	first: boolean, -- the fight's first slot not opened yet (OPEN_LEAD_S)
	moves: number, -- times the current attack moved
	cur: Attack?,
	lastClose: { startAt: number, tr: number }?, -- the last closed fight hold (dodge mode: holding at strikeAt?)
	watchAt: number,
}

local Fight = {}

local fights: { [Player]: FightT } = {}
local knockUntil: { [Player]: number } = {}
local frozen: { [Player]: { hum: Humanoid, walk: number, jumpPower: number, jumpHeight: number } } = {}
local nextId = 0

-- Largest ratio sent over the wire (a player with 0 Power against a boss: r is infinite, band impossible).
local RATIO_CAP = 1e6

local startFns: { (Player, FightT) -> () } = {}
local endFns: { (Player, FightT, string) -> () } = {}
-- M7: Fight.decorate listeners (see the header)
local decorateFns: { (Player, FightT?, string, any) -> () } = {}
function Fight.decorate(fn: (Player, FightT?, string, any) -> ())
	table.insert(decorateFns, fn)
end
local function decorate(player: Player, f: FightT?, state: string, payload: any): any
	for _, fn in ipairs(decorateFns) do
		local ok, err = pcall(fn, player, f, state, payload)
		if not ok then
			warn("[HFB] Fight.decorate listener error: " .. tostring(err))
		end
	end
	return payload
end

-- M7: Systems/Giant, required lazily (it requires this module). nil until it exists.
local giantMod: any = nil
local function Giant(): any?
	if giantMod == nil then
		local m = script.Parent:FindFirstChild("Giant")
		local ok, g = false, nil
		if m then
			ok, g = pcall(require, m :: any)
		end
		giantMod = if ok and type(g) == "table" then g else false
	end
	return if giantMod then giantMod else nil
end
-- The band row of an id (Config.Fight.BANDS), for the giant's fixed band.
local function bandById(id: string): any
	for _, b in ipairs(Config.Fight.BANDS) do
		if b.id == id then
			return b
		end
	end
	return nil
end
function Fight.onStart(fn: (Player, FightT) -> ())
	table.insert(startFns, fn)
end
function Fight.onEnd(fn: (Player, FightT, string) -> ())
	table.insert(endFns, fn)
end

-- Checks read these (module-level state, never the client's).
Fight.stats = {
	refused = {} :: { [string]: number },
	log = {} :: { any },
	-- M5-F-1: attacks by outcome (pinned = an early release on a pinned attack; future = a stamp in the window received
	-- before it opened; stall = attacks opened by a stall)
	attacks = { windup = 0, countered = 0, hit = 0, moved = 0, dodged = 0, pinned = 0, future = 0, stall = 0 },
	-- M5-GD-11 / SF1 (W5-FIX-A): fights ended by state ('win' | 'loss' | 'run') and 'time' (a loss on the clock); lagJudged = counters
	-- judged on the receipt because the claimed lag passed the measured allowance (rx - tr > allow)
	ended = { win = 0, loss = 0, run = 0, time = 0 } :: { [string]: number },
	lagJudged = 0,
	droppedAfterTime = 0, -- strikes and slots refused because the clock had run out
}
local function logEvent(e: any)
	table.insert(Fight.stats.log, e)
	if #Fight.stats.log > 300 then
		table.remove(Fight.stats.log, 1)
	end
end

function Fight.get(player: Player): FightT?
	local f = fights[player]
	return if f and not f.over then f else nil
end

function Fight.knockedDown(player: Player): boolean
	local t = knockUntil[player]
	return t ~= nil and workspace:GetServerTimeNow() < t
end

local function statePayload(f: FightT, state: string, reason: string?): any
	return {
		fightId = f.fightId,
		state = state,
		reason = reason,
		padId = f.padId,
		creatureId = f.creatureId,
		bossPower = f.bossPower,
		playerPower = f.playerPower,
		ratio = f.ratio,
		band = f.band,
		zoneMult = f.zoneMult,
		goodMs = f.goodMs, -- RETIRING (M3-07)
		perfectMs = f.perfectMs,
		health = f.health,
		maxHealth = f.maxHealth,
		hearts = f.hearts,
		spot = if state == "started" then f.spot else nil,
		bossPos = if state == "started" then f.bossPos else nil,
		-- M3 W3 integration (fix-up list): the roamer id (also in padId for the M2 readers) and its variant ('titan')
		roamerId = (f :: any).roamerId,
		variant = (f :: any).variant,
		-- M5-F-1 (contract section 1): started carries the attack mode and this fight's wind-up (nil = no attacks)
		attackMode = if state == "started" and f.attack then f.attack.mode else nil,
		windupS = if state == "started" and f.attack then f.attack.windupS else nil,
		-- M5-GD-11 (W5-FIX-A): the fight clock, on every state of a fight (nil = no clock: the tutorial fight).
		-- endsAt = server time (GetServerTimeNow) the boss wins at; timeLimitS = the limit; timeLeft = seconds left when sent;
		-- clockHint (started only) = the profile's first clocked fight. A time loss is state 'loss', reason 'time'.
		endsAt = f.endsAt,
		timeLimitS = f.timeLimitS,
		timeLeft = if f.endsAt then math.max(0, (f.endsAt :: number) - workspace:GetServerTimeNow()) else nil,
		clockHint = if state == "started" and f.clockHint then true else nil,
		newcomer = if state == "started" then f.newcomer else nil,
	}
end

-- r = boss Power / player Power and its band (Config.Fight.band).
function Fight.rate(bossPower: number, playerPower: number): (number, any)
	local ratio = if playerPower > 0 then bossPower / playerPower else math.huge
	return math.min(ratio, RATIO_CAP), Config.Fight.band(ratio)
end

local function freeze(player: Player)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not hum or frozen[player] then
		return
	end
	frozen[player] = { hum = hum, walk = hum.WalkSpeed, jumpPower = hum.JumpPower, jumpHeight = hum.JumpHeight }
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
end

-- M7 CARRY_STACK (scripter E, W2): is the player held still by a fight right now (the fight, or a loss's knockdown before the unfreeze)?
-- Systems/Carry leaves the walk speed and the movement check alone while this is true (a carrier may fight under the stack limit).
function Fight.isFrozen(player: Player): boolean
	return frozen[player] ~= nil
end

local function unfreeze(player: Player)
	local f = frozen[player]
	frozen[player] = nil
	if f and f.hum.Parent then
		f.hum.WalkSpeed = f.walk
		f.hum.JumpPower = f.jumpPower
		f.hum.JumpHeight = f.jumpHeight
	end
end

local function refuse(player: Player, padId: string, reason: string)
	Fight.stats.refused[reason] = (Fight.stats.refused[reason] or 0) + 1
	local pad = Zones.pad(padId)
	local p = Session.get(player)
	local playerPower = if p then p.power else 0
	local bossPower = if pad then pad.power else 0
	local ratio, band = Fight.rate(bossPower, playerPower)
	-- M7: the giant's refusal shows the player's own scaled Power and the fixed band (the ring word was removed in M7R2-B)
	local _, rkind = Ids.parseRoamer(padId)
	local G = if rkind == "giant" then Giant() else nil
	if G then
		bossPower = G.powerFor(player)
		ratio = Fight.rate(bossPower, playerPower)
		band = bandById(Config.Giant.BAND) or band
	end
	Net.get("Fight", "State"):FireClient(player, decorate(player, nil, "refused", {
		fightId = 0,
		state = "refused",
		reason = reason,
		padId = padId,
		creatureId = if pad then pad.creatureId elseif G then Config.Giant.CREATURE else "",
		bossPower = bossPower,
		playerPower = playerPower,
		ratio = ratio,
		band = band.id,
		zoneMult = Config.Fight.ZONE_MULT[band.id],
		goodMs = band.goodMs, -- RETIRING (M3-07)
		perfectMs = band.perfectMs,
		health = 0,
		maxHealth = 0,
		hearts = 0,
	}))
end

-- M3 W3 integration (fix-up list, the roam server's flag): where a lost fight knocks the player to. Out along the line
-- from the boss through the player to the boss's fight range + RING_SLACK + 2, at the player's own height (never up),
-- stopped short of any wall a ray finds (Config.Fight.SPOT.AVATAR_RADIUS of air), and pulled back toward the player
-- until it lies inside the zone's room (the roam area grown by SHOULDER - AVATAR_RADIUS, outside every keep-out): the
-- invisible blockers (HFB_Blocker) have CanQuery off, so the room is what keeps the knock inside the walls. nil = stay.
function Fight.knockSpot(player: Player, id: string, pad: any, rootPos: Vector3): Vector3?
	local S = Config.Fight.SPOT
	local RoamSys = require(script.Parent.Roam) :: any -- (Roam is required further down this file)
	local centre = Vector3.new(pad.ring.Position.X, rootPos.Y, pad.ring.Position.Z)
	local d = rootPos - centre
	local dir = Vector3.new(d.X, 0, d.Z)
	dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
	local want = centre + dir * (pad.radius + Config.Fight.RING_SLACK + 2)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = {}
	if player.Character then
		table.insert(exclude, player.Character)
	end
	for _, tag in ipairs({ "HFB_Boss", Config.Zones.ROAM_AREA_TAG, Config.Zones.ROAM_BLOCK_TAG }) do
		for _, b in ipairs(CollectionService:GetTagged(tag)) do
			table.insert(exclude, b)
		end
	end
	params.FilterDescendantsInstances = exclude
	local move = want - rootPos
	if move.Magnitude < 1e-3 then
		return nil
	end
	local unit = move.Unit
	local len = move.Magnitude
	local hit = workspace:Raycast(rootPos, unit * (len + S.AVATAR_RADIUS), params)
	if hit then
		len = math.max(0, hit.Distance - S.AVATAR_RADIUS)
	end
	local info = Ids.parseRoamer(id) and RoamSys.get(id)
	if info then
		local RoamMath = require(ReplicatedStorage.Shared.Roam) :: any
		local rect, blocks = RoamSys.rect(info.zone), RoamSys.blocks(info.zone)
		local grow = Config.Zones.REGION.SHOULDER - S.AVATAR_RADIUS
		while len > 0.25 and not (RoamMath.inRect(rect, rootPos + unit * len, grow) and not RoamMath.pointBlocked(blocks, rootPos + unit * len)) do
			len -= 0.5
		end
	end
	if len <= 0.25 then
		return nil
	end
	return rootPos + unit * len
end

local function finish(player: Player, f: FightT, state: string, reason: string?)
	if f.over then
		return
	end
	f.over = true
	if fights[player] == f then
		fights[player] = nil
	end
	;(f :: any).endReason = reason -- W5-FIX-A: onEnd listeners (Analytics' FightEnd) read 'time' here
	local E = Fight.stats.ended
	E[state] = (E[state] or 0) + 1
	if reason == "time" then
		E.time += 1
	end
	logEvent({ kind = state, reason = reason, fightId = f.fightId, health = f.health, hearts = f.hearts, at = workspace:GetServerTimeNow() })
	-- M7: a giant win is granted and saved (one mutate) before its Fight.State, so the reveal rides this same send
	if state == "win" and (f :: any).giant then
		local G = Giant()
		if G then
			local ok, err = pcall(G.resolveWin, player, f)
			if not ok then
				warn("[HFB] Fight: Giant.resolveWin failed, nothing granted: " .. tostring(err))
			end
		end
	end
	if player.Parent == Players then
		Net.get("Fight", "State"):FireClient(player, decorate(player, f, state, statePayload(f, state, reason)))
	end
	if state == "win" then
		unfreeze(player)
		-- M7: a giant win whose grant did not go through (a failed write) does not mark the giant beaten: the hour is not used and
		-- the player may fight it again (the saved events.giant.window refuses a second win, 'wonThisHour')
		if not ((f :: any).giant and (f :: any).giantReveal == nil) then
			Zones.markBeaten(player, f.padId)
		end
		Funnel.mark(player, "FirstBossBeaten")
	elseif state == "loss" and (reason == "died" or reason == "left") then
		unfreeze(player)
		Zones.closeFor(player, f.padId, Config.Fight.PAD_COOLDOWN_S)
	elseif state == "loss" then
		-- Knocked back out of the ring and down for KNOCKDOWN_S; that pad closed to the player for PAD_COOLDOWN_S.
		knockUntil[player] = workspace:GetServerTimeNow() + Config.Fight.KNOCKDOWN_S
		Zones.closeFor(player, f.padId, Config.Fight.PAD_COOLDOWN_S)
		local pad = Zones.pad(f.padId)
		local r = Bag.root(player)
		if pad and r then
			local out = Fight.knockSpot(player, f.padId, pad, r.Position)
			local c = player.Character :: Model
			if out then
				c:PivotTo(CFrame.lookAt(out, Vector3.new(pad.ring.Position.X, out.Y, pad.ring.Position.Z)))
			end
		end
		task.delay(Config.Fight.KNOCKDOWN_S, function()
			if not fights[player] then
				unfreeze(player)
			end
		end)
	else
		-- run (and a death or leave): no knockdown; the pad cooldown of a loss applies (TEAM CALL M1-06d).
		unfreeze(player)
		if state == "run" then
			Zones.closeFor(player, f.padId, Config.Fight.PAD_COOLDOWN_S)
		end
	end
	for _, fn in ipairs(endFns) do
		task.spawn(fn, player, f, state)
	end
end
Fight.finish = finish

-- One huss of a release at its beat (called by Systems/Punch's beat queue; M3-03, m3-contract.md E): grade is the
-- release grade 'one'|'two'|'three', n = 1..hussies; damage = Power at fight start x HUSS_VALUE[grade] x (BIG_MULT on
-- beat 3). Fight.Beat.size = the grade. Returns (contact, won). B22: health is checked first; the beat that empties
-- the bar wins and the caller stops the burst.
-- M5-F-1: counter = the release countered the boss's wind-up: damage x Config.Fight.ATTACK.COUNTER_MULT (and x the
-- brawler pet's 1.5 through Boosts 'damage', which multiplies); Fight.Beat.counter = true on each of its beats.
-- M5 G3 (M5-G3-b): Systems/Tutorial.fightFloor, required lazily (Tutorial requires this module)
local floorMod: any = nil
local function tutorialFloor(player: Player): number?
	if floorMod == nil then
		local ok, m = pcall(require, script.Parent:FindFirstChild("Tutorial") :: any)
		floorMod = if ok and type(m) == "table" then m else false
	end
	if not floorMod or type(floorMod.fightFloor) ~= "function" then
		return nil
	end
	local ok, v = pcall(floorMod.fightFloor, player)
	if ok and typeof(v) == "number" and v > 0 and v < 1 then
		return v
	end
	return nil
end

function Fight.applyBeat(player: Player, fightId: number, burstSeq: number, grade: string, n: number, counter: boolean?): (boolean, boolean)
	local f = fights[player]
	if not f or f.over or f.fightId ~= fightId or f.health <= 0 then
		return false, false
	end
	local gv = Config.Punch.HUSS_VALUE[grade] or 0
	local cm = if counter then Config.Fight.ATTACK.COUNTER_MULT else 1
	local damage = f.playerPower * gv * (if n == 3 then Config.Punch.BIG_MULT else 1) * Boosts.get(player, "damage") * cm * (f.dmgMult or 1) -- REL-FIGHT-1
	-- M5 G3 (TEAM CALL M5-G3-b): the tutorial's first fight cannot be won before one counter (Tutorial.fightFloor)
	if not counter and (((f :: any).counters or 0) == 0) then
		local floor = tutorialFloor(player)
		if floor then
			local keep = (f :: any).maxHealth * floor
			if f.health - damage < keep then
				damage = math.max(0, f.health - keep)
			end
		end
	end
	f.health = math.max(0, f.health - damage)
	local won = f.health <= 0
	logEvent({ kind = "beat", fightId = f.fightId, burstSeq = burstSeq, n = n, damage = damage, health = f.health, won = won, counter = counter == true, at = workspace:GetServerTimeNow() })
	Net.get("Fight", "Beat"):FireClient(player, {
		fightId = f.fightId,
		burstSeq = burstSeq,
		n = n,
		size = grade,
		big = n == 3,
		damage = damage,
		health = f.health,
		won = won,
		counter = if counter then true else nil,
	})
	if won then
		finish(player, f, "win")
	end
	return true, won
end

-- A heart lost in the fight (Ids.HEART_WHY). M5-F-1: 'hit' = the boss's strike landed (the only heart with attacks
-- on). The M3 whys 'stall' (a slot with no press) and 'one' (a one-huss release from ONE_HUSS_HEART_FROM up) happen
-- only on the legacy path (HFB_FightAttack false). One heart; the last heart is the loss.
function Fight.miss(player: Player, why: string)
	local f = fights[player]
	if not f or f.over then
		return
	end
	f.hearts = math.max(0, f.hearts - 1)
	local last = f.hearts == 0
	logEvent({ kind = "heart", why = why, fightId = f.fightId, hearts = f.hearts, at = workspace:GetServerTimeNow() })
	Net.get("Fight", "Heart"):FireClient(player, { fightId = f.fightId, hearts = f.hearts, last = last, why = why })
	if last then
		finish(player, f, "loss")
	end
end

-- ================================================================ M5-F-1: attacks (P3; m5-design.md 1.2 to 1.8)
-- The schedule is the server's: a fight is slots (Systems/Punch opens one at fight start, at each busy end after a
-- landed fight release, and after a strike's busy). The FIRST slot is always an attack; after each attack come
-- GAP[band] free slots, then the next attack. An attack slot: wind-up at slot open + LEAD_S (first slot OPEN_LEAD_S),
-- strike WINDUP_S[band] x the rebirth factor later (HFB_FightWindup, then Tutorial.windupOverride, override it).
-- Fight.Attack 'windup' is sent when the slot is scheduled, at least LEAD_S before windupAt.
-- Judging a landed release (Fight.attackRelease, from Punch.land), on tr = the release time Punch judged the hold with
-- (the claimed stamp while it is within HOLD_SLACK_S of the receipt hold, else the receipt time: the M3 trust rule):
--   counter   tr in [windupAt - EARLY_GRACE_S, strikeAt + LATE_GRACE_S], the up RECEIVED in [windupAt - EARLY_GRACE_S,
--             strikeAt + RESOLVE_S]: damage x COUNTER_MULT, 'countered', then GAP free slots.
--   moved     tr before windupAt - EARLY_GRACE_S: a normal release; the attack moves to the next slot (a new seq), at
--             most MOVE_MAX times, then it is pinned and stays.
--   neither   (late, or an expiry, which is never the player letting go): the attack stands.
-- Resolution (Fight.attackTick, from Punch's Heartbeat) at strikeAt + RESOLVE_S: no counter = 'hit' (Punch cancels an
-- open fight hold, why 'hit', busy HIT_BUSY_S, then calls Fight.strike: one heart, why 'hit'; the next slot is the
-- first free one). Dodge mode (MODE 'dodge', D 1.8): no release judging; at the resolve the player was holding at
-- strikeAt (a hold that started by strikeAt and was open past strikeAt + LATE_GRACE_S) = hit, else dodged (sent as
-- 'countered' with mode 'dodge', no damage bonus).
-- A stall (Punch: a free slot with no press by slot open + barEnd + STALL_SLACK_S) becomes an attack at once
-- (Fight.stallAttack: wind-up at now + STALL_LEAD_S). Taps never cost a heart; only strikes do.

local tutorialMod: any = nil
local function loadTutorial(): any
	if tutorialMod == nil then
		-- lazy: Systems/Tutorial (T-1) requires this module
		local ok, m = pcall(require, script.Parent:FindFirstChild("Tutorial") :: any)
		tutorialMod = if ok and type(m) == "table" then m else false
	end
	return tutorialMod
end

-- M5-GD-11: true while the tutorial's fight steps run (Tutorial.fightClockOff): no clock, no newcomer ramp, not counted.
local function tutorialFight(player: Player): boolean
	local m = loadTutorial()
	if not m or type(m.fightClockOff) ~= "function" then
		return false
	end
	local ok, v = pcall(m.fightClockOff, player)
	return ok and v == true
end

local function tutorialWindup(player: Player): number?
	loadTutorial()
	if not tutorialMod or type(tutorialMod.windupOverride) ~= "function" then
		return nil
	end
	local ok, v = pcall(tutorialMod.windupOverride, player)
	if ok and typeof(v) == "number" and v == v and v > 0 and v < math.huge then
		return v
	end
	return nil
end

-- The wind-up of the attack being scheduled now (hook, tutorial, else the fight's).
local function windupFor(player: Player, A: AttackState): number
	local K = Config.Fight.ATTACK
	local hw = TestHooks.get("FightWindup")
	if typeof(hw) == "number" and hw == hw then
		return math.clamp(hw, K.HOOK_WINDUP_MIN_S, K.HOOK_WINDUP_MAX_S)
	end
	return tutorialWindup(player) or A.windupS
end

-- ---------------------------------------------------------------- the newcomer ramp (orchestrator TEAM CALL, W5 list (2))
-- A profile's first #NEWCOMER_EXTRA_S non-tutorial fights add NEWCOMER_EXTRA_S[n] to the band's wind-up. Counted at the fight
-- start in the saved flags NewcomerFight1..N (flags: an existing saved key of `name = true`, so no schema change), only for a
-- profile enrolled in the M5 onboarding (Funnel.enrolled: a save from before M5 has fought before and never gets it).
-- HFB_NewcomerFights (Studio, 0..N) replaces the saved count and writes nothing.
local NEWCOMER_FLAG = "NewcomerFight"
local function newcomerFight(player: Player): number?
	local list = Config.Fight.ATTACK.NEWCOMER_EXTRA_S
	local N = #list
	local hook = TestHooks.get("NewcomerFights")
	if typeof(hook) == "number" and hook == hook then
		local done = math.clamp(math.floor(hook), 0, N)
		return if done < N then done + 1 else nil
	end
	local p = Session.get(player)
	if not p or type(p.flags) ~= "table" or not Funnel.enrolled(player) then
		return nil
	end
	local done = 0
	for i = 1, N do
		if p.flags[NEWCOMER_FLAG .. i] == true then
			done = i
		end
	end
	if done >= N then
		return nil
	end
	local n = done + 1
	Session.mutate(player, function(q: any)
		q.flags[NEWCOMER_FLAG .. n] = true
	end)
	return n
end

-- M5-GD-11: the profile's first clocked fight (the client's "Hurry!" line); saved flag FightClockSeen.
local function firstClock(player: Player): boolean
	local p = Session.get(player)
	if not p or type(p.flags) ~= "table" or p.flags.FightClockSeen == true then
		return false
	end
	Session.mutate(player, function(q: any)
		q.flags.FightClockSeen = true
	end)
	return true
end

-- The clock limit for a fight starting now (HFB_FightTimeS, else Config.Fight.TIME.LIMIT_S).
function Fight.timeLimit(): number
	local T = Config.Fight.TIME
	local h = TestHooks.get("FightTimeS")
	if typeof(h) == "number" and h == h then
		return math.clamp(h, T.HOOK_MIN_S, T.HOOK_MAX_S)
	end
	return T.LIMIT_S
end

-- The attack state for a fight starting now, or nil when attacks are off (HFB_FightAttack false, Studio only).
-- extra = the newcomer ramp's seconds on top of the band's wind-up (0 = none).
local function newAttackState(player: Player, band: string, extra: number?): AttackState?
	if TestHooks.get("FightAttack") == false then
		return nil
	end
	local K = Config.Fight.ATTACK
	local p = Session.get(player)
	local rebirths = if p and typeof(p.rebirths) == "number" then p.rebirths else 0
	return {
		mode = if K.MODE == "dodge" then "dodge" else "counter",
		windupS = Config.Fight.windupS(band, rebirths) + (extra or 0),
		gap = K.GAP[band] or 1,
		seq = 0,
		free = 0,
		first = true,
		moves = 0,
		cur = nil,
		lastClose = nil,
		watchAt = -math.huge,
	}
end

local function sendAttack(player: Player, f: FightT, a: Attack)
	local A = f.attack :: AttackState
	logEvent({ kind = "attack", state = a.state, fightId = f.fightId, seq = a.seq, windupAt = a.windupAt, strikeAt = a.strikeAt, at = workspace:GetServerTimeNow() })
	if player.Parent == Players then
		Net.get("Fight", "Attack"):FireClient(player, {
			fightId = f.fightId,
			seq = a.seq,
			state = a.state,
			windupAt = a.windupAt,
			strikeAt = a.strikeAt,
			mode = A.mode,
		})
	end
end

-- Fight.Watch to the players near the boss (not the fighter): at most one per WATCH_GAP_S per fight's boss.
local function watch(player: Player, f: FightT, kind: string)
	local A = f.attack
	local at = f.bossPos
	if not A or not at then
		return
	end
	local t = workspace:GetServerTimeNow()
	if t - A.watchAt < Config.Fight.ATTACK.WATCH_GAP_S then
		return
	end
	A.watchAt = t
	Net.fireNear("Fight", "Watch", at :: Vector3, Config.Fight.ATTACK.WATCH_STUDS, player, {
		padId = f.padId,
		userId = player.UserId,
		kind = kind,
	})
end

local function schedule(player: Player, f: FightT, windupAt: number)
	local A = f.attack :: AttackState
	A.seq += 1
	local a: Attack = {
		seq = A.seq,
		windupAt = windupAt,
		strikeAt = windupAt + windupFor(player, A),
		state = "windup",
		pinned = A.moves >= Config.Fight.ATTACK.MOVE_MAX,
		watched = false,
	}
	A.cur = a
	Fight.stats.attacks.windup += 1
	sendAttack(player, f, a)
end

-- True when this player's running fight has attacks.
function Fight.attackOn(player: Player): boolean
	local f = Fight.get(player)
	return f ~= nil and f.attack ~= nil
end

-- The attack waiting to resolve (state 'windup'), or nil.
function Fight.attackCurrent(player: Player): Attack?
	local f = Fight.get(player)
	return if f and f.attack then f.attack.cur else nil
end

-- Punch: a slot opens at openAt (server time; may be in the future, at a busy end). Returns true when it is an attack
-- slot (scheduled now). Nothing while an attack is waiting (a pinned one stays), and nothing with attacks off.
function Fight.attackSlot(player: Player, openAt: number): boolean
	local f = Fight.get(player)
	local A = f and f.attack
	if not f or not A or A.cur then
		return false
	end
	if f.endsAt and openAt >= (f.endsAt :: number) then
		Fight.stats.droppedAfterTime += 1 -- M5-GD-11: no slot opens after the clock's end
		return false
	end
	if A.free > 0 then
		A.free -= 1
		return false
	end
	local K = Config.Fight.ATTACK
	local lead = if A.first then K.OPEN_LEAD_S else K.LEAD_S
	A.first = false
	schedule(player, f, openAt + lead)
	return true
end

-- Punch: a free slot stalled at `now` (no press by slot open + barEnd + STALL_SLACK_S): an attack at once.
function Fight.stallAttack(player: Player, now: number): boolean
	local f = Fight.get(player)
	local A = f and f.attack
	if not f or not A or A.cur then
		return false
	end
	if f.endsAt and now >= (f.endsAt :: number) then
		Fight.stats.droppedAfterTime += 1
		return false
	end
	A.free = 0
	A.first = false
	Fight.stats.attacks.stall += 1
	schedule(player, f, now + Config.Fight.ATTACK.STALL_LEAD_S)
	return true
end

-- Punch.land: a fight hold closed with a punch. tr = the judged release time (see above), rx = the up's receipt,
-- startAt / startRx = the hold's start on each clock, expiry = the server ended it (never a counter, never a move).
-- Returns true when this release counters the current attack (its damage x COUNTER_MULT).
-- allow (SF1, M5-GD-11): the claimed lag the server believes, Config.Fight.lagAllow(measured ping); when rx - tr is more than
-- that, the counter is judged on rx (the receipt), so a steady forged lag cannot pull a late release into the window. nil = the
-- floor (FLOOR_S), the strictest honest value.
function Fight.attackRelease(player: Player, tr: number, rx: number, startAt: number, startRx: number, expiry: boolean, allow: number?): boolean
	local f = Fight.get(player)
	local A = f and f.attack
	if not f or not A then
		return false
	end
	local lim = if typeof(allow) == "number" and allow == allow then allow else Config.Fight.lagAllow(0)
	if not expiry and rx - tr > lim then
		Fight.stats.lagJudged += 1
		tr = rx
	end
	A.lastClose = { startAt = math.min(startAt, startRx), tr = if expiry then rx else tr } -- an expiry was held until rx
	local a = A.cur
	if not a or a.state ~= "windup" or expiry or A.mode ~= "counter" then
		return false
	end
	local K = Config.Fight.ATTACK
	local open = a.windupAt - K.EARLY_GRACE_S
	if tr < open then
		if a.pinned then
			Fight.stats.attacks.pinned += 1
			return false
		end
		a.state = "moved"
		A.cur = nil
		A.moves += 1
		A.free = 0 -- the next slot is the attack's
		Fight.stats.attacks.moved += 1
		sendAttack(player, f, a)
		return false
	end
	if tr > a.strikeAt + K.LATE_GRACE_S or rx > a.strikeAt + K.RESOLVE_S then
		return false -- late: the strike lands at the resolve
	end
	if rx < open then
		-- a stamp later than its own arrival by more than the grace (only a forged clock does that): no counter
		Fight.stats.attacks.future += 1
		return false
	end
	a.state = "countered"
	A.cur = nil
	A.moves = 0
	A.free = A.gap
	;(f :: any).counters = ((f :: any).counters or 0) + 1 -- AN-1: FightEnd's counterRate (Systems/Analytics)
	Fight.stats.attacks.countered += 1
	sendAttack(player, f, a)
	watch(player, f, "countered")
	return true
end

-- Punch's Heartbeat. holdStart = the open fight hold's start (min of its claimed and receipt starts), nil if none.
-- Sends the watchers' 'windup' at windupAt; at strikeAt + RESOLVE_S returns ('hit', attack) or ('dodged', attack).
-- A 'hit' is not applied here: Punch cancels the hold first, then calls Fight.strike.
function Fight.attackTick(player: Player, now: number, holdStart: number?): (string?, Attack?)
	local f = Fight.get(player)
	local A = f and f.attack
	local a = A and A.cur
	if not f or not A or not a then
		return nil, nil
	end
	if not a.watched and now >= a.windupAt then
		a.watched = true
		watch(player, f, "windup")
	end
	local K = Config.Fight.ATTACK
	if a.state ~= "windup" or now < a.strikeAt + K.RESOLVE_S then
		return nil, nil
	end
	if f.endsAt and now >= (f.endsAt :: number) then
		-- M5-GD-11: a strike resolving after the clock's end is dropped (the time loss comes first): no heart
		Fight.stats.droppedAfterTime += 1
		return nil, nil
	end
	A.cur = nil
	A.moves = 0
	A.free = A.gap
	if A.mode == "dodge" then
		local lc = A.lastClose
		local holding = (holdStart ~= nil and holdStart <= a.strikeAt)
			or (lc ~= nil and lc.startAt <= a.strikeAt and lc.tr > a.strikeAt + K.LATE_GRACE_S)
		if not holding then
			a.state = "countered" -- mode 'dodge': dodged
			Fight.stats.attacks.dodged += 1
			sendAttack(player, f, a)
			watch(player, f, "countered")
			return "dodged", a
		end
	end
	a.state = "hit"
	return "hit", a
end

-- Punch, after cancelling the hold: the strike lands (Fight.Attack 'hit', the watchers' 'attack', one heart 'hit').
function Fight.strike(player: Player, a: Attack)
	local f = Fight.get(player)
	if not f or not f.attack then
		return
	end
	Fight.stats.attacks.hit += 1
	sendAttack(player, f, a)
	watch(player, f, "attack")
	Fight.miss(player, "hit")
end
-- ================================================================ M5-GD-11: the fight clock (requirements/m5-fight-rules-2.md)
-- True when the player's running fight is past its clock (a down or up received now is refused 'over' by Punch).
function Fight.timeUp(player: Player, now: number): boolean
	local f = Fight.get(player)
	return f ~= nil and f.endsAt ~= nil and now >= (f.endsAt :: number)
end

-- Punch's Heartbeat: at now >= endsAt with no burst of this fight still landing (inFlight), the boss wins: loss 'time'.
-- A burst received before endsAt plays out first (at most a burst's length, 0.61 s) and may still win. Returns true when it ended.
function Fight.clockTick(player: Player, now: number, inFlight: boolean?): boolean
	local f = Fight.get(player)
	if not f or not f.endsAt or now < (f.endsAt :: number) or inFlight then
		return false
	end
	finish(player, f, "loss", "time")
	return true
end
-- ================================================================ end of attacks

-- Fight.Start's checks, in order; returns nil when the fight may start, else the refusal reason.
-- Reasons (TEAM CALL M1-06c): bad, pad, dead, running, knocked, carrying, closed, ring; REL-BOSS-1: taken.
function Fight.canStart(player: Player, padId: any): string?
	if not Net.isShortString(padId, 40) then
		return "bad"
	end
	if Ids.parseRoamer(padId) then
		return Fight.canStartRoamer(player, padId)
	end
	-- M3 W3 integration: the pads are retired (Systems/Zones); a pad id is no boss any more
	return "pad"
end

local function flatUnit(v: Vector3): Vector3?
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.01 then f.Unit else nil
end

-- The root's height above the floor for this rig (R15: HipHeight + half the root; R6: legs of 2).
local function rootHeightOf(hum: Humanoid, root: BasePart): number
	if hum.RigType == Enum.HumanoidRigType.R15 then
		return hum.HipHeight + root.Size.Y / 2
	end
	return root.Size.Y / 2 + 2
end

-- ================================================================ M3-F1-1+F5-1: the start entry on a ROAMING boss
-- (F5, D 2.4; contract section 1 Fight.Start; Systems/Roam). Owned by M3-F1-1+F5-1 down to Fight.begin's end; the rest
-- of this file is not. A roamer id ('z1_anchor', 'z3_roam2', 'z4_titan') takes this path; a pad id the M2 path below
-- (RETIRING with the pads).
-- Order (contract, with M1's dead/knocked kept in place): roamerId parses and is live -> 'bad'; no root/profile ->
-- 'dead'; carrying (on the head; a dropped boss does not count, REL-CARRY-1) -> 'carrying'; a fight running -> 'running'; knocked down -> 'knocked'; beaten by this player (the
-- anchor for ROAM.ANCHOR_BACK_S, a roll once) -> 'beaten'; the root's flat distance to the roamer's SERVER position at
-- receipt (nearest over the last ROAM.LAG_S) > ground half-extent + FIGHT_RANGE_PAD + SLACK, or more than 10 studs
-- above or below it -> 'ring'; the player's own loss/run cooldown on that roamer (Zones.isOpen) -> 'closed'.
-- Spam: Net's rate limit (Config.Punch.RATE "Fight.Start") drops extra sends before this runs.
local Roam = require(script.Parent.Roam)

-- M7 CARRY_STACK: the stack limit from Systems/Carry (required lazily: Carry requires this module). 1 if Carry is not there.
local carryMod: any = nil
local function carryLimit(player: Player): number
	if carryMod == nil then
		local m = script.Parent:FindFirstChild("Carry")
		local ok, mod = pcall(function()
			return m and require(m) :: any
		end)
		carryMod = if ok and type(mod) == "table" then mod else false
	end
	if carryMod and type(carryMod.limit) == "function" then
		local ok, n = pcall(carryMod.limit, player)
		if ok and typeof(n) == "number" then
			return n
		end
	end
	return 1
end

function Fight.canStartRoamer(player: Player, id: string): string?
	-- M7: the giant's own refusals come first, in the spec's order (tutorial, closed, wonThisHour); off flags = 'bad' (silent)
	local _, rkind = Ids.parseRoamer(id)
	if rkind == "giant" then
		local G = Giant()
		if not G or not G.enabled() then
			return "bad"
		end
		local why = G.canFight(player)
		if why then
			return why
		end
	end
	local info = Roam.get(id)
	if not info then
		return if rkind == "giant" then "closed" else "bad"
	end
	local r = Bag.root(player)
	local p = Session.get(player)
	if not r or not p then
		return "dead"
	end
	-- REL-CARRY-1: only a boss ON THE HEAD blocks a fight. A dropped one (p.carry.state "dropped") used to refuse here for the
	-- whole grab window while the client showed FIGHT; now the start goes ahead and Systems/Carry clears the drop (Fight.onStart).
	-- M7 CARRY_STACK (scripter E, W2; requirements/m7-carry-stack.md 2.2): a carrier may start a fight while the stack holds fewer
	-- than Carry.limit (1 with the flag off, so off = exactly the old refusal); the win goes on top (Carry's onEnd listener). At the
	-- limit: 'carrying' as before. The count is the server's own (the session's runtime carry), never a client value.
	if p.carry ~= nil and p.carry.state ~= "dropped" then
		local count = if typeof(p.carry.count) == "number" then p.carry.count else 1
		if count >= carryLimit(player) then
			return "carrying"
		end
	end
	if fights[player] then
		return "running"
	end
	if Fight.knockedDown(player) then
		return "knocked"
	end
	if Roam.isBeaten(player, id) then
		return "beaten"
	end
	local t = Zones.now()
	if info.kind == "titan" and info.endsAt and t >= info.endsAt then
		return "closed" -- M4-F10-1: a Titan past its 5 minutes (still held by a running fight) takes no new fights
	end
	-- REL-BOSS-1 (the manager, 2026-12-01: "when one player is fighting a boss, another player in server should NOT be able to
	-- fight that same boss"): another player's fight holds it, or another player captured it -> 'taken'
	if Roam.isTaken(player, id) then
		return "taken"
	end
	local ok = Roam.inRange(id, r.Position, t)
	local at = Roam.positionAt(id, t) :: Vector3
	if not ok or math.abs(r.Position.Y - at.Y) > 10 then
		return "ring"
	end
	if not Zones.isOpen(player, id) then
		return "closed"
	end
	return nil
end

-- Where the player stands against a roamer: on the line from the boss toward `fromPos`, at its ground half-extent +
-- GAP_H x H, short of walls (one ray per tried line, as fightSpot), outside every keep-out and inside the zone's room
-- (the roam area grown by SHOULDER - AVATAR_RADIUS); the line turns in 15 degree steps (either way, all round) to the
-- nearest that has MIN_GAP of air. Facing the boss. bossAt = the held ground position (Fight.State.bossPos).
function Fight.roamSpot(id: string, fromPos: Vector3, rootHeight: number, ignore: { Instance }, bossAt: Vector3): CFrame?
	local info = Roam.get(id)
	if not info then
		return nil
	end
	local S = Config.Fight.SPOT
	local ext = Roam.extent(id)
	local rect = Roam.rect(info.zone)
	local blocks = Roam.blocks(info.zone)
	local RoamMath = require(ReplicatedStorage.Shared.Roam) :: any
	local grow = Config.Zones.REGION.SHOULDER - S.AVATAR_RADIUS
	local y = bossAt.Y + rootHeight
	local c = Vector3.new(bossAt.X, y, bossAt.Z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = {}
	for _, i in ipairs(ignore) do
		table.insert(exclude, i)
	end
	for _, tag in ipairs({ "HFB_Blocker", "HFB_Boss", Config.Zones.ROAM_AREA_TAG, Config.Zones.ROAM_BLOCK_TAG }) do
		for _, b in ipairs(CollectionService:GetTagged(tag)) do
			table.insert(exclude, b)
		end
	end
	params.FilterDescendantsInstances = exclude
	local want = ext.half + S.GAP_H * ext.H
	local base = flatUnit(fromPos - bossAt) or Vector3.new(0, 0, 1)
	local bestPos, bestGap = nil :: Vector3?, -math.huge
	for step = 0, 24 do -- 0, +15, -15 ... +180
		local deg = math.ceil(step / 2) * 15 * (if step % 2 == 1 then 1 else -1)
		local d = CFrame.Angles(0, math.rad(deg), 0) * base
		local tt = want
		local hit = workspace:Raycast(c, d * (tt + S.AVATAR_RADIUS), params)
		if hit then
			tt = math.min(tt, hit.Distance - S.AVATAR_RADIUS)
		end
		local pos = c + d * tt
		local gap = tt - ext.half
		if RoamMath.inRect(rect, pos, grow) and not RoamMath.pointBlocked(blocks, pos) then
			if gap > bestGap then
				bestPos, bestGap = pos, gap
			end
			if gap >= S.MIN_GAP then
				bestPos = pos
				break
			end
		end
	end
	if not bestPos then
		return nil
	end
	return CFrame.lookAt(bestPos :: Vector3, c)
end

-- Moves the character to the roam fight spot. Validated: finite, no further from the boss than its half-extent + GAP_H
-- x H + a stud, and no further from where the player stood than twice the allowed range + 10.
local function standAtRoamSpot(player: Player, id: string, bossAt: Vector3): Vector3?
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = Bag.root(player)
	if not (char and hum and root) then
		return nil
	end
	local cf = Fight.roamSpot(id, root.Position, rootHeightOf(hum, root), { char }, bossAt)
	if not cf then
		return nil
	end
	local p = cf.Position
	local ext = Roam.extent(id)
	local dBoss = Vector3.new(p.X - bossAt.X, 0, p.Z - bossAt.Z).Magnitude
	local moved = (p - root.Position).Magnitude
	local _, _, allowed = Roam.inRange(id, root.Position, Zones.now())
	if p ~= p or dBoss > ext.half + Config.Fight.SPOT.GAP_H * ext.H + 1 or moved > 2 * allowed + 10 then
		warn(("[HFB] Fight: roam fight spot refused (boss %.1f, moved %.1f)"):format(dBoss, moved))
		return nil
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	char:PivotTo(cf)
	return p
end

local function beginRoamer(player: Player, id: string): FightT?
	local why = Fight.canStartRoamer(player, id)
	if why then
		if why ~= "bad" then
			refuse(player, id, why)
		else
			Fight.stats.refused.bad = (Fight.stats.refused.bad or 0) + 1
		end
		return nil
	end
	local info = Roam.get(id)
	local p = Session.get(player) :: Session.Profile
	-- M7: the giant's Power is the fighter's own x POWER_MULT (floor POWER_FLOOR), read once now; its band is always BAND
	local G = if info.kind == "giant" then Giant() else nil
	local bossPower = if G then G.powerFor(player) else info.power
	local ratio, band = Fight.rate(bossPower, p.power)
	if G then
		band = bandById(Config.Giant.BAND) or band
	end
	nextId += 1
	-- REL-BOSS-1: the claim, in the same run as the checks above (nothing yields in between): the first Fight.Start on a boss holds
	-- it; a second one in the same frame finds it held and is refused 'taken'. Nothing of the fight exists before this succeeds.
	if not Roam.hold(id, nextId, player) then
		refuse(player, id, "taken")
		return nil
	end
	local health = Config.Fight.HEALTH_PER_POWER * bossPower
	local f: FightT = {
		fightId = nextId,
		padId = id, -- the roamer id travels in padId (Fight.State.padId) so finish / Zones / onEnd need no second path
		creatureId = info.creatureId,
		bossPower = bossPower,
		playerPower = p.power,
		ratio = ratio,
		band = band.id,
		zoneMult = Config.Fight.ZONE_MULT[band.id] or 1,
		goodMs = band.goodMs, -- RETIRING (M3-07)
		perfectMs = band.perfectMs,
		health = health,
		maxHealth = health,
		hearts = Boosts.get(player, "hearts"),
		startedAt = workspace:GetServerTimeNow(),
		over = false,
		dmgMult = 1,
	}
	;(f :: any).roamerId = id
	;(f :: any).variant = info.variant
	-- M5-GD-11 + the newcomer ramp: the tutorial's fight (T5 / T6) has no clock, no ramp and is not counted
	local inTutorial = tutorialFight(player)
	-- REL-FIGHT-1: an under-powered fight's punches are weaker (Config.Fight.OVERPOWER); never in the tutorial's fight
	f.dmgMult = if inTutorial and Config.Fight.OVERPOWER.TUTORIAL ~= true then 1 else Config.Fight.overPowerMult(ratio)
	if G then
		-- M7 (m7-numbers 1.1): the giant's cut is read at the fixed ratio POWER_MULT, never the real one (the floor would be a wall)
		f.dmgMult = Config.Fight.overPowerMult(Config.Giant.POWER_MULT)
		;(f :: any).giant = true
		;(f :: any).giantHour = G.currentHour()
	end
	local nc = if inTutorial then nil else newcomerFight(player)
	f.newcomer = nc
	f.attack = newAttackState(player, band.id, if nc then Config.Fight.newcomerExtra(nc) else 0) -- M5-F-1 (Systems/Punch opens the first slot from Fight.onStart)
	if not inTutorial or Config.Fight.TIME.TUTORIAL == true then
		f.timeLimitS = Fight.timeLimit()
		f.endsAt = f.startedAt + (f.timeLimitS :: number)
		f.clockHint = firstClock(player)
	end
	fights[player] = f
	freeze(player)
	-- the roamer stops for everyone (D 2.3) where the server has it now; the spot is built around that point
	Roam.hold(id, f.fightId, player)
	f.bossPos = Roam.positionAt(id, Zones.now())
	f.spot = if f.bossPos then standAtRoamSpot(player, id, f.bossPos :: Vector3) else nil
	Funnel.mark(player, "FirstFightStarted")
	logEvent({ kind = "started", fightId = f.fightId, roamerId = id, ratio = ratio, band = band.id, health = health, dmgMult = f.dmgMult, at = f.startedAt })
	Net.get("Fight", "State"):FireClient(player, decorate(player, f, "started", statePayload(f, "started")))
	for _, fn in ipairs(startFns) do
		task.spawn(fn, player, f)
	end
	return f
end
-- ================================================================ end of the roam start entry (begin below routes to it)

function Fight.begin(player: Player, padId: string): FightT?
	if Net.isShortString(padId, 40) and Ids.parseRoamer(padId) then
		return beginRoamer(player, padId) -- M3-F1-1+F5-1: a roaming boss
	end
	-- M3 W3 integration: the pads are retired; anything else is refused 'bad' (Net already checked the type)
	Fight.stats.refused.bad = (Fight.stats.refused.bad or 0) + 1
	return nil
end

function Fight.start()
	Net.onServerEvent("Fight", "Start", function(player, payload)
		-- { roamerId } (F5). The pads are retired (M3 W3 integration): a { padId } payload starts nothing ('bad').
		Fight.begin(player, payload.roamerId)
	end)
	Net.onServerEvent("Fight", "Run", function(player, _payload)
		local f = fights[player]
		if f and not f.over then
			finish(player, f, "run")
		end
	end)
	-- A disconnect is a loss (brief system 4); a death ends the fight the same way.
	Players.PlayerRemoving:Connect(function(player)
		local f = fights[player]
		if f then
			finish(player, f, "loss", "left")
		end
		fights[player] = nil
		knockUntil[player] = nil
		frozen[player] = nil
	end)
	local function watchCharacter(player: Player)
		player.CharacterAdded:Connect(function(c)
			frozen[player] = nil
			local f = fights[player]
			if f then
				finish(player, f, "loss", "died")
			end
			local hum = c:WaitForChild("Humanoid", 5) :: Humanoid?
			if hum then
				hum.Died:Connect(function()
					local g = fights[player]
					if g then
						finish(player, g, "loss", "died")
					end
				end)
			end
		end)
	end
	Players.PlayerAdded:Connect(watchCharacter)
	for _, p in ipairs(Players:GetPlayers()) do
		watchCharacter(p)
	end
	-- A wipe or a carry starting mid-fight (test hooks, M1-11) ends the fight without a result.
	Session.onChanged(function(player, key, value)
		local f = fights[player]
		if f and key == "carry" and value ~= nil then
			finish(player, f, "run", "carrying")
		end
	end)
end

return Fight
