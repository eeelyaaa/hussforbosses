if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-F-4 (P3, fights that fight back): the boss's wind-up, counter reaction and strike, BossFx's telegraph, and the new Feel rows.
-- Two parts, one file:
--   edit mode (after a sync): require(game.ServerStorage.DevSync:Clone()).run("checks/FightBackFx.lua")
--     the pure rows: every body type and signature resolves windup / strike / strikeLast / unwind / staggered and passes Moves.check; the
--     wind-up ends on the pose the strike starts from; the stagger holds >= 0.4 s and recovers; z1_t0's Sig follows its Head; BossFx's
--     telegraph pieces (ring, "!", tint caps, the burst caps, pooling, nothing unwanted); the Feel rows (hit stop 60 ms, haptics,
--     aliases); no colour literal in the new code paths is checked by tools/check_skin.py, not here.
--   play mode (run_script_in_play_mode after a sync, set _G.FB_ONLY = { "z1_t1", ... } to split it, about 25 s per 2 bosses): the timed
--     rows on clones of the real Boss_<id> models standing 800 studs up: the wind-up's duration follows the server's (0.6, 1.0, 1.4 s)
--     and the pose is at its peak within a frame of the strike time; the strike's impact 0.06 s after; the stagger does not sink or
--     clip, holds against the client's own hit reactions, and recovers; `attack` asked while a wind-up is held becomes the strike;
--     the FightEvents hub drives the boss and BossFx.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Moves = require(RS.Shared.Moves)
local Geo = require(RS.Shared.Moves._geo)
local Config = require(RS.Shared.Config)
local SP = game.StarterPlayer.StarterPlayerScripts
local BossFx = require(SP.Controllers.BossFx)

local fails = 0
local LOG = {}
local function P(k, s)
	local l = k .. " " .. s
	print(l)
	table.insert(LOG, l)
end
local function check(c, s)
	if not c then
		fails += 1
	end
	P(c and "PASS" or "FAIL", "FightBackFx: " .. s)
end

local BODY = { z1_t0 = 5, z1_t1 = 2, z2_t2 = 3, z3_t3 = 5, z4_t4 = 1, z5_t5 = 3, z6_t6 = 1,
	-- M6-CR-S2: creature batch B (zones 3 and 4; 7 = the tentacled floater). The play part's z3z4 run: _G.FB_ONLY = Z3Z4 below
	z3_t1 = 2, z3_t2 = 6, z3_t4 = 7, z3_t5 = 2, z3_t6 = 7, z4_t1 = 2, z4_t2 = 2, z4_t3 = 3, z4_t5 = 1, z4_t6 = 6,
	-- M6-CR-S3: creature batch C (zones 5 and 6)
	z5_t1 = 3, z5_t2 = 6, z5_t3 = 4, z5_t4 = 1, z5_t6 = 5, z6_t1 = 2, z6_t2 = 7, z6_t3 = 3, z6_t4 = 5, z6_t5 = 1 }
local ORDER = { "z1_t0", "z1_t1", "z2_t2", "z3_t3", "z4_t4", "z5_t5", "z6_t6",
	"z3_t1", "z3_t2", "z3_t4", "z3_t5", "z3_t6", "z4_t1", "z4_t2", "z4_t3", "z4_t5", "z4_t6",
	"z5_t1", "z5_t2", "z5_t3", "z5_t4", "z5_t6", "z6_t1", "z6_t2", "z6_t3", "z6_t4", "z6_t5" }
-- the z3z4 batch: zones 3 and 4, the two built bosses and batch B (split in two plays of about 75 s: { "z3_t1", ... "z3_t6" } and { "z4_t1", ... "z4_t6" })
local FRAME = 1 / 30 -- the tolerance: a frame at the phone's floor

local function posesAt(mv, wt)
	local out = {}
	for _, k in ipairs(mv.keys) do
		if k.t <= wt + 1e-6 then
			for g, p in pairs(k.pose) do
				out[g] = p
			end
		end
	end
	return out
end
local function same(a, b)
	local function eq(x, y)
		if type(x) == "number" or type(y) == "number" then
			return type(x) == "number" and type(y) == "number" and math.abs(x - y) < 1e-6
		end
		for i = 1, 3 do
			if math.abs((x and x[i] or 0) - (y and y[i] or 0)) > 1e-6 then
				return false
			end
		end
		return true
	end
	local function sc(s)
		if type(s) == "number" then
			return { s, s, s }
		end
		return s or { 1, 1, 1 }
	end
	return eq(a.p or { 0, 0, 0 }, b.p or { 0, 0, 0 }) and eq(a.r or { 0, 0, 0 }, b.r or { 0, 0, 0 }) and eq(sc(a.s), sc(b.s))
end

-- ============================================================================================ pure rows
for _, id in ipairs(ORDER) do
	local bt = BODY[id]
	local set = Moves.get(bt, id)
	check(set ~= nil and set.staggered ~= nil, id .. ": the body type's set has `staggered`")
	local bad = Moves.check(set, id)
	check(#bad == 0, id .. ": the set passes Moves.check (" .. #bad .. " problems" .. (bad[1] and (": " .. bad[1]) or "") .. ")")
	local attack = Moves.resolve(bt, id, "attack")
	local wt = Moves.windupEnd(attack)
	local wind = Moves.resolve(bt, id, "windup")
	local strike = Moves.resolve(bt, id, "strike")
	local strikeLast = Moves.resolve(bt, id, "strikeLast")
	local unwind = Moves.resolve(bt, id, "unwind")
	local stag = Moves.resolve(bt, id, "staggered")
	check(wind and strike and strikeLast and unwind and stag, id .. ": windup, strike, strikeLast, unwind and staggered all resolve")
	if wind and strike and strikeLast and unwind and stag then
		local problems = Moves.check({ windup = wind, strike = strike, strikeLast = strikeLast, unwind = unwind, staggered = stag }, id, true)
		check(#problems == 0, id .. ": the derived moves pass Moves.check" .. (problems[1] and (": " .. problems[1]) or ""))
		check(math.abs(wind.length - wt) < 1e-6 and wind.final == "hold", ("%s: windup is the attack up to its wind-up end (%.3f s) and holds"):format(id, wind.length))
		check(math.abs((strike.impactAt or -1) - (attack.impactAt - wt)) < 1e-6 and math.abs(strike.length - (attack.length - wt)) < 1e-6,
			("%s: the strike impacts %.2f s in (the attack's impact less its wind-up) and ends with the attack"):format(id, strike.impactAt or -1))
		-- the wind-up ends on exactly the pose the strike starts from, for every group
		local endPose = posesAt(wind, wt)
		local startKey = strike.keys[1]
		local cont = startKey.t == 0
		local diffG
		for g, p in pairs(startKey.pose) do
			if not endPose[g] or not same(p, endPose[g]) then
				cont, diffG = false, g
			end
		end
		check(cont, id .. ": the wind-up ends on the pose the strike starts from" .. (diffG and (" (differs: " .. diffG .. ")") or ""))
		local lastEnd = posesAt(Moves.resolve(bt, id, "lastHeart"), Moves.windupEnd(Moves.resolve(bt, id, "lastHeart")))
		local k1 = strikeLast.keys[1]
		local okL = k1.t == 0
		for g, p in pairs(k1.pose) do
			if not lastEnd[g] or not same(p, lastEnd[g]) then
				okL = false
			end
		end
		check(okL, id .. ": strikeLast starts from lastHeart's own raised pose")
		-- the shake: the last quarter of the wind-up moves Body, ending exactly at the pose
		local shakeKeys = 0
		for _, k in ipairs(wind.keys) do
			if k.pose.Body and k.t > wt - 0.05 + 1e-6 and k.t < wt - 1e-6 then
				shakeKeys += 1
			end
		end
		-- M6-CR-S2: a creature with measured boxes may have one more Body key there (the corner rule lifting the shaken body, Moves/_lib padSafe)
		check(shakeKeys == 3 or (Geo.creatures[id] and Geo.creatures[id].boxes and shakeKeys >= 3), id .. ": the wind-up shakes (3 Body keys before the pose, got " .. shakeKeys .. ")")
		local dups = false
		for _, g in ipairs(Moves.GROUPS) do
			local seen = {}
			for _, k in ipairs(wind.keys) do
				if k.pose[g] then
					local key = string.format("%.6f", k.t)
					if seen[key] then
						dups = true
					end
					seen[key] = true
				end
			end
		end
		check(not dups, id .. ": no group has two wind-up keys at one time")
		-- staggered: holds >= 0.4 s after the peak, recovers every group to the hit's own final pose, never sinks
		local hit = Moves.resolve(bt, id, "hitBig")
		-- the hold key is the last Body key before the recovery; the recovery is the last key
		local holdKey
		-- M6-CR-S2: the corner rule may add Body keys INSIDE the recovery (a tilted body lifted on its way back): the hold key is the last Body key that leaves
		-- at least 0.15 s to recover
		for i = #stag.keys, 1, -1 do
			if stag.keys[i].pose.Body and stag.keys[i].t <= stag.length - 0.15 + 1e-6 then
				holdKey = stag.keys[i]
				break
			end
		end
		check(holdKey ~= nil and holdKey.t - 0.06 >= 0.4 - 1e-6 and stag.length >= holdKey.t + 0.15 - 1e-6, ("%s: staggered holds %.2f s after the big hit's peak and recovers by %.2f s"):format(id, holdKey and (holdKey.t - 0.06) or -1, stag.length))
		local finals = {}
		for _, k in ipairs(hit.keys) do
			for g, p in pairs(k.pose) do
				finals[g] = p
			end
		end
		local recKey = stag.keys[#stag.keys]
		local recOk = true
		for g, p in pairs(finals) do
			if stag.keys[1].pose[g] or recKey.pose[g] then
				if not recKey.pose[g] or not same(recKey.pose[g], p) then
					recOk = false
				end
			end
		end
		check(recOk and recKey.t == stag.length, id .. ": the recovery returns every group the hit poses to the hit's own final pose")
		local geo = Geo.of(id, bt)
		local back = geo and geo.back or 0.3
		local sinks
		for _, k in ipairs(stag.keys) do
			local b = k.pose.Body
			if b then
				local rx = (b.r and b.r[1]) or 0
				local py = (b.p and b.p[2]) or 0
				if rx > 0 and py < back * math.sin(math.rad(rx)) - 1e-6 then
					sinks = k.t
				end
				local s = b.s
				if type(s) == "table" and (s[1] > 1.15 or s[2] < 0.85) then
					sinks = k.t
				end
			end
		end
		check(sinks == nil, id .. ": staggered keeps the tilted rear above the pad and the squash inside 0.85..1.15" .. (sinks and (" (key " .. sinks .. ")") or ""))
	end
end

-- z1_t0: the hook (Sig) rides the Head, which rides Upper
do
	local set = Moves.get(5, "z1_t0")
	local nHead, nSig, miss = 0, 0, nil
	local seen = {}
	for name, mv in pairs(set) do
		if type(mv) == "table" and mv.keys and not seen[mv] then
			seen[mv] = true
			for _, k in ipairs(mv.keys) do
				if k.pose.Head then
					nHead += 1
					if not k.pose.Sig then
						miss = name .. "@" .. k.t
					else
						nSig += 1
					end
				end
			end
		end
	end
	check(nHead > 0 and miss == nil, ("z1_t0: Sig is keyed at every key that poses Head (%d of %d)%s"):format(nSig, nHead, miss and (", missing " .. miss) or ""))
	-- a reared Head carries the hook with it: the hook's flat pose at the stagger peak moves by more than the head's own rotation arc would leave it
	local stag = set.staggered
	local pk = stag.keys[2]
	check(pk and pk.pose.Sig and pk.pose.Head and (pk.pose.Sig.p[2] ~= 0 or pk.pose.Sig.p[3] ~= 0), "z1_t0: at the stagger peak the hook has moved with the head (flat pose is not rest)")
	local plain = Moves.get(5, "z3_t3")
	local anySig = false
	for _, mv in pairs(plain) do
		if type(mv) == "table" and mv.keys then
			for _, k in ipairs(mv.keys) do
				if k.pose.Sig then
					anySig = true
				end
			end
		end
	end
	check(not anySig, "z3_t3 (no Sig pivot): the swayer set gains no Sig keys")
end

-- ============================================================================================ BossFx telegraph (no camera, driven by hand)
local FIGHT = Config.BossFx.FIGHT
local root = Instance.new("Folder")
root.Name = "FightBackFxCheck"
root.Parent = workspace
local function fake(id, pos, H)
	local m = Instance.new("Model")
	m.Name = "Fake_" .. id
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(2, 2, 2)
	body.Anchored = true
	body.CanCollide = false
	body.Position = pos
	body.Parent = m
	m.PrimaryPart = body
	m:SetAttribute("CreatureId", id)
	m:SetAttribute("H", H)
	m.Parent = root
	return m
end
do
	BossFx.setCameraOverride(CFrame.new(0, 5, 0), 70)
	local bossLow, bossBig = fake("z1_t1", Vector3.new(0, 0, -30), 4), fake("z4_t4", Vector3.new(10, 0, -30), 8.3)
	assert(BossFx.add(bossBig), "add")
	local function liveParts()
		local f = workspace:FindFirstChild("FxClient")
		return f and #f:GetDescendants() or 0
	end
	for _, lvl in ipairs({ 1, 3 }) do
		BossFx.setLevel(lvl, true)
		BossFx.fightWindup(bossLow, 1.0)
		BossFx.step(1 / 30)
		local f = workspace.FxClient
		local ring, bar, dot = f:FindFirstChild("FightRing"), f:FindFirstChild("FightBang"), f:FindFirstChild("FightBangDot")
		check(ring and bar and dot and ring.Parent == f, ("level %d: the wind-up shows the red ring and the '!' (bar + dot)"):format(lvl))
		if ring and bar and dot then
			local top = bossLow:GetPivot().Position.Y + 4
			check(math.abs((bar.Size.Y + dot.Size.Y + FIGHT.BANG.GAP) - 2.5) < 0.4, ("the '!' is about 2.5 studs tall (%.2f)"):format(bar.Size.Y + dot.Size.Y + FIGHT.BANG.GAP))
			check(dot.Position.Y - dot.Size.Y / 2 >= top, "the '!' stands over the head (above the model's height H)")
			local t0 = ring.Transparency
			for _ = 1, 20 do
				BossFx.step(1 / 30)
			end
			-- M5 G1: the ring starts at GROW[1] (85 percent) of its diameter, so its floor is MIN_D x GROW[1] (it measured 4.3 = 0.85 x 5 + growth)
			check(ring.Size.Y > FIGHT.RING.MIN_D * FIGHT.RING.GROW[1] - 1e-3 and ring.Size.Y <= 1.2 * 4 + 1 and ring.Size.Y == ring.Size.Z, ("the ground ring is a flat disc %.1f studs across"):format(ring.Size.Y))
			check(ring.Transparency ~= t0, "the ring pulses (transparency moves over 20 frames)")
		end
		-- M5 G1: the attack-set pool is built lazily up to CFG.ATTACK_SETS (BossFx acquireAttack; a full pool drops the effect), so
		-- the first 20 cycles fill it; "allocates nothing new" is measured over a second 20 on the warm pool
		local function cycles()
			for _ = 1, 20 do
				BossFx.fightWindup(bossLow, 0.8)
				BossFx.step(1 / 30)
				BossFx.fightCounter(bossLow)
				BossFx.step(1 / 30)
				BossFx.fightWindup(bossLow, 0.8)
				BossFx.fightStrike(bossLow, { strike = "FistR" })
				BossFx.step(1 / 30)
			end
		end
		cycles()
		local before = liveParts()
		for _ = 1, 20 do
			BossFx.fightWindup(bossLow, 0.8)
			BossFx.step(1 / 30)
			BossFx.fightCounter(bossLow)
			BossFx.step(1 / 30)
			BossFx.fightWindup(bossLow, 0.8)
			BossFx.fightStrike(bossLow, { strike = "FistR" })
			BossFx.step(1 / 30)
		end
		check(liveParts() <= before + 4, ("level %d: 20 wind-up / counter / strike cycles allocate nothing new (%d -> %d parts; pooled)"):format(lvl, before, liveParts()))
		BossFx.fightCounter(bossLow)
		local b = BossFx.lastFightBurst
		local total = (b and (b.cubes + b.shock + b.star)) or 0
		if lvl <= 1 then
			check(b ~= nil and total <= Config.BossFx.PHONE_HIT_CAP, ("level 1: the counter's burst is %d particles (cap %d)"):format(total, Config.BossFx.PHONE_HIT_CAP))
		end
		BossFx.fightStrike(bossLow, { strike = "FistR" })
		b = BossFx.lastFightBurst
		total = (b and (b.cubes + b.shock + b.star)) or 0
		if lvl <= 1 then
			check(b ~= nil and total <= Config.BossFx.PHONE_HIT_CAP, ("level 1: the strike's burst is %d particles (cap %d)"):format(total, Config.BossFx.PHONE_HIT_CAP))
		end
		BossFx.fightEnd(bossLow)
		BossFx.step(1 / 30)
		local f2 = workspace.FxClient
		check(not f2:FindFirstChild("FightRing") and not f2:FindFirstChild("FightBang"), ("level %d: ending the telegraph parks the ring and the '!'"):format(lvl))
	end
	-- clears itself when no event comes
	BossFx.setLevel(1, true)
	BossFx.fightWindup(bossLow, 0.3)
	task.wait(0.3 + FIGHT.HOLD_MAX_S + 0.4)
	BossFx.step(1 / 30)
	check(workspace.FxClient:FindFirstChild("FightRing") == nil, "a telegraph with no counter, hit or moved event clears itself HOLD_MAX_S after the strike time")
	-- nothing unwanted
	local bad = {}
	for _, d in ipairs(workspace.FxClient:GetDescendants()) do
		if d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") or d:IsA("Highlight") or d:IsA("Beam") or d:IsA("Trail") then
			table.insert(bad, d.ClassName)
		end
	end
	check(#bad == 0, "no light, Highlight, Beam or Trail in the effects")
	BossFx.setStartLevel(3)
	BossFx.destroy()
	BossFx.setCameraOverride(nil, nil)
end

-- ============================================================================================ Feel rows
do
	local E = Config.Feel.EVENTS
	check(E.counter and E.counter.hitStop == 0.06 and E.counter.trauma and E.counter.trauma > 0 and E.counter.trauma <= 0.4 and E.counter.haptic ~= nil,
		"Feel row counter: hit stop 60 ms, a light shake (trauma <= 0.4), a haptic")
	check(E.hit and E.hit.alias == "playerHit" and E.hit.trauma and E.hit.edge and E.hit.punch and E.hit.haptic and E.hit.desat, "Feel row hit: the getting-hit set with a flinch punch, heard as playerHit")
	check(E.windupStart and E.windupStart.alias == "bossWindup" and E.windupStart.edge, "Feel row windupStart: the warning edge, heard as bossWindup")
	for _, n in ipairs({ "rewardClaimed", "rebirthDone", "rarityReveal" }) do
		local h = E[n] and E[n].haptic
		check(h and h.strength == 0.5 and h.dur == 0.08, "Feel row " .. n .. ": haptic 0.5 / 80 ms")
	end
	check(Config.Feel.HITSTOP.MAX_S >= 0.06 and Config.Feel.HITSTOP.MIN_GAP_S >= 0.2, "hit stop caps hold (a request <= " .. Config.Feel.HITSTOP.MAX_S .. " s, a second inside " .. Config.Feel.HITSTOP.MIN_GAP_S .. " s dropped)")
	-- every row fires once with the feedback it names: checks/Feel.lua walks Config.Feel.EVENTS (the new rows included)
end

-- ============================================================================================ play mode: the timed rows
if RunService:IsRunning() then
	local BM = require(SP.Controllers.BossMoves)
	local FE = require(SP.Controllers.FightEvents)
	local PAD_Y = 800
	local folder = Instance.new("Folder")
	folder.Name = "FightBackFxPlay"
	folder.Parent = workspace
	local function findSource(id)
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("Model") and d.Name == "Boss_" .. id and d:FindFirstChild("Body") and not d:FindFirstAncestor("FightBackFxPlay") then
				return d
			end
		end
	end
	local function spawnBoss(id, x)
		local src = findSource(id)
		if not src then
			return nil
		end
		local m = src:Clone()
		m.Name = "FB_" .. id
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("Motor6D") then
				d.Transform = CFrame.identity
			end
		end
		m:PivotTo(CFrame.new(x, PAD_Y, 0))
		m.Parent = folder
		return m
	end
	local function lowest(m)
		local lo = 1e9
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				local cf, h = p.CFrame, p.Size / 2
				for sx = -1, 1, 2 do
					for sy = -1, 1, 2 do
						for sz = -1, 1, 2 do
							lo = math.min(lo, cf:PointToWorldSpace(Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)).Y)
						end
					end
				end
			end
		end
		return lo - PAD_Y
	end
	local function signature(m)
		local v = {}
		local b = m:FindFirstChild("Body")
		local rel = m:GetPivot():Inverse() * b.CFrame
		for _, c in ipairs({ rel:GetComponents() }) do
			table.insert(v, c)
		end
		for _, d in ipairs(m:GetDescendants()) do
			-- M6-CR-S2: a flyer's wings and trailing tail never stop (they beat in the hover, the base loop a held wind-up must not pause): the pose is the rest
			-- (the floater's tentacle skirt `Legs` likewise: its curl is the hover's)
			local bt = m:GetAttribute("BodyType")
			if d:IsA("Motor6D") and not (bt == 6 and (d.Name == "WingL" or d.Name == "WingR" or d.Name == "Sig")) and not (bt == 7 and (d.Name == "Legs" or d.Name == "Sig")) then
				for _, c in ipairs({ d.Transform:GetComponents() }) do
					table.insert(v, c)
				end
			end
		end
		return v
	end
	local function dist(a, b)
		local d = 0
		for i = 1, #a do
			d = math.max(d, math.abs(a[i] - (b[i] or 0)))
		end
		return d
	end
	local ONLY = _G.FB_ONLY or ORDER
	local x = 0
	for _, id in ipairs(ONLY) do
		x += 40
		local m = spawnBoss(id, x)
		if not m then
			P("INFO", id .. ": no Boss_" .. id .. " in the place (stand-in for z1_t0 until B-2): the timed rows for it are UNVERIFIED")
		else
			local H = m:GetAttribute("H") or 6
			BM.setFocus(Vector3.new(x, PAD_Y, 20))
			BM.loop(m, "guard")
			-- M6-MO-FIX-1 (G1 FAIL 2): the reference is the guard's LOWEST over a whole loop, sampled every frame. The guard never settles (it is the
			-- loop the stagger is layered on: z4_t4 bounces 0.000..0.249 studs, z3_t3 sways -0.230..0.062 on a 1.0 s loop, measured 2026-11-30), so the
			-- one read at 0.4 s it used to take landed on a different phase each run and moved the line by up to 0.25 studs.
			local function guardRange(sec)
				local lo, hi, t0 = 1e9, -1e9, os.clock()
				while os.clock() - t0 < sec do
					RunService.Heartbeat:Wait()
					local l = lowest(m)
					lo, hi = math.min(lo, l), math.max(hi, l)
				end
				return lo, hi
			end
			-- the guard's blend in (M6-CR-S2: a hovering body type rises from the pad first: 0.6 s, or the reference reads the rise, 0.008 studs for the parrot)
			task.wait(if (m:GetAttribute("BodyType") == 6 or m:GetAttribute("BodyType") == 7) then 0.6 else 0.3)
			-- M6-CR-S3: the FIRST creature of a play call waits 2 s more: the play session's start hitches (roamers spawning), and a hovering creature's reference was
			-- read before its rise was drawn (squid 0.042 / parrot 0.015 studs first in a call, 0.53+ second; the "stands where it did" row then failed)
			if x == 40 then
				task.wait(2)
			end
			local restLow, restHigh = guardRange(1.2)
			P("INFO", ("FightBackFx: %s: the guard's lowest point over 1.2 s runs %.3f..%.3f studs from the pad (H %.1f)"):format(id, restLow, restHigh, H))
			-- M6-CR-S3 (the open CR-S2 row, Glacier Mammoth's 1.0 s wind-up 0.133 > 0.098): the held wind-up rides the guard (an overlay is ADDED to the base loop,
			-- BossMoves `combined`), so a read 0.32 s after the strike read saw the guard's own bounce between two phases, not the wind-up: the row passed or failed by
			-- where the guard happened to be (0.6 and 1.4 s passed, 1.0 s failed, on the same move). The held pose is now read at the SAME GUARD PHASE as the read it is
			-- compared with: a whole guard loop later (Moves' guard length; the loop runs at speed 1 here), the nearest frame within +-0.05 s of that time (a frame's
			-- jitter on a stepped guard: the hound's wag, the mantis's head tilt). The old reading is printed beside it as INFO.
			local guardMv = Moves.resolve(m:GetAttribute("BodyType") or 1, id, "guard")
			local LG = (guardMv and guardMv.length) or 1.0
			-- every frame until both windows (+-0.05 s around each target time) have passed: the smallest distance to each reference inside its window
			local function nearestBoth(tA, refA, tB, refB)
				local bestA, bestB = 1e9, 1e9
				local tEnd = math.max(tA, tB) + 0.05
				while os.clock() <= tEnd do
					local now = os.clock()
					local inA, inB = math.abs(now - tA) <= 0.05, math.abs(now - tB) <= 0.05
					if inA or inB then
						local sg = signature(m)
						if inA then bestA = math.min(bestA, dist(sg, refA)) end
						if inB then bestB = math.min(bestB, dist(sg, refB)) end
					end
					RunService.Heartbeat:Wait()
				end
				return bestA, bestB
			end
			for _, W in ipairs({ 0.6, 1.0, 1.4 }) do
				local ended
				local c = BM.onMove:Connect(function(b, name, phase)
					if b == m and name == "windup" and phase == "end" then
						ended = os.clock()
					end
				end)
				local t0 = os.clock()
				BM.windup(m, W)
				task.wait(0.3 * W)
				local tE = os.clock()
				local early = signature(m)
				task.wait(0.7 * W - 0.02)
				local tS = os.clock()
				local atStrike = signature(m)
				task.wait(0.3)
				local heldOld = signature(m)
				-- the held pose one (or more) guard loops after each read: the wind-up is held by then and the guard is at the same phase
				local nE = math.max(1, math.ceil(((t0 + W + 0.1) - tE) / LG))
				local dEarly, dStrike = nearestBoth(tE + nE * LG, early, tS + LG, atStrike)
				c:Disconnect()
				P("INFO", ("FightBackFx: %s: %.1f s wind-up, the old reading (0.32 s after the strike read): early %.3f, at strike %.3f"):format(id, W, dist(early, heldOld), dist(atStrike, heldOld)))
				check(ended ~= nil and math.abs((ended - t0) - W) <= FRAME + 0.03, ("%s: a %.1f s wind-up ends %.3f s after it starts (the strike time)"):format(id, W, ended and (ended - t0) or -1))
				check(dEarly > 0.02 and dStrike <= 0.35 * dEarly + 0.01, ("%s: %.1f s wind-up: at the strike the pose is within a frame of its peak (early %.3f, at strike %.3f from the held pose at the same guard phase, guard %.2f s)"):format(id, W, dEarly, dStrike, LG))
				check(BM.isPlaying(m, "windup"), id .. ": the wind-up is held (still the overlay) after its end")
				BM.play(m, "unwind")
				task.wait(0.5)
			end
			-- the strike
			BM.windup(m, 0.6)
			task.wait(0.62)
			local ti, tS = nil, os.clock()
			BM.strike(m, { onImpact = function()
				ti = os.clock()
			end })
			task.wait(0.5)
			check(ti ~= nil and math.abs((ti - tS) - 0.06) <= FRAME + 0.03, ("%s: the strike's impact comes %.3f s after the strike starts (0.06 s)"):format(id, ti and (ti - tS) or -1))
			-- attack asked while a wind-up is held is the strike; one asked just after a strike is dropped
			task.wait(1.0)
			BM.windup(m, 0.6)
			task.wait(0.65)
			BM.play(m, "attack")
			local _, ov = BM.current(m)
			check(ov == "strike", id .. ": `attack` asked on a held wind-up plays the strike (overlay " .. tostring(ov) .. ")")
			task.wait(0.1)
			BM.play(m, "attack")
			_, ov = BM.current(m)
			check(ov == "strike", id .. ": a second `attack` within the strike's window is dropped")
			task.wait(1.0)
			-- the stagger
			BM.play(m, "staggered")
			local low = 1e9
			-- M5 G1: absolute sample times (the old loop waited each value in turn: 0.96 s in all, past the 0.45 s guard, so the
			-- hitBig row below always read the guard as over); the reel and the recovery are both sampled
			-- M6-MO-FIX-1: every frame through the reel and the recovery (0.9 s), not seven reads
			local tS, lowT = os.clock(), 0
			while os.clock() - tS < 0.9 do
				RunService.Heartbeat:Wait()
				local l = lowest(m)
				if l < low then low, lowT = l, os.clock() - tS end
			end
			check(low >= restLow - 0.03 * H, ("%s: while it reels no part sinks below the guard's own lowest point (lowest %.3f at %.2f s, the guard's lowest %.3f, H %.1f)"):format(id, low, lowT, restLow, H))
			task.wait(0.4)
			BM.play(m, "staggered")
			task.wait(0.2) -- inside STAGGER_PROTECT_S (0.45)
			BM.play(m, "hitBig")
			local _, ov2 = BM.current(m)
			check(ov2 == "staggered", id .. ": the client's own hit reactions do not cut the stagger (overlay " .. tostring(ov2) .. ")")
			task.wait(0.7)
			local _, ov3 = BM.current(m)
			check(ov3 == nil, id .. ": the stagger ends and the guard carries on (overlay " .. tostring(ov3) .. ")")
			local afterLow = guardRange(1.0)
			check(math.abs(afterLow - restLow) < 0.05 * H, ("%s: after the stagger the boss stands where it did (the guard's lowest %.3f, before %.3f)"):format(id, afterLow, restLow))
			BM.stop(m)
		end
	end

	-- the hub: FightEvents drives the boss and BossFx
	do
		local id = (_G.FB_ONLY and _G.FB_ONLY[1]) or "z1_t1"
		local m = spawnBoss(id, x + 40)
		if m then
			BossFx.setLevel(1, true)
			BossFx.hookFight()
			BM.loop(m, "guard")
			task.wait(0.3)
			local now = workspace:GetServerTimeNow()
			FE.emit("windup", { fightId = 1, seq = 1, windupAt = now, strikeAt = now + 1.0, mode = "counter", boss = m, creatureId = id })
			task.wait(0.4)
			check(BM.isPlaying(m, "windup"), "hub: a windup event plays the boss's wind-up")
			check(workspace:FindFirstChild("FxClient") and workspace.FxClient:FindFirstChild("FightRing") ~= nil, "hub: a windup event shows the red ring")
			FE.emit("countered", { fightId = 1, seq = 1, windupAt = now, strikeAt = now + 1.0, mode = "counter", boss = m, creatureId = id, damage = 10 })
			task.wait(0.15)
			check(BM.isPlaying(m, "staggered") and not workspace.FxClient:FindFirstChild("FightRing"), "hub: a countered event staggers the boss and clears the telegraph")
			task.wait(0.8)
			now = workspace:GetServerTimeNow()
			FE.emit("windup", { fightId = 1, seq = 2, windupAt = now, strikeAt = now + 0.6, mode = "counter", boss = m, creatureId = id })
			task.wait(0.7)
			FE.emit("hit", { fightId = 1, seq = 2, windupAt = now, strikeAt = now + 0.6, mode = "counter", boss = m, creatureId = id, hearts = 2, last = false })
			task.wait(0.12)
			check(BM.isPlaying(m, "strike"), "hub: a hit event plays the strike")
			check(workspace.FxClient:FindFirstChild("FightPulse1") ~= nil or workspace.FxClient:FindFirstChild("FightPulse2") ~= nil, "hub: the strike lands a ring (on the avatar, or on the boss's own blow with none)")
			task.wait(1.0)
			now = workspace:GetServerTimeNow()
			FE.emit("windup", { fightId = 1, seq = 3, windupAt = now, strikeAt = now + 1.0, mode = "counter", boss = m, creatureId = id })
			task.wait(0.3)
			FE.emit("moved", { fightId = 1, seq = 3, boss = m, creatureId = id })
			task.wait(0.1)
			check(BM.isPlaying(m, "unwind") and not workspace.FxClient:FindFirstChild("FightRing"), "hub: moved lowers the wind-up and clears the telegraph")
			BM.stop(m)
			BossFx.setStartLevel(3)
			BossFx.destroy()
		end
	end
	BM.setFocus(nil)
	folder:Destroy()
end

root:Destroy()
P(fails == 0 and "PASS" or "FAIL", "FightBackFx: " .. fails .. " failures")
_G.FB_LOG = table.concat(LOG, string.char(10)) -- M5 G1: studio/ scripts never return (the loader appends one); a play wrapper reads _G.FB_LOG
