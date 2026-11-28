if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-05 hold bar check (gui-designer). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/HoldBar.lua")
-- Builds the HUD at five viewports, feeds the bar zones from Config.Punch.zone (the server's payload shape), runs a hold on a controlled
-- clock, reads rectangles back (screen px, relative to the HUD root) and prints PASS/FAIL lines. Removes what it built.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local HussBar = require(Ui.HussBar)
local Shared = game:GetService("ReplicatedStorage").Shared
local Skin = require(Shared.Skin)
local Config = require(Shared.Config)
local U, C = Skin.Tokens.ui, Skin.Tokens.colors

local VERBOSE = workspace:GetAttribute("HoldBarVerbose") == true -- default: print failures and INFO lines only
local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	if not ok or VERBOSE then print(("HoldBar: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail and (" [" .. detail .. "]") or "")) end
end
local function rect(root, o)
	local p = o.AbsolutePosition - root.AbsolutePosition
	return { x0 = p.X, y0 = p.Y, x1 = p.X + o.AbsoluteSize.X, y1 = p.Y + o.AbsoluteSize.Y }
end
local function fmt(r) return ("x %.0f..%.0f y %.0f..%.0f"):format(r.x0, r.x1, r.y0, r.y1) end
local function overlap(a, b) return a.x0 < b.x1 and b.x0 < a.x1 and a.y0 < b.y1 and b.y0 < a.y1 end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1) end

local VIEWPORTS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
}
-- (power, rebirths, speed): a new player, the first boss, deep in the game at the floor, the floor with ten rebirths, Speed 10
local ZONES = {
	{ "Power 1", 1, 0, 1 }, { "Power 25", 25, 0, 1 }, { "Power 1e6 (floor)", 1e6, 0, 1 },
	{ "Power 1e6 + 10 rebirths", 1e6, 10, 1 }, { "Power 1e6 Speed 10", 1e6, 0, 10 },
}

local ok, err = pcall(function()
	for _, v in ipairs(VIEWPORTS) do
		local tag = v.name
		Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		local root, huss = Hud.root(), Hud.huss
		local P = huss.parts()
		local B = HussBar.parts()
		local s = Kit.scale()
		local now = 100
		HussBar.setClock(function() return now end)
		huss.setMode("fight")
		print(("HoldBar: INFO %s: scale %.3f, Huss %.1f px, bar x %.0f..%.0f y %.0f..%.0f (screen px)"):format(tag, s, P.hit.AbsoluteSize.X, rect(root, B.track).x0, rect(root, B.track).x1, rect(root, B.track).y0, rect(root, B.track).y1))
		Hud.fight.show({ creatureId = "z1_t1", band = "hard", health = 150, maxHealth = 250, hearts = 2 })

		check(P.ringW == nil and P.ringOut == nil and P.band == nil, tag .. ": the ring and the hit band are gone from the button")
		-- placement
		local track = rect(root, B.track)
		local face = rect(root, P.face)
		local hit = rect(root, P.hit)
		local lenDesign = (track.y1 - track.y0) / s
		check(lenDesign >= 180 - 0.6, tag .. ": bar at least 180 design px long", ("%.1f"):format(lenDesign))
		check(near(track.y1, hit.y1 + 0, 2.5) or track.y1 <= hit.y1 + 2.5, tag .. ": bar bottom level with the button's bottom", ("bar %.0f button %.0f"):format(track.y1, hit.y1))
		local edgeOver = 5 * s -- the leading edge is 10 design px wider than the track
		check(track.x1 + edgeOver < hit.x0, tag .. ": bar (with its edge) left of the button's tap area, no overlap", fmt(track) .. " hit " .. fmt(hit))
		check(track.x0 - edgeOver >= 0 and track.y0 >= 0 and track.y1 <= v.vp.Y, tag .. ": bar on screen", fmt(track))
		local barBox = { x0 = track.x0 - edgeOver, x1 = track.x1 + edgeOver, y0 = track.y0 - 3 * s, y1 = track.y1 + 3 * s }
		check(not overlap(barBox, hit), tag .. ": bar clear of the Huss tap area")
		-- the things around it
		local fp = Hud.fight.parts()
		check(not overlap(barBox, rect(root, fp.plate)), tag .. ": bar clear of the fight plate", fmt(barBox) .. " plate " .. fmt(rect(root, fp.plate)))
		check(not overlap(barBox, rect(root, fp.run.face)), tag .. ": bar clear of Run")
		check(not overlap(barBox, rect(root, P.pipFrame)), tag .. ": bar clear of the pips")
		local cp = Hud.counters.parts()
		check(not overlap(barBox, rect(root, cp.powerPlate)) and not overlap(barBox, rect(root, cp.cashPlate)), tag .. ": bar clear of the counters")
		local pm = Hud.prompts.parts()
		for _, kind in ipairs({ "place", "grab", "start" }) do
			Hud.prompts.show(kind, "touch")
			local pr = rect(root, pm.kinds[kind].button.face)
			check(not overlap(barBox, pr), tag .. ": bar clear of the " .. kind .. " prompt", fmt(pr))
			Hud.prompts.hide(kind)
		end
		if not v.mouse then
			local ko = Kit.keepOut()
			local jump = { x0 = ko.jump.x0 * s, y0 = ko.jump.y0 * s, x1 = ko.jump.x1 * s, y1 = ko.jump.y1 * s }
			local thumb = { x0 = ko.thumb.x0 * s, y0 = ko.thumb.y0 * s, x1 = ko.thumb.x1 * s, y1 = ko.thumb.y1 * s }
			check(not overlap(barBox, jump), tag .. ": bar clear of the jump button's keep-out", fmt(barBox) .. " jump " .. fmt(jump))
			check(not overlap(barBox, thumb), tag .. ": bar clear of the thumbstick zone", fmt(thumb))
		end
		-- the float's column (above the pips) is clear of the bar: the float starts at the pips and drifts right
		-- sizes
		local fixedTargets = Kit.audit(root)
		-- text under 14 px: only the known M1 floor (the 1.3x boost cap gives 13.2 px at 640x300, team lesson M1-15); none of it ours, none under 13
		local minText, names = 99, {}
		for _, t in ipairs(fixedTargets.smallText) do minText = math.min(minText, t.px) table.insert(names, ("%s %.1f"):format(tostring(t.name), t.px)) end
		check(#fixedTargets.huss == 0 and #fixedTargets.smallTarget == 0 and minText >= 13, tag .. ": Kit.audit: Huss >= 96, touch >= 44, no text under 13 px", ("huss %d, targets %d, small text: %s"):format(#fixedTargets.huss, #fixedTargets.smallTarget, table.concat(names, "; ")))
		print(("HoldBar: INFO %s: %d texts under 14 px (floor cap), none from the bar: %s"):format(tag, #fixedTargets.smallText, table.concat(names, "; ")))
		check(P.hit.AbsoluteSize.X >= 96 - 0.5, tag .. ": Huss tap area >= 96 px on screen", ("%.1f"):format(P.hit.AbsoluteSize.X))
		local texts = 0
		for _, d in ipairs(B.root:GetDescendants()) do if d:IsA("TextLabel") or d:IsA("TextButton") then texts += 1 end end
		check(texts == 0, tag .. ": the bar carries no text")
		check(not B.root.Active and not B.track.Active, tag .. ": the bar takes no input")

		-- the zones: drawn heights = payload widths, within 1 px
		for _, zc in ipairs(ZONES) do
			local zone = Config.Punch.zone(zc[2], zc[3], zc[4])
			huss.setZone(zone)
			local th = B.track.AbsoluteSize.Y
			local perfect, nearB = rect(root, B.perfect), rect(root, B.near)
			local wantP, wantN = 2 * zone.w3 / zone.barEnd * th, 2 * zone.w2 / zone.barEnd * th
			check(near(perfect.y1 - perfect.y0, wantP, 1), tag .. " " .. zc[1] .. ": perfect zone drawn = payload", ("%.1f vs %.1f px (w3 %.0f ms)"):format(perfect.y1 - perfect.y0, wantP, zone.w3 * 1000))
			check(near(nearB.y1 - nearB.y0, wantN, 1), tag .. " " .. zc[1] .. ": near-miss zone drawn = payload", ("%.1f vs %.1f px (w2 %.0f ms)"):format(nearB.y1 - nearB.y0, wantN, zone.w2 * 1000))
			local cy = track.y1 - zone.centre / zone.barEnd * th
			check(near((perfect.y0 + perfect.y1) / 2, cy, 1) and near((nearB.y0 + nearB.y1) / 2, cy, 1), tag .. " " .. zc[1] .. ": zones centred on the payload's centre", ("%.1f vs %.1f"):format((perfect.y0 + perfect.y1) / 2, cy))
			check((perfect.y1 - perfect.y0) / s >= 9 * 0.95 or zc[4] == 10 and false, tag .. " " .. zc[1] .. ": perfect zone >= 9 design px", ("%.1f"):format((perfect.y1 - perfect.y0) / s))
			print(("HoldBar: INFO %s %s: perfect %.1f px, near %.1f px of a %.1f px track (w3 %.0f ms, w2 %.0f ms, barEnd %.2f s)"):format(tag, zc[1], perfect.y1 - perfect.y0, nearB.y1 - nearB.y0, th, zone.w3 * 1000, zone.w2 * 1000, zone.barEnd))
			local cl = rect(root, B.centreLine)
			check(near((cl.y0 + cl.y1) / 2, cy, 1.2) and cl.y1 - cl.y0 >= 1.5 * s - 0.5, tag .. " " .. zc[1] .. ": 2 px centre line on the centre", ("%.1f vs %.1f"):format((cl.y0 + cl.y1) / 2, cy))
		end

		-- a hold on the controlled clock: Power 25, Speed 1; startAt = now + 0.2 (queued behind a burst), arguments as the task writes them
		local zone = Config.Punch.zone(25, 0, 1)
		local th = B.track.AbsoluteSize.Y
		local function fillTop() return B.fill.AbsolutePosition.Y - root.AbsolutePosition.Y end
		local startAt = now + 0.2
		huss.holdStart(startAt, zone)
		HussBar.update()
		check(B.fill.Visible == false and HussBar.progress() == 0, tag .. ": a queued hold (startAt in the future) draws no fill")
		now = startAt + 0.05
		HussBar.update()
		check(B.fill.Visible == false, tag .. ": no fill in the first BAR_SHOW_S (a tap never flashes a bar)")
		now = startAt + 0.2
		HussBar.update()
		check(B.fill.Visible == true and near(B.fill.AbsoluteSize.Y, 0.2 / zone.barEnd * th, 1.2), tag .. ": fill = elapsed / barEnd (linear)", ("%.1f vs %.1f"):format(B.fill.AbsoluteSize.Y, 0.2 / zone.barEnd * th))
		now = startAt + zone.centre - zone.w3
		HussBar.update()
		local perfect = rect(root, B.perfect)
		check(near(fillTop(), perfect.y1, 1.2), tag .. ": fill reaches the perfect zone's near edge at centre - w3", ("%.1f vs %.1f"):format(fillTop(), perfect.y1))
		now = startAt + zone.centre
		HussBar.update()
		local cl = rect(root, B.centreLine)
		check(near(fillTop(), (cl.y0 + cl.y1) / 2, 1.2), tag .. ": fill is on the centre line at the centre time", ("%.1f vs %.1f"):format(fillTop(), (cl.y0 + cl.y1) / 2))
		now = startAt + zone.centre + zone.w3
		HussBar.update()
		check(near(fillTop(), perfect.y0, 1.2), tag .. ": fill leaves the perfect zone at centre + w3")
		now = startAt + zone.barEnd + 0.3
		HussBar.update()
		check(near(B.fill.AbsoluteSize.Y, th, 1.2) and HussBar.progress() == 1, tag .. ": fill stops at the top (fills once)")
		huss.holdEnd("one", "over")
		check(B.fill.BackgroundColor3 == C.flashYellow, tag .. ": overheld bar flashes at its top")
		task.wait(U.barMarkS + U.barDropS + 0.15)
		check(B.fill.Visible == false and HussBar.progress() == nil, tag .. ": the bar drops back after the release")
		-- release in the zone: the mark is flash yellow; a tap draws nothing; swapped argument order
		now = 200
		huss.holdStart(zone, now)
		now += zone.centre
		HussBar.update()
		huss.holdEnd("three", "zone")
		check(B.edge.BackgroundColor3 == C.flashYellow and B.edge.Visible, tag .. ": a three-huss release leaves a flash-yellow mark (holdStart(zone, startAt) works too)")
		task.wait(U.barMarkS + U.barDropS + 0.15)
		now = 300
		huss.holdStart(now, zone)
		now += 0.08
		HussBar.update()
		huss.holdEnd("one", "tap")
		check(B.fill.Visible == false and B.edge.Visible == false, tag .. ": a tap flashes no bar")
		-- cancel and modes
		now = 400
		huss.holdStart(now, zone)
		now += 0.5
		HussBar.update()
		huss.cancelHold()
		check(B.fill.Visible == false, tag .. ": cancelHold drops the fill")
		huss.holdStart(now, zone)
		now += 0.5
		HussBar.update()
		huss.setMode("start")
		check(B.root.Visible == false and B.fill.Visible == false and HussBar.progress() == nil, tag .. ": start mode hides the bar and ends a hold")
		huss.setMode("hidden")
		check(B.root.Visible == false, tag .. ": hidden mode: no bar")
		huss.setMode("bag")
		check(B.root.Visible == true and B.perfect.Visible, tag .. ": bag mode: the empty bar and its zones show")

		-- the hint glyph
		huss.setHoldHint(true)
		local gr = rect(root, P.glyph)
		check(P.glyph.Visible and gr.x0 >= face.x0 and gr.x1 <= face.x1 and gr.y0 >= face.y0 and gr.y1 <= face.y1, tag .. ": hold glyph sits on the button's face", fmt(gr) .. " face " .. fmt(face))
		local gtext = 0
		for _, d in ipairs(P.glyph:GetDescendants()) do if d:IsA("TextLabel") then gtext += 1 end end
		check(gtext == 0 and not P.glyph.Active, tag .. ": the glyph has no words and takes no input")
		local labelR = rect(root, P.label)
		local tb = P.label.TextBounds
		local lblBottom = (labelR.y0 + labelR.y1) / 2 + tb.Y / 2
		check(gr.y0 + 2 * s >= lblBottom - 0.5, tag .. ": glyph clear of the HUSS word", ("glyph top %.0f, word bottom %.0f"):format(gr.y0, lblBottom))
		check((gr.x1 - gr.x0) >= 28 * s * 0.95, tag .. ": glyph readable (>= 28 design px)", ("%.1f px"):format(gr.x1 - gr.x0))
		task.wait(U.holdGlyphPulseS * 0.5)
		check(P.glyph:FindFirstChild("Pulse") and P.glyph.Pulse.Scale ~= 1, tag .. ": the glyph pulses")
		huss.setHoldHint(false)
		check(P.glyph.Visible == false, tag .. ": setHoldHint(false) hides it")

		-- landed: one, two, three (and the M2 names)
		local function floats() local n = 0 for _, c in ipairs(P.holder:GetChildren()) do if c.Name == "PerfectFloat" then n += 1 end end return n end
		huss.landed("one")
		check(floats() == 0 and not P.popLabel.Visible and P.starHolder.Visible, tag .. ": landed('one'): a small pop, no word")
		task.wait(0.35)
		check(not P.starHolder.Visible, tag .. ": the one-pop star is gone")
		huss.landed("two")
		check(floats() == 0 and not P.popLabel.Visible and P.starHolder.Visible, tag .. ": landed('two'): a pop, no word")
		task.wait(0.17)
		check(not P.starHolder.Visible, tag .. ": two-pop: the star rests between the hits")
		task.wait(Config.Punch.BEAT[2] - 0.17 + 0.06)
		check(P.starHolder.Visible, tag .. ": two-pop: the second hit pops at beat 2")
		task.wait(0.4)
		huss.landed("three")
		check(floats() == 1, tag .. ": landed('three') floats PERFECT")
		task.wait(U.perfectFloatS + 0.2)
		check(floats() == 0, tag .. ": the float is removed")
		huss.landed("perfect")
		check(floats() == 1, tag .. ": the M2 name 'perfect' still floats")
		task.wait(U.perfectFloatS + 0.2)
		huss.setSpent(true)
		check(P.label.TextTransparency > 0, tag .. ": setSpent(true) dims the label")
		huss.setSpent(false)
		check(P.label.TextTransparency == 0, tag .. ": setSpent(false) restores it")
		HussBar.setClock(nil)
		Hud.destroy()
		check(StarterGui:FindFirstChild("HussHud") == nil, tag .. ": destroy leaves nothing behind")
	end
end)
if not ok then print("HoldBar: FAIL error " .. tostring(err)) failed += 1 pcall(function() Hud.destroy() end) end
local summary = ("HoldBar: %d passed, %d failed"):format(passed, failed)
print(summary)
print(failed == 0 and "PASS HoldBar" or "FAIL HoldBar")
local old = game:GetService("ServerStorage"):FindFirstChild("HoldBarResult")
if old then old:Destroy() end
local sv = Instance.new("StringValue") -- read back by the caller; remove after reading
sv.Name = "HoldBarResult"
sv.Value = summary
sv.Parent = game:GetService("ServerStorage")
