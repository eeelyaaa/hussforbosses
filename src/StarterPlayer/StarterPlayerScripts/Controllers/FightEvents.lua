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
local FightEvents = {}

FightEvents.NAMES = { "windup", "countered", "hit", "moved", "ended" }

local listeners: { [string]: { (any) -> () } } = {}
for _, n in ipairs(FightEvents.NAMES) do
	listeners[n] = {}
end
local currentInfo: any = nil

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
	elseif currentInfo ~= nil and (name ~= "windup") then
		currentInfo = nil
	end
	for _, fn in ipairs(table.clone(list)) do
		task.spawn(fn, info)
	end
end

function FightEvents.current(): any?
	return currentInfo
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
