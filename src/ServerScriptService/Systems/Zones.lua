--!strict
-- Systems/Zones: the six zones' shared rules for the roaming bosses (Systems/Roam): THE roll function (F1 rarity mix),
-- the per-player loss/run cooldown on a boss, "beaten" (routed to Roam), the saved zonesBeaten list on a fight win, and
-- the server clock the hazards and the roamers run on (brief systems 4, 5, 14; m3-feedback-contract.md section 1).
--
-- The server decides (brief 5): every roll (Roam asks Zones.rollCreature), who has beaten which roll (Roam), the
-- cooldowns. Nothing here is saved except zonesBeaten (Session.addZoneBeaten, on a fight win only: never on a purchase).
-- zonesBeaten records the creature's HOME zone (D 1.3, TEAM CALL M3-FB-1), never the zone it was fought in.
--
-- M3 W3 integration (scripter-integ, 2026-11-28): THE PADS ARE RETIRED server-side. The client draws roamers only
-- (M3-F5-3), so the 24 pads (Config.Zones.PADS, rolls, ROLL_S, PATROL, Shared/Patrol), Zones.Pads, Zones.PadBeaten, the
-- ForceRoll and PadsFast hooks and the pad registration (tag HFB_BossPad) are gone. Every boss id is a roamer id
-- (Ids.parseRoamer: 'z1_anchor', 'z3_roam2', 'z4_titan'). The world's Boss_* template models stay (Persistent): Roam
-- reads their boxes and the client clones them.
--
-- Remotes sent: Zones.Clock (every player, on join, every Config.Zones.CLOCK_EVERY_S and when the ClockOffset hook
-- changes). Zones.Roam / Zones.RoamBeaten are Systems/Roam's.
-- Hooks honoured: SetZonesBeaten ('1,2', state), ClockOffset (M1). PadFastBack is Roam's (the anchor's back time).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local TestHooks = require(Shared.TestHooks)
local Session = require(script.Parent.Parent.Data.Session)

-- The pad-shaped view of a roamer (Roam.padView): what Systems/Fight's refusal payload and loss knockback read.
export type Pad = {
	padId: string,
	ring: { Position: Vector3, Size: Vector3 },
	radius: number,
	creatureId: string,
	power: number,
	kind: string,
	zone: number,
	roamer: boolean?,
}

local Zones = {}

-- What checks read.
Zones.stats = { beatenWrites = {} :: { any } }

-- availableAt[player][id] = Zones.now() at which that boss opens again for that player (the loss/run cooldown)
local availableAt: { [Player]: { [string]: number } } = {}

-- Systems/Roam, required lazily (Roam requires this module at its top).
local RoamSys: any = nil
local function roamSys(): any
	if not RoamSys then
		RoamSys = require(script.Parent.Roam)
	end
	return RoamSys
end

-- The server's hazard and roamer clock: server time plus the ClockOffset hook (Studio only).
function Zones.now(): number
	local off = TestHooks.get("ClockOffset")
	return workspace:GetServerTimeNow() + (if Net.isNumber(off) then off else 0)
end

-- The pad-shaped view Systems/Roam gives for a live roamer id: { padId, ring = { Position, Size } at the roamer's
-- position now (held during a fight), radius = its fight range, creatureId, power, kind, zone, roamer = true }; nil for
-- anything else (the pads are retired).
function Zones.pad(id: string): Pad?
	if typeof(id) == "string" and Ids.parseRoamer(id) then
		return roamSys().padView(id)
	end
	return nil
end

-- ---------------------------------------------------------------- rolls
-- A creature of the zone by the zone's odds (brief system 5). r in [0, 1) (a check passes its own stream).
function Zones.pickTier(zone: number, r: number): number
	local odds = Config.Zones.ROLL_ODDS[zone]
	local total = 0
	for _, w in ipairs(odds) do
		total += w
	end
	local x = r * total
	local acc = 0
	for tier, w in ipairs(odds) do
		acc += w
		if x < acc then
			return tier
		end
	end
	return #odds
end

-- Index of the weight that x (in [0, total)) falls on; the last index for rounding at the top.
local function pickIndex(weights: { number }, r: number): number
	local total = 0
	for _, w in ipairs(weights) do
		total += w
	end
	local x = r * total
	local acc = 0
	for i, w in ipairs(weights) do
		acc += w
		if x < acc then
			return i
		end
	end
	return #weights
end

-- The visited zone's home-zone weights (D 1.2), percent, row 100. A Rare Rush (D 6.2, Config.Events.RUSH): the
-- higher-zone weights x HIGHER_MIX_MULT, the zone's own weight pays for it (never below 0).
function Zones.mixRow(zone: number, rush: boolean?): { number }
	local row = table.clone(Config.Zones.ZONE_MIX[zone])
	local R = (Config :: any).Events and (Config :: any).Events.RUSH
	if rush and R then
		local others = 0
		for h = 1, #row do
			if h > zone then
				row[h] *= R.HIGHER_MIX_MULT
			end
			if h ~= zone then
				others += row[h]
			end
		end
		row[zone] = math.max(0, 100 - others)
	end
	return row
end

-- The visited zone's tier weights (brief system 5), percent, row 100. A Rare Rush: TOP_TIERS x TOP_TIER_MULT, the
-- Common pays for it.
function Zones.oddsRow(zone: number, rush: boolean?): { number }
	local row = table.clone(Config.Zones.ROLL_ODDS[zone])
	local R = (Config :: any).Events and (Config :: any).Events.RUSH
	if rush and R then
		for _, t in ipairs(R.TOP_TIERS) do
			row[t] *= R.TOP_TIER_MULT
		end
		local others = 0
		for t = 2, #row do
			others += row[t]
		end
		row[1] = math.max(0, 100 - others)
	end
	return row
end

-- The creature's home zone for a roll in `zone` (r in [0, 1)).
function Zones.pickHome(zone: number, r: number, rush: boolean?): number
	return pickIndex(Zones.mixRow(zone, rush), r)
end

-- THE roll (F1, D 1.1): home zone by ZONE_MIX[zone] (r1), tier by the visited zone's ROLL_ODDS (r2), any of the 36 ids.
-- P(z<h>_t<t> in zone z) = ZONE_MIX[z][h] x ROLL_ODDS[z][t] / 100. Pure given r1, r2.
function Zones.rollCreature(zone: number, r1: number, r2: number, rush: boolean?): string
	local home = Zones.pickHome(zone, r1, rush)
	local tier = pickIndex(Zones.oddsRow(zone, rush), r2)
	return Ids.creature(home, tier)
end

-- The expected percentage of each creature in a roll of `zone` (the odds card and the distribution check).
function Zones.expected(zone: number, rush: boolean?): { [string]: number }
	local out = {}
	local mix, odds = Zones.mixRow(zone, rush), Zones.oddsRow(zone, rush)
	for h = 1, #mix do
		for t = 1, #odds do
			out[Ids.creature(h, t)] = mix[h] * odds[t] / 100
		end
	end
	return out
end

-- ---------------------------------------------------------------- per player
local function byPlayer<T>(map: { [Player]: { [string]: T } }, player: Player): { [string]: T }
	local m = map[player]
	if not m then
		m = {}
		map[player] = m
	end
	return m
end

-- Has this player beaten the boss (the anchor until it is back; a roll: this roll)? Roam keeps it.
function Zones.isBeaten(player: Player, id: string): boolean
	if typeof(id) == "string" and Ids.parseRoamer(id) then
		return roamSys().isBeaten(player, id)
	end
	return false
end

-- Where a roamer stands at serverTime (ground point under its feet), or nil.
function Zones.bossPosition(id: string, serverTime: number): Vector3?
	if typeof(id) == "string" and Ids.parseRoamer(id) then
		return roamSys().positionAt(id, serverTime)
	end
	return nil
end

-- Is the boss open to this player now? (false, secondsLeft) on the loss/run cooldown. "Beaten" is Fight's separate
-- 'beaten' refusal (Roam.isBeaten).
function Zones.isOpen(player: Player, id: string): (boolean, number)
	local t = availableAt[player] and availableAt[player][id]
	local left = if t then math.max(0, t - Zones.now()) else 0
	if left > 0 then
		return false, left
	end
	return true, 0
end

-- Closes the boss to this player for `seconds` (the loss and run cooldown).
function Zones.closeFor(player: Player, id: string, seconds: number)
	local m = byPlayer(availableAt, player)
	m[id] = math.max(m[id] or 0, Zones.now() + seconds)
end

-- ---------------------------------------------------------------- zones beaten (saved; brief 4 and 14)
local S = Session :: any
local function addZoneBeaten(player: Player, zone: number)
	if type(S.addZoneBeaten) == "function" then
		S.addZoneBeaten(player, zone)
	else
		-- M1 facade (before M2-09): the same list through set
		local p = Session.get(player) :: any
		if not p then
			return
		end
		local list = table.clone(p.zonesBeaten or {})
		if not table.find(list, zone) then
			table.insert(list, zone)
			table.sort(list)
			Session.set(player, "zonesBeaten", list)
		end
	end
	table.insert(Zones.stats.beatenWrites, { userId = player.UserId, zone = zone, at = os.clock() })
end

-- After a fight win (Systems/Fight.finish, the only caller): Roam keeps "beaten" (anchor back in ANCHOR_BACK_S, a
-- roll once) and sends Zones.RoamBeaten; zonesBeaten gets the fought creature's home zone (D 1.3).
function Zones.markBeaten(player: Player, id: string)
	if not (typeof(id) == "string" and Ids.parseRoamer(id)) then
		return
	end
	local cid = roamSys().markBeaten(player, id)
	local home = Ids.homeZone(cid)
	if home then
		addZoneBeaten(player, home)
	end
end

local function sendClockAll()
	Net.get("Zones", "Clock"):FireAllClients({ serverTime = Zones.now() })
end

-- ---------------------------------------------------------------- hooks
local function onSetZonesBeaten(v: any)
	if typeof(v) ~= "string" then
		return
	end
	local list = {}
	for n in string.gmatch(v, "%d+") do
		local z = tonumber(n) :: number
		if z >= 1 and z <= 6 and not table.find(list, z) then
			table.insert(list, z)
		end
	end
	table.sort(list)
	for _, player in ipairs(Players:GetPlayers()) do
		local p = Session.get(player) :: any
		if p then
			if type(S.setZonesBeatenForTest) == "function" then
				S.setZonesBeatenForTest(player, list) -- M2-09's Studio-only writer, if it gives one
			elseif type(S.addZoneBeaten) == "function" then
				-- the protected API can only add: a hook that removes zones needs Data/Session's test path
				for _, z in ipairs(list) do
					S.addZoneBeaten(player, z)
				end
				if #(p.zonesBeaten or {}) ~= #list then
					warn("[HFB] hook SetZonesBeaten: Data/Session can only add zones; list is " .. table.concat(p.zonesBeaten or {}, ","))
				end
			else
				Session.set(player, "zonesBeaten", list)
			end
		end
	end
end

function Zones.start()
	local function onJoin(p: Player)
		Net.get("Zones", "Clock"):FireClient(p, { serverTime = Zones.now() })
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(onJoin, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		availableAt[p] = nil
	end)

	TestHooks.onSet("SetZonesBeaten", onSetZonesBeaten)
	workspace:GetAttributeChangedSignal(TestHooks.PREFIX .. "ClockOffset"):Connect(sendClockAll)
	task.spawn(function()
		while true do
			task.wait(Config.Zones.CLOCK_EVERY_S)
			sendClockAll()
		end
	end)
end

return Zones
