--!strict
-- Systems/Roam: the roaming bosses of every zone, server-owned legs (F1 rarity mix + F5 roaming). Filled by
-- M3-F1-1+F5-1 (scripter, 2026-11-28) from the M3-FC-1 stub. Spec: requirements/m3-feedback-design.md 1-2 (D);
-- contract: requirements/m3-feedback-contract.md sections 1, 3, 6; evidence: verification/m3-f1-f5-server.md.
--
-- Per zone (D 2.2): one anchor 'z<z>_anchor' (always the zone's Common, never leaves) + Config.Zones.ROAM.ROLLING
-- rolling roamers 'z<z>_roam<k>' (each lives ROAM.LIFE_S, staggered by STAGGER_S, then a 0.5 s leave and the next roll
-- appears at least SPAWN_AWAY from every player in the zone). A Titan 'z<z>_titan' comes and goes through Events.
--
-- M5-Z-2 (scripter, opus, 2026-11-28; G7 "zones longer ... just a few and if captured it respawns"; m5-design 2.3,
-- m5-economy.md 4 and 10; evidence verification/m5-z2-roam.md). With Config.Zones.M5_LAYOUT on:
--   * Anchors from Config.Zones.M5.ANCHORS: zone 1 has two, 'z1_anchor' (Chomp Frog, the Common) and 'z1_anchor2' (the
--     punching-bag boss z1_t0, the tutorial's first fight: walks LEASH studs around (ALONG, ACROSS) at SPEED). Zones 2-6
--     one. Anchors stay PER PLAYER: a win hides it for that player for ANCHOR_BACK_S (Zones.RoamBeaten backAt).
--   * 2 rolling a zone (live 3; zone 1: 4). CAPTURE (TEAM CALL M5-GD-3, per server, m5-economy.md 4): the first win on
--     a roll captures it; no new fight may start on it ('beaten' for everyone); once every fight running on it has
--     ended it leaves for everyone (x = true, the 0.5 s burst) and the next roll appears Config.Zones.M5.RESPAWN_S
--     after the leave, SPAWN_AWAY from every player, with a fresh life. A fight already running finishes and wins its
--     own copy (its creature was taken at its start). The beaten list stays keyed by UserId (M3-06 SF1).
--   * MIN_LIVE is the zone's full count (TEAM CALL M5-Z2-1): a natural end of life leaves only while the whole zone is
--     live; captures are never held back.
--   * Rare Rush: Roam.setRush adds Config.Events.RUSH.ROLLING - ROLLING extra rollers to the zone at its start (phased
--     RUSH.STAGGER_S apart from the others); after the rush an extra finishes its life and is removed, not re-rolled.
--   * Titan: spawns in the room's far half (Config.Zones.M5.TITAN_SPAWN: along 110..190, AWAY studs from every player),
--     then roams the whole area as before.
-- M5 W1-FIX (scripter-w1fix, 2026-11-29; the orchestrator's look item 1, TEAM CALL M5-W1F-1): a roamer NOTICES a player
-- inside its fight range + ROAM.NOTICE.PAD: a notice leg (n = true; stands, faces them) for NOTICE.HOLD_S, one player per
-- boss and one boss per player, then NOTICE.COOLDOWN_S of walking; and its legs keep the boss's half-extent +
-- ROAM.AVOID.CLEAR from every player root (new legs, and a sidestep when a player is on the remaining leg).
-- REL-BOSS-1 (scripter-boss-lock, 2026-12-01; the manager: "when one player is fighting a boss, another player in server should NOT
-- be able to fight that same boss ... one boss per player if captured that's it. first come first served"). REPLACES the per-player
-- anchors (M5-GD-3 / M5-D1-3) and the "others may start fights on it too" rule below, for every roamer (rolling, anchors, the bag
-- boss, the tutorial spares) EXCEPT THE TITAN (REL-BOSS-2, the manager: "exempt the titan"): a Titan keeps M4-F10-1 exactly (many
-- fights at once, each player beats it once, a win removes nothing; it leaves when its event ends):
--   * ONE FIGHTER: Roam.hold is exclusive (returns false when another fight holds it or it is captured); Fight refuses 'taken'.
--     The held leg (f = true) is what every client reads as "in a fight" (no FIGHT prompt, no ring, the beaten ghost look).
--   * ONE CAPTURE: the first win captures any roamer; it leaves for everyone at the fight's release (x = true) and the next roll
--     (an anchor: the same creature) arrives RESPAWN_S later. Studio: an anchor's respawn reads the PadFastBack hook when set.
--   * FREED AT ONCE: a loss, run, death or leave releases the hold (Fight.onEnd); a hold whose player left or whose fight is over
--     is swept on the next step (never a stuck boss).
--   * Tutorial spares (Roam.spawnSpare, Config.Tutorial.SPARE): extra bag bosses 'z1_anchor3..' for new players whose target was
--     taken; shared like any boss; removed (never respawned) when captured or retired by Systems/Tutorial; capped per server.
-- The server decides everything: the roll (Zones.rollCreature, the ONE roll function), every leg, where a roamer is at
-- any server time (Shared/Roam.at on the last leg: nothing per frame), who has beaten which roll, holds, respawns.
-- Server instances: NONE per roamer. Clients draw each roamer as a clone of the Persistent Boss_* template models
-- (tag HFB_Boss; M2-34), so nothing here streams. The server reads the templates only for each creature's box.
--
-- Remotes sent (Net.lua Zones family):
--   Zones.Roam (every player): batched, at most one send per Heartbeat, legs that changed in that step; full = true to
--     a joining player (and after a character respawn), and to all when a Titan arrives or leaves.
--   Zones.RoamBeaten (owner): { full?, beaten = { { id, backAt? } }, cleared? } on join (full), after a win, and
--     `cleared` when a roll that player had beaten is replaced.
-- c2s: none here. Fight.Start { roamerId } is Systems/Fight's start entry, which calls Roam.get / positionAt /
--   inRange / hold / spotArea / extent and Zones.isOpen (the loss cooldown).
--
-- A fight (D 2.3/2.5): Roam.hold(id, fightId, player) freezes the roamer for EVERYONE (a leg with f = true, s = 0,
-- facing its fighter). REL-BOSS-1: ONE fight at a time (the hold is exclusive; others are refused 'taken').
-- Its life is extended while any fight on it runs, at most ROAM.FIGHT_EXTEND_MAX_S past its end; after the last fight
-- (Fight.onEnd -> release) it pauses, then walks on, or leaves at once if its life is over.
--
-- Hooks honoured: ForceRoam ('<roamerId>=<creatureId>': that rolling roamer re-rolls into this creature now),
-- RoamLife (seconds: replaces ROAM.LIFE_S, stagger scales with it), PadFastBack (the anchor's back time, as pads).
--
-- API (others call these; names are the contract's):
--   Roam.list() -> { roamerId }                    live roamers, sorted
--   Roam.get(id) -> { id, zone, kind, k?, creatureId, variant?, power, endsAt?, rollId, held }?
--   Roam.positionAt(id, serverTime) -> Vector3?     ground point under the boss (feet), from the current leg
--   Roam.inRange(id, pos, now) -> (ok, flatDistance, allowed)   the Fight.Start range test (D 2.4 + SLACK + LAG_S)
--   Roam.hold(id, fightId, player?) / Roam.release(id, fightId)
--   Roam.isBeaten(player, id) -> boolean; Roam.markBeaten(player, id) -> creatureId? (Zones.markBeaten calls it)
--   Roam.extent(id | creatureId) -> { half, sizeX, sizeY, sizeZ, H }   the creature's box (stand-in and Titan scale)
--   Roam.rect(zone) / Roam.blocks(zone) -> the roam area and keep-outs (Shared/Roam shapes)
--   Roam.padView(id) -> the pad-shaped view Zones.pad gives for a roamer id
--   Roam.roll(zone, rush?) -> creatureId            one roll (ZONE_MIX x ROLL_ODDS), the distribution check calls it
--   Roam.spawnTitan(zone, creatureId, lifeS) -> roamerId?, Roam.removeTitan(), Roam.setRush(zone, endsAt?) (Events)
--   Roam.payload(full?) / Roam.legPayload(id)      for checks; Roam.stats (sends, entries, bytes, spawns, leaves)
--   Roam.spawnGiant(endsAt, loop?) -> roamerId?, Roam.removeGiant(), Roam.giantLoop() (Systems/Giant, M7)
-- M7 (scripter A, W1; requirements/m7-contract.md section 4; m7-numbers 1.1): the giant of the Boss Hours, roamer 'z1_giant' (kind
-- 'giant', creature sp_giant). ONE extra roamer in zone 1's far half on a FIXED loop (Config.Giant.LOOP_POINTS waypoints fitted to the
-- room's keep-outs, WALK_SPEED, LOOP_PAUSE_S at each), shared like the Titan (REL-BOSS-2): many fights at once (Roam.hold is not
-- exclusive), never 'taken', never captured, never counted in a zone's live count, never in a roll, Rare Rush never touches it. It
-- notices nobody and steps around nobody. Its box is its template scaled to Config.Giant.ROOM_HEIGHT. It leaves at its endsAt (the
-- Boss Hour's end in this module's clock), held fights or not after FIGHT_EXTEND_MAX_S, or at Roam.removeGiant; a running fight keeps
-- its creature. Off (flags GIANT / BOSS_HOURS) nothing calls spawnGiant, so none of this runs.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local TestHooks = require(Shared.TestHooks)
local RoamMath = require(Shared.Roam)
local Zones = require(script.Parent.Zones)

type Leg = { id: string, a: Vector3, b: Vector3, t: number, s: number, p: number, e: number?, f: boolean?, x: boolean?, n: boolean? }
type Roamer = {
	id: string,
	zone: number,
	kind: string, -- 'anchor' | 'roam' | 'titan' | 'giant' (M7)
	k: number?,
	creatureId: string,
	variant: string?,
	rollId: number,
	endsAt: number?, -- life end (nil = the anchor)
	hardEnd: number?, -- endsAt + FIGHT_EXTEND_MAX_S: it leaves at this time even mid-fight
	leg: Leg,
	gone: boolean, -- between its leave and the next roll's arrival
	nextAt: number?, -- server time the next roll arrives (while gone)
	holds: { [number]: Player | boolean },
	nHolds: number,
	rng: Random,
	-- M5-Z-2
	fixed: string?, -- an anchor's creature (Config.Zones.M5.ANCHORS; the zone's Common when nil)
	area: any?, -- its own walk area inside the zone's (the bag boss's leash); nil = the zone's roam area
	speed: number?, -- its own walk speed (the bag boss: 3); nil = by tier
	extra: boolean?, -- a Rare Rush extra roller: removed at the end of a life once the rush is over
	captured: number?, -- UserId of the first winner of THIS roll (it leaves once its fights end; no new fights)
	capturedGone: boolean?, -- gone because it was captured (the next roll comes RESPAWN_S after the leave)
	leftAt: number?, -- server time of the last leave
	-- M5 W1-FIX (Config.Zones.ROAM.NOTICE / AVOID)
	notice: { player: Player, untilT: number, refaceAt: number }?, -- noticing this player (standing, facing them)
	noticeReady: number?, -- server time it may notice someone again (the cooldown after a notice)
	sidestepAt: number?, -- server time it may re-pick its waypoint around a player again
	-- REL-BOSS-1
	spare: boolean?, -- a tutorial spare bag boss: removed (not respawned) after its leave
	retire: boolean?, -- a spare asked to go: it leaves at its release (or now when nothing holds it)
	-- M7: the giant's fixed loop and where it is on it
	loop: { Vector3 }?,
	loopIdx: number?,
}

local Roam = {}

-- What checks read.
local function freshStats(): any
	return { sends = 0, fullSends = 0, entries = 0, bytes = 0, spawns = 0, leaves = 0, legs = 0, holds = 0, started = 0, captures = 0, extras = 0, respawns = {} }
end
Roam.stats = freshStats()

local roamers: { [string]: Roamer } = {}
local rects: { [number]: any } = {}
local blocksByZone: { [number]: { any } } = {}
local rush: { [number]: number } = {} -- zone -> server time the Rare Rush ends
local pending: { [string]: boolean } = {} -- ids whose leg changed since the last send
local pendingFull = false
-- beaten[userId][id] = rollId (a roll: once per roll); anchorBack[userId][id] = server time it is back. Keyed by
-- UserId and kept across a leave for the server's life (M3-06 SF1: a rejoin on the same server is the same player, so
-- it cannot beat the same roll twice). Bounded: arrive() drops a roll's entries when it re-rolls, and a leave drops the
-- leaver's entries that no longer count (an older roll, an anchor already back).
local beaten: { [number]: { [string]: number } } = {}
local anchorBack: { [number]: { [string]: number } } = {}
-- the fight each player runs on a roamer (a win marks the roll that was fought)
local fightOf: { [Player]: { id: string, rollId: number, creatureId: string, fightId: number } } = {}
local extents: { [string]: any } = {}
-- M5 W1-FIX: which boss is noticing each player (one boss at a time per player; cleared at the notice's end and on leave)
local noticing: { [Player]: string } = {}
local started = false
local FightMod: any = nil -- REL-BOSS-1: Systems/Fight (set in Roam.start; the stale-hold sweep reads Fight.get)
local rollRng = Random.new()

-- Roam.simulate sets this for the length of a non-yielding run on a private copy of the state (never otherwise).
local clockOverride: number? = nil
local function now(): number
	return clockOverride or Zones.now()
end

local function R(): any
	return Config.Zones.ROAM
end

local function lifeS(): number
	local v = TestHooks.get("RoamLife")
	return if Net.isNumber(v, 1, 3600) then v else R().LIFE_S
end

local function band(r: Roamer): any
	if r.variant == "titan" then
		return "titan"
	end
	local _, tier = Ids.parseCreature(r.creatureId)
	-- the Starter (z1_t0, tier 0) pauses like a tier 1 boss; its speed is its own (Config.Zones.M5.ANCHORS)
	return if tier and tier >= 1 then tier else 1
end

local function speedOf(r: Roamer): number
	return r.speed or R().SPEED[band(r)] or R().SPEED[1]
end

-- ---------------------------------------------------------------- M5-Z-2: the M5 layout's rules
local function m5(): boolean
	return Config.Zones.m5Live()
end

-- The live count of a zone when nothing is leaving or respawning (Config.Zones.ROAM.MIN_LIVE, TEAM CALL M5-Z2-1).
function Roam.minLive(zone: number): number
	local by = R().MIN_LIVE_BY_ZONE
	return (by and by[zone]) or R().MIN_LIVE
end

-- The anchors of a zone, in roamer order: { { k = nil | 2, creatureId, ALONG?, ACROSS?, LEASH?, SPEED? } }.
local function anchorsOf(zone: number): { any }
	local rows = m5() and Config.Zones.M5.ANCHORS and Config.Zones.M5.ANCHORS[zone]
	local out = {}
	if rows and #rows > 0 then
		for i, row in ipairs(rows) do
			local a = table.clone(row)
			a.k = if i == 1 then nil else i
			a.creatureId = a.creatureId or Ids.creature(zone, 1)
			table.insert(out, a)
		end
	else
		table.insert(out, { creatureId = Ids.creature(zone, 1) })
	end
	return out
end
Roam.anchorsOf = anchorsOf

local function respawnS(): number
	local v = m5() and Config.Zones.M5.RESPAWN_S
	return if type(v) == "number" then v else R().LEAVE_S
end

local function capturesOn(): boolean
	return m5() and type(Config.Zones.M5.RESPAWN_S) == "number"
end

-- REL-BOSS-1: a captured roamer's respawn time. An anchor reads the PadFastBack hook (Studio: the checks' "the anchor is back in
-- N s", formerly its per-player back time) when it is set.
local function respawnFor(r: any): number
	if r.kind == "anchor" then
		local fast = TestHooks.get("PadFastBack")
		if Net.isNumber(fast, 0, 3600) then
			return fast
		end
	end
	return respawnS()
end

-- Rare Rush rollers (Config.Events.RUSH.ROLLING / STAGGER_S; M5 only): nil when there are no extras.
local function rushCfg(): (number?, number?)
	local E = (Config :: any).Events and (Config :: any).Events.RUSH
	if not m5() or not E or type(E.ROLLING) ~= "number" then
		return nil, nil
	end
	return E.ROLLING, (if type(E.STAGGER_S) == "number" then E.STAGGER_S else R().STAGGER_S)
end

-- ---------------------------------------------------------------- the roll
-- M7.5 (M75-ZONES): the third draw (which of a tier's two creatures) comes from the same stream, and only when the tier has two
-- (Zones.rollCreature calls it then), so the six zones' stream is unchanged.
local function drawRoll(): number
	return rollRng:NextNumber()
end
function Roam.roll(zone: number, rushOn: boolean?): string
	local isRush = if rushOn ~= nil then rushOn else (rush[zone] ~= nil and now() < rush[zone])
	return Zones.rollCreature(zone, rollRng:NextNumber(), rollRng:NextNumber(), isRush, drawRoll)
end

-- A roll with a caller's Random (the 10,000-roll check, reproducible with a seed).
function Roam.rollWith(rng: Random, zone: number, rushOn: boolean?): string
	return Zones.rollCreature(zone, rng:NextNumber(), rng:NextNumber(), rushOn, function(): number
		return rng:NextNumber()
	end)
end

-- Events (Rare Rush start and end). M5: at a start the zone gets its extra rollers (Config.Events.RUSH.ROLLING in all,
-- defined below with the roamers: addExtrasFor); at the end nothing is taken away: each extra finishes its life.
local addExtrasFor: ((number, number) -> ())? = nil
function Roam.setRush(zone: number, endsAt: number?)
	rush[zone] = endsAt
	if endsAt and addExtrasFor and started then
		(addExtrasFor :: any)(zone, now())
	end
end

-- ---------------------------------------------------------------- the area
local function flatUnit(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-6 then f.Unit else Vector3.new(0, 0, 1)
end

-- From REGION on the strip's frame (no HFB_RoamArea box for that zone).
local function fallbackRect(zone: number): any
	local G = Config.Zones.REGION
	local F = R().FALLBACK_AREA
	local lane = Config.Zones.LANE
	local axis = flatUnit(lane.axis)
	local gate = Vector3.new(lane.origin.X, F.GROUND_Y, lane.origin.Z) + axis * (F.GATE_FIRST + F.GATE_STEP * (zone - 1))
	local centre = gate + axis * ((G.ROAM_ALONG_MIN + G.ROAM_ALONG_MAX) / 2)
	return {
		cf = CFrame.lookAt(centre, centre + axis),
		halfX = G.ROAM_HALF_WIDTH,
		halfZ = (G.ROAM_ALONG_MAX - G.ROAM_ALONG_MIN) / 2,
		zone = zone,
		source = "fallback",
	}
end

-- From the zone's box: the box's footprint on the floor it stands on (its bottom face). Along = the box side closer to
-- the lane axis. Its size is compared with REGION (BOX_TOLERANCE); a mismatch warns and the box is still used.
local function boxRect(zone: number, box: BasePart): any
	local G = Config.Zones.REGION
	local cf = box.CFrame
	local bottom = cf.Position - cf.UpVector * (box.Size.Y / 2)
	local axis = flatUnit(Config.Zones.LANE.axis)
	-- keep the box's own frame; halfZ is the side along the lane
	local look = flatUnit(cf.LookVector)
	local right = flatUnit(cf.RightVector)
	local halfAlongLook, halfAlongRight = box.Size.Z / 2, box.Size.X / 2
	local rcf, halfX, halfZ
	if math.abs(look:Dot(axis)) >= math.abs(right:Dot(axis)) then
		rcf, halfX, halfZ = CFrame.lookAt(bottom, bottom + look), halfAlongRight, halfAlongLook
	else
		rcf, halfX, halfZ = CFrame.lookAt(bottom, bottom + right), halfAlongLook, halfAlongRight
	end
	local wantX, wantZ = G.ROAM_HALF_WIDTH, (G.ROAM_ALONG_MAX - G.ROAM_ALONG_MIN) / 2
	local tol = R().BOX_TOLERANCE / 2
	if math.abs(halfX - wantX) > tol or math.abs(halfZ - wantZ) > tol then
		warn(("[HFB] Roam: zone %d HFB_RoamArea is %.1f x %.1f (across x along), REGION says %.1f x %.1f; using the box"):format(zone, 2 * halfX, 2 * halfZ, 2 * wantX, 2 * wantZ))
	end
	return { cf = rcf, halfX = halfX, halfZ = halfZ, zone = zone, source = "box" }
end

-- M7.5 (M75-ZONES; m7.5-contract.md section 1): the zones that exist now are 1..Config.Zones.count() (6; 7 while ZONE7 is on), and
-- GetTagged also returns the FlagWorld pieces held in ServerStorage (zone 7's box and keep-outs while ZONE7 is off): a box or block
-- counts only while it is a descendant of Workspace and its Zone is live.
local function inWorld(b: Instance): boolean
	return b:IsDescendantOf(workspace)
end

local function readWorld()
	local boxes: { [number]: BasePart } = {}
	local count = Config.Zones.count()
	for _, b in ipairs(CollectionService:GetTagged(Config.Zones.ROAM_AREA_TAG)) do -- stream-ok: server
		local z = b:GetAttribute("Zone")
		if b:IsA("BasePart") and inWorld(b) and Config.Zones.isLive(z) then
			if boxes[z] then
				warn(("[HFB] Roam: zone %d has more than one %s; using the first"):format(z, Config.Zones.ROAM_AREA_TAG))
			else
				boxes[z] = b
			end
		end
	end
	for zone = 1, count do
		rects[zone] = if boxes[zone] then boxRect(zone, boxes[zone]) else fallbackRect(zone)
		blocksByZone[zone] = {}
	end
	for _, b in ipairs(CollectionService:GetTagged(Config.Zones.ROAM_BLOCK_TAG)) do -- stream-ok: server
		if b:IsA("BasePart") and inWorld(b) then
			local shape = { cf = b.CFrame, halfX = b.Size.X / 2, halfZ = b.Size.Z / 2 }
			local z = b:GetAttribute("Zone")
			local zoned = Net.isInt(z, 1, Ids.ZONE_MAX) -- a block that names a zone belongs to that zone only (live or not)
			for zone = 1, count do
				if (zoned and z == zone) or (not zoned and RoamMath.inRect(rects[zone], b.Position, math.max(shape.halfX, shape.halfZ))) then
					table.insert(blocksByZone[zone], shape)
				end
			end
		end
	end
end

function Roam.rect(zone: number): any
	if not rects[zone] then
		readWorld()
	end
	return rects[zone]
end

function Roam.blocks(zone: number): { any }
	if not blocksByZone[zone] then
		readWorld()
	end
	return blocksByZone[zone]
end

-- M5-Z-2: places in a zone's own frame. `along` = studs past the zone's gate (lane axis), `across` = world X offset
-- from the lane centre line (m5-world-fill.md: v = X - 206; the bag boss's ACROSS -14 is X 192). The roam area's
-- centre is at along ROAM_ALONG_MIN + halfZ on the centre line (both the fallback and the builder's box).
local function zonePoint(rect: any, along: number, across: number): Vector3
	local axis = flatUnit(Config.Zones.LANE.axis)
	local acrossDir = flatUnit(Vector3.yAxis:Cross(axis)) -- +X for the +Z lane
	local mid = Config.Zones.REGION.ROAM_ALONG_MIN + rect.halfZ
	return (rect.cf :: CFrame).Position + axis * (along - mid) + acrossDir * across
end
Roam.zonePoint = zonePoint

-- The part of `rect` inside the flat box spanned by world points p0 and p1 (the box is lane-aligned, so it is
-- axis-aligned in the rect's own frame). The rect itself when the overlap is under 2 studs a side.
local function subRect(rect: any, p0: Vector3, p1: Vector3, tag: string): any
	local cf = rect.cf :: CFrame
	local a, b = cf:PointToObjectSpace(p0), cf:PointToObjectSpace(p1)
	local x0, x1 = math.max(-rect.halfX, math.min(a.X, b.X)), math.min(rect.halfX, math.max(a.X, b.X))
	local z0, z1 = math.max(-rect.halfZ, math.min(a.Z, b.Z)), math.min(rect.halfZ, math.max(a.Z, b.Z))
	if x1 - x0 < 2 or z1 - z0 < 2 then
		return rect
	end
	return { cf = cf * CFrame.new((x0 + x1) / 2, 0, (z0 + z1) / 2), halfX = (x1 - x0) / 2, halfZ = (z1 - z0) / 2, zone = rect.zone, source = tostring(rect.source) .. "+" .. tag }
end

-- An anchor's leash: LEASH studs either way of (ALONG, ACROSS), clipped to the zone's roam area.
local function leashArea(zone: number, a: any): any?
	if type(a.ALONG) ~= "number" or type(a.ACROSS) ~= "number" or type(a.LEASH) ~= "number" then
		return nil
	end
	local rect = Roam.rect(zone)
	local axis = flatUnit(Config.Zones.LANE.axis)
	local acrossDir = flatUnit(Vector3.yAxis:Cross(axis))
	local c = zonePoint(rect, a.ALONG, a.ACROSS)
	local d = axis * a.LEASH + acrossDir * a.LEASH
	return subRect(rect, c - d, c + d, "leash")
end

-- The Titan's spawn area (M5: the room's far half, Config.Zones.M5.TITAN_SPAWN along ALONG_MIN..ALONG_MAX, full width).
function Roam.titanSpawnArea(zone: number): any
	local rect = Roam.rect(zone)
	local T = m5() and Config.Zones.M5.TITAN_SPAWN
	if not T then
		return rect
	end
	local axis = flatUnit(Config.Zones.LANE.axis)
	local acrossDir = flatUnit(Vector3.yAxis:Cross(axis))
	local w = acrossDir * (rect.halfX + 1)
	return subRect(rect, zonePoint(rect, T.ALONG_MIN, 0) - w, zonePoint(rect, T.ALONG_MAX, 0) + w, "far")
end

-- Where a roamer may walk: its own area (the bag boss's leash) or the zone's roam area.
local function areaOf(r: Roamer): any
	return r.area or Roam.rect(r.zone)
end
Roam.areaOf = function(id: string): any?
	local r = roamers[id]
	return if r then areaOf(r) else nil
end

-- ---------------------------------------------------------------- boxes (fight range and fight spot)
local function template(baseId: string): Model?
	for _, m in ipairs(CollectionService:GetTagged("HFB_Boss")) do -- stream-ok: server
		if m:IsA("Model") and m:GetAttribute("CreatureId") == baseId and m:IsDescendantOf(workspace) then
			return m
		end
	end
	return nil
end

local function creatureExtent(creatureId: string): any
	local e = extents[creatureId]
	if e then
		return e
	end
	local Skin = require(Shared.Skin) :: any
	local row = nil
	pcall(function()
		row = Skin.creature(creatureId)
	end)
	local baseId = if row and row.baseId then row.baseId else creatureId
	local scale = if row and type(row.scale) == "number" then row.scale else 1
	local m = template(baseId)
	if m then
		local _, size = m:GetBoundingBox()
		local h = m:GetAttribute("H")
		local H = (if typeof(h) == "number" and h > 0 then h else size.Y) * scale
		e = { sizeX = size.X * scale, sizeY = size.Y * scale, sizeZ = size.Z * scale, H = H, source = "template" }
	else
		local H = if row and type(row.heightStuds) == "number" then row.heightStuds else 4
		local w = H * R().EXTENT_FALLBACK.WIDTH_PER_H
		e = { sizeX = w, sizeY = H, sizeZ = w, H = H, source = "fallback" }
	end
	e.half = RoamMath.groundHalf(e.sizeX, e.sizeZ)
	-- a fallback is not cached: the templates may load after the first fight request
	if e.source == "template" then
		extents[creatureId] = e
	end
	return e
end

-- The box of a roamer (by id; a Titan x Config.Events.TITAN.SCALE) or of a creature id.
function Roam.extent(idOrCreature: string): any
	local r = roamers[idOrCreature]
	local e = creatureExtent(if r then r.creatureId else idOrCreature)
	if r and r.variant == "titan" then
		local T = (Config :: any).Events and (Config :: any).Events.TITAN
		local s = if T and type(T.SCALE) == "number" then T.SCALE else 1
		return { sizeX = e.sizeX * s, sizeY = e.sizeY * s, sizeZ = e.sizeZ * s, H = e.H * s, half = e.half * s, source = e.source }
	end
	if r and r.kind == "giant" then
		-- M7: the giant in the room is Config.Giant.ROOM_HEIGHT tall (its template, or the skin's stand-in, scaled to it)
		local G = (Config :: any).Giant
		local want = if G and type(G.ROOM_HEIGHT) == "number" and G.ROOM_HEIGHT > 0 then G.ROOM_HEIGHT else e.H
		local s = want / math.max(e.H, 0.1)
		return { sizeX = e.sizeX * s, sizeY = e.sizeY * s, sizeZ = e.sizeZ * s, H = want, half = e.half * s, source = e.source }
	end
	return e
end

-- ---------------------------------------------------------------- sending
-- Approximate wire bytes of a value (Roblox's remote encoding: about 1 type byte + payload; strings length-prefixed;
-- table keys are strings). For the payload-size report only.
local function wireBytes(v: any): number
	local ty = typeof(v)
	if ty == "string" then
		return 2 + #v
	elseif ty == "number" then
		return 9
	elseif ty == "boolean" then
		return 2
	elseif ty == "Vector3" then
		return 13
	elseif ty == "table" then
		local n = 2
		for k, x in pairs(v) do
			n += wireBytes(k) + wireBytes(x)
		end
		return n
	end
	return 1
end
Roam.wireBytes = wireBytes

-- One leg entry for the wire (c and v when `withCreature`; the gone flag x while it is between lives).
local function entry(r: Roamer, withCreature: boolean): any
	if r.gone then
		return { id = r.id, a = r.leg.b, b = r.leg.b, t = r.leg.t, s = 0, p = r.leg.p, x = true }
	end
	local l = r.leg
	local e: any = { id = r.id, a = l.a, b = l.b, t = l.t, s = l.s, p = l.p, e = r.endsAt }
	if l.f then
		e.f = true
	end
	if (l :: any).n then
		e.n = true -- M5 W1-FIX: a notice leg (standing, facing the player it noticed)
	end
	if withCreature then
		e.c = r.creatureId
		e.v = r.variant
	end
	return e
end

function Roam.legPayload(id: string): any
	local r = roamers[id]
	return if r then entry(r, true) else nil
end

function Roam.payload(full: boolean?): any
	local legs = {}
	local ids = {}
	for id in pairs(roamers) do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		table.insert(legs, entry(roamers[id], true))
	end
	return { full = if full then true else nil, legs = legs }
end

-- creature-bearing entries: a new roll's first leg (marked by markNew) carries c and v
local newRoll: { [string]: boolean } = {}
local function markDirty(id: string, isNew: boolean?)
	pending[id] = true
	if isNew then
		newRoll[id] = true
	end
end

local function sendTo(player: Player?, payload: any)
	local bytes = wireBytes(payload)
	Roam.stats.sends += 1
	Roam.stats.bytes += bytes
	Roam.stats.entries += #payload.legs
	if player then
		if player.Parent == Players then
			Net.fire("Zones", "Roam", player, payload)
		end
	else
		Net.fireAll("Zones", "Roam", payload)
	end
end

local function flush()
	if pendingFull then
		pendingFull = false
		table.clear(pending)
		table.clear(newRoll)
		Roam.stats.fullSends += 1
		sendTo(nil, Roam.payload(true))
		return
	end
	if next(pending) == nil then
		return
	end
	local legs = {}
	for id in pairs(pending) do
		local r = roamers[id]
		if r then
			table.insert(legs, entry(r, newRoll[id] == true))
		else
			table.insert(legs, { id = id, a = Vector3.zero, b = Vector3.zero, t = now(), s = 0, p = now(), x = true })
		end
	end
	table.clear(pending)
	table.clear(newRoll)
	sendTo(nil, { legs = legs })
end

local function sendFullTo(player: Player)
	Roam.stats.fullSends += 1
	sendTo(player, Roam.payload(true))
end

-- ---------------------------------------------------------------- per player "beaten"
local function byPlayer<T>(map: { [number]: { [string]: T } }, player: Player): { [string]: T }
	local m = map[player.UserId]
	if not m then
		m = {}
		map[player.UserId] = m
	end
	return m
end

function Roam.isBeaten(player: Player, id: string): boolean
	local r = roamers[id]
	if not r then
		return false
	end
	-- REL-BOSS-1: anchors are no longer per player (anchorBack is no longer written); every roamer follows the roll rule
	if r.captured ~= nil then
		return true -- M5: a captured roll takes no new fight from anyone (it leaves at its fight's release)
	end
	local b = beaten[player.UserId] and beaten[player.UserId][id]
	return b ~= nil and b == r.rollId
end

-- M5 capture (defined after leave(), below)
local capture: (Roamer, number) -> ()
-- M7: the giant's next loop leg and the way it faces on arrival / leave (defined with the loop, below)
local giantLeg: (Roamer) -> ()
local giantFace: () -> Vector3

-- After a fight win on a roamer (Zones.markBeaten, from Systems/Fight.finish). Returns the fought creature id.
function Roam.markBeaten(player: Player, id: string): string?
	local fo = fightOf[player]
	local r = roamers[id]
	local cid = if fo and fo.id == id then fo.creatureId elseif r then r.creatureId else nil
	local entryOut: any
	-- REL-BOSS-1: every roamer (anchors included) is captured by its first win, for everyone; a Titan is not (REL-BOSS-2, capture())
	local rid = if fo and fo.id == id then fo.rollId elseif r then r.rollId else 0
	byPlayer(beaten, player)[id] = rid
	entryOut = { id = id }
	if r and r.rollId ~= rid then
		entryOut = nil -- the fought roll is already gone: nothing to fade
	elseif r and not r.gone then
		capture(r, player.UserId) -- the first win takes this roll (it leaves at the fight's release)
	end
	if entryOut and player.Parent == Players then
		Net.fire("Zones", "RoamBeaten", player, { beaten = { entryOut } })
	end
	return cid
end

local function beatenPayload(player: Player): any
	local out = {}
	local t = now()
	for id, at in pairs(anchorBack[player.UserId] or {}) do
		if t < at then
			table.insert(out, { id = id, backAt = at })
		end
	end
	for id, rid in pairs(beaten[player.UserId] or {}) do
		local r = roamers[id]
		if r and r.rollId == rid and not r.gone then
			table.insert(out, { id = id })
		end
	end
	return { full = true, beaten = out }
end
Roam.beatenPayload = beatenPayload

-- ---------------------------------------------------------------- lives and legs
local function othersTargets(zone: number, except: string): { Vector3 }
	local out = {}
	for id, r in pairs(roamers) do
		if id ~= except and r.zone == zone and not r.gone then
			table.insert(out, r.leg.b)
		end
	end
	return out
end

local function playersInZone(zone: number): { Vector3 }
	local out = {}
	local rect = Roam.rect(zone)
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and RoamMath.inRect(rect, root.Position, R().PLAYER_IN_ZONE) then
			table.insert(out, root.Position)
		end
	end
	return out
end

local function seedFor(id: string, rollId: number, t: number): number
	return (RoamMath.hash(id) * 31 + rollId * 7919 + math.floor(t * 10)) % 2147483647
end

-- A new life at `t`: a roll (or the given creature), a spawn point, a standing first leg (it turns, then walks).
-- spawn (M5 Titan): { area, away } replaces the spawn area and SPAWN_AWAY for this arrival only.
-- M5 W1-FIX: end a notice's bookkeeping (the leg is the caller's)
local function dropNotice(r: Roamer)
	local nt = r.notice
	if nt then
		if noticing[nt.player] == r.id then
			noticing[nt.player] = nil
		end
		r.notice = nil
	end
end

local function arrive(r: Roamer, t: number, creatureId: string?, spawn: any?)
	dropNotice(r)
	r.noticeReady, r.sidestepAt = nil, nil
	if r.capturedGone and r.leftAt then
		-- M5-Z-2: what the respawn row of checks/Roam reads (bounded)
		local list = Roam.stats.respawns
		table.insert(list, { id = r.id, leftAt = r.leftAt, at = t })
		if #list > 200 then
			table.remove(list, 1)
		end
	end
	r.rollId += 1
	r.creatureId = creatureId or (if r.kind == "anchor" then (r.fixed or Ids.creature(r.zone, 1)) else Roam.roll(r.zone))
	r.rng = Random.new(seedFor(r.id, r.rollId, t))
	r.gone = false
	r.nextAt = nil
	r.holds = {}
	r.nHolds = 0
	r.captured = nil
	r.capturedGone = nil
	local rect = if spawn and spawn.area then spawn.area else areaOf(r)
	local P = R()
	if spawn and type(spawn.away) == "number" then
		P = { TRIES = R().TRIES, SPAWN_AWAY = spawn.away }
	end
	local at = RoamMath.pickSpawn(r.rng, rect, playersInZone(r.zone), Roam.blocks(r.zone), P)
	if r.kind == "roam" then
		r.endsAt = t + lifeS()
	end
	r.hardEnd = if r.endsAt then (r.endsAt :: number) + R().FIGHT_EXTEND_MAX_S else nil
	-- standing at the spawn point through the arrival burst, then the first leg chains from here
	r.leg = { id = r.id, a = at, b = at, t = t, s = 0, p = t + R().LEAVE_S, e = r.endsAt }
	Roam.stats.spawns += 1
	-- every player who had beaten this id's previous roll: it is no longer theirs to be faded
	for userId, m in pairs(beaten) do
		if m[r.id] ~= nil and m[r.id] ~= r.rollId then
			m[r.id] = nil
			if next(m) == nil then
				beaten[userId] = nil
			end
			local player = Players:GetPlayerByUserId(userId)
			if player then
				Net.fire("Zones", "RoamBeaten", player, { beaten = {}, cleared = { r.id } })
			end
		end
	end
	markDirty(r.id, true)
end

-- The end of a life (or a capture): the leave burst at once; the next roll LEAVE_S later, or Config.Zones.M5.RESPAWN_S
-- after a capture (M5-GD-3).
local function leave(r: Roamer, t: number)
	dropNotice(r)
	local pos = RoamMath.at(r.leg, t)
	r.leg = { id = r.id, a = pos, b = pos, t = t, s = 0, p = t, e = r.endsAt }
	r.gone = true
	r.leftAt = t
	r.capturedGone = r.captured ~= nil
	r.nextAt = t + (if r.capturedGone then respawnFor(r) else R().LEAVE_S)
	r.captured = nil
	Roam.stats.leaves += 1
	markDirty(r.id)
end

-- M5 capture (TEAM CALL M5-GD-3): the first win on a live roll. Idempotent. REL-BOSS-1: anchors and the bag boss are captured
-- too (they were per player). REL-BOSS-2: a Titan is NEVER captured (every player may beat it once, D 6.1 / M4-F10-1). If nothing
-- holds it any more it leaves now, else at its release (Roam.release) or, mid-fight past the extension cap, at hardEnd (step).
capture = function(r: Roamer, userId: number)
	if not capturesOn() or r.kind == "titan" or r.kind == "giant" or r.gone or r.captured ~= nil then
		return -- M7: the giant is never captured either (shared like the Titan)
	end
	r.captured = userId
	Roam.stats.captures += 1
	if r.nHolds == 0 then
		leave(r, now())
	end
end
Roam.captureForCheck = function(id: string, userId: number?) -- checks: a win by a stand-in player (Studio has one)
	local r = roamers[id]
	if r then
		capture(r, userId or -1)
	end
end

-- M5 W1-FIX: how close a leg may pass a player root: the boss's ground half-extent + AVOID.CLEAR (0 = no steering)
local function avoidClear(r: Roamer): number
	local A = R().AVOID
	if not A or clockOverride ~= nil then
		return 0 -- Roam.simulate (a private copy on a simulated clock) never reads the live players
	end
	return Roam.extent(r.id).half + A.CLEAR
end

local function newLeg(r: Roamer, avoid: { Vector3 }?)
	local leg = RoamMath.nextLeg(r.rng, r.leg, areaOf(r), othersTargets(r.zone, r.id), Roam.blocks(r.zone), R(), speedOf(r), band(r), avoid, if avoid then avoidClear(r) else nil)
	r.leg = leg :: Leg
	Roam.stats.legs += 1
	markDirty(r.id)
end

local function make(zone: number, kind: string, k: number?): Roamer
	local id = Ids.roamer(zone, kind, k)
	local r: Roamer = {
		id = id,
		zone = zone,
		kind = kind,
		k = k,
		creatureId = Ids.creature(zone, 1),
		rollId = 0,
		leg = { id = id, a = Vector3.zero, b = Vector3.zero, t = 0, s = 0, p = 0 },
		gone = true,
		holds = {},
		nHolds = 0,
		rng = Random.new(RoamMath.hash(id)),
	}
	roamers[id] = r
	return r
end

-- The stagger in force (STAGGER_S scaled with the RoamLife hook, as the lives are).
local function staggerS(base: number): number
	return base * lifeS() / R().LIFE_S
end

-- Every zone's anchors and rolling roamers at t (Roam.start and Roam.simulate). Rolling roamer k's first life ends
-- k x STAGGER_S from now (M5: 30, 60 s; M4: 15 .. 60 s).
local function spawnAll(t: number)
	local n = R().ROLLING
	local st = if m5() then staggerS(R().STAGGER_S) else lifeS() / n
	for zone = 1, Config.Zones.count() do -- M7.5: zone 7 (anchor z7_t1, two rolling) only while ZONE7 is on, read here at start
		for _, a in ipairs(anchorsOf(zone)) do
			local r = make(zone, "anchor", a.k)
			r.fixed = a.creatureId
			r.speed = if type(a.SPEED) == "number" then a.SPEED else nil
			r.area = leashArea(zone, a)
			arrive(r, t)
		end
		for k = 1, n do
			local r = make(zone, "roam", k)
			arrive(r, t)
			r.endsAt = t + math.min(lifeS(), st * k)
			r.hardEnd = r.endsAt :: number + R().FIGHT_EXTEND_MAX_S
			r.leg.e = r.endsAt
		end
	end
end

-- M5 Rare Rush extras: `count` more rolling roamers in the zone, each first life ending at the phase (a multiple of
-- `stagger` within one life from t) farthest from every other roller's end, so the zone turns over every `stagger`.
local function addExtras(zone: number, t: number, total: number, stagger: number)
	local life = lifeS()
	local st = staggerS(stagger)
	local base = R().ROLLING
	for k = base + 1, total do
		local id = Ids.roamer(zone, "roam", k)
		local have = roamers[id]
		if have then
			have.extra = true -- still alive from the last rush (or between lives): it simply carries on
		else
			local ends = {}
			for _, o in pairs(roamers) do
				if o.zone == zone and o.kind == "roam" and not o.gone and o.endsAt then
					table.insert(ends, (o.endsAt :: number) - t)
				end
			end
			local best, bestD = life, -1
			local j = 1
			while j * st <= life + 1e-6 do
				local c = j * st
				local d = math.huge
				for _, e in ipairs(ends) do
					local x = math.abs(((c - e) % life + life) % life)
					d = math.min(d, x, life - x)
				end
				if d > bestD then
					best, bestD = c, d
				end
				j += 1
			end
			local r = make(zone, "roam", k)
			r.extra = true
			arrive(r, t)
			r.endsAt = t + best
			r.hardEnd = r.endsAt :: number + R().FIGHT_EXTEND_MAX_S
			r.leg.e = r.endsAt
			Roam.stats.extras += 1
		end
	end
end
addExtrasFor = function(zone: number, t: number)
	local total, st = rushCfg()
	if total and st and total > R().ROLLING then
		addExtras(zone, t, total, st)
	end
end

-- A zone never runs below Config.Zones.ROAM.MIN_LIVE live bosses (anchor + 3 rolling: D 2.2/2.3 stagger the four
-- rolling roamers 15 s apart, so at most one is in its 0.5 s leave). Fight extensions and releases can bunch the ends
-- (found by the W3 gate: 2 live in a simulated hour); a roamer whose life is over waits for the one leaving to arrive.
-- Titans are extra and never counted or held back.
-- M5 (TEAM CALL M5-Z2-1): MIN_LIVE is the zone's full count, so a natural leave needs every other boss live (the floor
-- is MIN_LIVE - 1 during a leave). A capture never asks (it was won); Rare Rush extras count as live bosses.
local function canLeave(r: Roamer): boolean
	if r.kind == "titan" or r.kind == "giant" then
		return true
	end
	local n = 0
	for _, o in pairs(roamers) do
		if o.zone == r.zone and o.kind ~= "titan" and o.kind ~= "giant" and not o.gone then
			n += 1
		end
	end
	local floor = if m5() then Roam.minLive(r.zone) - 1 else R().MIN_LIVE
	return n - 1 >= floor
end

-- Is a Rare Rush running in this zone at server time t?
local function rushAt(zone: number, t: number): boolean
	return rush[zone] ~= nil and t < rush[zone]
end
function Roam.rushOn(zone: number): boolean
	return rushAt(zone, now())
end

-- ---------------------------------------------------------------- M5 W1-FIX: notice and avoid (Config.Zones.ROAM.NOTICE / AVOID)
-- Live player roots (alive characters), read once per step; empty inside Roam.simulate.
local function liveRoots(): { [Player]: Vector3 }
	local out = {}
	if clockOverride ~= nil then
		return out
	end
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if root and root:IsA("BasePart") and hum and hum.Health > 0 then
			out[p] = root.Position
		end
	end
	return out
end

local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function noticeLeg(r: Roamer, pos: Vector3, face: Vector3, t: number, untilT: number)
	r.leg = { id = r.id, a = pos, b = pos + face * R().HOLD_FACE, t = t, s = 0, p = untilT, e = r.endsAt, n = true }
	markDirty(r.id)
end

-- The notice ends: it stands one beat where it is (no 0.05-stud hop: b = a), then the chain walks on (newLeg, away from players).
local function endNotice(r: Roamer, t: number)
	dropNotice(r)
	r.noticeReady = t + R().NOTICE.COOLDOWN_S
	local pos = r.leg.a
	r.leg = { id = r.id, a = pos, b = pos, t = t, s = 0, p = t, e = r.endsAt }
	markDirty(r.id)
end

-- One step of a roamer's notice. true = it is noticing (the caller makes no new leg this step).
local function noticeStep(r: Roamer, t: number, roots: { [Player]: Vector3 }): boolean
	local N = R().NOTICE
	if not N or clockOverride ~= nil or r.nHolds > 0 or r.captured ~= nil or r.kind == "giant" then
		return false -- M7: the giant notices nobody
	end
	local range = RoamMath.range(Roam.extent(r.id).half, R().FIGHT_RANGE_PAD)
	local nt = r.notice
	if nt then
		local pp = roots[nt.player]
		if not pp or t >= nt.untilT or flatDist(pp, r.leg.a) > range + N.KEEP_PAD or fightOf[nt.player] ~= nil then
			endNotice(r, t)
			return false
		end
		if t >= nt.refaceAt then
			nt.refaceAt = t + N.REFACE_EVERY_S
			local to = Vector3.new(pp.X - r.leg.a.X, 0, pp.Z - r.leg.a.Z)
			local cur = RoamMath.heading(r.leg)
			if to.Magnitude > 0.5 and (not cur or cur:Dot(to.Unit) < math.cos(math.rad(N.REFACE_DEG))) then
				noticeLeg(r, r.leg.a, to.Unit, t, nt.untilT)
			end
		end
		return true
	end
	if t < (r.noticeReady or 0) then
		return false
	end
	local pos = RoamMath.at(r.leg, t)
	local best, bestD = nil :: Player?, math.huge
	for p, pp in pairs(roots) do
		if noticing[p] == nil and fightOf[p] == nil and math.abs(pp.Y - pos.Y) <= 10 then
			local d = flatDist(pp, pos)
			if d <= range + N.PAD and d < bestD then
				best, bestD = p, d
			end
		end
	end
	if not best then
		return false
	end
	local pp = roots[best :: Player]
	local to = Vector3.new(pp.X - pos.X, 0, pp.Z - pos.Z)
	local face = if to.Magnitude > 0.1 then to.Unit else (RoamMath.heading(r.leg) or Vector3.zAxis)
	r.notice = { player = best :: Player, untilT = t + N.HOLD_S, refaceAt = t + N.REFACE_EVERY_S }
	noticing[best :: Player] = r.id
	Roam.stats.notices = (Roam.stats.notices or 0) + 1
	noticeLeg(r, pos, face, t, t + N.HOLD_S)
	return true
end

-- A walking boss whose remaining leg passes a player root closer than avoidClear re-picks its waypoint from where it is.
local function sidestepStep(r: Roamer, t: number, avoid: { Vector3 })
	local A = R().AVOID
	if not A or #avoid == 0 or r.kind == "giant" or not RoamMath.walking(r.leg, t) or t < (r.sidestepAt or 0) then
		return -- M7: the giant steps around nobody
	end
	local pos = RoamMath.at(r.leg, t)
	-- look AHEAD_S of walking ahead (not the whole leg: a player far down a long leg is met by a later sidestep or notice)
	local rest = r.leg.b - pos
	local ahead = math.min(rest.Magnitude, r.leg.s * (A.AHEAD_S or 4))
	local q = if rest.Magnitude > 1e-3 then pos + rest.Unit * ahead else pos
	if not RoamMath.legNearAny(pos, q, avoid, avoidClear(r)) then
		return
	end
	r.sidestepAt = t + A.SIDESTEP_EVERY_S
	Roam.stats.sidesteps = (Roam.stats.sidesteps or 0) + 1
	-- stand here now (p = t - TURN_S so the new leg's turn starts at once), then a leg that keeps clear of every player
	r.leg = { id = r.id, a = pos, b = pos, t = t, s = 0, p = t - R().TURN_S, e = r.endsAt }
	newLeg(r, avoid)
end

-- ---------------------------------------------------------------- M7: the giant's fixed loop
-- Config.Giant.LOOP_POINTS waypoints on an ellipse in zone 1's far half (Config.Zones.M5.TITAN_SPAWN along ALONG_MIN..ALONG_MAX), half
-- as wide as LOOP_ACROSS of the room. Fitted to the keep-outs: the ellipse shrinks (x0.85, at most 8 times) until no waypoint is inside
-- a keep-out and no stretch between two crosses one. Pure given the room (the same loop every Boss Hour).
function Roam.giantLoop(): { Vector3 }
	local G = (Config :: any).Giant or {}
	local zone = G.ZONE or 1
	local n = math.max(3, math.floor(G.LOOP_POINTS or 6))
	local far = Roam.titanSpawnArea(zone)
	local full = Roam.rect(zone)
	local blocks = Roam.blocks(zone)
	local acrossShare = math.clamp((G.LOOP_ACROSS or 0.55) * full.halfX / math.max(far.halfX, 1), 0.05, 0.95)
	local best: { Vector3 } = {}
	local shrink = 1
	for _ = 0, 8 do
		local pts = {}
		for i = 1, n do
			local a = (i - 1) / n * 2 * math.pi
			table.insert(pts, RoamMath.point(far, acrossShare * shrink * math.cos(a), 0.8 * shrink * math.sin(a)))
		end
		best = pts
		local ok = true
		for i = 1, n do
			local p, q = pts[i], pts[i % n + 1]
			if RoamMath.pointBlocked(blocks, p) then
				ok = false
				break
			end
			for _, b in ipairs(blocks) do
				if RoamMath.segmentHits(b, p, q) then
					ok = false
					break
				end
			end
			if not ok then
				break
			end
		end
		if ok then
			return pts
		end
		shrink *= 0.85
	end
	return best
end

-- The way the giant faces when it arrives and leaves: AWAY from zone 1's far wall (toward the gate), so the client's arrival (it drops
-- in from behind and above) and leave (a leap up and back) both cross that wall (animator-vfx, verification/m7-giant-feel.md).
giantFace = function(): Vector3
	local G = (Config :: any).Giant or {}
	local zone = G.ZONE or 1
	local d = Roam.rect(zone).cf.Position - Roam.titanSpawnArea(zone).cf.Position
	d = Vector3.new(d.X, 0, d.Z)
	return if d.Magnitude > 1e-3 then d.Unit else -flatUnit(Config.Zones.LANE.axis)
end
Roam.giantFace = giantFace

-- The next stretch of the loop: it stands at its waypoint until leg.p, turns for TURN_S, walks to the next at WALK_SPEED, pauses.
giantLeg = function(r: Roamer)
	local G = (Config :: any).Giant or {}
	local loop = r.loop
	if not loop or #loop == 0 then
		r.leg = { id = r.id, a = r.leg.b, b = r.leg.b, t = r.leg.p, s = 0, p = r.leg.p + 5, e = r.endsAt }
		markDirty(r.id)
		return
	end
	local nextIdx = ((r.loopIdx or 1) % #loop) + 1
	local from = r.leg.b
	local to = loop[nextIdx]
	local speed = if type(G.WALK_SPEED) == "number" and G.WALK_SPEED > 0 then G.WALK_SPEED else 3
	local walkT = math.max(r.leg.p, now() - R().TICK_S) + R().TURN_S
	local dist = Vector3.new(to.X - from.X, 0, to.Z - from.Z).Magnitude
	r.loopIdx = nextIdx
	r.leg = { id = r.id, a = from, b = to, t = walkT, s = speed, p = walkT + dist / speed + (G.LOOP_PAUSE_S or 2), e = r.endsAt }
	Roam.stats.legs += 1
	markDirty(r.id)
end

local function step()
	local t = now()
	local roots = liveRoots()
	-- The players a roamer's path must keep clear of: while it may notice (no cooldown) only those it cannot notice (in a fight,
	-- or noticed by another boss), since it stops in front of the others; while it cools down after a notice, everyone.
	local function avoidIn(r: Roamer): { Vector3 }
		local a = {}
		local rect = Roam.rect(r.zone)
		local cooling = t < (r.noticeReady or 0)
		for p, pp in pairs(roots) do
			if RoamMath.inRect(rect, pp, R().PLAYER_IN_ZONE) and (cooling or fightOf[p] ~= nil or (noticing[p] ~= nil and noticing[p] ~= r.id)) then
				table.insert(a, pp)
			end
		end
		return a
	end
	for _, r in pairs(roamers) do
		-- REL-BOSS-1: a hold whose player left or whose fight is no longer running is released now (never a stuck boss);
		-- stand-in holds (no player: checks, Roam.simulate) are the caller's to release
		if r.nHolds > 0 and FightMod and clockOverride == nil then
			for fid, who in pairs(table.clone(r.holds)) do
				if typeof(who) == "Instance" then
					local f = if who.Parent == Players then FightMod.get(who) else nil
					if not f or f.fightId ~= fid then
						Roam.stats.swept = (Roam.stats.swept or 0) + 1
						Roam.release(r.id, fid)
					end
				end
			end
		end
		if r.retire and not r.gone and r.nHolds == 0 then
			leave(r, t) -- REL-BOSS-1: a retired tutorial spare goes once nothing holds it
		end
		if r.gone then
			if r.nextAt and t >= r.nextAt then
				if r.kind == "titan" or r.kind == "giant" then
					roamers[r.id] = nil -- M7: the giant, like a Titan, is gone for good after its leave
					pendingFull = true
				elseif r.extra and not rushAt(r.zone, r.nextAt :: number) then
					-- M5: a Rare Rush extra after the rush: its life is done and it is not replaced (its leave already
					-- told every client to drop it)
					roamers[r.id] = nil
				elseif r.spare then
					roamers[r.id] = nil -- REL-BOSS-1: a tutorial spare is never respawned (captured or retired)
				else
					arrive(r, r.nextAt :: number)
				end
			end
		elseif r.captured ~= nil and r.nHolds == 0 then
			leave(r, t) -- M5 capture: no fight holds it any more (normally done at the last release already)
		elseif r.nHolds > 0 then
			if r.hardEnd and t >= (r.hardEnd :: number) and (r.captured ~= nil or canLeave(r)) then
				leave(r, t) -- the extension cap: it goes even mid-fight (the fight keeps its own creature)
			end
		elseif r.endsAt and t >= (r.endsAt :: number) and canLeave(r) then
			leave(r, math.max(r.endsAt :: number, t - R().TICK_S))
		elseif r.kind == "giant" then
			local G = (Config :: any).Giant or {}
			local leaveAt = if r.endsAt then (r.endsAt :: number) - (G.LEAVE_S or 2.5) else nil
			if leaveAt and t >= leaveAt then
				if not (r :: any).leaving then
					-- M7 (animator-vfx's ask): its last LEAVE_S it stands still facing away from the far wall, so the client's leave
					-- (a leap up and back) goes out over that wall
					(r :: any).leaving = true
					local pos = RoamMath.at(r.leg, t)
					r.leg = { id = r.id, a = pos, b = pos + giantFace() * R().HOLD_FACE, t = t, s = 0, p = r.endsAt :: number, e = r.endsAt }
					markDirty(r.id)
				end
			elseif t >= r.leg.p then
				giantLeg(r) -- M7: the next waypoint of its fixed loop
			end
		elseif noticeStep(r, t, roots) then
			-- M5 W1-FIX: standing, facing the player it noticed (until the notice ends)
		elseif t >= r.leg.p then
			newLeg(r, if clockOverride == nil then avoidIn(r) else nil)
		elseif clockOverride == nil and RoamMath.walking(r.leg, t) then
			sidestepStep(r, t, avoidIn(r))
		end
	end
end

-- ---------------------------------------------------------------- holds (fights)
-- REL-BOSS-1: the CLAIM. Exclusive: true when this fight holds the roamer (already, or now), false when another fight holds it,
-- it is captured, gone or unknown. Systems/Fight calls it before it commits a fight, in the same run as its checks (no yield), so
-- two Fight.Start in one frame give exactly one fight on a boss.
function Roam.hold(id: string, fightId: number, player: Player?): boolean
	local r = roamers[id]
	if not r or r.gone then
		return false
	end
	if r.holds[fightId] then
		return true
	end
	-- REL-BOSS-2: a Titan takes several fights at once (M4-F10-1, as before REL-BOSS-1): no exclusivity
	if r.kind ~= "titan" and r.kind ~= "giant" and (r.nHolds > 0 or r.captured ~= nil) then -- M7: the giant too
		Roam.stats.refusedHolds = (Roam.stats.refusedHolds or 0) + 1
		return false
	end
	local t = now()
	local pos = RoamMath.at(r.leg, t)
	local face = RoamMath.heading(r.leg) or Vector3.new(0, 0, 1)
	local c = player and player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		face = flatUnit(root.Position - pos)
	end
	dropNotice(r) -- M5 W1-FIX: the fight takes over from a notice (whoever noticed is free again)
	r.holds[fightId] = player or true
	r.nHolds += 1
	Roam.stats.holds += 1
	r.leg = { id = r.id, a = pos, b = pos + face * R().HOLD_FACE, t = t, s = 0, p = t, e = r.endsAt, f = true }
	markDirty(r.id)
	return true
end

-- REL-BOSS-1: who holds a roamer now: the fighter's UserId, true for a stand-in hold (checks), nil when free (or gone).
function Roam.takenBy(id: string): any
	local r = roamers[id]
	if not r or r.gone or r.nHolds == 0 or r.kind == "titan" or r.kind == "giant" then
		return nil -- REL-BOSS-2: a Titan is never taken (M7: nor the giant)
	end
	for _, who in pairs(r.holds) do
		if typeof(who) == "Instance" and who:IsA("Player") then
			return who.UserId
		end
		return true
	end
	return nil
end

-- REL-BOSS-1: is this roamer someone ELSE's right now (held by another fight, or captured)? The 'taken' refusal.
function Roam.isTaken(player: Player, id: string): boolean
	local r = roamers[id]
	if not r or r.gone or r.kind == "titan" or r.kind == "giant" then
		return false -- REL-BOSS-2: a Titan is never 'taken' (M4-F10-1: every player may fight it, several at once); M7: the giant neither
	end
	if r.captured ~= nil and r.captured ~= player.UserId then
		return true
	end
	for _, who in pairs(r.holds) do
		if who ~= player then
			return true
		end
	end
	return false
end

function Roam.release(id: string, fightId: number)
	local r = roamers[id]
	if not r or not r.holds[fightId] then
		return
	end
	r.holds[fightId] = nil
	r.nHolds -= 1
	if r.nHolds > 0 or r.gone then
		return
	end
	local t = now()
	if r.captured ~= nil or r.retire then
		leave(r, t) -- M5 capture (or a retired spare): the fight on it ended; it leaves for everyone, the next roll in RESPAWN_S
		return
	end
	if r.endsAt and t >= (r.endsAt :: number) and canLeave(r) then
		leave(r, t)
		return
	end
	-- resume: stand (facing as it was) for one pause, then the chain goes on from here
	local pos = r.leg.a
	r.leg = { id = r.id, a = pos, b = pos, t = t, s = 0, p = t + RoamMath.pause(r.rng, R(), band(r)), e = r.endsAt }
	markDirty(r.id)
end

-- ---------------------------------------------------------------- reads
function Roam.list(): { string }
	local out = {}
	for id, r in pairs(roamers) do
		if not r.gone then
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end

local function powerOf(r: Roamer): number
	local p = Config.Zones.POWER[r.creatureId] or 0
	if r.variant == "titan" then
		local T = (Config :: any).Events and (Config :: any).Events.TITAN
		p *= if T and type(T.POWER_MULT) == "number" then T.POWER_MULT else 1
	end
	return p
end

function Roam.get(id: string): any
	local r = roamers[id]
	if not r or r.gone then
		return nil
	end
	return {
		id = r.id,
		zone = r.zone,
		kind = r.kind,
		k = r.k,
		creatureId = r.creatureId,
		variant = r.variant,
		power = powerOf(r),
		endsAt = r.endsAt,
		rollId = r.rollId,
		held = r.nHolds > 0,
		captured = r.captured ~= nil, -- M5: won by someone; no new fights, leaves once its fights end
		extra = r.extra == true, -- M5: a Rare Rush extra roller
		noticing = if r.notice then r.notice.player.UserId else nil, -- M5 W1-FIX: the player it stands facing
		noticeReady = r.noticeReady,
		takenBy = Roam.takenBy(r.id), -- REL-BOSS-1: the fighter's UserId (true = a stand-in hold), nil = free
		spare = r.spare == true, -- REL-BOSS-1: a tutorial spare bag boss
		retire = r.retire == true,
	}
end

-- ---------------------------------------------------------------- REL-BOSS-1: tutorial spares
-- Roam.spawnSpare(zone, creatureId, nearPos?) -> roamerId?: one more copy of an anchor's creature (the bag boss), kind 'anchor',
-- id 'z<zone>_anchor<k>' with k 3..2 + Config.Tutorial.SPARE.MAX, walking the same leash as the anchor whose creature it copies,
-- spawning at least SPARE.AWAY studs from every player. nil when the cap is reached. Shared like any boss (one fighter, one
-- capture). It never respawns: captured, it is removed after its leave; Roam.retireSpare makes it leave once nothing holds it.
function Roam.spawnSpare(zone: number, creatureId: string): string?
	local S = Config.Tutorial and (Config.Tutorial :: any).SPARE
	local max = if S and type(S.MAX) == "number" then S.MAX else 0
	if not started or max <= 0 or not Config.Zones.isLive(zone) then
		return nil
	end
	local row = nil
	for _, a in ipairs(anchorsOf(zone)) do
		if a.creatureId == creatureId then
			row = a
		end
	end
	if not row then
		return nil
	end
	for k = 3, math.min(9, 2 + max) do
		local id = Ids.roamer(zone, "anchor", k)
		if not roamers[id] then
			local r = make(zone, "anchor", k)
			r.fixed = creatureId
			r.spare = true
			r.speed = if type(row.SPEED) == "number" then row.SPEED else nil
			r.area = leashArea(zone, row)
			arrive(r, now(), nil, { area = areaOf(r), away = if type(S.AWAY) == "number" then S.AWAY else R().SPAWN_AWAY })
			Roam.stats.spares = (Roam.stats.spares or 0) + 1
			return id
		end
	end
	return nil
end

function Roam.retireSpare(id: string)
	local r = roamers[id]
	if r and r.spare and not r.gone then
		r.retire = true
		if r.nHolds == 0 then
			leave(r, now())
		end
	end
end

-- the live spares (ids, sorted)
function Roam.spares(): { string }
	local out = {}
	for id, r in pairs(roamers) do
		if r.spare and not r.gone then
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end

function Roam.positionAt(id: string, t: number): Vector3?
	local r = roamers[id]
	if not r or r.gone then
		return nil
	end
	return RoamMath.at(r.leg, t)
end

-- The Fight.Start range test (D 2.4): the flat distance from `pos` to the roamer's server position, the nearest over
-- [t - LAG_S, t] (sampled at t, t - LAG_S/2, t - LAG_S; the leg is a straight line, so the true nearest is within a
-- fraction of a stud), against ground half-extent + FIGHT_RANGE_PAD + SLACK.
function Roam.inRange(id: string, pos: Vector3, t: number): (boolean, number, number)
	local r = roamers[id]
	if not r or r.gone then
		return false, math.huge, 0
	end
	local allowed = RoamMath.range(Roam.extent(id).half, R().FIGHT_RANGE_PAD) + R().SLACK
	local best = math.huge
	for i = 0, 2 do
		local q = RoamMath.at(r.leg, t - R().LAG_S * i / 2)
		best = math.min(best, Vector3.new(pos.X - q.X, 0, pos.Z - q.Z).Magnitude)
	end
	return best <= allowed, best, allowed
end

-- Zones.pad's view of a roamer (Systems/Fight's refusal payload and loss knockback read ring.Position and radius).
function Roam.padView(id: string): any
	local r = roamers[id]
	if not r or r.gone then
		return nil
	end
	local pos = RoamMath.at(r.leg, now())
	return {
		padId = id,
		model = nil,
		ring = { Position = pos, Size = Vector3.zero },
		radius = RoamMath.range(Roam.extent(id).half, R().FIGHT_RANGE_PAD),
		creatureId = r.creatureId,
		power = powerOf(r),
		kind = r.kind,
		zone = r.zone,
		roamer = true,
	}
end

-- ---------------------------------------------------------------- Titan (Events, M4-F10-1)
local titanRolls = 0 -- M4-F10-1: Titans spawned on this server (each Titan's roll id)
function Roam.spawnTitan(zone: number, creatureId: string, life: number): string?
	if not Config.Zones.isLive(zone) or not Ids.parseCreature(creatureId) or not Net.isNumber(life, 1, 3600) then
		return nil
	end
	local id = Ids.roamer(zone, "titan")
	if roamers[id] and not roamers[id].gone then
		return nil
	end
	local r = make(zone, "titan")
	r.variant = "titan"
	-- M4-F10-1: a roll id unique to this Titan (make() starts every roamer at 0, so a second Titan in the same zone was
	-- roll 1 again and a winner of the first one was refused 'beaten'); arrive() clears the older Titan's beaten entries
	titanRolls += 1
	r.rollId = titanRolls * 1000
	local t = now()
	r.endsAt = t + life -- set before arrive (which keeps a Titan's endsAt and derives hardEnd and the leg's e from it)
	-- M5 (D 2.3): it appears in the room's far half, TITAN_SPAWN.AWAY studs from every player (a destination down the
	-- longer room); afterwards it roams the whole area
	local T = m5() and Config.Zones.M5.TITAN_SPAWN
	arrive(r, t, creatureId, if T then { area = Roam.titanSpawnArea(zone), away = T.AWAY } else nil)
	pendingFull = true
	return id
end

function Roam.removeTitan()
	for id, r in pairs(roamers) do
		if r.kind == "titan" and not r.gone then
			leave(r, now())
			pendingFull = true
		end
	end
end

-- ---------------------------------------------------------------- M7: the giant (Systems/Giant)
-- Roam.spawnGiant(endsAt, loop?) -> 'z1_giant'?: the giant appears at its loop's first waypoint and stands there through its arrival
-- (Config.Giant.ARRIVE_S), then walks the loop. endsAt = server time (this module's clock, Zones.now) of its leave. nil when one is
-- already up, the module has not started, or endsAt is not ahead. A fresh roll id each time (a winner of the last Boss Hour's giant is
-- never 'beaten' by this one: Roam.isBeaten keys on the roll).
local giantRolls = 0
function Roam.spawnGiant(endsAt: number, loop: { Vector3 }?): string?
	local G = (Config :: any).Giant or {}
	local zone = G.ZONE or 1
	local id = Ids.roamer(zone, "giant")
	local t = now()
	if not started or not Net.isNumber(endsAt) or endsAt <= t + 1 then
		return nil
	end
	if roamers[id] and not roamers[id].gone then
		return nil
	end
	local r = make(zone, "giant")
	giantRolls += 1
	r.rollId = giantRolls * 1000
	r.speed = G.WALK_SPEED
	r.endsAt = endsAt
	r.loop = loop or Roam.giantLoop()
	arrive(r, t, G.CREATURE or Ids.GIANT, { area = Roam.titanSpawnArea(zone), away = 0 })
	-- it lands at the waypoint nearest the far wall, facing away from it (animator-vfx: the arrival comes over that wall)
	local face = giantFace()
	local loopPts = r.loop :: { Vector3 }
	local idx, best = 1, math.huge
	for i, q in ipairs(loopPts) do
		local d = q:Dot(face)
		if d < best then
			idx, best = i, d
		end
	end
	local at = loopPts[idx] or r.leg.a
	r.loopIdx = idx
	r.leg = { id = r.id, a = at, b = at + face * R().HOLD_FACE, t = t, s = 0, p = t + (G.ARRIVE_S or 2.5), e = r.endsAt }
	pendingFull = true
	return id
end

-- The giant leaves now (the GiantForce stop hook, the flags going off). A running fight keeps its creature and still pays.
function Roam.removeGiant()
	for _, r in pairs(roamers) do
		if r.kind == "giant" and not r.gone then
			leave(r, now())
			pendingFull = true
		end
	end
end

-- ---------------------------------------------------------------- hooks
local function onForceRoam(v: any)
	if typeof(v) ~= "string" then
		return
	end
	local id, cid = string.match(v, "^([%w_]+)=([%w_]+)$")
	local r = id and roamers[id]
	if not r or r.kind ~= "roam" or not Ids.parseCreature(cid) then
		warn("[HFB] hook ForceRoam ignored: " .. v)
		return
	end
	arrive(r, now(), cid)
end

-- ---------------------------------------------------------------- start
-- A player leaving (PlayerRemoving; also called by checks, since Studio's Leave/Rejoin hooks keep the Player).
-- SF1: beaten / anchorBack stay keyed by UserId (a rejoin is refused the same roll); only what no longer counts is dropped.
function Roam.playerLeft(p: Player)
	local t, m, a = now(), beaten[p.UserId], anchorBack[p.UserId]
	for id, rid in pairs(m or {}) do
		local r = roamers[id]
		if not r or r.rollId ~= rid then
			m[id] = nil
		end
	end
	for id, at in pairs(a or {}) do
		if t >= at then
			a[id] = nil
		end
	end
	if m and next(m) == nil then
		beaten[p.UserId] = nil
	end
	if a and next(a) == nil then
		anchorBack[p.UserId] = nil
	end
	fightOf[p] = nil
	local nid = noticing[p]
	if nid then
		noticing[p] = nil
		local r = roamers[nid]
		if r and r.notice and r.notice.player == p then
			r.notice.untilT = 0 -- ends on the next step (endNotice)
		end
	end
end

function Roam.start()
	if started then
		return
	end
	started = true
	Roam.stats.started = os.clock()
	readWorld()
	local t = now()
	spawnAll(t) -- anchors (M5: zone 1 has two) and the staggered rolling roamers
	table.clear(pending)
	table.clear(newRoll)
	local src, nBlocks = {}, 0
	for zone = 1, Config.Zones.count() do
		table.insert(src, ("%d:%s"):format(zone, rects[zone].source))
		nBlocks += #blocksByZone[zone]
	end
	print(("Roam: %d roamers; areas %s; %d keep-outs; layout %s"):format(#Roam.list(), table.concat(src, " "), nBlocks, if m5() then "M5" else "M4"))

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= R().TICK_S then
			acc = 0
			step()
		end
		flush() -- at most one Zones.Roam send per Heartbeat
	end)

	-- fights: who holds which roamer (lazy require: Fight requires Zones and this module)
	local Fight = require(script.Parent.Fight) :: any
	FightMod = Fight
	Fight.onStart(function(player: Player, f: any)
		local r = roamers[f.padId]
		if r then
			fightOf[player] = { id = r.id, rollId = r.rollId, creatureId = f.creatureId, fightId = f.fightId }
			Roam.hold(r.id, f.fightId, player) -- the start entry already held it; idempotent per fightId
		end
	end)
	Fight.onEnd(function(player: Player, f: any, _state: string)
		Roam.release(f.padId, f.fightId)
		local fo = fightOf[player]
		if fo and fo.fightId == f.fightId then
			fightOf[player] = nil
		end
	end)

	local function onJoin(p: Player)
		sendFullTo(p)
		Net.fire("Zones", "RoamBeaten", p, beatenPayload(p))
	end
	local function watchSpawn(p: Player)
		p.CharacterAdded:Connect(function()
			task.wait(1) -- the client's roam controller subscribes after the character loads (as Zones.Pads)
			if p.Parent == Players then
				onJoin(p)
			end
		end)
	end
	Players.PlayerAdded:Connect(function(p)
		onJoin(p)
		watchSpawn(p)
	end)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(onJoin, p)
		watchSpawn(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		Roam.playerLeft(p)
	end)

	TestHooks.onSet("ForceRoam", onForceRoam)
	workspace:GetAttributeChangedSignal(TestHooks.PREFIX .. "ClockOffset"):Connect(function()
		pendingFull = true -- legs are in server time; a clock jump re-sends them all
	end)
end

-- For checks: read the raw state.
function Roam.raw(id: string): any
	return roamers[id]
end

-- For checks: `seconds` of the real roam code (make, arrive, step, hold, release, capture, the batching) on a PRIVATE
-- copy of the state, on a simulated clock, in one non-yielding run (so the Heartbeat never sees the copy and nothing is
-- sent); the live roamers are untouched. Every `dt` it steps, accounts what one Heartbeat flush would send (entries,
-- bytes), and samples every live roamer's position. Fights: every opts.fightEvery s (default 25) a random roamer is
-- held for 5 .. 25 s (one in opts.longEvery, default 6, for 45 s: past the extension cap); M5: a fight on a rolling
-- roamer ends in a win (a capture) with chance opts.winShare (default 0.5). opts.rush = { zone, at, life } (seconds
-- from the start) runs a Rare Rush in the copy. Returns the report table.
function Roam.simulate(seconds: number, opts: any?): any
	local o = opts or {}
	local dt = o.dt or R().TICK_S
	local P = R()
	local live = { roamers = roamers, pending = pending, newRoll = newRoll, pendingFull = pendingFull, beaten = beaten, anchorBack = anchorBack, stats = Roam.stats, rush = rush }
	roamers, pending, newRoll, pendingFull, beaten, anchorBack, rush = {}, {}, {}, false, {}, {}, {}
	Roam.stats = freshStats()
	local rep = {
		seconds = seconds, samples = 0, outside = 0, inBlock = 0, worstOutside = 0, legs = 0, minLeg = math.huge,
		minStill = math.huge, lives = 0, maxLife = 0, minLife = math.huge, maxOverCap = -math.huge, sends = 0, entries = 0,
		bytes = 0, maxSendBytes = 0, maxEntryBytes = 0, minLivePerZone = math.huge, maxLivePerZone = 0, holds = 0,
		heldMoved = 0, creatures = {} :: { [string]: number }, visitors = 0, rolls = 0, ms = 0,
		-- M5-Z-2
		captures = 0, respawnMin = math.huge, respawnMax = -math.huge, respawns = 0,
		natSlack = math.huge, -- min over samples of (live - minLive) in a zone with no capture respawn pending and no rush
		overFull = -math.huge, -- max over samples of (live - minLive) outside a rush (0 = never more than the full count)
		leashOutside = 0, leashSamples = 0, rushMax = 0, rushRolls = 0, rushExtrasLeft = -1, liveHist = {} :: { [string]: number },
		rollsPerZone = {} :: { number }, wins = 0,
	}
	for z = 1, Config.Zones.count() do -- M7.5: one slot per live zone (6; 7 while ZONE7 is on)
		rep.rollsPerZone[z] = 0
	end
	local clock0 = os.clock()
	local ok, err = pcall(function()
		local t0 = Zones.now()
		clockOverride = t0
		spawnAll(t0)
		table.clear(pending)
		table.clear(newRoll)
		local rng = Random.new(o.seed or 11)
		local prevLeg: { [string]: any } = {}
		local bornAt: { [string]: number } = {}
		local lastRoll: { [string]: number } = {}
		local held: { { id: string, fid: number, untilT: number, pos: Vector3, rollId: number } } = {}
		local fid = -1
		local nextFight = t0 + (o.fightEvery or 25)
		local winShare = if type(o.winShare) == "number" then o.winShare else 0.5
		local rz = o.rush and o.rush.zone
		local rushStart = if o.rush then t0 + (o.rush.at or 0) else math.huge
		local rushEnd = if o.rush then rushStart + (o.rush.life or 180) else math.huge
		local rushBegun = false
		for id, r in pairs(roamers) do
			prevLeg[id] = r.leg
			bornAt[id] = t0
			lastRoll[id] = r.rollId
		end
		local t = t0
		while t < t0 + seconds do
			t += dt
			clockOverride = t
			if rz and not rushBegun and t >= rushStart then
				rushBegun = true
				rush[rz] = rushEnd
				if addExtrasFor then
					(addExtrasFor :: any)(rz, t)
				end
			end
			step()
			-- simulated fights
			if t >= nextFight then
				nextFight = t + (o.fightEvery or 25)
				local ids = Roam.list()
				local id = ids[rng:NextInteger(1, #ids)]
				local r = roamers[id]
				if r and not r.captured and Roam.hold(id, fid, nil) then -- REL-BOSS-1: a held roamer takes no second fight
					local long = rng:NextInteger(1, o.longEvery or 6) == 1
					table.insert(held, { id = id, fid = fid, untilT = t + (if long then 45 else rng:NextNumber(5, 25)), pos = RoamMath.at(r.leg, t), rollId = r.rollId })
					fid -= 1
					rep.holds += 1
				end
			end
			for i = #held, 1, -1 do
				local h = held[i]
				local r = roamers[h.id]
				if r and not r.gone and r.rollId == h.rollId and r.nHolds > 0 then
					local q = RoamMath.at(r.leg, t)
					rep.heldMoved = math.max(rep.heldMoved, Vector3.new(q.X - h.pos.X, 0, q.Z - h.pos.Z).Magnitude)
				end
				if t >= h.untilT then
					-- a win on the same live roll captures it (Roam.markBeaten's path), then the fight releases it
					if r and not r.gone and r.rollId == h.rollId and r.kind == "roam" and rng:NextNumber() < winShare then
						rep.wins += 1
						capture(r, -1)
					end
					Roam.release(h.id, h.fid)
					table.remove(held, i)
				end
			end
			-- what one Heartbeat flush would send now
			if pendingFull or next(pending) ~= nil then
				local legs = {}
				for id in pairs(pending) do
					local r = roamers[id]
					if r then
						local e = entry(r, newRoll[id] == true)
						rep.maxEntryBytes = math.max(rep.maxEntryBytes, wireBytes(e))
						table.insert(legs, e)
					else
						table.insert(legs, { id = id, a = Vector3.zero, b = Vector3.zero, t = t, s = 0, p = t, x = true })
					end
				end
				table.clear(pending)
				table.clear(newRoll)
				pendingFull = false
				local b = wireBytes({ legs = legs })
				rep.sends += 1
				rep.entries += #legs
				rep.bytes += b
				rep.maxSendBytes = math.max(rep.maxSendBytes, b)
			end
			-- samples, legs, lives
			local livePer, capPending = {}, {}
			for z = 1, Config.Zones.count() do
				livePer[z], capPending[z] = 0, false
			end
			for id, r in pairs(roamers) do
				local rect = Roam.rect(r.zone)
				if r.rollId ~= lastRoll[id] then
					lastRoll[id] = r.rollId
					bornAt[id] = t
					rep.rolls += 1
					rep.rollsPerZone[r.zone] += 1
					if r.zone == rz and t >= rushStart and t < rushEnd then
						rep.rushRolls += 1
					end
					rep.creatures[r.creatureId] = (rep.creatures[r.creatureId] or 0) + 1
					if Ids.homeZone(r.creatureId) ~= r.zone then
						rep.visitors += 1
					end
				end
				if r.gone then
					if r.capturedGone and r.kind ~= "titan" then
						capPending[r.zone] = true
					end
					if prevLeg[id] ~= r.leg and r.kind == "roam" then
						rep.lives += 1
						local life = t - bornAt[id]
						rep.maxLife = math.max(rep.maxLife, life)
						rep.minLife = math.min(rep.minLife, life)
						if r.endsAt then
							rep.maxOverCap = math.max(rep.maxOverCap, t - (r.endsAt :: number) - P.FIGHT_EXTEND_MAX_S)
						end
					end
				else
					if r.kind ~= "titan" then
						livePer[r.zone] += 1
					end
					local pos = RoamMath.at(r.leg, t)
					rep.samples += 1
					if not RoamMath.inRect(rect, pos, 1e-3) then
						rep.outside += 1
						local l = (rect.cf :: CFrame):PointToObjectSpace(pos)
						rep.worstOutside = math.max(rep.worstOutside, math.abs(l.X) - rect.halfX, math.abs(l.Z) - rect.halfZ)
					end
					if r.area then
						rep.leashSamples += 1
						if not RoamMath.inRect(r.area, pos, 1e-3) then
							rep.leashOutside += 1
						end
					end
					if RoamMath.pointBlocked(Roam.blocks(r.zone), pos) then
						rep.inBlock += 1
					end
					local pl = prevLeg[id]
					if pl ~= r.leg and not r.leg.f and r.leg.s > 0 then
						rep.legs += 1
						rep.minLeg = math.min(rep.minLeg, (r.leg.b - r.leg.a).Magnitude)
						if pl and pl.s > 0 and not pl.f and pl.id == id and math.abs(r.leg.t - (pl.p + P.TURN_S)) < 1e-6 then
							rep.minStill = math.min(rep.minStill, r.leg.t - RoamMath.legEnd(pl))
						end
					end
				end
				prevLeg[id] = r.leg
			end
			for z = 1, Config.Zones.count() do
				rep.minLivePerZone = math.min(rep.minLivePerZone, livePer[z])
				rep.maxLivePerZone = math.max(rep.maxLivePerZone, livePer[z])
				local key = ("z%d:%d"):format(z, livePer[z])
				rep.liveHist[key] = (rep.liveHist[key] or 0) + 1
				local inRush = z == rz and t >= rushStart
				local slack = livePer[z] - Roam.minLive(z)
				if inRush then
					rep.rushMax = math.max(rep.rushMax, livePer[z])
				else
					rep.overFull = math.max(rep.overFull, slack)
					if not capPending[z] then
						rep.natSlack = math.min(rep.natSlack, slack)
					end
				end
			end
		end
		if rz then
			local n = 0
			for _, r in pairs(roamers) do
				if r.zone == rz and r.extra then
					n += 1
				end
			end
			rep.rushExtrasLeft = n
		end
		rep.captures = Roam.stats.captures
		for _, x in ipairs(Roam.stats.respawns) do
			local g = x.at - x.leftAt
			rep.respawns += 1
			rep.respawnMin = math.min(rep.respawnMin, g)
			rep.respawnMax = math.max(rep.respawnMax, g)
		end
	end)
	rep.ms = (os.clock() - clock0) * 1000
	clockOverride = nil
	roamers, pending, newRoll, pendingFull, beaten, anchorBack, rush = live.roamers, live.pending, live.newRoll, live.pendingFull, live.beaten, live.anchorBack, live.rush
	Roam.stats = live.stats
	if not ok then
		error(err, 0)
	end
	return rep
end

return Roam
