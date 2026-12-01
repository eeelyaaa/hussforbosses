if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-T-2 tutorial overlay check (gui-designer). Edit mode, studio lock held by the gate (G2), after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensTutorial.lua")
-- Builds the HUD and the overlay (Ui/Tutorial) into StarterGui at 874x402, 640x300, 1280x720 and 1920x1080 and shows each of the 14 steps with the
-- stand-in targets the real screens provide (the Huss button, the hold bar, the HUD tiles, a fake Upgrades row and Boss panel button, a world point).
-- Rows per step: the hole lands on its target (+ 10 px) within 4 px, the arrow never overlaps the hole, the plate sits inside the screen, line text is
-- at least 14 px on screen and fits, Skip shows from step 5, nothing the overlay draws takes input (no button, no Active frame, no selectable object
-- outside Skip / the confirm / CLAIM), step 6 leaves the screen edge undimmed, and a layout change moves the hole with its target. Plus: an off-screen
-- world target draws the edge pointer inside the screen; hide clears every frame at once; the ghost starts.
-- On-screen mode: set workspace attribute ScreensTutorialShow to a step number 1..14 (and ScreensTutorialVp to phone | small | desktop | desktop2):
-- the run builds that step, LEAVES it in StarterGui for a look and clears the attributes. Run once more with neither set to remove it.
-- Motion is off in edit mode (Kit.reduced), so this is the reduced-motion path: holes jump, no bounce.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPS = StarterPlayer:WaitForChild("StarterPlayerScripts")
local Ui = SPS:WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local TutUi = require(Ui.Tutorial)
local Counters = require(Ui.Counters)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Skin = require(Shared.Skin)
local N = Skin.Names

local VPS = {
	{ name = "phone 874x402", key = "phone", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", key = "small", vp = Vector2.new(640, 300), mouse = false },
	{ name = "desktop 1280x720", key = "desktop", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", key = "desktop2", vp = Vector2.new(1920, 1080), mouse = true },
}
local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("ScreensTutorial: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function near(a, b, tol)
	return math.abs(a.x0 - b.x0) <= tol and math.abs(a.y0 - b.y0) <= tol and math.abs(a.x1 - b.x1) <= tol and math.abs(a.y1 - b.y1) <= tol
end
local function fmt(r)
	return r and ("x %.0f..%.0f y %.0f..%.0f"):format(r.x0, r.x1, r.y0, r.y1) or "nil"
end
local function rectOfGui(o)
	local s = Kit.scale()
	local root = TutUi.root()
	local p = (o.AbsolutePosition - root.AbsolutePosition) / s
	local sz = o.AbsoluteSize / s
	return { x0 = p.X, y0 = p.Y, x1 = p.X + sz.X, y1 = p.Y + sz.Y }
end
local function pad(r, p) return { x0 = r.x0 - p, y0 = r.y0 - p, x1 = r.x1 + p, y1 = r.y1 + p } end
local function frames(n) for _ = 1, n or 3 do task.wait() end end

local T = Config.Funnel.TUT_UI
local STEPS = Config.Tutorial.STEPS

local function cleanup()
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" or g.Name == "HFB_Tutorial" then g:Destroy() end
	end
end

-- stand-ins for what the real screens register: a Boss panel's UPGRADE button and an Upgrades strength row
local function fakeScreens(root)
	local m = Instance.new("Frame"); m.Name = "Modal_Boss"; m.Size = UDim2.fromOffset(300, 200); m.Position = UDim2.fromOffset(300, 60); m.Parent = root:FindFirstChild("Screens") or root
	local b = Instance.new("Frame"); b.Name = "Upgrade"; b.Size = UDim2.fromOffset(160, 44); b.Position = UDim2.fromOffset(20, 120); b.Parent = m
	local u = Instance.new("Frame"); u.Name = "Modal_Upgrades"; u.Size = UDim2.fromOffset(500, 240); u.Position = UDim2.fromOffset(120, 40); u.Parent = root:FindFirstChild("Screens") or root
	local r = Instance.new("Frame"); r.Name = "Row_strength"; r.Size = UDim2.fromOffset(460, 70); r.Position = UDim2.fromOffset(10, 20); r.Parent = u
end

local function setup(v)
	cleanup()
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	Hud.tile("rebirth", N.ui.tiles.rebirth, 2, function() end)
	local root = Hud.root()
	fakeScreens(root)
	TutUi.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	frames(3)
	return root
end

local function worldPoint(front: boolean)
	local cam = workspace.CurrentCamera
	return cam.CFrame * CFrame.new(0, 0, front and -30 or 30).Position
end

-- the spec the controller would send for step n (the target names are the registered ones)
local function specFor(n)
	local row = STEPS[n]
	local first = string.match(row.target, "^[^>]+")
	local spec = { kind = row.kind, target = first, dim = row.dim, line = N.ui.tutorial[row.line] and Hud.fill(N.ui.tutorial[row.line], { n = 10, boss = "Punching Bag", hazard = "Rolling Log", power = "10M" }), skip = n >= Config.Tutorial.SKIP_FROM, progress = n / 14, key = n .. ":1" }
	if n == 1 then spec.target = function() return worldPoint(true) end end
	if n == 4 then spec.kind, spec.target, spec.chip = "world", nil, { have = 3, need = 10 } end
	if n == 5 or n == 8 or n == 9 or n == 10 then spec.kind, spec.target = "world", function() return worldPoint(true) end end
	if n == 6 then spec.target, spec.keepEdge, spec.lineColor, spec.dim = { "hussButton", "holdBar" }, true, "red", 0.4 end
	if n == 7 then spec.kind, spec.target, spec.line = "world", nil, nil end
	if n == 11 then spec.target = "bossPanel.upgrade" end
	if n == 12 then spec.target = "upgrades.strength" end
	if n == 13 then spec.target = "tile.rebirth" end
	if n == 14 then spec.target, spec.dim, spec.noPlate = nil, 0, true end
	return spec
end

local function runViewport(v)
	setup(v)
	local sz = TutUi.root().AbsoluteSize / Kit.scale()
	local counters = Counters.instance()
	for n = 1, 14 do
		local tag = ("%s step %d"):format(v.name, n)
		local spec = specFor(n)
		TutUi.show(spec)
		frames(4)
		local snap = TutUi.snapshot()
		check(snap.active and snap.kind == spec.kind, tag .. ": shown as " .. tostring(spec.kind), snap.kind)
		-- the hole is on its target (+ 10)
		if spec.kind == "screen" and type(spec.target) == "string" then
			-- M5 G2: an 'a+b' step draws one hole per part; hole 1 is the first part's (the union also resolves)
			local want = TutUi.rectOf((spec.target:match("^[^+]+")))
			check(want ~= nil and TutUi.rectOf(spec.target) ~= nil, tag .. ": target " .. spec.target .. " resolves")
			if want and snap.holes[1] then
				check(near(snap.holes[1].cur, pad(want, T.HOLE_PAD), 4), tag .. ": hole on target within 4 px", fmt(snap.holes[1].cur) .. " vs " .. fmt(pad(want, T.HOLE_PAD)))
				check(snap.dimLevel > 0.3 or n == 14, tag .. ": the screen is dimmed", snap.dimLevel)
				if snap.arrow then
					check(not overlap(snap.arrow, snap.holes[1].cur), tag .. ": the arrow never overlaps the hole", fmt(snap.arrow) .. " vs " .. fmt(snap.holes[1].cur))
					check(snap.arrow.x0 >= -0.5 and snap.arrow.y0 >= -0.5 and snap.arrow.x1 <= sz.X + 0.5 and snap.arrow.y1 <= sz.Y + 0.5, tag .. ": the arrow is on screen", fmt(snap.arrow))
				else
					check(false, tag .. ": the arrow shows on a screen step")
				end
			end
		elseif spec.kind == "world" then
			check(snap.dimLevel < 0.01, tag .. ": a world step does not dim", snap.dimLevel)
			check(snap.vigLevel > 0.2 or n == 7 and false, tag .. ": the vignette shows", snap.vigLevel)
		end
		-- the plate
		if spec.line and not spec.noPlate then
			check(snap.plate ~= nil, tag .. ": the speech plate shows")
			if snap.plate then
				check(snap.plate.x0 >= -0.5 and snap.plate.x1 <= sz.X + 0.5 and snap.plate.y1 <= sz.Y, tag .. ": plate inside the screen", fmt(snap.plate))
				if counters and counters.AbsoluteSize.X > 0 then
					check(not overlap(snap.plate, rectOfGui(counters)), tag .. ": plate clear of the counters", fmt(snap.plate) .. " vs " .. fmt(rectOfGui(counters)))
				end
				if snap.skipShown then
					local sk = TutUi.root():FindFirstChild("Skip")
					check(sk and not overlap(snap.plate, rectOfGui(sk)), tag .. ": plate clear of Skip")
				end
			end
			local label = TutUi.root():FindFirstChild("Line", true)
			if label then
				check(label.TextSize * Kit.scale() >= 13.9, tag .. ": line text at least 14 px on screen", label.TextSize * Kit.scale())
				check(label.TextBounds.Y <= label.AbsoluteSize.Y + 1.5 and label.TextBounds.X <= label.AbsoluteSize.X + 1.5, tag .. ": line fits its well", ("%.0fx%.0f in %.0fx%.0f"):format(label.TextBounds.X, label.TextBounds.Y, label.AbsoluteSize.X, label.AbsoluteSize.Y))
			end
		end
		check(snap.skipShown == (n >= Config.Tutorial.SKIP_FROM), tag .. ": Skip shows from step " .. Config.Tutorial.SKIP_FROM, tostring(snap.skipShown))
		if n == 4 then check(snap.chipShown, tag .. ": the Power goal chip shows") end
		if n == 6 then
			check(snap.redTag, tag .. ": the red step carries the ! tag")
			local worst = nil
			for _, f in ipairs(TutUi.root():GetChildren()) do
				if f.Name == "Dim" and f.Visible and f.BackgroundTransparency < 0.999 then
					local r = rectOfGui(f)
					if r.x0 < T.EDGE_KEEP_PX - 0.5 or r.y0 < T.EDGE_KEEP_PX - 0.5 or r.x1 > sz.X - T.EDGE_KEEP_PX + 1.5 or r.y1 > sz.Y - T.EDGE_KEEP_PX + 1.5 then worst = fmt(r) end
				end
			end
			check(worst == nil, tag .. ": the screen edge (the red hit flash) stays undimmed", worst)
			check(snap.dimLevel <= 0.41, tag .. ": dim 40 percent", snap.dimLevel)
		end
		-- input: nothing the overlay draws takes input
		check(#snap.blockers == 0, tag .. ": no frame of the overlay takes input", snap.blockers[1])
		for _, f in ipairs(TutUi.root():GetChildren()) do
			if f.Name == "Dim" or f.Name == "Vignette" or f.Name == "Rim" or f.Name == "RimInk" then
				check(f:IsA("Frame") and f.Active == false, tag .. ": " .. f.Name .. " is a plain inactive Frame")
			end
		end
	end
	-- a layout change moves the hole with its target: the Boss panel button moves, the hole follows within 4 px
	TutUi.show(specFor(11)); frames(3)
	local b = Hud.root():FindFirstChild("Upgrade", true)
	b.Position = UDim2.fromOffset(60, 40); frames(4)
	local want = TutUi.rectOf("bossPanel.upgrade")
	local snap = TutUi.snapshot()
	check(want and snap.holes[1] and near(snap.holes[1].cur, pad(want, T.HOLE_PAD), 4), v.name .. ": the hole follows its target after a layout change", snap.holes[1] and fmt(snap.holes[1].cur))
	-- M5 W5 (friction F8): a screen the player opened hides the dim, the rims, the arrow and the pointer until it closes; the plate stays
	TutUi.show(specFor(13)); frames(5)
	snap = TutUi.snapshot()
	check(snap.dimLevel > 0.3 and snap.arrowShown and snap.plate ~= nil and not TutUi.dimHidden(), v.name .. ": W5 before a screen opens: dimmed, arrow, plate", tostring(snap.dimLevel))
	TutUi.setDimHidden(true); frames(5)
	snap = TutUi.snapshot()
	local rimShown = false
	for _, f in ipairs(TutUi.root():GetChildren()) do
		if (f.Name == "Rim" or f.Name == "RimInk") and f.Visible then rimShown = true end
	end
	check(TutUi.dimHidden() and snap.dimLevel < 0.01 and snap.vigLevel < 0.01 and snap.dimFrames == 0 and not snap.arrowShown and not rimShown and snap.plate ~= nil, v.name .. ": W5 a player-opened screen hides the dim, rims and arrow, the plate stays", ("dim %.2f frames %d arrow %s rim %s"):format(snap.dimLevel, snap.dimFrames, tostring(snap.arrowShown), tostring(rimShown)))
	TutUi.setDimHidden(false); frames(5)
	snap = TutUi.snapshot()
	check(not TutUi.dimHidden() and snap.dimLevel > 0.3 and snap.arrowShown, v.name .. ": W5 closing it brings the dim and the arrow back", ("dim %.2f arrow %s"):format(snap.dimLevel, tostring(snap.arrowShown)))
	-- an off-screen world target: the edge pointer inside the screen, no arrow, no hole
	TutUi.show({ kind = "world", target = function() return worldPoint(false) end, line = "x", key = "off" }); frames(4)
	snap = TutUi.snapshot()
	check(snap.pointer ~= nil, v.name .. ": an off-screen world target draws the edge pointer")
	if snap.pointer then
		check(snap.pointer.x0 >= -0.5 and snap.pointer.y0 >= -0.5 and snap.pointer.x1 <= sz.X + 0.5 and snap.pointer.y1 <= sz.Y + 0.5, v.name .. ": the pointer is on screen", fmt(snap.pointer))
	end
	check(not snap.arrowShown, v.name .. ": no screen arrow on a world step")
	-- the ghost, the skip confirm, hide
	TutUi.show(specFor(3)); TutUi.ghost(); frames(2)
	check(TutUi.snapshot().ghost, v.name .. ": the hold ghost runs")
	TutUi.show(specFor(5)); frames(2); TutUi.askSkip(); frames(2)
	check(TutUi.snapshot().confirmOpen, v.name .. ": the skip confirm opens")
	local yes = TutUi.root():FindFirstChild("Yes", true)
	-- M5 G2: 44 DESIGN px, the kit's touch rule (Kit.audit smallTarget); real px are 44 x Kit.scale() on a small phone
	check(yes and yes.AbsoluteSize.Y / Kit.scale() >= 43.5 * 0.99, v.name .. ": confirm buttons are at least 44 px", yes and yes.AbsoluteSize.Y / Kit.scale())
	-- M6 TXT (the manager 2026-11-30: "if something is just text it should be transparent"): the skip question has no white well behind it
	local qw = TutUi.root():FindFirstChild("Question", true)
	local qbox = qw and qw.Parent
	check(qw ~= nil and qbox ~= nil and qbox:GetAttribute("TextBare") == true and qbox.BackgroundTransparency == 1 and qbox:FindFirstChildWhichIsA("UIStroke") == nil and qw:FindFirstChild("Outline") ~= nil and qw.TextColor3 == Skin.Tokens.colors.white, v.name .. ": M6 TXT the skip question is outlined white text with no box behind it")
	TutUi.closeConfirm()
	TutUi.hide(); frames(2)
	snap = TutUi.snapshot()
	local lit = 0
	for _, f in ipairs(TutUi.root():GetChildren()) do
		if f:IsA("GuiObject") and f.Visible and f.Name ~= "AttentionHolder" then lit += 1 end
	end
	check(lit == 0 and not snap.active, v.name .. ": hide clears every frame at once", lit)
end

local show = workspace:GetAttribute("ScreensTutorialShow")
local vpKey = workspace:GetAttribute("ScreensTutorialVp") or "phone"
workspace:SetAttribute("ScreensTutorialShow", nil)
workspace:SetAttribute("ScreensTutorialVp", nil)
if type(show) == "number" then
	local v = VPS[1]
	for _, x in ipairs(VPS) do if x.key == vpKey then v = x end end
	setup(v)
	TutUi.show(specFor(math.clamp(show, 1, 14)))
	frames(4)
	print(("ScreensTutorial: step %d left up at %s for a look; run again with no attribute to remove it"):format(show, v.name))
else
	for _, v in ipairs(VPS) do
		local ok, err = pcall(runViewport, v)
		if not ok then check(false, v.name .. ": ran without an error", err) end
	end
	cleanup()
	print(("ScreensTutorial: %d PASS, %d FAIL"):format(passed, failed))
	print(failed == 0 and "PASS ScreensTutorial" or "FAIL ScreensTutorial")
end
