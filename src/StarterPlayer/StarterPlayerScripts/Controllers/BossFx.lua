--!nonstrict
-- BossFx: auras around big bosses and attack effects (M3-F4-1; requirements/m3-boss-motion-and-auras.md sections 4, 5, 7).
-- Client only, visual only: the server sends nothing for it. Bosses are Persistent models; every effect is client-created in
-- workspace.FxClient and pooled (nothing is made per hit; no Debris; one Heartbeat connection).
--
--   BossFx.start()                      once, from Main.client.lua (the tech-lead wires it): finds bosses, hooks BossMoves.onMove,
--                                       connects the one Heartbeat, listens to the test hooks.
--   BossFx.notify(model, name, phase, info?)   what BossMoves.onMove calls (signal:Connect(function(boss, moveName, phase)), see
--                                       the Interface in requirements/m3-boss-motion-and-auras.md): attack and lastHeart on "windup" and "impact",
--                                       enrageRoar and defeat on "start", cheer on "start", walk on "step" (footfall dust, tier >= 4);
--                                       tier 1 to 3 attack / lastHeart "impact": the pack's 3 or 4 strike cubes only;
--                                       info.strike = the striking group (BossMoves.strikeGroup).
--   M5-F-4 (P3, fights that fight back): hookFight() (called by start) listens to Controllers/FightEvents and, on the fought boss of ANY tier,
--                                       plays BossMoves windup / staggered / strike and these: BossFx.fightWindup(model, secs) (red ground ring, the
--                                       voxel "!", the red tint, the tier's charge burst), fightCounter(model) (yellow ring + burst at the boss),
--                                       fightStrike(model, info) (red ring + burst on the avatar), fightEnd(model) (park all). One telegraph
--                                       at a time, pooled; Config.BossFx.FIGHT. HFB_FxShow `<id>:fightWindup | fightCounter | fightHit | fightUnwind`.
--   BossFx.setHealth(model, health, maxHealth)  Fight calls it on each beat: the first time health/max <= ENRAGE_AT -> enrage.
--   BossFx.setFighting(model, on)       a fighting boss always has its place in the aura budget (on=false also ends the enrage).
--   BossFx.add(model) / BossFx.remove(model)    track / untrack a boss model (discovery calls them; checks do too).
--   BossFx.stats() / BossFx.level() / BossFx.setLevel(n, pin?) / BossFx.govern(dt) / BossFx.step(dt) / BossFx.update()
--   BossFx.counts(kind, tier, level) -> the Emit counts of one effect (pure; the check reads it)
--   BossFx.setCameraOverride(cf?, fov?) test seam: selection uses this camera instead of workspace.CurrentCamera
--
-- Who gets what (Config numbers below, same names as the requirement's Config.BossFx): tier >= AURA_MIN_TIER (5) a standing aura
-- (orbiting Neon cubes, a Disc ground ring, rising sparks on tier 6, a pulse on tier 6); tier >= ATTACK_MIN_TIER (4) the wind-up
-- charge, impact ring and cubes, enrage roar burst, defeat burst. Tier 1 to 3: nothing from here. Keyed by the creature's tier, never zone.
-- Colours and textures come only from Skin.Effects. No PointLight, Highlight, Beam, Trail or soft sprite anywhere.
--
-- The Titan (M4-F10-3, TEAM CALL M3-R4; Config.BossFx.TITAN, Skin Effects.titan): a model whose attribute Variant is "titan" (BossVisuals
-- sets it on a roamer; Base/Carry should set it on a placed one, see verification/m4-f10-ultra-look.md) is treated as tier 6 whatever its
-- creature's tier, draws the strongest aura (16 cubes, a faster ring, sparks, a 2 s pulse), takes priority in the aura budget (after
-- the fighting boss), is tinted toward the Titan colour, and has a bigger defeat burst. Arrival (once, when a titanHere announcement
-- is followed by that Titan being drawn within 20 s): a ground slam ring (two waves), rising cubes and a sky beam of stacked Neon
-- blocks, <= 1.5 s, plus Feel's `titanArrive` row when Config.Feel has it. A Titan with no RoamerId (placed on a pad) keeps a modest aura.
--   BossFx.setVariant(model, v?)        re-reads / sets the Variant attribute now (BossFx.add reads it too; update() every 0.25 s re-reads it)
--   BossFx.arrive(model)                plays the arrival on a tracked Titan (the announcement and HFB_FxShow `<id>:titanArrive` call it)
--
-- Config: Config.BossFx (Shared/Config/BossFx.lua, numbers only), read live as BossFx.CFG.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Ids = require(Shared.Ids)
local TestHooks = require(Shared.TestHooks)
local ConfigAll = require(Shared.Config)

local BossFx = {}

local CFG = (ConfigAll :: any).BossFx -- Shared/Config/BossFx.lua (M3-FC-1 moved the numbers there; read live)
do -- numbers from Config.BossFx override the defaults (keys of the same shape)
	local over = (ConfigAll :: any).BossFx
	if type(over) == "table" then
		for k, v in pairs(over) do
			CFG[k] = v
		end
	end
end
BossFx.CFG = CFG

local clock = os.clock
local clamp = math.clamp
local ceil = math.ceil
local rad = math.rad

-- state ------------------------------------------------------------------------------------------------------
local tracked = {} -- model -> rec
local nTracked = 0
local startLevel = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 1 else 3
local level = startLevel
local pinned = false
local frameEma = 1 / 60
local slowT, fastT = 0, 0
local camOverride, fovOverride
local fxFolder -- workspace.FxClient
local auraPool = {} -- cubeCount -> { sets }
local auraCreated = 0
local attackPool = {} -- idle attack sets
local attackBusy = {} -- sets in use
local attackCreated = 0
local selectAcc = 0
local textureMode = nil -- last HFB_FxTexture seen
local started = false
local bmConnected = false
local conns = {}
local lastReportAt = 0
local discoverAt = 0
local TITAN = CFG.TITAN
local pendingArrive = nil -- { id = creatureId?, t = clock() } armed by a titanHere announcement
local arrival = nil -- the one sky beam: { parts, n, t0, pos, main, accent, active }

local function folder()
	if fxFolder and fxFolder.Parent then
		return fxFolder
	end
	local f = workspace:FindFirstChild("FxClient") -- stream-ok: created by this module, found again if a check removed it
	if not f then
		f = Instance.new("Folder")
		f.Name = "FxClient"
		f.Parent = workspace
	end
	fxFolder = f
	return f
end

local function texture(): string
	local mode = TestHooks.get("FxTexture")
	if mode == "empty" then
		return ""
	end
	return Skin.get("Effects.square") or ""
end

local function fxColors(rec)
	if rec.enraged then
		local e = Skin.need("Effects.enrage")
		return e.main, e.accent
	end
	if rec.titan then
		local t = Skin.need("Effects.titan")
		return t.main, t.accent
	end
	local o = Skin.get("Effects.creatureFx." .. rec.id)
	local c = (o and o.main and o.accent) and o or Skin.need("Effects.tierFx." .. rec.tier) -- M6-CR-S2: a row with only puff / aurora keeps the tier's colours
	return c.main, c.accent
end

-- the Titan aura numbers of one boss: a roaming Titan is the strongest aura, a placed one (no RoamerId) a modest one
local function cubesOf(rec): number
	if rec.special then
		return (ConfigAll :: any).Rewards.DAY7.AURA_CUBES -- M6-CR-S1: the day-7 special's own aura (m6-design s1), 8 cubes
	end
	if rec.titan then
		return if rec.roam then TITAN.CUBES else TITAN.PLACED_CUBES
	end
	return CFG.ORBIT_CUBES[math.min(rec.tier, 6)] or 6
end
local function ringRateOf(rec): number
	if rec.special then
		return CFG.SPECIAL_RING_RATE -- the special's one emitter (the ring); no sparks, no pulse
	end
	local r = if rec.titan then (if rec.roam then TITAN.RING_RATE else TITAN.PLACED_RING_RATE) else (CFG.RING_RATE[rec.tier] or 0) -- M5-B-2: no ring row for tier 0 (the Starter has no aura)
	return r * (if rec.enraged then 2 else 1)
end
local function sparksOf(rec): boolean
	return rec.tier >= 6 and (not rec.titan or rec.roam == true)
end
local function pulsesOf(rec): boolean
	return rec.tier >= 6 and (not rec.titan or rec.roam == true)
end
local function rangeOf(rec, q: number): number
	return CFG.RANGE[q] * (if rec.titan and rec.roam then TITAN.RANGE_MULT else 1)
end

local function heightOf(model: Model, id: string): number
	local h = model:GetAttribute("H")
	if type(h) == "number" and h > 0 then
		return h
	end
	local s = Skin.get("Models.creatures." .. id .. ".heightStuds")
	return if type(s) == "number" then s else 8
end

local function newPart(size: Vector3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.Size = size
	if neon then
		p.Material = Enum.Material.Neon
	else
		p.Transparency = 1
	end
	return p
end

local function seq(...): NumberSequence
	return NumberSequence.new({ ... })
end
local function kp(t, v)
	return NumberSequenceKeypoint.new(t, v)
end

-- A ParticleEmitter with the house defaults: hard square, no glow, no light.
local function emitter(parent: Instance, o): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Rate = o.rate or 0
	e.Lifetime = o.life or NumberRange.new(0.4)
	e.Speed = o.speed or NumberRange.new(0)
	e.SpreadAngle = Vector2.new(0, 0)
	e.Drag = 0
	e.Acceleration = o.accel or Vector3.zero
	e.LightEmission = 0
	e.LightInfluence = 0
	e.ZOffset = o.zoff or 0
	e.Rotation = NumberRange.new(0)
	e.RotSpeed = NumberRange.new(0)
	e.Orientation = Enum.ParticleOrientation.FacingCamera
	e.LockedToPart = o.locked or false
	e.Shape = o.shape or Enum.ParticleEmitterShape.Box
	e.ShapeStyle = o.style or Enum.ParticleEmitterShapeStyle.Volume
	e.ShapeInOut = o.inout or Enum.ParticleEmitterShapeInOut.Outward
	if o.dir then
		e.EmissionDirection = o.dir
	end
	e.Size = o.size or seq(kp(0, 0.4), kp(1, 0))
	e.Transparency = o.trans or seq(kp(0, 0), kp(1, 0.2))
	e.Texture = texture()
	e.Parent = parent
	return e
end

-- aura sets --------------------------------------------------------------------------------------------------
local function buildAura(n: number)
	local set = { n = n, cubes = {}, pad = newPart(Vector3.new(4, 0.2, 4), false), live = false, key = "" }
	for i = 1, n do
		local c = newPart(Vector3.one * 0.5, true)
		c.Name = "AuraCube"
		set.cubes[i] = c
	end
	set.pad.Name = "AuraPad"
	set.ring = emitter(set.pad, {
		rate = 8, life = NumberRange.new(CFG.RING_LIFE), speed = NumberRange.new(0.3, 0.9), locked = true,
		shape = Enum.ParticleEmitterShape.Disc, style = Enum.ParticleEmitterShapeStyle.Surface,
		inout = Enum.ParticleEmitterShapeInOut.Outward, dir = Enum.NormalId.Top, zoff = 0.3,
		size = seq(kp(0, 0.35), kp(0.7, 0.35), kp(1, 0)), trans = seq(kp(0, 0), kp(0.5, 0.5), kp(1, 1)),
	})
	set.ring:SetAttribute("est", 0)
	set.sparks = emitter(set.pad, {
		rate = CFG.SPARK_RATE, life = NumberRange.new(CFG.SPARK_LIFE), speed = NumberRange.new(1), locked = true,
		shape = Enum.ParticleEmitterShape.Box, style = Enum.ParticleEmitterShapeStyle.Volume, dir = Enum.NormalId.Top,
		size = seq(kp(0, 0.3), kp(1, 0)), trans = seq(kp(0, 0), kp(1, 0.4)),
	})
	set.pulse = emitter(set.pad, {
		rate = 0, life = NumberRange.new(0.45), speed = NumberRange.new(4),
		shape = Enum.ParticleEmitterShape.Disc, style = Enum.ParticleEmitterShapeStyle.Surface,
		inout = Enum.ParticleEmitterShapeInOut.Outward, dir = Enum.NormalId.Top,
		size = seq(kp(0, 0.35), kp(1, 0)), trans = seq(kp(0, 0), kp(1, 0.3)),
	})
	auraCreated += 1
	return set
end

local function acquireAura(n: number)
	local pool = auraPool[n]
	local set = pool and table.remove(pool)
	return set or buildAura(n)
end

local function setEmitters(set, on: boolean)
	set.ring.Enabled = on
	set.sparks.Enabled = on and set.hasSparks
end

local function parkAura(set)
	setEmitters(set, false)
	set.ring.Rate = 0
	set.sparks.Rate = 0
	set.ring:SetAttribute("est", 0)
	set.sparks:SetAttribute("est", 0)
	set.pad.Parent = nil
	for _, c in ipairs(set.cubes) do
		c.Parent = nil
	end
	set.live = false
	set.mode = nil
	set.key = ""
end

local function releaseAura(set)
	parkAura(set)
	local pool = auraPool[set.n]
	if not pool then
		pool = {}
		auraPool[set.n] = pool
	end
	if #pool < CFG.POOL_AURA_MAX then
		table.insert(pool, set)
	else
		set.pad:Destroy()
		for _, c in ipairs(set.cubes) do
			c:Destroy()
		end
	end
end

local function applyColors(rec, set)
	local main, accent = fxColors(rec)
	local key = tostring(main) .. tostring(accent) .. (if rec.flashUntil and clock() < rec.flashUntil then "f" else "")
	if set.key == key then
		return
	end
	set.key = key
	local cubeMain = if rec.flashUntil and clock() < rec.flashUntil then accent else main
	for i, c in ipairs(set.cubes) do
		c.Color = if i % 3 == 0 then accent else cubeMain
	end
	set.ring.Color = ColorSequence.new(main, accent)
	set.sparks.Color = ColorSequence.new(accent)
	set.pulse.Color = ColorSequence.new(main, accent)
end

-- the estimated live particles of a full aura at quality q before the budget scale
local function auraEst(rec): number
	local est = ringRateOf(rec) * CFG.RING_LIFE
	if sparksOf(rec) then
		est += (if rec.titan then TITAN.SPARK_RATE else CFG.SPARK_RATE) * CFG.SPARK_LIFE
	end
	return est
end

local function setMode(rec, mode: string?, scale: number)
	local set = rec.set
	if mode == nil then
		if set then
			releaseAura(set)
			rec.set = nil
		end
		rec.mode = nil
		return
	end
	local n = cubesOf(rec)
	if not set then
		set = acquireAura(n)
		rec.set = set
		set.pad.Parent = folder()
		set.live = true
		set.key = ""
		local lite = mode == "lite"
		for i, c in ipairs(set.cubes) do
			c.Size = Vector3.one * clamp(0.05 * rec.H, 0.35, 0.8) * (if rec.titan then TITAN.CUBE_SCALE else 1)
			c.Transparency = 0
			c.Parent = if lite and i > ceil(n / 2) then nil else folder()
		end
		set.pad.Size = Vector3.new(1.1 * rec.H, 0.2, 1.1 * rec.H)
		set.sparks.Speed = NumberRange.new(0.2 * rec.H)
		set.pulse.Speed = NumberRange.new(1.2 * rec.H)
		set.hasSparks = sparksOf(rec)
		set.nextPulse = clock() + 1
		rec.mode = nil
	end
	if rec.mode ~= mode then
		local lite = mode == "lite"
		for i, c in ipairs(set.cubes) do
			local show = not (lite and i > ceil(n / 2))
			c.Parent = if show then folder() else nil
		end
		rec.mode = mode
	end
	applyColors(rec, set)
	if mode == "full" then
		local ringRate = ringRateOf(rec) * scale
		set.ring.Rate = ringRate
		set.ring:SetAttribute("est", ringRate * CFG.RING_LIFE)
		if set.hasSparks then
			local sr = (if rec.titan then TITAN.SPARK_RATE else CFG.SPARK_RATE) * scale
			set.sparks.Rate = sr
			set.sparks:SetAttribute("est", sr * CFG.SPARK_LIFE)
		else
			set.sparks.Rate = 0
			set.sparks:SetAttribute("est", 0)
		end
		setEmitters(set, true)
	else
		setEmitters(set, false)
		set.ring:SetAttribute("est", 0)
		set.sparks:SetAttribute("est", 0)
	end
end

-- attack sets -------------------------------------------------------------------------------------------------
local function buildAttack()
	local set = { strike = newPart(Vector3.one, false), gA = newPart(Vector3.new(4, 0.2, 4), false), gB = newPart(Vector3.new(2, 0.2, 2), false), busyUntil = 0 }
	set.strike.Name = "AtkStrike"
	set.gA.Name = "AtkRing"
	set.gB.Name = "AtkFeet"
	local ZERO = NumberRange.new(0)
	set.charge = emitter(set.strike, {
		life = NumberRange.new(0.15), speed = NumberRange.new(6), shape = Enum.ParticleEmitterShape.Sphere,
		style = Enum.ParticleEmitterShapeStyle.Surface, inout = Enum.ParticleEmitterShapeInOut.Inward,
		size = seq(kp(0, 0.3), kp(1, 0.1)), trans = seq(kp(0, 0), kp(1, 0.3)),
	})
	set.ground = emitter(set.gA, {
		life = NumberRange.new(0.2), speed = NumberRange.new(3), shape = Enum.ParticleEmitterShape.Disc,
		style = Enum.ParticleEmitterShapeStyle.Surface, inout = Enum.ParticleEmitterShapeInOut.Inward,
		dir = Enum.NormalId.Top, size = seq(kp(0, 0.3), kp(1, 0.1)),
	})
	set.cubes = emitter(set.strike, {
		life = NumberRange.new(0.35, 0.5), speed = NumberRange.new(9, 15), accel = Vector3.new(0, -30, 0),
		shape = Enum.ParticleEmitterShape.Sphere, inout = Enum.ParticleEmitterShapeInOut.Outward,
		size = seq(kp(0, 0.45), kp(1, 0)),
	})
	set.cubesDefaults = true
	set.shock = emitter(set.gB, {
		life = NumberRange.new(0.4), speed = NumberRange.new(4), shape = Enum.ParticleEmitterShape.Disc,
		style = Enum.ParticleEmitterShapeStyle.Surface, inout = Enum.ParticleEmitterShapeInOut.Outward,
		dir = Enum.NormalId.Top, size = seq(kp(0, 0.35), kp(1, 0)),
	})
	set.dust = emitter(set.gB, {
		life = NumberRange.new(0.4, 0.6), speed = NumberRange.new(3), accel = Vector3.new(0, -10, 0),
		shape = Enum.ParticleEmitterShape.Box, dir = Enum.NormalId.Top, size = seq(kp(0, 0.5), kp(1, 0)),
	})
	set.star = emitter(set.strike, { life = NumberRange.new(0.08), speed = ZERO, size = seq(kp(0, 2), kp(1, 0)) })
	set.confetti = emitter(set.strike, {
		life = NumberRange.new(0.8, 1.2), speed = NumberRange.new(10, 20), accel = Vector3.new(0, -25, 0),
		shape = Enum.ParticleEmitterShape.Sphere, size = seq(kp(0, 0.4), kp(1, 0.1)),
	})
	attackCreated += 1
	return set
end

local function acquireAttack(now: number)
	local set = table.remove(attackPool)
	if not set then
		if attackCreated >= CFG.ATTACK_SETS then
			return nil -- all sets busy: the effect is dropped, never allocated per hit
		end
		set = buildAttack()
	end
	set.strike.Parent = folder()
	set.gA.Parent = folder()
	set.gB.Parent = folder()
	if set.restoreCubes then -- the cash cheer re-tuned the cube emitter: put the impact tuning back
		set.restoreCubes = nil
		set.cubes.Lifetime = NumberRange.new(0.35, 0.5)
		set.cubes.Speed = NumberRange.new(9, 15)
		set.cubes.Acceleration = Vector3.new(0, -30, 0)
		set.cubes.Size = seq(kp(0, 0.45), kp(1, 0))
	end
	if set.restoreShock then -- the Titan arrival made the shock ring big: put the impact tuning back
		set.restoreShock = nil
		set.shock.Size = seq(kp(0, 0.35), kp(1, 0))
	end
	attackBusy[set] = true
	set.busyUntil = now + 1.4
	set.shock2At = nil
	return set
end

local function releaseAttack(set)
	attackBusy[set] = nil
	for _, e in ipairs({ set.charge, set.ground, set.cubes, set.shock, set.dust, set.star, set.confetti }) do
		e.Enabled = false
	end
	set.strike.Parent = nil
	set.gA.Parent = nil
	set.gB.Parent = nil
	table.insert(attackPool, set)
end

-- The Emit counts of one effect at a quality level. Pure; at quality <= 1 the total never passes PHONE_HIT_CAP.
function BossFx.counts(kind: string, tier: number, lvl: number, titan: boolean?): { [string]: number }
	local ti = clamp(tier, 4, 6) - 3
	local f = CFG.HITX[lvl] or 1
	local raw = {}
	if kind == "windup" then
		raw = { charge = CFG.WINDUP.charge[ti], ground = CFG.WINDUP.ground[ti] }
	elseif kind == "impact" or kind == "lastHeart" then
		raw = { cubes = CFG.IMPACT.cubes[ti] + CFG.IMPACT.strike[ti], shock = CFG.IMPACT.shock[ti], dust = CFG.IMPACT.dust[ti], star = CFG.IMPACT.star[ti] }
		if kind == "lastHeart" then
			for k, v in pairs(raw) do
				raw[k] = ceil(v * 1.5)
			end
		end
	elseif kind == "enrage" then
		raw = { shock = CFG.ENRAGE.shock, cubes = CFG.ENRAGE.cubes }
	elseif kind == "defeat" then
		raw = { cubes = CFG.DEFEAT.cubes[ti], shock = CFG.DEFEAT.shock[ti], confetti = CFG.CONFETTI }
		if titan then
			raw = { cubes = TITAN.DEFEAT.cubes, shock = TITAN.DEFEAT.shock, confetti = CFG.CONFETTI }
		end
	end
	local out, total = {}, 0
	for k, v in pairs(raw) do
		local n = ceil(v * f)
		if lvl == 0 and k ~= "shock" and k ~= "star" then
			n = 0
		end
		out[k] = n
		total += n
	end
	local cap = if kind == "defeat" then CFG.CELEBRATION_CAP else CFG.PHONE_HIT_CAP
	if lvl <= 1 and total > cap then
		local s = cap / total
		total = 0
		for k, v in pairs(out) do
			out[k] = math.floor(v * s)
			total += out[k]
		end
	end
	out._total = total
	return out
end

local function emit(e: ParticleEmitter, n: number?)
	if n and n > 0 then
		e:Emit(n)
	end
end

local function strikePos(rec, info): Vector3
	local name = info and info.strike or "FistR"
	local part = rec.model:FindFirstChild(name, true)
	if part and part:IsA("BasePart") then
		return part.Position
	end
	return rec.pos + Vector3.new(0, rec.H * 0.5, 0)
end

local function feetPos(rec): Vector3
	return rec.pos + Vector3.new(0, 0.15, 0)
end

-- kind: windup | impact | lastHeart | enrage | defeat
local function playEffect(rec, kind: string, info)
	if rec.tier < CFG.ATTACK_MIN_TIER or level == 0 and kind == "windup" then
		return
	end
	local now = clock()
	local set = acquireAttack(now)
	if not set then
		return
	end
	rec.pos = rec.model:GetPivot().Position
	local H = rec.H
	local main, accent = fxColors(rec)
	local counts = BossFx.counts(kind, rec.tier, level, rec.titan)
	local ring = math.min(0.7 * H, rec.model:GetAttribute("RingRadius") or 99)
	set.strike.Size = Vector3.one * clamp(0.18 * H, 0.8, 2.4)
	set.strike.CFrame = CFrame.new(strikePos(rec, info))
	set.gA.Size = Vector3.new(1.2 * H, 0.2, 1.2 * H)
	set.gA.CFrame = CFrame.new(feetPos(rec))
	set.gB.Size = Vector3.new(0.3 * H, 0.2, 0.3 * H)
	set.gB.CFrame = CFrame.new(feetPos(rec))
	local shockSpeed = 1.6 * H
	set.shock.Speed = NumberRange.new(shockSpeed)
	set.shock.Lifetime = NumberRange.new(math.min(0.4, ring / shockSpeed))
	local cm = ColorSequence.new(main, accent)
	set.charge.Color, set.ground.Color, set.cubes.Color, set.shock.Color = cm, cm, cm, cm
	set.dust.Color = ColorSequence.new(Skin.need("Effects.dust"))
	set.star.Color = ColorSequence.new(Skin.Tokens.colors.flashYellow)
	set.confetti.Color = ColorSequence.new(main, Skin.Tokens.colors.white)
	local tex = texture()
	for _, e in ipairs({ set.charge, set.ground, set.cubes, set.shock, set.dust, set.confetti }) do
		e.Texture = tex
	end
	set.star.Texture = Skin.get("Effects.star") or ""
	set.star.Size = seq(kp(0, 0.1 * H + 1), kp(1, 0))
	local hasStar = (Skin.get("Effects.star") or "") ~= ""
	if kind == "enrage" then
		local e = Skin.need("Effects.enrage")
		local ec = ColorSequence.new(e.main, e.accent)
		set.cubes.Color, set.shock.Color = ec, ec
	end
	if kind == "windup" then
		emit(set.charge, counts.charge)
		emit(set.ground, counts.ground)
		set.busyUntil = now + 0.5
		if rec.tier >= 6 then
			rec.swellUntil = now + 0.15
		end
	else
		emit(set.cubes, counts.cubes)
		emit(set.shock, counts.shock)
		emit(set.dust, counts.dust)
		if hasStar then
			emit(set.star, counts.star)
		end
		if kind == "lastHeart" then
			set.shock2At = now + 0.15
			set.shock2N = counts.shock
			rec.flashUntil = now + 0.4
		elseif kind == "defeat" then
			emit(set.confetti, counts.confetti)
			set.busyUntil = now + 1.6
			if rec.titan then
				set.shock2At = now + 0.2
				set.shock2N = math.ceil(counts.shock * 0.6)
			end
		end
	end
	rec.lastKind = kind
	rec.lastCounts = counts
	BossFx.lastCounts = counts
end

local function enrage(rec)
	if rec.enraged then
		return
	end
	rec.enraged = true
	rec.set = rec.set -- recoloured on the next selection (applyColors sees a new key)
	playEffect(rec, "enrage")
end

local function defeat(rec)
	playEffect(rec, "defeat")
	if rec.set then
		rec.dying = clock()
		rec.dyingFrom = {}
		for i, c in ipairs(rec.set.cubes) do
			rec.dyingFrom[i] = c.Position
		end
	end
	rec.suppressUntil = clock() + 2
end

-- small shared emitters: footfall dust (spec section 2) and the tier 1-3 strike cubes (section 5) -----------------------
-- Particles that are not LockedToPart live in world space, so one emitter part is moved to each spot and Emit()s there;
-- the part is parented to FxClient only while its particles live (parkSmall), so nothing stays behind when idle.
-- Numbers: CFG.STEP_DUST / CFG.STRIKE_CUBES when Config.BossFx carries them (tech-lead, see decisions 2026-11-28), else these.
local STEP_DUST = CFG.STEP_DUST or { minTier = 4, range = 50, count = 2, life = 0.4, speed = 2, gravity = 10, size = 0.3 }
local STRIKE_CUBES = CFG.STRIKE_CUBES or { count = { [0] = 0, 3, 4, 4 }, life = 0.4, size = 0.35 }
local STRIKE_POOL = 4 -- strike emitters in turn (Color is per emitter and applies to its live particles too)
local dust -- { part, e, liveUntil }
local strikes = {} -- { part, e, liveUntil }
local puffs = {} -- M6-CR-S2: { part, e, liveUntil }, in turn (a signature's puff of cubes)
local headPuffs = {} -- M6-CR-S3: kind -> { list = { unit }, nxt } (the boar's snort, the gorilla's crest smoke and eruption)
local strikeNext = 1
BossFx.smallCounts = { dust = 0, strike = 0 } -- particles emitted (for the check)

local function smallUnit(name: string, o)
	local part = newPart(Vector3.one, false)
	part.Name = name
	return { part = part, e = emitter(part, o), liveUntil = 0 }
end

local function parkSmall(now: number)
	if dust and dust.part.Parent and now >= dust.liveUntil then
		dust.part.Parent = nil
	end
	for _, u in ipairs(strikes) do
		if u.part.Parent and now >= u.liveUntil then
			u.part.Parent = nil
		end
	end
	for _, u in ipairs(puffs) do
		if u.part.Parent and now >= u.liveUntil then
			u.part.Parent = nil
		end
	end
	for _, pool in pairs(headPuffs) do
		for _, u in ipairs(pool.list) do
			if u.part.Parent and now >= u.liveUntil then
				u.part.Parent = nil
			end
		end
	end
end

-- a foot contact of a walking boss (BossMoves onMove "walk", "step"): tier >= 4, within range of the camera, quality >= 1;
-- quality 1 (phone) every second contact
local function footDust(rec)
	if level == 0 or rec.tier < STEP_DUST.minTier then
		return
	end
	local cam = workspace.CurrentCamera
	local cf = camOverride or (cam and cam.CFrame) -- camera() is defined further down; same rule
	rec.pos = rec.model:GetPivot().Position
	if not cf or (rec.pos - cf.Position).Magnitude > STEP_DUST.range then
		return
	end
	rec.stepN = (rec.stepN or 0) + 1
	if level <= 1 and rec.stepN % 2 == 0 then
		return
	end
	if not dust then
		dust = smallUnit("FxDust", {
			life = NumberRange.new(STEP_DUST.life), speed = NumberRange.new(STEP_DUST.speed), accel = Vector3.new(0, -STEP_DUST.gravity, 0),
			shape = Enum.ParticleEmitterShape.Box, dir = Enum.NormalId.Top, size = seq(kp(0, STEP_DUST.size), kp(1, 0)),
		})
		dust.e.Color = ColorSequence.new(Skin.need("Effects.dust"))
	end
	local now = clock()
	dust.part.Size = Vector3.new(0.4 * rec.H, 0.2, 0.3 * rec.H)
	dust.part.CFrame = CFrame.new(feetPos(rec))
	dust.part.Parent = folder()
	dust.e.Texture = texture()
	dust.e:Emit(STEP_DUST.count)
	dust.liveUntil = now + STEP_DUST.life + 0.2
	BossFx.smallCounts.dust += STEP_DUST.count
end
BossFx.footDust = footDust

-- tier 1 to 3: the pack's 3 or 4 cubes at the striking part, in its colour, on the impact; nothing else
local function strikeCubes(rec, info)
	local n = STRIKE_CUBES.count[level] or 0
	if n <= 0 then
		return
	end
	local u = strikes[strikeNext]
	if not u then
		u = smallUnit("FxStrike", {
			life = NumberRange.new(STRIKE_CUBES.life * 0.8, STRIKE_CUBES.life), speed = NumberRange.new(6, 10), accel = Vector3.new(0, -30, 0),
			shape = Enum.ParticleEmitterShape.Sphere, inout = Enum.ParticleEmitterShapeInOut.Outward,
			size = seq(kp(0, STRIKE_CUBES.size), kp(1, 0)),
		})
		strikes[strikeNext] = u
	end
	strikeNext = strikeNext % STRIKE_POOL + 1
	local name = info and info.strike or "FistR"
	local part = rec.model:FindFirstChild(name, true)
	local color = if part and part:IsA("BasePart") then part.Color else Skin.need("Effects.tierFx." .. rec.tier).main
	u.e.Color = ColorSequence.new(color)
	u.e.Texture = texture()
	u.part.Size = Vector3.one * 0.6
	u.part.CFrame = CFrame.new(strikePos(rec, info))
	u.part.Parent = folder()
	u.e:Emit(n)
	u.liveUntil = clock() + STRIKE_CUBES.life + 0.2
	BossFx.smallCounts.strike += n
end

-- M6-CR-S2 creature glow and puffs (m6-creatures-b.md s4, s10; Config.BossFx AURORA_*, FUSE_BLINK, PUFF, GLOW_RANGE) ----------------------------------
-- glow: the model's Neon pieces this module drives: Aurora Owl's wing-tip bands `Wing<L|R>_Neon<n>` (colour stepped through Effects.creatureFx.<id>.aurora,
-- band n offset n steps; a hard step) and a blinking fuse (Config.BossFx.FUSE_BLINK.pieces[id]: Neon on `on` s every `every` s). Written only when the value
-- changes, only within GLOW_RANGE of the camera. puff: a signature's impact bursts the row's `puff` colours at the striking part (any tier).
local glowOnly = {} -- model -> rec: models that get only the glow (the review line's clones: BossFx.watchGlow)

-- M6-CR-S3 (Config.BossFx FUSE_RUN, LOOP_PUFF, ERUPT): batch C's creature effects read what BossMoves plays on the model (its base loop's name and phase, the overlay's
-- name), so a fight boss, a roamer, a placed boss and the review line's clones all get them. BossMoves and Shared/Moves are fetched lazily (no load-order tie).
local glowBM: any = nil
local function bmMod()
	if glowBM == nil then
		local m = script.Parent:FindFirstChild("BossMoves")
		local ok, r = pcall(function()
			return require(m :: any)
		end)
		glowBM = if ok and type(r) == "table" then r else false
	end
	return glowBM or nil
end
local glowMoves: any = nil
local function movesMod()
	if glowMoves == nil then
		local ok, r = pcall(function()
			return require(Shared:FindFirstChild("Moves") :: any)
		end)
		glowMoves = if ok and type(r) == "table" then r else false
	end
	return glowMoves or nil
end
-- a burst of `n` cubes in `cols` at `cf` (Front or Top of that frame), from a pool of two units per kind; phone (level 1): half
local function headBurst(kind: string, o, cf: CFrame, dir, cols, n: number)
	if level <= 0 or not cols or n <= 0 then
		return
	end
	local pool = headPuffs[kind]
	if not pool then
		pool = { list = {}, nxt = 1 }
		headPuffs[kind] = pool
	end
	local u = pool.list[pool.nxt]
	if not u then
		u = smallUnit("Fx" .. kind, {
			life = NumberRange.new(o.life * 0.7, o.life), speed = NumberRange.new(o.speed[1], o.speed[2]), accel = Vector3.new(0, o.accel or 0, 0),
			shape = Enum.ParticleEmitterShape.Box, dir = dir, size = seq(kp(0, o.size), kp(1, 0)),
		})
		u.e.SpreadAngle = Vector2.new(25, 25)
		pool.list[pool.nxt] = u
	end
	pool.nxt = pool.nxt % 2 + 1
	u.e.Color = ColorSequence.new(cols[1], cols[#cols])
	u.e.Texture = texture()
	u.part.Size = Vector3.one * 0.4
	u.part.CFrame = cf
	u.part.Parent = folder()
	if level <= 1 then
		n = math.ceil(n / 2)
	end
	u.e:Emit(n)
	u.liveUntil = clock() + o.life + 0.2
	BossFx.puffCount += n
end
-- the head's snout (its front face, a little low) or its top (the crater), facing the way the model faces
local function headPoint(model: Model, at: string): CFrame?
	local h = model:FindFirstChild("Head")
	if not (h and h:IsA("BasePart")) then
		return nil
	end
	local cf, s = h.CFrame, h.Size
	if at == "top" then
		return cf * CFrame.new(0, s.Y / 2, 0)
	end
	return cf * CFrame.new(0, -0.15 * s.Y, -s.Z / 2)
end
local function eruptNow(rec)
	local row = Skin.get("Effects.creatureFx." .. rec.id)
	local E = CFG.ERUPT
	local cf = headPoint(rec.model, "top")
	if row and row.erupt and E and cf then
		headBurst("Erupt", { life = E.life, speed = E.speed, accel = -E.gravity, size = E.size }, cf, Enum.NormalId.Top, row.erupt, row.eruptN or 4)
		BossFx.eruptCount = (BossFx.eruptCount or 0) + 1
	end
end
BossFx.eruptCount = 0
BossFx.snortCount = 0
local function loopPuff(rec, lp)
	local row = Skin.get("Effects.creatureFx." .. rec.id)
	local cf = headPoint(rec.model, lp.at)
	if row and row[lp.key] and cf then
		headBurst("Head" .. lp.key, { life = lp.life, speed = lp.speed, accel = lp.rise, size = lp.size }, cf, if lp.at == "top" then Enum.NormalId.Top else Enum.NormalId.Front,
			row[lp.key], row[lp.key .. "N"] or 2)
		BossFx.snortCount += 1
	end
end
local ATTACKISH = { attack = true, lastHeart = true, windup = true }

local function scanGlow(model: Model, id: string)
	local g = { bands = {}, fuse = nil, idx = {}, fuseOn = nil }
	local aurora = Skin.get("Effects.creatureFx." .. id .. ".aurora")
	local fuseName = CFG.FUSE_BLINK and CFG.FUSE_BLINK.pieces and CFG.FUSE_BLINK.pieces[id]
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local n = aurora and tonumber(string.match(d.Name, "^Wing[LR]_Neon(%d)$"))
			if n then
				table.insert(g.bands, { part = d, n = n })
			elseif fuseName and d.Name == fuseName then
				g.fuse = d
			end
		end
	end
	-- M6-CR-S3: the fuse run (its pieces in order, all present), the loop puff, the eruption
	local fr = CFG.FUSE_RUN and CFG.FUSE_RUN.pieces and CFG.FUSE_RUN.pieces[id]
	local fcols = Skin.get("Effects.creatureFx." .. id .. ".fuse")
	if fr and fcols then
		local parts = {}
		for _, name in ipairs(fr) do
			local p = model:FindFirstChild(name, true)
			if p and p:IsA("BasePart") then
				table.insert(parts, p)
			end
		end
		if #parts == #fr then
			g.run = { parts = parts, lit = fcols[1], dim = fcols[#fcols], state = {}, runT0 = nil, runStep = CFG.FUSE_RUN.step, nextRun = 0, flashT0 = nil }
		end
	end
	g.loopPuff = CFG.LOOP_PUFF and CFG.LOOP_PUFF[id] or nil
	g.erupt = CFG.ERUPT and CFG.ERUPT.ids and CFG.ERUPT.ids[id] or nil
	if #g.bands == 0 and not g.fuse and not g.run and not g.loopPuff and not g.erupt then
		return nil
	end
	g.aurora = aurora
	return g
end
-- M6-CR-S3: the move-driven part of the glow: overlay starts (a fast fuse run, a snort, an eruption at the impact, a flash or eruption on a gloat), the base loop's
-- puffs, and the fuse run's colours
local function stepMoveFx(rec, g, now: number)
	local BM = bmMod()
	local model = rec.model
	local base, ov
	if BM and BM.current then
		base, ov = BM.current(model)
	end
	if ov ~= g.lastOv then
		g.lastOv = ov
		if ov then
			if ATTACKISH[ov] then
				if g.run then
					g.run.runT0, g.run.runStep, g.run.nextRun = now, CFG.FUSE_RUN.fast, now + CFG.FUSE_RUN.every
				end
				if g.loopPuff and g.loopPuff.onAttack then
					loopPuff(rec, g.loopPuff)
				end
			end
			if (ov == "gloat" or ov == "cheer") then
				if g.run then
					g.run.flashT0 = now
				end
				if g.erupt then
					eruptNow(rec)
				end
			end
			if g.erupt and (ov == "attack" or ov == "lastHeart" or ov == "strike" or ov == "strikeLast") then
				local M = movesMod()
				local mv = M and M.resolve(model:GetAttribute("BodyType") or 1, rec.id, ov)
				g.eruptAt = now + ((mv and mv.impactAt) or 0.21)
			end
		end
	end
	if g.eruptAt and now >= g.eruptAt then
		g.eruptAt = nil
		eruptNow(rec)
	end
	-- the base loop's puffs: at loop times (crossed since the last step) or every N seconds while any base loop plays
	local lp = g.loopPuff
	if lp and BM and BM.baseInfo then
		local name, _, cull, _, phase = BM.baseInfo(model)
		if name and not cull then
			if lp.every then
				-- the first puff a random part of the period in (a row of gorillas does not smoke in step), then one every `every` s
				if not g.lpNext then
					g.lpNext = now + lp.every * (0.3 + 0.7 * math.random())
				elseif now >= g.lpNext then
					g.lpNext = now + lp.every
					loopPuff(rec, lp)
				end
			elseif lp.loops and lp.loops[name] and phase then
				if g.lpName == name and g.lpPhase then
					local a, b = g.lpPhase, phase
					for _, T in ipairs(lp.loops[name]) do
						if (b >= a and T > a and T <= b) or (b < a and (T > a or T <= b)) then
							loopPuff(rec, lp)
						end
					end
				end
				g.lpName, g.lpPhase = name, phase
			else
				g.lpName, g.lpPhase = name, nil
			end
		end
	end
	-- the fuse run
	local r = g.run
	if r then
		local F = CFG.FUSE_RUN
		if now >= r.nextRun then
			r.runT0, r.runStep, r.nextRun = now, F.step, now + F.every
		end
		local flashOn = nil
		if r.flashT0 then
			local per = F.flash.on + F.flash.off
			local e = now - r.flashT0
			if e < per * F.flash.n then
				flashOn = (e % per) < F.flash.on
			else
				r.flashT0 = nil
			end
		end
		for i, part in ipairs(r.parts) do
			local on
			if flashOn ~= nil then
				on = flashOn
			else
				local e = r.runT0 and (now - r.runT0 - (i - 1) * r.runStep) or -1
				on = e >= 0 and e < F.hold
			end
			if r.state[i] ~= on then
				r.state[i] = on
				part.Color = if on then r.lit else r.dim
			end
		end
	end
end

local function stepGlow(rec, now: number, camPos: Vector3?)
	local g = rec.glow
	if not g or not rec.model.Parent then
		return
	end
	if camPos and (rec.model:GetPivot().Position - camPos).Magnitude > (CFG.GLOW_RANGE or 150) then
		return
	end
	if g.run or g.loopPuff or g.erupt then
		stepMoveFx(rec, g, now)
	end
	if #g.bands > 0 and g.aurora then
		local step = math.floor(now / (CFG.AURORA_STEP_S or 0.667))
		local sync = rec.glowSyncUntil and now < rec.glowSyncUntil
		local nc = #g.aurora
		for _, b in ipairs(g.bands) do
			local i = (if sync then step else step + b.n - 1) % nc + 1
			if g.idx[b.part] ~= i then
				g.idx[b.part] = i
				b.part.Color = g.aurora[i]
			end
		end
	end
	if g.fuse then
		local fb = CFG.FUSE_BLINK
		local on = (now % fb.every) < fb.on
		if g.fuseOn ~= on then
			g.fuseOn = on
			g.fuse.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end
-- the review line (studio/review/Driver.lua): its clones carry no tags, so BossFx never tracks them; this gives them the glow only (no aura, no effects)
function BossFx.watchGlow(model: Model)
	local id = model:GetAttribute("CreatureId")
	if type(id) ~= "string" or glowOnly[model] then
		return glowOnly[model] ~= nil
	end
	local g = scanGlow(model, id)
	if g then
		glowOnly[model] = { model = model, id = id, glow = g }
	end
	return g ~= nil
end
BossFx._stepGlow = stepGlow
BossFx._glowRec = function(model: Model) -- for checks: the glow record watchGlow made for a model (nil if none)
	return glowOnly[model]
end

local puffNext = 1 -- (the pool `puffs` is declared with the strike pool, parkSmall reads it)
BossFx.puffCount = 0
local function puff(rec, info)
	local row = Skin.get("Effects.creatureFx." .. rec.id)
	if not (row and row.puff and level > 0) then
		return
	end
	local P = CFG.PUFF
	local u = puffs[puffNext]
	if not u then
		u = smallUnit("FxPuff", {
			life = NumberRange.new(P.life * 0.7, P.life), speed = NumberRange.new(P.speed[1], P.speed[2]), accel = Vector3.new(0, -P.gravity, 0),
			shape = Enum.ParticleEmitterShape.Sphere, inout = Enum.ParticleEmitterShapeInOut.Outward, size = seq(kp(0, P.size), kp(1, 0)),
		})
		puffs[puffNext] = u
	end
	puffNext = puffNext % 3 + 1
	local cols = row.puff
	u.e.Color = ColorSequence.new(cols[1], cols[#cols])
	u.e.Texture = texture()
	u.part.Size = Vector3.one * clamp(0.12 * rec.H, 0.6, 2)
	u.part.CFrame = CFrame.new(strikePos(rec, info))
	u.part.Parent = folder()
	local n = row.puffN or 6
	if level <= 1 then
		n = math.ceil(n / 2)
	end
	u.e:Emit(n)
	u.liveUntil = clock() + P.life + 0.2
	BossFx.puffCount += n
end

-- tracking -----------------------------------------------------------------------------------------------------
-- the Titan variant ------------------------------------------------------------------------------------------------
-- Tint: the model's own parts move toward Effects.titan.tint by CFG.TITAN.TINT; the originals are kept and put back on
-- remove (BossVisuals pools its models, so a pooled boss must not keep the Titan colour). Parts of this module's own effects
-- live in FxClient, never under the model.
function BossFx.applyTint(rec, on: boolean)
	if on then
		local t = Skin.get("Effects.titan")
		local k = TITAN.TINT
		if not t or k <= 0 then
			return
		end
		rec.tintOrig = rec.tintOrig or {}
		for _, d in ipairs(rec.model:GetDescendants()) do
			if d:IsA("BasePart") then
				local orig = rec.tintOrig[d]
				if not orig then
					orig = d.Color
					rec.tintOrig[d] = orig
				end
				d.Color = orig:Lerp(t.tint, k)
			end
		end
	elseif rec.tintOrig then
		for part, orig in pairs(rec.tintOrig) do
			if part.Parent then
				part.Color = orig
			end
		end
		rec.tintOrig = nil
	end
end

function BossFx.applyVariant(rec, on: boolean)
	local roam = rec.model:GetAttribute("RoamerId") ~= nil
	if on == (rec.titan == true) and (not on or roam == rec.roam) then
		return
	end
	if rec.set then
		setMode(rec, nil, 1) -- rebuilt on the next selection with the Titan's cube count
	end
	rec.titan = if on then true else nil
	rec.roam = roam
	rec.tier = if on then math.max(rec.baseTier, 6) else rec.baseTier
	rec.arrived = if on then rec.arrived else nil
	BossFx.applyTint(rec, on)
end

function BossFx.setVariant(model: Model, variant: string?)
	if variant ~= nil then
		model:SetAttribute("Variant", variant)
	end
	local rec = tracked[model]
	if rec then
		BossFx.applyVariant(rec, model:GetAttribute("Variant") == "titan")
	end
end

-- the sky beam: stacked Neon blocks (one set, pooled; one Titan arrives at a time)
local function beamPark()
	if arrival then
		arrival.active = false
		for _, b in ipairs(arrival.parts) do
			b.Parent = nil
		end
	end
end

local function beamStart(pos: Vector3, main: Color3, accent: Color3)
	local A = TITAN.ARRIVE
	local n = A.beamBlocks[level] or A.beamBlocks[3]
	if not arrival then
		arrival = { parts = {}, n = 0, active = false }
	end
	for i = #arrival.parts + 1, math.max(n, A.beamBlocks[3]) do
		local b = newPart(Vector3.one, true)
		b.Name = "TitanBeam"
		arrival.parts[i] = b
	end
	for _, b in ipairs(arrival.parts) do
		b.Parent = nil
	end
	arrival.n, arrival.t0, arrival.pos, arrival.active = n, clock(), pos, true
	for i = 1, n do
		arrival.parts[i].Color = if i % 2 == 1 then main else accent
	end
end

local function beamStep(now: number)
	local a = arrival
	if not a or not a.active then
		return
	end
	local A = TITAN.ARRIVE
	local t = now - a.t0
	local n = a.n
	local h = A.beamHeight / n
	local lastAt = (n - 1) * A.stepS
	if t > lastAt + A.holdS + A.fadeS then
		beamPark()
		return
	end
	for i = 1, n do
		local b = a.parts[i]
		local appear = (i - 1) * A.stepS
		if t < appear then
			b.Parent = nil
		else
			local fade = clamp((t - (lastAt + A.holdS)) / A.fadeS, 0, 1)
			local pop = 1 + 0.5 * clamp(1 - (t - appear) / 0.12, 0, 1) -- a block pops wider as it lands
			local w = A.beamWidth * (1 - 0.4 * (i - 1) / math.max(n - 1, 1)) * pop * (1 - 0.5 * fade)
			b.Size = Vector3.new(w, h, w)
			b.CFrame = CFrame.new(a.pos.X, a.pos.Y + (i - 0.5) * h, a.pos.Z)
			b.Transparency = math.max(0.1, fade)
			b.Parent = folder()
		end
	end
end

-- Feel's big shake, when the player is near enough and Config.Feel has the row (never edits Feel; a missing row is skipped)
local function feelArrive(pos: Vector3)
	local A = TITAN.ARRIVE
	local F = (ConfigAll :: any).Feel
	if not (F and F.EVENTS and F.EVENTS[A.feelEvent]) then
		return false
	end
	local cam = workspace.CurrentCamera
	local cf = camOverride or (cam and cam.CFrame) -- camera() is defined further down; same rule as footDust
	if not cf or (cf.Position - pos).Magnitude > A.shakeRange then
		return false
	end
	local mod = script.Parent:FindFirstChild("Feel")
	local ok, Feel = pcall(require, mod)
	if not ok or type(Feel) ~= "table" or type(Feel.play) ~= "function" then
		return false
	end
	local ok2 = pcall(Feel.play, A.feelEvent, { at = pos })
	return ok2
end

-- ground slam ring (two waves), rising cubes, the sky beam; <= busyS; phone halves the particles, level 0 keeps ring + beam
function BossFx.arrive(model: Model)
	local rec = tracked[model]
	if not rec or not rec.titan then
		return false
	end
	rec.arrived = true
	local now = clock()
	local A = TITAN.ARRIVE
	local main, accent = fxColors(rec)
	rec.pos = model:GetPivot().Position
	local ground = feetPos(rec)
	beamStart(ground, main, accent)
	local set = acquireAttack(now)
	local counts = { shock = 0, shock2 = 0, rise = 0 }
	if set then
		local f = CFG.HITX[level] or 1
		counts.shock = math.ceil(A.shock * f)
		counts.shock2 = math.ceil(A.shock2 * f)
		counts.rise = if level == 0 then 0 else math.ceil(A.rise * f)
		local H = rec.H
		local cm = ColorSequence.new(main, accent)
		local tex = texture()
		set.strike.Size = Vector3.one * clamp(0.45 * H, 2, 8)
		set.strike.CFrame = CFrame.new(ground + Vector3.new(0, 0.4 * H, 0))
		set.gB.Size = Vector3.new(2, 0.2, 2)
		set.gB.CFrame = CFrame.new(ground)
		set.shock.Color, set.cubes.Color = cm, cm
		set.shock.Texture, set.cubes.Texture = tex, tex
		set.shock.Speed = NumberRange.new(A.ring / A.ringLife)
		set.shock.Lifetime = NumberRange.new(A.ringLife)
		set.shock.Size = seq(kp(0, 1.1), kp(1, 0.4))
		set.restoreShock = true
		local e = set.cubes
		e.Speed = NumberRange.new(2, 6)
		e.Acceleration = Vector3.new(0, 28, 0)
		e.Lifetime = NumberRange.new(A.riseLife * 0.7, A.riseLife)
		e.Size = seq(kp(0, 0.9), kp(1, 0))
		set.restoreCubes = true
		emit(set.shock, counts.shock)
		emit(e, counts.rise)
		set.shock2At = now + A.shock2At
		set.shock2N = counts.shock2
		set.busyUntil = now + A.busyS
	end
	rec.lastKind = "arrive"
	rec.lastCounts = counts
	BossFx.lastCounts = counts
	BossFx.arrivals = (BossFx.arrivals or 0) + 1
	feelArrive(ground)
	return true
end

local function remove(model)
	local rec = tracked[model]
	if not rec then
		return
	end
	setMode(rec, nil, 1)
	if rec.tintOrig then
		BossFx.applyTint(rec, false)
	end
	for _, c in ipairs(rec.conns) do
		c:Disconnect()
	end
	tracked[model] = nil
	nTracked -= 1
end
BossFx.remove = remove

-- P6 (the manager's playtest 2026-11-28, "auras don't follow the bosses"; verification/m5-playtest-bugs.md). Measured: every aura
-- seen in zone 6 sat on the invisible Boss_* TEMPLATE on its retired Fixed pad (HFB_Boss tag, hidden by BossVisuals.hidePads), not
-- on a roamer, so it never moved while the drawn roamers walked away from it. A model inside an HFB_BossPad is never drawn and
-- gets no aura; a hidden model (the carry's hop, a pad template) shows none while hidden; and a moving boss's aura is placed on
-- every frame it moves (it was 10 to 30 Hz, which trails a walking boss), turning with the boss's heading.
local function onPad(model: Instance): boolean
	local a = model.Parent
	while a and a ~= workspace do
		if CollectionService:HasTag(a, "HFB_BossPad") then
			return true
		end
		a = a.Parent
	end
	return false
end
BossFx._onPad = onPad
local function isHidden(model: Model): boolean
	if model:GetAttribute("CarryHidden") == true then
		return true
	end
	local b = model.PrimaryPart
	return b ~= nil and b.LocalTransparencyModifier >= 0.99
end

function BossFx.add(model: Model)
	if tracked[model] then
		return tracked[model]
	end
	if onPad(model) then
		return nil -- a template on a retired pad: never drawn (BossVisuals.hidePads), so never an aura
	end
	local id = model:GetAttribute("CreatureId")
	local zone, tier = Ids.parseCreature(id)
	if not zone then
		return nil
	end
	local rec = {
		model = model, id = id, tier = tier, baseTier = tier, special = Ids.isSpecial(id) == true, H = heightOf(model, id), pos = model:GetPivot().Position, conns = {},
		phase = math.random() * math.pi * 2, acc = 0, lastOk = 0, dist = 1e9,
	}
	table.insert(rec.conns, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			remove(model)
		end
	end))
	rec.glow = scanGlow(model, id) -- M6-CR-S2: the owl's aurora bands, the turtle's fuse
	tracked[model] = rec
	nTracked += 1
	if model:GetAttribute("Variant") == "titan" then
		BossFx.applyVariant(rec, true)
	end
	return rec
end

local function discover()
	for _, m in ipairs(CollectionService:GetTagged("HFB_Boss")) do
		if m:IsA("Model") and m:IsDescendantOf(workspace) then
			BossFx.add(m)
		end
	end
	local fx = workspace:FindFirstChild("HFB_ClientFx") -- stream-ok: polled every second until it exists
	if fx then
		for _, m in ipairs(fx:GetChildren()) do
			-- placed bosses only: carried clones hang under an anchor part, not directly here
			if m:IsA("Model") and m:GetAttribute("PadBoss") == true then
				BossFx.add(m)
			end
		end
	end
end

-- selection (4 Hz): which aura bosses are full, lite or off ----------------------------------------------------
local function camera()
	if camOverride then
		return camOverride, fovOverride or 70
	end
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame, cam and cam.FieldOfView or 70
end

function BossFx.update()
	local now = clock()
	local q = level
	local cf, fov = camera()
	local list = {}
	if cf and q > 0 then
		local cosHalf = math.cos(rad(0.6 * fov))
		for model, rec in pairs(tracked) do
			local isT = model:GetAttribute("Variant") == "titan"
			if isT ~= (rec.titan == true) or (isT and (model:GetAttribute("RoamerId") ~= nil) ~= rec.roam) then
				BossFx.applyVariant(rec, isT)
			end
			local range = rangeOf(rec, q)
			rec.pos = model:GetPivot().Position
			local h = heightOf(model, rec.id)
			if math.abs(h - rec.H) > 0.01 * rec.H then
				rec.H = h -- scaled since add (a Titan, a carried clone): cubes, orbit and ring follow (animate reads rec.H)
			end
			local d = rec.pos - cf.Position
			rec.dist = d.Magnitude
			if (rec.tier >= CFG.AURA_MIN_TIER or rec.special) and now >= (rec.suppressUntil or 0) and not isHidden(model) then
				local forced = rec.forceUntil and now < rec.forceUntil
				local seen = rec.dist < 15 or d.Unit:Dot(cf.LookVector) > cosHalf
				if seen then
					rec.lastOk = now
				end
				if (forced or (rec.dist <= range and now - rec.lastOk < 0.75)) then
					table.insert(list, rec)
				end
			end
		end
	end
	-- priority: the boss being fought, then a roaming Titan (a full-aura boss before everything else), then the nearest
	local function rank(r): number
		return if r.fight then 0 elseif r.titan and r.roam then 1 else 2
	end
	table.sort(list, function(a, b)
		local ra, rb = rank(a), rank(b)
		if ra ~= rb then
			return ra < rb
		end
		return a.dist < b.dist
	end)
	local fullMax, liteMax = CFG.FULL[q], CFG.LITE[q]
	local want = {}
	local fullList, total = {}, 0
	for i, rec in ipairs(list) do
		if #fullList < fullMax then
			table.insert(fullList, rec)
			total += auraEst(rec)
			want[rec] = "full"
		elseif i - #fullList <= liteMax then
			want[rec] = "lite"
		end
	end
	local scale = if total > CFG.PARTICLES[q] and total > 0 then CFG.PARTICLES[q] / total else 1
	for model, rec in pairs(tracked) do
		local mode = want[rec]
		if mode ~= rec.mode or (mode == "full" and rec.scale ~= scale) or (mode and rec.enrFlag ~= rec.enraged) or (rec.set and rec.set.key == "") then
			if not rec.dying then
				setMode(rec, mode, scale)
			end
		end
		rec.scale, rec.enrFlag = scale, rec.enraged
	end
end

local function phaseOf(i, n)
	return (i - 1) / n * math.pi * 2
end

-- animation (every Heartbeat; per boss at its own rate) -------------------------------------------------------
local function animate(rec, dt: number, now: number, camPos: Vector3)
	local set = rec.set
	local H = rec.H
	local pivot = rec.model:GetPivot()
	rec.pos = pivot.Position
	rec.animPos = rec.pos
	local pos = rec.pos
	local look = pivot.LookVector
	local yaw = math.atan2(-look.X, -look.Z) -- the boss's heading: the orbit turns with it
	set.pad.CFrame = CFrame.new(pos.X, pos.Y + 0.1, pos.Z) * CFrame.Angles(0, yaw, 0)
	if set.padH ~= H then
		set.padH = H
		set.pad.Size = Vector3.new(1.1 * H, 0.2, 1.1 * H)
		set.sparks.Speed = NumberRange.new(0.2 * H)
		set.pulse.Speed = NumberRange.new(1.2 * H)
	end
	local tier = rec.tier
	local n = set.n
	local titan = rec.titan == true
	local strong = titan and rec.roam == true
	local period = if strong then TITAN.PERIOD else (CFG.ORBIT_PERIOD[tier] or 6)
	local swell = if rec.swellUntil and now < rec.swellUntil then 1.5 else 1
	local base = clamp(0.05 * H, 0.35, 0.8) * (if titan then TITAN.CUBE_SCALE else 1)
	local range = rangeOf(rec, level)
	local dist = (pos - camPos).Magnitude
	rec.dist = dist
	local fade = clamp((dist - (range - 10)) / 10, 0, 1)
	local pulseS = 0
	if pulsesOf(rec) then
		pulseS = 0.5 + 0.5 * math.sin(now * math.pi * 2 / 2.4)
	end
	local dyingT = rec.dying and (now - rec.dying) or nil
	if dyingT and dyingT > 0.4 then
		setMode(rec, nil, 1)
		rec.dying = nil
		return
	end
	local flashing = rec.flashUntil and now < rec.flashUntil
	if (flashing and true or false) ~= (set.flash or false) then
		set.flash = flashing and true or false
		set.key = ""
		applyColors(rec, set)
	end
	local shown = if rec.mode == "lite" then ceil(n / 2) else n
	for i = 1, shown do
		local c = set.cubes[i]
		if dyingT then
			local from = rec.dyingFrom[i]
			local out = (from - pos)
			out = if out.Magnitude > 0.01 then out.Unit else Vector3.yAxis
			c.Position = from + out * (12 * dyingT) + Vector3.new(0, -0.5 * 30 * dyingT * dyingT, 0)
			c.Size = Vector3.one * (base * math.max(0, 1 - dyingT / 0.4))
		else
			local a = now * math.pi * 2 / period + phaseOf(i, n) + rec.phase - yaw
			if rec.special then
				-- M6-CR-S1 (m6-design s1: 45 degree steps every 0.25 s, the stepped-motion rule): the ring of cubes jumps, never glides
				local d = (ConfigAll :: any).Rewards.DAY7
				a = rad(d.AURA_STEP_DEG) * math.floor(now / d.AURA_STEP_S) + phaseOf(i, n) - yaw
			end
			local r = (if strong then 0.62 else 0.5) * H * swell
			local h = 0.55 * H + 0.12 * H * math.sin(now * 1.3 + i * 2.1)
			c.CFrame = CFrame.new(pos.X + math.cos(a) * r, pos.Y + h, pos.Z + math.sin(a) * r) * CFrame.Angles(now * rad(90), now * rad(63), 0)
			local s = base * swell * (1 + 0.2 * pulseS)
			c.Size = Vector3.one * s
			c.Transparency = math.max(fade, 0.15 * (1 - pulseS) * (if pulsesOf(rec) then 1 else 0))
		end
	end
	if rec.mode == "full" and pulsesOf(rec) and now >= set.nextPulse then
		set.nextPulse = now + (if titan then TITAN.PULSE_EVERY else CFG.PULSE_EVERY)
		emit(set.pulse, (if titan then TITAN.PULSE else CFG.PULSE)[level])
	end
	if rec.mode == "full" then
		local on = fade < 1
		if set.ring.Enabled ~= on then
			set.ring.Enabled = on
			set.sparks.Enabled = on and set.hasSparks
		end
	end
end

-- governor -----------------------------------------------------------------------------------------------------
function BossFx.setLevel(n: number, pin: boolean?)
	level = clamp(math.floor(n), 0, 3)
	pinned = pin == true
	if pinned then
		slowT, fastT = 0, 0
	end
end
function BossFx.level(): number
	return level
end
function BossFx.setStartLevel(n: number)
	startLevel = clamp(math.floor(n), 1, 3)
	level = startLevel
	pinned = false
	slowT, fastT = 0, 0
end

-- Average frame time above 1/40 s for 2 s steps down one level; below 1/55 s for 10 s steps up (never above the start level).
function BossFx.govern(dt: number)
	dt = clamp(dt, 0, 0.25)
	frameEma += (dt - frameEma) * 0.1
	if pinned then
		return
	end
	if frameEma > CFG.SLOW_FRAME then
		slowT += dt
		fastT = 0
		if slowT >= CFG.SLOW_FOR and level > 0 then
			level -= 1
			slowT = 0
		end
	elseif frameEma < CFG.FAST_FRAME then
		fastT += dt
		slowT = 0
		if fastT >= CFG.FAST_FOR and level < startLevel then
			level += 1
			fastT = 0
		end
	else
		slowT, fastT = 0, 0
	end
end

function BossFx.setCameraOverride(cf: CFrame?, fov: number?)
	camOverride, fovOverride = cf, fov
end

-- effects from moves -----------------------------------------------------------------------------------------
function BossFx.notify(model: Model, name: string, phase: string, info)
	local rec = tracked[model]
	if not rec then
		return
	end
	if name == "cheer" then
		if phase == "start" then
			BossFx.cashCheer(rec)
		end
		return
	end
	if name == "walk" then
		if phase == "step" then
			footDust(rec)
		end
		return
	end
	-- M6-CR-S2: a signature's impact bursts the creature's own puff (any tier); its wind-up syncs the aurora bands to one colour
	if (name == "attack" or name == "lastHeart" or name == "strike" or name == "strikeLast") and phase == "impact" then
		puff(rec, info)
	end
	if ((name == "attack" or name == "lastHeart") and phase == "windup") or (name == "windup" and phase == "start") then
		rec.glowSyncUntil = clock() + (CFG.AURORA_SYNC_S or 0.35)
	end
	if rec.tier < CFG.ATTACK_MIN_TIER then
		if (name == "attack" or name == "lastHeart") and phase == "impact" and rec.tier >= 1 then
			strikeCubes(rec, info)
		end
		return
	end
	if name == "attack" then
		-- BossMoves fires "start" and then "windup" at the same instant: only "windup" draws the charge
		if phase == "windup" then
			playEffect(rec, "windup", info)
		elseif phase == "impact" then
			playEffect(rec, "impact", info)
		end
	elseif name == "lastHeart" then
		if phase == "windup" then
			playEffect(rec, "windup", info)
		elseif phase == "impact" then
			playEffect(rec, "lastHeart", info)
		end
	elseif name == "enrageRoar" and phase == "start" then
		enrage(rec)
	elseif name == "defeat" and phase == "start" then
		rec.defeatAt = clock() + CFG.DEFEAT_AT
	end
end

-- The income collect: a few cash-green cubes rise from a placed boss's head (any tier). Rate-limited, phone 3.
function BossFx.cashCheer(rec)
	local now = clock()
	if level == 0 or now - (rec.cashAt or 0) < 1 then
		return
	end
	local set = acquireAttack(now)
	if not set then
		return
	end
	rec.cashAt = now
	rec.pos = rec.model:GetPivot().Position
	local head = rec.model:FindFirstChild("Head", true)
	local at = if head and head:IsA("BasePart") then head.Position else rec.pos + Vector3.new(0, rec.H, 0)
	set.strike.Size = Vector3.one * 0.6
	set.strike.CFrame = CFrame.new(at)
	local e = set.cubes
	e.Color = ColorSequence.new(Skin.need("Effects.cash"))
	e.Texture = texture()
	e.Speed = NumberRange.new(3)
	e.Acceleration = Vector3.new(0, 4, 0)
	e.Lifetime = NumberRange.new(0.5)
	e.Size = seq(kp(0, 0.3), kp(1, 0))
	emit(e, if level <= 1 then 3 else 4)
	set.restoreCubes = true
	set.busyUntil = now + 0.7
end

function BossFx.setFighting(model: Model, on: boolean)
	local rec = tracked[model]
	if rec then
		rec.fight = on or nil
		if not on then
			rec.enraged = false
		end
	end
end

function BossFx.setHealth(model: Model, health: number, maxHealth: number)
	local rec = tracked[model]
	if rec and rec.tier >= CFG.ATTACK_MIN_TIER and maxHealth > 0 and health / maxHealth <= CFG.ENRAGE_AT and health > 0 then
		enrage(rec)
	end
end

-- Test hook: HFB_FxShow = "<creatureId>:<what>"
-- fight-back dressing (M5-F-4, P3) ---------------------------------------------------------------------------
-- The boss being fought winds up, is countered, or strikes: Controllers/FightEvents says so and hookFight() (below, started with this
-- module) answers on the boss (BossMoves windup / staggered / strike) and with the effects here, for ANY tier (the bag boss too).
-- One telegraph at a time, pooled: a red ground ring that pulses faster and stronger toward the strike, a voxel "!" (a bar and a dot,
-- 2.5 studs: real parts, so it shrinks with distance), and the body tint (BossMoves.setTint). Held to the strike and cleared by
-- the next event (countered, hit, moved, ended) or by HOLD_MAX_S after the strike time. The blow adds a red ring on the avatar's
-- feet and a cube burst; the counter a yellow ring at the boss's feet and a burst. No Highlight, light, beam or soft sprite.
local FIGHT = CFG.FIGHT
local tg: any = nil -- the live telegraph: { model, t0, W, H, diam, ph, stopAt, nextTint }
local tgParts: any = nil -- { ring, bar, dot, rings = { { part, live? } } }
local BMmod: any = nil

local function getBM()
	if BMmod == nil then
		local m = script.Parent:FindFirstChild("BossMoves")
		local ok, r = pcall(require, m)
		BMmod = if ok and type(r) == "table" then r else false
	end
	return BMmod or nil
end

local function skinColor(key: string, fallback: Color3): Color3
	local c = Skin.get("Effects.feel." .. key)
	return if typeof(c) == "Color3" then c else fallback
end

local function disc(name: string): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = Vector3.new(FIGHT.RING.THICK, 4, 4)
	return p
end

local function buildTg()
	if tgParts then
		return tgParts
	end
	local bar = newPart(FIGHT.BANG.BAR, true)
	bar.Name = "FightBang"
	local dot = newPart(FIGHT.BANG.DOT, true)
	dot.Name = "FightBangDot"
	tgParts = { ring = disc("FightRing"), bar = bar, dot = dot, rings = {} }
	for i = 1, FIGHT.RINGS do
		table.insert(tgParts.rings, { part = disc("FightPulse" .. i), live = nil })
	end
	return tgParts
end

local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- a Cylinder's axis is X: turned up it is a flat disc

local function localRoot(): (BasePart?, number)
	local lp = Players.LocalPlayer
	local ch = lp and lp.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local hum = ch:FindFirstChildOfClass("Humanoid")
		return root, (if hum then hum.HipHeight else 2) + root.Size.Y / 2
	end
	return nil, 3
end

local function boxHeight(model: Model): number
	local h = model:GetAttribute("H")
	if type(h) == "number" and h > 0 then
		return h
	end
	local rec = tracked[model]
	return if rec then rec.H else 6
end

-- one cube + shock burst at `pos` (an attack set, the same pool as the impact effects; dropped when all are busy)
local function burstAt(pos: Vector3, feet: Vector3, c1: Color3, c2: Color3, cubes: number, shock: number, star: number, radius: number)
	if cubes + shock + star <= 0 then
		return
	end
	local now = clock()
	local set = acquireAttack(now)
	if not set then
		return
	end
	set.strike.Size = Vector3.one
	set.strike.CFrame = CFrame.new(pos)
	set.gB.Size = Vector3.new(0.4 * radius, 0.2, 0.4 * radius)
	set.gB.CFrame = CFrame.new(feet)
	local cm = ColorSequence.new(c1, c2)
	set.cubes.Color, set.shock.Color = cm, cm
	local tex = texture()
	set.cubes.Texture, set.shock.Texture = tex, tex
	local speed = radius / 0.3
	set.shock.Speed = NumberRange.new(speed)
	set.shock.Lifetime = NumberRange.new(0.3)
	set.star.Color = ColorSequence.new(Skin.Tokens.colors.flashYellow)
	set.star.Texture = Skin.get("Effects.star") or ""
	set.star.Size = seq(kp(0, 2.5), kp(1, 0))
	emit(set.cubes, cubes)
	emit(set.shock, shock)
	if star > 0 and (Skin.get("Effects.star") or "") ~= "" then
		emit(set.star, star)
	end
	set.busyUntil = now + 0.8
	BossFx.lastFightBurst = { cubes = cubes, shock = shock, star = star }
end

local function parkRings()
	if tgParts then
		for _, r in ipairs(tgParts.rings) do
			r.live = nil
			r.part.Parent = nil
		end
	end
end

-- an expanding ring on the ground: from -> to studs across over `life` s, fading from `alpha` to clear
local function pulseRing(pos: Vector3, color: Color3, from: number, to: number, life: number, alpha: number)
	local P = buildTg()
	local slot
	for _, r in ipairs(P.rings) do
		if not r.live then
			slot = r
			break
		end
	end
	if not slot then
		return
	end
	slot.live = { t0 = clock(), life = life, from = from, to = to, alpha = alpha, pos = pos }
	slot.part.Color = color
	slot.part.Size = Vector3.new(FIGHT.RING.THICK, from, from)
	slot.part.CFrame = CFrame.new(pos) * FLAT
	slot.part.Transparency = alpha
	slot.part.Parent = folder()
end

function BossFx.fightEnd(model: Model?)
	local bm = getBM()
	if tg then
		if bm and tg.model.Parent then
			bm.setTint(tg.model, nil, 0)
		end
		tg = nil
	end
	if tgParts then
		tgParts.ring.Parent, tgParts.bar.Parent, tgParts.dot.Parent = nil, nil, nil
	end
end

-- The boss winds up an attack that lands in `secs`. (The move itself is BossMoves.windup; hookFight calls both.)
function BossFx.fightWindup(model: Model, secs: number)
	if not model or not model.Parent then
		return
	end
	BossFx.fightEnd(nil)
	local P = buildTg()
	local H = boxHeight(model)
	local diam = math.max(FIGHT.RING.MIN_D, FIGHT.RING.DIAMETER_H * H)
	local ringR = model:GetAttribute("RingRadius")
	if type(ringR) == "number" and ringR > 0 then
		diam = math.max(3, math.min(diam, 2 * ringR))
	end
	local now = clock()
	secs = math.max(secs, FIGHT.MIN_WINDUP_S)
	tg = { model = model, t0 = now, W = secs, H = H, diam = diam, ph = 0, stopAt = now + secs + FIGHT.HOLD_MAX_S, nextTint = 0 }
	P.ring.Color = skinColor("hit", Skin.Tokens.colors.white)
	P.bar.Color, P.dot.Color = P.ring.Color, P.ring.Color
	P.ring.Parent, P.bar.Parent, P.dot.Parent = folder(), folder(), folder()
	local rec = tracked[model]
	if rec and rec.tier >= CFG.ATTACK_MIN_TIER then
		BossFx.notify(model, "attack", "windup", nil) -- the tier's charge burst, once
	end
end

local function stepFight(now: number, dt: number)
	if tg then
		local model = tg.model
		if not model.Parent or now > tg.stopAt then
			BossFx.fightEnd(model)
		else
			local P = tgParts
			local R, B = FIGHT.RING, FIGHT.BANG
			local prog = clamp((now - tg.t0) / tg.W, 0, 1)
			local held = now > tg.t0 + tg.W
			local hz = (R.HZ[1] + (R.HZ[2] - R.HZ[1]) * prog) * (if held then R.HELD_HZ_MULT else 1)
			tg.ph += dt * hz * math.pi * 2
			local pulse = 0.5 + 0.5 * math.sin(tg.ph)
			local piv = model:GetPivot().Position
			local d = tg.diam * (R.GROW[1] + (R.GROW[2] - R.GROW[1]) * prog)
			P.ring.Size = Vector3.new(R.THICK, d, d)
			P.ring.CFrame = CFrame.new(piv.X, piv.Y + 0.15, piv.Z) * FLAT
			P.ring.Transparency = clamp(R.ALPHA[1] + (R.ALPHA[2] - R.ALPHA[1]) * prog - 0.15 * pulse, 0, 1)
			local k = 1 + B.PULSE * pulse
			P.bar.Size, P.dot.Size = B.BAR * k, B.DOT * k
			local y0 = piv.Y + tg.H + B.LIFT + B.BOB * pulse
			P.dot.CFrame = CFrame.new(piv.X, y0 + P.dot.Size.Y / 2, piv.Z)
			P.bar.CFrame = CFrame.new(piv.X, y0 + P.dot.Size.Y + B.GAP + P.bar.Size.Y / 2, piv.Z)
			if now >= tg.nextTint then
				tg.nextTint = now + 1 / FIGHT.TINT.HZ
				local bm = getBM()
				if bm then
					local a = FIGHT.TINT.START + (FIGHT.TINT.MAX - FIGHT.TINT.START) * prog
					bm.setTint(model, skinColor("hit", Skin.Tokens.colors.white), a * (0.75 + 0.25 * pulse))
				end
			end
		end
	end
	if tgParts then
		for _, r in ipairs(tgParts.rings) do
			local l = r.live
			if l then
				local a = (now - l.t0) / l.life
				if a >= 1 then
					r.live = nil
					r.part.Parent = nil
				else
					local d = l.from + (l.to - l.from) * a
					r.part.Size = Vector3.new(FIGHT.RING.THICK, d, d)
					r.part.Transparency = l.alpha + (1 - l.alpha) * a
				end
			end
		end
	end
end

-- The counter: the boss reels (BossMoves staggered is played by hookFight): a yellow ring at its feet, a burst at its chest.
function BossFx.fightCounter(model: Model)
	BossFx.fightEnd(model)
	if not model or not model.Parent then
		return
	end
	local C, H = FIGHT.COUNTER, boxHeight(model)
	local piv = model:GetPivot().Position
	local yellow = Skin.Tokens.colors.flashYellow
	pulseRing(Vector3.new(piv.X, piv.Y + 0.15, piv.Z), yellow, 0.6 * H, C.RING_TO_H * H, C.RING_S, C.RING_ALPHA)
	burstAt(piv + Vector3.new(0, 0.55 * H, 0), piv + Vector3.new(0, 0.15, 0), yellow, Skin.Tokens.colors.white, C.CUBES[level] or 0, C.SHOCK[level] or 0, C.STAR, 0.5 * H)
end

-- The blow lands on the avatar: a red ring on the ground at its feet and a cube burst at its chest. Falls back to the boss's own
-- striking group when there is no avatar.
function BossFx.fightStrike(model: Model, info)
	BossFx.fightEnd(model)
	local Hh = FIGHT.HIT
	local root, hip = localRoot()
	local red = skinColor("hit", Skin.Tokens.colors.white)
	local chest, feet
	if root then
		chest = root.Position
		feet = root.Position - Vector3.new(0, hip - 0.1, 0)
	elseif model and model.Parent then
		local g = model:FindFirstChild((info and info.strike) or "FistR", true)
		chest = if g and g:IsA("BasePart") then g.Position else model:GetPivot().Position + Vector3.new(0, 2, 0)
		feet = Vector3.new(chest.X, model:GetPivot().Position.Y + 0.15, chest.Z)
	else
		return
	end
	pulseRing(feet, red, Hh.RING_FROM, Hh.RING_TO, Hh.RING_S, Hh.RING_ALPHA)
	burstAt(chest, feet, red, Skin.Tokens.colors.white, Hh.CUBES[level] or 0, Hh.SHOCK[level] or 0, 0, 3)
end

-- FightEvents -> the boss and these effects. One place; every handler is protected so an error here never stops a fight.
local fightOff = {}
local fightHooked = false
local function safe(name: string, fn)
	return function(info)
		local ok, err = pcall(fn, info)
		if not ok then
			warn(("[HFB] BossFx fight %s: %s"):format(name, tostring(err)))
		end
	end
end

local function hookFight()
	if fightHooked then
		return
	end
	local fm = script.Parent:FindFirstChild("FightEvents")
	if not fm then
		return
	end
	local okF, FE = pcall(require, fm)
	if not okF or type(FE) ~= "table" or type(FE.on) ~= "function" then
		return
	end
	fightHooked = true
	local function boss(info): Model?
		local b = info and info.boss
		return if typeof(b) == "Instance" and b:IsA("Model") and b.Parent then b else nil
	end
	table.insert(fightOff, FE.on("windup", safe("windup", function(info)
		local b = boss(info)
		local bm = getBM()
		if not b then
			return
		end
		local secs = math.max(FE.untilStrike(info), FIGHT.MIN_WINDUP_S)
		if bm then
			bm.windup(b, secs)
		end
		BossFx.fightWindup(b, secs)
	end)))
	table.insert(fightOff, FE.on("countered", safe("countered", function(info)
		local b = boss(info)
		local bm = getBM()
		if not b then
			BossFx.fightEnd(nil)
			return
		end
		BossFx.fightEnd(b) -- the tint is off before the stagger's white flash saves the colours
		if bm then
			bm.play(b, "staggered")
		end
		BossFx.fightCounter(b)
	end)))
	table.insert(fightOff, FE.on("hit", safe("hit", function(info)
		local b = boss(info)
		local bm = getBM()
		if not b then
			BossFx.fightEnd(nil)
			return
		end
		BossFx.fightEnd(b)
		local landed = false
		local function land()
			if not landed then
				landed = true
				BossFx.fightStrike(b, { strike = if bm then bm.strikeGroup(b, if info.last then "lastHeart" else "attack") else nil })
			end
		end
		local name = if info.last then "strikeLast" else "strike"
		if bm and bm.isPlaying(b, name) then
			-- Controllers/Fight already asked for `attack` on the held wind-up (BossMoves played it as this strike): do not restart it,
			-- land the ring at its impact frame (0.06 s in)
			task.delay(0.06, land)
		elseif bm then
			bm.strike(b, { last = info.last == true, onImpact = land, onDone = function()
				if info.last and b.Parent then
					bm.loop(b, "idle")
				end
			end })
		end
		task.delay(0.2, land) -- no impact frame (the boss is not drawn whole yet): the ring and burst still land
	end)))
	local function clear(info)
		local b = boss(info)
		local bm = getBM()
		BossFx.fightEnd(b)
		if b and bm and bm.isPlaying(b, "windup") then
			bm.play(b, "unwind")
		end
	end
	table.insert(fightOff, FE.on("moved", safe("moved", clear)))
	table.insert(fightOff, FE.on("ended", safe("ended", clear)))
end
BossFx.hookFight = hookFight

local function show(value)
	if type(value) ~= "string" then
		return
	end
	local id, what = string.match(value, "^([%w_]+):(%w+)$")
	if not id then
		return
	end
	local cf = camera()
	local best, bestD
	for _, rec in pairs(tracked) do
		if rec.id == id then
			local d = if cf then (rec.model:GetPivot().Position - cf.Position).Magnitude else 0
			if not bestD or d < bestD then
				best, bestD = rec, d
			end
		end
	end
	if not best then
		return
	end
	local handled = true
	if what == "aura" then
		best.forceUntil = clock() + 12
	elseif what == "windup" then
		playEffect(best, "windup")
	elseif what == "impact" then
		playEffect(best, "impact")
	elseif what == "lastHeart" then
		playEffect(best, "windup")
		best.lastHeartAt = clock() + 0.2
	elseif what == "fightWindup" or what == "fightCounter" or what == "fightHit" or what == "fightUnwind" then
		-- M5-F-4: the fight-back pieces on the nearest <id>, without a fight: windup 1.0 s then held; counter (stagger + burst); hit
		-- (a 0.8 s wind-up, then the blow and the ring on the avatar); unwind (lowers a held wind-up and clears the telegraph)
		local bm = getBM()
		local m = best.model
		if what == "fightWindup" then
			if bm then
				bm.windup(m, 1.0)
			end
			BossFx.fightWindup(m, 1.0)
		elseif what == "fightCounter" then
			BossFx.fightEnd(m)
			if bm then
				bm.play(m, "staggered")
			end
			BossFx.fightCounter(m)
		elseif what == "fightHit" then
			if bm then
				bm.windup(m, 0.8)
			end
			BossFx.fightWindup(m, 0.8)
			task.delay(0.85, function()
				if m.Parent then
					BossFx.fightEnd(m)
					if bm then
						bm.strike(m, { onImpact = function()
							BossFx.fightStrike(m, { strike = bm.strikeGroup(m, "attack") })
						end })
					end
				end
			end)
		else
			BossFx.fightEnd(m)
			if bm and bm.isPlaying(m, "windup") then
				bm.play(m, "unwind")
			end
		end
	elseif what == "enrage" then
		best.enraged = false
		enrage(best)
	elseif what == "defeat" then
		best.defeatAt = clock() + CFG.DEFEAT_AT
	elseif what == "titanAura" or what == "titanArrive" or what == "titanDefeat" then
		-- test hooks (M4-F10-3): make that boss a Titan (sets its Variant), then show the piece
		BossFx.setVariant(best.model, "titan")
		if what == "titanAura" then
			best.forceUntil = clock() + 12
		elseif what == "titanArrive" then
			BossFx.arrive(best.model)
		else
			best.defeatAt = clock() + CFG.DEFEAT_AT
		end
	else
		handled = false -- walk, turn, pad1..4, notice, cheer belong to BossMoves
	end
	if handled then
		workspace:SetAttribute("HFB_FxShow", nil)
	end
end
BossFx.show = show

-- frame step --------------------------------------------------------------------------------------------------
function BossFx.step(dt: number)
	local now = clock()
	BossFx.govern(dt)
	-- timers: delayed second shock, defeat, last heart impact, attack set reclaim
	-- (tracked is model -> rec: iterate the values. The gate run of 2026-11-28 crashed here on `for rec in pairs(tracked)`.)
	for _, rec in pairs(tracked) do
		if rec.defeatAt and now >= rec.defeatAt then
			rec.defeatAt = nil
			defeat(rec)
		end
		if rec.lastHeartAt and now >= rec.lastHeartAt then
			rec.lastHeartAt = nil
			playEffect(rec, "lastHeart")
		end
	end
	for set in pairs(attackBusy) do
		if set.shock2At and now >= set.shock2At then
			set.shock2At = nil
			emit(set.shock, set.shock2N)
		end
		if now >= set.busyUntil then
			releaseAttack(set)
		end
	end
	parkSmall(now)
	-- M6-CR-S2: the creature glow (tracked bosses and the review line's clones)
	do
		local cam = workspace.CurrentCamera
		local camPos = (camOverride and camOverride.Position) or (cam and cam.CFrame.Position)
		for _, rec in pairs(tracked) do
			if rec.glow then
				stepGlow(rec, now, camPos)
			end
		end
		for m, rec in pairs(glowOnly) do
			if not m.Parent then
				glowOnly[m] = nil
			else
				stepGlow(rec, now, camPos)
			end
		end
	end
	stepFight(now, dt)
	beamStep(now)
	if pendingArrive then
		if now - pendingArrive.t > TITAN.ARRIVE.window then
			pendingArrive = nil
		else
			for model, rec in pairs(tracked) do
				if rec.titan and rec.roam and not rec.arrived and (pendingArrive.id == nil or pendingArrive.id == rec.id) and model:IsDescendantOf(workspace) then
					pendingArrive = nil
					BossFx.arrive(model)
					break
				end
			end
		end
	end
	selectAcc += dt
	if selectAcc >= CFG.SELECT_EVERY then
		selectAcc = 0
		local pin = TestHooks.get("FxQuality")
		if pin ~= nil then
			local n = tonumber(pin)
			if n then
				BossFx.setLevel(n, true)
			end
		elseif pinned and started then
			pinned = false
		end
		local tm = TestHooks.get("FxTexture")
		if tm ~= textureMode then
			textureMode = tm
			local tex = texture()
			for _, pool in pairs(auraPool) do
				for _, s in ipairs(pool) do
					s.ring.Texture, s.sparks.Texture, s.pulse.Texture = tex, tex, tex
				end
			end
			for _, rec in pairs(tracked) do
				if rec.set then
					rec.set.ring.Texture, rec.set.sparks.Texture, rec.set.pulse.Texture = tex, tex, tex
				end
			end
		end
		BossFx.update()
	end
	local cf = camera()
	if cf and level > 0 then
		local camPos = cf.Position
		local q = level
		for _, rec in pairs(tracked) do
			if rec.set then
				rec.acc += dt
				local hz = if rec.dist < CFG.NEAR_STUDS then CFG.NEAR_HZ[q] else CFG.FAR_HZ[q]
				-- P6: a boss that moved since the last placement is placed this frame (a still one keeps its rate)
				local moved = rec.animPos == nil or (rec.model:GetPivot().Position - rec.animPos).Magnitude > 0.05
				if rec.acc >= 1 / hz or moved then
					animate(rec, rec.acc, now, camPos)
					rec.acc = 0
				end
			end
		end
	end
end

-- numbers ---------------------------------------------------------------------------------------------------
function BossFx.stats()
	local full, lite, emitters, est, parts, maxEm, titans, titansFull = 0, 0, 0, 0, 0, 0, 0, 0
	for _, rec in pairs(tracked) do
		if rec.titan then
			titans += 1
			if rec.mode == "full" then
				titansFull += 1
			end
		end
		if rec.mode == "full" then
			full += 1
		elseif rec.mode == "lite" then
			lite += 1
		end
		if rec.set then
			local n = 0
			for _, e in ipairs({ rec.set.ring, rec.set.sparks, rec.set.pulse }) do
				if e.Enabled then
					n += 1
					est += e:GetAttribute("est") or 0
				end
			end
			emitters += n
			maxEm = math.max(maxEm, n)
		end
	end
	for _, d in ipairs(folder():GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	return {
		titans = titans, titansFull = titansFull, arrivals = BossFx.arrivals or 0,
		level = level, full = full, lite = lite, emitters = emitters, maxEmittersOnBoss = maxEm, particles = est, parts = parts,
		tracked = nTracked, attackBusy = (function() local c = 0 for _ in pairs(attackBusy) do c += 1 end return c end)(),
		auraSetsMade = auraCreated, attackSetsMade = attackCreated, frameMs = frameEma * 1000,
	}
end

-- Destroys everything this module made (checks, and a clean shutdown).
function BossFx.destroy()
	BossFx.fightEnd(nil)
	for _, off in ipairs(fightOff) do
		off()
	end
	table.clear(fightOff)
	fightHooked = false
	if tgParts then
		tgParts.ring:Destroy()
		tgParts.bar:Destroy()
		tgParts.dot:Destroy()
		for _, r in ipairs(tgParts.rings) do
			r.part:Destroy()
		end
		tgParts = nil
	end
	for model in pairs(tracked) do
		remove(model)
	end
	for set in pairs(attackBusy) do
		releaseAttack(set)
	end
	for _, pool in pairs(auraPool) do
		for _, s in ipairs(pool) do
			s.pad:Destroy()
			for _, c in ipairs(s.cubes) do
				c:Destroy()
			end
		end
	end
	for _, s in ipairs(attackPool) do
		s.strike:Destroy()
		s.gA:Destroy()
		s.gB:Destroy()
	end
	auraPool, attackPool, attackBusy = {}, {}, {}
	auraCreated, attackCreated = 0, 0
	if dust then
		dust.part:Destroy()
		dust = nil
	end
	if arrival then
		for _, b in ipairs(arrival.parts) do
			b:Destroy()
		end
		arrival = nil
	end
	pendingArrive = nil
	BossFx.arrivals = 0
	for _, u in ipairs(strikes) do
		u.part:Destroy()
	end
	table.clear(strikes)
	strikeNext = 1
	if fxFolder then
		fxFolder:Destroy()
		fxFolder = nil
	end
end

local function hookMoves()
	if bmConnected then
		return
	end
	local mod = script.Parent:FindFirstChild("BossMoves")
	if not mod then
		return
	end
	local ok, BM = pcall(require, mod)
	if not ok or type(BM) ~= "table" then
		return
	end
	local sig = BM.onMove
	if sig == nil then
		return -- BossMoves has no signal yet: Fight/others can call BossFx.notify directly
	end
	local function handler(model, name, phase)
		local info
		if (name == "attack" or name == "lastHeart") and phase ~= "start" and type(BM.strikeGroup) == "function" then
			local okS, g = pcall(BM.strikeGroup, model, name)
			info = { strike = if okS then g else nil }
		end
		BossFx.notify(model, name, phase, info)
	end
	if typeof(sig) == "RBXScriptSignal" or (type(sig) == "table" and type(sig.Connect) == "function") then
		table.insert(conns, sig:Connect(handler))
		bmConnected = true
	elseif type(sig) == "function" then
		sig(handler)
		bmConnected = true
	end
end

function BossFx.start()
	if started then
		return
	end
	started = true
	discover()
	hookMoves()
	hookFight()
	table.insert(conns, CollectionService:GetInstanceAddedSignal("HFB_Boss"):Connect(function(m)
		if m:IsA("Model") then
			-- the model may arrive without its attributes' children; the attribute is on the Model itself
			task.defer(BossFx.add, m)
		end
	end))
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		BossFx.step(dt)
		local now = clock()
		if now - discoverAt >= 1 then
			discoverAt = now
			discover()
			if not bmConnected then
				hookMoves()
			end
			if not fightHooked then
				hookFight()
			end
			if RunService:IsStudio() and now - lastReportAt >= 1 then
				lastReportAt = now
				local s = BossFx.stats()
				workspace:SetAttribute("HFB_FxReport", ("level=%d;full=%d;lite=%d;emitters=%d;particles=%.0f;parts=%d;tracked=%d;frameMs=%.1f"):format(
					s.level, s.full, s.lite, s.emitters, s.particles, s.parts, s.tracked, s.frameMs))
			end
		end
	end))
	TestHooks.onSet("FxShow", show)
	-- a titanHere announcement arms one arrival for the next Titan drawn (BossVisuals draws it from the roam legs)
	task.spawn(function()
		local okN, Net = pcall(require, Shared:WaitForChild("Net"))
		if not okN then
			return
		end
		local ok, r = pcall(Net.get, "Events", "Announce")
		if ok and r and r.OnClientEvent then
			table.insert(conns, r.OnClientEvent:Connect(function(p)
				if type(p) == "table" and p.key == "titanHere" then
					pendingArrive = { id = if type(p.creatureId) == "string" then p.creatureId else nil, t = clock() }
				end
			end))
		end
	end)
end

return BossFx
