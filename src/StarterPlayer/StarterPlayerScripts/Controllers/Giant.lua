--!nonstrict
-- Controllers/Giant (M7 part one, W1; animator-vfx anim-m7w1; m7-spec 1.6 / 1.7, m7-contract 4 "Client"; flag GIANT): what the player sees and
-- feels of the giant. Client-only dressing of server state: it decides nothing, sends nothing, gates nothing. The giant is the roamer
-- Config.Giant.ROAMER ("z1_giant"), drawn by Controllers/BossVisuals like any roamer (walk, turn, ring, label are BossVisuals' and BossMoves');
-- its moves are Shared/Moves/sig/sp_giant.lua. This module adds the moments around them:
--   arrival   the giant first drawn within Config.Feel.GIANT.ARRIVE_WINDOW_S of its Boss Hour's start (Events.State giant: endsAt - LIVE_S) or of a
--             giantHere banner: its eyes go dark, `arrive` plays (over the far wall, 2.5 s), and at the landing (the move's impact, 1.6 s): the
--             shockwave ring of cubes, Feel giantArrive (camera, haptic, dust, fading with distance), the roamers within HOP_STUDS hop (notice),
--             and 0.25 s later the eyes flicker on. A player who joins later sees it standing with its eyes lit.
--   rumble    Events.Announce giantSoon while the avatar is in the hub or zone 1: Feel giantRumble RUMBLE.times times (shake setting respected by Feel)
--   steps     each walk contact (BossMoves onMove walk/step) within STEP_STUDS: Feel giantStep (weight 4; Audio's footfall, heard to 80 studs)
--   slam      the two-fist slam's impact (attack / lastHeart / strike / strikeLast impact): a small ring between the fists + Feel giantSlam
--   defeat    (the winner's client: Controllers/Fight plays `defeat`) the topple's impact: Feel giantDown (cubes scatter), and at its end either
--             the KEEP (first win, Fight.State giant.first): the lying giant fades into a crate that arcs to the winner's plot crate, Feel giantKeep,
--             then it fades back and gets up; or straight to `getUp` (2.6 s) with dizzy stars circling over its face
--   leave     Events.State giant.endsAt - Config.Giant.LEAVE_S: `leave` (yawn, leap away behind), Feel giantLeave at the leap, the model fades
--             (not while the local player is fighting it: a running fight finishes, spec 1.2)
-- Draws nothing while the GIANT flag is off (Features.client): Live with the flag off is M6 exactly.
-- Cost: one poll every POLL_S (a table lookup); one Heartbeat connection only while a ring, stars, crate or fade is live (pooled cube Parts,
-- at most 18 + 12 + 5 + 1); the onMove listener returns at once for any boss that is not a giant.
-- API: Giant.start(ctx) (AUTO_START), Giant.attach(model, opts?) / Giant.detach(model), Giant.arrive / slam / down / getUp / keep / leave(model),
--   Giant.rumble(), Giant.arrivalDue(ageS) (pure), Giant.standIn(cframe?) (a blocky stand-in rig with the real groups, for checks and the GiantShow
--   hook before the model is imported), Giant.stats, Giant.live() (live fx pieces), Giant.model(), Giant.reset() (checks).
-- Hook (Studio, when listed in TestHooks.HOOKS): GiantShow = 'arrive|slam|down|getUp|keep|leave|rumble|stars|standIn|standInOff' on the drawn
--   giant (else the stand-in, made 40 studs ahead of the camera on first use).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Skin = require(Shared:WaitForChild("Skin"))
local TestHooks = require(Shared:WaitForChild("TestHooks"))
local Settings = require(Shared:WaitForChild("Moves"):WaitForChild("Settings"))
local BossMoves = require(script.Parent:WaitForChild("BossMoves"))

local Giant = { AUTO_START = true }
local G = Config.Feel.GIANT
local FLAG = "GIANT"

Giant.stats = { arrivals = 0, lands = 0, steps = 0, slams = 0, downs = 0, getUps = 0, keeps = 0, leaves = 0, rumbles = 0, hops = 0, eyesLit = 0, stars = 0 }

local ctx = nil
local started = false
local giants = setmetatable({}, { __mode = "k" }) -- model -> rec { eyes, keepPending, leaving, fadeT }
local current: Model? = nil -- the drawn giant this client tracks
local hour = { endsAt = nil :: number?, startAt = nil :: number?, hour = nil :: number? }
local hereAt = -1e9 -- os.clock of the last giantHere banner
local keepNext = false -- Fight.State said this win is the first (the crate goes home)
local lastStep = 0
local standIn: Model? = nil

-- helpers ------------------------------------------------------------------------------------------------------------------
local function giantId(): string
	local Gc = (Config :: any).Giant
	return (Gc and Gc.CREATURE) or "sp_giant"
end
local function roamerId(): string
	local Gc = (Config :: any).Giant
	return (Gc and Gc.ROAMER) or "z1_giant"
end
local function leaveS(): number
	local Gc = (Config :: any).Giant
	return (Gc and Gc.LEAVE_S) or 2.5
end
local function liveS(): number
	local E = (Config :: any).Events
	return (E and E.BOSS_HOURS and E.BOSS_HOURS.LIVE_S) or 600
end

local function fx(key: string): Color3
	local t = Skin.Effects and Skin.Effects.feel
	local c = t and t[key]
	if typeof(c) == "Color3" then
		return c
	end
	return Skin.Tokens.colors.white
end

local function flagOn(): boolean
	local F = (Config :: any).Features
	if F and type(F.client) == "function" then
		local ok, on = pcall(F.client, FLAG)
		return ok and on == true
	end
	return false
end

local function lazy(name: string)
	local m = script.Parent:FindFirstChild(name)
	if not m then
		return nil
	end
	local ok, mod = pcall(require, m)
	return if ok and type(mod) == "table" then mod else nil
end

local function feel(name: string, info)
	local F = (ctx and ctx.Feel) or lazy("Feel")
	if F and type(F.play) == "function" then
		local ok, err = pcall(F.play, name, info)
		if not ok then
			warn("[HFB] Giant: Feel." .. name .. ": " .. tostring(err))
		end
	end
end

local function visuals()
	return lazy("BossVisuals")
end

local function serverNow(): number
	local c = (ctx and ctx.Clock) or lazy("Clock")
	if c and type(c.now) == "function" then
		local ok, v = pcall(c.now)
		if ok and type(v) == "number" then
			return v
		end
	end
	return workspace:GetServerTimeNow()
end

local function myRoot(): BasePart?
	local lp = Players.LocalPlayer
	local c = lp and lp.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function heightOf(m: Model): number
	local h = m:GetAttribute("H")
	return if typeof(h) == "number" and h > 0 then h else 28
end

local function feet(m: Model): Vector3
	local body = m.PrimaryPart or m:FindFirstChild("Body", true)
	if body and body:IsA("BasePart") then
		-- the drawn pivot: BossMoves places the Body; its pivot is at the middle of the feet (B11)
		return body:GetPivot().Position
	end
	return m:GetPivot().Position
end

local function isGiant(m: Instance?): boolean
	if not (m and m:IsA("Model")) then
		return false
	end
	if giants[m] then
		return true
	end
	return m:GetAttribute("CreatureId") == giantId()
end

local function fightingIt(m: Model): boolean
	local F = (ctx and ctx.Fight) or nil
	if F and type(F.active) == "function" then
		local ok, cur = pcall(F.active)
		return ok and type(cur) == "table" and cur.boss == m
	end
	return false
end

local function quality(): number
	local ok, q = pcall(Settings.level)
	return if ok and type(q) == "number" then math.clamp(q, 1, 3) else 1
end

-- pooled cube pieces and the one stepper ------------------------------------------------------------------------------------
local pool: { BasePart } = {}
local live = {} -- { kind, parts, t0, dur, step(fx, el) -> done }
local stepConn: RBXScriptConnection? = nil

local function fxFolder(): Instance
	local V = visuals()
	if V and type(V.fx) == "function" then
		local ok, f = pcall(V.fx)
		if ok and f then
			return f
		end
	end
	return workspace
end

local function piece(size: Vector3, color: Color3, neon: boolean?): BasePart
	local p = table.remove(pool)
	if not p then
		p = Instance.new("Part")
		p.Name = "HFB_GiantFx"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	end
	p.Size = size
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Transparency = 0
	p.Parent = fxFolder()
	return p
end

local function free(p: BasePart)
	p.Parent = nil
	if #pool < 48 then
		table.insert(pool, p)
	else
		p:Destroy()
	end
end

local function stepAll()
	local now = os.clock()
	for i = #live, 1, -1 do
		local e = live[i]
		local el = now - e.t0
		local ok, done = pcall(e.step, e, el)
		if not ok or done or el >= e.dur then
			if e.finish then
				pcall(e.finish, e)
			end
			for _, p in ipairs(e.parts) do
				free(p)
			end
			table.remove(live, i)
		end
	end
	if #live == 0 and stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
end

local function addFx(e)
	e.t0 = os.clock()
	e.parts = e.parts or {}
	table.insert(live, e)
	if not stepConn then
		stepConn = RunService.Heartbeat:Connect(stepAll)
	end
	return e
end

function Giant.live(): number
	local n = 0
	for _, e in ipairs(live) do
		n += #e.parts
	end
	return n
end

-- a ring of cubes on the ground running out from `at` (radius from -> to studs), sinking and shrinking: the stepped shockwave
local function ring(at: Vector3, H: number, spec)
	local n = spec.cubes[quality()] or spec.cubes[1]
	local to = spec.toH * H
	local e = { kind = "ring", dur = spec.s, parts = {}, angles = {} }
	local col = fx("dust")
	local off = math.random() * math.pi
	for i = 1, n do
		local p = piece(Vector3.one * spec.size, col)
		e.angles[i] = off + (i / n) * 2 * math.pi
		table.insert(e.parts, p)
	end
	e.step = function(self, el)
		local u = math.clamp(el / self.dur, 0, 1)
		local k = 1 - (1 - u) * (1 - u) -- eases out
		local r = spec.from + (to - spec.from) * k
		local s = spec.size * (1 - 0.6 * u)
		local y = at.Y + s / 2 + 0.3 - spec.sink * u * u
		for i, p in ipairs(self.parts) do
			local a = self.angles[i]
			p.Size = Vector3.one * s
			p.CFrame = CFrame.new(at.X + math.cos(a) * r, y, at.Z + math.sin(a) * r) * CFrame.Angles(0, a, 0)
		end
		return false
	end
	e.step(e, 0)
	return addFx(e)
end

-- the eyes ----------------------------------------------------------------------------------------------------------------------
-- The Neon piece(s) of the Body (`Body_Neon`, the eyes: the only glow, m7-giant-look.md). Untextured: the colour goes to Effects.feel.ink and back
-- (as Aurora Owl's bands); textured (the atlas): the material goes Neon <-> SmoothPlastic.
local function findEyes(m: Model)
	local eyes = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and string.match(d.Name, "^Body_Neon%d*$") then
			local textured = d:IsA("MeshPart") and d.TextureID ~= ""
			table.insert(eyes, { part = d, color = d.Color, material = d.Material, textured = textured })
		end
	end
	return eyes
end

local function setEyes(rec, on: boolean)
	for _, e in ipairs(rec.eyes) do
		if e.part.Parent then
			if e.textured then
				e.part.Material = if on then e.material else Enum.Material.SmoothPlastic
			else
				e.part.Color = if on then e.color else fx(G.EYES.DARK_KEY)
				e.part.Material = if on then e.material else Enum.Material.SmoothPlastic
			end
		end
	end
	rec.eyesOn = on
end

local function flickerOn(m: Model)
	local rec = giants[m]
	if not rec then
		return
	end
	local t = G.EYES.AFTER_LAND_S
	local on = false
	for _, d in ipairs(G.EYES.FLICKER) do
		local turn = not on
		task.delay(t, function()
			if giants[m] == rec then
				setEyes(rec, turn)
			end
		end)
		on = turn
		t += d
	end
	task.delay(t, function()
		if giants[m] == rec then
			setEyes(rec, true)
			Giant.stats.eyesLit += 1
		end
	end)
end

-- the moments ---------------------------------------------------------------------------------------------------------------------
local function hopNearby(giant: Model, at: Vector3)
	local V = visuals()
	if not (V and type(V.roamIds) == "function" and type(V.roamBoss) == "function") then
		return
	end
	local near = {}
	for _, id in ipairs(V.roamIds()) do
		local m = V.roamBoss(id)
		if m and m ~= giant and m.Parent and not fightingIt(m) then
			local d = (m:GetPivot().Position - at).Magnitude
			if d <= G.HOP_STUDS then
				table.insert(near, { m = m, d = d })
			end
		end
	end
	table.sort(near, function(a, b)
		return a.d < b.d
	end)
	for i = 1, math.min(#near, G.HOP_MAX) do
		local m = near[i].m
		task.delay((i - 1) * G.HOP_STAGGER, function()
			if m.Parent then
				pcall(BossMoves.play, m, "notice", {})
				Giant.stats.hops += 1
			end
		end)
	end
end

local function land(m: Model)
	if not m.Parent then
		return
	end
	Giant.stats.lands += 1
	local at = feet(m)
	ring(at, heightOf(m), G.RING)
	feel("giantArrive", { at = at, from = at, boss = m, creatureId = giantId(), weight = G.HIT_WEIGHT })
	hopNearby(m, at)
	flickerOn(m)
end

function Giant.arrive(m: Model)
	local rec = giants[m] or Giant.attach(m)
	if not rec then
		return false
	end
	Giant.stats.arrivals += 1
	setEyes(rec, false)
	rec.arriving = true
	local ok = BossMoves.play(m, "arrive", {
		onImpact = function()
			land(m)
		end,
		onDone = function()
			rec.arriving = false
		end,
	})
	return ok
end

function Giant.slam(m: Model)
	if not m.Parent then
		return
	end
	Giant.stats.slams += 1
	local H = heightOf(m)
	local a, b = m:FindFirstChild("FistL", true), m:FindFirstChild("FistR", true)
	local base = feet(m)
	local at
	if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
		local mid = (a.Position + b.Position) / 2
		at = Vector3.new(mid.X, base.Y, mid.Z)
	else
		at = (m:GetPivot() * CFrame.new(0, 0, -0.35 * H)).Position
	end
	ring(at, H, G.SLAM_RING)
	feel("giantSlam", { at = at, from = at, boss = m, creatureId = giantId(), weight = G.HIT_WEIGHT })
end

function Giant.down(m: Model)
	if not m.Parent then
		return
	end
	Giant.stats.downs += 1
	local H = heightOf(m)
	-- it falls on its back: the hill lands about 0.4 H behind the feet
	local body = m.PrimaryPart or m:FindFirstChild("Body", true)
	local cf = (body and body:IsA("BasePart") and body:GetPivot()) or m:GetPivot()
	local p = cf.Position
	local back = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	back = if back.Magnitude > 1e-3 then -back.Unit else Vector3.zero
	local at = Vector3.new(p.X, feet(m).Y, p.Z) + back * (0.4 * H)
	ring(at, H, G.SLAM_RING)
	feel("giantDown", { at = at, from = at, boss = m, creatureId = giantId(), weight = G.HIT_WEIGHT })
end

local function stars(m: Model, from: number, dur: number)
	task.delay(from, function()
		if not m.Parent then
			return
		end
		Giant.stats.stars += 1
		local D = G.DIZZY
		local H = heightOf(m)
		local e = { kind = "stars", dur = dur, parts = {}, angles = {} }
		local col = fx("coin")
		for i = 1, D.stars do
			local p = piece(Vector3.one * D.size, col, true)
			e.angles[i] = (i / D.stars) * 2 * math.pi
			table.insert(e.parts, p)
		end
		e.step = function(self, el)
			if not m.Parent then
				return true
			end
			local c = m:GetPivot() * CFrame.new(0, D.heightH * H, 0)
			local spin = (el / D.spinS) * 2 * math.pi
			for i, p in ipairs(self.parts) do
				local a = self.angles[i] + spin
				local bob = math.sin(spin * 2 + i) * D.bob
				p.CFrame = c * CFrame.new(math.cos(a) * D.radiusH * H, bob, math.sin(a) * D.radiusH * H) * CFrame.Angles(0, a, math.pi / 4)
			end
			return false
		end
		e.step(e, 0)
		addFx(e)
	end)
end

function Giant.getUp(m: Model)
	if not m.Parent then
		return false
	end
	local Moves = require(Shared.Moves)
	local mv = Moves.resolve(1, giantId(), "getUp")
	if not mv then
		return false
	end
	Giant.stats.getUps += 1
	local rec = giants[m]
	if rec then
		rec.rising = true -- the held defeat this cuts emits "end": not a new fall
	end
	local ok = BossMoves.play(m, "getUp", {})
	if rec then
		rec.rising = false
	end
	stars(m, mv.dizzyFrom or 1.0, mv.length - (mv.dizzyFrom or 1.0) - 0.15)
	return ok
end

local function localTransparency(m: Model, a: number)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = a
		end
	end
end

local function ownCrate(): BasePart?
	local lp = Players.LocalPlayer
	local plots = workspace:FindFirstChild("Plots") -- stream-ok: read on use, never cached
	if not (lp and plots) then
		return nil
	end
	for _, plot in ipairs(plots:GetChildren()) do
		if plot:GetAttribute("OwnerUserId") == lp.UserId then
			local c = plot:FindFirstChild("Crate")
			return if c and c:IsA("BasePart") then c else nil
		end
	end
	return nil
end

-- first win: the lying giant fades into a crate that grows at its chest, the crate arcs to the plot's crate, the giant fades back and gets up
function Giant.keep(m: Model)
	if not m.Parent then
		return false
	end
	Giant.stats.keeps += 1
	local K = G.KEEP
	local H = heightOf(m)
	local body = m.PrimaryPart or m:FindFirstChild("Body", true)
	local start = ((body and body:IsA("BasePart")) and body.Position or m:GetPivot().Position)
	local target = ownCrate()
	local dest = if target then target.Position + Vector3.new(0, target.Size.Y / 2 + K.crate / 2, 0) else start + Vector3.new(0, 2 * H, 0)
	local col = (target and target.Color) or fx("coin")
	local e = { kind = "keep", dur = K.shrinkS + K.flyS, parts = { piece(Vector3.one * 0.1, col) } }
	local launched = false
	e.step = function(self, el)
		local crate = self.parts[1]
		if el < K.shrinkS then
			local u = el / K.shrinkS
			localTransparency(m, u) -- the giant goes into the crate
			crate.Size = Vector3.one * math.max(0.1, K.crate * u)
			crate.CFrame = CFrame.new(start) * CFrame.Angles(0, u * math.pi, 0)
			return false
		end
		if not launched then
			launched = true
			localTransparency(m, 1)
			feel("giantKeep", { at = start, from = start, creatureId = giantId() })
		end
		local u = math.clamp((el - K.shrinkS) / K.flyS, 0, 1)
		local p = start:Lerp(dest, u) + Vector3.new(0, math.sin(u * math.pi) * K.arcH * H, 0)
		crate.Size = Vector3.one * K.crate * (1 - 0.3 * u)
		crate.CFrame = CFrame.new(p) * CFrame.Angles(u * 4 * math.pi, u * math.pi, 0)
		return false
	end
	e.finish = function()
		-- back for the others (it is still roaming on the server): fade in and get up
		if m.Parent then
			local f = { kind = "fadeIn", dur = 0.4, parts = {} }
			f.step = function(_, el)
				localTransparency(m, 1 - math.clamp(el / 0.4, 0, 1))
				return false
			end
			f.finish = function()
				localTransparency(m, 0)
			end
			addFx(f)
			Giant.getUp(m)
		end
	end
	e.step(e, 0)
	addFx(e)
	return true
end

function Giant.leave(m: Model)
	local rec = giants[m] or Giant.attach(m)
	if not rec or rec.leaving then
		return false
	end
	rec.leaving = true
	Giant.stats.leaves += 1
	local ok = BossMoves.play(m, "leave", {})
	local L = G.LEAVE_FADE
	task.delay(L.from, function()
		if not m.Parent then
			return
		end
		local at = feet(m)
		feel("giantLeave", { at = at, from = at, boss = m, creatureId = giantId() })
		local f = { kind = "fadeOut", dur = L.s, parts = {} }
		f.step = function(_, el)
			if m.Parent then
				localTransparency(m, math.clamp(el / L.s, 0, 1))
			end
			return not m.Parent
		end
		addFx(f)
	end)
	return ok
end

function Giant.rumble()
	local r = myRoot()
	local F = (ctx and ctx.Feel) or lazy("Feel")
	if r and F and type(F.zoneAt) == "function" then
		local ok, z = pcall(F.zoneAt, r.Position)
		if ok and not G.RUMBLE_ZONES[z] then
			return false
		end
	end
	Giant.stats.rumbles += 1
	for i = 0, G.RUMBLE.times - 1 do
		task.delay(i * G.RUMBLE.every, function()
			feel("giantRumble", {})
		end)
	end
	return true
end

-- pure: does a giant first drawn `ageS` seconds after its hour's start (or its banner) play the arrival?
function Giant.arrivalDue(ageS: number?, bannerAgeS: number?): boolean
	if type(ageS) == "number" and ageS >= -1 and ageS <= G.ARRIVE_WINDOW_S then
		return true
	end
	return type(bannerAgeS) == "number" and bannerAgeS >= 0 and bannerAgeS <= G.ANNOUNCE_WINDOW_S
end

-- models ------------------------------------------------------------------------------------------------------------------------
function Giant.attach(m: Model, opts)
	if not (m and m:IsA("Model")) then
		return nil
	end
	local rec = giants[m]
	if not rec then
		rec = { eyes = findEyes(m), eyesOn = true }
		giants[m] = rec
	end
	if opts and opts.arrive then
		Giant.arrive(m)
	elseif not rec.arriving then
		setEyes(rec, true)
	end
	return rec
end

function Giant.detach(m: Model)
	local rec = giants[m]
	if rec then
		setEyes(rec, true)
		localTransparency(m, 0)
		giants[m] = nil
	end
	if current == m then
		current = nil
	end
end

function Giant.model(): Model?
	return current
end

-- the BossMoves listener: steps, slams, the defeat, the stars --------------------------------------------------------------------
local SLAMS = { attack = true, lastHeart = true, strike = true, strikeLast = true }
local function onMove(boss, name, phase)
	if not giants[boss] then
		-- cheap: a walk step of any other boss returns here; only a fight end / impact of an untracked giant (the check's stand-in) goes on
		if phase == "step" or not isGiant(boss) then
			return
		end
		Giant.attach(boss)
	end
	if phase == "step" and name == "walk" then
		local now = os.clock()
		if now - lastStep < 0.25 then
			return
		end
		local r = myRoot()
		local at = feet(boss)
		if r and (r.Position - at).Magnitude <= G.STEP_STUDS then
			lastStep = now
			Giant.stats.steps += 1
			feel("giantStep", { at = at, from = at, boss = boss, creatureId = giantId(), weight = G.HIT_WEIGHT })
		end
	elseif phase == "impact" then
		if SLAMS[name] then
			Giant.slam(boss)
		elseif name == "defeat" then
			Giant.down(boss)
		end
	elseif phase == "start" and name == "defeat" then
		giants[boss].defeatAt = os.clock()
	elseif phase == "end" and name == "defeat" then
		local rec = giants[boss]
		-- only a defeat that ran its length: playing getUp cuts the held defeat, which emits its "end" again (and any other cut is not a fall)
		if not boss.Parent or rec.rising or not rec.defeatAt or os.clock() - rec.defeatAt < 0.75 then
			return
		end
		rec.defeatAt = nil
		if keepNext then
			keepNext = false
			task.delay(G.KEEP.delay - 0.8, function()
				Giant.keep(boss)
			end)
		else
			Giant.getUp(boss)
		end
	end
end

-- server state ---------------------------------------------------------------------------------------------------------------------
local function onEventsState(p)
	if typeof(p) ~= "table" then
		return
	end
	-- Events.State is the whole event state each time: no `giant` = no live Boss Hour
	local g = p.giant
	if typeof(g) == "table" and typeof(g.endsAt) == "number" then
		hour.endsAt, hour.hour = g.endsAt, g.hour
		hour.startAt = g.endsAt - liveS()
	else
		hour.endsAt, hour.startAt, hour.hour = nil, nil, nil
	end
end

local function onAnnounce(p)
	if typeof(p) ~= "table" then
		return
	end
	if p.key == "giantSoon" then
		Giant.rumble()
	elseif p.key == "giantHere" then
		hereAt = os.clock()
	end
end

local function onFightState(p)
	if typeof(p) == "table" and p.state == "win" and typeof(p.giant) == "table" then
		keepNext = p.giant.first == true
	end
end

local function poll()
	if not flagOn() then
		if current then
			Giant.detach(current)
		end
		return
	end
	local V = visuals()
	local m = V and type(V.roamBoss) == "function" and V.roamBoss(roamerId()) or nil
	if m and not m.Parent then
		m = nil
	end
	if m ~= current then
		if current then
			Giant.detach(current)
		end
		current = m
		if m then
			local now = serverNow()
			local age = hour.startAt and (now - hour.startAt) or nil
			Giant.attach(m, { arrive = Giant.arrivalDue(age, os.clock() - hereAt) })
		end
	end
	-- the hour's end: leave (not while the local player fights it; the running fight finishes)
	if current and hour.endsAt then
		local now = serverNow()
		local rec = giants[current]
		if rec and not rec.leaving and now >= hour.endsAt - leaveS() and now < hour.endsAt + 2 and not fightingIt(current) then
			Giant.leave(current)
		end
	end
end

-- a blocky stand-in with the real groups and pivots (the import's look A boxes at H 28), for checks and GiantShow before the model exists
function Giant.standIn(at: CFrame?): Model
	local m = Instance.new("Model")
	m.Name = "HFB_GiantStandIn"
	local base = at or CFrame.new(0, 0, 0)
	local function part(name, size, centre, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = base * CFrame.new(centre)
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Anchored = name == "Body"
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	-- cube 0.7: Body x -15..15, depth -11..10, up 0..31 cubes; fists x 13..26 (creature's left = Roblox -x), up 3..22; tree x -4..4, up 30..41
	local body = part("Body", Vector3.new(21, 21.7, 14.7), Vector3.new(0, 10.85, -0.35), fx("dust"))
	body.PivotOffset = CFrame.new(0, -10.85, 0.35) -- the pivot at the middle of the feet
	m.PrimaryPart = body
	local function group(name, size, centre, pivot, color)
		local p = part(name, size, centre, color)
		local j = Instance.new("Motor6D")
		j.Name = name
		j.Part0 = body
		j.Part1 = p
		j.C0 = body.CFrame:Inverse() * (base * CFrame.new(pivot))
		j.C1 = CFrame.new(pivot - centre)
		j.Parent = body
	end
	group("FistL", Vector3.new(9.1, 13.3, 7.7), Vector3.new(-13.65, 8.75, -3.15), Vector3.new(-9.1, 14, -0.7), fx("ink"))
	group("FistR", Vector3.new(9.1, 13.3, 7.7), Vector3.new(13.65, 8.75, -3.15), Vector3.new(9.1, 14, -0.7), fx("ink"))
	group("Sig", Vector3.new(5.6, 7.7, 4.9), Vector3.new(0, 24.85, -0.35), Vector3.new(0, 21, 0), fx("pet"))
	-- a Head (the face step) that no giant move keys: BossMoves waits for Body, Head, FistL and FistR before it animates a model in a streamed
	-- workspace (its REQUIRED list), so a rig without one stalls 10 s there
	group("Head", Vector3.new(8.4, 4.2, 1), Vector3.new(0, 14, -6.8), Vector3.new(0, 12, -6.8), fx("dust"))
	local eyes = part("Body_Neon", Vector3.new(5.6, 1.4, 0.4), Vector3.new(0, 14, -7.9), fx("coin"))
	eyes.Material = Enum.Material.Neon
	eyes.Anchored = false
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = body, eyes
	w.Parent = eyes
	m:SetAttribute("H", 28)
	m:SetAttribute("CreatureId", giantId())
	m:SetAttribute("BodyType", 1)
	m:SetAttribute("StandIn", true)
	return m
end

local function showTarget(): Model?
	if current and current.Parent then
		return current
	end
	if not (standIn and standIn.Parent) then
		local cam = workspace.CurrentCamera
		local cf = cam and cam.CFrame or CFrame.new()
		local ahead = cf.Position + Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z).Unit * 40
		local r = myRoot()
		local y = (r and (r.Position.Y - 3)) or ahead.Y
		local pos = Vector3.new(ahead.X, y, ahead.Z)
		standIn = Giant.standIn(CFrame.lookAt(pos, Vector3.new(cf.Position.X, y, cf.Position.Z)))
		standIn.Parent = fxFolder()
		Giant.attach(standIn)
		pcall(BossMoves.loop, standIn, "idle", {})
	end
	return standIn
end

local function onShow(v)
	if typeof(v) ~= "string" then
		return
	end
	if v == "standInOff" then
		if standIn then
			pcall(BossMoves.stop, standIn)
			Giant.detach(standIn)
			standIn:Destroy()
			standIn = nil
		end
		return
	end
	if v == "rumble" then
		Giant.stats.rumbles += 1
		for i = 0, G.RUMBLE.times - 1 do
			task.delay(i * G.RUMBLE.every, function()
				feel("giantRumble", {})
			end)
		end
		return
	end
	local m = showTarget()
	if not m then
		return
	end
	if v == "arrive" then
		Giant.arrive(m)
	elseif v == "slam" then
		BossMoves.play(m, "attack", {})
	elseif v == "down" then
		BossMoves.play(m, "defeat", {})
	elseif v == "keep" then
		keepNext = true
		BossMoves.play(m, "defeat", {})
	elseif v == "getUp" then
		Giant.getUp(m)
	elseif v == "leave" then
		local rec = giants[m]
		if rec then
			rec.leaving = false
		end
		Giant.leave(m)
		task.delay(G.LEAVE_FADE.from + G.LEAVE_FADE.s + 1, function()
			if m.Parent then
				localTransparency(m, 0)
				pcall(BossMoves.loop, m, "idle", {})
				if giants[m] then
					giants[m].leaving = false
				end
			end
		end)
	elseif v == "walk" then
		BossMoves.loop(m, "walk", { speed = 0.5 })
	elseif v == "idle" then
		BossMoves.loop(m, "idle", {})
	elseif v == "stars" then
		stars(m, 0, 2)
	end
end

-- for checks: drop every live effect and state (the pool stays)
function Giant.reset()
	for _, e in ipairs(live) do
		for _, p in ipairs(e.parts) do
			free(p)
		end
	end
	table.clear(live)
	if stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
	keepNext = false
	for k in pairs(Giant.stats) do
		Giant.stats[k] = 0
	end
end

function Giant._setKeepNext(v: boolean)
	keepNext = v
end

local listenerOff = nil
function Giant.listen() -- the BossMoves listener alone (the check calls it in edit mode)
	if not listenerOff then
		listenerOff = BossMoves.onMove:Connect(onMove)
	end
end

function Giant.start(c)
	if started then
		return
	end
	started = true
	ctx = c
	Giant.listen()
	local Net = require(Shared:WaitForChild("Net"))
	local function on(family, name, fn)
		task.spawn(function()
			local ok, r = pcall(Net.get, family, name)
			if ok and r then
				r.OnClientEvent:Connect(function(p)
					if not flagOn() then
						return
					end
					local ok2, err = pcall(fn, p)
					if not ok2 then
						warn(("[HFB] Giant %s.%s: %s"):format(family, name, tostring(err)))
					end
				end)
			end
		end)
	end
	on("Events", "State", onEventsState)
	on("Events", "Announce", onAnnounce)
	on("Fight", "State", onFightState)
	if TestHooks.HOOKS.GiantShow then
		TestHooks.onSet("GiantShow", function(v)
			task.defer(function()
				workspace:SetAttribute("HFB_GiantShow", nil) -- a client hook: cleared after use, as FeelShow
			end)
			if flagOn() then
				onShow(v)
			end
		end)
	end
	task.spawn(function()
		while true do
			local ok, err = pcall(poll)
			if not ok then
				warn("[HFB] Giant poll: " .. tostring(err))
			end
			task.wait(G.POLL_S)
		end
	end)
end

return Giant
