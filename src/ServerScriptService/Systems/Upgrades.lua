--!strict
-- Systems/Upgrades: boss upgrades to level 20 (brief system 9; m2-contract.md C "Boss.Upgrade" with [M2-02 M5]).
--   Income at level L = base x (1 + 0.25 x (L - 1)); cost from L to L + 1 = round(30 x base x 1.3 ^ (L - 1)); cap 20.
-- The level belongs to that copy (uid) and travels with it (moves, swaps, the crate).
-- c2s Boss.Upgrade { uid }: the uid is on one of the caller's spots (not on the caller's head), the caller within
-- PLACE_RANGE of that spot, level < 20, cash >= the server's cost. One mutate: the pad is
-- settled at the old level first (the new rate counts from now), then the cost is spent (earned cash first, the
-- bought-cash rule) and the level goes up. s2c Boss.Result { uid, ok, reason, level, nextCost }.
-- Funnel FirstBossUpgraded on the first accepted upgrade.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Analytics = require(script.Parent.Analytics) -- AN-1 (G14)
local Ids = require(Shared.Ids)
local Net = require(Shared.Net)
local Session = require(script.Parent.Parent.Data.Session)
local Zones = require(script.Parent.Zones)
local Bag = require(script.Parent.Bag)
local Income = require(script.Parent.Income)
local Base = require(script.Parent.Base)
local Funnel = require(script.Parent.Funnel)

local Upgrades = {}

Upgrades.stats = { refused = {} :: { [string]: number }, done = {} :: { any } }

-- Cost to take a boss from `level` to level + 1 (nil at the cap). bestZone (M6-D7-1): the zone the special is priced at, read
-- for the special only (its base is the Epic of that zone); 1 when not given; every other id ignores it. Callers pass
-- Income.upgradeZone(p) (M6-SEC H1: max(B, highest zone beaten)), not the bare B.
function Upgrades.cost(creatureId: string, level: number, bestZone: number?): number?
	local base = Income.baseOf(creatureId, bestZone)
	if typeof(base) ~= "number" then
		return nil
	end
	return Config.Upgrades.COST(base, level)
end

local function answer(player: Player, uid: string, reason: string?, level: number?, nextCost: number?): string?
	if reason then
		Upgrades.stats.refused[reason] = (Upgrades.stats.refused[reason] or 0) + 1
	end
	if player.Parent == Players then
		Net.get("Boss", "Result"):FireClient(player, { uid = uid, ok = reason == nil, reason = reason, level = level, nextCost = nextCost })
	end
	return reason
end

-- Returns nil on success or the refusal reason ('state'|'notYours'|'range'|'specialCap'|'cap'|'cash').
function Upgrades.tryUpgrade(player: Player, uid: any): string?
	if not Net.isShortString(uid, 40) then
		Upgrades.stats.refused.bad = (Upgrades.stats.refused.bad or 0) + 1
		return "bad"
	end
	local p = Session.get(player)
	if not p then
		return answer(player, uid, "state")
	end
	local plot = Session.plot(player)
	if not plot or plot:GetAttribute("OwnerUserId") ~= player.UserId then
		return answer(player, uid, "notYours")
	end
	local boss
	for _, b in ipairs(p.bosses) do
		if b.uid == uid then
			boss = b
		end
	end
	if not boss then
		return answer(player, uid, "notYours")
	end
	if p.carry and p.carry.uid == uid then
		return answer(player, uid, "state", boss.level)
	end
	local part = Base.spotPart(plot, boss.spot)
	local r = Bag.root(player)
	if not part or not r then
		return answer(player, uid, "range", boss.level)
	end
	local d = r.Position - part.Position
	if Vector3.new(d.X, 0, d.Z).Magnitude > Config.Base.PLACE_RANGE or math.abs(d.Y) > Config.Base.PLACE_HEIGHT then
		return answer(player, uid, "range", boss.level)
	end
	-- TEAM CALL M6-ORC-ROO: the special's level is capped by the highest zone ever beaten (Config.Upgrades.specialLevelCap);
	-- at or above that cap (and below the top level, which answers 'cap' as for any boss) it answers 'specialCap', nothing changes
	if Ids.isSpecial(boss.creatureId) and boss.level < Config.Upgrades.LEVEL_CAP then
		-- Q-M7-GD-1 options (b)-(d) (W1 merge): Config.Giant.LEVELS == false stops the giant's level-ups (one value; default true = option a)
		if Config.Giant and boss.creatureId == Config.Giant.CREATURE and Config.Giant.LEVELS == false then
			return answer(player, uid, "specialCap", boss.level)
		end
		local lcap = Config.Upgrades.specialLevelCap(p.zonesBeaten)
		if boss.level >= lcap then
			return answer(player, uid, "specialCap", boss.level)
		end
	end
	local bz = Income.upgradeZone(p) -- M6-D7-1; M6-SEC H1: the special is priced at max(B, highest zone beaten), never a lowered B
	local cost = Upgrades.cost(boss.creatureId, boss.level, bz)
	if not cost then
		return answer(player, uid, "cap", boss.level)
	end
	if p.cash < cost then
		return answer(player, uid, "cash", boss.level, cost)
	end
	local now = Zones.now()
	local mult = Income.mult(player, p)
	local newLevel = boss.level + 1
	if not Session.mutate(player, function(q)
		for _, b in ipairs(q.bosses) do
			if b.uid == uid then
				Income.settleOp(q, b, now, mult)
				assert(Session.ops.spendCash(q, cost), "cash")
				b.level = newLevel
				return
			end
		end
		error("boss missing")
	end) then
		return answer(player, uid, "state", boss.level)
	end
	table.insert(Upgrades.stats.done, { userId = player.UserId, uid = uid, level = newLevel, cost = cost, at = now })
	if #Upgrades.stats.done > 100 then
		table.remove(Upgrades.stats.done, 1)
	end
	Funnel.mark(player, "FirstBossUpgraded")
	local _, bossTier = Ids.parseCreature(boss.creatureId) -- AN-1: sink boss_upgrade (field tier) + Upgrade.Bought
	Analytics.upgradeBought(player, "boss_upgrade", cost, { tier = bossTier })
	return answer(player, uid, nil, newLevel, Upgrades.cost(boss.creatureId, newLevel, bz))
end

function Upgrades.start()
	Net.onServerEvent("Boss", "Upgrade", function(player, payload)
		Upgrades.tryUpgrade(player, payload.uid)
	end)
end

return Upgrades
