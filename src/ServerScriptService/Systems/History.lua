--!strict
-- Systems/History (M7-R0, save v6; team/verification/m7-r0-save-v6.md; TEAM CALL M7-R0-4): the silent history, started at release
-- so nothing is lost before M8 and M9 read it (roadmap section 4: "worth starting silently"). It sends nothing to the client,
-- adds no remote and never writes to the DataStore itself: every change is a Session.mutate with the "History" claim, written by
-- the profile's next save (autosave, leave, shutdown) in its one UpdateAsync.
--   book.beaten[creatureId] = { first = unix of the first win, n = wins, r = best boss/player Power ratio of a win (2 decimals) }
--   (NOT what the Book shows as found: that is book.captured, a boss placed in the base, written by Data/Schema.track.)
--   stats (Schema.STATS): at a fight's end: counters (the fight's countered attacks, any result), and on a win: wins, titans
--   (variant 'titan'), underdogs (ratio >= Config.Data.HISTORY.UNDERDOG_RATIO, not a tutorial fight, not the giant);
--   batched (one mutate every Config.Data.HISTORY.FLUSH_S and on leave, before the final write): perfects (a hand-judged PERFECT
--   release, bag or fight; Systems/Punch calls History.perfect) and carries (a boss carried home from a fight and placed).
--   powerBest is not here: Data/Schema.track raises it inside every mutate.
-- Pure parts for checks: History.applyFight(q, creatureId, state, info, now), History.applyCounts(q, counts).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Session = require(script.Parent.Parent.Data.Session)
local Schema = require(script.Parent.Parent.Data.Schema)

local History = {}

History.stats = { wins = 0, refused = 0, flushes = 0 }

local pending: { [any]: { [string]: number } } = {}

local GIANT = "sp_giant" -- m7-spec 6.4: the giant's wins are never underdog wins (it is always POWER_MULT x)

local function round2(x: number): number
	if x ~= x or x < 0 then
		return 0
	end
	return math.min(1e6, math.floor(x * 100 + 0.5) / 100)
end

-- What a fight's end means for the history (from Systems/Fight's FightT; pure).
function History.infoFrom(f: any): { [string]: any }
	local ratio = if type(f.ratio) == "number" then f.ratio else 0
	local tutorial = f.endsAt == nil -- M5-GD-11: only the tutorial fight has no clock
	return {
		counters = if type(f.counters) == "number" then f.counters else 0,
		titan = f.variant == "titan",
		ratio = ratio,
		underdog = not tutorial and f.creatureId ~= GIANT and ratio >= Config.Data.HISTORY.UNDERDOG_RATIO,
	}
end

-- Pure: one fight's end on a profile-shaped table (stats and book must be the v6 shapes).
function History.applyFight(q: any, creatureId: string, state: string, info: { [string]: any }, now: number)
	local s = q.stats
	local c = info.counters
	if type(c) == "number" and c > 0 and c % 1 == 0 then
		s.counters += c
	end
	if state ~= "win" then
		return
	end
	s.wins += 1
	if info.titan then
		s.titans += 1
	end
	if info.underdog then
		s.underdogs += 1
	end
	if Schema.isCreature(creatureId) then
		local r = round2(if type(info.ratio) == "number" then info.ratio else 0)
		local e = q.book.beaten[creatureId]
		if e == nil then
			q.book.beaten[creatureId] = { first = math.max(0, math.floor(now)), n = 1, r = r }
		else
			e.n += 1
			if r > (e.r or 0) then
				e.r = r
			end
		end
	end
end

-- Pure: batched counters on a profile-shaped table.
function History.applyCounts(q: any, counts: { [string]: number })
	for k, n in pairs(counts) do
		if type(q.stats[k]) == "number" and type(n) == "number" and n > 0 and n % 1 == 0 then
			q.stats[k] += n
		end
	end
end

local function token(): any
	return Session.claim("History")
end

-- A fight ended (Fight.onEnd). One mutate; nothing when the player has no profile (left, loading).
function History.onFightEnd(player: any, f: any, state: string): boolean
	if not Session.get(player) or type(f) ~= "table" or type(f.creatureId) ~= "string" then
		return false
	end
	local info = History.infoFrom(f)
	if state ~= "win" and info.counters <= 0 then
		return false
	end
	local ok = Session.mutate(player, function(q)
		History.applyFight(q, f.creatureId, state, info, os.time())
	end, token())
	if ok and state == "win" then
		History.stats.wins += 1
	elseif not ok then
		History.stats.refused += 1
	end
	return ok
end

-- Batched counters (no mutate until the next flush).
function History.add(player: any, key: string, n: number?)
	local d = pending[player]
	if not d then
		d = {}
		pending[player] = d
	end
	d[key] = (d[key] or 0) + (n or 1)
end
function History.perfect(player: any)
	History.add(player, "perfects", 1)
end
function History.pending(player: any): { [string]: number }?
	return pending[player]
end

-- Folds the batched counters into the profile in one mutate. Returns whether anything was written to the profile.
function History.flush(player: any): boolean
	local d = pending[player]
	pending[player] = nil
	if not d or next(d) == nil then
		return false
	end
	if not Session.get(player) then
		return false
	end
	local ok = Session.mutate(player, function(q)
		History.applyCounts(q, d)
	end, token())
	if ok then
		History.stats.flushes += 1
	else
		History.stats.refused += 1
	end
	return ok
end

local started = false
function History.start()
	if started then
		return
	end
	started = true
	local Fight = require(script.Parent.Fight) :: any
	local Carry = require(script.Parent.Carry) :: any
	Fight.onEnd(function(player: Player, f: any, state: string)
		History.onFightEnd(player, f, state)
	end)
	Carry.onChanged(function(player: Player, state: string, c: any)
		if state == "placed" and type(c) == "table" and c.origin == "fight" then
			History.add(player, "carries", 1)
		end
	end)
	-- the leave path runs the onLeaving fns before its final write: the batch lands in that write
	Session.onLeaving(function(player: Player)
		History.flush(player)
	end)
	task.spawn(function()
		while true do
			task.wait(Config.Data.HISTORY.FLUSH_S)
			for player in pairs(pending) do
				if Session.get(player) then
					History.flush(player)
				elseif typeof(player) ~= "Instance" or player.Parent ~= Players then
					pending[player] = nil -- gone with no profile: nothing to write
				end
			end
		end
	end)
end

return History
