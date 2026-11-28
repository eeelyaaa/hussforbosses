--!strict
-- Systems/Roam: the roaming bosses of every zone, server-owned legs (F1 rarity mix + F5 roaming). Filled by
-- M3-F1-1+F5-1 (scripter, 2026-11-28) from the M3-FC-1 stub. Spec: requirements/m3-feedback-design.md 1-2 (D);
-- contract: requirements/m3-feedback-contract.md sections 1, 3, 6; evidence: verification/m3-f1-f5-server.md.
--
-- Per zone (D 2.2): one anchor 'z<z>_anchor' (always the zone's Common, never leaves) + Config.Zones.ROAM.ROLLING
-- rolling roamers 'z<z>_roam<k>' (each lives ROAM.LIFE_S, staggered by STAGGER_S, then a 0.5 s leave and the next roll
-- appears at least SPAWN_AWAY from every player in the zone). A Titan 'z<z>_titan' comes and goes through Events.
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
-- facing its most recent fighter); every player still fights their own copy, so others may start fights on it too.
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

type Leg = { id: string, a: Vector3, b: Vector3, t: number, s: number, p: number, e: number?, f: boolean?, x: boolean? }
type Roamer = {
	id: string,
	zone: number,
	kind: string, -- 'anchor' | 'roam' | 'titan'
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
}

local Roam = {}

-- What checks read.
Roam.stats = { sends = 0, fullSends = 0, entries = 0, bytes = 0, spawns = 0, leaves = 0, legs = 0, holds = 0, started = 0 }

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
local started = false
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
	return tier or 1
end

local function speedOf(r: Roamer): number
	return R().SPEED[band(r)] or R().SPEED[1]
end

-- ---------------------------------------------------------------- the roll
function Roam.roll(zone: number, rushOn: boolean?): string
	local isRush = if rushOn ~= nil then rushOn else (rush[zone] ~= nil and now() < rush[zone])
	return Zones.rollCreature(zone, rollRng:NextNumber(), rollRng:NextNumber(), isRush)
end

-- A roll with a caller's Random (the 10,000-roll check, reproducible with a seed).
function Roam.rollWith(rng: Random, zone: number, rushOn: boolean?): string
	return Zones.rollCreature(zone, rng:NextNumber(), rng:NextNumber(), rushOn)
end

function Roam.setRush(zone: number, endsAt: number?)
	rush[zone] = endsAt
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

local function readWorld()
	local boxes: { [number]: BasePart } = {}
	for _, b in ipairs(CollectionService:GetTagged(Config.Zones.ROAM_AREA_TAG)) do -- stream-ok: server
		local z = b:GetAttribute("Zone")
		if b:IsA("BasePart") and Net.isInt(z, 1, 6) then
			if boxes[z] then
				warn(("[HFB] Roam: zone %d has more than one %s; using the first"):format(z, Config.Zones.ROAM_AREA_TAG))
			else
				boxes[z] = b
			end
		end
	end
	for zone = 1, 6 do
		rects[zone] = if boxes[zone] then boxRect(zone, boxes[zone]) else fallbackRect(zone)
		blocksByZone[zone] = {}
	end
	for _, b in ipairs(CollectionService:GetTagged(Config.Zones.ROAM_BLOCK_TAG)) do -- stream-ok: server
		if b:IsA("BasePart") then
			local shape = { cf = b.CFrame, halfX = b.Size.X / 2, halfZ = b.Size.Z / 2 }
			local z = b:GetAttribute("Zone")
			for zone = 1, 6 do
				if (Net.isInt(z, 1, 6) and z == zone) or (not Net.isInt(z, 1, 6) and RoamMath.inRect(rects[zone], b.Position, math.max(shape.halfX, shape.halfZ))) then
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
	if r.kind == "anchor" then
		local t = anchorBack[player.UserId] and anchorBack[player.UserId][id]
		return t ~= nil and now() < t
	end
	local b = beaten[player.UserId] and beaten[player.UserId][id]
	return b ~= nil and b == r.rollId
end

-- After a fight win on a roamer (Zones.markBeaten, from Systems/Fight.finish). Returns the fought creature id.
function Roam.markBeaten(player: Player, id: string): string?
	local fo = fightOf[player]
	local r = roamers[id]
	local cid = if fo and fo.id == id then fo.creatureId elseif r then r.creatureId else nil
	local entryOut: any
	if r and r.kind == "anchor" then
		local fast = TestHooks.get("PadFastBack")
		local back = if Net.isNumber(fast, 0, 3600) then fast else R().ANCHOR_BACK_S
		local at = now() + back
		byPlayer(anchorBack, player)[id] = at
		entryOut = { id = id, backAt = at }
	else
		local rid = if fo and fo.id == id then fo.rollId elseif r then r.rollId else 0
		byPlayer(beaten, player)[id] = rid
		entryOut = { id = id }
		if r and r.rollId ~= rid then
			entryOut = nil -- the fought roll is already gone: nothing to fade
		end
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
local function arrive(r: Roamer, t: number, creatureId: string?)
	r.rollId += 1
	r.creatureId = creatureId or (if r.kind == "anchor" then Ids.creature(r.zone, 1) else Roam.roll(r.zone))
	r.rng = Random.new(seedFor(r.id, r.rollId, t))
	r.gone = false
	r.nextAt = nil
	r.holds = {}
	r.nHolds = 0
	local rect = Roam.rect(r.zone)
	local at = RoamMath.pickSpawn(r.rng, rect, playersInZone(r.zone), Roam.blocks(r.zone), R())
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

local function leave(r: Roamer, t: number)
	local pos = RoamMath.at(r.leg, t)
	r.leg = { id = r.id, a = pos, b = pos, t = t, s = 0, p = t, e = r.endsAt }
	r.gone = true
	r.nextAt = t + R().LEAVE_S
	Roam.stats.leaves += 1
	markDirty(r.id)
end

local function newLeg(r: Roamer)
	local leg = RoamMath.nextLeg(r.rng, r.leg, Roam.rect(r.zone), othersTargets(r.zone, r.id), Roam.blocks(r.zone), R(), speedOf(r), band(r))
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

-- A zone never runs below Config.Zones.ROAM.MIN_LIVE live bosses (anchor + 3 rolling: D 2.2/2.3 stagger the four
-- rolling roamers 15 s apart, so at most one is in its 0.5 s leave). Fight extensions and releases can bunch the ends
-- (found by the W3 gate: 2 live in a simulated hour); a roamer whose life is over waits for the one leaving to arrive.
-- Titans are extra and never counted or held back.
local function canLeave(r: Roamer): boolean
	if r.kind == "titan" then
		return true
	end
	local n = 0
	for _, o in pairs(roamers) do
		if o.zone == r.zone and o.kind ~= "titan" and not o.gone then
			n += 1
		end
	end
	return n - 1 >= R().MIN_LIVE
end

local function step()
	local t = now()
	for _, r in pairs(roamers) do
		if r.gone then
			if r.nextAt and t >= r.nextAt then
				if r.kind == "titan" then
					roamers[r.id] = nil
					pendingFull = true
				else
					arrive(r, r.nextAt :: number)
				end
			end
		elseif r.nHolds > 0 then
			if r.hardEnd and t >= (r.hardEnd :: number) and canLeave(r) then
				leave(r, t) -- the extension cap: it goes even mid-fight (the fight keeps its own creature)
			end
		elseif r.endsAt and t >= (r.endsAt :: number) and canLeave(r) then
			leave(r, math.max(r.endsAt :: number, t - R().TICK_S))
		elseif t >= r.leg.p then
			newLeg(r)
		end
	end
end

-- ---------------------------------------------------------------- holds (fights)
function Roam.hold(id: string, fightId: number, player: Player?)
	local r = roamers[id]
	if not r or r.gone or r.holds[fightId] then
		return
	end
	local t = now()
	local pos = RoamMath.at(r.leg, t)
	local face = RoamMath.heading(r.leg) or Vector3.new(0, 0, 1)
	local c = player and player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		face = flatUnit(root.Position - pos)
	end
	r.holds[fightId] = player or true
	r.nHolds += 1
	Roam.stats.holds += 1
	r.leg = { id = r.id, a = pos, b = pos + face * R().HOLD_FACE, t = t, s = 0, p = t, e = r.endsAt, f = true }
	markDirty(r.id)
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
	}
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
	if not Net.isInt(zone, 1, 6) or not Ids.parseCreature(creatureId) or not Net.isNumber(life, 1, 3600) then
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
	arrive(r, t, creatureId)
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
end

function Roam.start()
	if started then
		return
	end
	started = true
	Roam.stats.started = os.clock()
	readWorld()
	local t = now()
	local n = R().ROLLING
	for zone = 1, 6 do
		arrive(make(zone, "anchor"), t)
		for k = 1, n do
			local r = make(zone, "roam", k)
			arrive(r, t)
			-- staggered (D 2.3): roamer k's first life ends k / n of a life from now (15, 30, 45, 60 s)
			r.endsAt = t + lifeS() * k / n
			r.hardEnd = r.endsAt :: number + R().FIGHT_EXTEND_MAX_S
			r.leg.e = r.endsAt
		end
	end
	table.clear(pending)
	table.clear(newRoll)
	local src, nBlocks = {}, 0
	for zone = 1, 6 do
		table.insert(src, ("%d:%s"):format(zone, rects[zone].source))
		nBlocks += #blocksByZone[zone]
	end
	print(("Roam: %d roamers; areas %s; %d keep-outs"):format(#Roam.list(), table.concat(src, " "), nBlocks))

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

-- For checks: `seconds` of the real roam code (make, arrive, step, hold, release, the batching) on a PRIVATE copy of
-- the state, on a simulated clock, in one non-yielding run (so the Heartbeat never sees the copy and nothing is sent);
-- the live roamers are untouched. Every `dt` it steps, accounts what one Heartbeat flush would send (entries, bytes),
-- and samples every live roamer's position. Fights: every opts.fightEvery s (default 25) a random roamer is held for
-- 5 .. 25 s (one in opts.longEvery, default 6, for 45 s: past the extension cap). Returns the report table.
function Roam.simulate(seconds: number, opts: any?): any
	local o = opts or {}
	local dt = o.dt or R().TICK_S
	local P = R()
	local live = { roamers = roamers, pending = pending, newRoll = newRoll, pendingFull = pendingFull, beaten = beaten, anchorBack = anchorBack, stats = Roam.stats }
	roamers, pending, newRoll, pendingFull, beaten, anchorBack = {}, {}, {}, false, {}, {}
	Roam.stats = { sends = 0, fullSends = 0, entries = 0, bytes = 0, spawns = 0, leaves = 0, legs = 0, holds = 0, started = 0 }
	local rep = {
		seconds = seconds, samples = 0, outside = 0, inBlock = 0, worstOutside = 0, legs = 0, minLeg = math.huge,
		minStill = math.huge, lives = 0, maxLife = 0, minLife = math.huge, maxOverCap = -math.huge, sends = 0, entries = 0,
		bytes = 0, maxSendBytes = 0, maxEntryBytes = 0, minLivePerZone = math.huge, maxLivePerZone = 0, holds = 0,
		heldMoved = 0, creatures = {} :: { [string]: number }, visitors = 0, rolls = 0, ms = 0,
	}
	local clock0 = os.clock()
	local ok, err = pcall(function()
		local t0 = Zones.now()
		clockOverride = t0
		for zone = 1, 6 do
			arrive(make(zone, "anchor"), t0)
			for k = 1, P.ROLLING do
				local r = make(zone, "roam", k)
				arrive(r, t0)
				r.endsAt = t0 + lifeS() * k / P.ROLLING
				r.hardEnd = r.endsAt :: number + P.FIGHT_EXTEND_MAX_S
				r.leg.e = r.endsAt
			end
		end
		table.clear(pending)
		table.clear(newRoll)
		local rng = Random.new(o.seed or 11)
		local prevLeg: { [string]: any } = {}
		local bornAt: { [string]: number } = {}
		local lastRoll: { [string]: number } = {}
		local held: { { id: string, fid: number, untilT: number, pos: Vector3, rollId: number } } = {}
		local fid = -1
		local nextFight = t0 + (o.fightEvery or 25)
		for id, r in pairs(roamers) do
			prevLeg[id] = r.leg
			bornAt[id] = t0
			lastRoll[id] = r.rollId
		end
		local t = t0
		while t < t0 + seconds do
			t += dt
			clockOverride = t
			step()
			-- simulated fights
			if t >= nextFight then
				nextFight = t + (o.fightEvery or 25)
				local ids = Roam.list()
				local id = ids[rng:NextInteger(1, #ids)]
				local long = rng:NextInteger(1, o.longEvery or 6) == 1
				Roam.hold(id, fid, nil)
				local r = roamers[id]
				table.insert(held, { id = id, fid = fid, untilT = t + (if long then 45 else rng:NextNumber(5, 25)), pos = RoamMath.at(r.leg, t), rollId = r.rollId })
				fid -= 1
				rep.holds += 1
			end
			for i = #held, 1, -1 do
				local h = held[i]
				local r = roamers[h.id]
				if r and not r.gone and r.rollId == h.rollId and r.nHolds > 0 then
					local q = RoamMath.at(r.leg, t)
					rep.heldMoved = math.max(rep.heldMoved, Vector3.new(q.X - h.pos.X, 0, q.Z - h.pos.Z).Magnitude)
				end
				if t >= h.untilT then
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
			local livePer = { 0, 0, 0, 0, 0, 0 }
			for id, r in pairs(roamers) do
				local rect = Roam.rect(r.zone)
				if r.rollId ~= lastRoll[id] then
					lastRoll[id] = r.rollId
					bornAt[id] = t
					rep.rolls += 1
					rep.creatures[r.creatureId] = (rep.creatures[r.creatureId] or 0) + 1
					if Ids.homeZone(r.creatureId) ~= r.zone then
						rep.visitors += 1
					end
				end
				if r.gone then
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
					livePer[r.zone] += 1
					local pos = RoamMath.at(r.leg, t)
					rep.samples += 1
					if not RoamMath.inRect(rect, pos, 1e-3) then
						rep.outside += 1
						local l = (rect.cf :: CFrame):PointToObjectSpace(pos)
						rep.worstOutside = math.max(rep.worstOutside, math.abs(l.X) - rect.halfX, math.abs(l.Z) - rect.halfZ)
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
			for z = 1, 6 do
				rep.minLivePerZone = math.min(rep.minLivePerZone, livePer[z])
				rep.maxLivePerZone = math.max(rep.maxLivePerZone, livePer[z])
			end
		end
	end)
	rep.ms = (os.clock() - clock0) * 1000
	clockOverride = nil
	roamers, pending, newRoll, pendingFull, beaten, anchorBack = live.roamers, live.pending, live.newRoll, live.pendingFull, live.beaten, live.anchorBack
	Roam.stats = live.stats
	if not ok then
		error(err, 0)
	end
	return rep
end

return Roam
