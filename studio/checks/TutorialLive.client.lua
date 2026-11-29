if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 TUT-FIX (scripter-tutfix, 2026-11-29): the tutorial in a REAL play session, read from the CLIENT. Source of the LocalScript
-- ReplicatedFirst.HFB_TutorialLive that studio/checks/TutorialLive.lua installs (first line stripped). This is the check that would
-- have caught the G2 bug (the join's Tutorial.State was lost: the overlay was never drawn; ScreensTutorial passed 6058 rows in edit
-- mode because it calls the overlay directly). Lines go to the server (RemoteEvent ReplicatedStorage.TutorialLive).
-- Workspace attribute TutorialLiveMode (set in edit mode before play; not a game hook, removed after):
--   "walk"   (default) a fresh in-memory profile (HFB_SaveOff) plays ALL 14 steps as a player would: walks onto the bag pad, a one-huss
--            release, a three, Power to the goal, walks to the Bag Brute, counters the 2.0 s wind-up, wins, carries home, places,
--            collects, opens the boss panel and upgrades, opens Upgrades, waits through Pets/Rebirth, presses CLAIM. At every step:
--            L  the overlay is drawn (screen steps: dim + hole + rim + bouncing arrow; world steps: the vignette + the voxel arrow)
--            H  each hole against its real target (a GUI target's AbsolutePosition/Size + HOLE_PAD; a world point's projection): <= 4 px
--            W  the voxel arrow over the right world point (<= 1.5 studs flat)
--            S  the speech plate's line (the Names key's text), fitting (TextFits) and inside the screen; Skip only from T5
--            C  the step completes on the player's action
--            V  the GUI holes and the plate again at 874x402 and 640x300 (the HUD's and the overlay's viewport override) and desktop
--            Z  zone cards: one on the way into zone 1, none on the way out
--            E  after CLAIM: nothing of the tutorial left on screen (dim, plate, arrow, voxel arrow); Rewards opened
--   "skip"   T5 (HFB_TutorialStep 5 through the server listener), the Skip button, its confirm, SKIP: everything cleared, done
--   "watch"  draws nothing itself: reports every State and what is drawn each second (the rejoin / done-profile runs drive the server)
-- Every hole and rect is compared in SCREEN px (a gui that does not IgnoreGuiInset is moved by the inset), so an inset bug shows.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
local GuiService = game:GetService("GuiService")
local CollectionService = game:GetService("CollectionService")
local ev = RS:WaitForChild("TutorialLive", 30)
local lp = Players.LocalPlayer
local T0 = os.clock()
local fails, passes = 0, 0
local function say(line) if ev then ev:FireServer(line) end end
local function check(label, ok, extra)
	if ok then passes += 1 else fails += 1 end
	say((ok and "PASS " or "FAIL ") .. label .. (extra ~= nil and (" (" .. tostring(extra) .. ")") or ""))
end
local function info(l) say("INFO " .. l) end
LogService.MessageOut:Connect(function(msg, kind)
	if kind == Enum.MessageType.MessageWarning or kind == Enum.MessageType.MessageError then
		say("LOG " .. kind.Name .. " " .. string.sub(msg, 1, 240))
	end
end)

local MODE = workspace:GetAttribute("TutorialLiveMode")
if MODE ~= "walk" and MODE ~= "skip" and MODE ~= "watch" then
	return -- installed but not armed: a probe left in the place does nothing
end
local states = {} -- every State the probe heard
local function cmd(hook, value) say("CMD " .. hook .. "=" .. tostring(value)) end

local function main()
	local ps = lp:WaitForChild("PlayerScripts")
	local C = ps:WaitForChild("Controllers", 30)
	local U = ps:WaitForChild("Ui", 30)
	local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
	local Net = require(RS.Shared.Net)
	local Skin = require(RS.Shared.Skin)
	local Ctl = require(C:WaitForChild("Tutorial"))
	local Arrow = require(C:WaitForChild("Arrow"))
	local FightC = require(C:WaitForChild("Fight"))
	local CarryC = require(C:WaitForChild("Carry"))
	local BV = require(C:WaitForChild("BossVisuals"))
	local Ui = require(U:WaitForChild("Tutorial"))
	local Hud = require(U:WaitForChild("Hud"))
	local Kit = require(U:WaitForChild("Kit"))
	local HB = require(U:WaitForChild("HussButton"))
	local HBar = require(U:WaitForChild("HussBar"))
	local ZC = require(U:WaitForChild("ZoneCard"))
	local BossPanel = require(U:WaitForChild("BossPanel"))
	local TU = Config.Funnel.TUT_UI
	local STEPS = Config.Tutorial.STEPS
	local NT = Skin.Names.ui.tutorial
	Net.get("Tutorial", "State").OnClientEvent:Connect(function(s)
		if typeof(s) == "table" then
			table.insert(states, { t = os.clock() - T0, step = s.step, done = s.done })
			say(("STATE step=%s done=%s sub=%s t=%.1f"):format(tostring(s.step), tostring(s.done), tostring(s.sub), os.clock() - T0))
		end
	end)
	local char = lp.Character or lp.CharacterAdded:Wait()
	local root = char:WaitForChild("HumanoidRootPart", 20)
	local cam = workspace.CurrentCamera

	-- ------------------------------------------------ helpers
	local function hook(name, v) workspace:SetAttribute("HFB_" .. name, v) end -- client hooks: read locally by the client
	local function stepNow(): number
		local s = Ctl.state()
		if not s or s.done == true then return 0 end
		return tonumber(s.step) or 0
	end
	local function waitStep(want: number, timeout: number): boolean
		local t = os.clock()
		while os.clock() - t < timeout do
			if stepNow() == want or (want == 0 and Ctl.state() and Ctl.state().done == true) then return true end
			task.wait(0.1)
		end
		return false
	end
	local function waitFor(fn, timeout: number): boolean
		local t = os.clock()
		while os.clock() - t < timeout do
			local ok, v = pcall(fn)
			if ok and v then return true end
			task.wait(0.1)
		end
		return false
	end
	local function tp(pos: Vector3)
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	end
	-- walking (a carrier may not teleport: Systems/Carry pulls it back): the path, waypoint by waypoint, as a player would walk it
	local hum = char:WaitForChild("Humanoid", 10)
	local function walkTo(pos: Vector3, timeout: number): boolean
		local PFS = game:GetService("PathfindingService")
		local t = os.clock()
		local path = PFS:CreatePath({ AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(function() path:ComputeAsync(root.Position, pos) end)
		local wps = (ok and path.Status == Enum.PathStatus.Success) and path:GetWaypoints() or nil
		if not wps then
			info("walk: no path (" .. tostring(path.Status) .. "), walking straight")
			wps = { { Position = pos, Action = Enum.PathWaypointAction.Walk } }
		end
		for _, w in ipairs(wps) do
			if os.clock() - t > timeout then return false end
			if w.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
			hum:MoveTo(w.Position)
			local t1 = os.clock()
			while os.clock() - t1 < 6 and os.clock() - t < timeout do
				local d = Vector2.new(root.Position.X - w.Position.X, root.Position.Z - w.Position.Z).Magnitude
				if d < 3 then break end
				task.wait(0.1)
			end
		end
		return Vector2.new(root.Position.X - pos.X, root.Position.Z - pos.Z).Magnitude < 6
	end
	local function own(tag: string, spot: number?, glowOnly: boolean?)
		for _, p in ipairs(CollectionService:GetTagged(tag)) do
			local plot = p.Parent
			if p:IsA("BasePart") and plot and plot:GetAttribute("OwnerUserId") == lp.UserId and (spot == nil or p:GetAttribute("SpotIndex") == spot) then
				if not glowOnly or p:GetAttribute("Glow") == true then return p end
			end
		end
		return nil
	end
	local function top(p: BasePart): Vector3 return p.Position + Vector3.new(0, p.Size.Y / 2, 0) end
	local function screenRect(o: GuiObject)
		-- AbsolutePosition is measured from the top-left BELOW the inset for every ScreenGui (an IgnoreGuiInset root at the screen's
		-- top reads y = -inset: measured in this check's first run, 58 px in Studio), so the screen point is AbsolutePosition + inset
		local off = GuiService:GetGuiInset()
		local p, a = o.AbsolutePosition + off, o.AbsoluteSize
		return { x0 = p.X, y0 = p.Y, x1 = p.X + a.X, y1 = p.Y + a.Y }
	end
	local function fmt(r) return r and ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) or "nil" end
	local function holesScreen()
		local snap = Ui.snapshot()
		local ro = Ui.root()
		if not ro then return {}, snap end
		local o = screenRect(ro)
		local s = Kit.scale()
		local out = {}
		for _, h in ipairs(snap.holes or {}) do
			local c = h.cur
			table.insert(out, { x0 = o.x0 + c.x0 * s, y0 = o.y0 + c.y0 * s, x1 = o.x0 + c.x1 * s, y1 = o.y0 + c.y1 * s })
		end
		return out, snap
	end
	local function maxDiff(a, b) return math.max(math.abs(a.x0 - b.x0), math.abs(a.y0 - b.y0), math.abs(a.x1 - b.x1), math.abs(a.y1 - b.y1)) end
	local function centreDiff(a, b)
		return (Vector2.new((a.x0 + a.x1) / 2, (a.y0 + a.y1) / 2) - Vector2.new((b.x0 + b.x1) / 2, (b.y0 + b.y1) / 2)).Magnitude
	end
	-- the hole a GUI target should get, in screen px
	local function expectGui(o: GuiObject)
		local r = screenRect(o)
		local p = TU.HOLE_PAD * Kit.scale()
		return { x0 = r.x0 - p, y0 = r.y0 - p, x1 = r.x1 + p, y1 = r.y1 + p }
	end
	local function project(v: any)
		local pts = {}
		if typeof(v) == "Vector3" then
			pts = { v }
		elseif typeof(v) == "Instance" and v:IsA("Model") then
			local cf, size = v:GetBoundingBox()
			for _, sx in ipairs({ -0.5, 0.5 }) do for _, sy in ipairs({ -0.5, 0.5 }) do for _, sz in ipairs({ -0.5, 0.5 }) do
				table.insert(pts, (cf * CFrame.new(size.X * sx, size.Y * sy, size.Z * sz)).Position)
			end end end
		else
			return nil
		end
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		for _, p in ipairs(pts) do
			local q = cam:WorldToViewportPoint(p)
			if q.Z > 0 then x0, y0, x1, y1 = math.min(x0, q.X), math.min(y0, q.Y), math.max(x1, q.X), math.max(y1, q.Y) end
		end
		if x0 == math.huge then return nil end
		return { x0 = x0, y0 = y0, x1 = x1, y1 = y1 }
	end
	-- each expected rect matched to its nearest drawn hole
	local function matchHoles(tag: string, expects: { any }, mode: string)
		local holes = holesScreen()
		for _, e in ipairs(expects) do
			local best, bd = nil, math.huge
			for _, h in ipairs(holes) do
				local d = if mode == "centre" then centreDiff(h, e.r) else maxDiff(h, e.r)
				if d < bd then best, bd = h, d end
			end
			check(("%s H hole on %s within 4 px"):format(tag, e.name), best ~= nil and bd <= 4, ("%s %.1f px: hole %s target %s"):format(mode, bd, fmt(best), fmt(e.r)))
		end
	end
	-- key = the Names.ui.tutorial key this step must say (nil: no plate). The drawn line must be the controller's filled line and
	-- carry the key's own words (its text up to the first {placeholder}).
	local function plateCheck(tag: string, key: string?)
		local snap = Ui.snapshot()
		local gui = lp.PlayerGui:FindFirstChild("HFB_Tutorial")
		local lab = gui and gui:FindFirstChild("Line", true)
		if key == nil then
			check(tag .. " S no speech plate on this step", snap.plate == nil, snap.line)
			return
		end
		local tmpl = NT[key] or ("<no Names key " .. key .. ">")
		local lit = string.split(tmpl, "{")[1] or ""
		lit = string.upper((string.gsub(lit, "%s+$", "")))
		local filled = string.upper(Ctl.snapshot().line or "")
		check(tag .. " S the line is the step's text (" .. key .. ")", snap.line ~= "" and snap.line == filled and string.find(snap.line, lit, 1, true) ~= nil, snap.line)
		local fits = lab and lab:IsA("TextLabel") and lab.TextFits
		local pr = snap.plate
		local rs = snap.rootSize
		local inside = pr and rs and pr.x0 >= -0.5 and pr.y0 >= -0.5 and pr.x1 <= rs.X + 0.5 and pr.y1 <= rs.Y + 0.5
		check(tag .. " S the line fits its plate and the plate is on screen", fits == true and inside == true, ("fits %s plate %s root %s"):format(tostring(fits), fmt(pr), tostring(rs)))
	end
	local function fillKey(key: string): string
		local t = NT[key] or ""
		return t
	end
	local VPS = { { "874x402", Vector2.new(874, 402) }, { "640x300", Vector2.new(640, 300) } }
	local function atSizes(tag: string, fn)
		fn(tag .. " [desktop]")
		for _, v in ipairs(VPS) do
			Hud.setViewport(v[2], false)
			Ui.setViewport(v[2], false)
			task.wait(0.6)
			fn(tag .. " [" .. v[1] .. "]")
		end
		Hud.setViewport(nil, nil)
		Ui.setViewport(nil, nil)
		task.wait(0.4)
	end
	local function overlayCheck(tag: string, n: number)
		local snap = Ui.snapshot()
		local row = STEPS[n]
		local kind = row.kind
		if n == 4 or n == 5 or n == 7 or n == 8 or n == 9 or n == 10 then kind = "world" end
		if kind == "screen" and n ~= 14 then
			local want = (n == 6) and 0.4 or Config.Tutorial.DIM
			check(tag .. " L screen step: dimmed with a hole and the bouncing arrow", snap.active and math.abs(snap.dimLevel - want) < 0.02 and #snap.holes >= 1 and snap.dimFrames > 0 and snap.arrowShown,
				("dim %.2f holes %d frames %d arrow %s"):format(snap.dimLevel, #snap.holes, snap.dimFrames, tostring(snap.arrowShown)))
		elseif n ~= 14 then
			check(tag .. " L world step: the vignette, no full dim", snap.active and snap.vigLevel > 0.2 and snap.dimLevel < 0.01, ("vig %.2f dim %.2f"):format(snap.vigLevel, snap.dimLevel))
		end
		check(tag .. " S Skip shown only from T5", snap.skipShown == (n >= Config.Tutorial.SKIP_FROM and n < 14), snap.skipShown)
		return snap
	end
	local function arrowCheck(tag: string, want: Vector3?, name: string?)
		task.wait(0.3)
		local a = Arrow.snapshot()
		if want == nil then
			check(tag .. " W no voxel arrow from the tutorial", a.owner ~= "tutorial", a.owner)
			return
		end
		local d = a.shown and Vector2.new(a.x - want.X, a.z - want.Z).Magnitude or math.huge
		check(tag .. " W the voxel arrow stands over " .. tostring(name), a.shown and a.owner == "tutorial" and d <= 1.5 and a.y > want.Y, ("shown %s owner %s at (%s,%s,%s) want (%.0f,%.0f,%.0f) flat %.1f"):format(tostring(a.shown), tostring(a.owner), tostring(a.x), tostring(a.y), tostring(a.z), want.X, want.Y, want.Z, d))
	end
	local function settle() task.wait(1.2) end
	local zc0 = ZC.snapshot()
	local function zoneLog(where: string)
		local z = ZC.snapshot()
		info(("zone cards at %s: shown %d first %d repeats %d owed %d busy %s kind %s"):format(where, z.shown, z.first, z.repeats, z.owedTotal or 0, tostring(z.busy), tostring(z.kind)))
		return z
	end

	-- ------------------------------------------------ wait for the first State (the fix: the client asks)
	local gotAt = nil
	waitFor(function() return Ctl.state() ~= nil end, 20)
	gotAt = Ctl.state() and (os.clock() - T0) or nil
	check("J the client has the tutorial State after the join (asked with Advance step 0)", gotAt ~= nil, gotAt and ("%.1f s"):format(gotAt) or "none in 20 s")
	do
		local ro = Ui.root()
		local ins = GuiService:GetGuiInset()
		info(("screen: viewport %dx%d, inset %d,%d, overlay root AbsolutePosition %s (IgnoreGuiInset %s)"):format(cam.ViewportSize.X, cam.ViewportSize.Y, ins.X, ins.Y,
			ro and tostring(ro.AbsolutePosition) or "nil", tostring(ro and ro:FindFirstAncestorWhichIsA("ScreenGui").IgnoreGuiInset)))
	end

	if MODE == "watch" then
		for i = 1, 200 do
			local s, sn = Ctl.state(), Ui.snapshot()
			say(("WATCH %d step %s done %s drawn %s kind %s dim %.2f vig %.2f line %s arrow %s"):format(i, tostring(s and s.step), tostring(s and s.done), tostring(sn.active), tostring(sn.kind), sn.dimLevel or 0, sn.vigLevel or 0, tostring(sn.line), tostring((Arrow.aimed()))))
			task.wait(1)
		end
		return
	end

	if MODE == "skip" then
		cmd("TutorialStep", 5)
		check("K T5 reached", waitStep(5, 10), stepNow())
		settle()
		local snap = Ui.snapshot()
		check("K the Skip button shows on T5", snap.skipShown, snap.skipShown)
		Ui.askSkip()
		task.wait(0.3)
		check("K the confirm opens", Ui.confirmOpen())
		Ctl.skip() -- the confirm's SKIP press (it calls Tutorial.skip)
		Ui.closeConfirm()
		check("K the server marks it done", waitStep(0, 6), stepNow())
		task.wait(1)
		snap = Ui.snapshot()
		local a = Arrow.snapshot()
		check("K nothing of the tutorial on screen after SKIP", not snap.active and snap.dimFrames == 0 and snap.plate == nil and not snap.arrowShown and not snap.skipShown and a.owner ~= "tutorial",
			("active %s frames %d plate %s arrow %s owner %s"):format(tostring(snap.active), snap.dimFrames, fmt(snap.plate), tostring(snap.arrowShown), tostring(a.owner)))
		return
	end

	-- ------------------------------------------------ the walk
	local function stuck(n) check(("C T%d completes"):format(n), false, "still on " .. stepNow()) end
	for _, h in ipairs({ "AutoRelease", "AutoMix", "AutoInteract" }) do hook(h, nil) end
	-- T1
	local n = 1
	if not waitStep(1, 10) then check("C T1 shown", false, stepNow()) return end
	settle()
	overlayCheck("T1", 1)
	local pad = own("HFB_BagPad")
	local padTop = pad and top(pad)
	if padTop then matchHoles("T1", { { name = "the bag pad", r = (function()
		local c = project(padTop) local b = TU.WORLD_BOX_PX * Kit.scale() + 2 * TU.HOLE_PAD * Kit.scale()
		local mx, my = (c.x0 + c.x1) / 2, (c.y0 + c.y1) / 2
		return { x0 = mx - b / 2, y0 = my - b / 2, x1 = mx + b / 2, y1 = my + b / 2 } end)() } }, "centre") end
	arrowCheck("T1", padTop, "the bag pad")
	plateCheck("T1", "walkToBag")
	atSizes("T1", function(tag) plateCheck(tag, "walkToBag") end)
	tp(padTop or root.Position)
	if not waitStep(2, 10) then stuck(1) return end
	check("C T1 completes on the pad", true)
	-- T2
	settle()
	overlayCheck("T2", 2)
	local function hussHoles(tag, withBar)
		local ex = { { name = "the Huss button", r = expectGui(HB.instance()) } }
		if withBar then
			local p = HBar.parts()
			if p and p.root then table.insert(ex, { name = "the hold bar", r = expectGui(p.root) }) end
		end
		matchHoles(tag, ex, "rect")
	end
	atSizes("T2", function(tag) hussHoles(tag, false) plateCheck(tag, "firstHuss") end)
	hook("AutoRelease", "tap")
	if not waitStep(3, 15) then stuck(2) return end
	hook("AutoRelease", nil)
	check("C T2 completes on a release", true)
	-- T3
	task.wait(1.5) -- the burst finishes
	overlayCheck("T3", 3)
	atSizes("T3", function(tag) hussHoles(tag, true) plateCheck(tag, "holdRelease") end)
	hook("AutoRelease", "perfect")
	if not waitStep(4, 20) then stuck(3) return end
	hook("AutoRelease", nil)
	check("C T3 completes on a three-huss release", true)
	-- T4 (a three-huss release can carry Power past the goal already: the step then lasts one poll. Measured: T4 for 0.2 s on the
	-- first walk. To read it, Power goes back to 0 and the server's step hook puts the player on T4.)
	task.wait(0.3)
	if stepNow() ~= 4 then
		info(("T4 passed at once (Power already at the goal after T3: step %d); Power 0 + HFB_TutorialStep 4 to read it"):format(stepNow()))
		cmd("SetPower", 0)
		task.wait(0.5)
		cmd("TutorialStep", 4)
		if not waitStep(4, 6) then check("T4 back on T4 for the read", false, stepNow()) return end
	end
	task.wait(1.2)
	local snap4 = overlayCheck("T4", 4)
	check("T4 L the Power goal chip shows", snap4.chipShown)
	arrowCheck("T4", nil)
	atSizes("T4", function(tag) plateCheck(tag, "powerGoal") end)
	hook("AutoRelease", "perfect")
	if not waitStep(5, 90) then stuck(4) return end
	hook("AutoRelease", nil)
	check("C T4 completes at the Power goal", true)
	-- T5
	task.wait(1.5)
	overlayCheck("T5", 5)
	local tgt = (Ctl.state().target or {}).roamerId
	local st = tgt and BV.roamState(tgt)
	info("T5 target " .. tostring(tgt) .. " drawn " .. tostring(st and st.drawn))
	arrowCheck("T5", st and st.wanted, "the Bag Brute (" .. tostring(tgt) .. ")")
	plateCheck("T5", Ctl.state().sub or "goToBoss")
	zoneLog("T5 before walking into zone 1")
	-- walk into zone 1: to the boss's ring
	local zBefore = ZC.snapshot().shown
	if st then
		local w = st.wanted
		local r = (st.range or 8) * 0.6
		tp(w + Vector3.new(r, 0, 0))
		task.wait(0.5)
		if not FightC.inStartRing() then tp(w + Vector3.new(0, 0, r)) end
	end
	task.wait(1.0)
	local zIn = zoneLog("T5 in zone 1")
	check("Z a zone card on the way into zone 1", zIn.shown > zBefore, ("%d -> %d (kind %s)"):format(zBefore, zIn.shown, tostring(zIn.kind)))
	-- one-huss taps (1 damage each, as a new player taps): measured, one three-huss release beats the Bag Brute before its first
	-- wind-up (fight 1.2 s, T6 and T7 gone in 0.1 s), so the counter lesson needs a fight that lasts
	hook("AutoRelease", "tap") -- in the ring it presses Huss once a second (starts the fight)
	if not waitStep(6, 20) then stuck(5) return end
	check("C T5 completes when the fight starts", true)
	-- T6: taps until the first wind-up (a release landing in it is a counter), read it, then counter
	local hadWindup = waitFor(function() return Ctl.snapshot().windup == true end, 25)
	hook("AutoRelease", nil)
	check("T6 a wind-up is live (the dim shows only then)", hadWindup)
	task.wait(0.35)
	if stepNow() == 6 then
		local s6 = overlayCheck("T6", 6)
		local f = FightC.active()
		local ex = { { name = "the Huss button", r = expectGui(HB.instance()) } }
		matchHoles("T6", ex, "rect")
		local bossR = f and f.boss and project(f.boss)
		if bossR then
			local p = TU.HOLE_PAD * Kit.scale()
			matchHoles("T6 (boss, animated)", { { name = "the boss", r = { x0 = bossR.x0 - p, y0 = bossR.y0 - p, x1 = bossR.x1 + p, y1 = bossR.y1 + p } } }, "centre")
		end
		plateCheck("T6", "counter")
		info(("T6 holes %d line %s"):format(#s6.holes, tostring(s6.line)))
	else
		check("T6 measured inside the wind-up", false, "step already " .. stepNow())
	end
	hook("AutoMix", "100")
	hook("AutoRelease", "react")
	if not waitStep(7, 25) and stepNow() < 7 then stuck(6) return end
	check("C T6 completes on the counter", true)
	hook("AutoMix", "300")
	-- T7
	if stepNow() == 7 then
		task.wait(0.8)
		overlayCheck("T7", 7)
		plateCheck("T7", nil)
		arrowCheck("T7", nil)
	end
	if not waitFor(function() return stepNow() >= 8 end, 90) then stuck(7) return end
	hook("AutoRelease", nil)
	hook("AutoMix", nil)
	check("C T7 completes on the win", true)
	-- T8: carrying (the win carries the boss)
	waitFor(function() return CarryC.state() == "carrying" end, 6)
	task.wait(1.2)
	if stepNow() == 8 then
		overlayCheck("T8", 8)
		local sIdx = (Ctl.state().target or {}).spotIndex
		local spot = (sIdx and own("HFB_Spot", sIdx)) or own("HFB_Spot", nil, true)
		arrowCheck("T8", spot and top(spot), "the empty spot " .. tostring(sIdx))
		local sub = Ctl.state().sub
		plateCheck("T8", sub or "carryHome")
	end
	-- walk home (out of zone 1): into the plot, not yet at the spot
	local zOut0 = ZC.snapshot().shown
	local spotH = own("HFB_Spot", (Ctl.state().target or {}).spotIndex) or own("HFB_Spot", nil, true)
	cmd("LogForce", "clear") -- the log never reaches the carrier on this walk (the hazard is not what this check reads)
	if spotH then
		local walked = walkTo(top(spotH) + Vector3.new(3, 0, 0), 60) -- beside the spot, inside the plot; the Place press comes on T9
		info("walked home: " .. tostring(walked) .. " carry " .. tostring(CarryC.state()))
	end
	if not waitStep(9, 10) then stuck(8) say("INFO carry " .. tostring(CarryC.state()) .. " at " .. tostring(root.Position)) return end
	check("C T8 completes inside the own plot", true)
	task.wait(1.0)
	check("Z no zone card on the way out of zone 1", ZC.snapshot().shown == zOut0, ("%d -> %d"):format(zOut0, ZC.snapshot().shown))
	-- T9
	overlayCheck("T9", 9)
	local sIdx9 = (Ctl.state().target or {}).spotIndex
	local spot9 = (sIdx9 and own("HFB_Spot", sIdx9)) or own("HFB_Spot", nil, true)
	arrowCheck("T9", spot9 and top(spot9), "the empty spot " .. tostring(sIdx9))
	plateCheck("T9", "place")
	if spot9 then tp(top(spot9) + Vector3.new(2, 0, 0)) end
	hook("AutoInteract", true)
	if not waitStep(10, 12) then hook("AutoInteract", nil) stuck(9) return end
	hook("AutoInteract", nil)
	cmd("LogForce", "nil")
	check("C T9 completes on the Place press", true)
	-- T10
	task.wait(1.2)
	overlayCheck("T10", 10)
	local sIdx10 = (Ctl.state().target or {}).spotIndex or 1
	local cashPad = own("HFB_CashPad", sIdx10)
	arrowCheck("T10", cashPad and top(cashPad), "the cash pad " .. tostring(sIdx10))
	plateCheck("T10", "collect")
	if cashPad then tp(top(cashPad)) end
	if not waitStep(11, 15) then stuck(10) return end
	check("C T10 completes on the collect", true)
	-- T11 stage 1: the placed boss
	local spot11 = own("HFB_Spot", (Ctl.state().target or {}).spotIndex or sIdx10)
	if spot11 then tp(top(spot11) + Vector3.new(0, 0, 7)) end
	task.wait(1.6)
	overlayCheck("T11", 11)
	if spot11 then
		local c = project(top(spot11) + Vector3.new(0, 3, 0))
		if c then
			local b = TU.WORLD_BOX_PX * Kit.scale() + 2 * TU.HOLE_PAD * Kit.scale()
			local mx, my = (c.x0 + c.x1) / 2, (c.y0 + c.y1) / 2
			matchHoles("T11a", { { name = "the placed boss", r = { x0 = mx - b / 2, y0 = my - b / 2, x1 = mx + b / 2, y1 = my + b / 2 } } }, "centre")
		end
	end
	plateCheck("T11a", "bossUpgrade")
	cmd("SetCash", 100000) -- the scripted player has the cash for the first upgrade
	task.wait(1.0)
	-- the boss's prompt (the real Interact) opens the panel
	local prompt = spot11 and spot11:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then prompt:InputHoldBegin() task.wait(0.1) prompt:InputHoldEnd() end
	local opened = waitFor(function() return BossPanel.isOpen() end, 4)
	check("T11 the boss prompt opens the boss panel", opened, prompt and prompt.ActionText or "no prompt")
	task.wait(0.8)
	local function upBtn()
		local m = Hud.root():FindFirstChild("Modal_Boss", true)
		local u = m and m:FindFirstChild("Upgrade", true)
		return u
	end
	if opened then
		atSizes("T11b", function(tag)
			local u = upBtn()
			if u then matchHoles(tag, { { name = "the boss panel's UPGRADE", r = expectGui(u) } }, "rect") else check(tag .. " H the UPGRADE button exists", false) end
			plateCheck(tag, "bossUpgrade")
		end)
	end
	local uid = (Ctl.state().target or {}).uid
	Net.get("Boss", "Upgrade"):FireServer({ uid = uid }) -- the UPGRADE press's payload (BossPanel)
	if not waitStep(12, 10) then stuck(11) return end
	check("C T11 completes on the boss upgrade", true)
	BossPanel.close()
	-- T12
	task.wait(1.4)
	overlayCheck("T12", 12)
	atSizes("T12a", function(tag)
		local t = Ui.target("tile.upgrades")
		if t then matchHoles(tag, { { name = "the Upgrades tile", r = expectGui(t) } }, "rect") else check(tag .. " H the Upgrades tile exists", false) end
		plateCheck(tag, "upgradesScreen")
	end)
	Hud.open("upgrades")
	task.wait(1.4)
	atSizes("T12b", function(tag)
		local t = Ui.target("upgrades.strength")
		if t then matchHoles(tag, { { name = "the Strength row", r = expectGui(t) } }, "rect") else check(tag .. " H the Strength row exists", false) end
		plateCheck(tag, "upgradesStrength")
	end)
	if not waitStep(13, 12) then stuck(12) return end
	check("C T12 completes after the Upgrades screen", true)
	pcall(function() local m = Hud.root():FindFirstChild("Modal_Upgrades", true) if m then m.Visible = false end end)
	-- T13 (Pets tile, then the Rebirth tile)
	task.wait(0.6)
	overlayCheck("T13", 13)
	local t13a = Ui.target("tile.pets")
	if t13a then matchHoles("T13a", { { name = "the Pets tile", r = expectGui(t13a) } }, "rect") end
	plateCheck("T13a", "petsTile")
	waitFor(function() return Ctl.snapshot().stage == 2 end, 4)
	task.wait(0.5)
	if stepNow() == 13 then
		local t13b = Ui.target("tile.rebirth")
		if t13b then matchHoles("T13b", { { name = "the Rebirth tile", r = expectGui(t13b) } }, "rect") end
		plateCheck("T13b", "rebirthTile")
	end
	if not waitStep(14, 10) then stuck(13) return end
	check("C T13 completes after both tiles", true)
	-- T14
	local rw = waitFor(function() return Ui.rewardShowing() end, 4)
	task.wait(1.0)
	local card = Hud.root() and Hud.root():FindFirstChild("Celebrate", true)
	local claim = lp.PlayerGui:FindFirstChild("Claim", true)
	check("T14 the reward card with CLAIM shows", rw and claim ~= nil, ("reward %s claim %s card %s"):format(tostring(rw), tostring(claim ~= nil), tostring(card ~= nil)))
	check("T14 L no dim and no plate behind the card", Ui.snapshot().dimLevel < 0.01 and Ui.snapshot().plate == nil)
	Ctl.claim() -- the CLAIM press (Ui.onClaim -> Controllers/Tutorial.claim)
	if not waitStep(0, 8) then stuck(14) return end
	check("C T14 CLAIM finishes the tutorial", true)
	task.wait(1.5)
	local e = Ui.snapshot()
	local a = Arrow.snapshot()
	check("E nothing of the tutorial on screen after CLAIM", not e.active and e.dimFrames == 0 and e.vigLevel < 0.01 and e.plate == nil and not e.arrowShown and not e.skipShown and not e.reward and a.owner ~= "tutorial",
		("active %s frames %d vig %.2f plate %s arrow %s reward %s owner %s"):format(tostring(e.active), e.dimFrames, e.vigLevel, fmt(e.plate), tostring(e.arrowShown), tostring(e.reward), tostring(a.owner)))
	check("E the Rewards screen opened", (function() local m = Hud.root():FindFirstChild("Modal_Rewards", true) return m ~= nil and m.Visible end)())
	zoneLog("end")
end

task.spawn(function()
	local ok, err = pcall(main)
	if not ok then fails += 1 say("FAIL probe error: " .. tostring(err)) end
	for _, h in ipairs({ "AutoRelease", "AutoMix", "AutoInteract" }) do workspace:SetAttribute("HFB_" .. h, nil) end
	say(("DONE mode=%s pass=%d fail=%d t=%.0f"):format(MODE, passes, fails, os.clock() - T0))
end)
