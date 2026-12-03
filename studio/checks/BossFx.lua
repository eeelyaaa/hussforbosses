if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F4-1: BossFx (auras and attack effects). Edit mode, after a sync; no play mode and no camera: the module is driven by
-- hand (BossFx.update / step / govern) with a camera override. Proves: aura only on the tiers the spec names; live emitter and
-- particle estimates within budget with 6 and with 20 aura bosses in range at every quality; aura off beyond the range;
-- the governor steps down under a forced slow frame time (and back up); Emit counts <= 24 a hit on a phone; pooled sets are
-- all returned after 20 plays; cleanup on boss removal leaves no instances; both skins carry the same Effects keys; no
-- light, Highlight, Beam or Trail anywhere.
-- Run: require(game.ServerStorage.DevSync:Clone()).run("checks/BossFx.lua")
local RS = game:GetService("ReplicatedStorage")
local BossFx = require(game.StarterPlayer.StarterPlayerScripts.Controllers.BossFx)
local Skin = require(RS.Shared.Skin)
local TestHooks = require(RS.Shared.TestHooks)
local Ids = require(RS.Shared.Ids)
local function P(k, s) print(k .. " " .. s) end
local function check(c, s) P(c and "PASS" or "FAIL", "BossFx: " .. s) end

-- skins ---------------------------------------------------------------------------------------------------------------
local a, b = Skin.load("brickbrawl"), Skin.load("stub")
local diff = Skin.shapeDiff(a.Effects, b.Effects, "brickbrawl.Effects", "stub.Effects")
check(#diff == 0, "both skins carry the same Effects keys" .. (if #diff > 0 then (": " .. table.concat(diff, "; ")) else ""))
for _, key in ipairs({ "square", "star", "tierFx", "creatureFx", "dust", "cash", "enrage" }) do
	check(a.Effects[key] ~= nil and b.Effects[key] ~= nil, "Effects." .. key .. " in both skins")
end
for t = 1, 6 do
	check(typeof(a.Effects.tierFx[t].main) == "Color3" and typeof(a.Effects.tierFx[t].accent) == "Color3", "brickbrawl tierFx " .. t .. " has main and accent colours")
end
for _, h in ipairs({ "FxShow", "FxQuality", "FxTexture", "FxReport" }) do
	check(TestHooks.HOOKS[h] ~= nil, "test hook " .. h .. " is listed")
end

-- fixtures -----------------------------------------------------------------------------------------------------------
local root = Instance.new("Folder"); root.Name = "BossFxCheck"; root.Parent = workspace
local function boss(id: string, pos: Vector3, H: number?)
	local m = Instance.new("Model"); m.Name = "Fake_" .. id
	local body = Instance.new("Part"); body.Name = "Body"; body.Size = Vector3.new(2, 2, 2); body.Anchored = true; body.CanCollide = false
	body.Position = pos; body.Parent = m
	local fist = body:Clone(); fist.Name = "FistR"; fist.Position = pos + Vector3.new(2, 2, 0); fist.Parent = m
	m.PrimaryPart = body
	m:SetAttribute("CreatureId", id)
	m:SetAttribute("H", H or 10)
	m.Parent = root
	assert(BossFx.add(m), "add failed for " .. id)
	return m
end
local CAM = CFrame.new(0, 5, 0) -- looks down -Z
BossFx.setCameraOverride(CAM, 70)
local function at(dist, x) return Vector3.new(x or 0, 0, -dist) end

-- 1. which tiers get an aura ---------------------------------------------------------------------------------------
BossFx.setStartLevel(3)
local ids = { "z1_t1", "z2_t2", "z3_t3", "z4_t4", "z5_t5", "z6_t6" }
local bosses = {}
for i, id in ipairs(ids) do bosses[id] = boss(id, at(30, (i - 3.5) * 6), ({ 4, 5.3, 6.8, 8.3, 10.9, 14 })[i]) end
BossFx.update()
local st = BossFx.stats()
check(st.full == 2 and st.lite == 0, "six creatures z1_t1..z6_t6 in range: aura on exactly tier 5 and 6 (full=" .. st.full .. " lite=" .. st.lite .. ")")
local fx = workspace:FindFirstChild("FxClient")
check(fx ~= nil and #fx:GetChildren() > 0, "FxClient holds the aura parts")
-- tier 4 attacks yes, tier 3 no
BossFx.notify(bosses.z3_t3, "attack", "windup")
check(BossFx.stats().attackBusy == 0, "tier 3: no attack effect")
BossFx.notify(bosses.z4_t4, "attack", "windup")
check(BossFx.stats().attackBusy == 1, "tier 4: wind-up effect plays")
BossFx.notify(bosses.z4_t4, "attack", "impact")
check(BossFx.stats().attackBusy == 2, "tier 4: impact effect plays")
check(BossFx.stats().full == 2, "tier 4: still no standing aura")

-- 2. no banned effect classes, hard squares ----------------------------------------------------------------------
local bad = 0
for _, d in ipairs(workspace.FxClient:GetDescendants()) do
	if d:IsA("Light") or d:IsA("Highlight") or d:IsA("Beam") or d:IsA("Trail") then bad += 1 end
	if d:IsA("ParticleEmitter") and d.LightEmission ~= 0 then bad += 1 end
	if d:IsA("ParticleEmitter") and d.Texture ~= (Skin.get("Effects.square") or "") then bad += 1 end
	if d:IsA("BasePart") and (d.CanCollide or d.CanQuery or d.CanTouch or not d.Anchored) then bad += 1 end
end
check(bad == 0, "no Light/Highlight/Beam/Trail; LightEmission 0; texture from the skin; parts anchored and non-colliding (bad=" .. bad .. ")")

-- 3. budgets with 6 and with 20 aura bosses in range -----------------------------------------------------------------
for _, m in pairs(bosses) do BossFx.remove(m); m:Destroy() end

-- 2b. M7.5 friction TEAM CALL M75-FR-5: Tower Neck (z7_t5) and Rumble Rex (z7_t6) draw the standing aura in their TIER's colours
-- (Effects.tierFx[5] / [6]) because their creatureFx rows carry puff only (no main / accent). One boss at a time, alone in range.
do
	local CfgFx = require(RS.Shared.Config).BossFx
	for _, row in ipairs({ { "z7_t5", 5, 10.9 }, { "z7_t6", 6, 14 } }) do
		local id, tier, H = row[1], row[2], row[3]
		local o = a.Effects.creatureFx[id]
		check(o ~= nil and o.puff ~= nil and o.main == nil and o.accent == nil, ("M75-FR-5 %s: its creatureFx row has puff and NO main / accent colour row"):format(id))
		local _, t = Ids.parseCreature(id)
		check(t == tier and t >= CfgFx.AURA_MIN_TIER, ("M75-FR-5 %s: tier %s >= AURA_MIN_TIER %s"):format(id, tostring(t), tostring(CfgFx.AURA_MIN_TIER)))
		local m = boss(id, at(30), H)
		BossFx.update()
		local stz = BossFx.stats()
		local want = a.Effects.tierFx[tier]
		local function near(c1, c2) return math.abs(c1.R - c2.R) < 0.003 and math.abs(c1.G - c2.G) < 0.003 and math.abs(c1.B - c2.B) < 0.003 end
		local pads, emOk, emN, cubeOk, cubeN = 0, true, 0, true, 0
		for _, d in ipairs(workspace.FxClient:GetChildren()) do
			if d.Name == "AuraPad" then
				pads += 1
				for _, e in ipairs(d:GetChildren()) do
					if e:IsA("ParticleEmitter") then
						emN += 1
						local kps = e.Color.Keypoints
						local first, last = kps[1].Value, kps[#kps].Value
						if not ((near(first, want.main) or near(first, want.accent)) and near(last, want.accent)) then emOk = false end
					end
				end
			elseif d.Name == "AuraCube" then
				cubeN += 1
				if not (near(d.Color, want.main) or near(d.Color, want.accent)) then cubeOk = false end
			end
		end
		check(stz.full == 1 and pads == 1, ("M75-FR-5 %s alone at 30 studs: one standing aura (full=%d pads=%d)"):format(id, stz.full, pads))
		check(emN >= 3 and emOk and cubeN > 0 and cubeOk, ("M75-FR-5 %s: the aura's %d emitters and %d cubes are tierFx[%d]'s main / accent"):format(id, emN, cubeN, tier))
		BossFx.remove(m); m:Destroy()
		BossFx.update()
	end
end
local limits = { [1] = { full = 2, particles = 40, emitters = 3, range = 70 }, [2] = { full = 4, particles = 80, emitters = 4, range = 90 }, [3] = { full = 8, particles = 160, emitters = 5, range = 120 } }
local made = {}
for i = 1, 20 do
	table.insert(made, boss(if i % 2 == 0 then "z6_t6" else "z5_t5", at(25 + (i % 5) * 3, ((i % 7) - 3) * 4), if i % 2 == 0 then 14 else 10.9))
end
for lvl = 1, 3 do
	BossFx.setStartLevel(lvl); BossFx.update()
	local s, L = BossFx.stats(), limits[lvl]
	check(s.full <= L.full and s.full > 0, ("level %d, 20 aura bosses: full %d <= %d"):format(lvl, s.full, L.full))
	check(s.particles <= L.particles + 0.5, ("level %d: estimated live particles %.1f <= %d"):format(lvl, s.particles, L.particles))
	check(s.maxEmittersOnBoss <= L.emitters, ("level %d: emitters on one boss %d <= %d"):format(lvl, s.maxEmittersOnBoss, L.emitters))
	check(s.full + s.lite <= 20, ("level %d: lite %d"):format(lvl, s.lite))
end
BossFx.setStartLevel(1); BossFx.update()
local s6 = BossFx.stats()
check(s6.lite <= 4, "phone: at most 4 lite aura bosses (" .. s6.lite .. ")")
BossFx.setLevel(0, true); BossFx.update()
-- (2026-11-28 fix of the check: the two attack sets section 1 played are still busy here, since step() has not run; this row is
-- about the aura, so it counts the aura's own parts. The attack sets are proved returned in sections 7 and 8.)
local auraLeft = 0
for _, d in ipairs(workspace.FxClient:GetChildren()) do
	if d.Name == "AuraCube" or d.Name == "AuraPad" then auraLeft += 1 end
end
check(BossFx.stats().full == 0 and BossFx.stats().lite == 0 and auraLeft == 0, "level 0: aura off, no aura part left in FxClient (" .. auraLeft .. ")")
-- six in range
for _, m in ipairs(made) do BossFx.remove(m); m:Destroy() end
made = {}
for i = 1, 6 do table.insert(made, boss(if i % 2 == 0 then "z6_t6" else "z5_t5", at(30, (i - 3.5) * 5), 12)) end
BossFx.setStartLevel(1); BossFx.update()
local s = BossFx.stats()
check(s.full == 2 and s.lite == 4 and s.particles <= 40.5 and s.maxEmittersOnBoss <= 3, ("phone, 6 bosses in range: full %d lite %d particles %.1f max emitters %d"):format(s.full, s.lite, s.particles, s.maxEmittersOnBoss))
BossFx.setStartLevel(3); BossFx.update()
s = BossFx.stats()
check(s.full == 6 and s.particles <= 160.5, ("desktop, 6 bosses in range: full %d particles %.1f"):format(s.full, s.particles))

-- 4. range ----------------------------------------------------------------------------------------------------------
for _, m in ipairs(made) do BossFx.remove(m); m:Destroy() end
made = {}
local near, far = boss("z6_t6", at(60), 14), boss("z6_t6", at(85, 3), 14)
BossFx.setStartLevel(1); BossFx.update()
check(BossFx.stats().full == 1, "phone: the boss at 60 studs has its aura, the one at 85 does not (range 70)")
BossFx.setStartLevel(3); BossFx.update()
check(BossFx.stats().full == 2, "desktop: both at 60 and 85 studs (range 120)")
BossFx.remove(far); far:Destroy()
local farther = boss("z6_t6", at(140, 3), 14)
BossFx.update()
check(BossFx.stats().full == 1, "desktop: 140 studs is beyond the range (120)")
-- behind the camera: off screen
local behind = boss("z5_t5", Vector3.new(0, 0, 40), 10)
task.wait(0.8) -- the 0.75 s off-screen grace
BossFx.update()
check(BossFx.stats().full == 1, "a boss behind the camera has no aura after the grace")
BossFx.remove(farther); farther:Destroy(); BossFx.remove(behind); behind:Destroy()
BossFx.remove(near); near:Destroy() -- 2026-11-28: was left tracked, so later rows counted its aura (13 parts, full 2, tracked 2)

-- 5. governor -------------------------------------------------------------------------------------------------------
BossFx.setStartLevel(3)
for _ = 1, 100 do BossFx.govern(1 / 20) end -- 5 s of 20 fps
check(BossFx.level() <= 2, "governor steps down under 50 ms frames (level " .. BossFx.level() .. ")")
for _ = 1, 400 do BossFx.govern(1 / 20) end
check(BossFx.level() < 2, "and keeps stepping down while the frames stay slow (level " .. BossFx.level() .. ")")
local before = BossFx.level()
for _ = 1, 900 do BossFx.govern(1 / 60) end -- 15 s of 60 fps
check(BossFx.level() > before and BossFx.level() <= 3, "governor steps back up on fast frames, never above the start level (" .. before .. " -> " .. BossFx.level() .. ")")
BossFx.setStartLevel(2)
for _ = 1, 3000 do BossFx.govern(1 / 60) end
check(BossFx.level() == 2, "never above the start level (2)")
BossFx.setLevel(3, true)
for _ = 1, 200 do BossFx.govern(1 / 10) end
check(BossFx.level() == 3, "a pinned level (HFB_FxQuality) stops the governor")
BossFx.setStartLevel(3)

-- 6. Emit counts ----------------------------------------------------------------------------------------------------
local worst = 0
for _, kind in ipairs({ "windup", "impact", "lastHeart", "enrage" }) do
	for tier = 4, 6 do
		for lvl = 0, 1 do
			worst = math.max(worst, BossFx.counts(kind, tier, lvl)._total)
		end
	end
end
check(worst <= 24, "phone: no hit, wind-up, last heart or enrage burst passes 24 particles (worst " .. worst .. ")")
local dworst = 0
for tier = 4, 6 do for lvl = 0, 1 do dworst = math.max(dworst, BossFx.counts("defeat", tier, lvl)._total) end end
check(dworst <= 60, "phone: a defeat celebration stays at or under 60 (worst " .. dworst .. ")")
check(BossFx.counts("impact", 6, 3)._total > BossFx.counts("impact", 4, 3)._total and BossFx.counts("impact", 6, 1)._total <= 24, "counts grow with tier on desktop and stay under the phone cap")

-- 7. pooled sets are all returned after 20 plays -------------------------------------------------------------------
local fighter = boss("z6_t6", at(30), 14)
BossFx.update()
for i = 1, 20 do
	BossFx.notify(fighter, "attack", "windup")
	BossFx.notify(fighter, "attack", "impact", { strike = "FistR" })
end
BossFx.notify(fighter, "lastHeart", "impact")
BossFx.notify(fighter, "enrageRoar", "start")
local s7 = BossFx.stats()
check(s7.attackSetsMade <= 16 and s7.attackBusy <= 16, ("40 plays reuse at most 16 sets (made %d, busy %d)"):format(s7.attackSetsMade, s7.attackBusy))
task.wait(1.6)
BossFx.step(0.016)
s7 = BossFx.stats()
check(s7.attackBusy == 0, "all attack sets are returned to the pool after the effects end (busy " .. s7.attackBusy .. ")")
local madeBefore = s7.attackSetsMade
for _ = 1, 10 do BossFx.notify(fighter, "attack", "impact") task.wait(0.05) end
check(BossFx.stats().attackSetsMade == madeBefore, "later plays make no new sets")
BossFx.setHealth(fighter, 25, 100)
check(BossFx.stats().tracked == 1, "setHealth at 25% runs without error")

-- 7b. the cash cheer (any tier) uses a pooled set and returns it (first let the ten impacts above end: they hold sets 1.4 s)
task.wait(1.5); BossFx.step(0.016)
check(BossFx.stats().attackBusy == 0, "the ten later impacts returned their sets")
local placed = boss("z2_t2", at(20), 5.3)
BossFx.notify(placed, "cheer", "start")
check(BossFx.stats().attackBusy == 1, "cheer: a placed tier 2 boss throws cash cubes from a pooled set")
task.wait(0.8); BossFx.step(0.016)
check(BossFx.stats().attackBusy == 0, "cheer: set returned")

-- 7c. tier 1 to 3 strike cubes (the pack's 3 or 4, nothing else) and the footfall dust (tier >= 4, 50 studs, phone every second step)
do
	local sc = BossFx.smallCounts
	local s0 = sc.strike
	BossFx.notify(placed, "attack", "impact", { strike = "FistR" })
	check(sc.strike - s0 == 4 and BossFx.stats().attackBusy == 0, ("tier 2 impact, desktop: %d strike cubes (want 4), no attack set used"):format(sc.strike - s0))
	BossFx.setStartLevel(1)
	s0 = sc.strike
	BossFx.notify(placed, "lastHeart", "impact", { strike = "FistR" })
	check(sc.strike - s0 == 3, ("tier 2 last heart, phone: %d strike cubes (want 3)"):format(sc.strike - s0))
	BossFx.setLevel(0, true)
	s0 = sc.strike
	BossFx.notify(placed, "attack", "impact")
	check(sc.strike - s0 == 0, "level 0: no strike cubes")
	BossFx.setStartLevel(3)
	local d0 = sc.dust
	BossFx.notify(placed, "walk", "step")
	check(sc.dust - d0 == 0, "tier 2 walking: no footfall dust")
	local walker = boss("z4_t4", at(30), 8.3)
	d0 = sc.dust
	for _ = 1, 4 do BossFx.notify(walker, "walk", "step") end
	check(sc.dust - d0 == 8, ("tier 4 at 30 studs, desktop: 4 steps -> %d dust (want 8)"):format(sc.dust - d0))
	BossFx.setStartLevel(1)
	d0 = sc.dust
	for _ = 1, 4 do BossFx.notify(walker, "walk", "step") end
	check(sc.dust - d0 == 4, ("phone: every second step -> %d dust (want 4)"):format(sc.dust - d0))
	BossFx.setStartLevel(3)
	walker:PivotTo(CFrame.new(at(60)))
	d0 = sc.dust
	BossFx.notify(walker, "walk", "step")
	check(sc.dust - d0 == 0, "a walker 60 studs out (range 50): no dust")
	local hasSmall = workspace.FxClient:FindFirstChild("FxDust") ~= nil and workspace.FxClient:FindFirstChild("FxStrike") ~= nil
	task.wait(0.7); BossFx.step(0.016)
	check(hasSmall and workspace.FxClient:FindFirstChild("FxDust") == nil and workspace.FxClient:FindFirstChild("FxStrike") == nil, "dust and strike emitters sit in FxClient only while their particles live")
	BossFx.remove(walker); walker:Destroy()
end
BossFx.remove(placed); placed:Destroy()

-- 8. cleanup ----------------------------------------------------------------------------------------------------------
BossFx.notify(fighter, "defeat", "start")
task.wait(0.5); BossFx.step(0.016)
task.wait(0.7); BossFx.step(0.016)
BossFx.remove(fighter); fighter:Destroy()
task.wait(1.6); BossFx.step(0.016)
local s8 = BossFx.stats()
check(s8.tracked == 0 and s8.parts == 0 and #workspace.FxClient:GetChildren() == 0, ("boss removed: no tracked boss, no part left in FxClient (parts %d)"):format(s8.parts))
-- removal by the boss model leaving the world
local gone = boss("z5_t5", at(30), 10)
BossFx.setStartLevel(3); BossFx.update()
check(BossFx.stats().full == 1, "a fresh aura boss is tracked")
gone.Parent = nil
task.wait(0.1)
check(BossFx.stats().tracked == 0 and #workspace.FxClient:GetChildren() == 0, "a boss removed from the world is untracked and its aura released")
gone:Destroy()

-- 9. the Titan (M4-F10-3): variant look, priority in the budget, arrival, tint, placed Titan, cleanup ---------------------------------
do
	check(typeof(a.Effects.titan.main) == "Color3" and typeof(a.Effects.titan.accent) == "Color3" and typeof(a.Effects.titan.tint) == "Color3"
		and b.Effects.titan ~= nil and b.Effects.titan.tint ~= nil, "Effects.titan (main, accent, tint) in both skins")
	local T = BossFx.CFG.TITAN
	local function titanBoss(id, pos, H, roam)
		local m = boss(id, pos, H)
		if roam ~= false then m:SetAttribute("RoamerId", "z4_roam1") end
		BossFx.setVariant(m, "titan")
		return m
	end
	local function auraCubes() local n = 0 for _, d in ipairs(workspace.FxClient:GetChildren()) do if d.Name == "AuraCube" then n += 1 end end return n end
	local function beamParts() local n = 0 for _, d in ipairs(workspace.FxClient:GetChildren()) do if d.Name == "TitanBeam" then n += 1 end end return n end
	BossFx.setStartLevel(3); BossFx.update()
	-- a tier 4 creature has no aura; the same creature as a Titan has the strongest one
	local plain = boss("z4_t4", at(30), 8.3)
	BossFx.update()
	check(BossFx.stats().full == 0 and BossFx.stats().titans == 0, "a plain z4_t4 has no standing aura")
	local tint0 = plain.Body.Color
	plain:SetAttribute("RoamerId", "z4_roam1")
	BossFx.setVariant(plain, "titan")
	BossFx.update()
	local st = BossFx.stats()
	check(st.titans == 1 and st.titansFull == 1 and st.full == 1, "Variant=titan on a z4_t4: full aura (titans " .. st.titans .. ", full " .. st.full .. ")")
	check(auraCubes() == T.CUBES, ("roaming Titan: %d orbiting cubes (want %d)"):format(auraCubes(), T.CUBES))
	check(plain.Body.Color ~= tint0, "tint: the Titan's parts moved toward the Titan colour")
	local titanEst = st.particles
	-- stronger than tier 6
	BossFx.remove(plain)
	plain:SetAttribute("Variant", nil)
	check(plain.Body.Color == tint0, "tint: the original colour is back after remove")
	plain:Destroy()
	local z6 = boss("z6_t6", at(30), 14); BossFx.update()
	local z6Est, z6Cubes = BossFx.stats().particles, auraCubes()
	check(titanEst > z6Est and T.CUBES > z6Cubes, ("Titan aura stronger than tier 6: particles %.1f > %.1f, cubes %d > %d"):format(titanEst, z6Est, T.CUBES, z6Cubes))
	BossFx.remove(z6); z6:Destroy()
	-- priority on a phone: 4 nearer tier 6 bosses, the Titan farther out still has one of the 2 full places
	BossFx.setStartLevel(1)
	local crowd = {}
	for i = 1, 4 do table.insert(crowd, boss("z6_t6", at(20 + i, (i - 2.5) * 4), 14)) end
	local tt = titanBoss("z4_t4", at(60, 2), 8.3)
	BossFx.update()
	st = BossFx.stats()
	check(st.titansFull == 1 and st.full <= 2, ("phone: the Titan takes a full-aura place before nearer tier 6 bosses (titansFull %d, full %d <= 2)"):format(st.titansFull, st.full))
	check(st.particles <= 40.5 and st.maxEmittersOnBoss <= 3, ("phone with a Titan: particles %.1f <= 40, emitters on one boss %d <= 3"):format(st.particles, st.maxEmittersOnBoss))
	-- range: 85 studs is past a normal boss's phone range (70) and inside a roaming Titan's (70 x RANGE_MULT)
	BossFx.remove(tt); tt:Destroy()
	for _, m in ipairs(crowd) do BossFx.remove(m); m:Destroy() end
	local tfar, nfar = titanBoss("z5_t5", at(85, 4), 10.9), boss("z5_t5", at(85, -4), 10.9)
	BossFx.update()
	check(BossFx.stats().titansFull == 1 and BossFx.stats().full == 1, "phone, 85 studs: the Titan has its aura, the ordinary boss does not")
	BossFx.remove(tfar); tfar:Destroy(); BossFx.remove(nfar); nfar:Destroy()
	-- a Titan on a base pad (no RoamerId): modest
	BossFx.setStartLevel(3)
	local pad = titanBoss("z5_t5", at(25), 10.9, false)
	BossFx.update()
	st = BossFx.stats()
	check(auraCubes() == T.PLACED_CUBES and st.maxEmittersOnBoss == 1, ("placed Titan: %d cubes (want %d), ring only (emitters %d)"):format(auraCubes(), T.PLACED_CUBES, st.maxEmittersOnBoss))
	BossFx.remove(pad); pad:Destroy()
	-- counts
	check(BossFx.counts("defeat", 6, 3, true)._total > BossFx.counts("defeat", 6, 3)._total, "Titan defeat burst is bigger than tier 6's")
	check(BossFx.counts("defeat", 6, 1, true)._total <= 60 and BossFx.counts("impact", 6, 1, true)._total <= 24, "phone: Titan defeat <= 60, Titan hit <= 24")
	-- arrival
	for lvl = 0, 3 do
		BossFx.setStartLevel(math.max(lvl, 1)); BossFx.setLevel(lvl, true)
		local m = titanBoss("z6_t6", at(40), 14)
		BossFx.step(0.016)
		local ok = BossFx.arrive(m)
		check(ok == true and BossFx.stats().attackBusy == 1, ("level %d: arrival plays (one pooled set busy)"):format(lvl))
		local lc = BossFx.lastCounts
		if lvl <= 1 then check(lc.shock + lc.shock2 + lc.rise <= 60, ("level %d: arrival particles %d <= 60"):format(lvl, lc.shock + lc.shock2 + lc.rise)) end
		check(beamParts() == 0, "the beam has not started drawing before the first step")
		task.wait(0.4); BossFx.step(0.016)
		local want = T.ARRIVE.beamBlocks[lvl]
		check(beamParts() == want, ("level %d: sky beam of %d stacked Neon blocks (got %d)"):format(lvl, want, beamParts()))
		task.wait(1.2); BossFx.step(0.016)
		check(beamParts() == 0 and BossFx.stats().attackBusy == 0, ("level %d: after 1.6 s the beam and the set are gone"):format(lvl))
		BossFx.remove(m); m:Destroy()
	end
	BossFx.setStartLevel(3)
	-- a titanHere announcement arms the arrival for the next drawn Titan (the test seam: HFB_FxShow titanArrive does the same call)
	BossFx.arrivals = 0
	local m2 = titanBoss("z6_t6", at(40), 14)
	BossFx.show("z6_t6:titanArrive")
	check(BossFx.arrivals == 1, "HFB_FxShow z6_t6:titanArrive plays one arrival")
	BossFx.remove(m2); m2:Destroy()
	task.wait(1.6); BossFx.step(0.016)
	check(#workspace.FxClient:GetChildren() == 0 and BossFx.stats().tracked == 0, "Titan removed and its effects ended: FxClient empty")
end
BossFx.destroy()
check(workspace:FindFirstChild("FxClient") == nil, "destroy() leaves no FxClient folder")
BossFx.setCameraOverride(nil)
BossFx.setStartLevel(3)
root:Destroy()
TestHooks.clearAll()
P("INFO", "BossFx check done")
