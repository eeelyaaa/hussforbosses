if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3 Feel layer check (animator-vfx; team/requirements/m3-feel.md). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/Feel.lua")
-- Drives Controllers/Feel headless (Feel.setup{ manual = true } on a stand-in camera, character, bag and gui, a fake clock)
-- and proves: every event in Config.Feel.EVENTS fires exactly the feedback its row names, once; the camera returns to rest
-- within tolerance (a still camera and a camera its owner moves every frame); shake off and reduced motion; pools do not
-- grow over 200 events; overlay onsets stay under 3 a second; hit stop never shifts the hold bar (measured on Ui/HussBar);
-- the edge gui draws under the HUD and the boss card stays clear of the Huss button and the bar on a phone. Removes all it built.
local RS = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local SP = game:GetService("StarterPlayer").StarterPlayerScripts
local Config = require(RS.Shared.Config)
local Skin = require(RS.Shared.Skin)
local TestHooks = require(RS.Shared.TestHooks)
local Feel = require(SP.Controllers.Feel)
local HussBar = require(SP.Ui.HussBar)
local F = Config.Feel

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("Feel: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail and (" [" .. tostring(detail) .. "]") or ""))
end

-- skins and hooks -----------------------------------------------------------------------------------------------------
local a, b = Skin.load("brickbrawl"), Skin.load("stub")
local diff = Skin.shapeDiff(a.Effects, b.Effects, "brickbrawl.Effects", "stub.Effects")
check(#diff == 0, "both skins carry the same Effects keys (feel row included)", #diff > 0 and table.concat(diff, "; ") or nil)
local allColours = true
for _, k in ipairs({ "hit", "warn", "perfect", "ink", "white", "damage", "shard", "dust", "coin", "pet" }) do
	if typeof(a.Effects.feel and a.Effects.feel[k]) ~= "Color3" or typeof(b.Effects.feel and b.Effects.feel[k]) ~= "Color3" then
		allColours = false
		print("Feel: missing colour Effects.feel." .. k)
	end
end
check(allColours, "Effects.feel has every colour Feel reads, in both skins")
check(TestHooks.HOOKS.FeelShow ~= nil and TestHooks.HOOKS.FeelOptions ~= nil, "test hooks FeelShow and FeelOptions are listed")

-- fixtures -------------------------------------------------------------------------------------------------------------
local root = Instance.new("Folder")
root.Name = "FeelCheck"
root.Parent = workspace
local T = 1000
local function clock() return T end
local cam = Instance.new("Camera")
cam.Name = "FeelCam"
cam.Parent = root
local C0 = CFrame.lookAt(Vector3.new(0, 12, 30), Vector3.new(0, 5, 0))
cam.CFrame = C0
local char = Instance.new("Model")
char.Name = "FakeChar"
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"; hrp.Anchored = true; hrp.Position = Vector3.new(0, 3, 10); hrp.Parent = char
local gl = Instance.new("Model"); gl.Name = "HFB_Gloves"; gl.Parent = char
local gloveParts = {}
for _, side in ipairs({ "L", "R" }) do
	local m = Instance.new("Model"); m.Name = "Glove" .. side; m.Parent = gl
	local p = Instance.new("Part"); p.Name = "Mesh"; p.Size = Vector3.new(1, 1, 1.2); p.Massless = true; p.Anchored = true; p.Parent = m
	gloveParts[side] = p
end
char.Parent = root
local bag = Instance.new("Part")
bag.Name = "Body"; bag.Anchored = true; bag.Size = Vector3.new(4, 10, 4); bag.CFrame = CFrame.new(0, 5, 0); bag.Parent = root
local BAG_CF, BAG_SIZE = bag.CFrame, bag.Size
local guiFolder = Instance.new("Folder"); guiFolder.Name = "Gui"; guiFolder.Parent = root
local lighting = Instance.new("Folder"); lighting.Name = "Lighting"; lighting.Parent = root
local boss = Instance.new("Model"); boss.Name = "FakeBoss"
local bb = Instance.new("Part"); bb.Name = "Body"; bb.Anchored = true; bb.Size = Vector3.new(6, 8, 6); bb.Position = Vector3.new(0, 4, -4); bb.Parent = boss
boss.PrimaryPart = bb
boss:SetAttribute("H", 8); boss:SetAttribute("CreatureId", "z2_t3")
boss.Parent = root
local VP = Vector2.new(874, 402)

local function setup()
	Feel.setup({ manual = true, camera = cam, guiParent = guiFolder, fxParent = root, lighting = lighting, character = char, bag = bag, clock = clock, viewport = VP })
	Feel.setOptions({ shake = true, reducedMotion = false })
end
local function run(seconds, dt, before)
	dt = dt or 1 / 60
	local n = math.floor(seconds / dt + 0.5)
	for _ = 1, n do
		T += dt
		if before then before() end
		Feel.step(dt)
	end
end
local function posErr(x, y) return (x.Position - y.Position).Magnitude end
local function angErr(x, y)
	local d = math.clamp(x.LookVector:Dot(y.LookVector), -1, 1)
	local u = math.clamp(x.UpVector:Dot(y.UpVector), -1, 1)
	return math.max(math.deg(math.acos(d)), math.deg(math.acos(u)))
end

local ok, err = pcall(function()
	setup()
	local S0 = Feel.poolSizes()
	check(S0.pops == F.POPS.POOL and S0.shards == F.POPS.SHARD_POOL and S0.emitters == 3, "pools built once: pops " .. S0.pops .. ", shards " .. S0.shards .. ", emitters " .. S0.emitters)
	local edgeGui = guiFolder:FindFirstChild("HFB_Feel")
	check(edgeGui and edgeGui.DisplayOrder < 1, "the edge gui draws UNDER the HUD (DisplayOrder " .. tostring(edgeGui and edgeGui.DisplayOrder) .. " < Hud's 1)")

	-- 1. every event fires its feedback once ----------------------------------------------------------------------------
	local CH = { trauma = "trauma", dir = "dir", punch = "punch", hitStop = "hitStop", slowmo = "slowmo", edge = "edge", pulse = "pulse",
		desat = "desat", haptic = "haptic", dust = "particles", coins = "particles", confetti = "particles", bar = "bar", glove = "glove", card = "card", shakeButton = "button" }
	local names = {}
	for name in pairs(F.EVENTS) do table.insert(names, name) end
	table.sort(names)
	-- a stand-in hold bar for the bar flash
	local holder = Instance.new("ScreenGui"); holder.Name = "BarHolder"; holder.Parent = guiFolder
	local hf = Instance.new("Frame"); hf.Size = UDim2.fromOffset(200, 200); hf.Parent = holder
	HussBar.build(hf)
	local btn = Instance.new("TextButton"); btn.Size = UDim2.fromOffset(80, 40); btn.Parent = holder
	for _, name in ipairs(names) do
		local row = F.EVENTS[name]
		T += 2; run(0.6) -- every gap passes, everything settles
		if name == "refusal" then Feel._setLastPress(btn) end
		local before = Feel.counts[name] or 0
		local flashes = Feel.stats.flashStarts
		-- M6-G1 (FE-1's patch): the weighted events play their weight row; pin weight 1 (= the base row's values) so the row compare holds
		local info = { boss = boss, at = bb.Position, from = bb.Position, creatureId = "z2_t3", n = 3 }
		if name == "hit" or name == "playerHit" or name == "bossImpact" then info.weight = 1 end
		local fired = Feel.play(name, info)
		local want, got, miss = {}, {}, {}
		for key in pairs(row) do
			local ch = CH[key]
			if ch then want[ch] = true end
		end
		if name == "bagHit" or name == "bagHitBig" then want.bag = true end
		for ch in pairs(want) do
			if not fired[ch] then table.insert(miss, ch) end
		end
		if name ~= "lastHeart" then -- M6-G1: lastHeart deliberately plays a weight-3 row (extra channels by design); missing channels still count
			for ch, v in pairs(fired) do
				if v and not want[ch] then table.insert(got, ch) end
			end
		end
		local once = (Feel.counts[name] or 0) == before + 1
		local edgeOnce = (not row.edge) or Feel.stats.flashStarts == flashes + 1
		check(#miss == 0 and #got == 0 and once and edgeOnce, "event " .. name .. " fires its row once",
			(#miss > 0 and ("missing " .. table.concat(miss, ",")) or "") .. (#got > 0 and (" extra " .. table.concat(got, ",")) or "") .. ((not once) and " count" or "") .. ((not edgeOnce) and " edge onsets" or ""))
	end
	T += 2; run(1.5)
	check(posErr(cam.CFrame, C0) < 1e-3 and angErr(cam.CFrame, C0) < 0.01, "after every event the still camera is back at rest", ("%.5f studs, %.4f deg"):format(posErr(cam.CFrame, C0), angErr(cam.CFrame, C0)))
	check(math.abs(bag.Size.Y - BAG_SIZE.Y) < 1e-4 and posErr(bag.CFrame, BAG_CF) < 1e-4 and angErr(bag.CFrame, BAG_CF) < 0.01, "the bag is back to its own size and place after the recoil")
	check((gloveParts.L.Size - Vector3.new(1, 1, 1.2)).Magnitude < 1e-4 and (gloveParts.R.Size - Vector3.new(1, 1, 1.2)).Magnitude < 1e-4, "glove sizes are back after the pops")
	local cc = lighting:FindFirstChild("HFB_FeelDesat")
	check(cc and cc.Enabled == false, "desaturate is off again")
	check(edgeGui.Edges.Visible == false, "the edge overlay is hidden at rest")

	-- 2. shake: amplitude, cap and return to rest on a still camera -------------------------------------------------------
	cam.CFrame = C0
	local maxP, maxA = 0, 0
	Feel.play("playerHit", { from = bb.Position })
	Feel.play("lastHeart", { from = bb.Position })
	Feel.play("bossDefeated", {})
	Feel.play("hussThree", {})
	local restAt = nil
	for i = 1, 180 do
		T += 1 / 60
		Feel.step(1 / 60)
		local pe, ae = posErr(cam.CFrame, C0), angErr(cam.CFrame, C0)
		maxP, maxA = math.max(maxP, pe), math.max(maxA, ae)
		if not restAt and i > 5 and pe < 0.005 and Feel.cameraOffset() == CFrame.identity then restAt = i / 60 end
	end
	local capP = F.SHAKE.MAX_POS * math.sqrt(2) + F.SHAKE.MAX_DIR + F.PUNCH.MAX_POS * math.sqrt(2)
	check(maxP > 0.05, ("the big events move the camera (peak %.3f studs, %.2f deg)"):format(maxP, maxA))
	check(maxP <= capP + 1e-3, ("the peak stays under the cap (%.3f <= %.3f studs)"):format(maxP, capP))
	check(restAt ~= nil and restAt <= 1.5, "stacked big events come to rest within 1.5 s", restAt and ("%.2f s"):format(restAt) or "never")
	check(posErr(cam.CFrame, C0) < 1e-3 and angErr(cam.CFrame, C0) < 0.01, "the still camera is exactly the owner's again", ("%.5f studs"):format(posErr(cam.CFrame, C0)))

	-- 2b (M4 integration, TEAM CALL M4-INT-3). The fight camera is a still Scriptable camera: nobody rewrites it between frames, so
	-- Feel's own write must never be taken for the owner's. 30 fight releases in a row (perfect three + bossHitPerfect, each with
	-- its hit stop; a playerHit every fifth), the hold bar running: the peak stays under the cap and the camera comes back exactly.
	local FCAM = CFrame.lookAt(Vector3.new(6, 9, 14), Vector3.new(0, 4, -4))
	cam.CFrame = FCAM
	HussBar.holdStart({ T = 0.6, w3 = 0.05, w2 = 0.1, barEnd = 1.2, centre = 0.6 }, T)
	local peak2, worstEnd = 0, 0
	for r = 1, 30 do
		Feel.play("hussThree", {})
		Feel.play("bossHitPerfect", { boss = boss, at = bb.Position, from = bb.Position, n = 3 })
		if r % 5 == 0 then Feel.play("playerHit", { from = bb.Position }) end
		for _ = 1, 24 do
			T += 1 / 60
			Feel.step(1 / 60)
			peak2 = math.max(peak2, posErr(cam.CFrame, FCAM))
		end
		worstEnd = math.max(worstEnd, Feel.cameraOffset() == CFrame.identity and posErr(cam.CFrame, FCAM) or 0)
	end
	run(1.5)
	HussBar.holdEnd("three", "zone")
	check(peak2 <= capP + 1e-3, ("still fight camera, 30 perfect releases with hit stops and the hold bar: peak %.3f <= cap %.3f studs"):format(peak2, capP))
	check(posErr(cam.CFrame, FCAM) < 1e-3 and angErr(cam.CFrame, FCAM) < 0.01 and worstEnd < 1e-3, "after them the fight camera is exactly its owner's again (no shake baked in)", ("%.5f studs, %.4f deg"):format(posErr(cam.CFrame, FCAM), angErr(cam.CFrame, FCAM)))
	cam.CFrame = C0

	-- 3. a camera its owner moves every frame: Feel adds, never replaces -----------------------------------------------
	local k = 0
	local owner = C0
	local worst = 0
	Feel.play("playerHit", { from = bb.Position })
	for _ = 1, 90 do
		k += 1
		owner = C0 * CFrame.new(k * 0.05, 0, 0) * CFrame.Angles(0, math.rad(k * 0.2), 0)
		cam.CFrame = owner -- the owner's write this frame (Camera priority)
		T += 1 / 60
		Feel.step(1 / 60)
		local expect = owner * Feel.cameraOffset()
		worst = math.max(worst, posErr(cam.CFrame, expect))
	end
	check(worst < 1e-3, "on a moving camera Feel's write is the owner's CFrame times its own offset, every frame", ("worst %.5f studs"):format(worst))
	check(posErr(cam.CFrame, owner) < 1e-3, "after the shake the moving camera is exactly where its owner put it")

	-- 4. options off and reduced motion --------------------------------------------------------------------------------
	cam.CFrame = C0
	Feel.setOptions({ shake = false })
	local f1 = Feel.play("playerHit", { from = bb.Position })
	local moved = 0
	local writes0 = Feel.stats.writes
	for _ = 1, 30 do T += 1 / 60; Feel.step(1 / 60); if cam.CFrame ~= C0 then moved += 1 end end
	moved += Feel.stats.writes - writes0
	check(moved == 0 and not f1.trauma and not f1.dir and not f1.punch, "Screen shake off: no shake, no kick, no punch (camera untouched)", moved)
	check(f1.edge == true and f1.haptic == true, "Screen shake off keeps the edge pulse and the haptic")
	T += 2; run(0.5)
	Feel.setOptions({ shake = true, reducedMotion = true })
	local hs0 = Feel.stats.hitStops
	local f2 = Feel.play("bossDefeated", {})
	local f3 = Feel.play("playerHit", {})
	moved = 0
	writes0 = Feel.stats.writes
	for _ = 1, 30 do T += 1 / 60; Feel.step(1 / 60); if cam.CFrame ~= C0 then moved += 1 end end
	moved += Feel.stats.writes - writes0
	check(moved == 0 and not f2.hitStop and not f2.slowmo and not f3.desat and Feel.stats.hitStops == hs0, "Reduced motion: no camera motion, no hit stop, no slow-mo, no desaturate")
	Feel.setOptions({ shake = true, reducedMotion = false })
	T += 2; run(1)

	-- 5. photosensitivity: hits every 50 ms for 3 s --------------------------------------------------------------------
	table.clear(Feel.flashLog)
	for _ = 1, 60 do
		Feel.play("playerHit", { from = bb.Position })
		run(0.05)
	end
	local worstWin = 0
	for i, t0 in ipairs(Feel.flashLog) do
		local c = 0
		for j = i, #Feel.flashLog do
			if Feel.flashLog[j] < t0 + 1 then c += 1 end
		end
		worstWin = math.max(worstWin, c)
	end
	check(worstWin <= 3 and #Feel.flashLog >= 2, ("overlay onsets stay at or under 3 in any second (worst %d, %d onsets in 3 s)"):format(worstWin, #Feel.flashLog))
	check(F.EVENTS.lastHeart.pulse.period > F.OVERLAY.MIN_GAP_S and 2 / F.EVENTS.lastHeart.pulse.period < 3, ("the heartbeat thumps %.2f times a second (< 3)"):format(2 / F.EVENTS.lastHeart.pulse.period))
	T += 2; run(1)

	-- 6. pools do not grow over 200 events ------------------------------------------------------------------------------
	local before = Feel.poolSizes()
	local cycle = { "hussThree", "bagHit", "bagHitBig", "bossHit", "bossHitPerfect", "playerHit", "bossPlaced", "incomeCollect", "upgradeBought", "bossDefeated" }
	for i = 1, 200 do
		Feel.play(cycle[(i % #cycle) + 1], { boss = boss, at = bb.Position, from = bb.Position, n = (i % 3) + 1 })
		Feel.damageNumber(boss, i * 13, if i % 3 == 0 then "crit" else "hit")
		run(1 / 30, 1 / 60)
	end
	T += 2; run(1.5)
	local after = Feel.poolSizes()
	check(after.pops == before.pops and after.built == before.built and after.guiChildren == before.guiChildren and after.topChildren == before.topChildren,
		"200 events and 200 damage numbers: no pool grew", ("pops %d->%d built %d->%d gui %d->%d top %d->%d"):format(before.pops, after.pops, before.built, after.built, before.guiChildren, after.guiChildren, before.topChildren, after.topChildren))
	check(after.popsLive == 0, "every damage number went back to the pool")
	local fxCount = 0
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("ParticleEmitter") then fxCount += 1 end end
	check(fxCount == 3, "still exactly 3 emitters in the world", fxCount)

	-- 7. hit stop never shifts the hold bar ------------------------------------------------------------------------------
	local zone = { T = 0.6, w3 = 0.05, w2 = 0.1, barEnd = 1.2, centre = 0.6 }
	local barT = 0
	HussBar.setClock(function() return barT end)
	HussBar.holdStart(zone, 0)
	for i = 1, 24 do -- 0.4 s, a 0.16 s hit stop in the middle
		barT += 1 / 60
		T += 1 / 60
		if i == 8 then Feel.hitStop(0.16) end
		Feel.step(1 / 60)
	end
	HussBar.holdEnd("three", "zone")
	local p = HussBar.progress() or -1
	local expect = barT / zone.barEnd
	check(math.abs(p - expect) < 1e-6, ("fake clock: the bar's fill after a 0.16 s hit stop is exactly elapsed / barEnd (%.4f vs %.4f)"):format(p, expect))
	-- real time: the bar on os.clock, Feel stepped by real frames with a hit stop in the middle
	HussBar.setClock(os.clock)
	local t0 = os.clock()
	HussBar.holdStart(zone, t0)
	local last = os.clock()
	local stopped = false
	while os.clock() - t0 < 0.5 do
		task.wait()
		local n = os.clock()
		T += n - last
		if not stopped and n - t0 > 0.15 then Feel.hitStop(0.16); stopped = true end
		Feel.step(n - last)
		last = n
	end
	local tEnd = os.clock()
	HussBar.holdEnd("three", "zone")
	local p2 = HussBar.progress() or -1
	local e2 = (tEnd - t0) / zone.barEnd
	local offMs = math.abs(p2 - e2) * zone.barEnd * 1000
	check(offMs < 5, ("real time: the bar's fill after a hit stop matches the wall clock (%.2f ms off)"):format(offMs))
	HussBar.setClock(nil)
	HussBar.destroy()

	-- 8. layout on a phone: the boss card clear of the Huss button and the bar --------------------------------------------
	local Hud = require(SP.Ui.Hud)
	local Kit = require(SP.Ui.Kit)
	Hud.build(StarterGui, { viewport = VP, mouse = false })
	local hroot = Hud.root()
	local hp = Hud.huss.parts()
	local function rect(o)
		local q = o.AbsolutePosition - hroot.AbsolutePosition
		return { x0 = q.X, y0 = q.Y, x1 = q.X + o.AbsoluteSize.X, y1 = q.Y + o.AbsoluteSize.Y }
	end
	local function overlap(r1, r2) return r1.x0 < r2.x1 and r2.x0 < r1.x1 and r1.y0 < r2.y1 and r2.y0 < r1.y1 end
	local s = Kit.scale()
	local cardR = { x0 = VP.X / 2 - 160 * 1.12 * s, x1 = VP.X / 2 + 160 * 1.12 * s, y0 = VP.Y * F.POPS.CARD_Y - 35 * 1.12 * s, y1 = VP.Y * F.POPS.CARD_Y + 35 * 1.12 * s }
	local btnObj = hp and (hp.holder or hp.face)
	local barObj = HussBar.parts() and HussBar.parts().root
	if btnObj then check(not overlap(cardR, rect(btnObj)), "phone 874x402: the boss card (at its 1.12 peak) is clear of the Huss button") end
	if barObj then check(not overlap(cardR, rect(barObj)), "phone 874x402: the boss card is clear of the hold bar") end
	local hudGui = hroot:FindFirstAncestorOfClass("ScreenGui")
	check(hudGui and edgeGui.DisplayOrder < hudGui.DisplayOrder, "the HUD's ScreenGui draws over the edge overlay")
	Hud.destroy()
end)
if not ok then
	check(false, "the check ran to the end", tostring(err))
end
pcall(Feel.destroy)
pcall(function() HussBar.destroy() end)
root:Destroy()
local left = 0
for _, d in ipairs(game:GetService("Lighting"):GetChildren()) do if d.Name == "HFB_FeelDesat" then left += 1 end end
for _, d in ipairs(workspace:GetChildren()) do if d.Name == "HFB_FeelFx" then left += 1 end end
check(left == 0, "nothing of Feel is left in Lighting or Workspace", left)
print(("Feel: %d passed, %d failed"):format(passed, failed))
