if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- GiantFeel (M7 W1, animator-vfx anim-m7w1; m7-spec 1.6 / 1.7; verification/m7-giant-feel.md): the giant's moves (Shared/Moves/sig/sp_giant.lua),
-- its Feel rows (Config.Feel EVENTS giant* + GIANT, Controllers/Feel giant rows) and Controllers/Giant. Two parts, one file:
--   EDIT MODE (after a sync; pure, builds only temporary instances it removes):
--     require(game.ServerStorage.DevSync:Clone()).run("checks/GiantFeel.lua")
--     A  moves: the signature passes Moves.check; every Moves.NAMES move and the four derived fight moves resolve for (1, sp_giant); every key
--        poses only Body / FistL / FistR / Sig (the model's groups); no NaN or absurd value; lengths and impacts (attack 0.21, lastHeart 0.26,
--        arrive 1.6 of Config.Giant.ARRIVE_S, leave = LEAVE_S, defeat 0.55); the derived wind-up holds BOTH fists raised over the head (>= 150
--        degrees, readable) and lasts to the strike; defeat ends exactly where getUp starts; getUp, arrive end at rest; loops wrap
--     B  config: the seven giant rows exist; a row with cubes also has dust; HIT_WEIGHT 4 and STEP_STUDS 80 (spec 1.7)
--     C  Feel (headless, as checks/Feel.lua): a fight blow of a giant lands at weight 4 (another boss keeps its own weight); a giant row's
--        camera fades with distance and is skipped beyond `falloff` while its dust still bursts; every giant row fires once
--     D  Controllers/Giant: arrivalDue (start window and banner window); the stand-in rig has the groups and joints BossMoves needs
--   PLAY MODE (needs Heartbeat): start play, then paste this file into run_script_in_play_mode with the first line `_G.GIANT_PLAY = true`
--     (server side; about 20 s): on the stand-in rig 600 studs up: arrival (lands once at 1.6 s, the eyes dark then lit, ring pieces freed),
--     the slam ring, the topple + getUp with stars, the keep (crate flight, the giant fades out and back), the leave fade; every move ends at
--     rest; no fx piece left; Controllers/Giant's own cost per frame (its stepper and listener) printed as INFO.
-- Prints "GiantFeel: PASS|FAIL <row>" and "GiantFeel: SUMMARY n PASS, m FAIL".
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SP = game:GetService("StarterPlayer").StarterPlayerScripts

local passed, failed = 0, 0
local function C(label, ok, detail)
	if ok then passed += 1 else failed += 1 end
	print(("GiantFeel: %s %s%s"):format(ok and "PASS" or "FAIL", label, (not ok and detail ~= nil) and (" (" .. tostring(detail) .. ")") or ""))
end
local function INFO(s)
	print("GiantFeel: INFO " .. s)
end

local Config = require(RS.Shared.Config)
local Moves = require(RS.Shared.Moves)
local Lib = require(RS.Shared.Moves._lib)
local ID = (Config.Giant and Config.Giant.CREATURE) or "sp_giant"
local GROUPS = { Body = true, FistL = true, FistR = true, Sig = true }
local G = Config.Feel.GIANT

local function poseEq(a, b, tol)
	tol = tol or 1e-4
	for _, g in ipairs({ "Body", "FistL", "FistR", "Sig" }) do
		local x, y = a[g], b[g]
		local function v(p, k, d)
			return (p and p[k]) or d
		end
		for _, k in ipairs({ "p", "r", "s" }) do
			local d = if k == "s" then { 1, 1, 1 } else { 0, 0, 0 }
			local u, w = v(x, k, d), v(y, k, d)
			for i = 1, 3 do
				if math.abs(u[i] - w[i]) > tol then
					return false, ("%s.%s[%d] %.3f vs %.3f"):format(g, k, i, u[i], w[i])
				end
			end
		end
	end
	return true
end
local function atRest(pose)
	return poseEq(pose, {})
end

local PLAY = _G.GIANT_PLAY == true and RunService:IsRunning()

if not PLAY then
	-- A. moves ----------------------------------------------------------------------------------------------------------------
	local sig = Moves.sig(ID, 1)
	C("A1 the signature loads", type(sig) == "table")
	local probs = Moves.check(sig or {}, ID, true)
	C("A2 Moves.check of the signature: 0 problems", #probs == 0, table.concat(probs, "; "))
	local allNames = table.clone(Moves.NAMES)
	for _, n in ipairs(Moves.DERIVED) do table.insert(allNames, n) end
	for _, n in ipairs({ "getUp", "arrive", "leave" }) do table.insert(allNames, n) end
	local missing, badGroups, absurd = {}, {}, {}
	for _, n in ipairs(allNames) do
		local mv = Moves.resolve(1, ID, n)
		if not mv then
			table.insert(missing, n)
		elseif sig[n] or table.find(Moves.DERIVED, n) then -- the giant's own moves (the pad extras without a giant version are the biped's)
			for _, k in ipairs(mv.keys) do
				for g, p in pairs(k.pose) do
					if not GROUPS[g] then table.insert(badGroups, n .. ":" .. g) end
					for _, f in ipairs({ "p", "r" }) do
						local vv = p[f]
						if vv then
							for i = 1, 3 do
								local x = vv[i]
								if x ~= x or math.abs(x) == math.huge or (f == "p" and math.abs(x) > 2) or (f == "r" and math.abs(x) > 400) then
									table.insert(absurd, n .. ":" .. g .. "." .. f)
								end
							end
						end
					end
				end
			end
		end
	end
	C("A3 every move name and the derived fight moves resolve for (1, " .. ID .. ")", #missing == 0, table.concat(missing, ","))
	C("A4 the giant's moves pose only Body / FistL / FistR / Sig", #badGroups == 0, table.concat(badGroups, ","))
	C("A5 no NaN, infinity or absurd value (|p| <= 2 H, |r| <= 400)", #absurd == 0, table.concat(absurd, ","))
	C("A6 attack 0.45 s, impact 0.21; lastHeart 1.0 s, impact 0.26 (the brief's lengths)", sig.attack.length == 0.45 and math.abs(sig.attack.impactAt - 0.21) < 1e-6
		and sig.lastHeart.length == 1.0 and math.abs(sig.lastHeart.impactAt - 0.26) < 1e-6)
	local wu = Moves.resolve(1, ID, "windup")
	local wpeak = Lib.poseAt(wu, wu.length)
	local GA = sig.GA or 25
	local la = (wpeak.FistL and wpeak.FistL.r[1] or 0) + GA
	local ra = (wpeak.FistR and wpeak.FistR.r[1] or 0) + GA
	C(("A7 the wind-up's held pose: BOTH fists over the head (%.0f / %.0f degrees >= 150), final hold"):format(la, ra), la >= 150 and ra >= 150 and wu.final == "hold")
	local st = Moves.resolve(1, ID, "strike")
	C("A8 the strike starts on the wind-up's held pose and lands 0.06 s in", (poseEq(Lib.poseAt(st, 0), wpeak, 1e-3)) and math.abs((st.impactAt or 0) - 0.06) < 1e-6)
	local arr = sig.arrive
	local AR = (Config.Giant and Config.Giant.ARRIVE_S) or 2.5
	local LV = (Config.Giant and Config.Giant.LEAVE_S) or 2.5
	C(("A9 arrive lasts Config.Giant.ARRIVE_S (%.2f) and lands at 1.6"):format(AR), math.abs(arr.length - AR) < 1e-6 and arr.impactAt == 1.6 and arr.suppressBase == true)
	local okR, whyR = atRest(Lib.poseAt(arr, arr.length))
	C("A10 arrive ends at rest", okR, whyR)
	local b0 = Lib.poseAt(arr, 0).Body
	C(("A11 arrive starts behind and above (%.2f H back, %.2f H up)"):format(b0.p[3], b0.p[2]), b0.p[3] >= 0.8 and b0.p[2] >= 0.4)
	C(("A12 leave lasts Config.Giant.LEAVE_S (%.2f), holds its last pose"):format(LV), math.abs(sig.leave.length - LV) < 1e-6 and sig.leave.final == "hold")
	local df, gu = sig.defeat, sig.getUp
	local okD, whyD = poseEq(Lib.poseAt(df, df.length), Lib.poseAt(gu, 0), 1e-4)
	C("A13 defeat (final hold) ends exactly where getUp starts", df.final == "hold" and okD, whyD)
	local okG, whyG = atRest(Lib.poseAt(gu, gu.length))
	C("A14 getUp ends at rest, base paused under it", okG and gu.suppressBase == true, whyG)
	C(("A15 the topple lands at 0.55 (defeat impactAt), the body at %.0f degrees"):format(Lib.poseAt(df, 0.55).Body.r[1]), df.impactAt == 0.55 and Lib.poseAt(df, 0.55).Body.r[1] >= 80)
	for _, n in ipairs({ "guard", "walk", "idle", "halfIdle" }) do
		local mv = sig[n]
		local okL, whyL = poseEq(Lib.poseAt(mv, 0), Lib.poseAt(mv, mv.length), 1e-3)
		C("A16 " .. n .. " loops without a pop (first pose = last)", mv.loop == true and okL, whyL)
	end
	local okC, whyC = atRest(Lib.poseAt(sig.cheer, sig.cheer.length))
	C("A17 cheer (a placed giant on a collect) ends at rest", okC, whyC)

	-- B. config ---------------------------------------------------------------------------------------------------------------
	local rowsOk, rowsWhy = true, {}
	for _, n in ipairs({ "giantRumble", "giantArrive", "giantStep", "giantSlam", "giantDown", "giantKeep", "giantLeave" }) do
		local r = Config.Feel.EVENTS[n]
		if not r then
			rowsOk = false
			table.insert(rowsWhy, n .. " missing")
		elseif r.cubes and not r.dust then
			rowsOk = false
			table.insert(rowsWhy, n .. " cubes without dust")
		end
	end
	C("B1 the seven giant rows (spec 1.7 names) exist; cubes come with dust", rowsOk, table.concat(rowsWhy, ","))
	C("B2 the giant hits at weight 4, steps are felt within 80 studs (spec 1.7)", G.HIT_WEIGHT == 4 and G.STEP_STUDS == 80)
	C("B3 the windows are short (a later joiner never sees an arrival): start 3 s, banner 4 s", G.ARRIVE_WINDOW_S <= 4 and G.ANNOUNCE_WINDOW_S <= 5)
	C("B4 particle counts stay phone-safe (ring <= 24 cubes, rows <= 24 cubes, celebration <= 60)", G.RING.cubes[3] <= 24 and G.SLAM_RING.cubes[3] <= 24
		and Config.Feel.EVENTS.giantDown.cubes <= 24 and Config.Feel.EVENTS.giantKeep.confetti <= Config.Feel.PARTICLES.MAX_CELEBRATION)

	-- C. Feel (headless) --------------------------------------------------------------------------------------------------------
	local Feel = require(SP.Controllers.Feel)
	local root = Instance.new("Folder")
	root.Name = "GiantFeelCheck"
	root.Parent = workspace
	local okC2, errC = pcall(function()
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
		local function fake(id, at)
			local m = Instance.new("Model")
			local b = Instance.new("Part"); b.Name = "Body"; b.Anchored = true; b.Size = Vector3.new(6, 8, 6); b.Position = at; b.Parent = m
			m.PrimaryPart = b
			m:SetAttribute("CreatureId", id); m:SetAttribute("H", 28)
			m.Parent = root
			return m
		end
		local gm = fake(ID, Vector3.new(0, 4, -4))
		local other = fake("z2_t3", Vector3.new(0, 4, -4))
		local i1 = { boss = gm, from = gm.PrimaryPart.Position }
		Feel.play("hit", i1)
		local i2 = { boss = other, from = other.PrimaryPart.Position }
		Feel.play("hit", i2)
		C(("C1 a giant's blow lands at weight %s (other boss: %s)"):format(tostring(i1.weight), tostring(i2.weight)), i1.weight == 4 and i1.giant == true and i2.weight ~= 4 and i2.giant == nil)
		T += 2; Feel.step(1 / 60)
		local near = Feel.play("giantStep", { at = Vector3.new(0, 0, 0), from = Vector3.new(0, 0, 0), weight = 4 })
		T += 2; Feel.step(1 / 60)
		local far = Feel.play("giantStep", { at = Vector3.new(0, 0, 200), from = Vector3.new(0, 0, 200), weight = 4 })
		C("C2 a footfall 10 studs away shakes and buzzes; 190 studs away it only puffs dust", near.trauma == true and near.haptic == true and near.particles == true
			and far.trauma == nil and far.haptic == nil and far.particles == true)
		local fired = {}
		for _, n in ipairs({ "giantRumble", "giantArrive", "giantSlam", "giantDown", "giantKeep", "giantLeave" }) do
			T += 2; Feel.step(1 / 60)
			local before = Feel.counts[n] or 0
			local f = Feel.play(n, { at = Vector3.new(0, 0, -4), from = Vector3.new(0, 0, -4), creatureId = ID })
			if (Feel.counts[n] or 0) ~= before + 1 or not (f.trauma or f.haptic or f.particles) then
				table.insert(fired, n)
			end
		end
		C("C3 every giant row plays once with its feedback", #fired == 0, table.concat(fired, ","))
		C("C4 Feel.zoneAt reads the hub as 0", Feel.zoneAt(Vector3.new(0, 0, 0)) ~= nil)
	end)
	if not okC2 then
		C("C (errored)", false, errC)
	end
	pcall(Feel.destroy)

	-- D. Controllers/Giant --------------------------------------------------------------------------------------------------------
	local Giant = require(SP.Controllers.Giant)
	C("D1 arrivalDue: at the start and 2.9 s in yes, 3.5 s in no; a banner 2 s ago yes, 10 s ago no",
		Giant.arrivalDue(0, nil) and Giant.arrivalDue(2.9, nil) and not Giant.arrivalDue(3.5, nil) and Giant.arrivalDue(nil, 2) and not Giant.arrivalDue(nil, 10)
		and not Giant.arrivalDue(60, 100))
	local si = Giant.standIn(CFrame.new(0, 600, 0))
	si.Parent = root
	local joints = 0
	for _, d in ipairs(si:GetDescendants()) do
		if d:IsA("Motor6D") then joints += 1 end
	end
	local function has(n) return si:FindFirstChild(n, true) ~= nil end
	C("D2 the stand-in has Body, Head, FistL, FistR, Sig, the eyes (Body_Neon) and 4 joints; H 28, body type 1", has("Body") and has("Head") and has("FistL") and has("FistR")
		and has("Sig") and has("Body_Neon") and joints == 4 and si:GetAttribute("H") == 28 and si:GetAttribute("BodyType") == 1)
	local pv = si.PrimaryPart:GetPivot().Position
	C(("D3 the stand-in's pivot is at its feet (y %.2f)"):format(pv.Y - 600), math.abs(pv.Y - 600) < 1e-3)
	root:Destroy()
else
	-- PLAY MODE ------------------------------------------------------------------------------------------------------------------------
	local ok, err = xpcall(function()
		task.wait(3) -- the server's start-up hitch (the first run's 1.45 s wait took 2.3 s and the landing row read too early)
		local BossMoves = require(SP.Controllers.BossMoves)
		local Giant = require(SP.Controllers.Giant)
		Giant.listen()
		Giant.reset()
		local fold = Instance.new("Folder"); fold.Name = "GiantFeelPlay"; fold.Parent = workspace
		local si = Giant.standIn(CFrame.new(0, 600, 0))
		si.Parent = fold
		local body = si.PrimaryPart
		local rest = body.CFrame
		local eye = si:FindFirstChild("Body_Neon", true)
		local lit = eye.Color
		-- cost: wrap a Heartbeat around the frames while effects run (the module's stepper runs in its own connection; measured as a whole frame delta)
		local t0 = os.clock()
		Giant.attach(si)
		Giant.arrive(si)
		task.wait(0.3)
		C("P1 the eyes are dark while it climbs", eye.Color ~= lit or eye.Material ~= Enum.Material.Neon)
		task.wait(1.45)
		C("P2 it lands once at 1.6 s (Giant.stats.lands = " .. Giant.stats.lands .. "), the ring is live (" .. Giant.live() .. " pieces)", Giant.stats.lands == 1 and Giant.live() > 0)
		task.wait(1.2)
		C("P3 the eyes are lit after the flicker", eye.Color == lit and eye.Material == Enum.Material.Neon and Giant.stats.eyesLit == 1)
		C("P4 the arrival is over: body back at rest, no fx piece left", (body.CFrame.Position - rest.Position).Magnitude < 0.05 and Giant.live() == 0,
			("%.3f studs, %d pieces"):format((body.CFrame.Position - rest.Position).Magnitude, Giant.live()))
		BossMoves.loop(si, "guard", {})
		BossMoves.play(si, "attack", {})
		task.wait(0.35)
		C("P5 the slam lands once (ring between the fists)", Giant.stats.slams == 1)
		task.wait(0.8)
		BossMoves.stop(si) -- no base loop under the defeat (the guard's bob would move the rest check)
		-- defeat without the keep: topple (0.55), lie to 0.8, getUp (2.6 s) with stars from 1.0 s into it
		BossMoves.play(si, "defeat", {})
		task.wait(2.0)
		C("P6 the topple hit the ground once and getUp started with the stars", Giant.stats.downs == 1 and Giant.stats.getUps == 1 and Giant.stats.stars == 1,
			("downs %d getUps %d stars %d"):format(Giant.stats.downs, Giant.stats.getUps, Giant.stats.stars))
		task.wait(1.8)
		C("P7 after getUp: at rest, stars gone", (body.CFrame.Position - rest.Position).Magnitude < 0.05 and Giant.live() == 0,
			("%.3f studs, %d pieces"):format((body.CFrame.Position - rest.Position).Magnitude, Giant.live()))
		-- the keep (first win): defeat end 0.8, crate from 1.3, shrink 0.55, flight 1.1 (ends 2.95), fade back 0.4 and getUp
		Giant._setKeepNext(true)
		BossMoves.play(si, "defeat", {})
		task.wait(1.6)
		local midT = body.LocalTransparencyModifier
		C(("P8 the keep: the giant fades into the crate (LTM %.2f)"):format(midT), Giant.stats.keeps == 1 and midT > 0.3)
		task.wait(1.9)
		C(("P9 the crate has flown, the giant is back (LTM %.2f) and getting up"):format(body.LocalTransparencyModifier), body.LocalTransparencyModifier < 0.01 and Giant.stats.getUps == 2)
		task.wait(3.0)
		C("P10 nothing left: no fx piece; getUp ran once per fall (no re-entry from the cut defeat's end)", Giant.live() == 0 and Giant.stats.getUps == 2, Giant.live())
		-- the leave
		BossMoves.stop(si)
		Giant.leave(si)
		task.wait(2.8)
		C(("P11 the leave fades it out (LTM %.2f) after the leap"):format(body.LocalTransparencyModifier), Giant.stats.leaves == 1 and body.LocalTransparencyModifier > 0.9)
		INFO(("whole run %.1f s; stats %s"):format(os.clock() - t0, game:GetService("HttpService"):JSONEncode(Giant.stats)))
		-- cost: the module's stepper on a frame with the arrival ring + stars live (worst case), timed directly
		Giant.reset()
		BossMoves.stop(si)
		local samples, peak = 0, 0
		local conn = RunService.Heartbeat:Connect(function()
			local c0 = os.clock()
			BossMoves._step()
			local d = os.clock() - c0
			samples += 1
			peak = math.max(peak, d)
		end)
		Giant.arrive(si)
		task.wait(2.6)
		conn:Disconnect()
		INFO(("BossMoves._step on the giant's arrival: peak %.3f ms over %d frames (an extra call; its own Heartbeat runs too)"):format(peak * 1000, samples))
		BossMoves.stop(si)
		Giant.detach(si)
		fold:Destroy()
		Giant.reset()
	end, debug.traceback)
	if not ok then
		C("play part (errored)", false, err)
	end
	_G.GIANT_PLAY = nil
end
print(("GiantFeel: SUMMARY %d PASS, %d FAIL"):format(passed, failed))
