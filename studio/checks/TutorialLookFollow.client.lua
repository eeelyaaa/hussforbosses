if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- TUT-LOOK-HOLD probe (scripter, 2026-12-04; the manager: the T5 turn "flips back to where it was before after it finishes moving"). Source of the
-- LocalScript ReplicatedFirst.HFB_TutorialLookProbe that studio/checks/TutorialLook.lua installs when HFB_TutorialLookFollow = true (first line stripped).
-- The installer sets StarterPlayer.DevComputerCameraMovementMode = Follow for the run, so the mouse gets the same Follow camera a phone gets by default
-- (touch movement mode Default = Follow): the camera that undid the turn. Its removal puts UserChoice back.
-- A plain CFrame write does not stay on a Follow camera, so this probe points the camera away with Look._turnTo (the turn's own hold) and waits for it.
-- Measured per case: yaw before, at the end of the turn, 1 s, 3 s and 6 s after, with no input. Lines print as "TLOOK <line>".
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CS = game:GetService("CollectionService")
local ev = RS:WaitForChild("TutorialLookProbe", 30)
local lp = Players.LocalPlayer
local fails, passes = 0, 0
local function say(l) if ev then ev:FireServer(l) end end
local function check(label, ok, extra)
	if ok then passes += 1 else fails += 1 end
	say((ok and "PASS " or "FAIL ") .. label .. (extra ~= nil and (" (" .. tostring(extra) .. ")") or ""))
end
local function info(l) say("INFO " .. l) end

local PS = lp:WaitForChild("PlayerScripts")
local PG = lp:WaitForChild("PlayerGui")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local TutC = require(PS:WaitForChild("Controllers"):WaitForChild("Tutorial"))
local Look = require(PS.Controllers:WaitForChild("TutorialLook"))
local cam = workspace.CurrentCamera
local L = Config.Tutorial.LOOK
local okH, HudM = pcall(require, PS:WaitForChild("Ui"):WaitForChild("Hud"))
local TOL = 5

local function hrp() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function waitFor(fn, secs)
	local t = os.clock()
	while os.clock() - t < secs do
		local ok, v = pcall(fn)
		if ok and v then return v end
		task.wait(0.05)
	end
	return nil
end
local function step() return TutC.snapshot().step end
local function yawNow() local l = cam.CFrame.LookVector return math.deg(math.atan2(-l.X, -l.Z)) end
local function gap(a, b) local d = (b - a) % 360 if d > 180 then d -= 360 end return math.abs(d) end
local function closeModals()
	local n = 0
	while okH and HudM.modalShowing and HudM.modalShowing() and n < 4 do HudM.closeTop() n += 1 task.wait(0.4) end
end
local function padPos()
	for _, part in ipairs(CS:GetTagged("HFB_BagPad")) do
		if part:IsA("BasePart") and part.Parent and part.Parent:GetAttribute("OwnerUserId") == lp.UserId then
			return part.Position + Vector3.new(0, part.Size.Y / 2, 0)
		end
	end
	return nil
end
-- a point `deg` degrees round from the way to `aim`, 30 studs out
local function awayFrom(aim, deg)
	local me = hrp().Position
	local d = Vector3.new(aim.X - me.X, 0, aim.Z - me.Z).Unit
	return me + CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(d) * 30
end
-- point the camera away and wait until the camera itself holds it (the hold over)
local function pointAway(aim, deg)
	Look._turnTo(awayFrom(aim, deg), true)
	waitFor(function() local s = Look.snapshot() return not s.running and not s.settling end, 25)
	task.wait(0.3)
end
local function settleTrace(label, yBefore, aim)
	local yEnd, t0 = yawNow(), os.clock()
	local ys = {}
	for _, t in ipairs({ 1, 3, 6 }) do
		task.wait(math.max(0, t - (os.clock() - t0)))
		ys[t] = yawNow()
	end
	local s = Look.snapshot()
	info(("%s: yaw before %.1f, end of turn %.1f, 1 s %.1f, 3 s %.1f, 6 s %.1f; off the aim %.1f; follow %s, frames held %s, capped %s, still holding %s"):format(label, yBefore, yEnd, ys[1], ys[3], ys[6], aim and Look.offDeg(aim) or -1, tostring(s.follow), tostring(s.framesHeld), tostring(s.capped), tostring(s.settling)))
	check(("%s: the direction holds 1, 3 and 6 s after the turn, no input (within %d deg)"):format(label, TOL), gap(yEnd, ys[1]) <= TOL and gap(yEnd, ys[3]) <= TOL and gap(yEnd, ys[6]) <= TOL and gap(yBefore, ys[6]) > L.OFF_DEG, ("%.1f / %.1f / %.1f"):format(gap(yEnd, ys[1]), gap(yEnd, ys[3]), gap(yEnd, ys[6])))
	check(label .. ": after 6 s the default camera owns it (the hold is over, never capped)", not s.settling and not s.running and (s.capped or 0) == 0)
	return ys[6]
end

-- ------------------------------------------------------------ set-up
local ok1 = waitFor(function() local s = TutC.state() return s and s.step == 1 and hrp() end, 40)
check("Follow: T1 reached on a fresh profile", ok1 ~= nil)
if not ok1 then say("DONE passes=" .. passes .. " fails=" .. fails) return end
closeModals()
waitFor(function() return PG:FindFirstChild("HussLoading") == nil end, 40)
task.wait(1)
local pad = padPos()
info(("Follow harness: DevComputerCameraMode %s, CameraType %s, pad %s"):format(tostring(lp.DevComputerCameraMode), tostring(cam.CameraType), tostring(pad)))
check("Follow: the run is on a Follow camera (DevComputerCameraMode Follow) and the pad is known", lp.DevComputerCameraMode == Enum.DevComputerCameraMovementMode.Follow and pad ~= nil)
if not pad then say("DONE passes=" .. passes .. " fails=" .. fails) return end
do -- the bug itself, on the Follow camera: a plain write lasts one frame
	local y0 = yawNow()
	local focus = cam.Focus.Position
	local off = cam.CFrame.Position - focus
	cam.CFrame = CFrame.lookAt(focus + CFrame.Angles(0, math.rad(120), 0):VectorToWorldSpace(off), focus)
	task.wait(0.3)
	info(("Follow: a plain CFrame write of +120 deg: %.1f -> %.1f 0.3 s later (the camera undoes it: why the turn needs the hold)"):format(y0, yawNow()))
end

-- ------------------------------------------------------------ T1 under the cover: the snap holds
Look.reset()
task.wait(0.3) -- the poll re-enters the step first (a step entry stops a turn that has not drawn a frame yet)
pointAway(pad, 90)
info(("T1: pointed away, off the pad %.1f deg"):format(Look.offDeg(pad) or -1))
do
	local cover = Instance.new("ScreenGui") cover.Name = "HussLoading" cover.Parent = PG
	local yB, s0 = yawNow(), Look.snapshot().snaps
	waitFor(function() return Look.snapshot().snaps > s0 and not Look.snapshot().running end, 2)
	local nS = Look.snapshot().snaps
	settleTrace("T1 cover snap", yB, pad)
	check(("T1: one snap, no re-snap while the cover stayed up (snaps +%d)"):format(Look.snapshot().snaps - s0), nS == s0 + 1 and Look.snapshot().snaps == nS)
	check(("T1: the pad is within %d deg of the look"):format(L.OFF_DEG), (Look.offDeg(pad) or 99) <= L.OFF_DEG, Look.offDeg(pad))
	cover:Destroy()
end

-- ------------------------------------------------------------ T5: the eased turn holds (the manager's case)
say("CMD SetPower=0") task.wait(0.4)
say("CMD TutorialStep=4")
check("T4 reached", waitFor(function() return step() == 4 end, 8) ~= nil, step())
task.wait(0.3)
pointAway(pad, 0) -- facing the bag, as a punching player leaves it
Look.reset()
local yB5 = yawNow()
say("CMD SetPower=10")
local t5 = waitFor(function() return step() == 5 end, 8)
check("T5 reached", t5 ~= nil, step())
waitFor(function() return Look.snapshot().running end, 3)
waitFor(function() return not Look.snapshot().running end, 3)
local aim5 = Look.snapshot().aim
check("T5: one eased turn ran", Look.snapshot().turns == 1 and aim5 ~= nil, Look.snapshot().turns)
settleTrace("T5 turn", yB5, aim5)
check(("T5: the aim is within %d deg of the look 6 s after"):format(L.OFF_DEG), aim5 ~= nil and (Look.offDeg(aim5) or 99) <= L.OFF_DEG, aim5 and Look.offDeg(aim5))
check("T5: CameraType still Custom", cam.CameraType == Enum.CameraType.Custom)

-- ------------------------------------------------------------ the idle nudge turn holds
-- pointed away by a held snap (not waited out: the nudge may come first, which is the case to see); "before" = the view as the nudge starts
local n0 = Look.snapshot().nudges
Look._turnTo(awayFrom(aim5 or pad, 90), true)
local yBN = yawNow()
local gotN = waitFor(function() if Look.snapshot().nudges > n0 then yBN = yawNow() return true end yBN = yawNow() end, 12)
check("nudge: one came at T5 with no progress", gotN ~= nil, Look.snapshot().nudges)
if gotN then
	waitFor(function() return Look.snapshot().running end, 1)
	waitFor(function() return not Look.snapshot().running end, 3)
	settleTrace("nudge turn", yBN, aim5)
end

-- ------------------------------------------------------------ a drag during the hold ends it at once
pointAway(aim5 or pad, 90)
Look._turnTo(aim5 or pad, false)
local holding = waitFor(function() return Look.snapshot().settling end, 3)
check("drag: the hold is running after a turn", holding ~= nil)
local st0 = Look.snapshot().stops
Look.noteDrag()
task.wait()
check("drag: the hold stopped at once and was counted (nothing more is written; a real pan is the camera's own)", not Look.snapshot().settling and not Look.snapshot().running and Look.snapshot().stops == st0 + 1)

-- ------------------------------------------------------------ ENABLED = false: no turn at T5
say("CMD SetPower=0") task.wait(0.4)
say("CMD TutorialStep=4")
waitFor(function() return step() == 4 end, 8)
Look.reset()
L.ENABLED = false
say("CMD SetPower=10")
waitFor(function() return step() == 5 end, 8)
task.wait(2)
check("LOOK.ENABLED = false: no turn, no hold", Look.snapshot().turns == 0 and not Look.snapshot().settling and Look.snapshot().holds == 0)
L.ENABLED = true
say("DONE passes=" .. passes .. " fails=" .. fails)
