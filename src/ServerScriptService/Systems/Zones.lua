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
-- M5-Z-2 (G5, m5-design 7; contract section 1): Zones.Entered (owner) when the player's root crosses gate n's line
-- moving away from the hub (+Z along Config.Zones.LANE.axis) inside the lane's width, not carrying, not in a fight, at
-- most once per zone per Config.Zones.M5.ENTERED_DEBOUNCE_S (keyed by UserId), never on the way out. first = the zone
-- is not in the saved zonesSeen; it is added in the same step (Session.mutate with the "Zones" claim). The server reads
-- the root it already replicates 10 times a second; nothing c2s. A jump over several gates at once (a teleport)
-- counts as entering the farthest one only. Zones.stats.entered logs every send (checks).
-- Hooks honoured: SetZonesBeaten ('1,2', state), ClockOffset (M1). PadFastBack is Roam's (the anchor's back time).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Analytics = require(script.Parent.Analytics) -- AN-1 (G14)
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
Zones.stats = { beatenWrites = {} :: { any }, entered = {} :: { any }, enteredSkipped = {} :: { [string]: number } }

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
-- The ClockOffset hook's seconds (0 outside Studio or unset). Sent as Zones.Clock.offset (TEAM CALL M75-CLK-1).
function Zones.clockOffset(): number
	local off = TestHooks.get("ClockOffset")
	return if Net.isNumber(off) then off else 0
end

function Zones.now(): number
	return workspace:GetServerTimeNow() + Zones.clockOffset()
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
-- M7.5 (M75-ZONES): the row through the switch (Config.Zones.oddsRow: rows 1..6 are the shipped ROLL_ODDS, row 7 only while
-- ZONE7 is on); a zone that does not exist now has no row (as an index past the shipped table had none).
function Zones.pickTier(zone: number, r: number): number
	local odds = Config.Zones.oddsRow(zone) :: { number }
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
-- M7.5 (M75-ZONES; m7.5-contract.md 1.1): the row through the switch, Config.Zones.mixRow (the shipped six-column row while ZONE7
-- is off, the seven-column Z7 row for every zone while on). The switch's rows are the shipped tables: cloned before the rush.
function Zones.mixRow(zone: number, rush: boolean?): { number }
	local row = table.clone(Config.Zones.mixRow(zone) :: { number })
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
	local row = table.clone(Config.Zones.oddsRow(zone) :: { number })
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
-- M7.5 (M75-ZONES; m7.5-contract.md 1.1 and 2.1): then one of Ids.tierCreatures(home, tier): the second creature ("z7_t2b") at
-- Config.Zones.Z7.SECOND_SHARE. A THIRD random number is drawn ONLY when the tier has two creatures, so the six zones' random stream
-- is unchanged. `r3`: a number in [0, 1), or a function that draws one (Roam passes its stream's draw); nil = r2's position inside
-- the tier's own weight (uniform on [0, 1) given that tier: pure, and still 50 / 50).
function Zones.secondShare(): number
	return Config.Zones.Z7.SECOND_SHARE
end

local function pickWithin(weights: { number }, r: number): (number, number)
	local total = 0
	for _, w in ipairs(weights) do
		total += w
	end
	local x = r * total
	local acc = 0
	for i, w in ipairs(weights) do
		if x < acc + w then
			return i, if w > 0 then math.clamp((x - acc) / w, 0, 0.999999) else 0
		end
		acc += w
	end
	return #weights, 0
end

function Zones.rollCreature(zone: number, r1: number, r2: number, rush: boolean?, r3: (number | () -> number)?): string
	local home = Zones.pickHome(zone, r1, rush)
	local tier, within = pickWithin(Zones.oddsRow(zone, rush), r2)
	local ids = Ids.tierCreatures(home, tier)
	if #ids < 2 then
		return ids[1]
	end
	local u = if type(r3) == "function" then (r3 :: () -> number)() elseif type(r3) == "number" then r3 else within
	return if u < Zones.secondShare() then ids[2] else ids[1]
end

-- The expected percentage of each creature in a roll of `zone` (the odds card and the distribution check).
-- M7.5: a tier with two creatures splits its share (SECOND_SHARE to the second).
function Zones.expected(zone: number, rush: boolean?): { [string]: number }
	local out = {}
	local mix, odds = Zones.mixRow(zone, rush), Zones.oddsRow(zone, rush)
	local share = Zones.secondShare()
	for h = 1, #mix do
		for t = 1, #odds do
			local p = mix[h] * odds[t] / 100
			local ids = Ids.tierCreatures(h, t)
			if #ids < 2 then
				out[ids[1]] = p
			else
				out[ids[1]] = p * (1 - share)
				out[ids[2]] = p * share
			end
		end
	end
	return out
end

-- M7.5 (contract section 1): the live zone count, re-exported from the switch (Systems/ZoneGoals and checks probe Zones.count).
Zones.count = Config.Zones.count
Zones.isLive = Config.Zones.isLive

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
	Net.get("Zones", "Clock"):FireAllClients({ serverTime = Zones.now(), offset = Zones.clockOffset() })
end

-- ---------------------------------------------------------------- M5-Z-2: Zones.Entered (the zone pop-up's trigger)
-- Pure: the zone whose gate line the flat move prev -> cur crosses going away from the hub, inside the lane's width at
-- cur (|across| <= REGION.ROOM_WIDTH / 2); the farthest gate when several are crossed; nil otherwise (or going back).
function Zones.crossing(prev: Vector3, cur: Vector3): number?
	local lane = Config.Zones.LANE
	local axis = Vector3.new(lane.axis.X, 0, lane.axis.Z)
	axis = if axis.Magnitude > 1e-6 then axis.Unit else Vector3.new(0, 0, 1)
	local o = Vector3.new(lane.origin.X, 0, lane.origin.Z)
	local a0 = (Vector3.new(prev.X, 0, prev.Z) - o):Dot(axis)
	local a1 = (Vector3.new(cur.X, 0, cur.Z) - o):Dot(axis)
	if a1 <= a0 then
		return nil
	end
	local flatCur = Vector3.new(cur.X, 0, cur.Z) - o
	local across = (flatCur - axis * a1).Magnitude
	if across > Config.Zones.REGION.ROOM_WIDTH / 2 then
		return nil
	end
	local hit = nil
	for n = 1, Config.Zones.count() do
		local g = Config.Zones.gateZ(n)
		if a0 < g and a1 >= g then
			hit = n
		end
	end
	return hit
end

-- AN-1: the zone whose gate line the flat move prev -> cur crosses TOWARD the hub (inside the lane's width), else nil.
function Zones.crossingHome(prev: Vector3, cur: Vector3): number?
	local lane = Config.Zones.LANE
	local axis = Vector3.new(lane.axis.X, 0, lane.axis.Z)
	axis = if axis.Magnitude > 1e-6 then axis.Unit else Vector3.new(0, 0, 1)
	local o = Vector3.new(lane.origin.X, 0, lane.origin.Z)
	local a0 = (Vector3.new(prev.X, 0, prev.Z) - o):Dot(axis)
	local a1 = (Vector3.new(cur.X, 0, cur.Z) - o):Dot(axis)
	if a1 >= a0 then
		return nil
	end
	local across = ((Vector3.new(cur.X, 0, cur.Z) - o) - axis * a1).Magnitude
	if across > Config.Zones.REGION.ROOM_WIDTH / 2 then
		return nil
	end
	local hit = nil
	for n = 1, Config.Zones.count() do
		local g = Config.Zones.gateZ(n)
		if a0 >= g and a1 < g then
			hit = n
		end
	end
	return hit
end

-- The Entered payload for zone n (live odds: a Rare Rush there shows the rush row). first adds odds and homeShare.
function Zones.enteredPayload(zone: number, first: boolean): any
	local R = roamSys()
	local rushOn = type(R.rushOn) == "function" and R.rushOn(zone) or false
	local titanOn = R.get(Ids.roamer(zone, "titan")) ~= nil
	local out: any = {
		zone = zone,
		first = first,
		power = Config.Zones.POWER[Ids.creature(zone, 1)] or 0,
		rush = if rushOn then true else nil,
		titan = if titanOn then true else nil,
	}
	if first then
		out.odds = Zones.oddsRow(zone, rushOn) -- six percents, tiers 1..6 (the Starter is never in it)
		out.homeShare = Zones.mixRow(zone, rushOn)[zone]
	end
	return out
end

local lastPos: { [Player]: { root: Instance, pos: Vector3 } } = {}
local enteredAt: { [number]: { [number]: number } } = {} -- UserId -> zone -> Zones.now() of the last send
local function skip(why: string)
	Zones.stats.enteredSkipped[why] = (Zones.stats.enteredSkipped[why] or 0) + 1
end

local FightSys: any = nil
local function fighting(player: Player): boolean
	if not FightSys then
		local ok, m = pcall(require, script.Parent.Fight)
		FightSys = if ok then m else false
	end
	return FightSys and type(FightSys.get) == "function" and FightSys.get(player) ~= nil or false
end

-- One player's crossing, if any (called 10 times a second from start, and directly by checks).
function Zones.checkEntered(player: Player, prev: Vector3, cur: Vector3): any?
	local zone = Zones.crossing(prev, cur)
	if not zone then
		return nil
	end
	local p = Session.get(player) :: any
	if not p then
		skip("profile")
		return nil
	end
	if p.carry ~= nil then
		skip("carrying")
		return nil
	end
	if fighting(player) then
		skip("fighting")
		return nil
	end
	local M = Config.Zones.M5
	local t = Zones.now()
	local byZone = enteredAt[player.UserId]
	if not byZone then
		byZone = {}
		enteredAt[player.UserId] = byZone
	end
	if byZone[zone] and t - byZone[zone] < M.ENTERED_DEBOUNCE_S then
		skip("debounce")
		return nil
	end
	byZone[zone] = t
	local seen = p.zonesSeen or {}
	local first = not table.find(seen, zone)
	if first then
		local ok = Session.mutate(player, function(q: any)
			local list = table.clone(q.zonesSeen or {})
			if not table.find(list, zone) then
				table.insert(list, zone)
				table.sort(list)
			end
			q.zonesSeen = list
		end, Session.claim("Zones"))
		if not ok then
			warn("[HFB] Zones.Entered: zonesSeen write refused; the card shows, and shows again next time")
		end
	end
	local payload = Zones.enteredPayload(zone, first)
	local log = Zones.stats.entered
	table.insert(log, { userId = player.UserId, zone = zone, first = first, at = t, payload = payload })
	if #log > 100 then
		table.remove(log, 1)
	end
	Analytics.trip(player, "EnteredZone") -- AN-1
	if typeof(zone) == "number" and zone >= 2 then
		Analytics.firstTime(player, "EnteredZone" .. zone) -- REL-AN-2 (FirstTime, once ever; zone 1 is the onboarding step EnteredZone1)
	end
	if player.Parent == Players then
		Net.fire("Zones", "Entered", player, payload)
	end
	return payload
end

-- For checks: forget a player's debounce (so a check can cross the same gate again at once).
function Zones.resetEnteredForCheck(player: Player)
	enteredAt[player.UserId] = nil
	lastPos[player] = nil
end

local function pollEntered()
	for _, player in ipairs(Players:GetPlayers()) do
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local last = lastPos[player]
			local pos = root.Position
			if last and last.root == root then
				Zones.checkEntered(player, last.pos, pos)
				-- AN-1: Trip.PastHazard = a carrier crossed a gate line homeward (the hazard bands lie between the gates)
				local pp = Session.get(player) :: any
				if pp and pp.carry ~= nil and Zones.crossingHome(last.pos, pos) then
					Analytics.trip(player, "PastHazard")
				end
			end
			lastPos[player] = { root = root, pos = pos }
		else
			lastPos[player] = nil
		end
	end
end

-- ---------------------------------------------------------------- hooks
local function onSetZonesBeaten(v: any)
	if typeof(v) ~= "string" then
		return
	end
	local list = {}
	for n in string.gmatch(v, "%d+") do
		local z = tonumber(n) :: number
		if Config.Zones.isLive(z) and not table.find(list, z) then -- M7.5: zone 7 only while ZONE7 is on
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
		Net.get("Zones", "Clock"):FireClient(p, { serverTime = Zones.now(), offset = Zones.clockOffset() })
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(onJoin, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		availableAt[p] = nil
		lastPos[p] = nil -- (enteredAt stays by UserId: a rejoin within the debounce is the same player)
	end)

	-- M5-Z-2: the gate crossings (Zones.Entered), 10 times a second
	local acc = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.1 then
			acc = 0
			pollEntered()
		end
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
