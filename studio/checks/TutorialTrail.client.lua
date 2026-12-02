if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- TUT-ZONE1 probe: source of the LocalScript ReplicatedFirst.HFB_TutorialTrailProbe that studio/checks/TutorialTrail.lua installs (first line stripped).
-- A fresh in-memory profile (HFB_SaveOff + HFB_TutorialReset set in edit mode before play). Walks the tutorial's world steps the way the server's
-- hooks allow and reads the trail, the arrow, the edge pointer and the distance from the client.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ev = RS:WaitForChild("TutorialTrailProbe", 30)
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
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local TutC = require(PS:WaitForChild("Controllers"):WaitForChild("Tutorial"))
local Trail = require(PS.Controllers:WaitForChild("TutorialTrail"))
local ArrowC = require(PS.Controllers:WaitForChild("Arrow"))
local TutUi = require(PS:WaitForChild("Ui"):WaitForChild("Tutorial"))
local cam = workspace.CurrentCamera
local T = Config.Tutorial.TRAIL

local function hrp() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function waitFor(fn, secs)
	local t = os.clock()
	while os.clock() - t < secs do
		local ok, v = pcall(fn)
		if ok and v then return v end
		task.wait(0.1)
	end
	return nil
end
local function markers()
	local fo = workspace:FindFirstChild("HFB_TutorialTrail")
	local out = {}
	if fo then for _, p in ipairs(fo:GetChildren()) do if p.Name == "Tip" then table.insert(out, p) end end end
	return out
end
local function flat(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end

-- TRAIL FIX (gui-trailfix, 2026-12-02): the dashes the manager saw around the walking player. Every dash: none within CLEAR_STUDS of the player,
-- flat (up-vector within 3 degrees of Y), one yellow (tip) over one ink slab, and no leftover parts (the folder holds exactly 2 per shown dash).
local Skin = require(RS.Shared.Skin)
local function clean(label)
	local me = hrp().Position
	local fo = workspace:FindFirstChild("HFB_TutorialTrail")
	local snap = Trail.snapshot()
	local near, tilt, odd, parts = math.huge, 0, 0, 0
	if fo then
		for _, p in ipairs(fo:GetChildren()) do
			parts += 1
			if p.Name == "Tip" or p.Name == "Ink" then
				near = math.min(near, flat(p.Position, me))
				tilt = math.max(tilt, math.deg(math.acos(math.clamp(p.CFrame.UpVector.Y, -1, 1))))
				local want = if p.Name == "Tip" then Skin.Tokens.colors.arrowYellow else Skin.Tokens.colors.ink
				if p.Color ~= want then odd += 1 end
			else
				odd += 1
			end
		end
	end
	check(label .. ": no dash within " .. T.CLEAR_STUDS .. " studs of the player", near >= T.CLEAR_STUDS - 0.01, near)
	check(label .. ": every dash is flat (max tilt " .. string.format("%.2f", tilt) .. " deg)", tilt <= 3, tilt)
	check(label .. ": no non-yellow tip, no stray part", odd == 0, odd)
	check(label .. ": no leftover parts (" .. parts .. " parts, " .. snap.shown .. " dashes)", parts == snap.shown * 2, parts)
end

-- the trail's geometry against the player and the target
local function geometry(label, wantNav)
	local me = hrp().Position
	local snap = Trail.snapshot()
	info(("%s: trail key=%s kind=%s shown=%d route=%d dest=%s player=%s"):format(label, tostring(snap.key), snap.kind, snap.shown, #snap.route, f(snap.dest), f(me)))
	local ms = markers()
	clean(label)
	check(label .. ": dashes are on the ground", #ms >= 1 or (snap.dest and flat(me, snap.dest) < T.FIRST_STUDS + (T.STOP[snap.key] or T.STOP_STUDS) + 1), "markers " .. #ms)
	if #ms >= 1 and snap.dest then
		table.sort(ms, function(a, b) return flat(a.Position, me) < flat(b.Position, me) end)
		check(label .. ": the nearest dash is ahead, within " .. (T.FIRST_STUDS + T.SPACING + 3) .. " studs of the player", flat(ms[1].Position, me) <= T.FIRST_STUDS + T.SPACING + 3, flat(ms[1].Position, me))
		local worstY = 0
		for _, m in ipairs(ms) do worstY = math.max(worstY, math.abs(m.Position.Y - (me.Y - 3))) end
		check(label .. ": no dash floats or sinks (within 4 studs of the player's feet height)", worstY <= 4, worstY)
		-- the dashes get closer to the target going along the route: the farthest dash is nearer the target than the player is (flat), unless it bends
		local far = ms[#ms]
		info(("%s: dashes=%d nearest=%.1f farthest=%.1f from the player; farthest to dest %.1f (player to dest %.1f)"):format(label, #ms, flat(ms[1].Position, me), flat(far.Position, me), flat(far.Position, snap.dest), flat(me, snap.dest)))
	end
	if wantNav ~= nil then check(label .. ": route kind " .. tostring(wantNav), snap.kind == wantNav, snap.kind) end
	return snap, ms
end

-- ------------------------------------------------------------ T1
local ok1 = waitFor(function() local s = TutC.state() return s and s.step == 1 and hrp() end, 40)
check("T1 reached on a fresh profile", ok1 ~= nil)
if not ok1 then say("DONE passes=" .. passes .. " fails=" .. fails) return end
task.wait(1)
do -- PRESAVE2 (2026-12-03): a screen opened at the join (the daily Rewards pop-up fires for the join's first profile, BEFORE StandIn moves the
	-- player and HFB_TutorialReset puts it at step 1; a real new player's pop-up is held by the server during the tutorial, TUT-FIX-2) hides the
	-- trail and the pointer (REL-PT-1). Close it, as the player would, and say so.
	local okH, HudM = pcall(require, PS.Ui.Hud)
	local n = 0
	while okH and HudM.modalShowing and HudM.modalShowing() and n < 4 do
		local top = HudM.topModal and HudM.topModal()
		info("T1 harness: a screen was open at the join (" .. tostring(top and (top.name or top.frame and top.frame.Name)) .. "): closed")
		HudM.closeTop()
		n += 1
		task.wait(0.5)
	end
end
waitFor(function() return Trail.snapshot().key == "bagPad" end, 6)
local s1 = Trail.snapshot()
check("T1: the trail is aimed at the bag pad", s1.key == "bagPad", s1.key)
task.wait(1.5)
geometry("T1 spawn")

-- ------------------------------------------------------------ T5
say("CMD SetPower=10")
task.wait(0.5)
say("CMD TutorialStep=5")
local ok5 = waitFor(function() return TutC.snapshot().step == 5 and Trail.snapshot().key == "bagBoss" end, 8)
check("T5 reached and the trail is aimed at the boss", ok5 ~= nil, TutC.snapshot().step .. " " .. tostring(Trail.snapshot().key))
task.wait(2.5)
local snap5, ms5 = geometry("T5 hub")
local snapT = TutC.snapshot()
check("T5: the arrow aims as the tutorial's boss arrow", snapT.arrowOwner == "tutorial" and snapT.arrowName == "boss", tostring(snapT.arrowOwner) .. "/" .. tostring(snapT.arrowName))
local gz = Config.Zones.gateZ(1)
local gx = Config.Zones.LANE.origin.X
-- the route crosses the gate line inside the opening
local crossX = nil
local route = snap5.route
for i = 1, #route - 1 do
	local a, b = route[i], route[i + 1]
	if (a.Z - gz) * (b.Z - gz) <= 0 and a.Z ~= b.Z then
		crossX = a.X + (b.X - a.X) * ((gz - a.Z) / (b.Z - a.Z))
		break
	end
end
local me = hrp().Position
if me.Z < gz - 2 and snap5.dest and snap5.dest.Z > gz + 2 then
	check("T5: the route passes the gate line at the gate opening (" .. Config.Zones.ROAM.VIEW.GATE_HALF .. " studs either side of the lane)", crossX ~= nil and math.abs(crossX - gx) <= Config.Zones.ROAM.VIEW.GATE_HALF, crossX)
else
	info("T5: the player is not in the hub or the boss is not past the gate; crossing not tested (me " .. f(me) .. " dest " .. f(snap5.dest) .. ")")
end

-- edge pointer and distance: look away from the boss, then at it
local dest = snap5.dest
if dest then
	local eye = cam.CFrame.Position
	cam.CameraType = Enum.CameraType.Scriptable
	local away = (eye - dest) * Vector3.new(1, 0, 1)
	cam.CFrame = CFrame.lookAt(eye, eye + (away.Magnitude > 1 and away.Unit or Vector3.new(0, 0, -1)))
	task.wait(0.6)
	local u = TutUi.snapshot()
	do -- PRESAVE (2026-12-02): what the overlay sees when the pointer is missing (a screen up hides it, REL-PT-1)
		local okH, HudM = pcall(require, PS.Ui.Hud)
		local top = okH and HudM.topModal and HudM.topModal()
		local names = {}
		if okH and HudM.openPanels then for _, r in ipairs(HudM.openPanels()) do table.insert(names, tostring(r.name)) end end
		info(("T5 overlay: dimHidden=%s modalShowing=%s top=%s rects=%s step=%s"):format(tostring(TutUi.dimHidden()), tostring(okH and HudM.modalShowing()), tostring(top and (top.name or top.frame and top.frame.Name)), table.concat(names, ","), tostring((TutC.state() or {}).step)))
	end
	check("T5 looking away: the edge pointer shows", u.pointer ~= nil, tostring(u.pointer))
	check("T5 looking away: the distance in studs shows beside it", u.dist ~= nil and string.find(u.dist, "STUDS") ~= nil, tostring(u.dist))
	check("T5 looking away: no screen arrow", not u.arrowShown)
	cam.CFrame = CFrame.lookAt(eye, dest + Vector3.new(0, 4, 0))
	task.wait(0.6)
	u = TutUi.snapshot()
	local d = flat(hrp().Position, dest)
	check("T5 looking at the boss: the arrow shows (far) with the distance", (u.arrowShown and (d <= Config.Funnel.TUT_UI.ARROW_CLOSE_STUDS or u.dist ~= nil)) or u.pointer ~= nil, tostring(u.arrowShown) .. " " .. tostring(u.dist) .. " d=" .. math.floor(d))
	info("T5 on screen: arrow=" .. tostring(u.arrowShown) .. " side=" .. tostring(u.arrowSide) .. " dist=" .. tostring(u.dist) .. " pointer=" .. tostring(u.pointer ~= nil))
	cam.CameraType = Enum.CameraType.Custom
end

-- the player wanders: sideways 70 studs, the trail is re-laid from there
local before = Trail.snapshot().origin
say(("TELEPORT %f,%f,%f"):format(me.X + (me.X < gx and -1 or 1) * 40, me.Y + 1, me.Z - 20))
task.wait(0.4)
local moved = waitFor(function()
	local s = Trail.snapshot()
	return s.origin and before and (s.origin - before).Magnitude > 10
end, 5)
check("T5 wander: the route is laid again from where the player now stands", moved ~= nil)
task.wait(0.8)
geometry("T5 wandered")

-- through the gate: the dashes lead on to the boss
local gate = Vector3.new(gx, me.Y + 1, gz + 25)
say(("TELEPORT %f,%f,%f"):format(gate.X, gate.Y, gate.Z))
task.wait(2.5)
geometry("T5 past the gate")

-- the boss target changes (the server hands a tutorial player another boss, or none is known): the trail follows the arrow's point
local b0 = Trail.snapshot().dest
info("T5 dest now " .. f(b0))

-- ------------------------------------------------------------ T8 carry home (a boss on the head, step 8)
say("CMD GrantBoss=z1_t0")
task.wait(1)
say("CMD TutorialStep=8")
local ok8 = waitFor(function() return TutC.snapshot().step == 8 and Trail.snapshot().key ~= nil and Trail.snapshot().key ~= "bagBoss" end, 8)
check("T8 reached with a trail to the home spot", ok8 ~= nil, TutC.snapshot().step .. " " .. tostring(Trail.snapshot().key))
task.wait(2.5)
local s8 = geometry("T8 from the zone")
check("T8: the trail is aimed at the empty spot (or the dropped boss)", s8.key == "emptySpot" or s8.key == "droppedBoss", s8.key)
if s8.dest then
	local rt = s8.route
	local crossed = false
	for i = 1, #rt - 1 do if (rt[i].Z - gz) * (rt[i + 1].Z - gz) <= 0 then crossed = true end end
	info("T8: route points=" .. #rt .. " crosses the gate line=" .. tostring(crossed))
end

-- walking during T8 with the boss on the head: sample the trail every 0.15 s for 6 s while the character walks toward the target
if s8.dest then
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	local carried = 0
	local fx = workspace:FindFirstChild("HFB_ClientFx")
	if fx then for _, m in ipairs(fx:GetChildren()) do if m:GetAttribute("CarryUid") then carried += 1 end end end
	info("T8 walk: carried boss copies in HFB_ClientFx = " .. carried)
	local worst = { near = math.huge, tilt = 0, odd = 0, leftover = 0, n = 0 }
	if hum then hum:MoveTo(s8.dest) end
	local t = os.clock()
	while os.clock() - t < 6 do
		task.wait(0.15)
		local fo = workspace:FindFirstChild("HFB_TutorialTrail")
		local me = hrp().Position
		local snap = Trail.snapshot()
		local parts = 0
		if fo then
			for _, p in ipairs(fo:GetChildren()) do
				parts += 1
				worst.near = math.min(worst.near, flat(p.Position, me))
				worst.tilt = math.max(worst.tilt, math.deg(math.acos(math.clamp(p.CFrame.UpVector.Y, -1, 1))))
				local want = if p.Name == "Tip" then Skin.Tokens.colors.arrowYellow else Skin.Tokens.colors.ink
				if p.Color ~= want then worst.odd += 1 end
			end
		end
		if parts ~= snap.shown * 2 then worst.leftover += 1 end
		worst.n += 1
	end
	check("T8 walking with a carried boss (" .. worst.n .. " samples): no dash within " .. T.CLEAR_STUDS .. " studs of the player", worst.near >= T.CLEAR_STUDS - 0.01, worst.near)
	check("T8 walking: every dash flat", worst.tilt <= 3, worst.tilt)
	check("T8 walking: every dash yellow over ink", worst.odd == 0, worst.odd)
	check("T8 walking: no leftover parts in any sample", worst.leftover == 0, worst.leftover)
end

-- rebuild and clear leave nothing behind
Trail.set({ key = "probeA", pos = function() return hrp().Position + Vector3.new(60, 0, 0) end })
task.wait(1)
clean("rebuild A")
Trail.set({ key = "probeB", pos = function() return hrp().Position + Vector3.new(0, 0, 70) end })
task.wait(1)
clean("rebuild B")
Trail.clear()
task.wait(0.3)
check("clear: the folder and every dash are gone", workspace:FindFirstChild("HFB_TutorialTrail") == nil and Trail.snapshot().shown == 0)

-- the no-progress flash does not error
Trail.pulse()
task.wait(0.3)
check("pulse runs", true)
say("DONE passes=" .. passes .. " fails=" .. fails)
