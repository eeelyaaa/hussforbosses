--!strict
-- Controllers/FightEvents: the fight-back's client event hub (P3). M5-C-1 (m5-contract.md section 7). ONE emitter:
-- Controllers/Fight (M5-F-2), from Fight.Attack and the fight's own results. Every other task codes against this module
-- and never touches Controllers/Fight: the overlay (M5-F-3: red rim, closing ring, strike line, COUNTER!, edge flash),
-- the boss moves and effects (M5-F-4: BossMoves windup / staggered, the voxel "!" block, the red ground ring), Feel
-- (counter hit stop and shake, hit flinch, windupStart) and Audio (M5-S-2: boss_windup per body type, the bag's chain
-- rattle, the counter sting, the strike hit, stagger).
--
--   FightEvents.on(name, fn(info)) -> disconnect()      name in FightEvents.NAMES
--   FightEvents.emit(name, info)                         Controllers/Fight only
--   FightEvents.current() -> info?                       the attack winding up now (nil when none)
--   FightEvents.untilStrike(info) -> number              seconds from now (server clock) to info.strikeAt
--   FightEvents.progress(info) -> number                 0 at windupAt .. 1 at strikeAt (clamped): the closing ring's clock
--
-- info (every event): { fightId, seq, windupAt, strikeAt, mode ('counter'|'dodge'), boss: Model? (the fought boss's
--   drawn model), creatureId: string?, bodyType: number? }. 'countered' adds damage?; 'hit' adds hearts, last, holdCancelled.
-- Names:
--   'windup'    the wind-up starts (at windupAt on the server clock; F-2 fires it then, not on receipt)
--   'countered' the player's release countered it (or dodged, mode 'dodge'): COUNTER! / DODGE!, the boss staggers
--   'hit'       the strike landed: a heart, the avatar flinch, the red edge flash; an open hold was cancelled
--   'moved'     the player released before the wind-up: this attack moved to the next slot (clear the telegraph)
--   'ended'     the fight ended (any result): clear every telegraph
-- Reduced motion and the shake setting are the listeners' business (Feel's options), not this hub's.
--
-- W5-FIX-A: the FIGHT CLOCK (M5-GD-11, requirements/m5-fight-rules-2.md; emitted by Controllers/Fight from Fight.State, on the
-- server clock; team/verification/m5-w5-fix-a.md section 0 is the gui / audio interface). Clock info:
--   { fightId, endsAt (server time), limitS, timeLeft (seconds left now), secondsLeft (whole seconds, ceil), clockHint (the profile's
--     first clocked fight: show the "Hurry!" line at timeWarn only then) }
--   'timeWarn'    once, when timeLeft reaches Config.Fight.TIME.WARN_S (10): the clock turns yellow
--   'timeUrgent'  at URGENT_S (5) left and then once each whole second (secondsLeft 5, 4, 3, 2, 1): red, pulsing, a tick each
--   'timeUp'      the fight was lost on the clock (Fight.State loss, reason 'time'), just before 'ended'
--   FightEvents.clock() -> clock info? (the running fight's clock, nil when it has none: the tutorial fight, or no fight)
-- The tutorial's fights (T5 / T6) have no clock: none of the three fires and clock() is nil.
local FightEvents = {}

FightEvents.NAMES = { "windup", "countered", "hit", "moved", "ended", "timeWarn", "timeUrgent", "timeUp" }
-- the events that end the current attack's telegraph (the clock events never touch it)
local CLEARS = { countered = true, hit = true, moved = true, ended = true }

local listeners: { [string]: { (any) -> () } } = {}
for _, n in ipairs(FightEvents.NAMES) do
	listeners[n] = {}
end
local currentInfo: any = nil
local clockInfo: any = nil -- W5-FIX-A: the running fight's clock (Controllers/Fight sets it)

function FightEvents.on(name: string, fn: (any) -> ()): () -> ()
	local list = listeners[name]
	assert(list, "FightEvents.on: unknown event " .. tostring(name))
	table.insert(list, fn)
	return function()
		local i = table.find(list, fn)
		if i then
			table.remove(list, i)
		end
	end
end

function FightEvents.emit(name: string, info: any)
	local list = listeners[name]
	assert(list, "FightEvents.emit: unknown event " .. tostring(name))
	if name == "windup" then
		currentInfo = info
	elseif currentInfo ~= nil and CLEARS[name] then
		currentInfo = nil
	end
	if name == "ended" then
		clockInfo = nil
	end
	for _, fn in ipairs(table.clone(list)) do
		task.spawn(fn, info)
	end
end

function FightEvents.current(): any?
	return currentInfo
end

-- W5-FIX-A: the running fight's clock, with timeLeft / secondsLeft computed now (nil: no clock).
function FightEvents.clock(): any?
	local c = clockInfo
	if not c then
		return nil
	end
	local out = table.clone(c)
	out.timeLeft = math.max(0, (tonumber(c.endsAt) or 0) - workspace:GetServerTimeNow())
	out.secondsLeft = math.ceil(out.timeLeft - 1e-6)
	return out
end

-- Controllers/Fight only: the clock of the fight that just started (nil for none).
function FightEvents.setClock(info: any?)
	clockInfo = info
end

function FightEvents.untilStrike(info: any): number
	return (tonumber(info and info.strikeAt) or 0) - workspace:GetServerTimeNow()
end

function FightEvents.progress(info: any): number
	local a, b = tonumber(info and info.windupAt), tonumber(info and info.strikeAt)
	if not a or not b or b <= a then
		return 1
	end
	return math.clamp((workspace:GetServerTimeNow() - a) / (b - a), 0, 1)
end

return FightEvents
