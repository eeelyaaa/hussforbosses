if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M7Feel (M7 W2, animator-vfx anim-m7w2; verification/m7-w2-feel.md): the meter, UNDERDOG, zone READY and carry stack Feel rows.
--   EDIT MODE (after a sync):  require(game.ServerStorage.DevSync:Clone()).run("checks/M7Feel.lua")
--     A  config: every row exists, phone-safe counts, shake stays special (trauma <= 0.2), aliases name existing sound moments
--     B  Feel._meterStep: join at 95% is no moment; near once; full once; the bar falls and near can come again
--     C  Feel (headless): each row plays with its feedback; Reduced motion and Screen shake off cut the camera; flags OFF play nothing;
--        UNDERDOG needs the field and the flag; the pile's models are found bottom to top; the topple plays one thud per boss
--   PLAY MODE: start play, paste this file into run_script_in_play_mode with the first line `_G.M7FEEL_PLAY = true` (server side, ~6 s):
--     the pile wobble with the real BossMoves on three stand-in rigs: a wave bottom to top, each ends, nothing left over; and the cost
-- Prints "M7Feel: PASS|FAIL <row>" and "M7Feel: SUMMARY n PASS, m FAIL".
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SP = game:GetService("StarterPlayer").StarterPlayerScripts

local passed, failed = 0, 0
local function C(label, ok, detail)
	if ok then passed += 1 else failed += 1 end
	print(("M7Feel: %s %s%s"):format(ok and "PASS" or "FAIL", label, (not ok and detail ~= nil) and (" (" .. tostring(detail) .. ")") or ""))
end
local function INFO(s) print("M7Feel: INFO " .. s) end

local Config = require(RS.Shared.Config)
local Features = Config.Features
local FX = Config.Feel
local ROWS = { "meterNear", "meterFull", "meterFullQuiet", "meterBoost", "underdog", "zoneReady", "stackHop", "stackHopTall", "stackTopple" }
local FLAGS = { "HUSS_METER", "UNDERDOG", "ZONE_GOALS", "CARRY_STACK" }

-- the client flag copy: make it, set it, give it back
local made, saved = false, {}
local folder = RS:FindFirstChild(Features.FOLDER)
if not folder then
	folder = Instance.new("Configuration"); folder.Name = Features.FOLDER; folder.Parent = RS; made = true
end
for _, f in ipairs(FLAGS) do saved[f] = folder:GetAttribute(f) end
local function setFlags(on) for _, f in ipairs(FLAGS) do folder:SetAttribute(f, on) end end
local function restoreFlags()
	for _, f in ipairs(FLAGS) do folder:SetAttribute(f, saved[f]) end
	if made then folder:Destroy() end
end

local PLAY = _G.M7FEEL_PLAY == true and RunService:IsRunning()
local Feel = require(SP.Controllers.Feel)

local function headless(root)
	local T = 1000
	local cam = Instance.new("Camera"); cam.Parent = root
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 12, 30), Vector3.new(0, 5, 0))
	local char = Instance.new("Model"); char.Name = "FakeChar"
	local hrp = Instance.new("Part"); hrp.Name = "HumanoidRootPart"; hrp.Anchored = true; hrp.Position = Vector3.new(0, 3, 10); hrp.Parent = char
	char.Parent = root
	local gui = Instance.new("Folder"); gui.Parent = root
	local light = Instance.new("Folder"); light.Parent = root
	Feel.setup({ manual = true, camera = cam, guiParent = gui, fxParent = root, lighting = light, character = char, clock = function() return T end, viewport = Vector2.new(874, 402) })
	Feel.setOptions({ shake = true, reducedMotion = false })
	return function(dt) T += dt; Feel.step(1 / 60) end, char
end

if not PLAY then
	-- A -----------------------------------------------------------------------------------------------------------------------------
	local why = {}
	for _, n in ipairs(ROWS) do
		local r = FX.EVENTS[n]
		if not r then
			table.insert(why, n .. " missing")
		else
			if (r.trauma or 0) > 0.2 then table.insert(why, n .. " trauma " .. r.trauma) end
			if (r.dust or 0) > FX.PARTICLES.MAX_HIT or (r.cubes or 0) > FX.PARTICLES.MAX_HIT then table.insert(why, n .. " particles") end
			if (r.confetti or 0) > FX.PARTICLES.MAX_CELEBRATION then table.insert(why, n .. " confetti") end
			if r.alias and not FX.EVENTS[r.alias] and not (r.alias == "meterFull" or r.alias == "stackHop") then table.insert(why, n .. " alias") end
		end
	end
	C("A1 the nine rows exist; trauma <= 0.2 (shake stays special); particles phone-safe", #why == 0, table.concat(why, ","))
	C("A2 aliases: meterFullQuiet is heard as meterFull, stackHopTall as stackHop; the rows meterFull and stackHop exist", FX.EVENTS.meterFullQuiet.alias == "meterFull" and FX.EVENTS.stackHopTall.alias == "stackHop" and FX.EVENTS.meterFull and FX.EVENTS.stackHop)
	local M = FX.M7
	C("A3 M7 numbers: poll 0.5, boost after < 1 s, underdog after the card (<= 0.6 s), the thud waits for the 0.8 s hop (min < 0.8 < max)", M.METER.POLL_S >= 0.25 and M.METER.BOOST_DELAY_S < 1 and M.UNDERDOG.DELAY_S <= 0.6
		and M.STACK.LAND_MIN_S < 0.8 and M.STACK.LAND_MAX_S > 0.8)
	C("A4 meterNear's edge is faint (<= 0.2) and has no camera; no row has hit stop or slow-mo", (FX.EVENTS.meterNear.edge.alpha <= 0.2) and FX.EVENTS.meterNear.punch == nil and FX.EVENTS.meterNear.trauma == nil)
	local noStop = true
	for _, n in ipairs(ROWS) do if FX.EVENTS[n].hitStop or FX.EVENTS[n].slowmo then noStop = false end end
	C("A5 no hit stop or slow-mo in any W2 row (a celebration never freezes the player)", noStop)

	-- B -----------------------------------------------------------------------------------------------------------------------------
	local function names(mem, c, t, f) return table.concat(Feel._meterStep(mem, { Count = c, Target = t, FilledAt = f }), ",") end
	local mem = {}
	C("B1 joining at 95% is no moment", names(mem, 142, 150, 0) == "")
	mem = {}
	local seq = { names(mem, 10, 150, 0), names(mem, 120, 150, 0), names(mem, 136, 150, 0), names(mem, 140, 150, 0), names(mem, 149, 150, 0) }
	C("B2 under 90% nothing; crossing 90% is meterNear once; staying near is nothing", seq[1] == "" and seq[2] == "" and seq[3] == "meterNear" and seq[4] == "" and seq[5] == "", table.concat(seq, "|"))
	local full = names(mem, 150, 150, 100)
	local after = names(mem, 0, 150, 100) .. names(mem, 40, 150, 100)
	C("B3 FilledAt moving is meterFull once (and not meterNear with it); the rest after is silent", full == "meterFull" and after == "", full .. "/" .. after)
	local again = { names(mem, 100, 150, 100), names(mem, 136, 150, 100) }
	C("B4 after the fall, near comes again", again[1] == "" and again[2] == "meterNear", table.concat(again, "|"))
	mem = {}
	names(mem, 10, 150, 0)
	C("B5 a target that drops (fewer players) keeps working: 95 of 100 is near, once", names(mem, 95, 100, 0) == "meterNear" and names(mem, 97, 100, 0) == "")

	-- C -----------------------------------------------------------------------------------------------------------------------------
	local root = Instance.new("Folder"); root.Name = "M7FeelCheck"; root.Parent = workspace
	local ok, err = pcall(function()
		local step, char = headless(root)
		setFlags(true)
		local bad = {}
		for _, n in ipairs(ROWS) do
			step(2)
			local before = Feel.counts[n] or 0
			local f = Feel.play(n, { at = Vector3.new(0, 3, 10), creatureId = "z1_t1" })
			if (Feel.counts[n] or 0) ~= before + 1 or not (f.trauma or f.haptic or f.particles or f.edge or f.punch) then table.insert(bad, n) end
		end
		C("C1 every row plays once with some feedback", #bad == 0, table.concat(bad, ","))
		step(2)
		local f = Feel.play("meterFull", { at = Vector3.new(0, 3, 10) })
		C("C2 meterFull: the burst (confetti), a punch, an edge and a buzz; no shake", f.particles and f.punch and f.edge and f.haptic and not f.trauma)
		step(2)
		local q = Feel.play("meterFullQuiet", {})
		C("C3 meterFullQuiet (in a fight): a buzz only", q.haptic and not (q.edge or q.punch or q.particles or q.trauma))
		Feel.setOptions({ shake = true, reducedMotion = true })
		step(2)
		local r1 = Feel.play("underdog", { at = Vector3.new(0, 3, 10), creatureId = "z1_t1" })
		step(2)
		local r2 = Feel.play("stackHopTall", { at = Vector3.new(0, 8, 10) })
		C("C4 Reduced motion: underdog and the pile thud have no camera motion; confetti and the buzz stay", not (r1.trauma or r1.punch) and r1.particles and r1.haptic and not (r2.trauma or r2.punch) and r2.particles)
		Feel.setOptions({ shake = false, reducedMotion = false })
		step(2)
		local s1 = Feel.play("underdog", { at = Vector3.new(0, 3, 10), creatureId = "z1_t1" })
		C("C5 Screen shake off: underdog has no trauma, keeps the rest", not s1.trauma and s1.edge and s1.haptic)
		Feel.setOptions({ shake = true, reducedMotion = false })
		-- flags
		setFlags(false)
		local c0 = (Feel.counts.underdog or 0) + (Feel.counts.zoneReady or 0) + (Feel.counts.stackHop or 0) + (Feel.counts.stackHopTall or 0) + (Feel.counts.stackTopple or 0)
		local u = Feel._underdog({ state = "win", underdog = 25, creatureId = "z1_t1" })
		Feel._zoneReady(3)
		Feel._stackLanded(3)
		Feel._stackToppled(3)
		task.wait(0.7)
		local c1 = (Feel.counts.underdog or 0) + (Feel.counts.zoneReady or 0) + (Feel.counts.stackHop or 0) + (Feel.counts.stackHopTall or 0) + (Feel.counts.stackTopple or 0)
		C("C6 every flag OFF: UNDERDOG, zone READY, the pile's thud and topple play nothing", u == false and c1 == c0, ("%s %d/%d"):format(tostring(u), c0, c1))
		setFlags(true)
		C("C7 UNDERDOG: a win without the field, a loss, a win with it", Feel._underdog({ state = "win" }) == false and Feel._underdog({ state = "loss", underdog = 30 }) == false)
		local before = Feel.counts.underdog or 0
		local u2 = Feel._underdog({ state = "win", underdog = 25, creatureId = "z1_t1" })
		C("C8 UNDERDOG with the field: returns true and waits for the card (not yet played)", u2 == true and (Feel.counts.underdog or 0) == before)
		task.wait(FX.M7.UNDERDOG.DELAY_S + 0.3)
		C("C9 ...then plays once", (Feel.counts.underdog or 0) == before + 1)
		local z0 = Feel.counts.zoneReady or 0
		Feel._zoneReady(2)
		C("C10 zone READY (flag on) plays the row once", (Feel.counts.zoneReady or 0) == z0 + 1)
		-- the pile
		local fxf = workspace:FindFirstChild("HFB_ClientFx")
		local madeFxf = fxf == nil
		if madeFxf then fxf = Instance.new("Folder"); fxf.Name = "HFB_ClientFx"; fxf.Parent = workspace end
		local mine = {}
		local function pm(level, top, dist)
			local m = Instance.new("Model")
			local b = Instance.new("Part"); b.Anchored = true; b.Position = Vector3.new(0, 3 + level * 4, 10 + (dist or 0)); b.Parent = m
			m.PrimaryPart = b
			if top then m:SetAttribute("CarryUid", "t") else m:SetAttribute("CarryStackUid", "u" .. level); m:SetAttribute("CarryStackLevel", level) end
			m.Parent = fxf
			table.insert(mine, m)
			return m
		end
		local top, l2, l1 = pm(3, true), pm(2), pm(1)
		pm(1, false, 60) -- another player's pile, far
		local found = Feel._pileModels()
		C("C11 the own pile's models are found near the avatar, bottom to top (the far one is not)", #found == 3 and found[1] == l1 and found[2] == l2 and found[3] == top, #found)
		local t0 = Feel.counts.stackTopple or 0
		Feel._stackToppled(1)
		Feel._stackToppled(3)
		task.wait(0.6)
		C("C12 the topple: one thud per boss of a pile (3), none for a single (1)", (Feel.counts.stackTopple or 0) == t0 + 3, (Feel.counts.stackTopple or 0) - t0)
		local h0, t1 = Feel.counts.stackHop or 0, Feel.counts.stackHopTall or 0
		Feel._stackLanded(2)
		Feel._stackLanded(3)
		C("C13 the landing: a pile of 2 plays stackHop, 3 plays stackHopTall", (Feel.counts.stackHop or 0) == h0 + 1 and (Feel.counts.stackHopTall or 0) == t1 + 1)
		C("C14 no BossMoves in the headless layer: the wobble is 0 (and does not error)", Feel._pileWobble() == 0)
		for _, m in ipairs(mine) do m:Destroy() end
		if madeFxf then fxf:Destroy() end
	end)
	if not ok then C("C (errored)", false, err) end
	pcall(Feel.destroy)
	root:Destroy()
	restoreFlags()
else
	-- PLAY MODE ---------------------------------------------------------------------------------------------------------------------
	local ok, err = xpcall(function()
		task.wait(3)
		local BossMoves = require(SP.Controllers.BossMoves)
		local Giant = require(SP.Controllers.Giant)
		setFlags(true)
		local root = Instance.new("Folder"); root.Name = "M7FeelPlay"; root.Parent = workspace
		local step, char = headless(root)
		local hrp = char.HumanoidRootPart
		hrp.Position = Vector3.new(0, 600, 0)
		local fxf = workspace:FindFirstChild("HFB_ClientFx")
		local madeFx = fxf == nil
		if madeFx then fxf = Instance.new("Folder"); fxf.Name = "HFB_ClientFx"; fxf.Parent = workspace end
		local pile = {}
		for i = 1, 3 do
			local m = Giant.standIn(CFrame.new(0, 600 + (i - 1) * 3, 0))
			m:SetAttribute("H", 6)
			if i == 3 then m:SetAttribute("CarryUid", "top") else m:SetAttribute("CarryStackUid", "u" .. i); m:SetAttribute("CarryStackLevel", i) end
			m.Parent = fxf
			table.insert(pile, m)
		end
		Feel._setCtx({ BossMoves = BossMoves })
		task.wait(1.5) -- BossMoves builds its states over frames
		local found = Feel._pileModels()
		C("P1 the pile is found on the avatar (3 models)", #found == 3, #found)
		local started = {}
		local conn = BossMoves.onMove and BossMoves.onMove:Connect(function(model, name, phase)
			if phase == "start" and name == "hitBig" then table.insert(started, { model = model, t = os.clock() }) end
		end)
		local t0 = os.clock()
		local n = Feel._pileWobble()
		task.wait(0.9)
		if conn then conn:Disconnect() end
		C("P2 the wobble plays on all 3 (the call returns 3)", n == 3, n)
		if conn then
			local order = {}
			for _, s in ipairs(started) do
				for i, m in ipairs(pile) do if m == s.model then order[i] = s.t - t0 end end
			end
			C(("P3 a wave: bottom, middle, top start in order, %.2f s apart (stagger %.2f)"):format((order[2] or 0) - (order[1] or 0), FX.M7.STACK.WOBBLE_STAGGER_S),
				order[1] and order[2] and order[3] and order[1] < order[2] and order[2] < order[3], #started)
		else
			INFO("BossMoves.onMove not a signal here; P3 skipped")
		end
		local resting = true
		for _, m in ipairs(pile) do
			if BossMoves.isPlaying(m, "hitBig") then resting = false end
		end
		C("P4 every wobble has ended after 0.9 s (hitBig is 0.3 s)", resting)
		-- cost: the landing (a punch, dust, the wobble) 20 times
		local samples = {}
		for i = 1, 20 do
			local a = os.clock()
			Feel._stackLanded(3)
			table.insert(samples, os.clock() - a)
			step(0.1)
			task.wait(0.05)
		end
		table.sort(samples)
		INFO(("Feel._stackLanded(3): median %.3f ms, worst %.3f ms (20 calls)"):format(samples[10] * 1000, samples[20] * 1000))
		C("P5 a landing costs under 2 ms on the thread that plays it", samples[20] < 0.002, samples[20])
		Feel._setCtx(nil)
		for _, m in ipairs(pile) do pcall(BossMoves.stop, m); m:Destroy() end
		if madeFx then fxf:Destroy() end
		pcall(Feel.destroy)
		root:Destroy()
	end, debug.traceback)
	if not ok then C("P (errored)", false, err) end
	restoreFlags()
	_G.M7FEEL_PLAY = nil
end
print(("M7Feel: SUMMARY %d PASS, %d FAIL"):format(passed, failed))
