--!strict
-- Systems/Underdog: the UNDERDOG! callout, M7 part one (scripter C, W2, 2026-12-02). Spec requirements/roadmap/m7-spec.md 6.4; numbers
-- requirements/m7-numbers.md 1.5 (all OK); contract requirements/m7-contract.md sections 1, 4, 8. Evidence
-- team/verification/m7-goals-underdog-prompts.md.
--
-- Runs only while the flag UNDERDOG is on (Config.Features; off on Live until its release). Off: nothing is added to Fight.State and
-- nothing is announced; History still counts stats.underdogs silently (R0).
--
-- SERVER-JUDGED from the fight's snapshot at start: a WIN whose boss Power / player Power at fight start (f.ratio) is
-- Config.Data.HISTORY.UNDERDOG_RATIO (2) or more, not the giant, not the tutorial's fight. The rule is History.infoFrom(f).underdog, ONE
-- source for the callout and the saved counter. The client sends nothing for it.
--   * the winner: Fight.State (the win's send, through Fight.decorate) gains `underdog = floor(ratio x 10)` (always, no gap: the
--     personal one always plays);
--   * the server: Events.Announce { key = 'underdog', userId, creatureId, count = floor(ratio x 10) } to everyone, at most one per
--     player per PLAYER_GAP_S and one per server per SERVER_GAP_S; a callout inside either gap is DROPPED, never queued. Sent on the next
--     resumption cycle (task.defer), so the winner's own Fight.State goes first.
--   * analytics: the custom event Underdog (value = ratio x 10, band, homeZone), once per qualifying win.
-- Reward: none (no cash, no Power: nothing to farm).
--
-- Test hook UnderdogGap (config, number, Studio): seconds that replace BOTH gaps (0 for checks). Read only when it is listed in
-- TestHooks.HOOKS (scripter D adds it in W2); checks may call Underdog.setGapForTest instead.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local TestHooks = require(Shared.TestHooks)
local Fight = require(script.Parent.Fight)
local History = require(script.Parent.History)
local Analytics = require(script.Parent.Analytics)

local Underdog = {}

-- What checks read (bounded).
Underdog.stats = { judged = 0, qualified = 0, announced = 0, dropped = { player = 0, server = 0, noKey = 0 }, log = {} :: { any } }
local function logEvent(e: any)
	e.at = os.clock()
	table.insert(Underdog.stats.log, e)
	if #Underdog.stats.log > 100 then
		table.remove(Underdog.stats.log, 1)
	end
end

local lastByPlayer: { [number]: number } = {} -- userId -> os.clock() of their last server-wide banner (kept across a rejoin in this server)
local lastServer = -math.huge
local gapOverride: number? = nil

function Underdog.enabled(): boolean
	return Config.Features.on("UNDERDOG")
end

-- The two gaps (seconds): the Studio hook (or a check's override) replaces both.
local function gaps(): (number, number)
	if gapOverride ~= nil then
		return gapOverride, gapOverride
	end
	if TestHooks.HOOKS.UnderdogGap ~= nil then
		local v = TestHooks.get("UnderdogGap")
		if Net.isNumber(v, 0, 1e6) then
			return v, v
		end
	end
	return Config.Underdog.PLAYER_GAP_S, Config.Underdog.SERVER_GAP_S
end

-- Checks only: replace both gaps (nil restores Config) and forget who was announced.
function Underdog.setGapForTest(seconds: number?)
	gapOverride = seconds
end
function Underdog.resetForTest()
	table.clear(lastByPlayer)
	lastServer = -math.huge
end

-- The number sent: floor(ratio x RATIO_SENT_X), clamped to COUNT_MAX. Pure.
function Underdog.count(ratio: number): number
	local U = Config.Underdog
	return math.clamp(math.floor(ratio * U.RATIO_SENT_X), 0, U.COUNT_MAX)
end

-- Does this fight's end qualify (pure on the fight table; state must be 'win')? One source: History.infoFrom.
function Underdog.qualifies(f: any, state: string): boolean
	if state ~= "win" or type(f) ~= "table" then
		return false
	end
	if f.giant == true or f.creatureId == Ids.GIANT then
		return false -- the giant (always POWER_MULT x); History.infoFrom excludes it too
	end
	return History.infoFrom(f).underdog == true
end

-- May a server-wide banner go out for this player now? (Marks it as sent when it may.) Returns nil or the reason it was dropped.
local function gate(player: Player): string?
	local pGap, sGap = gaps()
	local t = os.clock()
	local last = lastByPlayer[player.UserId]
	if last ~= nil and t - last < pGap then
		return "player"
	end
	if t - lastServer < sGap then
		return "server"
	end
	lastByPlayer[player.UserId] = t
	lastServer = t
	return nil
end

local function announce(player: Player, f: any, count: number)
	if not table.find(Ids.EVENT_ANNOUNCES, "underdog") then
		-- the Ids line (scripter D, W2) has not landed: Events would refuse the key. Dropped, counted, said once in the output.
		Underdog.stats.dropped.noKey += 1
		if Underdog.stats.dropped.noKey == 1 then
			print("[HFB] Underdog: 'underdog' is not in Ids.EVENT_ANNOUNCES yet (scripter D's W2 line); server banner dropped")
		end
		return
	end
	local ok, err = pcall(function()
		local Events = require(script.Parent.Events) :: any
		Events.announceKey({ key = "underdog", userId = player.UserId, creatureId = f.creatureId, count = count })
	end)
	if ok then
		Underdog.stats.announced += 1
	else
		warn("[HFB] Underdog: announce failed: " .. tostring(err))
	end
end

-- Fight.decorate listener (runs before every Fight.State send; no yield).
local function onDecorate(player: Player, f: any, state: string, payload: any)
	if f == nil or state ~= "win" or not Underdog.enabled() then
		return
	end
	Underdog.stats.judged += 1
	if not Underdog.qualifies(f, state) then
		return
	end
	local ratio = if typeof(f.ratio) == "number" then f.ratio else 0
	local count = Underdog.count(ratio)
	payload.underdog = count
	Underdog.stats.qualified += 1
	local why = gate(player)
	logEvent({ userId = player.UserId, creatureId = f.creatureId, count = count, dropped = why })
	if why then
		Underdog.stats.dropped[why] += 1
	else
		task.defer(announce, player, f, count)
	end
	local zone = Ids.parseCreature(f.creatureId)
	Analytics.custom(player, "Underdog", count, { band = f.band, homeZone = zone or 0 })
end

-- Checks: the decorate listener itself, called with a fight table of their own (the real wiring is tested with one real win)
Underdog.decorateForTest = onDecorate

function Underdog.start()
	-- lastByPlayer is kept by user id for the server's life (a handful of numbers): leaving and rejoining does not reset the gap
	Fight.decorate(onDecorate)
end

return Underdog
