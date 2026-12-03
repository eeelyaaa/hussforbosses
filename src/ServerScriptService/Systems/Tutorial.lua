--!strict
-- Systems/Tutorial: the first-join tutorial (G15), server side. Stub by M5-C-1; filled by M5-T-1 (scripter, opus,
-- 2026-11-29) to m5-design.md section 8 and Config.Tutorial. Evidence: team/verification/m5-t1-tutorial-server.md.
-- Remotes: Net family Tutorial (State s2c, Advance c2s, Skip c2s, Result s2c). Saves (claim "Tutorial"): tutorialStep,
-- tutorialDone (Systems/Base writes welcomePadCash with the same claim).
--
-- A SERVER-OWNED state machine. Every step completes on server state or a server event, never on a client claim,
-- except the three screen-only rows whose Config.Tutorial row says doneBy = 'client' (T12 Upgrades screen, T13 Pets
-- and Rebirth tiles, T14 CLAIM): those take Tutorial.Advance, checked against the current step and ADVANCE_MIN_S.
--   T1  on the own bag pad (Bag.onEnter, Bag.onOwnPad)          T8  carrying, inside the own plot (Carry.insideOwnPlot)
--   T2  an accepted bag release (Punch.stats.lastResult)        T9  placed (Carry 'placed')
--   T3  a two / three bag release, or 8 releases in T3          T10 a pad collect > 0 (Income.stats.collects)
--   T4  Power >= goal (the Bag Brute's 10; after a loss, that   T11 a placed boss at level 2+ (the profile)
--       boss's Power)                                           T12 Advance (OpenedUpgrades)
--   T5  a fight started on ANY boss (Fight.onStart)             T13 Advance
--   T6  a counter (the release's Punch.Result counter) or the   T14 Advance = CLAIM: $100 + tutorialDone in ONE write,
--       fight's end                                                 then the 2x Power boost (Boosts.addTimed)
--   T7  the fight won (Fight.onEnd 'win'); a loss -> T4, a run -> T5
-- REL-BOSS-1 (2026-12-01): T5's target is per player (pickTarget: a free Bag Brute nobody else is sent to, else a spare spawned for
-- them, Roam.spawnSpare, capped by Config.Tutorial.SPARE), re-picked the moment another player fights or captures it.
-- Out of order: what the player does is latched as a FACT while the tutorial runs (this session), and a step whose fact
-- is already true completes the moment it is reached (fighting the Frog first, placing before the cash step...).
-- Rejoin: the saved tutorialStep, through Config.Tutorial.RESUME (a fight step resumes at T5, the place step at T8; T8
-- with nothing carried for CARRY_GONE_S goes back to T5).
-- Who gets it (decided at the join, Funnel.onJoined): tutorialDone -> nothing; tutorialStep 0 and a brand-new profile
-- (no Joined flag at load) -> T1; tutorialStep 0 and NOT new (a save from before M5, or one that already placed a boss)
-- -> marked done, no reward, never shown. Saves migrated from v3 with FirstBossPlaced are done already (Migrations).
-- Studio: the Wipe hook's fresh profile is marked done the same way (the old checks wipe and expect no tutorial; the
-- tutorial's own fresh start is HFB_TutorialReset).
-- Onboarding funnel (Config.Analytics.ONBOARDING): this module marks the steps only it can see (OnBagPad,
-- FirstGoodRelease, ReachedFirstBossPower at the Bag Brute's Power, EnteredZone1, FirstCounter, CarriedHome,
-- OpenedUpgrades, TutorialComplete) through Funnel.mark, at the moment the fact happens; Funnel logs each to
-- Systems/Analytics once. The rest are the older systems' own Funnel.mark calls. Skip: Analytics custom TutorialSkipped.
--
-- The API other systems call:
--   Tutorial.VALIDATE[name](payload) -> (ok, reason?)   pure shape checks for Tutorial.Advance / Tutorial.Skip
--   Tutorial.isActive(player) -> boolean              a tutorial is running for this player (step 1..14, not done)
--   Tutorial.step(player) -> number                   0 = none / not started / done, 1..14
--   Tutorial.stepId(player) -> string?                Ids.TUTORIAL_STEPS[step]
--   Tutorial.windupOverride(player) -> number?        Systems/Fight reads it at every attack slot: TUTORIAL_WINDUP_S
--                                                     while step T6 runs, else nil
--   Tutorial.fightClockOff(player) -> boolean         W5-FIX-A: T5 / T6 running: Fight starts that fight with no clock
--   Tutorial.screenOpened(player, screen)             W5-FIX-A (SF3): a received Profile.ScreenOpened; T12 needs 'upgrades'
--   Subs added by W5-FIX-A: 'counterLost' (T4 / T5 after a tutorial loss with enough Power), 'walkToBag' (T2 / T3 off the pad)
--   Tutorial.holdsBack(player, what) -> boolean       what = 'autoPunch' | 'badges' | 'starterOffer' | 'dailyPopup'
--   Tutorial.onStep(fn(player, step, done))           after every change (step entered, done, skipped)
--   Tutorial.state(player) -> payload                 the Tutorial.State payload now (checks)
--   Tutorial.advance(player, payload) / Tutorial.skip(player, payload)   the handlers after Net's limiter (check seams)
--   Tutorial.decideJoin(profile, fresh) -> 'none' | 'start' | 'done' | 'resume', step   pure (checks)
--   Tutorial.stats                                    counts and a log of step changes (checks)
--   Tutorial.start()
-- Hooks: TutorialStep (state, 0..14), TutorialReset (state, true: a fresh IN-MEMORY profile, never saved).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ids = require(Shared.Ids)
local Net = require(Shared.Net)
local TestHooks = require(Shared.TestHooks)
local Session = require(ServerScriptService.Data.Session)
local Funnel = require(script.Parent.Funnel)
local Analytics = require(script.Parent.Analytics)
local Bag = require(script.Parent.Bag)
local Punch = require(script.Parent.Punch)
local Fight = require(script.Parent.Fight)
local Carry = require(script.Parent.Carry)
local Base = require(script.Parent.Base)
local Income = require(script.Parent.Income)
local Boosts = require(script.Parent.Boosts)
local Roam = require(script.Parent.Roam)
local Zones = require(script.Parent.Zones)
local Hazards = require(script.Parent.Hazards)

local Tutorial = {}
Tutorial.STUB = false

local T = Config.Tutorial
local NSTEPS = #T.STEPS
local STEP: { [string]: number } = {}
for i, row in ipairs(T.STEPS) do
	STEP[row.id] = i
end

Tutorial.stats = { started = 0, resumed = 0, doneOld = 0, completed = 0, skipped = 0, refused = {} :: { [string]: number }, log = {} :: { any } }

Tutorial.VALIDATE = {
	Advance = function(p: any): (boolean, string?)
		-- step 0 = the client's state request (TUT-FIX: the join's State goes out before the client's handler exists and is lost)
		if not Net.isInt(p.step, 0, NSTEPS) then
			return false, "bad"
		end
		return true
	end,
	Skip = function(p: any): (boolean, string?)
		if p.confirmed ~= true then
			return false, "bad"
		end
		return true
	end,
}

local claim: any = nil
local function token(): any
	claim = claim or Session.claim("Tutorial")
	return claim
end

-- ---------------------------------------------------------------- read API
function Tutorial.step(player: Player): number
	local p = Session.get(player)
	if not p or p.tutorialDone == true then
		return 0
	end
	return tonumber(p.tutorialStep) or 0
end

function Tutorial.isActive(player: Player): boolean
	local s = Tutorial.step(player)
	return s >= 1 and s <= NSTEPS
end

function Tutorial.stepId(player: Player): string?
	local s = Tutorial.step(player)
	return if s >= 1 then Ids.TUTORIAL_STEPS[s] else nil
end

-- T6 (and T5 while a fight is running: the fight's first attack slot is scheduled by Punch's Fight.onStart listener,
-- which can run before this module has moved T5 -> T6).
function Tutorial.windupOverride(player: Player): number?
	local id = Tutorial.stepId(player)
	if id == "counter" or (id == "goToBoss" and Fight.get(player) ~= nil) then
		return Config.Fight.ATTACK.TUTORIAL_WINDUP_S
	end
	return nil
end

-- M5 G3 (TEAM CALL M5-G3-b): Systems/Fight reads it on every non-counter beat: the share of the boss's health a beat
-- may not go under (Config.Tutorial.FIRST_FIGHT_FLOOR) while T5 / T6 run, else nil. Fight lifts it itself once the
-- fight has a counter.
function Tutorial.fightFloor(player: Player): number?
	local id = Tutorial.stepId(player)
	if id == "goToBoss" or id == "counter" then
		return T.FIRST_FIGHT_FLOOR
	end
	return nil
end

-- M5-GD-11 (W5-FIX-A): true while the tutorial's fight steps run (T5 goToBoss, T6 counter): Systems/Fight reads it once at a
-- fight's start; that fight has no clock (Config.Fight.TIME.TUTORIAL false), no newcomer ramp, and is not counted as one.
function Tutorial.fightClockOff(player: Player): boolean
	if not Tutorial.isActive(player) then
		return false
	end
	local id = Tutorial.stepId(player)
	return id == "goToBoss" or id == "counter"
end

function Tutorial.holdsBack(player: Player, what: string): boolean
	return T.HOLD_BACK[what] == true and Tutorial.isActive(player)
end

local stepListeners: { (Player, number, boolean) -> () } = {}
function Tutorial.onStep(fn: (Player, number, boolean) -> ())
	table.insert(stepListeners, fn)
end
Tutorial._stepListeners = stepListeners

-- Pure: what the join does with a profile. fresh = Funnel saw no Joined flag at load (a brand-new profile).
function Tutorial.decideJoin(p: any, fresh: boolean): (string, number)
	if type(p) ~= "table" then
		return "none", 0
	end
	if p.tutorialDone == true then
		return "none", 0
	end
	local s = tonumber(p.tutorialStep) or 0
	if s <= 0 then
		local placed = type(p.flags) == "table" and p.flags.FirstBossPlaced == true
		if fresh and not placed then
			return "start", 1
		end
		return "done", 0 -- a save from before M5 (or one that already placed a boss): never shown
	end
	s = math.clamp(math.floor(s), 1, NSTEPS)
	return "resume", (T.RESUME[s] or s)
end

-- ---------------------------------------------------------------- runtime (this server, tutorial players only)
type RT = {
	step: number,
	enteredAt: number, -- os.clock() the step began
	startedAt: number, -- Zones.now() the tutorial began in this session (collects before it do not count)
	facts: { [string]: any },
	marked: { [string]: boolean },
	lastResult: any,
	releases: number, -- bag releases while in T3
	ones: number, -- one-huss bag releases while in T3 (the client's ghost fill: after every GHOST_EVERY)
	byCount: boolean, -- T3 completed by COMPLETE_AFTER, not by a good release ('holdNice' on T4)
	goal: number,
	sub: string?,
	fightRoamer: string?,
	fightHearts: number?,
	placedUid: string?,
	noCarrySince: number?,
	sent: string?,
	goalMetAt: number?, -- M5-G3-c: os.clock() T4's Power goal was first seen met
	goalGateD: number?, -- M5-G3-c: flat distance to gate 1 then
	lossSub: string?, -- W5-FIX-A (F2): the sub a tutorial loss sets ('counterLost' when the Power was enough, else 'winLost')
	upgradesOpenedAt: number?, -- W5-FIX-A (SF3): os.clock() of the last server-received Profile.ScreenOpened 'upgrades'
	target: string?, -- REL-BOSS-1: this player's own T5 boss (kept while it stays free for them; Config.Tutorial.TARGET_ROAMERS)
}
local rt: { [Player]: RT } = {}
Tutorial._rt = rt -- REL-BOSS-1: checks (BossLock/t reads a player's target and adds a stand-in tutorial player for one pick)
local writing: { [Player]: boolean } = {}
local resetting: { [Player]: boolean } = {}

local function baseGoal(): number
	return Config.Zones.POWER[T.POWER_GOAL_CREATURE] or 10
end

local function logStep(player: Player, kind: string, step: number, extra: string?)
	table.insert(Tutorial.stats.log, { userId = player.UserId, kind = kind, step = step, extra = extra, at = os.clock() })
	if #Tutorial.stats.log > 200 then
		table.remove(Tutorial.stats.log, 1)
	end
end

local function newRT(step: number): RT
	return {
		step = step,
		enteredAt = os.clock(),
		startedAt = Zones.now(),
		facts = {},
		marked = {},
		lastResult = nil,
		releases = 0,
		ones = 0,
		byCount = false,
		goal = baseGoal(),
		sub = nil,
		fightRoamer = nil,
		fightHearts = nil,
		placedUid = nil,
		noCarrySince = nil,
		sent = nil,
	}
end

-- One claimed write of the tutorial keys (and `extra` inside the same mutate). Returns success.
local function write(player: Player, fields: { [string]: any }, extra: ((any) -> ())?): boolean
	writing[player] = true
	local ok = Session.mutate(player, function(q: any)
		for k, v in pairs(fields) do
			q[k] = v
		end
		if extra then
			extra(q)
		end
	end, token())
	writing[player] = nil
	return ok
end

local function fireListeners(player: Player, step: number, done: boolean)
	for _, fn in ipairs(stepListeners) do
		task.spawn(fn, player, step, done)
	end
end

-- ------------------------------------------------ targets and the State payload
-- REL-BOSS-1: each tutorial player's own T5 target (Config.Tutorial, TARGET_ROAMERS comment). Every boss is shared (one fighter, one
-- capture), so the target is free FOR THIS PLAYER: live, not captured, no other player's fight on it, not beaten by them.
local function freeFor(player: Player, id: string): boolean
	local info = Roam.get(id)
	return info ~= nil and not info.captured and not info.retire and not Roam.isTaken(player, id) and not Roam.isBeaten(player, id)
end

local function targetOfOther(player: Player, id: string): boolean
	for pl, rr in pairs(rt) do
		if pl ~= player and rr.target == id and rr.step == STEP.goToBoss then
			return true
		end
	end
	return false
end

-- the live Bag Brutes (z1_anchor2 and the spares), in zone 1
local function bagBosses(): { string }
	local out = {}
	for _, id in ipairs(Roam.list()) do
		local info = Roam.get(id)
		if info and info.zone == 1 and info.creatureId == T.TARGET_CREATURE and info.variant == nil then
			table.insert(out, id)
		end
	end
	return out
end

local function nearest(player: Player, ids: { string }, ok: (string) -> boolean): string?
	local root = Bag.root(player)
	local t = Zones.now()
	local best, bd = nil, math.huge
	for _, id in ipairs(ids) do
		if ok(id) then
			local p = Roam.positionAt(id, t)
			local d = if root and p then Vector3.new(root.Position.X - p.X, 0, root.Position.Z - p.Z).Magnitude else 0
			if d < bd then
				best, bd = id, d
			end
		end
	end
	return best
end

Tutorial.stats.retargets = 0
Tutorial.stats.sparesSpawned = 0
local spareWanted: { [string]: number } = {} -- spare id -> os.clock() a tutorial player last targeted or fought it

local function pickTarget(player: Player, r: RT): string?
	if r.target and freeFor(player, r.target) then
		return r.target
	end
	local bags = bagBosses()
	-- 1. a free Bag Brute nobody else in the tutorial is sent to
	local id = nearest(player, bags, function(x)
		return freeFor(player, x) and not targetOfOther(player, x)
	end)
	-- 2. a spare spawned for them in the bag boss's area (capped)
	if not id then
		id = Roam.spawnSpare(1, T.TARGET_CREATURE)
		if id then
			Tutorial.stats.sparesSpawned += 1
			spareWanted[id] = os.clock()
		end
	end
	-- 3. a free Bag Brute shared with another tutorial player, then the rest of TARGET_ROAMERS, then any free zone 1 boss
	if not id then
		id = nearest(player, bags, function(x)
			return freeFor(player, x)
		end)
	end
	if not id then
		for _, x in ipairs(T.TARGET_ROAMERS) do
			if freeFor(player, x) then
				id = x
				break
			end
		end
	end
	if not id then
		id = nearest(player, Roam.list(), function(x)
			local info = Roam.get(x)
			-- M7 (W1 merge): never the Boss Hour giant (its fight refuses 'tutorial')
			return info ~= nil and info.zone == 1 and info.variant == nil and info.kind ~= "giant" and freeFor(player, x)
		end)
	end
	if r.target and id ~= r.target then
		Tutorial.stats.retargets += 1
		logStep(player, "retarget", r.step, ("%s -> %s"):format(r.target, tostring(id)))
	end
	return id
end
Tutorial._pickTarget = function(player: Player): string? -- checks
	local r = rt[player]
	if not r then
		return nil
	end
	r.target = pickTarget(player, r)
	return r.target
end

-- Spares nobody targets or fights for SPARE.IDLE_S leave (Roam.retireSpare); a held one waits for its fight to end.
local function sweepSpares()
	local S = T.SPARE
	local clk = os.clock()
	for _, id in ipairs(Roam.spares()) do
		local wanted = false
		for _, rr in pairs(rt) do
			if rr.target == id or rr.fightRoamer == id then
				wanted = true
			end
		end
		local info = Roam.get(id)
		if wanted or (info and info.held) then
			spareWanted[id] = clk
		elseif clk - (spareWanted[id] or clk) >= S.IDLE_S then
			spareWanted[id] = nil
			Roam.retireSpare(id)
		elseif spareWanted[id] == nil then
			spareWanted[id] = clk
		end
	end
	for id in pairs(spareWanted) do
		if not Roam.get(id) then
			spareWanted[id] = nil
		end
	end
end
Tutorial._sweepSpares = sweepSpares

local function bossByUid(p: any, uid: string?): any
	if type(p.bosses) ~= "table" then
		return nil
	end
	for _, b in ipairs(p.bosses) do
		if uid == nil or b.uid == uid then
			return b
		end
	end
	return nil
end

function Tutorial.state(player: Player): any
	local p = Session.get(player)
	if not p then
		return { step = 0, done = false, skippable = false }
	end
	local done = p.tutorialDone == true
	local step = tonumber(p.tutorialStep) or 0
	local r = rt[player]
	local out: any = { step = step, done = done, skippable = (not done) and step >= T.SKIP_FROM }
	if done or step < 1 or not r then
		return out
	end
	local row = T.STEPS[step]
	out.sub = r.sub
	out.line = r.sub or (row and row.line) -- the Names.ui.tutorial key to show (sub first); T-2 may read row.line itself
	if step == STEP.holdRelease then
		out.ones = r.ones -- the ghost fill shows after every Config.Tutorial.HOLD.GHOST_EVERY of these
	elseif step == STEP.powerGoal then
		out.goal = r.goal
	end
	local target: any = nil
	if step == STEP.goToBoss then
		local id = r.target -- REL-BOSS-1: this player's own target (picked in evaluate, every POLL_S)
		target = if id then { roamerId = id } else nil
	elseif step == STEP.counter or step == STEP.win then
		target = if r.fightRoamer then { roamerId = r.fightRoamer } else nil
	elseif step == STEP.carryHome or step == STEP.place then
		local i = Base.freeSpot(player, p)
		target = if i then { spotIndex = i } else nil
	elseif step == STEP.collect or step == STEP.bossUpgrade then
		local b = bossByUid(p, r.placedUid) or bossByUid(p, nil)
		target = if b then { spotIndex = b.spot, uid = b.uid } else nil
	end
	out.target = target
	return out
end

local function signature(s: any): string
	local t = s.target or {}
	return table.concat({ tostring(s.step), tostring(s.done), tostring(s.skippable), tostring(s.sub), tostring(s.goal),
		tostring(s.ones), tostring(t.roamerId), tostring(t.spotIndex), tostring(t.uid) }, "|")
end

local function send(player: Player, force: boolean?)
	local s = Tutorial.state(player)
	local sig = signature(s)
	local r = rt[player]
	if r and not force and r.sent == sig then
		return
	end
	if r then
		r.sent = sig
	end
	if player.Parent == Players then
		Net.fire("Tutorial", "State", player, s)
	end
end
Tutorial.send = send

-- ------------------------------------------------ step changes
local function clearFightFacts(r: RT)
	r.facts.fight, r.facts.counter, r.facts.fightEnded, r.facts.won = nil, nil, nil, nil
	r.facts.carriedHome, r.facts.placed = nil, nil
	r.fightRoamer, r.fightHearts = nil, nil
end

local function setStep(player: Player, n: number, why: string)
	local r = rt[player]
	if not r then
		return
	end
	n = math.clamp(n, 1, NSTEPS)
	if not write(player, { tutorialStep = n }) then
		Tutorial.stats.refused.write = (Tutorial.stats.refused.write or 0) + 1
		return
	end
	local from = r.step
	r.step = n
	r.enteredAt = os.clock()
	r.noCarrySince = nil
	r.goalMetAt, r.goalGateD = nil, nil
	-- W5-FIX-A (friction #2, F2): a tutorial loss with enough Power (the player's Power at the start >= the boss's) was a missed
	-- counter, not a Power gap: sub 'counterLost' ("Tap while it's red to win!", the skin's line) instead of 'winLost'
	local lostSub = if r.lossSub == "counterLost" then "counterLost" else "winLost"
	if n == STEP.powerGoal then
		r.sub = if why == "loss" then lostSub elseif r.byCount then "holdNice" else nil
	elseif n == STEP.goToBoss then
		if why == "loss" then
			r.sub = lostSub
		elseif r.sub == "winLost" or r.sub == "counterLost" then
			-- kept from T4 until a fight starts
		else
			r.sub = nil
		end
	else
		r.sub = nil
	end
	if n == STEP.holdRelease then
		r.releases, r.ones, r.byCount = 0, 0, false
	end
	logStep(player, why, n, ("from %d"):format(from))
	fireListeners(player, n, false)
	send(player)
end

local function finishDone(player: Player, why: string)
	rt[player] = nil
	local saved = tonumber((Session.get(player) or {} :: any).tutorialStep) or 0
	fireListeners(player, saved, true)
	send(player, true)
	logStep(player, why, saved)
end

-- Starts the runtime at `step` (a fresh start or a resume). Writes the step if it differs from the saved one.
local function begin(player: Player, step: number, why: string)
	local p = Session.get(player)
	if not p or p.tutorialDone == true then
		return
	end
	local r = newRT(step)
	r.lastResult = Punch.stats.lastResult[player.UserId]
	rt[player] = r
	if (tonumber(p.tutorialStep) or 0) ~= step then
		write(player, { tutorialStep = step })
	end
	if why == "start" then
		Tutorial.stats.started += 1
	else
		Tutorial.stats.resumed += 1
	end
	logStep(player, why, step)
	fireListeners(player, step, false)
	send(player, true)
end

-- Marks a profile done with no reward (old saves, the Wipe hook's fresh profile in Studio).
local function markDoneOld(player: Player, why: string)
	-- M5 G2: a player marked done without the tutorial (a pre-M5 save, the Wipe hook's test profile) is past T9 too: the
	-- first pad's $25 welcome (Base) is the tutorial's, so it is marked given (the M2-M4 checks that wipe and place read
	-- the pad without it: CoreLoop/b saw $25 extra on its first pad)
	if write(player, { tutorialDone = true, welcomePadCash = true }) then
		Tutorial.stats.doneOld += 1
		rt[player] = nil
		logStep(player, why, 0)
		send(player, true)
	end
end

-- ------------------------------------------------ facts
local function inZone1(pos: Vector3): boolean
	local lane = Config.Zones.LANE
	local axis = Vector3.new(lane.axis.X, 0, lane.axis.Z)
	axis = if axis.Magnitude > 1e-6 then axis.Unit else Vector3.new(0, 0, 1)
	local rel = Vector3.new(pos.X, 0, pos.Z) - Vector3.new(lane.origin.X, 0, lane.origin.Z)
	local a = rel:Dot(axis)
	local across = (rel - axis * a).Magnitude
	return a >= Config.Zones.gateZ(1) and a < Config.Zones.gateZ(2) and across <= Config.Zones.REGION.ROOM_WIDTH / 2
end

-- The funnel marks only this module sees, in onboarding order (each once: Funnel's saved flag).
local FACT_MARKS = {
	{ fact = "onPad", name = "OnBagPad" },
	{ fact = "good", name = "FirstGoodRelease" },
	{ fact = "power", name = "ReachedFirstBossPower" },
	{ fact = "zone1", name = "EnteredZone1" },
	{ fact = "counter", name = "FirstCounter" },
	{ fact = "carriedHome", name = "CarriedHome" },
}
local function markFacts(player: Player, r: RT)
	for _, m in ipairs(FACT_MARKS) do
		if r.facts[m.fact] and not r.marked[m.name] then
			r.marked[m.name] = true
			Funnel.mark(player, m.name)
		end
	end
end

local function onRelease(r: RT, res: any)
	if type(res) ~= "table" or res.accepted ~= true then
		return
	end
	if res.context == "bag" then
		r.facts.huss = true
		if res.grade == "two" or res.grade == "three" then
			r.facts.good = true
		end
		if r.step == STEP.holdRelease then
			r.releases += 1
			if res.grade == "one" then
				r.ones += 1
			end
		end
	elseif res.context == "fight" and res.counter == true then
		r.facts.counter = true
	end
end

-- The state the server can read now (no events for these): latched into facts.
local function observe(player: Player, r: RT, p: any)
	local res = Punch.stats.lastResult[player.UserId]
	if res ~= r.lastResult then
		r.lastResult = res
		onRelease(r, res)
	end
	if Bag.onOwnPad(player) then
		r.facts.onPad = true
	end
	if (tonumber(p.power) or 0) >= baseGoal() then
		r.facts.power = true
	end
	local root = Bag.root(player)
	if root and inZone1(root.Position) then
		r.facts.zone1 = true
	end
	if Carry.isCarrying(player) and Carry.insideOwnPlot(player) then
		r.facts.carriedHome = true
	end
	if not r.facts.collected then
		local list = Income.stats.collects
		for i = #list, math.max(1, #list - 30), -1 do
			local e = list[i]
			if e.userId == player.UserId and (tonumber(e.amount) or 0) > 0 and (tonumber(e.at) or 0) >= r.startedAt then
				r.facts.collected = true
				break
			end
		end
	end
	if type(p.bosses) == "table" then
		for _, b in ipairs(p.bosses) do
			if (tonumber(b.level) or 1) >= 2 then
				r.facts.upgraded = true
			end
		end
	end
	-- T6: a strike landed (a heart lost) -> the retry line on the next wind-up
	local f = Fight.get(player)
	if f and r.step == STEP.counter then
		if r.fightHearts and f.hearts < r.fightHearts and not r.facts.counter then
			r.sub = "counterRetry"
		end
		r.fightHearts = f.hearts
	end
end

-- Is step s done (the current step)?
local function conditionMet(player: Player, r: RT, p: any, s: number): boolean
	local id = Ids.TUTORIAL_STEPS[s]
	local F = r.facts
	if id == "walkToBag" then
		return F.onPad == true
	elseif id == "firstHuss" then
		return F.huss == true
	elseif id == "holdRelease" then
		if F.good then
			return true
		end
		if r.releases >= T.HOLD.COMPLETE_AFTER then
			r.byCount = true
			return true
		end
		return false
	elseif id == "powerGoal" then
		-- M5 G3 (M5-G3-c): shown POWER_GOAL_MIN_S and walked POWER_GOAL_WALK_STUDS toward gate 1 since the goal was met
		-- (the later of the two); POWER_GOAL_WALK_CAP_S after the goal for a player who stands still
		if (tonumber(p.power) or 0) < r.goal then
			r.goalMetAt, r.goalGateD = nil, nil
			return false
		end
		local now = os.clock()
		r.goalMetAt = r.goalMetAt or now
		local root = Bag.root(player)
		local d: number? = nil
		if root then
			local lane = Config.Zones.LANE
			local g = lane.origin + Vector3.new(lane.axis.X, 0, lane.axis.Z).Unit * Config.Zones.gateZ(1)
			d = Vector3.new(root.Position.X - g.X, 0, root.Position.Z - g.Z).Magnitude
			r.goalGateD = r.goalGateD or d
		end
		if now - r.enteredAt < T.POWER_GOAL_MIN_S then
			return false
		end
		if d and r.goalGateD and (r.goalGateD :: number) - d >= T.POWER_GOAL_WALK_STUDS then
			return true
		end
		return now - (r.goalMetAt :: number) >= T.POWER_GOAL_WALK_CAP_S
	elseif id == "goToBoss" then
		return F.fight ~= nil or Fight.get(player) ~= nil
	elseif id == "counter" then
		return F.counter == true or F.fightEnded == true
	elseif id == "win" then
		return F.won == true
	elseif id == "carryHome" then
		return F.carriedHome == true or F.placed == true
	elseif id == "place" then
		return F.placed == true
	elseif id == "collect" then
		return F.collected == true
	elseif id == "bossUpgrade" then
		return F.upgraded == true
	end
	return false -- doneBy client (T12..T14): Tutorial.Advance
end

-- The live sub-line of world steps (T8 hints) and the T8/T9 carry-gone fallback.
local function liveSubs(player: Player, r: RT)
	-- W5-FIX-A (friction #5, F6): at T2 / T3 a player off the own bag pad has no Huss button to press: the walk-to-bag line
	-- (sub 'walkToBag', T1's line key; the client aims its bag arrow while this sub shows), back to the step's line on the pad
	if r.step == STEP.firstHuss or r.step == STEP.holdRelease then
		r.sub = if Bag.onOwnPad(player) then nil else "walkToBag"
	end
	if r.step == STEP.carryHome then
		local c = Carry.get(player)
		local sub: string? = nil
		if c and c.state == "dropped" then
			sub = "carryDropped"
		elseif c then
			local zone = Ids.parseCreature(c.creatureId)
			local track = zone and Hazards.track(zone)
			local root = Bag.root(player)
			if track and root then
				local d = Vector3.new(root.Position.X - track.home.Position.X, 0, root.Position.Z - track.home.Position.Z).Magnitude
				if d <= T.HAZARD_HINT_STUDS then
					sub = "carryHazard"
				end
			end
		end
		r.sub = sub
	end
	if (r.step == STEP.carryHome or r.step == STEP.place) and not r.facts.placed then
		if Carry.get(player) == nil then
			r.noCarrySince = r.noCarrySince or os.clock()
			if os.clock() - (r.noCarrySince :: number) >= T.CARRY_GONE_S then
				clearFightFacts(r)
				setStep(player, STEP.goToBoss, "carryGone")
			end
		else
			r.noCarrySince = nil
		end
	end
end

local function evaluate(player: Player)
	local r = rt[player]
	local p = Session.get(player)
	if not r then
		return
	end
	if not p or p.tutorialDone == true then
		rt[player] = nil
		return
	end
	observe(player, r, p)
	markFacts(player, r)
	for _ = 1, NSTEPS do
		local s = r.step
		if s < 1 or s >= NSTEPS or not conditionMet(player, r, p, s) then
			break
		end
		setStep(player, s + 1, "done")
		if r.step == s then
			break -- the write was refused
		end
	end
	liveSubs(player, r)
	-- REL-BOSS-1: T5's own target, re-checked every evaluate: another player's fight or capture moves it at once
	if r.step == STEP.goToBoss and Fight.get(player) == nil then
		r.target = pickTarget(player, r)
	end
	send(player)
end
Tutorial.evaluate = evaluate

-- ------------------------------------------------ events
local function onFightStart(player: Player, f: any)
	local r = rt[player]
	if not r then
		return
	end
	r.facts.fight = f.fightId
	r.facts.counter, r.facts.fightEnded, r.facts.won = nil, nil, nil
	r.fightRoamer = f.padId
	r.fightHearts = f.hearts
	task.defer(evaluate, player)
end

local function onFightEnd(player: Player, f: any, state: string)
	local r = rt[player]
	if not r then
		return
	end
	-- a counter on the killing release is read before the result (its Punch.Result is already there)
	local p = Session.get(player)
	if p then
		observe(player, r, p)
	end
	r.facts.fightEnded = true
	if state == "win" then
		r.facts.won = true
		task.defer(evaluate, player)
		return
	end
	local inFight = r.step >= STEP.goToBoss and r.step <= STEP.win
	clearFightFacts(r)
	if inFight then
		if state == "run" then
			setStep(player, T.BACK_ON_RUN, "run")
		else
			r.goal = math.max(baseGoal(), tonumber(f.bossPower) or 0)
			-- W5-FIX-A (F2): the Power was enough (at the fight's start) -> the counter was missed, not Power
			local pp, bp = tonumber(f.playerPower) or 0, tonumber(f.bossPower) or math.huge
			r.lossSub = if pp >= bp then "counterLost" else "winLost"
			setStep(player, T.BACK_ON_LOSS, "loss")
		end
	end
	task.defer(evaluate, player)
end

local function onCarry(player: Player, state: string, c: any, why: string?)
	local r = rt[player]
	if not r then
		return
	end
	if state == "placed" then
		-- synchronous (Carry calls listeners inside Carry.take, before Base marks FirstBossPlaced): CarriedHome first
		r.facts.carriedHome = true
		markFacts(player, r)
		r.facts.placed = true
		r.placedUid = c and c.uid or r.placedUid
	elseif state == "none" and not r.facts.placed and (r.step == STEP.carryHome or r.step == STEP.place) and why ~= "placed" then
		r.noCarrySince = os.clock() - T.CARRY_GONE_S -- the boss is gone: liveSubs moves back to T5 on the next look
	end
	task.defer(evaluate, player)
end

-- ------------------------------------------------ c2s
local function result(player: Player, action: string, ok: boolean, reason: string?, step: number?)
	if not ok and reason then
		Tutorial.stats.refused[reason] = (Tutorial.stats.refused[reason] or 0) + 1
	end
	if player.Parent == Players then
		Net.fire("Tutorial", "Result", player, { action = action, ok = ok, reason = reason, step = step })
	end
	return ok, reason
end

function Tutorial.advance(player: Player, payload: any): (boolean, string?)
	local okV, why = Tutorial.VALIDATE.Advance(payload)
	if not okV then
		return result(player, "advance", false, why)
	end
	if payload.step == 0 then
		-- the state request: the State now (also for a done / no-tutorial player: step 0 tells the client to draw nothing). No
		-- Result (it is not an action). Net's limiter (rate 2) bounds it; it changes nothing.
		Tutorial.stats.requests = (Tutorial.stats.requests or 0) + 1
		send(player, true)
		return true, nil
	end
	local r = rt[player]
	local cur = Tutorial.step(player)
	if not r or cur < 1 or payload.step ~= cur then
		return result(player, "advance", false, "stale", cur)
	end
	local row = T.STEPS[cur]
	if row.doneBy ~= "client" then
		return result(player, "advance", false, "bad", cur)
	end
	if os.clock() - r.enteredAt < (T.ADVANCE_MIN_S[cur] or 0) then
		return result(player, "advance", false, "early", cur)
	end
	-- W5-FIX-A (SF3, audits/m5-exploit-review.md): T12 completes only after the server RECEIVED Profile.ScreenOpened 'upgrades'
	-- during this step or T11 (the contract's "the server checks it saw Upgrades opened"), not on the dwell alone. The runtime
	-- is per session and rebuilt on a resume, so an open from another session never counts.
	if row.id == "upgradesScreen" and r.upgradesOpenedAt == nil then
		Tutorial.stats.refused.noScreen = (Tutorial.stats.refused.noScreen or 0) + 1
		return result(player, "advance", false, "bad", cur)
	end
	if cur < NSTEPS then
		if row.id == "upgradesScreen" then
			Funnel.mark(player, "OpenedUpgrades")
		end
		setStep(player, cur + 1, "advance")
		if r.step ~= cur + 1 then
			return result(player, "advance", false, "save", cur)
		end
		return result(player, "advance", true, nil, cur + 1)
	end
	-- T14 CLAIM: the cash and tutorialDone in ONE write (the once-guard), then the boost (Boosts owns its key)
	local R = T.REWARD
	local ok = write(player, { tutorialDone = true }, function(q)
		Session.ops.addCash(q, R.cash, false)
	end)
	if not ok then
		return result(player, "advance", false, "save", cur)
	end
	Tutorial.stats.completed += 1
	local p = Session.get(player)
	Analytics.economy(player, "tutorial_reward", R.cash, p and p.cash or 0)
	if not Boosts.addTimed(player, R.boost, R.seconds) then
		warn("[HFB] Tutorial: the reward's boost was not granted (the cash and done were)")
	end
	Funnel.mark(player, "TutorialComplete")
	result(player, "advance", true, nil, cur)
	finishDone(player, "complete")
	return true, nil
end

-- W5-FIX-A (SF3): a server-received Profile.ScreenOpened (the handler after its limiter; a check seam). Counted at T11 too: a
-- screen opened at the end of T11 and still open when T12 begins sends no second open.
function Tutorial.screenOpened(player: Player, screen: any)
	local r = rt[player]
	if not r or screen ~= "upgrades" then
		return
	end
	if r.step == STEP.bossUpgrade or r.step == STEP.upgradesScreen then
		r.upgradesOpenedAt = os.clock()
	end
end

function Tutorial.skip(player: Player, payload: any): (boolean, string?)
	local okV, why = Tutorial.VALIDATE.Skip(payload)
	if not okV then
		return result(player, "skip", false, why)
	end
	local cur = Tutorial.step(player)
	if not rt[player] or cur < 1 then
		return result(player, "skip", false, "stale", cur)
	end
	if cur < T.SKIP_FROM then
		return result(player, "skip", false, "early", cur)
	end
	if not write(player, { tutorialDone = true }) then
		return result(player, "skip", false, "save", cur)
	end
	Tutorial.stats.skipped += 1
	Analytics.custom(player, "TutorialSkipped", cur)
	result(player, "skip", true, nil, cur)
	finishDone(player, "skip")
	return true, nil
end

-- ------------------------------------------------ join, hooks
local function onJoined(player: Player, fresh: boolean)
	if resetting[player] then
		fresh = true -- the TutorialReset profile is fresh by definition
	end
	local p = Session.get(player)
	local what, step = Tutorial.decideJoin(p, fresh)
	if what == "start" then
		begin(player, step, "start")
	elseif what == "resume" then
		begin(player, step, "resume")
	elseif what == "done" then
		markDoneOld(player, "old")
	else
		rt[player] = nil
		send(player, true)
	end
end

-- HFB_TutorialReset: leave the session WITHOUT a write, then join again with SaveOff on: a fresh temp profile in
-- memory that is never saved (Session temp state); the join path runs again (Funnel enrols, Tutorial starts T1).
local function resetInMemory(player: Player)
	local TT = Session._test
	if not TT or resetting[player] then
		return
	end
	resetting[player] = true
	local ok, err = pcall(function()
		local f = Fight.get(player)
		if f then
			Fight.finish(player, f, "run")
		end
		if Carry.get(player) then
			Carry.lose(player, "check")
		end
		local S = TT.session(player)
		if S then
			S.saving = false -- the leave writes nothing (the saved record is never touched by this hook)
		end
		rt[player] = nil
		TT.leave(player, "tutorialReset")
		local prev = workspace:GetAttribute("HFB_SaveOff")
		workspace:SetAttribute("HFB_SaveOff", true)
		local okJ, errJ = pcall(TT.join, player)
		workspace:SetAttribute("HFB_SaveOff", prev)
		if not okJ then
			error(errJ, 0)
		end
	end)
	if not ok then
		warn("[HFB] Tutorial: TutorialReset failed: " .. tostring(err))
	end
	-- the join fns run in their own threads; wait for Funnel's onJoined, then make sure T1 runs
	local t0 = os.clock()
	while not rt[player] and os.clock() - t0 < 3 do
		task.wait(0.05)
	end
	resetting[player] = nil
	if not rt[player] then
		local p = Session.get(player)
		if p and not p.tutorialDone and (tonumber(p.tutorialStep) or 0) == 0 then
			begin(player, 1, "start")
		end
	end
	-- the fresh profile replaced the one the state hooks wrote to at load: apply the ones still set again (Studio only; the manager,
	-- 2026-12-02: a fresh tutorial with Power at the maximum)
	for _, key in ipairs({ "power", "cash" }) do
		local last = (Session :: any)._lastStateHook
		local v = last and last[key]
		if type(v) == "number" and Session.get(player) then
			Session.set(player, key, v)
		end
	end
	print(("[HFB] Tutorial: TutorialReset -> session %s, step %d"):format(tostring(Session.state(player)), Tutorial.step(player)))
end

local function setStepHook(player: Player, v: any)
	if not Net.isInt(v, 0, NSTEPS) or not Session.get(player) then
		warn("[HFB] Tutorial: HFB_TutorialStep wants 0.." .. NSTEPS .. ", got " .. tostring(v))
		return
	end
	local fields: { [string]: any } = { tutorialStep = v, tutorialDone = false }
	if v >= 1 and v <= 9 then
		fields.welcomePadCash = false -- M5 G2: a run from before T9 has the first pad's $25 still to come (markDoneOld sets it)
	end
	write(player, fields)
	if v == 0 then
		rt[player] = nil
		send(player, true)
		return
	end
	begin(player, v, "hook")
end

function Tutorial.start()
	Net.onServerEvent("Tutorial", "Advance", function(player, payload)
		Tutorial.advance(player, payload)
	end)
	Net.onServerEvent("Tutorial", "Skip", function(player, payload)
		Tutorial.skip(player, payload)
	end)
	-- W5-FIX-A (SF3): Profile.ScreenOpened 'upgrades', read for T12. Its own connection with its own limiter key (Systems/Analytics
	-- owns the remote's Net.onServerEvent handler; a second Net.onServerEvent would spend the same per-player rate twice). O(1) per
	-- send: a timestamp while the player's tutorial runs, nothing else.
	pcall(function()
		Net.get("Profile", "ScreenOpened").OnServerEvent:Connect(function(player: Player, payload: any)
			if not rt[player] or typeof(payload) ~= "table" then
				return
			end
			if not Net.rateOk(player, "Tutorial.ScreenOpened", 4) then
				return
			end
			Tutorial.screenOpened(player, payload.screen)
		end)
	end)
	Funnel.onJoined(onJoined)
	Fight.onStart(onFightStart)
	Fight.onEnd(onFightEnd)
	Carry.onChanged(onCarry)
	Bag.onEnter(function(player)
		local r = rt[player]
		if r then
			r.facts.onPad = true
			task.defer(evaluate, player)
		end
	end)
	Session.onChanged(function(player, key, value)
		if rt[player] and (key == "power" or key == "bosses") and not writing[player] then
			task.defer(evaluate, player)
		end
		-- Studio: the Wipe hook's fresh profile (every key re-sent; flags come back without Joined, as Funnel reads it)
		-- is an old-style test profile: done, no tutorial
		if RunService:IsStudio() and key == "flags" and type(value) == "table" and value.Joined == nil and not resetting[player] then
			task.defer(function()
				local p = Session.get(player)
				if p and p.tutorialDone ~= true and (tonumber(p.tutorialStep) or 0) == 0 and not resetting[player] then
					markDoneOld(player, "wipe")
				end
			end)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		rt[player] = nil
		writing[player] = nil
	end)
	-- the watcher: tutorial players only, POLL_S apart
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < T.POLL_S then
			return
		end
		acc = 0
		for player in pairs(rt) do
			local ok, err = pcall(evaluate, player)
			if not ok then
				warn("[HFB] Tutorial: evaluate errored: " .. tostring(err))
			end
		end
		local okS, errS = pcall(sweepSpares) -- REL-BOSS-1
		if not okS then
			warn("[HFB] Tutorial: sweepSpares errored: " .. tostring(errS))
		end
	end)
	if RunService:IsStudio() then
		local function first(): Player?
			return Players:GetPlayers()[1]
		end
		TestHooks.onSet("TutorialStep", function(v)
			local pl = first()
			if pl then
				setStepHook(pl, v)
			end
		end)
		TestHooks.onSet("TutorialReset", function(v)
			if v ~= true then
				return
			end
			-- TUT-FIX: set before play, the hook is consumed at server start with no player yet; it used to be dropped then.
			-- Now it waits for the first player's join path to finish (a session and the tutorial's join decision), then resets.
			task.spawn(function()
				local pl = first() or Players.PlayerAdded:Wait()
				local t0 = os.clock()
				while pl.Parent == Players and os.clock() - t0 < 20 do
					local p = Session.get(pl)
					if p and (rt[pl] ~= nil or p.tutorialDone == true) then
						break
					end
					task.wait(0.1)
				end
				if pl.Parent == Players then
					resetInMemory(pl)
				end
			end)
		end)
	end
end

return Tutorial
