--!strict
-- Systems/Training: the cash upgrade tracks walk, carry, focus, hearts, mult, cash, vault (F6/F7; D =
-- requirements/m3-feedback-design.md section 3). M3-F6-1+F7-1 (scripter), on the M3-FC-1 stub's contract
-- (m3-feedback-contract.md sections 0, 1, 4, 6). Punch Strength and Punch Speed stay Bag.BuyStrength / Bag.BuySpeed.
--
-- Buying, c2s Upgrades.Buy { track, expect? } (Net limits it to 5 calls a second). Refused in this order, nothing
-- changed, Upgrades.Result { track, ok = false, reason, level }:
--   'bad'       track is not one of Ids.UPGRADE_TRACKS_NEW, or expect is given and is not an int
--   'cap'       the track is at Config.Training.TRACKS[track].max
--   'included'  track 'carry' for a pet_zoom owner (carries at full run speed already; D 5.4)
--   'stale'     expect given and not the level the server has (a double tap buys once)
--   'fight'     in a fight (Config.Training.REFUSE_IN_FIGHT)
--   'carrying'  carrying anything: a fight boss, a picked-up boss, a crate boss (Config.Training.REFUSE_WHILE_CARRYING)
--   'cash'      cash < Config.Training.cost(track, level)
--   'save'      no profile, or the mutate was refused (nothing applied)
-- Accepted: ONE Session.mutate with the "Training" claim spends the cost (earned cash first: Session.ops.spendCash's
-- bought-cash rule) and raises the level. For 'cash' and 'vault' the same mutate first settles every placed pad at the
-- old income multiplier and the old pad cap, so a new rate or cap counts from now and never pays for time already past.
-- Then Boosts.refresh (the effect: every track works only through Boosts, provider "training"), Upgrades.Result ok,
-- Upgrades.State, and Base.refresh for 'cash' / 'vault' (the plot's income and capSeconds).
-- A second limiter counts ACCEPTED purchases: at most Config.Training.BUY_RATE a second per player (dropped silently,
-- counted in Training.stats.dropped, like Net's own limiter; checks call Training.buy directly, past Net).
--
-- REL-UPG-3 (live v841, the manager's wife: every buy answered "Cash pack prices were refreshed", full rows still selling): a 'stale' or
-- 'cap' refusal now also forces a whole Upgrades.State (the client had missed one), and Upgrades.State c2s {} asks for one (requestState).
-- Upgrades.State { levels, next, hidden, affordable } to the owner on join and whenever it changes (a buy, a rebirth,
-- cash moving past a price, a pass that hides 'carry'); only sent when the payload differs from the last one sent.
--   levels      every new track's level            next  the price of the next purchase (absent at the cap)
--   hidden      { carry = true } for a pet_zoom owner
--   affordable  any purchase, Strength and Speed included (Config.Bag prices), costs no more than cash now
-- Rebirth: Rebirth.onRebirth -> Session.mutate(player, Schema.rebirthReset, Session.claim("Training")) (every track
-- back to 1; TEAM CALL M3-FC-2-3). Runs inside Rebirth.request before its save starts, so the save carries it.
-- API: Training.level(player, track) -> number (1 when unknown; strength / speed read their M2 fields),
--      Training.buy(player, payload) -> reason? (the handler, check seam), Training.statePayload(player).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Analytics = require(script.Parent.Analytics) -- AN-1 (G14)
local Ids = require(Shared.Ids)
local Net = require(Shared.Net)
local Session = require(script.Parent.Parent.Data.Session)
local Schema = require(script.Parent.Parent.Data.Schema)
local Boosts = require(script.Parent.Boosts)
local Zones = require(script.Parent.Zones)
local Carry = require(script.Parent.Carry)
local Fight = require(script.Parent.Fight)
local Income = require(script.Parent.Income)
local Base = require(script.Parent.Base)
local Rebirth = require(script.Parent.Rebirth)

local Training = {}

Training.stats = {
	refused = {} :: { [string]: number },
	bought = {} :: { any }, -- { userId, track, level, cost, at } (last 100)
	dropped = 0,
	states = 0,
	resets = 0,
	requests = 0, -- REL-UPG-3: Upgrades.State requests answered
	requestsDropped = 0, -- ... and dropped by the cooldown
}

local CLAIM = Session.claim("Training")
local lastState: { [Player]: string } = {}
local lastRequest: { [Player]: number } = {} -- REL-UPG-3: the last answered Upgrades.State request (os.clock)

local function isNew(track: any): boolean
	return typeof(track) == "string" and table.find(Ids.UPGRADE_TRACKS_NEW, track) ~= nil
end

function Training.level(player: Player, track: string): number
	local p = Session.get(player) :: any
	if not p then
		return 1
	end
	if track == "strength" then
		return p.strengthLevel or 1
	elseif track == "speed" then
		return p.speedLevel or 1
	end
	local u = p.upgrades
	local v = type(u) == "table" and u[track] or nil
	return if typeof(v) == "number" then v else 1
end

-- 'carry' is not shown or sold to a pet_zoom owner (D 5.4).
local function hiddenFor(player: Player): { [string]: boolean }
	if Boosts.ownsPet(player, "pet_zoom") then
		return { carry = true }
	end
	return {}
end

function Training.statePayload(player: Player): any
	local p = Session.get(player) :: any
	local levels, nextCost = {}, {}
	local hidden = hiddenFor(player)
	local cash = if p then p.cash else 0
	local affordable = false
	for _, t in ipairs(Ids.UPGRADE_TRACKS_NEW) do
		local lv = Training.level(player, t)
		levels[t] = lv
		local c = Config.Training.cost(t, lv)
		if c then
			nextCost[t] = c
			if not hidden[t] and c <= cash then
				affordable = true
			end
		end
	end
	if p then
		local cs = Config.Bag.nextStrengthCost(p.strengthLevel)
		local cp = Config.Bag.nextSpeedCost(p.speedLevel)
		if (cs and cs <= cash) or (cp and cp <= cash) then
			affordable = true
		end
	end
	return { levels = levels, next = nextCost, hidden = hidden, affordable = affordable }
end

local function stateKey(s: any): string
	local parts = {}
	for _, t in ipairs(Ids.UPGRADE_TRACKS_NEW) do
		table.insert(parts, ("%s=%s/%s/%s"):format(t, tostring(s.levels[t]), tostring(s.next[t]), tostring(s.hidden[t] == true)))
	end
	table.insert(parts, tostring(s.affordable))
	return table.concat(parts, ";")
end

-- Sends Upgrades.State when it differs from the last one sent to this player (force: send anyway, the join).
function Training.sendState(player: Player, force: boolean?)
	if player.Parent ~= Players or not Session.get(player) then
		return
	end
	local s = Training.statePayload(player)
	local k = stateKey(s)
	if not force and lastState[player] == k then
		return
	end
	lastState[player] = k
	Training.stats.states += 1
	Net.fire("Upgrades", "State", player, s)
end

-- REL-UPG-3: the Upgrades.State request (the panel opened with no State). Returns true when it answered.
function Training.requestState(player: Player): boolean
	if player.Parent ~= Players or not Session.get(player) then
		return false
	end
	local cd = (Config :: any).Ready and (Config :: any).Ready.UPGRADES_REQUEST_COOLDOWN_S or 2
	local last = lastRequest[player]
	if last and os.clock() - last < cd then
		Training.stats.requestsDropped += 1
		return false
	end
	lastRequest[player] = os.clock()
	Training.stats.requests += 1
	Training.sendState(player, true)
	local okB, Bag = pcall(require, script.Parent.Bag)
	if okB and type(Bag) == "table" and type(Bag.sendState) == "function" then
		Bag.sendState(player)
	end
	return true
end

local function answer(player: Player, track: any, reason: string?, level: number?): string?
	if reason then
		Training.stats.refused[reason] = (Training.stats.refused[reason] or 0) + 1
	end
	if player.Parent == Players then
		Net.fire("Upgrades", "Result", player, {
			track = if typeof(track) == "string" and #track <= 40 then track else "",
			ok = reason == nil,
			reason = reason,
			level = level,
		})
	end
	return reason
end

-- The Upgrades.Buy handler after Net's limiter (and the checks' entry point). Returns nil or the refusal reason.
function Training.buy(player: Player, payload: any): string?
	if type(payload) ~= "table" then
		return answer(player, nil, "bad")
	end
	local track, expect = payload.track, payload.expect
	if not isNew(track) or (expect ~= nil and not Net.isInt(expect, 1, 1000)) then
		return answer(player, track, "bad")
	end
	local p = Session.get(player) :: any
	if not p then
		return answer(player, track, "save")
	end
	local level = Training.level(player, track)
	local cost = Config.Training.cost(track, level)
	if level >= Config.Training.TRACKS[track].max or cost == nil then
		answer(player, track, "cap", level)
		Training.sendState(player, true) -- REL-UPG-3: the client thought it could buy: its levels are stale, send them again
		return "cap"
	end
	if hiddenFor(player)[track] then
		return answer(player, track, "included", level)
	end
	if expect ~= nil and expect ~= level then
		answer(player, track, "stale", level)
		Training.sendState(player, true) -- REL-UPG-3: the client's level table is behind (a missed State): the whole State again
		return "stale"
	end
	if Config.Training.REFUSE_IN_FIGHT and Fight.get(player) ~= nil then
		return answer(player, track, "fight", level)
	end
	local okCarrying = type(Config.Training.WHILE_CARRYING_OK) == "table" and Config.Training.WHILE_CARRYING_OK[track] == true -- REL-UPG-1
	if Config.Training.REFUSE_WHILE_CARRYING and not okCarrying and (Carry.get(player) ~= nil or p.carry ~= nil) then
		return answer(player, track, "carrying", level)
	end
	if not (p.cash >= cost) then
		return answer(player, track, "cash", level)
	end
	if not Net.rateOk(player, "Training.accepted", Config.Training.BUY_RATE) then
		Training.stats.dropped += 1
		return "rate" -- silent, as Net's limiter: no Result
	end
	-- no yield from the first check to the mutate (the profile read above is the one the mutate starts from)
	local settle = track == "cash" or track == "vault"
	local now = Zones.now()
	local mult = if settle then Income.mult(player, p) else 1 -- the old multiplier and cap: Boosts reads the live profile
	local cap = if settle then Income.capSeconds(player) else 0
	local newLevel = level + 1
	local short = false
	local ok = Session.mutate(player, function(q: any)
		if q.upgrades[track] ~= level then
			error("level moved") -- nothing applied
		end
		if not Session.ops.spendCash(q, cost) then
			short = true
			error("cash") -- nothing applied
		end
		if settle then
			for _, b in ipairs(q.bosses) do
				Income.settleOp(q, b, now, mult, cap)
			end
		end
		q.upgrades[track] = newLevel
	end, CLAIM)
	if not ok then
		return answer(player, track, if short then "cash" else "save", level)
	end
	table.insert(Training.stats.bought, { userId = player.UserId, track = track, level = newLevel, cost = cost, at = now })
	if #Training.stats.bought > 100 then
		table.remove(Training.stats.bought, 1)
	end
	Boosts.refresh(player)
	Analytics.upgradeBought(player, Config.Analytics.TRACK_SKU[track], cost) -- AN-1: sink + Upgrade.Bought
	answer(player, track, nil, newLevel)
	-- M5 G2 (M5-T-1 P3): onboarding step 16 (Funnel keeps it once, enrolled only); lazy: Funnel is a leaf of Session
	local okF, Funnel = pcall(require, script.Parent.Funnel)
	if okF and type(Funnel) == "table" then
		Funnel.mark(player, "FirstTrackUpgradeBought")
	end
	Training.sendState(player)
	if settle then
		Base.refresh(player)
	end
	return nil
end

-- Rebirth: every new track back to level 1 with the claim (Config.Rebirth.RESET names "upgrades"; Rebirth.op is a plain
-- mutate and cannot write a protected key).
function Training.rebirthReset(player: Player): boolean
	local ok = Session.mutate(player, Schema.rebirthReset, CLAIM)
	if ok then
		Training.stats.resets += 1
		Boosts.refresh(player)
		Training.sendState(player)
	else
		warn(("[HFB] Training: the rebirth reset of the upgrades was refused for %d"):format(player.UserId))
	end
	return ok
end

local started = false
function Training.start()
	if started then
		return
	end
	started = true
	-- The effect: one provider, each new track adds to its Boosts key (Config.Training.TRACKS[t].boostKey).
	Boosts.register("training", function(_player: Player, p: any)
		local u = p and p.upgrades
		if type(u) ~= "table" then
			return nil
		end
		local out = {}
		for _, t in ipairs(Ids.UPGRADE_TRACKS_NEW) do
			local key = Config.Training.TRACKS[t].boostKey
			local lv = u[t]
			if key and typeof(lv) == "number" then
				local add = Config.Training.boostAdd(t, lv)
				if add ~= 0 then
					local o = out[key] or { add = 0 }
					o.add += add
					out[key] = o
				end
			end
		end
		return out
	end)
	Net.onServerEvent("Upgrades", "Buy", function(player, payload)
		Training.buy(player, payload)
	end)
	-- REL-UPG-3: Upgrades.State c2s {} = "I have no State": a forced State and Bag.State (the panel's Strength and Speed rows), at most one
	-- answer per Config.Ready.UPGRADES_REQUEST_COOLDOWN_S per player (Net's limiter is 1/s on top). Nothing in the payload is read.
	Net.onServerEvent("Upgrades", "State", function(player, _payload)
		Training.requestState(player)
	end)
	Rebirth.onRebirth(function(player, _info)
		Training.rebirthReset(player)
	end)
	Session.onJoin(function(player)
		Boosts.refresh(player)
		Training.sendState(player, true)
	end)
	-- affordable follows cash; levels follow upgrades, strength and speed (Bag), a wipe or a reload
	Session.onChanged(function(player, key, _value)
		if key == "cash" or key == "upgrades" or key == "strengthLevel" or key == "speedLevel" then
			Training.sendState(player)
		end
	end)
	-- a pass change (pet_zoom hides carry) re-publishes the boosts
	Boosts.onChanged(function(player)
		Training.sendState(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastState[player] = nil
		lastRequest[player] = nil
	end)
end

return Training
