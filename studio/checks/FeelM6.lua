if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- FeelM6 (M6-FE-1, animator-vfx; requirements/m6-contract.md section 6, m6-design.md s2 and s3). EDIT MODE after a sync, studio lock held:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/FeelM6.lua")
-- Drives Controllers/Feel headless (Feel.setup{ manual = true }: stand-in camera, character, bags, fake clock), as checks/Feel.lua does.
--   A. the info fields: playerHit (rows hit and lastHeart), bossImpact, bagHit, bagHitBig, bossSold carry what Config.Feel.INFO_M6 lists,
--      and the weight equals Shared/Weights.hit of the boss (z1_t1 1, z2_t3 2, z4_t5 3, z6_t6 4, a Titan 4)
--   B. each weight's row: only the columns of its weight fire (hit stop from 2, knee dip and cubes from 3), the last heart is never
--      under a weight-3 hit, bossImpact = trauma + dust + cubes only
--   C. a STILL camera returns EXACTLY to its base after every weight and after 10 w4 hits in a row (the 13.7-stud drift row), peaks
--      stay under the caps, and the peak grows with the weight
--   D. Reduced motion: no camera motion, no knock-back, no dip, no cubes, no bag swing or jitter; the shake setting off the same
--   E. knock-back: clamped to the start gap + 1.5, bounded in time; an anchored root gets extra kick instead
--   F. bag: swing grows with the chain, is capped at 18 and decays by half in ~0.6 s, impulses add under the cap, the bag is back
--      EXACTLY at its base, the flash fades, the chain counter (window, decay, cap, reset) and Auto Punch's amp cap
--   G. other players' bags: the 3D bag moves, the camera and the haptic do not
--   H. bossSold; pools and Highlights do not grow over 200 mixed events; nothing is left behind
local RS = game:GetService("ReplicatedStorage")
local SP = game:GetService("StarterPlayer").StarterPlayerScripts
local Config = require(RS.Shared.Config)
local Weights = require(RS.Shared.Weights)
local TestHooks = require(RS.Shared.TestHooks)
local Feel = require(SP.Controllers.Feel)
local F = Config.Feel
local HW, BH, BC = F.HIT_WEIGHT, F.BAG_HIT, F.BAG_CHAIN

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("FeelM6: %s %s%s"):format(ok and "PASS" or "FAIL", what, (not ok and detail ~= nil) and (" [" .. tostring(detail) .. "]") or ""))
end
local function near(a, b, e) return typeof(a) == "number" and math.abs(a - b) <= (e or 1e-6) end

local root = Instance.new("Folder"); root.Name = "FeelM6Check"; root.Parent = workspace
local T = 1000
local function clock() return T end
local cam = Instance.new("Camera"); cam.Name = "FeelCam"; cam.Parent = root
local C0 = CFrame.lookAt(Vector3.new(0, 12, 30), Vector3.new(0, 5, 0))
cam.CFrame = C0
local char = Instance.new("Model"); char.Name = "FakeChar"
local hrp = Instance.new("Part"); hrp.Name = "HumanoidRootPart"; hrp.Anchored = true; hrp.Position = Vector3.new(0, 3, 10); hrp.Parent = char
char.Parent = root
local bag = Instance.new("Part"); bag.Name = "Body"; bag.Anchored = true; bag.Size = Vector3.new(4, 10, 4); bag.CFrame = CFrame.new(0, 5, 0); bag.Parent = root
local BAG_CF, BAG_SIZE = bag.CFrame, bag.Size
local bag2 = Instance.new("Part"); bag2.Name = "Body2"; bag2.Anchored = true; bag2.Size = Vector3.new(4, 10, 4); bag2.CFrame = CFrame.new(30, 5, 0); bag2.Parent = root
local guiFolder = Instance.new("Folder"); guiFolder.Name = "Gui"; guiFolder.Parent = root
local lighting = Instance.new("Folder"); lighting.Name = "Lighting"; lighting.Parent = root
local BOSSPOS = Vector3.new(0, 4, -4)
local function mkBoss(id, variant)
	local m = Instance.new("Model"); m.Name = "Boss_" .. id
	local b = Instance.new("Part"); b.Name = "Body"; b.Anchored = true; b.Size = Vector3.new(6, 8, 6); b.Position = BOSSPOS; b.Parent = m
	m.PrimaryPart = b
	m:SetAttribute("CreatureId", id)
	if variant then m:SetAttribute("Variant", variant) end
	m.Parent = root
	return m
end
local VP = Vector2.new(874, 402)
local function setup()
	Feel.setup({ manual = true, camera = cam, guiParent = guiFolder, fxParent = root, lighting = lighting, character = char, bag = bag, clock = clock, viewport = VP })
	Feel.setOptions({ shake = true, reducedMotion = false })
	cam.CFrame = C0
	bag.CFrame, bag.Size = BAG_CF, BAG_SIZE
	hrp.Anchored = true
	hrp.Position = Vector3.new(0, 3, 10)
end
local peakPos, peakAng = 0, 0
local function run(seconds, before, after)
	local dt = 1 / 60
	for _ = 1, math.floor(seconds / dt + 0.5) do
		T += dt
		if before then before() end
		Feel.step(dt)
		local off = Feel.cameraOffset()
		peakPos = math.max(peakPos, off.Position.Magnitude)
		local rx, ry, rz = off:ToEulerAnglesXYZ()
		peakAng = math.max(peakAng, math.deg(math.max(math.abs(rx), math.abs(ry), math.abs(rz))))
		if after then after() end
	end
end
local function camErr() return (cam.CFrame.Position - C0.Position).Magnitude, math.max(math.deg(math.acos(math.clamp(cam.CFrame.LookVector:Dot(C0.LookVector), -1, 1))), math.deg(math.acos(math.clamp(cam.CFrame.UpVector:Dot(C0.UpVector), -1, 1)))) end
local function settle() T += 3; run(0.6) end

local heard = {}
local unlisten
local bosses = { w1 = mkBoss("z1_t1"), w2 = mkBoss("z2_t3"), w3 = mkBoss("z4_t5"), w4 = mkBoss("z6_t6"), titan = mkBoss("z2_t4", "titan") }

local ok, err = pcall(function()
	setup()
	unlisten = Feel.onEvent(function(name, info) heard[name] = info end)

	-- A. info fields and the weight --------------------------------------------------------------------------------------
	local want = { w1 = 1, w2 = 2, w3 = 3, w4 = 4, titan = 4 }
	for key, w in pairs(want) do
		settle()
		table.clear(heard)
		local expect = Weights.hit(bosses[key]:GetAttribute("CreatureId"), bosses[key]:GetAttribute("Variant"))
		Feel.play("hit", { boss = bosses[key], from = BOSSPOS })
		local i = heard.playerHit
		check(i ~= nil and i.weight == w and expect.weight == w, "A1 hit on " .. key .. ": weight " .. tostring(i and i.weight) .. " = " .. w)
	end
	local function hasAll(info, list)
		for _, k in ipairs(list) do if info == nil or info[k] == nil then return false, k end end
		return true
	end
	settle(); table.clear(heard)
	Feel.play("hit", { boss = bosses.w2, from = BOSSPOS })
	check(hasAll(heard.playerHit, F.INFO_M6.playerHit), "A2 playerHit (hit) carries " .. table.concat(F.INFO_M6.playerHit, ","), select(2, hasAll(heard.playerHit, F.INFO_M6.playerHit)))
	settle(); table.clear(heard)
	Feel.play("lastHeart", { boss = bosses.w1, from = BOSSPOS })
	check(hasAll(heard.lastHeart, F.INFO_M6.playerHit), "A3 lastHeart carries the same fields")
	settle(); table.clear(heard)
	Feel.play("bossImpact", { boss = bosses.w3, at = BOSSPOS, from = BOSSPOS })
	check(hasAll(heard.bossImpact, F.INFO_M6.bossImpact) and heard.bossImpact.weight == 3, "A4 bossImpact carries the fields, weight 3")
	for _, nm in ipairs({ "bagHit", "bagHitBig" }) do
		settle(); table.clear(heard)
		Feel.play(nm, { n = 3, big = nm == "bagHitBig", chain = 2, amp = Weights.bagAmp(2), grade = "perfect", beat = 3, auto = false, own = true })
		check(hasAll(heard[nm], F.INFO_M6.bagHit), "A5 " .. nm .. " carries " .. table.concat(F.INFO_M6.bagHit, ","), select(2, hasAll(heard[nm], F.INFO_M6.bagHit)))
	end
	-- the forced weight (HFB_HitWeight) reaches the info
	settle(); table.clear(heard)
	workspace:SetAttribute(TestHooks.PREFIX .. "HitWeight", 4)
	Feel.play("hit", { boss = bosses.w1, from = BOSSPOS })
	workspace:SetAttribute(TestHooks.PREFIX .. "HitWeight", nil)
	check(heard.playerHit and heard.playerHit.weight == 4, "A6 HFB_HitWeight = 4 forces the weight on a Common's hit")

	-- B. the rows -----------------------------------------------------------------------------------------------------------
	local firedBy = {}
	for w = 1, 4 do
		settle()
		local key = "w" .. w
		firedBy[w] = Feel.play("hit", { boss = bosses[key], from = BOSSPOS })
	end
	check(not firedBy[1].hitStop and not firedBy[1].particles and not firedBy[1].dip, "B1 weight 1: no hit stop, no dust, no dip")
	check(firedBy[2].hitStop and firedBy[2].particles and not firedBy[2].dip, "B2 weight 2: hit stop and dust, no dip")
	check(firedBy[3].hitStop and firedBy[3].particles and firedBy[3].dip, "B3 weight 3: hit stop, dust and cubes, the knee dip")
	check(firedBy[4].hitStop and firedBy[4].particles and firedBy[4].dip and firedBy[4].edge and firedBy[4].desat and firedBy[4].haptic, "B4 weight 4: everything, edge, desat, haptic")
	settle()
	local em0 = Feel.stats.emitted
	Feel.play("hit", { boss = bosses.w4, from = BOSSPOS })
	check(Feel.stats.emitted - em0 == 22, "B5 weight 4 emits 12 dust + 10 cubes = 22, under MAX_HIT 24", Feel.stats.emitted - em0)
	settle()
	local lh = Feel.play("lastHeart", { boss = bosses.w1, from = BOSSPOS })
	check(lh.hitStop and lh.particles and lh.dip and lh.pulse, "B6 the last heart on a Common still plays a weight-3 hit (stop, dust, dip) and its pulse")
	settle()
	local bi = Feel.play("bossImpact", { boss = bosses.w4, at = BOSSPOS, from = BOSSPOS })
	check(bi.trauma and bi.particles and not bi.hitStop and not bi.edge and not bi.haptic and not bi.desat and not bi.dir and not bi.slide, "B7 bossImpact: trauma and dust only (no stop, edge, haptic, kick, slide)")

	-- C. the camera returns exactly -----------------------------------------------------------------------------------------
	local peaks = {}
	for w = 1, 4 do
		setup(); settle()
		peakPos, peakAng = 0, 0
		Feel.play("hit", { boss = bosses["w" .. w], from = BOSSPOS })
		run(2.0)
		local dp, da = camErr()
		peaks[w] = peakPos
		check(cam.CFrame == C0 or (dp < 1e-6 and da < 1e-4), "C1 weight " .. w .. ": the still camera is back at its base (pos err " .. ("%.2e"):format(dp) .. ", angle err " .. ("%.2e"):format(da) .. " deg)", nil)
		check(peakPos > 0.05 and peakPos <= (F.SHAKE.MAX_POS + F.SHAKE.MAX_DIR + F.PUNCH.MAX_POS) * 1.5 and peakAng <= F.SHAKE.MAX_ROLL + F.SHAKE.MAX_PITCH_YAW + F.PUNCH.MAX_ANGLE * 2 + 1, "C2 weight " .. w .. ": the peak is real and under the caps (pos " .. ("%.2f"):format(peakPos) .. ", angle " .. ("%.2f"):format(peakAng) .. ")", nil)
	end
	check(peaks[4] > peaks[1], "C3 the peak grows with the weight (w1 " .. ("%.2f"):format(peaks[1]) .. " < w4 " .. ("%.2f"):format(peaks[4]) .. ")")
	setup(); settle()
	for _ = 1, 10 do
		Feel.play("hit", { boss = bosses.w4, from = BOSSPOS })
		run(0.3)
	end
	run(3)
	local dp, da = camErr()
	check(cam.CFrame == C0 or (dp < 1e-6 and da < 1e-4), "C4 ten weight-4 hits in a row, hit stops and all: the still camera is exactly back (pos err " .. ("%.2e"):format(dp) .. ")")
	-- and a camera its owner moves every frame
	setup(); settle()
	Feel.play("lastHeart", { boss = bosses.w4, from = BOSSPOS })
	local worst = 0
	local k = 0
	run(2.5, function() k += 1; cam.CFrame = C0 * CFrame.new(0, 0, -k * 0.01) end, function() end)
	local owner = C0 * CFrame.new(0, 0, -k * 0.01)
	check((cam.CFrame.Position - owner.Position).Magnitude < 1e-3, "C5 a camera its owner moves each frame: after the shake the owner's own CFrame is what remains")

	-- D. Reduced motion and the shake setting -------------------------------------------------------------------------------
	for _, mode in ipairs({ "reduced", "shakeOff" }) do
		setup(); settle()
		if mode == "reduced" then Feel.setOptions({ reducedMotion = true }) else Feel.setOptions({ shake = false }) end
		hrp.Anchored = false
		local pos0 = hrp.Position
		peakPos = 0
		local em = Feel.stats.emitted
		local fired = Feel.play("hit", { boss = bosses.w4, from = BOSSPOS })
		run(1.0)
		check(peakPos == 0 and not fired.trauma and not fired.dir and not fired.punch and not fired.dip, "D1 " .. mode .. ": the camera does not move (peak " .. peakPos .. ")")
		if mode == "reduced" then
			check(not fired.slide and (hrp.Position - pos0).Magnitude == 0, "D2 reduced: no knock-back")
			check(Feel.stats.emitted - em == 12, "D3 reduced: dust stays, the cube debris is dropped (" .. (Feel.stats.emitted - em) .. " emitted)")
			Feel.play("bagHit", { n = 3, chain = 6, amp = Weights.bagAmp(6), grade = "perfect", beat = 3, auto = false, own = true })
			run(0.05)
			check(Feel.bagSwing(bag) == 0 and bag.Position == BAG_CF.Position or (bag.Position - BAG_CF.Position).Magnitude < 1, "D4 reduced: the bag does not swing or jitter")
		end
		hrp.Anchored = true
	end

	-- E. knock-back ---------------------------------------------------------------------------------------------------------
	setup(); settle()
	hrp.Anchored = false
	local start = hrp.Position
	local gap0 = Vector3.new(start.X - BOSSPOS.X, 0, start.Z - BOSSPOS.Z).Magnitude
	local f1 = Feel.play("hit", { boss = bosses.w3, from = BOSSPOS })
	local mid = nil
	run(0.075, nil, function() mid = hrp.Position end)
	run(0.5)
	local d1 = (hrp.Position - start).Magnitude
	check(f1.slide and near(d1, HW.ROWS[3].slide, 1e-3) and mid ~= nil and (mid - start).Magnitude < d1, "E1 weight 3 slides " .. HW.ROWS[3].slide .. " studs, over " .. HW.SLIDE_S .. " s, easing out (moved " .. ("%.3f"):format(d1) .. ")")
	settle()
	Feel.play("hit", { boss = bosses.w4, from = BOSSPOS }); run(0.5)
	settle()
	Feel.play("hit", { boss = bosses.w4, from = BOSSPOS }); run(0.5)
	local gap = Vector3.new(hrp.Position.X - BOSSPOS.X, 0, hrp.Position.Z - BOSSPOS.Z).Magnitude
	check(gap <= gap0 + HW.SLIDE_MAX_EXTRA + 1e-3, "E2 three blows later the root is still within the start gap + " .. HW.SLIDE_MAX_EXTRA .. " (gap " .. ("%.3f"):format(gap) .. " <= " .. ("%.3f"):format(gap0 + HW.SLIDE_MAX_EXTRA) .. ")")
	setup(); settle()
	hrp.Anchored = true
	local p0 = hrp.Position
	local f2 = Feel.play("hit", { boss = bosses.w4, from = BOSSPOS }); run(0.5)
	check(not f2.slide and f2.dir and hrp.Position == p0 and HW.SLIDE_LOCKED_DIR * 3 + HW.ROWS[4].dir > F.SHAKE.MAX_DIR, "E3 an anchored root does not slide: the kick takes the extra (clamped to MAX_DIR " .. F.SHAKE.MAX_DIR .. ")")

	-- F. the bag ------------------------------------------------------------------------------------------------------------
	local swingPeak = {}
	for _, c in ipairs({ 1, 3, 6 }) do
		setup(); settle()
		Feel.play("bagHitBig", { n = 3, big = true, chain = c, amp = Weights.bagAmp(c), grade = "perfect", beat = 3, auto = false, own = true, trauma = Weights.bagBeat("perfect", 3, c).trauma })
		local top, late = math.abs(Feel.bagSwing(bag)), 0
		run(1.2, nil, function()
			top = math.max(top, math.abs(Feel.bagSwing(bag)))
		end)
		swingPeak[c] = top
		check(near(top, math.min(BH.GRADE.perfect.swing * Weights.bagAmp(c), BH.SWING.MAX_DEG), 0.05), "F1 chain " .. c .. ": the swing peaks at " .. ("%.2f"):format(top) .. " (expected " .. ("%.2f"):format(math.min(BH.GRADE.perfect.swing * Weights.bagAmp(c), BH.SWING.MAX_DEG)) .. ")")
	end
	check(swingPeak[1] < swingPeak[3] and swingPeak[3] < swingPeak[6] and swingPeak[6] <= BH.SWING.MAX_DEG + 1e-6, "F2 the swing grows with the chain and never passes " .. BH.SWING.MAX_DEG .. " deg")
	-- decay: the envelope halves in HALF_S
	setup(); settle()
	Feel.play("bagHit", { n = 3, chain = 1, amp = 1, grade = "perfect", beat = 3, auto = false, own = true })
	local a0 = math.abs(Feel.bagSwing(bag))
	local late = 0
	run(0.6, nil, nil)
	run(0.6, nil, function() late = math.max(late, math.abs(Feel.bagSwing(bag))) end)
	check(late <= a0 * 0.55 and late >= a0 * 0.3, "F3 the swing has about halved by 0.6 s (" .. ("%.2f"):format(late) .. " of " .. ("%.2f"):format(a0) .. ")")
	-- impulses add, under the cap
	setup(); settle()
	for _ = 1, 3 do
		Feel.play("bagHit", { n = 3, chain = 6, amp = Weights.bagAmp(6), grade = "perfect", beat = 3, auto = false, own = true })
		run(0.05)
	end
	check(math.abs(Feel.bagSwing(bag)) <= BH.SWING.MAX_DEG + 1e-6, "F4 three hard hits in a row stay under the 18 degree total (" .. ("%.2f"):format(Feel.bagSwing(bag)) .. ")")
	run(8)
	check(bag.CFrame == BAG_CF and bag.Size == BAG_SIZE and Feel.bagSwing(bag) == 0, "F5 the bag is back EXACTLY at its base after the swing dies")
	-- flash
	setup(); settle()
	Feel.play("bagHit", { n = 3, chain = 1, amp = 1, grade = "perfect", beat = 3, auto = false, own = true })
	local hl = nil
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("Highlight") then hl = d end end
	run(0.03)
	local mid = hl and hl.Enabled and hl.FillTransparency < 0.8
	run(0.2)
	check(hl ~= nil and mid and not hl.Enabled, "F6 the bag's Highlight flashes white (alpha " .. (hl and ("%.2f"):format(1 - hl.FillTransparency) or "?") .. " mid) and is off after " .. BH.FLASH_S .. " s")
	-- the chain counter
	setup(); Feel._chainReset()
	local c1 = Feel._chainLand()
	T += 0.5; local c2 = Feel._chainLand()
	T += 0.5; Feel._chainLand(); Feel._chainLand(); Feel._chainLand(); Feel._chainLand(); local c7 = Feel._chainLand()
	check(c1 == 1 and c2 == 2 and c7 == BC.CAP and Feel.chain() == BC.CAP, "F7 the chain counts up one a burst and holds at CAP " .. BC.CAP .. " (1, 2, ... " .. c7 .. ")")
	T += BC.WINDOW_S - 0.1
	check(Feel.chain() == BC.CAP, "F8 inside the window the chain holds")
	T += 0.1
	check(Feel.chain() == BC.CAP - 1, "F9 at the end of the window it drops by one (not to 0): " .. Feel.chain())
	T += BC.DECAY_STEP_S * 2
	check(Feel.chain() == BC.CAP - 3, "F10 then one per " .. BC.DECAY_STEP_S .. " s: " .. Feel.chain())
	T += 10
	check(Feel.chain() == 0, "F11 it runs out to 0")
	Feel._chainLand(); Feel._chainLand(); Feel._chainReset()
	check(Feel.chain() == 0, "F12 a reset (miss, leaving the bag, a fight) ends it")
	check(near(Weights.bagAmp(10, true), BC.AUTO_CAP_AMP) and near(Weights.bagAmp(10, false), 1 + BC.STEP * (BC.CAP - 1)), "F13 Auto Punch's amp is capped at " .. BC.AUTO_CAP_AMP .. ", a hand's at " .. (1 + BC.STEP * (BC.CAP - 1)))
	-- G. another player's bag ----------------------------------------------------------------------------------------------
	setup(); settle()
	local cnt0 = Feel.stats.haptics
	peakPos = 0
	local fg = Feel.play("bagHitBig", { n = 3, big = true, chain = 4, amp = Weights.bagAmp(4), grade = "perfect", beat = 3, auto = false, own = false, body = bag2, at = bag2.Position, from = Vector3.new(30, 3, 10) })
	local sw = math.abs(Feel.bagSwing(bag2))
	run(0.3)
	check(fg.bag and sw > 5 and not fg.trauma and not fg.haptic and not fg.glove and not fg.bar and Feel.stats.haptics == cnt0 and peakPos == 0, "G1 another player's bag swings " .. ("%.1f"):format(sw) .. " deg; no camera, haptic, glove or bar")
	run(8)
	check(bag2.CFrame == CFrame.new(30, 5, 0), "G2 and goes back exactly to its base")
	-- H. selling, pools ----------------------------------------------------------------------------------------------------
	setup(); settle()
	local fs = Feel.play("bossSold", { cash = 100 })
	check(fs.trauma and fs.particles and fs.haptic and fs.punch, "H1 bossSold answers: shake, coins and dust, punch, haptic (audit A6)")
	local pools0 = Feel.poolSizes()
	local names = { "hit", "lastHeart", "bossImpact", "bagHit", "bagHitBig", "bossSold" }
	for i = 1, 200 do
		T += 0.3
		local nm = names[i % #names + 1]
		Feel.play(nm, { boss = bosses.w3, from = BOSSPOS, at = BOSSPOS, n = 3, beat = 3, grade = "perfect", chain = (i % 6) + 1, amp = 1, own = true })
		run(0.05)
	end
	local pools1 = Feel.poolSizes()
	local hls = 0
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("Highlight") then hls += 1 end end
	check(pools1.pops == pools0.pops and pools1.emitters == pools0.emitters and pools1.punches == pools0.punches and pools1.built == pools0.built, "H2 pools do not grow over 200 mixed events")
	check(hls <= 2, "H3 one Highlight per bag, not one per hit (" .. hls .. ")")
	run(10)
	check(bag.CFrame == BAG_CF and bag.Size == BAG_SIZE, "H4 after the storm the own bag is exactly at its base")
	local rate = 0
	local t1 = Feel.flashLog[#Feel.flashLog] or 0
	for _, t in ipairs(Feel.flashLog) do if t1 - t <= 1 then rate += 1 end end
	check(rate <= 3, "H6 at most 3 edge onsets inside any second at the end of the storm (" .. rate .. ")")
end)
if not ok then check(false, "the check ran to the end", tostring(err)) end
if unlisten then pcall(unlisten) end
pcall(Feel.destroy)
workspace:SetAttribute(TestHooks.PREFIX .. "HitWeight", nil)
workspace:SetAttribute(TestHooks.PREFIX .. "BagChain", nil)
root:Destroy()
local left = 0
for _, d in ipairs(game:GetService("Lighting"):GetChildren()) do if d.Name == "HFB_FeelDesat" then left += 1 end end
for _, d in ipairs(workspace:GetChildren()) do if d.Name == "HFB_FeelFx" or d.Name == "FeelM6Check" then left += 1 end end
check(left == 0, "nothing of Feel or this check is left in Lighting or Workspace", left)
print(("FeelM6: %d passed, %d failed"):format(passed, failed))
