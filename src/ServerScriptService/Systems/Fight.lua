--!strict
-- Systems/Fight: boss fights (brief system 4; m1-contract.md sections C, D, E).
-- r and the band at start, boss health (10 x boss Power), 3 hearts, damage per beat (from Systems/Punch's beat
-- queue), win on the beat that empties the bar (B22), loss on the last heart (2 s knockdown, that pad closed to the
-- player for 5 s), Run, and the player held in place for the fight (B13, server half).
--
-- c2s: Fight.Start { padId }, Fight.Run {}. s2c: Fight.State, Fight.Beat, Fight.Heart (owner only).
-- Fight.Watch (nearby) is reserved for M2 and never sent here.
-- Other systems: Fight.onStart(fn(player, fight)), Fight.onEnd(fn(player, fight, state)) (M1-11's Carry
-- listens for state == "win" to put the boss on the player's head).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Session = require(script.Parent.Parent.Data.Session)
local Zones = require(script.Parent.Zones)
local Bag = require(script.Parent.Bag)
local Funnel = require(script.Parent.Funnel)
local Boosts = require(script.Parent.Boosts) -- M3-FC-1: hearts (hearts track, pet_guard), damage (pet_brawler)
local Ids = require(Shared.Ids) -- M3-F1-1+F5-1 start entry: roamer ids

export type FightT = {
	fightId: number,
	padId: string,
	creatureId: string,
	bossPower: number,
	playerPower: number,
	ratio: number,
	band: string,
	zoneMult: number, -- M3: the band's Config.Fight.ZONE_MULT, read at start (the release zone in this fight)
	goodMs: number, -- RETIRING (M3-07 deletes): the M2 ring windows, still sent in Fight.State for the old client
	perfectMs: number,
	health: number,
	maxHealth: number,
	hearts: number,
	startedAt: number,
	over: boolean,
	spot: Vector3?, -- where the server stood the player for the fight (M1-26b), sent in Fight.State started
	bossPos: Vector3?, -- where the boss stood (froze) for this fight (contract E), sent in Fight.State started
}

local Fight = {}

local fights: { [Player]: FightT } = {}
local knockUntil: { [Player]: number } = {}
local frozen: { [Player]: { hum: Humanoid, walk: number, jumpPower: number, jumpHeight: number } } = {}
local nextId = 0

-- Largest ratio sent over the wire (a player with 0 Power against a boss: r is infinite, band impossible).
local RATIO_CAP = 1e6

local startFns: { (Player, FightT) -> () } = {}
local endFns: { (Player, FightT, string) -> () } = {}
function Fight.onStart(fn: (Player, FightT) -> ())
	table.insert(startFns, fn)
end
function Fight.onEnd(fn: (Player, FightT, string) -> ())
	table.insert(endFns, fn)
end

-- Checks read these (module-level state, never the client's).
Fight.stats = { refused = {} :: { [string]: number }, log = {} :: { any } }
local function logEvent(e: any)
	table.insert(Fight.stats.log, e)
	if #Fight.stats.log > 300 then
		table.remove(Fight.stats.log, 1)
	end
end

function Fight.get(player: Player): FightT?
	local f = fights[player]
	return if f and not f.over then f else nil
end

function Fight.knockedDown(player: Player): boolean
	local t = knockUntil[player]
	return t ~= nil and workspace:GetServerTimeNow() < t
end

local function statePayload(f: FightT, state: string, reason: string?): any
	return {
		fightId = f.fightId,
		state = state,
		reason = reason,
		padId = f.padId,
		creatureId = f.creatureId,
		bossPower = f.bossPower,
		playerPower = f.playerPower,
		ratio = f.ratio,
		band = f.band,
		zoneMult = f.zoneMult,
		goodMs = f.goodMs, -- RETIRING (M3-07)
		perfectMs = f.perfectMs,
		health = f.health,
		maxHealth = f.maxHealth,
		hearts = f.hearts,
		spot = if state == "started" then f.spot else nil,
		bossPos = if state == "started" then f.bossPos else nil,
		-- M3 W3 integration (fix-up list): the roamer id (also in padId for the M2 readers) and its variant ('titan')
		roamerId = (f :: any).roamerId,
		variant = (f :: any).variant,
	}
end

-- r = boss Power / player Power and its band (Config.Fight.band).
function Fight.rate(bossPower: number, playerPower: number): (number, any)
	local ratio = if playerPower > 0 then bossPower / playerPower else math.huge
	return math.min(ratio, RATIO_CAP), Config.Fight.band(ratio)
end

local function freeze(player: Player)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not hum or frozen[player] then
		return
	end
	frozen[player] = { hum = hum, walk = hum.WalkSpeed, jumpPower = hum.JumpPower, jumpHeight = hum.JumpHeight }
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
end

local function unfreeze(player: Player)
	local f = frozen[player]
	frozen[player] = nil
	if f and f.hum.Parent then
		f.hum.WalkSpeed = f.walk
		f.hum.JumpPower = f.jumpPower
		f.hum.JumpHeight = f.jumpHeight
	end
end

local function refuse(player: Player, padId: string, reason: string)
	Fight.stats.refused[reason] = (Fight.stats.refused[reason] or 0) + 1
	local pad = Zones.pad(padId)
	local p = Session.get(player)
	local playerPower = if p then p.power else 0
	local bossPower = if pad then pad.power else 0
	local ratio, band = Fight.rate(bossPower, playerPower)
	Net.get("Fight", "State"):FireClient(player, {
		fightId = 0,
		state = "refused",
		reason = reason,
		padId = padId,
		creatureId = if pad then pad.creatureId else "",
		bossPower = bossPower,
		playerPower = playerPower,
		ratio = ratio,
		band = band.id,
		zoneMult = Config.Fight.ZONE_MULT[band.id],
		goodMs = band.goodMs, -- RETIRING (M3-07)
		perfectMs = band.perfectMs,
		health = 0,
		maxHealth = 0,
		hearts = 0,
	})
end

-- M3 W3 integration (fix-up list, the roam server's flag): where a lost fight knocks the player to. Out along the line
-- from the boss through the player to the boss's fight range + RING_SLACK + 2, at the player's own height (never up),
-- stopped short of any wall a ray finds (Config.Fight.SPOT.AVATAR_RADIUS of air), and pulled back toward the player
-- until it lies inside the zone's room (the roam area grown by SHOULDER - AVATAR_RADIUS, outside every keep-out): the
-- invisible blockers (HFB_Blocker) have CanQuery off, so the room is what keeps the knock inside the walls. nil = stay.
function Fight.knockSpot(player: Player, id: string, pad: any, rootPos: Vector3): Vector3?
	local S = Config.Fight.SPOT
	local RoamSys = require(script.Parent.Roam) :: any -- (Roam is required further down this file)
	local centre = Vector3.new(pad.ring.Position.X, rootPos.Y, pad.ring.Position.Z)
	local d = rootPos - centre
	local dir = Vector3.new(d.X, 0, d.Z)
	dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
	local want = centre + dir * (pad.radius + Config.Fight.RING_SLACK + 2)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = {}
	if player.Character then
		table.insert(exclude, player.Character)
	end
	for _, tag in ipairs({ "HFB_Boss", Config.Zones.ROAM_AREA_TAG, Config.Zones.ROAM_BLOCK_TAG }) do
		for _, b in ipairs(CollectionService:GetTagged(tag)) do
			table.insert(exclude, b)
		end
	end
	params.FilterDescendantsInstances = exclude
	local move = want - rootPos
	if move.Magnitude < 1e-3 then
		return nil
	end
	local unit = move.Unit
	local len = move.Magnitude
	local hit = workspace:Raycast(rootPos, unit * (len + S.AVATAR_RADIUS), params)
	if hit then
		len = math.max(0, hit.Distance - S.AVATAR_RADIUS)
	end
	local info = Ids.parseRoamer(id) and RoamSys.get(id)
	if info then
		local RoamMath = require(ReplicatedStorage.Shared.Roam) :: any
		local rect, blocks = RoamSys.rect(info.zone), RoamSys.blocks(info.zone)
		local grow = Config.Zones.REGION.SHOULDER - S.AVATAR_RADIUS
		while len > 0.25 and not (RoamMath.inRect(rect, rootPos + unit * len, grow) and not RoamMath.pointBlocked(blocks, rootPos + unit * len)) do
			len -= 0.5
		end
	end
	if len <= 0.25 then
		return nil
	end
	return rootPos + unit * len
end

local function finish(player: Player, f: FightT, state: string, reason: string?)
	if f.over then
		return
	end
	f.over = true
	if fights[player] == f then
		fights[player] = nil
	end
	logEvent({ kind = state, fightId = f.fightId, health = f.health, hearts = f.hearts, at = workspace:GetServerTimeNow() })
	if player.Parent == Players then
		Net.get("Fight", "State"):FireClient(player, statePayload(f, state, reason))
	end
	if state == "win" then
		unfreeze(player)
		Zones.markBeaten(player, f.padId)
		Funnel.mark(player, "FirstBossBeaten")
	elseif state == "loss" and (reason == "died" or reason == "left") then
		unfreeze(player)
		Zones.closeFor(player, f.padId, Config.Fight.PAD_COOLDOWN_S)
	elseif state == "loss" then
		-- Knocked back out of the ring and down for KNOCKDOWN_S; that pad closed to the player for PAD_COOLDOWN_S.
		knockUntil[player] = workspace:GetServerTimeNow() + Config.Fight.KNOCKDOWN_S
		Zones.closeFor(player, f.padId, Config.Fight.PAD_COOLDOWN_S)
		local pad = Zones.pad(f.padId)
		local r = Bag.root(player)
		if pad and r then
			local out = Fight.knockSpot(player, f.padId, pad, r.Position)
			local c = player.Character :: Model
			if out then
				c:PivotTo(CFrame.lookAt(out, Vector3.new(pad.ring.Position.X, out.Y, pad.ring.Position.Z)))
			end
		end
		task.delay(Config.Fight.KNOCKDOWN_S, function()
			if not fights[player] then
				unfreeze(player)
			end
		end)
	else
		-- run (and a death or leave): no knockdown; the pad cooldown of a loss applies (TEAM CALL M1-06d).
		unfreeze(player)
		if state == "run" then
			Zones.closeFor(player, f.padId, Config.Fight.PAD_COOLDOWN_S)
		end
	end
	for _, fn in ipairs(endFns) do
		task.spawn(fn, player, f, state)
	end
end
Fight.finish = finish

-- One huss of a release at its beat (called by Systems/Punch's beat queue; M3-03, m3-contract.md E): grade is the
-- release grade 'one'|'two'|'three', n = 1..hussies; damage = Power at fight start x HUSS_VALUE[grade] x (BIG_MULT on
-- beat 3). Fight.Beat.size = the grade. Returns (contact, won). B22: health is checked first; the beat that empties
-- the bar wins and the caller stops the burst.
function Fight.applyBeat(player: Player, fightId: number, burstSeq: number, grade: string, n: number): (boolean, boolean)
	local f = fights[player]
	if not f or f.over or f.fightId ~= fightId or f.health <= 0 then
		return false, false
	end
	local gv = Config.Punch.HUSS_VALUE[grade] or 0
	local damage = f.playerPower * gv * (if n == 3 then Config.Punch.BIG_MULT else 1) * Boosts.get(player, "damage")
	f.health = math.max(0, f.health - damage)
	local won = f.health <= 0
	logEvent({ kind = "beat", fightId = f.fightId, burstSeq = burstSeq, n = n, damage = damage, health = f.health, won = won, at = workspace:GetServerTimeNow() })
	Net.get("Fight", "Beat"):FireClient(player, {
		fightId = f.fightId,
		burstSeq = burstSeq,
		n = n,
		size = grade,
		big = n == 3,
		damage = damage,
		health = f.health,
		won = won,
	})
	if won then
		finish(player, f, "win")
	end
	return true, won
end

-- A heart lost in the fight (M3: why 'stall' = a slot with no press, 'one' = a one-huss release from
-- Config.Fight.ONE_HUSS_HEART_FROM up; Ids.HEART_WHY): one heart; the last heart is the loss.
function Fight.miss(player: Player, why: string)
	local f = fights[player]
	if not f or f.over then
		return
	end
	f.hearts = math.max(0, f.hearts - 1)
	local last = f.hearts == 0
	logEvent({ kind = "heart", why = why, fightId = f.fightId, hearts = f.hearts, at = workspace:GetServerTimeNow() })
	Net.get("Fight", "Heart"):FireClient(player, { fightId = f.fightId, hearts = f.hearts, last = last, why = why })
	if last then
		finish(player, f, "loss")
	end
end

-- Fight.Start's checks, in order; returns nil when the fight may start, else the refusal reason.
-- Reasons (TEAM CALL M1-06c): bad, pad, dead, running, knocked, carrying, closed, ring.
function Fight.canStart(player: Player, padId: any): string?
	if not Net.isShortString(padId, 40) then
		return "bad"
	end
	if Ids.parseRoamer(padId) then
		return Fight.canStartRoamer(player, padId)
	end
	-- M3 W3 integration: the pads are retired (Systems/Zones); a pad id is no boss any more
	return "pad"
end

local function flatUnit(v: Vector3): Vector3?
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.01 then f.Unit else nil
end

-- The root's height above the floor for this rig (R15: HipHeight + half the root; R6: legs of 2).
local function rootHeightOf(hum: Humanoid, root: BasePart): number
	if hum.RigType == Enum.HumanoidRigType.R15 then
		return hum.HipHeight + root.Size.Y / 2
	end
	return root.Size.Y / 2 + 2
end

-- ================================================================ M3-F1-1+F5-1: the start entry on a ROAMING boss
-- (F5, D 2.4; contract section 1 Fight.Start; Systems/Roam). Owned by M3-F1-1+F5-1 down to Fight.begin's end; the rest
-- of this file is not. A roamer id ('z1_anchor', 'z3_roam2', 'z4_titan') takes this path; a pad id the M2 path below
-- (RETIRING with the pads).
-- Order (contract, with M1's dead/knocked kept in place): roamerId parses and is live -> 'bad'; no root/profile ->
-- 'dead'; carrying -> 'carrying'; a fight running -> 'running'; knocked down -> 'knocked'; beaten by this player (the
-- anchor for ROAM.ANCHOR_BACK_S, a roll once) -> 'beaten'; the root's flat distance to the roamer's SERVER position at
-- receipt (nearest over the last ROAM.LAG_S) > ground half-extent + FIGHT_RANGE_PAD + SLACK, or more than 10 studs
-- above or below it -> 'ring'; the player's own loss/run cooldown on that roamer (Zones.isOpen) -> 'closed'.
-- Spam: Net's rate limit (Config.Punch.RATE "Fight.Start") drops extra sends before this runs.
local Roam = require(script.Parent.Roam)

function Fight.canStartRoamer(player: Player, id: string): string?
	local info = Roam.get(id)
	if not info then
		return "bad"
	end
	local r = Bag.root(player)
	local p = Session.get(player)
	if not r or not p then
		return "dead"
	end
	if p.carry ~= nil then
		return "carrying"
	end
	if fights[player] then
		return "running"
	end
	if Fight.knockedDown(player) then
		return "knocked"
	end
	if Roam.isBeaten(player, id) then
		return "beaten"
	end
	local t = Zones.now()
	if info.kind == "titan" and info.endsAt and t >= info.endsAt then
		return "closed" -- M4-F10-1: a Titan past its 5 minutes (still held by a running fight) takes no new fights
	end
	local ok = Roam.inRange(id, r.Position, t)
	local at = Roam.positionAt(id, t) :: Vector3
	if not ok or math.abs(r.Position.Y - at.Y) > 10 then
		return "ring"
	end
	if not Zones.isOpen(player, id) then
		return "closed"
	end
	return nil
end

-- Where the player stands against a roamer: on the line from the boss toward `fromPos`, at its ground half-extent +
-- GAP_H x H, short of walls (one ray per tried line, as fightSpot), outside every keep-out and inside the zone's room
-- (the roam area grown by SHOULDER - AVATAR_RADIUS); the line turns in 15 degree steps (either way, all round) to the
-- nearest that has MIN_GAP of air. Facing the boss. bossAt = the held ground position (Fight.State.bossPos).
function Fight.roamSpot(id: string, fromPos: Vector3, rootHeight: number, ignore: { Instance }, bossAt: Vector3): CFrame?
	local info = Roam.get(id)
	if not info then
		return nil
	end
	local S = Config.Fight.SPOT
	local ext = Roam.extent(id)
	local rect = Roam.rect(info.zone)
	local blocks = Roam.blocks(info.zone)
	local RoamMath = require(ReplicatedStorage.Shared.Roam) :: any
	local grow = Config.Zones.REGION.SHOULDER - S.AVATAR_RADIUS
	local y = bossAt.Y + rootHeight
	local c = Vector3.new(bossAt.X, y, bossAt.Z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = {}
	for _, i in ipairs(ignore) do
		table.insert(exclude, i)
	end
	for _, tag in ipairs({ "HFB_Blocker", "HFB_Boss", Config.Zones.ROAM_AREA_TAG, Config.Zones.ROAM_BLOCK_TAG }) do
		for _, b in ipairs(CollectionService:GetTagged(tag)) do
			table.insert(exclude, b)
		end
	end
	params.FilterDescendantsInstances = exclude
	local want = ext.half + S.GAP_H * ext.H
	local base = flatUnit(fromPos - bossAt) or Vector3.new(0, 0, 1)
	local bestPos, bestGap = nil :: Vector3?, -math.huge
	for step = 0, 24 do -- 0, +15, -15 ... +180
		local deg = math.ceil(step / 2) * 15 * (if step % 2 == 1 then 1 else -1)
		local d = CFrame.Angles(0, math.rad(deg), 0) * base
		local tt = want
		local hit = workspace:Raycast(c, d * (tt + S.AVATAR_RADIUS), params)
		if hit then
			tt = math.min(tt, hit.Distance - S.AVATAR_RADIUS)
		end
		local pos = c + d * tt
		local gap = tt - ext.half
		if RoamMath.inRect(rect, pos, grow) and not RoamMath.pointBlocked(blocks, pos) then
			if gap > bestGap then
				bestPos, bestGap = pos, gap
			end
			if gap >= S.MIN_GAP then
				bestPos = pos
				break
			end
		end
	end
	if not bestPos then
		return nil
	end
	return CFrame.lookAt(bestPos :: Vector3, c)
end

-- Moves the character to the roam fight spot. Validated: finite, no further from the boss than its half-extent + GAP_H
-- x H + a stud, and no further from where the player stood than twice the allowed range + 10.
local function standAtRoamSpot(player: Player, id: string, bossAt: Vector3): Vector3?
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = Bag.root(player)
	if not (char and hum and root) then
		return nil
	end
	local cf = Fight.roamSpot(id, root.Position, rootHeightOf(hum, root), { char }, bossAt)
	if not cf then
		return nil
	end
	local p = cf.Position
	local ext = Roam.extent(id)
	local dBoss = Vector3.new(p.X - bossAt.X, 0, p.Z - bossAt.Z).Magnitude
	local moved = (p - root.Position).Magnitude
	local _, _, allowed = Roam.inRange(id, root.Position, Zones.now())
	if p ~= p or dBoss > ext.half + Config.Fight.SPOT.GAP_H * ext.H + 1 or moved > 2 * allowed + 10 then
		warn(("[HFB] Fight: roam fight spot refused (boss %.1f, moved %.1f)"):format(dBoss, moved))
		return nil
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	char:PivotTo(cf)
	return p
end

local function beginRoamer(player: Player, id: string): FightT?
	local why = Fight.canStartRoamer(player, id)
	if why then
		if why ~= "bad" then
			refuse(player, id, why)
		else
			Fight.stats.refused.bad = (Fight.stats.refused.bad or 0) + 1
		end
		return nil
	end
	local info = Roam.get(id)
	local p = Session.get(player) :: Session.Profile
	local ratio, band = Fight.rate(info.power, p.power)
	nextId += 1
	local health = Config.Fight.HEALTH_PER_POWER * info.power
	local f: FightT = {
		fightId = nextId,
		padId = id, -- the roamer id travels in padId (Fight.State.padId) so finish / Zones / onEnd need no second path
		creatureId = info.creatureId,
		bossPower = info.power,
		playerPower = p.power,
		ratio = ratio,
		band = band.id,
		zoneMult = Config.Fight.ZONE_MULT[band.id] or 1,
		goodMs = band.goodMs, -- RETIRING (M3-07)
		perfectMs = band.perfectMs,
		health = health,
		maxHealth = health,
		hearts = Boosts.get(player, "hearts"),
		startedAt = workspace:GetServerTimeNow(),
		over = false,
	}
	;(f :: any).roamerId = id
	;(f :: any).variant = info.variant
	fights[player] = f
	freeze(player)
	-- the roamer stops for everyone (D 2.3) where the server has it now; the spot is built around that point
	Roam.hold(id, f.fightId, player)
	f.bossPos = Roam.positionAt(id, Zones.now())
	f.spot = if f.bossPos then standAtRoamSpot(player, id, f.bossPos :: Vector3) else nil
	Funnel.mark(player, "FirstFightStarted")
	logEvent({ kind = "started", fightId = f.fightId, roamerId = id, ratio = ratio, band = band.id, health = health, at = f.startedAt })
	Net.get("Fight", "State"):FireClient(player, statePayload(f, "started"))
	for _, fn in ipairs(startFns) do
		task.spawn(fn, player, f)
	end
	return f
end
-- ================================================================ end of the roam start entry (begin below routes to it)

function Fight.begin(player: Player, padId: string): FightT?
	if Net.isShortString(padId, 40) and Ids.parseRoamer(padId) then
		return beginRoamer(player, padId) -- M3-F1-1+F5-1: a roaming boss
	end
	-- M3 W3 integration: the pads are retired; anything else is refused 'bad' (Net already checked the type)
	Fight.stats.refused.bad = (Fight.stats.refused.bad or 0) + 1
	return nil
end

function Fight.start()
	Net.onServerEvent("Fight", "Start", function(player, payload)
		-- { roamerId } (F5). The pads are retired (M3 W3 integration): a { padId } payload starts nothing ('bad').
		Fight.begin(player, payload.roamerId)
	end)
	Net.onServerEvent("Fight", "Run", function(player, _payload)
		local f = fights[player]
		if f and not f.over then
			finish(player, f, "run")
		end
	end)
	-- A disconnect is a loss (brief system 4); a death ends the fight the same way.
	Players.PlayerRemoving:Connect(function(player)
		local f = fights[player]
		if f then
			finish(player, f, "loss", "left")
		end
		fights[player] = nil
		knockUntil[player] = nil
		frozen[player] = nil
	end)
	local function watchCharacter(player: Player)
		player.CharacterAdded:Connect(function(c)
			frozen[player] = nil
			local f = fights[player]
			if f then
				finish(player, f, "loss", "died")
			end
			local hum = c:WaitForChild("Humanoid", 5) :: Humanoid?
			if hum then
				hum.Died:Connect(function()
					local g = fights[player]
					if g then
						finish(player, g, "loss", "died")
					end
				end)
			end
		end)
	end
	Players.PlayerAdded:Connect(watchCharacter)
	for _, p in ipairs(Players:GetPlayers()) do
		watchCharacter(p)
	end
	-- A wipe or a carry starting mid-fight (test hooks, M1-11) ends the fight without a result.
	Session.onChanged(function(player, key, value)
		local f = fights[player]
		if f and key == "carry" and value ~= nil then
			finish(player, f, "run", "carrying")
		end
	end)
end

return Fight
