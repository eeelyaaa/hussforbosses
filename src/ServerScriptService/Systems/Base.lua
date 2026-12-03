--!strict
-- Systems/Base: the plot's spots, place, pick up, swap, sell, the delivery crate, and the plot's state for every
-- client (brief system 7; m2-contract.md C "Base", C2, D with [M2-02 M5, M8]).
--
-- Spots: 1..10 always; 11..15 one per rebirth (up to 5); 16 and 17 with the Extra Spots pass (Bag.owns, cached).
-- Duplicates are allowed (each copy its own uid and level). Every boss op is ONE Session.mutate; refused requests
-- change nothing and answer Base.Result { action, ok = false, reason } with a reason from Net's list.
--
-- Where a boss's pad cash goes (TEAM CALL M2-11-2): the save keeps pad cash per boss (padCash), not per spot, so when
-- a boss leaves its spot for good (placed on another spot, swapped out, sold) the cash on its old pad is collected for
-- the owner in the same mutate (Base.Collected is sent, as for a walk-over). While a picked-up boss is carried it stays
-- on its spot in the save, its pad keeps its cash and can be collected, and it does not fill.
--
-- c2s: Base.Place { spotIndex }, PickUp { spotIndex }, Swap { spotIndex }, Sell {}, TakeCrate { uid }.
-- s2c: Base.State (all players) { plotId, ownerUserId, spotsCap, crateCount, rebirthSpots, extraSpots, unlocked,
--        spots, carrySell? } where spots and unlocked are DENSE arrays 1..17 (TEAM CALL M1-11g); an empty spot is `false`, a
--        filled one { uid, creatureId, level, income, stamp, padCash, capSeconds, bought, carried, nextCost, sell }
--        (M6-SEC: nextCost prices the special at Income.upgradeZone; sell and carrySell = Base.sellValue, no timed boosts;
--        M6-ORC-ROO: the special's spot adds levelCap, capped, capZone from Config.Upgrades.specialLevelCap(zonesBeaten));
--      Base.Crate (owner) { items }; Base.Result (caller); Profile.Notice spotsFull / spotsFullOffer.
-- Hook GrantBoss (state, Studio): '<creatureId>[,to=head|crate|<spot>][,level=n][,uid=..][,bought=..,buyer=..]'.
-- M7 CARRY_STACK (scripter E, W2; requirements/m7-carry-stack.md 2.5): with a stack on the head, Place, Swap and the carried Sell act on
-- the TOP boss only (one by one; the next one down becomes the top); PickUp and TakeCrate are allowed while the stack holds fewer than
-- Carry.limit (a second spot boss is refused, TEAM CALL M7-CS-1; TakeCrate needs a free spot for every boss on the head that has none);
-- Swap may not take a spot whose boss is itself on the head; DROP drops the whole stack (BossDropped once per boss); the Trip funnel
-- ends (BossPlaced) only when the stack is empty after the place. Swap keeps its meaning (the spot's boss is SOLD, TEAM CALL M7-CS-2).
-- Flag off: the limit is 1 and every rule here is exactly the old one.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local TestHooks = require(Shared.TestHooks)
local Session = require(script.Parent.Parent.Data.Session)
local Zones = require(script.Parent.Zones)
local Bag = require(script.Parent.Bag)
local Carry = require(script.Parent.Carry)
local Income = require(script.Parent.Income)
local Funnel = require(script.Parent.Funnel)
local Analytics = require(script.Parent.Analytics) -- M5-T-1: tutorial_pad_cash (the first pad's welcome cash)

local Base = {}

Base.stats = { refused = {} :: { [string]: number }, placed = {} :: { any }, results = {} :: { any } }

-- Internal reasons (kept for the checks; M1 names) -> the reason the client sees (Net: Base.Result).
local CLIENT_REASON = {
	bad = "state", state = "state", notCarrying = "state", taken = "spot", spot = "spot", plot = "notYours",
	notYours = "notYours", range = "range", full = "full",
}

local function result(player: Player, action: string, reason: string?, spotIndex: number?, amount: number?): string?
	if reason then
		Base.stats.refused[reason] = (Base.stats.refused[reason] or 0) + 1
	end
	local r = { action = action, ok = reason == nil, reason = reason and (CLIENT_REASON[reason] or "state"), spotIndex = spotIndex, amount = amount }
	table.insert(Base.stats.results, { userId = player.UserId, action = action, ok = r.ok, reason = reason, spotIndex = spotIndex, amount = amount })
	if #Base.stats.results > 200 then
		table.remove(Base.stats.results, 1)
	end
	if player.Parent == Players then
		Net.get("Base", "Result"):FireClient(player, r)
	end
	return reason
end

-- ------------------------------------------------------------------------------------------------ plots and spots
local function plots(): { Model }
	local out = {}
	local root = workspace:FindFirstChild("Plots")
	if root then
		for _, m in ipairs(root:GetChildren()) do
			if m:IsA("Model") and typeof(m:GetAttribute("PlotId")) == "number" then
				table.insert(out, m)
			end
		end
	end
	return out
end

local function ownerOf(plot: Model): Player?
	local uid = plot:GetAttribute("OwnerUserId")
	if typeof(uid) ~= "number" or uid == 0 then
		return nil
	end
	return Players:GetPlayerByUserId(uid)
end

function Base.spotPart(plot: Model, i: number): BasePart?
	local s = plot:FindFirstChild("Spot_" .. i)
	if s and s:IsA("BasePart") and s:GetAttribute("SpotIndex") == i then
		return s
	end
	return nil
end

-- Which spots the player has: a dense array 1..17 of booleans, and how many.
function Base.unlocked(player: Player, p: any?): ({ boolean }, number)
	local prof = p or Session.get(player)
	local out = table.create(Config.Base.MAX_SPOTS, false) :: { boolean }
	local n = 0
	for i = 1, Config.Base.SPOTS_AT_START do
		out[i] = true
		n += 1
	end
	local r = if prof then math.clamp(prof.rebirths or 0, 0, Config.Base.REBIRTH_SPOTS) else 0
	for i = 1, r do
		out[Config.Base.SPOTS_AT_START + i] = true
		n += 1
	end
	if Bag.owns(player, Config.Base.EXTRA_PASS) then
		for _, i in ipairs(Config.Base.EXTRA_SPOTS) do
			out[i] = true
			n += 1
		end
	end
	return out, n
end

function Base.bossAt(p: any, spotIndex: number): (any, number?)
	for k, b in ipairs(p.bosses) do
		if b.spot == spotIndex then
			return b, k
		end
	end
	return nil, nil
end

local function byUid(list: { any }, uid: string): (any, number?)
	for k, b in ipairs(list) do
		if b.uid == uid then
			return b, k
		end
	end
	return nil, nil
end

-- M7 CARRY_STACK: how many unlocked spots are free (the carried picked-up boss's own spot counts as free).
function Base.freeSpotCount(player: Player, p: any): number
	local unlocked = Base.unlocked(player, p)
	local carriedUid = p.carry and p.carry.origin == "spot" and p.carry.uid
	local n = 0
	for i = 1, Config.Base.MAX_SPOTS do
		if unlocked[i] then
			local b = Base.bossAt(p, i)
			if not b or b.uid == carriedUid then
				n += 1
			end
		end
	end
	return n
end

-- M7 CARRY_STACK: how many bosses on the head would each need a spot of their own (every carried boss but a picked-up one, whose own
-- spot is counted free above). 0 with nothing carried.
function Base.carriedNeedingSpots(player: Player): number
	if not Carry.isCarrying(player) then
		return 0
	end
	local n = 0
	for _, e in ipairs(Carry.stack(player)) do
		if e.origin ~= "spot" then
			n += 1
		end
	end
	return n
end

-- A free unlocked spot for this player (the carried picked-up boss's own spot counts as free), or nil.
function Base.freeSpot(player: Player, p: any): number?
	local unlocked = Base.unlocked(player, p)
	local carriedUid = p.carry and p.carry.origin == "spot" and p.carry.uid
	for i = 1, Config.Base.MAX_SPOTS do
		if unlocked[i] then
			local b = Base.bossAt(p, i)
			if not b or b.uid == carriedUid then
				return i
			end
		end
	end
	return nil
end

local function inRange(player: Player, part: BasePart): boolean
	local r = Bag.root(player)
	if not r then
		return false
	end
	local d = r.Position - part.Position
	return Vector3.new(d.X, 0, d.Z).Magnitude <= Config.Base.PLACE_RANGE and math.abs(d.Y) <= Config.Base.PLACE_HEIGHT
end

local function ownPlot(player: Player): Model?
	local plot = Session.plot(player)
	if plot and plot:GetAttribute("OwnerUserId") == player.UserId then
		return plot
	end
	return nil
end

-- ------------------------------------------------------------------------------------------------ state payloads
function Base.payload(plot: Model): any
	local owner = ownerOf(plot)
	local p = owner and Session.get(owner)
	local spots = table.create(Config.Base.MAX_SPOTS, false) :: { any }
	local unlocked = table.create(Config.Base.MAX_SPOTS, false) :: { boolean }
	local cap, crateCount, rebirthSpots, extra = 0, 0, 0, false
	local carrySell: number? = nil
	if owner and p then
		unlocked, cap = Base.unlocked(owner, p)
		crateCount = #p.crate
		rebirthSpots = math.clamp(p.rebirths or 0, 0, Config.Base.REBIRTH_SPOTS)
		extra = Bag.owns(owner, Config.Base.EXTRA_PASS)
		local mult = Income.mult(owner, p)
		local carriedUid = p.carry and p.carry.origin == "spot" and p.carry.uid
		local priceZone = Income.upgradeZone(p) -- M6-SEC H1: the special's upgrade price zone, max(B, highest zone beaten)
		local c = Carry.get(owner)
		if c and c.state == "carrying" and type(c.creatureId) == "string" then
			carrySell = Base.sellValue(owner, p, c.creatureId, c.level or 1, c.variant) -- M6-SEC M1: what a carried sale pays now
		end
		for _, b in ipairs(p.bosses) do
			if b.spot >= 1 and b.spot <= Config.Base.MAX_SPOTS then
				local base = Income.baseOf(b.creatureId, priceZone) or 0 -- M6-SEC H1 (was Income.baseFor, the special at B)
				spots[b.spot] = {
					uid = b.uid,
					creatureId = b.creatureId,
					level = b.level,
					income = Income.rate(p, b, mult),
					stamp = b.padStamp,
					padCash = b.padCash,
					capSeconds = Income.capSeconds(owner), -- M3-F6-1: the owner's pad cap (Pad Vault, pet_vault)
					bought = if b.bought then b.bought.source else false,
					variant = b.variant, -- M4-F10-1 ('titan')
					carried = b.uid == carriedUid,
					nextCost = Config.Upgrades.COST(base, b.level),
					sell = Base.sellValue(owner, p, b.creatureId, b.level, b.variant), -- M6-SEC M1: the panel's SELL shows this
				}
				if Ids.isSpecial(b.creatureId) then
					-- TEAM CALL M6-ORC-ROO: the special's level cap by the highest zone ever beaten, sent so the panel never works it out
					local lcap, capZone = Config.Upgrades.specialCapShown(p.zonesBeaten, b.level) -- scripter B's line (M7 W1): the shown cap never below the special's own level
					local spotT = spots[b.spot] :: any
					spotT.levelCap = lcap
					spotT.capped = b.level >= lcap and b.level < Config.Upgrades.LEVEL_CAP
					spotT.capZone = capZone
					-- M7 (contract 1, Base.State): stars on a special spot, only when it has any (stars > 0 exist only while GIANT or
					-- DAY7_ROTATION is on, so the M6 payload is unchanged with both off)
					local stars = Income.starsOf(p, b.creatureId)
					if stars > 0 then
						spotT.stars = stars
					end
				end
			end
		end
	end
	return {
		plotId = plot:GetAttribute("PlotId"),
		ownerUserId = if owner then owner.UserId else 0,
		spotsCap = cap,
		crateCount = crateCount,
		rebirthSpots = rebirthSpots,
		extraSpots = extra,
		unlocked = unlocked,
		spots = spots,
		carrySell = carrySell, -- M6-SEC M1: the owner's carried boss's sale value now (nil when not carrying)
	}
end

local function setGlow(plot: Model)
	local owner = ownerOf(plot)
	local p = owner and Session.get(owner)
	local c = owner and Carry.get(owner)
	local carrying = c ~= nil and c.state == "carrying"
	local unlocked = if owner and p then (Base.unlocked(owner, p)) else table.create(Config.Base.MAX_SPOTS, false)
	for i = 1, Config.Base.MAX_SPOTS do
		local s = Base.spotPart(plot, i)
		if s then
			local b = p and Base.bossAt(p, i)
			local glow = carrying and unlocked[i] and (b == nil or b.uid == (c :: any).uid)
			if s:GetAttribute("Glow") ~= glow then
				s:SetAttribute("Glow", glow)
			end
			if s:GetAttribute("Unlocked") ~= unlocked[i] then
				s:SetAttribute("Unlocked", unlocked[i])
			end
		end
	end
end

function Base.broadcast(plot: Model)
	setGlow(plot)
	Net.get("Base", "State"):FireAllClients(Base.payload(plot))
end

local dirty: { [Model]: boolean } = {}
local function markDirty(plot: Model?)
	if not plot or dirty[plot] then
		return
	end
	dirty[plot] = true
	task.defer(function()
		dirty[plot] = nil
		if plot.Parent then
			Base.broadcast(plot)
		end
	end)
end

function Base.sendCrate(player: Player)
	local p = Session.get(player)
	if not p or player.Parent ~= Players then
		return
	end
	local items = {}
	for _, b in ipairs(p.crate) do
		table.insert(items, { uid = b.uid, creatureId = b.creatureId, level = b.level, bought = if b.bought then b.bought.source else false, variant = b.variant })
	end
	Net.get("Base", "Crate"):FireClient(player, { items = items })
end

-- Re-sends the player's plot and crate (Systems/Passes calls it after a pass purchase changes the spots).
function Base.refresh(player: Player)
	markDirty(Session.plot(player))
	Base.sendCrate(player)
end

-- ------------------------------------------------------------------------------------------------ pure ops
-- Takes a boss's pad cash (settled) for its owner inside a mutate; adds { spot, amount } to `collected`.
local function takePad(q: any, b: any, now: number, mult: number, collected: { any })
	local amount = Income.settleOp(q, b, now, mult)
	b.padCash = 0
	if amount > 0 then
		Session.ops.addCash(q, amount, false)
		table.insert(collected, { spot = b.spot, amount = amount })
	end
end

-- The carried boss goes onto spot `spotIndex` (inside a mutate). Errors when the profile does not hold what the
-- carry says (the mutate then applies nothing).
local function placeOp(q: any, c: any, spotIndex: number, now: number, mult: number, collected: { any })
	if c.origin == "fight" then
		table.insert(q.bosses, { uid = c.uid, creatureId = c.creatureId, level = c.level, spot = spotIndex, padCash = 0, padStamp = now, variant = c.variant }) -- M4-F10-1: variant saved
	elseif c.origin == "crate" then
		local e, k = byUid(q.crate, c.uid)
		assert(e and k, "crate boss missing")
		table.remove(q.crate, k)
		table.insert(q.bosses, { uid = e.uid, creatureId = e.creatureId, level = e.level, spot = spotIndex, padCash = 0, padStamp = now, bought = e.bought, variant = e.variant })
	elseif c.origin == "spot" then
		local b = byUid(q.bosses, c.uid)
		assert(b, "picked-up boss missing")
		if b.spot ~= spotIndex then
			takePad(q, b, now, mult, collected)
			b.spot = spotIndex
			b.padCash = 0
			b.padStamp = now
		else
			b.padStamp = math.max(b.padStamp, now)
		end
	else
		error("origin " .. tostring(c.origin) .. " is not placed by Base")
	end
	table.sort(q.bosses, function(x, y)
		return x.spot < y.spot
	end)
end

local function markPlaced(player: Player, creatureId: string)
	Funnel.mark(player, "FirstBossPlaced")
	if Carry.count(player) == 0 then
		Analytics.trip(player, "BossPlaced") -- AN-1; M7 CARRY_STACK: the Trip ends when the stack is empty (called after Carry.take)
	end
	local zone = Ids.parseCreature(creatureId)
	if zone == 2 then
		Funnel.mark(player, "Zone2BossPlaced")
	elseif zone == 3 then
		Funnel.mark(player, "Zone3BossPlaced") -- M5 G2 (M5-T-1 P3)
	end
end

local function sendCollected(player: Player, collected: { any })
	for _, e in ipairs(collected) do
		Income.collected(player, e.spot, e.amount)
	end
end

-- Sale value of a boss: 20 x its income per second now (level, rebirth, the 2x Cash pass and the other passes, M4-F10-1: a
-- Titan's x5), never 0 for a carried one. M6-D7-1: the special's income at the owner's B now (Income.bestZone; specials never
-- count in B). M6-SEC M1 (TEAM CALL M6-SEC-2): the timed boosts (daily / group / invite 2x Cash) do NOT count:
-- Income.multNoTimed, as m6-design.md says ("rebirth and passes"); Base.State's `sell` / `carrySell` carry this same value.
function Base.sellValue(player: Player, p: any, creatureId: string, level: number, variant: string?): number
	-- M7 (scripter A, W1): a special's stars count in its sale value (20 s of its income, as every boss)
	local stars = if Ids.isSpecial(creatureId) then Income.starsOf(p, creatureId) else nil
	return Config.Base.SELL_MULT * Income.perSecond(creatureId, level, variant, Income.bestZone(p), stars) * Income.multNoTimed(player, p)
end

-- ------------------------------------------------------------------------------------------------ requests
-- Each returns nil on success or the internal refusal reason.

local FightSys = require(script.Parent.Fight) -- (Carry already requires Fight; Fight requires neither Carry nor Base; moved up for inFight)

-- M7 security H1 (W2 merge): a fight (or a loss's knockdown) holds the player; nothing is placed, swapped, sold, picked up or taken from
-- the crate meanwhile (as tryDrop). Before M7 a carrier could not be in a fight at all; CARRY_STACK makes it normal.
local function inFight(player: Player): boolean
	if FightSys.get(player) ~= nil then
		return true
	end
	local f = (FightSys :: any).isFrozen
	return type(f) == "function" and f(player) == true
end

function Base.tryPlace(player: Player, spotIndex: any): string?
	if not Net.isInt(spotIndex, 1, Config.Base.MAX_SPOTS) then
		return result(player, "place", "bad")
	end
	local p = Session.get(player)
	if not p then
		return result(player, "place", "state", spotIndex)
	end
	if inFight(player) then
		return result(player, "place", "fight", spotIndex)
	end
	local c = Carry.get(player)
	if not c or c.state ~= "carrying" then
		return result(player, "place", "notCarrying", spotIndex)
	end
	local plot = ownPlot(player)
	if not plot then
		return result(player, "place", "plot", spotIndex)
	end
	local unlocked = Base.unlocked(player, p)
	if not unlocked[spotIndex] then
		return result(player, "place", "bad", spotIndex)
	end
	local part = Base.spotPart(plot, spotIndex)
	if not part then
		return result(player, "place", "spot", spotIndex)
	end
	local occ = Base.bossAt(p, spotIndex)
	if occ and occ.uid ~= c.uid then
		return result(player, "place", "taken", spotIndex)
	end
	if not inRange(player, part) then
		return result(player, "place", "range", spotIndex)
	end
	local now = Zones.now()
	local mult = Income.mult(player, p)
	local collected = {}
	table.insert(Base.stats.placed, { userId = player.UserId, spotIndex = spotIndex, uid = c.uid, creatureId = c.creatureId, origin = c.origin, at = now })
	local cc = table.clone(c)
	-- M5-T-1 (D 8 T9): the first boss ever placed (a new boss: from a fight or the crate) starts with
	-- Config.Tutorial.PAD_WELCOME_CASH on its pad, once per account (welcomePadCash, claim "Tutorial", same mutate)
	-- PACE-3 section 6 (2026-12-02, the integration gate): the welcome covers ANY first boss's T11 upgrade plus T12's Strength level 2:
	-- max(PAD_WELCOME_CASH, COST(the boss's base, 1) + STRENGTH_COST[2]). Only for a zone 1 boss (the tutorial's zone; a z1_t6 tops out
	-- at $1,950), so a first boss from the crate or a later zone never mints more than PAD_WELCOME_CASH.
	local welcomeAmount = Config.Tutorial.PAD_WELCOME_CASH
	if type(cc.creatureId) == "string" and cc.creatureId:sub(1, 3) == "z1_" then
		local base = Income.baseOf(cc.creatureId)
		local up = typeof(base) == "number" and Config.Upgrades.COST(base, 1) or nil
		local str2 = Config.Bag.STRENGTH_COST[2]
		if typeof(up) == "number" and typeof(str2) == "number" then
			welcomeAmount = math.max(welcomeAmount, up + str2)
		end
	end
	local welcome = 0
	if not Session.mutate(player, function(q)
		Income.settleSpecials(q, now, mult) -- M6-D7-1: at the old B, before the placed set changes
		placeOp(q, cc, spotIndex, now, mult, collected)
		if q.welcomePadCash ~= true and (cc.origin == "fight" or cc.origin == "crate") then
			for _, b in ipairs(q.bosses) do
				if b.uid == cc.uid then
					b.padCash = (tonumber(b.padCash) or 0) + welcomeAmount
					q.welcomePadCash = true
					welcome = welcomeAmount
				end
			end
		end
	end, Session.claim("Tutorial")) then
		return result(player, "place", "state", spotIndex)
	end
	if welcome > 0 then
		Analytics.economy(player, "tutorial_pad_cash", welcome, (Session.get(player) :: any).cash)
	end
	Carry.take(player)
	sendCollected(player, collected)
	markPlaced(player, c.creatureId)
	return result(player, "place", nil, spotIndex)
end

function Base.tryPickUp(player: Player, spotIndex: any): string?
	if not Net.isInt(spotIndex, 1, Config.Base.MAX_SPOTS) then
		return result(player, "pickUp", "bad")
	end
	local p = Session.get(player)
	-- REL-CARRY-11: a dropped boss does not block (cleared below, before the carry). M7 CARRY_STACK: a carrier may pick up while the stack
	-- has room, one spot boss per stack (TEAM CALL M7-CS-1); flag off = refused while carrying, as before.
	if not p or not Carry.hasRoom(player) or (Carry.isCarrying(player) and Carry.holds(player, "spot")) then
		return result(player, "pickUp", "state", spotIndex)
	end
	if inFight(player) then
		return result(player, "pickUp", "fight", spotIndex)
	end
	local plot = ownPlot(player)
	if not plot then
		return result(player, "pickUp", "plot", spotIndex)
	end
	local b = Base.bossAt(p, spotIndex)
	if not b then
		return result(player, "pickUp", "spot", spotIndex)
	end
	local part = Base.spotPart(plot, spotIndex)
	if not part then
		return result(player, "pickUp", "spot", spotIndex)
	end
	if not inRange(player, part) then
		return result(player, "pickUp", "range", spotIndex)
	end
	local now = Zones.now()
	local mult = Income.mult(player, p)
	local uid = b.uid
	-- the pad keeps its cash (brief 8); settle it now so the carried stretch adds nothing
	if not Session.mutate(player, function(q)
		local qb = byUid(q.bosses, uid)
		assert(qb, "boss missing")
		Income.settleOp(q, qb, now, mult)
		Income.settleSpecials(q, now, mult) -- M6-D7-1: the pick-up may lower B (the carried boss stops counting)
	end) then
		return result(player, "pickUp", "state", spotIndex)
	end
	Carry.clearDropped(player, "replaced") -- REL-CARRY-11
	if not Carry.begin(player, b.creatureId, { origin = "spot", uid = uid, level = b.level, bought = b.bought, spot = spotIndex, variant = b.variant }) then
		return result(player, "pickUp", "state", spotIndex)
	end
	return result(player, "pickUp", nil, spotIndex)
end

function Base.trySwap(player: Player, spotIndex: any): string?
	if not Net.isInt(spotIndex, 1, Config.Base.MAX_SPOTS) then
		return result(player, "swap", "bad")
	end
	local p = Session.get(player)
	if not p then
		return result(player, "swap", "state", spotIndex)
	end
	if inFight(player) then
		return result(player, "swap", "fight", spotIndex)
	end
	local c = Carry.get(player)
	if not c or c.state ~= "carrying" then
		return result(player, "swap", "notCarrying", spotIndex)
	end
	local plot = ownPlot(player)
	if not plot then
		return result(player, "swap", "plot", spotIndex)
	end
	local b = Base.bossAt(p, spotIndex)
	if not b or b.uid == c.uid then
		return result(player, "swap", "spot", spotIndex)
	end
	for _, e in ipairs(Carry.stack(player)) do
		if e.uid == b.uid then
			return result(player, "swap", "spot", spotIndex) -- M7 CARRY_STACK: that spot's boss is on the head (picked up): not sold
		end
	end
	local part = Base.spotPart(plot, spotIndex)
	if not part then
		return result(player, "swap", "spot", spotIndex)
	end
	if not inRange(player, part) then
		return result(player, "swap", "range", spotIndex)
	end
	local now = Zones.now()
	local mult = Income.mult(player, p)
	local value = Base.sellValue(player, p, b.creatureId, b.level, b.variant)
	local soldUid = b.uid
	local collected = {}
	table.insert(Base.stats.placed, { userId = player.UserId, spotIndex = spotIndex, uid = c.uid, creatureId = c.creatureId, origin = c.origin, at = now, swap = soldUid })
	local cc = table.clone(c)
	if not Session.mutate(player, function(q)
		Income.settleSpecials(q, now, mult) -- M6-D7-1: at the old B, before the placed set changes
		local qb, k = byUid(q.bosses, soldUid)
		assert(qb and k, "placed boss missing")
		takePad(q, qb, now, mult, collected)
		table.remove(q.bosses, k)
		Session.ops.addCash(q, value, false)
		placeOp(q, cc, spotIndex, now, mult, collected)
	end) then
		return result(player, "swap", "state", spotIndex)
	end
	Carry.take(player)
	sendCollected(player, collected)
	markPlaced(player, c.creatureId)
	return result(player, "swap", nil, spotIndex, value)
end

function Base.trySell(player: Player, sure: any): string?
	local p = Session.get(player)
	if not p then
		return result(player, "sell", "state")
	end
	if inFight(player) then
		return result(player, "sell", "fight")
	end
	local c = Carry.get(player)
	if not c or c.state ~= "carrying" then
		return result(player, "sell", "notCarrying")
	end
	-- M75-SEC L3: a carried special (Champ Roo, the giant, the panda) sells only with the confirm, as a placed one does
	if Ids.isSpecial(c.creatureId) and sure ~= true then
		return result(player, "sell", "confirm")
	end
	if not ownPlot(player) or not Carry.insideOwnPlot(player) then
		return result(player, "sell", "range")
	end
	local now = Zones.now()
	local mult = Income.mult(player, p)
	local value = Base.sellValue(player, p, c.creatureId, c.level, c.variant)
	local collected = {}
	local cc = table.clone(c)
	if not Session.mutate(player, function(q)
		Income.settleSpecials(q, now, mult) -- M6-D7-1: at the old B, before the placed set changes
		if cc.origin == "crate" then
			local _, k = byUid(q.crate, cc.uid)
			assert(k, "crate boss missing")
			table.remove(q.crate, k)
		elseif cc.origin == "spot" then
			local qb, k = byUid(q.bosses, cc.uid)
			assert(qb and k, "picked-up boss missing")
			takePad(q, qb, now, mult, collected)
			table.remove(q.bosses, k)
		end
		Session.ops.addCash(q, value, false)
	end) then
		return result(player, "sell", "state")
	end
	Carry.take(player, "sold") -- M7 CARRY_STACK: the top only; "sold" does not count as placed in the CarryStack event
	sendCollected(player, collected)
	if value > 0 then
		Analytics.economyNow(player, "sell_boss", value) -- AN-1
	end
	return result(player, "sell", nil, nil, value)
end

-- REL-CARRY-2 (the manager, 2026-11-30: "need a drop button when holding a boss that you fought /hussed and are carrying back.
-- to get rid of it."): the DROP button / G / gamepad Y, after the DROP card (Ui/DropConfirm).
-- REL-CARRY-10 (the manager, 2026-11-30: "it can stay for the regular 8 - 10 secfonds like when they run into an obstacle"): the
-- drop is the hazard drop, through the same Carry.drop a hazard hit calls, at the player's feet (Carry.feet) and with no push:
-- a fight boss lies there for Config.Carry.GRAB_S (walk into it or GRAB to take it back; gone when the timer ends; a new fight
-- clears it); a crate or spot boss goes back to the crate or its spot (as any carry of theirs that ends: nothing is lost, nothing
-- written here). Rules unchanged: a live profile; sure == true (the card sends it); carrying (not dropped); no fight running.
-- Only the caller's own carry is read or changed; no client value but `sure` is read. Reasons: confirm, notCarrying, fight, state.
Base.drops = 0
function Base.tryDrop(player: Player, sure: any): string?
	local p = Session.get(player)
	if not p then
		return result(player, "drop", "state")
	end
	if sure ~= true then
		return result(player, "drop", "confirm")
	end
	local c = Carry.get(player)
	if not c or c.state ~= "carrying" then
		return result(player, "drop", "notCarrying")
	end
	if FightSys.get(player) ~= nil then
		return result(player, "drop", "fight")
	end
	local at = Carry.feet(player)
	if not at then
		return result(player, "drop", "state")
	end
	local all = Carry.stack(player) -- M7 CARRY_STACK: the whole stack drops; BossDropped once per boss (m7-carry-stack.md 5)
	if #all == 0 then
		all = { table.clone(c) }
	end
	if not Carry.drop(player, at, "button") then
		return result(player, "drop", "state")
	end
	Base.drops += 1
	for _, cc in ipairs(all) do
		local zone, tier = Ids.parseCreature(cc.creatureId)
		Analytics.custom(player, "BossDropped", tier or 0, { origin = cc.origin, zone = tostring(zone or 0) }) -- REL-CARRY-2 / 10
	end
	return result(player, "drop", nil)
end

-- M6 N12: a placed boss whose sale needs the strong confirm (requirements/m6-design.md section 4): bought, a Titan, the day-7
-- special (Ids.SPECIAL, once it exists), level >= Config.Base.SELL_PRECIOUS_LEVEL, the top earner among the placed bosses (ties
-- count), or the last boss on the base. Pure (the client's panel asks the same question from Base.State).
function Base.precious(p: any, b: any): boolean
	if (b.bought ~= nil and b.bought ~= false) or b.variant == "titan" then
		return true
	end
	if Ids.isSpecial(b.creatureId) then -- M75-MERGE: every special (Champ Roo, the giant, the panda), not Champ Roo alone
		return true
	end
	if (tonumber(b.level) or 1) >= (Config.Base.SELL_PRECIOUS_LEVEL or math.huge) then
		return true
	end
	if #p.bosses <= 1 then
		return true
	end
	local bz = Income.bestZone(p) -- M6-D7-1: a special earns at B
	local mine = Income.perSecond(b.creatureId, b.level, b.variant, bz)
	for _, o in ipairs(p.bosses) do
		if o ~= b and Income.perSecond(o.creatureId, o.level, o.variant, bz) > mine then
			return false -- another boss earns more: not the top earner
		end
	end
	return true
end

-- M6 N12 (the manager's M5 playtest: "is there no way to sell a boss?"): sell a PLACED boss from its panel. Before, a placed boss could
-- only be sold by PICK UP and then the SELL tile that shows while carrying inside the plot: two steps nobody found. Same value and the
-- same one write as a carried sale (the pad's cash is paid out with it). The rules: own plot, a boss on that spot, within
-- PLACE_RANGE, not carrying, the tutorial done (its T10-T11 need the boss), and a bought or Titan boss only with `sure = true` (the
-- client sends it from the stronger confirm; a plain request for one is refused 'confirm').
function Base.trySellPlaced(player: Player, spotIndex: any, sure: any): string?
	if not Net.isInt(spotIndex, 1, Config.Base.MAX_SPOTS) then
		return result(player, "sell", "bad")
	end
	local p = Session.get(player)
	if not p or Carry.isCarrying(player) or p.tutorialDone ~= true then -- REL-CARRY-11: a dropped boss does not block a sale
		return result(player, "sell", "state", spotIndex)
	end
	local plot = ownPlot(player)
	if not plot then
		return result(player, "sell", "plot", spotIndex)
	end
	local b = Base.bossAt(p, spotIndex)
	local part = Base.spotPart(plot, spotIndex)
	if not b or not part then
		return result(player, "sell", "spot", spotIndex)
	end
	if not inRange(player, part) then
		return result(player, "sell", "range", spotIndex)
	end
	if Base.precious(p, b) and sure ~= true then
		return result(player, "sell", "confirm", spotIndex)
	end
	local now = Zones.now()
	local mult = Income.mult(player, p)
	local value = Base.sellValue(player, p, b.creatureId, b.level, b.variant)
	local uid = b.uid
	local collected = {}
	if not Session.mutate(player, function(q)
		Income.settleSpecials(q, now, mult) -- M6-D7-1: at the old B, before the placed set changes
		local qb, k = byUid(q.bosses, uid)
		assert(qb and k, "placed boss missing")
		takePad(q, qb, now, mult, collected)
		table.remove(q.bosses, k)
		Session.ops.addCash(q, value, false)
	end) then
		return result(player, "sell", "state", spotIndex)
	end
	sendCollected(player, collected)
	if value > 0 then
		Analytics.economyNow(player, "sell_boss", value) -- AN-1: the same sink/source event as a carried sale
	end
	return result(player, "sell", nil, spotIndex, value)
end

function Base.tryTakeCrate(player: Player, uid: any): string?
	if not Net.isShortString(uid, 40) then
		return result(player, "takeCrate", "bad")
	end
	local p = Session.get(player)
	-- REL-CARRY-11: a dropped boss does not block (cleared below, before the carry). M7 CARRY_STACK: allowed while the stack has room.
	if not p or not Carry.hasRoom(player) then
		return result(player, "takeCrate", "state")
	end
	if inFight(player) then
		return result(player, "takeCrate", "fight")
	end
	if not ownPlot(player) or not Carry.insideOwnPlot(player) then
		return result(player, "takeCrate", "range")
	end
	local e = byUid(p.crate, uid)
	if not e then
		return result(player, "takeCrate", "notYours")
	end
	for _, s in ipairs(if Carry.isCarrying(player) then Carry.stack(player) else {}) do
		if s.uid == e.uid then
			return result(player, "takeCrate", "state") -- M7 CARRY_STACK: that crate boss is already on the head
		end
	end
	-- M7 security M2 (W2 merge): a held spot boss's own spot is free for IT, not for the new crate boss on top of it (else the top could
	-- only be sold: tryPlace answers 'taken' on that spot and the spot boss is not the top). freeSpotCount counts it, so take it back out.
	local heldSpot = if Carry.isCarrying(player) and Carry.holds(player, "spot") then 1 else 0
	if Base.freeSpotCount(player, p) - heldSpot <= Base.carriedNeedingSpots(player) then
		local offer = not Bag.owns(player, Config.Base.EXTRA_PASS)
		Net.get("Profile", "Notice"):FireClient(player, { kind = if offer then "spotsFullOffer" else "spotsFull" })
		return result(player, "takeCrate", "full")
	end
	Carry.clearDropped(player, "replaced") -- REL-CARRY-11
	if not Carry.begin(player, e.creatureId, { origin = "crate", uid = e.uid, level = e.level, bought = e.bought, variant = e.variant }) then
		return result(player, "takeCrate", "state")
	end
	return result(player, "takeCrate", nil)
end

-- ------------------------------------------------------------------------------------------------ the GrantBoss hook
local function parseGrant(v: string): { [string]: string }
	local out = {}
	local parts = string.split(v, ",")
	out.creatureId = parts[1]
	for i = 2, #parts do
		local k, val = parts[i]:match("^%s*([%w]+)%s*=%s*(.-)%s*$")
		if k then
			out[k] = val
		end
	end
	return out
end

local function grantOne(player: Player, o: { [string]: string })
	local level = tonumber(o.level) or Config.Income.DEFAULT_LEVEL
	local to = o.to or "head"
	local variant = if Net.isOneOf(o.variant, Ids.VARIANTS) then o.variant else nil -- M4-F10-1: variant=titan
	if o.bought then
		local m = script.Parent:FindFirstChild("BoughtMark")
		local ok, BM = pcall(function()
			return m and require(m) :: any
		end)
		if ok and BM and type(BM.grantFromHook) == "function" then
			BM.grantFromHook(player, o) -- M2-14 owns the bought mark
		else
			warn("[HFB] hook GrantBoss: bought= needs Systems/BoughtMark.grantFromHook (M2-14); ignored")
		end
		return
	end
	if to == "head" then
		local c = Carry.get(player)
		if c then
			Carry.lose(player, "granted")
		end
		Carry.begin(player, o.creatureId, { uid = o.uid, level = level, variant = variant })
		return
	end
	local uid = o.uid or Session.newUid(player)
	if not uid then
		warn("[HFB] hook GrantBoss: no profile")
		return
	end
	local now = Zones.now()
	local spot = tonumber(to)
	local hookMult = Income.mult(player, Session.get(player))
	local ok = Session.mutate(player, function(q)
		Income.settleSpecials(q, now, hookMult) -- M6-D7-1: at the old B, before the placed set changes
		if to == "crate" then
			table.insert(q.crate, { uid = uid, creatureId = o.creatureId, level = level, variant = variant })
		else
			assert(spot and Net.isInt(spot, 1, Config.Base.MAX_SPOTS), "bad to=")
			assert(Base.bossAt(q, spot) == nil, "spot taken")
			table.insert(q.bosses, { uid = uid, creatureId = o.creatureId, level = level, spot = spot, padCash = 0, padStamp = now, variant = variant })
			table.sort(q.bosses, function(x, y)
				return x.spot < y.spot
			end)
		end
	end)
	if not ok then
		warn("[HFB] hook GrantBoss refused: " .. tostring(o.creatureId) .. " to=" .. tostring(to))
	end
end

-- ------------------------------------------------------------------------------------------------ start
function Base.start()
	Net.onServerEvent("Base", "Place", function(player, payload)
		Base.tryPlace(player, payload.spotIndex)
	end)
	Net.onServerEvent("Base", "PickUp", function(player, payload)
		Base.tryPickUp(player, payload.spotIndex)
	end)
	Net.onServerEvent("Base", "Swap", function(player, payload)
		Base.trySwap(player, payload.spotIndex)
	end)
	Net.onServerEvent("Base", "Sell", function(player, payload)
		if payload.spotIndex ~= nil then
			Base.trySellPlaced(player, payload.spotIndex, payload.sure) -- M6 N12: a placed boss, from its panel
		else
			Base.trySell(player, payload.sure) -- M75-SEC L3
		end
	end)
	Net.onServerEvent("Base", "TakeCrate", function(player, payload)
		Base.tryTakeCrate(player, payload.uid)
	end)
	Net.onServerEvent("Carry", "Drop", function(player, payload)
		Base.tryDrop(player, payload.sure) -- REL-CARRY-2
	end)

	-- Any change to a player's bosses, crate, rebirths (spot count) or carry re-sends their plot.
	Session.onChanged(function(player, key, _value)
		-- M6-SEC H1: zonesBeaten moves the special's upgrade price (Base.State nextCost)
		-- M7: specials (a star changes a special's income and its Base.State stars)
		if key == "bosses" or key == "spots" or key == "rebirths" or key == "carry" or key == "crate" or key == "zonesBeaten" or key == "specials" then
			markDirty(Session.plot(player))
		end
		if key == "crate" then
			Base.sendCrate(player)
		end
	end)
	Carry.onChanged(function(player, _state, _c)
		markDirty(Session.plot(player))
	end)

	-- Join: every plot's state to the joiner, the joiner's plot to everyone, the crate to the joiner.
	Session.onJoin(function(player)
		for _, plot in ipairs(plots()) do
			Net.get("Base", "State"):FireClient(player, Base.payload(plot))
		end
		markDirty(Session.plot(player))
		Base.sendCrate(player)
	end)
	local function watchPlot(plot: Instance)
		if not plot:IsA("Model") then
			return
		end
		plot:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
			markDirty(plot :: Model)
		end)
		setGlow(plot :: Model)
	end
	for _, plot in ipairs(plots()) do
		watchPlot(plot)
	end
	local root = workspace:FindFirstChild("Plots")
	if root then
		root.ChildAdded:Connect(watchPlot)
	end

	-- Carrying into a full base: the orange "Spots full" toast, no offer (brief 7). Checked 4 times a second.
	local wasInside: { [Player]: boolean } = {}
	task.spawn(function()
		while true do
			task.wait(0.25)
			for _, player in ipairs(Players:GetPlayers()) do
				local c = Carry.get(player)
				local inside = c ~= nil and c.state == "carrying" and c.origin == "fight" and Carry.insideOwnPlot(player)
				if inside and not wasInside[player] then
					local p = Session.get(player)
					if p and not Base.freeSpot(player, p) then
						Net.get("Profile", "Notice"):FireClient(player, { kind = "spotsFull" })
					end
				end
				wasInside[player] = inside or nil
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		wasInside[p] = nil
	end)

	TestHooks.onSet("GrantBoss", function(v)
		if typeof(v) ~= "string" then
			warn("[HFB] hook GrantBoss ignored: " .. tostring(v))
			return
		end
		local o = parseGrant(v)
		if Config.Zones.POWER[o.creatureId] == nil then
			warn("[HFB] hook GrantBoss ignored: " .. tostring(v))
			return
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if Session.get(p) then
				grantOne(p, o)
			end
		end
	end)
end

return Base
