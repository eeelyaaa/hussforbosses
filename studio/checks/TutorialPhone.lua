if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- TUT-PHONE-1 / TUT-ARROW-1 (gui-designer gui-tutorial-phone, 2026-12-01). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/TutorialPhone.lua")
-- Builds the HUD and the overlay at 874x402, 640x300 (phones), 1180x820 (tablet) and 1920x1080 (desktop). Fake targets only; nothing saved.
-- MEASURE lines: the share of the screen the banner group, the dim and the box cover, with the phone class switched off (BEFORE: PHONE_MAX_SCALE 0)
-- and on (AFTER). Rows: covered-area limits, banner inside the safe area, pointer on the right edge for left / right / above / behind and clear of
-- the banner, tiles and touch zones, the world arrow on the target's screen position (far) and aside (close), the distance text, a moving target.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local TutUi = require(Ui.Tutorial)
local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local N = require(ReplicatedStorage.Shared.Skin).Names
local T = Config.Funnel.TUT_UI
local passed, failed = 0, 0
local buf = {}
local function out(line) print(line); table.insert(buf, line) end
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1; out(("TutorialPhone: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or "")) end
end
local function frames(n) for _ = 1, n or 4 do task.wait() end end
local function overlap(a, b) return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5 end
local function fmt(r) return r and ("x %.0f..%.0f y %.0f..%.0f"):format(r.x0, r.x1, r.y0, r.y1) or "nil" end
local function rectOfGui(o)
	local s, root = Kit.scale(), TutUi.root()
	local p, sz = (o.AbsolutePosition - root.AbsolutePosition) / s, o.AbsoluteSize / s
	return { x0 = p.X, y0 = p.Y, x1 = p.X + sz.X, y1 = p.Y + sz.Y }
end
local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false, phone = true, notch = { left = 62, right = 62, top = 0, bottom = 21 } },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false, phone = true, notch = { left = 44, right = 44, top = 0, bottom = 14 } },
	{ name = "tablet 1180x820", vp = Vector2.new(1180, 820), mouse = false, phone = false },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true, phone = false },
}
local function cleanup() for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" or g.Name == "HFB_Tutorial" then g:Destroy() end end end
local function setup(v)
	cleanup()
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	Hud.tile("rebirth", N.ui.tiles.rebirth, 2, function() end)
	TutUi.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	frames(3)
end
local function camPoint(x, y, z) return workspace.CurrentCamera.CFrame:PointToWorldSpace(Vector3.new(x, y, z)) end
-- a world point that lands at a fraction of the OVERLAY's screen (the edit-mode camera is the Studio window, not the emulated size)
local function pointAtScreen(fx, fy, studs)
	local cam = workspace.CurrentCamera
	local r, c = TutUi.root().AbsoluteSize, cam.ViewportSize
	local ray = cam:ViewportPointToRay(math.min(r.X, c.X) * fx, math.min(r.Y, c.Y) * fy)
	return ray.Origin + ray.Direction * studs
end
local LINE = "WALK TO YOUR PUNCHING BAG"

-- the share of the screen (0..1) the banner group, the dim and the box cover
local function measure()
	local sz = TutUi.root().AbsoluteSize / Kit.scale()
	local total = sz.X * sz.Y
	local snap = TutUi.snapshot()
	local banner = 0
	if snap.plate then banner = (snap.plate.x1 - snap.plate.x0) * (snap.plate.y1 - snap.plate.y0) / total end
	local dim, dimW = 0, 0
	for _, f in ipairs(TutUi.root():GetChildren()) do
		if f.Name == "Dim" and f.Visible and f.BackgroundTransparency < 0.999 then
			local r = rectOfGui(f)
			local a = (r.x1 - r.x0) * (r.y1 - r.y0) / total
			dim += a
			dimW += a * (1 - f.BackgroundTransparency)
		end
	end
	local box = 0
	for _, f in ipairs(TutUi.root():GetChildren()) do
		if f.Name == "Rim" and f.Visible then
			local r = rectOfGui(f)
			box += (r.x1 - r.x0) * (r.y1 - r.y0) / total
		end
	end
	return banner, dim, dimW, box, snap
end

local function runViewport(v)
	local saved = T.PHONE_MAX_SCALE
	Kit.testInsets = v.notch
	-- BEFORE: the phone class off
	T.PHONE_MAX_SCALE = 0
	setup(v)
	local spec1 = { kind = "screen", target = function() return pointAtScreen(0.5, 0.55, 30) end, line = LINE, skip = false, progress = 1 / 14, key = "1:1" }
	TutUi.show(spec1); frames(30)
	local b0, d0, dw0, x0 = measure()
	local spec6 = { kind = "screen", target = { function() return pointAtScreen(0.5, 0.55, 30) end, "hussButton", "holdBar" }, dim = 0.4, keepEdge = true, lineColor = "red", line = "IT'S ATTACKING! TAP OR LET GO NOW!", skip = true, progress = 6 / 14, key = "6:1" }
	TutUi.show(spec6); frames(30)
	local b60, d60, dw60, x60 = measure()
	T.PHONE_MAX_SCALE = saved
	setup(v)
	TutUi.show(spec1); frames(30)
	local b1, d1, dw1, x1, s1 = measure()
	out(("MEASURE %s step1 BEFORE banner %.1f%% dim %.1f%% (opacity-weighted %.1f%%) box %.1f%% | AFTER banner %.1f%% dim %.1f%% (%.1f%%) box %.1f%%"):format(v.name, b0 * 100, d0 * 100, dw0 * 100, x0 * 100, b1 * 100, d1 * 100, dw1 * 100, x1 * 100))
	TutUi.show(spec6); frames(30)
	local b6, d6, dw6, x6, s6 = measure()
	out(("MEASURE %s step6 BEFORE banner %.1f%% dim %.1f%% (%.1f%%) box %.1f%% | AFTER banner %.1f%% dim %.1f%% (%.1f%%) box %.1f%%"):format(v.name, b60 * 100, d60 * 100, dw60 * 100, x60 * 100, b6 * 100, d6 * 100, dw6 * 100, x6 * 100))
	local sz = TutUi.root().AbsoluteSize / Kit.scale()
	local ins = Kit.safeInsets()
	TutUi.show(spec1); frames(10)
	local snap = TutUi.snapshot()
	if v.phone then
		check(snap.phone, v.name .. ": counts as a phone")
		check(snap.dimLevel < 0.01 and snap.dimFrames == 0 and not snap.rimsShown, v.name .. ": step 1 (a world target) has no dim and no box", ("dim %.2f frames %d rims %s"):format(snap.dimLevel, snap.dimFrames, tostring(snap.rimsShown)))
		check(b1 <= 0.06, v.name .. ": the banner covers at most 6 percent", b1)
		check(d1 + x1 <= 0.001 and d6 <= 0.001 and dw6 <= 0.001, v.name .. ": no dim and no world box on the fight step (rims only on its HUD buttons)", ("%.3f %.3f %.3f"):format(d1 + x1, d6, dw6))
		check(snap.vigLevel <= Config.Tutorial.VIGNETTE + 0.001, v.name .. ": at most the light vignette")
		check(snap.plate and snap.plate.x0 >= ins.left - 0.5 and snap.plate.x1 <= sz.X - ins.right + 0.5 and snap.plate.y0 >= ins.top and snap.plate.y1 <= sz.Y - ins.bottom, v.name .. ": the banner is inside the safe area", fmt(snap.plate))
		local label = TutUi.root():FindFirstChild("Line", true)
		check(label and label.TextSize * Kit.scale() >= 13.9 and label.TextBounds.Y <= label.AbsoluteSize.Y + 1.5 and label.TextBounds.X <= label.AbsoluteSize.X + 1.5, v.name .. ": the line is at least 14 px on screen and fits one line", label and label.TextBounds.X .. "x" .. label.TextBounds.Y)
		check(label and label.TextBounds.Y < Kit.textSize(T.PHONE.LINE_PX) * 1.8, v.name .. ": the line is one line")
	else
		check(not snap.phone and snap.dimLevel > 0.3 and snap.rimsShown, v.name .. ": a tablet or desktop keeps step 1's dim and box", ("dim %.2f"):format(snap.dimLevel))
	end
	-- the pointer: left / right / above / behind, clear of the banner, counters, tiles and (touch) the thumbstick and jump zones
	local function pointerAt(x, y, z, name)
		TutUi.show({ kind = "world", target = function() return camPoint(x, y, z) end, line = LINE, skip = true, progress = 0.2, key = "p" .. name }); frames(6)
		return TutUi.snapshot()
	end
	local obstacles = {}
	local function clearOf(r)
		local plate = TutUi.snapshot().plate
		if plate and overlap(r, plate) then return "the banner" end
		for _, nm in ipairs({ "Tiles", "TilesR", "TilesS" }) do
			local col = Hud.root():FindFirstChild(nm)
			if col then for _, h in ipairs(col:GetChildren()) do if h:IsA("GuiObject") and h.Visible and h.AbsoluteSize.X > 1 and overlap(r, rectOfGui(h)) then return nm end end end
		end
		local c = require(Ui.Counters).instance()
		if c and c.AbsoluteSize.X > 0 and overlap(r, rectOfGui(c)) then return "the counters" end
		local sk = TutUi.root():FindFirstChild("Skip")
		if sk and sk.Visible and overlap(r, rectOfGui(sk)) then return "Skip" end
		if not v.mouse then
			local ko = Kit.keepOut(sz)
			if overlap(r, ko.jump) then return "the jump zone" end
			if overlap(r, ko.thumb) then return "the thumbstick zone" end
		end
		return nil
	end
	local cases = {
		{ "left", -400, 0, -30, function(r) return (r.x0 + r.x1) / 2 < sz.X * 0.4 end },
		{ "right", 400, 0, -30, function(r) return (r.x0 + r.x1) / 2 > sz.X * 0.6 end },
		{ "above", 0, 400, -30, function(r) return (r.y0 + r.y1) / 2 < sz.Y * 0.3 end },
		{ "behind", 0, 0, 40, function(r) return (r.y0 + r.y1) / 2 > sz.Y * 0.7 end },
		{ "behind-left", -40, 0, 40, function(r) return (r.y0 + r.y1) / 2 > sz.Y * 0.4 and (r.x0 + r.x1) / 2 < sz.X * 0.5 end },
		{ "down-right", 400, -400, -30, function(r) return (r.y0 + r.y1) / 2 > sz.Y * 0.5 or (r.x0 + r.x1) / 2 > sz.X * 0.5 end },
		{ "down-left", -400, -400, -30, function(r) return (r.y0 + r.y1) / 2 > sz.Y * 0.5 or (r.x0 + r.x1) / 2 < sz.X * 0.5 end },
	}
	for _, c in ipairs(cases) do
		local s = pointerAt(c[2], c[3], c[4], c[1])
		local r = s.pointer
		check(r ~= nil, v.name .. ": pointer shows for a target " .. c[1])
		if r then
			check(r.x0 >= -0.5 and r.y0 >= -0.5 and r.x1 <= sz.X + 0.5 and r.y1 <= sz.Y + 0.5, v.name .. ": pointer " .. c[1] .. " is on screen", fmt(r))
			check(c[5](r), v.name .. ": pointer " .. c[1] .. " is on the correct edge", fmt(r))
			local hit = clearOf(r)
			check(hit == nil, v.name .. ": pointer " .. c[1] .. " is not under the banner, tiles, counters, Skip or touch controls", tostring(hit) .. " " .. fmt(r))
		end
		check(not s.arrowShown, v.name .. ": no screen arrow for an off-screen target " .. c[1])
		-- TUT-ZONE1: the distance in studs beside the edge pointer too, on screen, off the pointer and the banner
		TutUi.testDist = 120
		local s5 = pointerAt(c[2], c[3], c[4], c[1] .. "-d")
		local dl = TutUi.root():FindFirstChild("Dist")
		check(s5.dist == string.upper(N.ui.tutorial.distance:gsub("{n}", "120")), v.name .. ": pointer " .. c[1] .. " shows the distance in studs", tostring(s5.dist))
		if dl and dl.Visible and s5.pointer then
			local dr = rectOfGui(dl)
			dr = { x0 = (dr.x0 + dr.x1) / 2 - 36, x1 = (dr.x0 + dr.x1) / 2 + 36, y0 = dr.y0, y1 = dr.y1 } -- the text's own width is about 72 design px
			check(dr.y0 >= -0.5 and dr.y1 <= sz.Y + 0.5 and dr.x0 >= -0.5 and dr.x1 <= sz.X + 0.5, v.name .. ": pointer " .. c[1] .. ": the distance is on screen", fmt(dr))
			check(not overlap(dr, s5.pointer), v.name .. ": pointer " .. c[1] .. ": the distance is not on the pointer", fmt(dr) .. " vs " .. fmt(s5.pointer))
		end
		TutUi.testDist = nil
	end
	-- the world arrow on an on-screen target: far = the tip on the target's screen position, with the distance; close = aside, no distance
	Kit.testInsets = nil
	TutUi.testDist = 60
	local target = pointAtScreen(0.5, 0.55, 30)
	local cur = { p = target }
	TutUi.show({ kind = "world", target = function() return cur.p end, line = LINE, skip = true, progress = 0.2, key = "w" }); frames(6)
	snap = TutUi.snapshot()
	local h = snap.holes[1] and snap.holes[1].cur
	check(snap.arrowShown and snap.arrow and h and snap.arrowSide == "above", v.name .. ": far world target: the arrow shows above it", tostring(snap.arrowSide))
	if snap.arrow and h then
		local hx, hy = (h.x0 + h.x1) / 2, (h.y0 + h.y1) / 2
		check(math.abs((snap.arrow.x0 + snap.arrow.x1) / 2 - hx) <= 2 and math.abs(snap.arrow.y1 - hy) <= 2, v.name .. ": the arrow sits on the target's screen position", ("arrow %s target %.0f,%.0f"):format(fmt(snap.arrow), hx, hy))
		check(snap.dist == string.upper(N.ui.tutorial.distance:gsub("{n}", "60")), v.name .. ": the distance reads in studs", tostring(snap.dist))
	end
	-- the target changes mid-step (another boss): the arrow follows
	cur.p = pointAtScreen(0.3, 0.6, 50); frames(4)
	local s2 = TutUi.snapshot()
	local h2 = s2.holes[1] and s2.holes[1].cur
	check(s2.arrow and h2 and math.abs((s2.arrow.x0 + s2.arrow.x1) / 2 - (h2.x0 + h2.x1) / 2) <= 2 and (not snap.arrow or math.abs(s2.arrow.x0 - snap.arrow.x0) > 5), v.name .. ": the arrow follows a target that changes mid-step", fmt(s2.arrow))
	cur.p = camPoint(-1000, 0, -30); frames(4)
	check(TutUi.snapshot().pointer ~= nil and not TutUi.snapshot().arrowShown, v.name .. ": the target going off screen turns the arrow into the edge pointer")
	cur.p = target; TutUi.testDist = 5; frames(4)
	local s3 = TutUi.snapshot()
	local h3 = s3.holes[1] and s3.holes[1].cur
	check(s3.arrow and h3 and not overlap(s3.arrow, h3) and s3.dist == nil, v.name .. ": close target: the arrow steps aside and shows no distance", fmt(s3.arrow) .. " vs " .. fmt(h3))
	TutUi.testDist = nil
	TutUi.hide(); frames(2)
	check(TutUi.snapshot().pointer == nil and not TutUi.snapshot().arrowShown, v.name .. ": hide clears the arrows")
	TutUi.destroy()
end

for _, v in ipairs(VPS) do
	local ok, err = pcall(runViewport, v)
	if not ok then check(false, v.name .. ": ran without an error", err) end
	Kit.testInsets = nil
	TutUi.testDist = nil
	Config.Funnel.TUT_UI.PHONE_MAX_SCALE = 1.2
end
cleanup()
out(("TutorialPhone: %d PASS, %d FAIL"):format(passed, failed))
out(failed == 0 and "PASS TutorialPhone" or "FAIL TutorialPhone")
-- the console is shared with other agents: the result is also left for a reader on ServerStorage (cleared by the reader)
game:GetService("ServerStorage"):SetAttribute("TP_OUT", table.concat(buf, " ~~ "))
