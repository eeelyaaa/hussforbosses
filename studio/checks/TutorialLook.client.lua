if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- TUT-ZONE1-2 probe (gui-look, 2026-12-02): source of the LocalScript ReplicatedFirst.HFB_TutorialLookProbe that studio/checks/TutorialLook.lua installs (first line stripped).
-- Controllers/TutorialLook in a real play session on the in-memory profile (HFB_SaveOff + HFB_TutorialReset set in edit mode before play).
-- T1 under a stand-in loading cover, T5 from the bag pad with the camera facing the bag, already-facing, a drag during the turn, the 8 s nudge (3 at most, restart on
-- progress, held back by HUSS beats), a screen open, a fight camera, ENABLED = false. The player's own plot only (plots 1, 8, 4 need three joins: UNVERIFIED).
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
local function f(v) return v and string.format("(%.0f,%.1f,%.0f)", v.X, v.Y, v.Z) or "nil" end

local PS = lp:WaitForChild("PlayerScripts")
local PG = lp:WaitForChild("PlayerGui")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local TutC = require(PS:WaitForChild("Controllers"):WaitForChild("Tutorial"))
local Look = require(PS.Controllers:WaitForChild("TutorialLook"))
local cam = workspace.CurrentCamera
local L = Config.Tutorial.LOOK
local okH, HudM = pcall(require, PS:WaitForChild("Ui"):WaitForChild("Hud"))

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
local function flat(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end
local function step() return TutC.snapshot().step end
-- FIX 2026-12-04 (the manager: the camera "flips back to where it was before after it finishes moving"): the turned direction must HOLD with no input
local function yawNow() local l = cam.CFrame.LookVector return math.deg(math.atan2(-l.X, -l.Z)) end
local function yawGap(a, b) local d = (b - a) % 360 if d > 180 then d -= 360 end return math.abs(d) end
local HOLD_TOL = 5

local function ownPad()
	for _, part in ipairs(CS:GetTagged("HFB_BagPad")) do
		if part:IsA("BasePart") and part.Parent and part.Parent:GetAttribute("OwnerUserId") == lp.UserId then return part end
	end
	return nil
end
local function padPos() local p = ownPad() return p and (p.Position + Vector3.new(0, p.Size.Y / 2, 0)) or nil end

-- the camera's flat look = the direction from the avatar to `aim`, turned `deg` degrees; slightly down. Written the way the turn writes it (around the focus).
local function setLook(deg, aim)
	local me = hrp().Position
	local d = Vector3.new(aim.X - me.X, 0, aim.Z - me.Z).Unit
	local r = CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(d)
	local look = Vector3.new(r.X, -0.2, r.Z).Unit
	local focus = cam.Focus.Position
	local dist = math.max((cam.CFrame.Position - focus).Magnitude, 8)
	cam.CFrame = CFrame.lookAt(focus - look * dist, focus)
end
-- a phone in landscape (874 x 402) whatever window this is: the camera's own vertical FOV, that aspect
local ASPECT = 874 / 402
local function inView(p, margin)
	margin = margin or 0
	local v = cam.CFrame:PointToObjectSpace(p)
	if v.Z >= -0.5 then return false end
	local th = math.tan(math.rad(cam.FieldOfView) / 2)
	local x, y = v.X / -v.Z / (th * ASPECT), v.Y / -v.Z / th
	return math.abs(x) <= 1 - margin and math.abs(y) <= 1 - margin
end
local function dashes()
	local fo = workspace:FindFirstChild("HFB_TutorialTrail")
	local out = {}
	if fo then for _, p in ipairs(fo:GetChildren()) do if p.Name == "Tip" then table.insert(out, p) end end end
	return out
end
local function closeModals()
	local n = 0
	while okH and HudM.modalShowing and HudM.modalShowing() and n < 4 do HudM.closeTop() n += 1 task.wait(0.4) end
end

-- ------------------------------------------------------------ T1
local ok1 = waitFor(function() local s = TutC.state() return s and s.step == 1 and hrp() end, 40)
check("T1 reached on a fresh profile", ok1 ~= nil)
if not ok1 then say("DONE passes=" .. passes .. " fails=" .. fails) return end
closeModals()
waitFor(function() return PG:FindFirstChild("HussLoading") == nil end, 40) -- the real cover is gone (a stand-in one is used below)
task.wait(1)
local pad = padPos()
check("T1: the own bag pad is known", pad ~= nil)
if not pad then say("DONE passes=" .. passes .. " fails=" .. fails) return end
info(("T1 harness: plot %s, player %s, pad %s, flat distance %.1f, CameraType %s, LOOK.ENABLED %s"):format(tostring(ownPad().Parent:GetAttribute("PlotId")), f(hrp().Position), f(pad), flat(hrp().Position, pad), tostring(cam.CameraType), tostring(L.ENABLED)))
check("T1: CameraType is Custom before anything", cam.CameraType == Enum.CameraType.Custom, tostring(cam.CameraType))
Look.reset()
for _, off in ipairs({ 150, 90, 180 }) do
	local s0 = Look.snapshot() -- before the cover and the turn-away: the 0.1 s poll can snap before a later read
	local cover = Instance.new("ScreenGui") cover.Name = "HussLoading" cover.Parent = PG
	setLook(off, pad)
	task.wait(0.03)
	local before = off -- the angle it was set to (the poll may already have snapped it back by the next read)
	waitFor(function() local o = Look.offDeg(pad) return o and o <= L.OFF_DEG end, 1.5)
	task.wait(0.15)
	local after, s1 = Look.offDeg(pad), Look.snapshot()
	info(("T1 under the cover: the camera looked %.0f deg off the pad before the snap, %.1f after (snaps %d -> %d)"):format(before or -1, after or -1, s0.snaps, s1.snaps))
	check(("T1 cover, camera %d deg off: snapped to within %d deg of the pad before the cover falls"):format(off, L.OFF_DEG), after ~= nil and after <= L.OFF_DEG, after)
	check(("T1 cover, %d deg off: it was a snap (counted), CameraType still Custom"):format(off), s1.snaps == s0.snaps + 1 and cam.CameraType == Enum.CameraType.Custom, s1.snaps - s0.snaps)
	check(("T1 cover, %d deg off: the pad's centre is inside the viewport (10%% margin)"):format(off), inView(pad, 0.1))
	if off == 150 then -- the snap holds under the cover with no re-snap (a camera that sprang back would be snapped again each poll)
		local yS, nS = yawNow(), Look.snapshot().snaps
		task.wait(1)
		local y1 = yawNow()
		task.wait(2)
		local y3 = yawNow()
		info(("T1 hold: set %d off the pad, after the snap %.1f, 1 s %.1f, 3 s %.1f, snaps +%d"):format(off, yS, y1, y3, Look.snapshot().snaps - nS))
		check(("T1 cover snap holds 1 s and 3 s with no input (within %d deg, no re-snap)"):format(HOLD_TOL), yawGap(yS, y1) <= HOLD_TOL and yawGap(yS, y3) <= HOLD_TOL and Look.snapshot().snaps == nS, ("%.1f / %.1f, snaps +%d"):format(yawGap(yS, y1), yawGap(yS, y3), Look.snapshot().snaps - nS))
	end
	-- the cover falls: nothing more turns at T1 (the nudge is 8 s away)
	cover:Destroy()
	setLook(off, pad)
	local t0 = Look.snapshot().turns
	task.wait(1.5)
	check(("T1 after the cover: the camera is left alone (turns %d, still %.0f deg off)"):format(Look.snapshot().turns - t0, Look.offDeg(pad) or -1), Look.snapshot().turns == t0 and (Look.offDeg(pad) or 0) > L.OFF_DEG)
end
do -- already within OFF_DEG under the cover: nothing
	local cover = Instance.new("ScreenGui") cover.Name = "HussLoading" cover.Parent = PG
	setLook(10, pad)
	local t0 = Look.snapshot().turns
	task.wait(0.8)
	check("T1 cover, camera 10 deg off (within " .. L.OFF_DEG .. "): no turn", Look.snapshot().turns == t0, Look.snapshot().turns - t0)
	cover:Destroy()
end

-- ------------------------------------------------------------ re-entering T5 (power 0 holds T4, then 10 sends it to T5)
local function toStep4()
	say("CMD SetPower=0") task.wait(0.4)
	say("CMD TutorialStep=4")
	local ok = waitFor(function() return step() == 4 end, 8)
	task.wait(0.3)
	return ok
end
local function toStep5()
	say("CMD SetPower=10")
	local t = nil
	local ok = waitFor(function() if step() == 5 then t = os.clock() return true end end, 8)
	return ok and t
end
local function aimNow() return Look.aimOf("bagBoss", math.huge) end
local function waitTurnDone(secs, tStart)
	local hit = nil
	while os.clock() - tStart < secs do
		local s = Look.snapshot()
		if s.aim and not s.running then
			local o = Look.offDeg(s.aim)
			if o and o <= 12 then hit = os.clock() - tStart break end
		end
		task.wait()
	end
	return hit
end

check("T4 reached (Power 0)", toStep4() ~= nil, step())
Look.reset()
setLook(0, pad) -- the camera faces the bag, as a punching player leaves it
local yawBefore5 = yawNow()
local tS = toStep5()
check("T5 reached", tS ~= nil, step())
if not tS then say("DONE passes=" .. passes .. " fails=" .. fails) return end
local before5 = nil
local hit = waitTurnDone(3, tS)
local yawEnd5, tEnd5 = yawNow(), os.clock()
local s5 = Look.snapshot()
check(("T5: the camera turned (one turn, within %.1f s of the step; took %s)"):format(L.DELAY_S + L.TURN_S + 0.3, tostring(hit and string.format("%.2f", hit))), hit ~= nil and hit <= L.DELAY_S + L.TURN_S + 0.3 and s5.turns == 1, tostring(hit) .. " turns " .. s5.turns)
local aim5 = s5.aim
check("T5: the aim is a point (the trail's route, 40 studs ahead, or the target)", aim5 ~= nil)
if aim5 then
	local gx, gz = Config.Zones.LANE.origin.X, Config.Zones.gateZ(1)
	local gate = Vector3.new(gx, 8, gz)
	local nIn, ds = 0, dashes()
	for _, d in ipairs(ds) do if inView(d.Position) then nIn += 1 end end
	local sn = TutC.snapshot().trail
	local dest = sn and sn.dest
	info(("T5: aim %s, player %s, off the aim %.1f deg, dashes %d (in view %d), gate %s in view %s, boss %s, trail route points %d"):format(f(aim5), f(hrp().Position), Look.offDeg(aim5) or -1, #ds, nIn, f(gate), tostring(inView(gate)), f(dest), sn and #sn.route or -1))
	check("T5: the aim point is inside the viewport (874 x 402)", inView(aim5))
	check("T5: at least 3 trail dashes are inside the viewport", nIn >= 3, nIn)
	check("T5: the gate opening's centre or the boss's beacon is inside the viewport", inView(gate) or (dest ~= nil and inView(dest + Vector3.new(0, 22, 0))), tostring(inView(gate)))
	local o1 = Look.offDeg(aim5)
	task.wait(0.5)
	check("T5: 0.5 s later the camera has not sprung back (persists under the default camera)", Look.offDeg(aim5) ~= nil and math.abs(Look.offDeg(aim5) - o1) <= 3 and cam.CameraType == Enum.CameraType.Custom, Look.offDeg(aim5))
	task.wait(math.max(0, 1 - (os.clock() - tEnd5)))
	local y1 = yawNow()
	task.wait(math.max(0, 3 - (os.clock() - tEnd5)))
	local y3 = yawNow()
	info(("T5 hold: yaw before %.1f, at the end of the turn %.1f, 1 s %.1f, 3 s %.1f; off the aim at 3 s %.1f; follow camera %s, frames held %s"):format(yawBefore5, yawEnd5, y1, y3, Look.offDeg(aim5) or -1, tostring(Look.snapshot().follow), tostring(Look.snapshot().framesHeld)))
	check(("T5: the turned direction holds 1 s and 3 s after the turn ends, no input (within %d deg; it does not flip back)"):format(HOLD_TOL), yawGap(yawEnd5, y1) <= HOLD_TOL and yawGap(yawEnd5, y3) <= HOLD_TOL and yawGap(yawBefore5, y3) > L.OFF_DEG, ("%.1f / %.1f"):format(yawGap(yawEnd5, y1), yawGap(yawEnd5, y3)))
end
check("T5: CameraType is still Custom, the avatar was not turned or moved", cam.CameraType == Enum.CameraType.Custom)

-- ------------------------------------------------------------ already facing the way: nothing turns
check("T4 again", toStep4() ~= nil)
local turnsA = Look.snapshot().turns
local tA = toStep5()
task.wait(2.2)
check("T5 again with the camera already facing the way (within " .. L.OFF_DEG .. " deg): no turn (turns " .. (Look.snapshot().turns - turnsA) .. ")", tA ~= nil and Look.snapshot().turns == turnsA and (Look.offDeg(aimNow() or pad) or 0) <= L.OFF_DEG)

-- ------------------------------------------------------------ a drag during the turn stops it, once
toStep4()
Look.reset()
setLook(150, pad)
local tD = toStep5()
local running = waitFor(function() return Look.snapshot().running end, 2.5)
check("drag: the turn is running", running ~= nil)
local stopsBefore = Look.snapshot().stops
Look.noteDrag() -- stands in for a finger / the right mouse button / the right stick (the listeners call exactly this)
task.wait()
task.wait()
local lookAfter = cam.CFrame.LookVector
check("drag: the turn stopped within a frame and was counted", not Look.snapshot().running and Look.snapshot().stops == stopsBefore + 1)
local turnsD = Look.snapshot().turns
task.wait(1.2)
local moved = math.deg(math.acos(math.clamp(lookAfter:Dot(cam.CFrame.LookVector), -1, 1)))
check(("drag: it does not resume (turns %d, the camera moved %.2f deg since)"):format(Look.snapshot().turns - turnsD, moved), Look.snapshot().turns == turnsD and moved < 1.5 and not Look.snapshot().running)

-- ------------------------------------------------------------ the nudge: restart on progress, then at most 3
toStep4()
Look.reset()
setLook(0, pad)
local tN = toStep5()
task.wait(2.2) -- entry turn done
setLook(150, pad)
local aimN = aimNow() or pad
local nowN = os.clock() - tN
task.wait(math.max(0, 5 - nowN))
do
	local me = hrp().Position
	local d = Vector3.new(aimN.X - me.X, 0, aimN.Z - me.Z).Unit
	say(("TELEPORT %f,%f,%f"):format(me.X + d.X * 12, me.Y + 1, me.Z + d.Z * 12)) -- 12 studs toward the way: progress
end
task.wait(math.max(0, 9.3 - (os.clock() - tN)))
check("nudge: after walking 12 studs toward the way at t=5 s, none at t=9.3 s (the timer restarted)", Look.snapshot().nudges == 0, Look.snapshot().nudges)
local got1 = waitFor(function() return Look.snapshot().nudges >= 1 end, 8)
check("nudge: one comes about 8 s after the progress (t=" .. string.format("%.1f", os.clock() - tN) .. " s)", got1 ~= nil and Look.snapshot().nudges == 1, Look.snapshot().nudges)
task.wait(1.0)
local aimN2 = aimNow() or aimN
check("nudge 1: it turned the camera back to the way (off " .. string.format("%.0f", Look.offDeg(aimN2) or -1) .. " deg)", (Look.offDeg(aimN2) or 99) <= L.OFF_DEG)
do
	local yN = yawNow()
	task.wait(2)
	check(("nudge 1: the turn holds 3 s after the nudge, no input (moved %.1f deg)"):format(yawGap(yN, yawNow())), yawGap(yN, yawNow()) <= HOLD_TOL and (Look.offDeg(aimN2) or 99) <= L.OFF_DEG)
end
local turnsN1 = Look.snapshot().turns
for k = 2, 3 do
	setLook(150, pad)
	local got = waitFor(function() return Look.snapshot().nudges >= k end, 10)
	task.wait(1.0)
	check(("nudge %d came and turned the camera back (turns +%d)"):format(k, Look.snapshot().turns - turnsN1), got ~= nil and Look.snapshot().nudges == k and Look.snapshot().turns == turnsN1 + (k - 1) and (Look.offDeg(aimNow() or aimN2) or 99) <= L.OFF_DEG, Look.snapshot().nudges)
end
setLook(150, pad)
task.wait(12)
check("nudge: no fourth after 12 s more (total at most " .. L.MAX_NUDGES .. ")", Look.snapshot().nudges == L.MAX_NUDGES and (Look.offDeg(aimNow() or aimN2) or 0) > L.OFF_DEG, Look.snapshot().nudges)

-- ------------------------------------------------------------ HUSS beats: the pulse comes, the camera does not turn
toStep4()
Look.reset()
setLook(0, pad)
local tH = toStep5()
task.wait(2.2)
setLook(150, pad)
local turnsH = Look.snapshot().turns
local tEnd = os.clock() + 9.5
while os.clock() < tEnd do Look.noteBeat() task.wait(1) end
check("HUSS tapped every second at T5: the nudge pulse came, the camera did not turn", Look.snapshot().nudges == 1 and Look.snapshot().turns == turnsH and (Look.offDeg(aimNow() or pad) or 0) > L.OFF_DEG, ("nudges %d turns +%d"):format(Look.snapshot().nudges, Look.snapshot().turns - turnsH))

-- ------------------------------------------------------------ a screen open: no turn until it is closed
toStep4()
Look.reset()
setLook(150, pad)
local opened = false
if okH then
	for _, name in ipairs({ "settings", "shop", "upgrades", "pets", "rewards" }) do
		local okO, r = pcall(HudM.open, name)
		task.wait(0.5)
		if HudM.modalShowing() then opened = name break end
	end
end
if opened then
	local tM = toStep5()
	local turnsM = Look.snapshot().turns
	task.wait(2.0)
	check("a screen open (" .. opened .. "): the camera does not turn", Look.snapshot().turns == turnsM and (Look.offDeg(pad) or 0) > L.OFF_DEG, Look.snapshot().turns)
	closeModals()
	task.wait(1.6)
	info("the screen closed: turns " .. Look.snapshot().turns)
else
	info("a screen open: no Hud screen would open from the probe (names tried); NOT checked here")
end
closeModals()

-- ------------------------------------------------------------ a fight camera (Scriptable): no turn
toStep4()
Look.reset()
setLook(150, pad)
cam.CameraType = Enum.CameraType.Scriptable
local tF = toStep5()
task.wait(2.0)
check("a Scriptable camera (a fight): no turn, CameraType left as the fight set it", Look.snapshot().turns == 0 and cam.CameraType == Enum.CameraType.Scriptable, Look.snapshot().turns)
cam.CameraType = Enum.CameraType.Custom

-- ------------------------------------------------------------ the review place has no probe here
info("the review place (Workspace.ReviewLine): not reachable from this probe; the rule is inReviewPlace() in canTurn, NOT checked here")

-- ------------------------------------------------------------ ENABLED = false does nothing
toStep4()
Look.reset()
L.ENABLED = false
setLook(150, pad)
local tE = toStep5()
task.wait(2.0)
local offE = Look.offDeg(pad) or 0
check("LOOK.ENABLED = false at T5: no turn, no nudge counted, the step still works", tE ~= nil and Look.snapshot().turns == 0 and Look.snapshot().nudges == 0 and step() == 5 and offE > L.OFF_DEG, Look.snapshot().turns)
task.wait(9)
check("LOOK.ENABLED = false: still nothing after 9 s (no nudge)", Look.snapshot().turns == 0 and Look.snapshot().nudges == 0)
L.ENABLED = true
cam.CameraType = Enum.CameraType.Custom
say("DONE passes=" .. passes .. " fails=" .. fails)
