if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-F-3 (gui-designer): the fight overlay and the hold bar when the boss fights back (P3).
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensFight.lua")     (edit mode, studio lock held, after a sync)
-- Drives Ui/FightOverlay's listeners (and the hub path once) with a fake clock, so nothing waits in real time. At each viewport (phone 874x402,
-- small phone 640x300, tablet 1024x768, desktop 1280x720, mouse) it builds the HUD and checks:
--   F1  wind-up: the rim is band.brutal, the red ring is at 1.6x at progress 0, 1.5x...1.075x at the strike (FightEvents' clock), the LET GO! tag
--       shows from the skin's word, the bar widens and its outline turns red
--   F2  the strike line: its place = (strikeAt - now) / barEnd (idle) or (strikeAt - startAt) / barEnd (a hold in progress), clamped to the top; the
--       red tint is ABOVE the line and UNDER the yellow band; the line is 4 px red with ink each side; the bar is wide enough on the real screen
--   F3  never covered: the bar's counter zone against the fight plate, the Run button, the Huss button, the LET GO! tag, the counters, the left slot
--       stack, the small event banner (sits under the plate) and the closing ring (drawn UNDER the bar); everything inside the screen
--   F4  counter: COUNTER! (DODGE! in dodge mode) in flash yellow at 26 px, the telegraph cleared, motion pop vs none when reduced
--   F5  hit: the red edge flash (0.3 strength, 0.75 reduced) and gone 0.3 s later; the telegraph cleared
--   F6  moved / ended / hide clear the telegraph; the hub path (FightEvents.emit) reaches the overlay
--   F7  hearts: 28 px wide (cell 4) for up to 6, cell 3 for 7 and 8; every heart inside the plate and clear of the health number; the last one beats
--       (sampled over time) and stops when a heart is gained; reduced: no beat, a white mark; a lost heart shakes the rest once
--   F8  look: strict stud audit, no text under 14 px on screen, touch targets, text fit (Kit.textAudit), text never on studs, in the wind-up state
--   F9  reduced motion: ring at its end size from the start, no plate pop, no counter pop, no beat
--   F10 guards: junk info, missing fields, a second wind-up, hide during a wind-up raise nothing
--   F11 the fight clock (M5 W5): none without endsAt; calm / warning at 10 s / urgent at 5 s (ring when reduced) / TIME!; the tick once a second; clear of the
--       hold bar, the Huss button, its ring, the tag, Run and the event slot; toasts drop below it; the stamp outlives the plate; studs seen, text fits
-- On-screen mode (leave it up for the main session's look): workspace:SetAttribute("ScreensFightShow", "windup" | "hit" | "lastheart" | "reduced"),
-- ScreensFightVp = phone | small | tablet | desktop; run the script; clear the attribute and run it again to remove the HUD. It loops: a 2 s wind-up
-- every 3.5 s on the real server clock, countered on the 1st, 3rd... and hit on the 2nd, 4th...; "lastheart" starts with one heart.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Controllers = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Controllers")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
-- M5 G1 (M5-F-3 x M5-U-1): the Kit is "reduced" outside play (M5-U1-1), so Kit.popScale / shake / slam do nothing in edit mode;
-- the motion rows (F4 pop, F7 shake) force the Kit's motion on around themselves only (layout rows measure at rest)
local HussBar = require(Ui.HussBar)
local HussButton = require(Ui.HussButton)
local FightOverlay = require(Ui.FightOverlay)
local EventBanner = require(Ui.EventBanner)
local FightEvents = require(Controllers.FightEvents)
local Skin = require(ReplicatedStorage.Shared.Skin)
local Config = require(ReplicatedStorage.Shared.Config)
local U, C, N = Skin.Tokens.ui, Skin.Tokens.colors, Skin.Names

local VPS = {
	phone = { name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	small = { name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	tablet = { name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	desktop = { name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
}
local ORDER = { "phone", "small", "tablet", "desktop" }

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("ScreensFight: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end

local function rect(root, o)
	local s = Kit.scale()
	local p, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function fmt(r) return ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 0.02) end

local function clean()
	pcall(function() Hud.destroy() end)
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" then g:Destroy() end
	end
end

-- the zone a Power-25 player sees, the same the hold bar demo uses
local ZONE = Config.Punch.zone(25, 0, 1)

local T0, T = 5000000, 5000000
local function setup(v, hearts)
	clean()
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	for i, n in ipairs({ "shop", "rebirth", "settings", "bag" }) do
		Hud.tile(n, N.ui.tiles[n], i, function() end)
	end
	Hud.huss.setMode("fight")
	Hud.fight.show({ creatureId = "z1_t1", band = "brutal", health = 150, maxHealth = 250, hearts = hearts or 3 })
	HussButton.setZone(ZONE)
	HussBar.setClock(function() return T end)
	HussButton.parts().progressFn = function(info)
		if type(info) ~= "table" or type(info.windupAt) ~= "number" or type(info.strikeAt) ~= "number" then return 0 end -- M5 G1: F10 feeds junk
		return math.clamp((T - info.windupAt) / (info.strikeAt - info.windupAt), 0, 1)
	end
	FightOverlay._reduced = false
	FightOverlay._motion = nil
	T = T0
	task.wait()
	return root
end

local function windup(len)
	local info = { fightId = 1, seq = 1, windupAt = T, strikeAt = T + (len or 2), mode = "counter" }
	FightOverlay.onWindup(info)
	HussButton.update()
	return info
end

local function floatLabel()
	local h = HussButton.instance()
	return h and h:FindFirstChild("PerfectFloat")
end
local function clearFloats()
	local h = HussButton.instance()
	if h then
		for _, d in ipairs(h:GetChildren()) do
			if d.Name == "PerfectFloat" then d:Destroy() end
		end
	end
end

local function auditTree(tag, tree, touch)
	local a = Kit.studAudit(tree, true)
	check(a.checked > 0 and #a.flat == 0, tag .. ": F8 every surface carries the stud tile (" .. a.studded .. " of " .. a.checked .. ")", a.flat[1])
	check(#a.weak == 0, tag .. ": F8 every tile is visible", a.weak[1])
	check(#a.studdedWells == 0, tag .. ": F8 no text well carries studs", a.studdedWells[1])
	check(#(a.underText or {}) + #(a.layoutSkipped or {}) == 0, tag .. ": F8 REL-UI-1 every glyph straight on the studs and readable (" .. (a.underPatched or 0) .. " of " .. (a.underChecked or 0) .. " cleared)", (a.underText or {})[1] or (a.layoutSkipped or {})[1])
	local au = Kit.audit(tree)
	check(#au.smallText == 0, tag .. ": F8 no text under 14 px on screen (" .. au.texts .. " looked at)", au.smallText[1] and (au.smallText[1].name .. (" %.1f px"):format(au.smallText[1].px)))
	if touch then
		check(#au.smallTarget == 0, tag .. ": F8 every touch target 44 px (" .. au.targets .. ")", au.smallTarget[1] and (au.smallTarget[1].name .. (" %.0fx%.0f"):format(au.smallTarget[1].w, au.smallTarget[1].h)))
	end
	local ta = Kit.textAudit(tree)
	check(#ta.cut == 0, tag .. ": F8 no text cut (" .. ta.checked .. " measured)", ta.cut[1] and (ta.cut[1].name .. " " .. ta.cut[1].text))
	check(#ta.onStuds == 0, tag .. ": F8 no body text on studs", ta.onStuds[1] and ta.onStuds[1].name)
end

-- ------------------------------------------------------------------------------------------------ on-screen mode
local show = workspace:GetAttribute("ScreensFightShow")
workspace:SetAttribute("ScreensFightRun", (workspace:GetAttribute("ScreensFightRun") or 0) + 1)
local run = workspace:GetAttribute("ScreensFightRun")
if type(show) == "string" and show ~= "" then
	local v = VPS[workspace:GetAttribute("ScreensFightVp") or "phone"] or VPS.phone
	clean()
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	for i, n in ipairs({ "shop", "rebirth", "settings", "bag" }) do
		Hud.tile(n, N.ui.tiles[n], i, function() end)
	end
	Hud.huss.setMode("fight")
	FightOverlay._reduced = show == "reduced"
	FightOverlay._motion = true
	Hud.fight.show({ creatureId = "z2_t3", band = "brutal", health = 180, maxHealth = 300, hearts = show == "lastheart" and 1 or 3 })
	HussButton.setZone(Config.Punch.zone(25, 0, 1))
	HussBar.setClock(nil)
	task.spawn(function()
		local i = 0
		while workspace:GetAttribute("ScreensFightRun") == run and Hud.root() do
			i += 1
			local now = workspace:GetServerTimeNow()
			local info = { fightId = 1, seq = i, windupAt = now, strikeAt = now + 2, mode = "counter" }
			FightEvents.emit("windup", info)
			task.wait(2)
			if workspace:GetAttribute("ScreensFightRun") ~= run then return end
			if i % 2 == 1 and show ~= "hit" then
				FightEvents.emit("countered", info)
			else
				FightEvents.emit("hit", info)
			end
			task.wait(1.5)
		end
	end)
	print("ScreensFight: on-screen mode " .. show .. " at " .. v.name .. " (clear ScreensFightShow and run again to remove)")
	return
end

-- ------------------------------------------------------------------------------------------------ the checks
local oldBanner = Config.Events.BANNER_S
local ok, err = pcall(function()
	for _, key in ipairs(ORDER) do
		local v = VPS[key]
		local tag = v.name
		local touch = not v.mouse
		local root = setup(v, 3)
		local parts = FightOverlay.parts()
		local hb = HussButton.parts()
		local bar = HussBar.parts()
		local H = HussButton.diameter()
		local scale = Kit.scale()

		-- F1 wind-up ---------------------------------------------------------------------------------------------------------------
		check(hb.faceStroke.Color == C.ink and not hb.ring.Visible and not hb.letGo.Visible and not bar.strike.Visible, tag .. ": F1 at rest: ink rim, no ring, no tag, no strike line")
		local info = windup(2)
		check(hb.faceStroke.Color == C.band.brutal, tag .. ": F1 the rim turns band.brutal")
		check(hb.ring.Visible and hb.ringLine.Color == C.band.brutal, tag .. ": F1 the ring shows in band.brutal")
		check(near(hb.ring.Size.X.Offset / H, U.ringStartScale, 0.01), tag .. ": F1 the ring starts at 1.6x the button", hb.ring.Size.X.Offset / H)
		T = T0 + 1
		HussButton.update()
		check(near(hb.ring.Size.X.Offset / H, (U.ringStartScale + U.ringLandScale) / 2, 0.01), tag .. ": F1 halfway = halfway between 1.6x and 1.075x", hb.ring.Size.X.Offset / H)
		T = T0 + 2
		HussButton.update()
		check(near(hb.ring.Size.X.Offset / H, U.ringLandScale, 0.01), tag .. ": F1 at the strike the ring meets the button (1.075x)", hb.ring.Size.X.Offset / H)
		T = T0
		HussButton.update()
		local fb = N.ui.fightBack
		check(type(fb) == "table" and type(fb.letGo) == "string" and fb.letGo ~= "", tag .. ": F1 Names.ui.fightBack.letGo exists (patch for G1 in m5-f3-fight-ui.md)", fb and fb.letGo)
		check(hb.letGo.Visible == (type(fb) == "table" and fb.letGo ~= nil) and (not fb or not fb.letGo or hb.letGoWord.Text == string.upper(fb.letGo)), tag .. ": F1 the LET GO! tag shows the skin's word", hb.letGoWord.Text)
		check(bar.trackStroke.Color == C.band.brutal, tag .. ": F1 the bar's outline turns red")
		check(near(bar.root.Size.X.Offset, U.barWidthPx + 12, 0.5), tag .. ": F1 the bar is 12 px wider during the wind-up", bar.root.Size.X.Offset)
		local barWpx = bar.root.AbsoluteSize.X
		check(barWpx >= 14, tag .. ": F1 the bar is at least 14 screen px wide (" .. ("%.1f"):format(barWpx) .. ")", barWpx)
		check(hb.popLabel.Visible == false, tag .. ": F1 no grade word under the tag")

		-- F2 the strike line -------------------------------------------------------------------------------------------------------
		local share = HussBar.windupShare()
		check(share ~= nil and near(share, math.min(2 / ZONE.barEnd, 1), 0.001), tag .. ": F2 idle: the line sits at (strikeAt - now) / barEnd", share)
		check(bar.strike.Visible, tag .. ": F2 the strike line shows")
		check(bar.strike.Size.Y.Offset >= 6 and bar.strike.Red.Size.Y.Offset == -2, tag .. ": F2 4 px red with 1 px ink each side")
		check(bar.strike.Red.BackgroundColor3 == C.band.brutal and bar.strike.BackgroundColor3 == C.ink, tag .. ": F2 the line is band.brutal on ink")
		check(bar.danger.Visible == (share < 0.999), tag .. ": F2 the red tint shows when the line is below the top")
		if share < 0.999 then
			check(near(bar.danger.Size.Y.Scale, 1 - share, 0.001) and bar.danger.Position.Y.Scale == 0, tag .. ": F2 the tint runs from the top down to the line (too late)")
		end
		check(bar.danger.ZIndex < bar.perfect.ZIndex and bar.danger.ZIndex < bar.near.ZIndex and bar.danger.ZIndex > bar.fill.ZIndex, tag .. ": F2 the tint is over the fill and UNDER the yellow bands")
		check(bar.strike.ZIndex > bar.edge.ZIndex, tag .. ": F2 the line is over everything")
		T = T0 + 1
		local share2 = HussBar.windupShare()
		check(share2 ~= nil and share2 < share, tag .. ": F2 the line falls as the strike nears", share2)
		HussBar.holdStart(T - 0.3, ZONE)
		T += 0.2
		HussBar.update()
		local share3 = HussBar.windupShare()
		check(share3 ~= nil and near(share3, math.min((T0 + 2 - (T0 + 0.7)) / ZONE.barEnd, 1), 0.001), tag .. ": F2 a hold in progress: the line is fixed by its start", share3)
		T += 0.3
		local share4 = HussBar.windupShare()
		check(share4 == share3, tag .. ": F2 and does not move while the hold runs", share4)
		HussBar.cancel()
		T = T0 + 2.05
		check(HussBar.windupShare() == nil, tag .. ": F2 after the strike no line is drawn")
		T = T0

		-- F3 never covered ---------------------------------------------------------------------------------------------------------
		local plateR = rect(root, parts.plate)
		local barR = rect(root, bar.root)
		local trackR = rect(root, bar.track)
		local runR = rect(root, parts.run.root)
		local hussR = rect(root, hb.face)
		local tagR = rect(root, hb.letGo)
		local rootW, rootH = root.AbsoluteSize.X / scale, root.AbsoluteSize.Y / scale
		check(not overlap(barR, plateR), tag .. ": F3 the bar is clear of the fight plate", fmt(barR) .. " vs " .. fmt(plateR))
		check(not overlap(barR, runR), tag .. ": F3 the bar is clear of Run", fmt(barR) .. " vs " .. fmt(runR))
		check(not overlap(barR, hussR), tag .. ": F3 the bar is clear of the Huss button", fmt(barR) .. " vs " .. fmt(hussR))
		check(not overlap(tagR, plateR) and not overlap(tagR, barR), tag .. ": F3 the LET GO! tag is clear of the plate and the bar", fmt(tagR) .. " plate " .. fmt(plateR) .. " bar " .. fmt(barR))
		local ctr = require(Ui.Counters).instance()
		local cr = ctr and rect(root, ctr)
		check(not cr or not overlap(barR, cr), tag .. ": F3 the bar is clear of the counters", cr and fmt(cr))
		local tilesF = root:FindFirstChild("Tiles")
		local tr = tilesF and tilesF.Visible and rect(root, tilesF)
		check(not tr or not overlap(barR, tr), tag .. ": F3 the bar is clear of the left slot stack", tr and fmt(tr))
		for _, nm in ipairs({ "TilesR", "TilesS" }) do -- M6 UI-1: the right column and the Sell column
			local rc = root:FindFirstChild(nm)
			local rr = rc and rc.Visible and rect(root, rc)
			check(not rr or not overlap(barR, rr), tag .. ": F3 the bar is clear of " .. nm, rr and fmt(rr))
		end
		check(barR.x0 >= 0 and barR.y0 >= 0 and barR.x1 <= rootW and barR.y1 <= rootH, tag .. ": F3 the bar is inside the screen", fmt(barR))
		check(tagR.x0 >= 0 and tagR.y0 >= 0 and tagR.x1 <= rootW, tag .. ": F3 the LET GO! tag is inside the screen", fmt(tagR))
		check(hb.ring.ZIndex < bar.root.ZIndex, tag .. ": F3 the closing ring is drawn UNDER the bar (it never covers the counter zone)")
		check(bar.root.ZIndex >= hb.ring.ZIndex + 1 and bar.root.Parent == hb.ring.Parent, tag .. ": F3 bar and ring share the holder, the bar on top")
		-- the ring at its widest against the plate
		local ringR = rect(root, hb.ring)
		check(not overlap(ringR, plateR), tag .. ": F3 the ring at 1.6x is clear of the fight plate", fmt(ringR) .. " vs " .. fmt(plateR))
		-- the small event banner sits under the plate in a fight: it must not reach the bar or the tag. W2 merge: the small banner is the
		-- CALENDAR-off path (with CALENDAR on, Ui/EventChip owns the slot: EventBanner chipOwns); force it off for this row, restored below.
		local okEC, EventChipM = pcall(require, Ui.EventChip)
		local calWas = okEC and EventChipM._calendarOn
		if okEC then EventChipM._calendarOn = false end
		EventBanner.build({ manual = true })
		EventBanner._reduced = false
		EventBanner._now = function() return T end
		EventBanner.onState({ titan = { zone = 3, creatureId = "z3_t5", roamerId = "z3_titan", endsAt = T + 300 } })
		EventBanner.tick(0)
		task.wait()
		local snap = EventBanner.snapshot()
		if snap.banner and snap.banner.face then
			local br = rect(root, snap.banner.face)
			check(not overlap(br, barR), tag .. ": F3 the event banner never covers the bar's counter zone", fmt(br) .. " vs " .. fmt(barR))
			check(not overlap(br, tagR), tag .. ": F3 the event banner never covers the LET GO! tag", fmt(br) .. " vs " .. fmt(tagR))
			check(not overlap(br, ringR), tag .. ": F3 the event banner is clear of the ring at 1.6x", fmt(br) .. " vs " .. fmt(ringR))
			check(br.y0 >= plateR.y1 - 0.5, tag .. ": F3 the banner sits under the fight plate", fmt(br))
			print(("ScreensFight: INFO %s banner %s"):format(tag, fmt(br)))
		else
			check(false, tag .. ": F3 the small event banner showed")
		end
		EventBanner.destroy()
		EventBanner._now = nil
		if okEC then EventChipM._calendarOn = calWas end
		print(("ScreensFight: INFO %s scale %.3f plate %s bar %s track %s tag %s ring1.6 %s huss %s run %s bar px %.1f"):format(tag, scale, fmt(plateR), fmt(barR), fmt(trackR), fmt(tagR), fmt(ringR), fmt(hussR), fmt(runR), barWpx))
		task.wait(0.2) -- M5 G1: the LET GO! tag slams in from 0.5 over 0.14 s (tweens run in edit mode): audit it at rest
		auditTree(tag .. " windup", Hud.huss.instance(), touch)
		auditTree(tag .. " plate", FightOverlay.instance(), touch)

		-- F4 counter ---------------------------------------------------------------------------------------------------------------
		clearFloats()
		Kit.forceMotion(true)
		FightOverlay.onCountered({ mode = "counter" })
		Kit.forceMotion(false)
		check(hb.faceStroke.Color == C.ink and not hb.ring.Visible and not hb.letGo.Visible and not bar.strike.Visible and not bar.danger.Visible, tag .. ": F4 the telegraph clears on a counter")
		check(bar.trackStroke.Color == C.ink and near(bar.root.Size.X.Offset, U.barWidthPx, 0.5), tag .. ": F4 the bar is back to its width and outline")
		local fl = floatLabel()
		check(fl ~= nil and fl.Text == string.upper(fb.counter), tag .. ": F4 COUNTER! shows", fl and fl.Text)
		check(fl ~= nil and fl.TextColor3 == C.flashYellow, tag .. ": F4 in flash yellow")
		check(fl ~= nil and fl.TextSize >= 26 - 1, tag .. ": F4 at 26 design px", fl and fl.TextSize) -- M5 G1: TextSize is design px under the HUD UIScale (26 at scale 1.1 failed)
		check(fl ~= nil and fl:FindFirstChild("Pop") ~= nil, tag .. ": F4 it pops (UIScale Pop)")
		local pop = fl and fl:FindFirstChild("Pop")
		check(pop ~= nil and pop.Scale > 1, tag .. ": F4 the pop starts above 1 (1.3x the PERFECT pop)", pop and pop.Scale)
		clearFloats()
		FightOverlay.onCountered({ mode = "dodge" })
		fl = floatLabel()
		check(fl ~= nil and fl.Text == string.upper(fb.dodge), tag .. ": F4 dodge mode: DODGE!", fl and fl.Text)
		clearFloats()

		-- F5 hit -------------------------------------------------------------------------------------------------------------------
		windup(2)
		FightOverlay.onHit({ mode = "counter", hearts = 2 })
		check(hb.faceStroke.Color == C.ink and not hb.ring.Visible and not bar.strike.Visible, tag .. ": F5 the telegraph clears on a hit")
		check(parts.edge.Visible and parts.edgeBands[1].BackgroundTransparency < 0.5, tag .. ": F5 the red edge flashes", parts.edgeBands[1].BackgroundTransparency)
		check(parts.edgeBands[1].BackgroundColor3 == C.band.brutal, tag .. ": F5 in band.brutal")
		for _, b in ipairs(parts.edgeBands) do
			local r = rect(root, b)
			check(r.x0 >= -1 and r.y0 >= -1 and r.x1 <= rootW + 1 and r.y1 <= rootH + 1, tag .. ": F5 edge band " .. b.Name .. " inside the screen", fmt(r))
		end
		task.wait(0.35)
		check(not parts.edge.Visible, tag .. ": F5 the flash is gone after 0.3 s")

		-- F6 moved / ended / hide, and the hub ----------------------------------------------------------------------------------------
		windup(2)
		FightOverlay.clearTelegraph({})
		check(not hb.ring.Visible and hb.faceStroke.Color == C.ink, tag .. ": F6 moved clears the telegraph")
		local hubInfo = { fightId = 2, seq = 3, windupAt = T, strikeAt = T + 2, mode = "counter" }
		FightEvents.emit("windup", hubInfo)
		task.wait()
		check(hb.ring.Visible and hb.windup == hubInfo, tag .. ": F6 FightEvents.emit('windup') reaches the overlay")
		FightEvents.emit("ended", { fightId = 2 })
		task.wait()
		check(not hb.ring.Visible and hb.windup == nil, tag .. ": F6 FightEvents 'ended' clears it")
		windup(2)
		Hud.fight.hide()
		check(not hb.ring.Visible and not bar.strike.Visible, tag .. ": F6 hide() during a wind-up clears it")
		Hud.fight.show({ creatureId = "z1_t1", band = "brutal", health = 150, maxHealth = 250, hearts = 3 })

		-- F7 hearts ----------------------------------------------------------------------------------------------------------------
		for _, n in ipairs({ 3, 5, 6, 7, 8 }) do
			Hud.fight.show({ creatureId = "z1_t1", band = "brutal", health = 150, maxHealth = 250, hearts = n })
			task.wait()
			local hr0 = parts.hearts[1] and rect(root, parts.hearts[1].holder)
			local want = n <= 6 and 28 or 21
			check(#parts.hearts == n and hr0 ~= nil and near(hr0.x1 - hr0.x0, want, 0.6), tag .. ": F7 " .. n .. " hearts, each " .. want .. " px wide", hr0 and (hr0.x1 - hr0.x0))
			local pr = rect(root, parts.plate)
			local hn = rect(root, parts.healthText)
			local last = rect(root, parts.hearts[n].holder)
			check(last.y1 <= pr.y1 - 3 and parts.hearts[1] and rect(root, parts.hearts[1].holder).y0 >= rect(root, parts.track).y1, tag .. ": F7 " .. n .. " hearts sit inside the plate under the health bar", fmt(last))
			check(last.x1 <= hn.x1 and not overlap(last, { x0 = hn.x1 - 74, x1 = hn.x1, y0 = hn.y0, y1 = hn.y1 }), tag .. ": F7 " .. n .. " hearts clear of the health number", fmt(last) .. " vs " .. fmt(hn))
		end
		check(near(rect(root, parts.plate).y1 - rect(root, parts.plate).y0, 82, 0.5), tag .. ": F7 the plate is still 82 px tall (the banner and the ring sit under it)")
		Hud.fight.show({ creatureId = "z1_t1", band = "brutal", health = 150, maxHealth = 250, hearts = 3 })
		FightOverlay.setHearts(1)
		check(parts.beatAt == 1 and parts.hearts[1].holder:FindFirstChild("Beat") ~= nil, tag .. ": F7 one heart left: it beats")
		local maxScale, sawBelow = 1, false
		for _ = 1, 20 do
			task.wait(0.05)
			local sc = parts.hearts[1].holder:FindFirstChild("Beat")
			if sc then
				maxScale = math.max(maxScale, sc.Scale)
				sawBelow = sawBelow or sc.Scale < 1.02
			end
		end
		check(maxScale >= 1.06, tag .. ": F7 the beat swells (sampled over 1 s)", maxScale)
		FightOverlay.setHearts(2)
		task.wait(0.05)
		check(parts.beatAt == nil and (parts.hearts[1].holder.Beat.Scale == 1), tag .. ": F7 two hearts: the beat stops", parts.hearts[1].holder.Beat.Scale)
		-- a lost heart: the rest shake once
		FightOverlay.setHearts(3)
		local base = parts.hearts[1].holder.Position
		Kit.forceMotion(true)
		FightOverlay.setHearts(2)
		Kit.forceMotion(false)
		check(parts.hearts[1].holder.Position ~= base, tag .. ": F7 a lost heart: the hearts that remain shake")
		task.wait(0.2)
		check(parts.hearts[1].holder.Position == base, tag .. ": F7 and settle back")
		-- reduced: still, a white mark
		FightOverlay._reduced = true
		FightOverlay.setHearts(3)
		FightOverlay.setHearts(1)
		task.wait(0.15)
		local rs = parts.hearts[1].holder:FindFirstChild("Beat")
		check((rs == nil or rs.Scale == 1) and parts.hearts[1].holder:FindFirstChild("LastMark") ~= nil, tag .. ": F7 reduced: the last heart is still, with a white mark")
		FightOverlay._reduced = false
		FightOverlay.setHearts(3)
		check(parts.hearts[1].holder:FindFirstChild("LastMark") == nil, tag .. ": F7 the mark goes with the danger")

		-- F9 reduced motion --------------------------------------------------------------------------------------------------------
		FightOverlay._reduced = true
		clearFloats()
		local plateScale = parts.plate:FindFirstChild("Pop")
		if plateScale then plateScale.Scale = 1 end
		windup(2)
		check(near(hb.ring.Size.X.Offset / H, U.ringLandScale, 0.01), tag .. ": F9 reduced: the ring is drawn at its end size from the start", hb.ring.Size.X.Offset / H)
		check(hb.ring.Visible and hb.ringLine.Color == C.band.brutal and hb.letGo.Visible == (fb.letGo ~= nil) and bar.strike.Visible, tag .. ": F9 reduced: ring colour, tag and strike line still show")
		check(parts.plate:FindFirstChild("Pop") == nil or parts.plate.Pop.Scale == 1, tag .. ": F9 reduced: the plate does not pop")
		FightOverlay.onCountered({ mode = "counter" })
		fl = floatLabel()
		check(fl ~= nil and fl:FindFirstChild("Pop") == nil, tag .. ": F9 reduced: COUNTER! appears at rest, no pop", fl and fl:FindFirstChild("Pop"))
		clearFloats()
		windup(2)
		FightOverlay.onHit({})
		check(parts.edge.Visible and parts.edgeBands[1].BackgroundTransparency >= 0.7, tag .. ": F9 reduced: the edge is a soft fade, not a flash", parts.edgeBands[1].BackgroundTransparency)
		task.wait(0.35)
		FightOverlay._reduced = false

		-- F11 the fight clock (M5 W5; m5-fight-rules-2.md: a 30 s clock on every fight but the tutorial's) --------------------------
		do
			local TIME = Config.Fight.TIME
			T = T0
			FightOverlay._now = function() return T end
			FightOverlay._reduced = false
			check(parts.clock ~= nil and parts.timeUp ~= nil, tag .. ": F11 the overlay has a clock plate and a TIME! stamp")
			check(not FightOverlay.clockShowing() and FightOverlay.clockState().state == "off", tag .. ": F11 no endsAt = no clock (the tutorial's fights)")
			Hud.fight.show({ creatureId = "z1_t1", band = "fair", health = 250, maxHealth = 250, hearts = 3, endsAt = T0 + TIME.LIMIT_S, timeLimitS = TIME.LIMIT_S, clockHint = true })
			task.wait(0.15)
			local st = FightOverlay.clockState()
			check(FightOverlay.clockShowing() and st.state == "calm" and st.secs == TIME.LIMIT_S, tag .. ": F11 calm above " .. TIME.WARN_S .. " s, the whole seconds left", st.state .. " " .. tostring(st.secs))
			check(parts.clock.plate.BackgroundColor3 == C.plateBlue and parts.clock.text.Text == ((N.ui.fightClock.secs):gsub("{s}", tostring(TIME.LIMIT_S))), tag .. ": F11 calm: plate blue, the skin's word with the number", parts.clock.text.Text)
			-- never over the hold bar, the Huss button, Run, the ring or the tag: measured with a wind-up on (the widest the bar gets)
			windup(2)
			HussButton.update()
			local clockR = rect(root, parts.clock.plate)
			local plateR2 = rect(root, parts.plate)
			local barR2, hussR2, runR2 = rect(root, bar.root), rect(root, hb.face), rect(root, parts.run.root)
			local ringR = rect(root, hb.ring)
			local tagR2 = rect(root, hb.letGo)
			check(not overlap(clockR, barR2) and not overlap(clockR, hussR2) and not overlap(clockR, ringR) and not overlap(clockR, tagR2), tag .. ": F11 the clock is clear of the hold bar, the Huss button, its ring and the LET GO tag", fmt(clockR) .. " bar " .. fmt(barR2) .. " huss " .. fmt(hussR2) .. " ring " .. fmt(ringR))
			check(not overlap(clockR, runR2), tag .. ": F11 the clock is clear of Run", fmt(clockR) .. " vs " .. fmt(runR2))
			check(clockR.y0 >= plateR2.y1 - 0.5 and clockR.x0 >= 0 and clockR.x1 <= rootW and clockR.y1 <= rootH, tag .. ": F11 the clock hangs under the fight plate, inside the screen", fmt(clockR) .. " plate " .. fmt(plateR2))
			local evR = nil
			do
				local slot = Hud.eventSlot()
				evR = slot and #slot:GetChildren() > 0 and rect(root, slot) or nil
			end
			check(not evR or not overlap(clockR, evR), tag .. ": F11 the clock is clear of the event banner slot while it holds one")
			HussButton.windupEnd()
			-- the toasts drop below the clock
			local Toasts = require(Ui.Toasts)
			Toasts.build(root)
			local tp = Toasts.show("Clock check", "info")
			task.wait(0.15)
			local toastR = tp and rect(root, Toasts.instance())
			check(toastR ~= nil and toastR.y0 >= clockR.y1 - 0.5, tag .. ": F11 a toast sits below the clock", toastR and (fmt(toastR) .. " clock " .. fmt(clockR)))
			if tp then tp:Destroy() end
			-- warning at 10 s
			T = T0 + TIME.LIMIT_S - TIME.WARN_S - 0.5
			FightOverlay.clockUpdate()
			check(FightOverlay.clockState().state == "calm", tag .. ": F11 still calm just above " .. TIME.WARN_S .. " s", FightOverlay.clockState().state)
			T = T0 + TIME.LIMIT_S - TIME.WARN_S
			FightOverlay.clockUpdate()
			st = FightOverlay.clockState()
			check(st.state == "warn" and st.secs == TIME.WARN_S and parts.clock.plate.BackgroundColor3 == C.alarmOrange, tag .. ": F11 warning at " .. TIME.WARN_S .. " s: alarm orange", st.state .. " " .. tostring(st.secs))
			-- urgent at 5 s: Huss red; motion pops, reduced draws the white ring instead
			T = T0 + TIME.LIMIT_S - TIME.URGENT_S
			FightOverlay.clockUpdate()
			st = FightOverlay.clockState()
			check(st.state == "urgent" and st.secs == TIME.URGENT_S and parts.clock.plate.BackgroundColor3 == C.hussRed and not st.ring, tag .. ": F11 urgent at " .. TIME.URGENT_S .. " s: Huss red, no ring in motion mode", st.state .. " ring " .. tostring(st.ring))
			FightOverlay._reduced = true
			parts.clock.state = "warn" -- repaint under the reduced fallback
			FightOverlay.clockUpdate()
			st = FightOverlay.clockState()
			check(st.state == "urgent" and st.ring and (parts.clock.plate:FindFirstChild("Pop") == nil or parts.clock.plate.Pop.Scale == 1), tag .. ": F11 urgent, reduced motion: a white ring and no pop", tostring(st.ring))
			FightOverlay._reduced = false
			-- the tick plays once a second while urgent (Kit.onSound kind tick), nothing before
			local ticks = 0
			local offS = Kit.onSound(function(kind) if kind == "tick" then ticks += 1 end end)
			for i = 1, 4 do
				T = T0 + TIME.LIMIT_S - TIME.URGENT_S + i
				FightOverlay.clockUpdate()
			end
			offS()
			check(ticks == 4 or ticks == 3, tag .. ": F11 the tick sounds once a second in the urgent seconds (" .. ticks .. ")", ticks)
			-- time
			T = T0 + TIME.LIMIT_S
			FightOverlay.clockUpdate()
			st = FightOverlay.clockState()
			check(st.state == "time" and st.text == N.ui.fightClock.timeUp, tag .. ": F11 at 0 the clock reads TIME!", st.state .. " " .. tostring(st.text))
			FightOverlay.timeUp()
			task.wait(0.4) -- M7 W2: the stamp slams in (Kit.slam): measure it at rest, not mid-pop
			check(FightOverlay.timeUpShowing() and not FightOverlay.clockShowing(), tag .. ": F11 the TIME! stamp shows and the clock plate steps aside")
			Hud.fight.hide()
			check(FightOverlay.timeUpShowing() and not FightOverlay.clockShowing(), tag .. ": F11 the stamp outlives the plate (a time loss hides the overlay at once)")
			local stampR = rect(root, parts.timeUp.plate)
			check(not overlap(stampR, hussR2) and not overlap(stampR, barR2) and stampR.x0 >= 0 and stampR.x1 <= rootW and stampR.y1 <= rootH, tag .. ": F11 the TIME! stamp is clear of the Huss button and the bar and inside the screen", fmt(stampR))
			parts.timeUp.plate.Visible = false
			-- a look at the states: stud audit, text fit, no glyph on a bare stud tile, with the clock plate drawn
			Hud.fight.show({ creatureId = "z1_t1", band = "fair", health = 250, maxHealth = 250, hearts = 3, endsAt = T0 + TIME.LIMIT_S, timeLimitS = TIME.LIMIT_S })
			T = T0 + TIME.LIMIT_S - 3
			FightOverlay.clockUpdate()
			task.wait(0.2)
			local aud = Kit.studAudit(parts.group, true)
			check(#aud.underText == 0 and #aud.layoutSkipped == 0 and #aud.flat == 0 and #aud.weak == 0, tag .. ": F11 clock drawn: surfaces studded and seen, every glyph straight on the studs and readable (REL-UI-1)", (aud.underText[1] or aud.layoutSkipped[1] or aud.flat[1] or aud.weak[1]))
			local fit = Kit.textAudit(parts.group)
			check(#fit.cut == 0, tag .. ": F11 clock drawn: no string cut", fit.cut[1] and (fit.cut[1].name .. " " .. fit.cut[1].text))
			local clockSm = Kit.audit(parts.group)
			check(#clockSm.smallText == 0, tag .. ": F11 clock drawn: no text under 14 px on screen", clockSm.smallText[1] and clockSm.smallText[1].name)
			Hud.fight.hide()
			Hud.fight.show({ creatureId = "z1_t0", band = "fair", health = 100, maxHealth = 100, hearts = 3 })
			check(not FightOverlay.clockShowing(), tag .. ": F11 a fight with no endsAt (the tutorial's) shows no clock")
			FightOverlay._now = nil
			T = T0
		end

		-- F10 guards ---------------------------------------------------------------------------------------------------------------
		local okG, eG = pcall(function()
			FightOverlay.onWindup(nil)
			FightOverlay.onWindup("junk")
			FightOverlay.onWindup({})
			FightOverlay.onWindup({ strikeAt = "x" })
			FightOverlay.onCountered(nil)
			FightOverlay.onCountered({ mode = 5 })
			FightOverlay.onHit(nil)
			FightOverlay.clearTelegraph(nil)
			windup(2)
			windup(0.6) -- a second one while one runs
			HussButton.update()
			HussBar.setWindup("junk")
			HussBar.setWindup(nil)
			FightOverlay.setHearts(-4)
			FightOverlay.setHearts(99)
			FightOverlay.setHealth(0, 0)
			HussButton.windupEnd()
			HussButton.windupEnd()
		end)
		check(okG, tag .. ": F10 junk, nil and repeated calls raise nothing", eG)
		task.wait(0.35)
		clearFloats()
		Hud.destroy()
	end
end)
if not ok then
	failed += 1
	print("ScreensFight: ERROR " .. tostring(err))
end
Config.Events.BANNER_S = oldBanner
FightOverlay._reduced, FightOverlay._motion = nil, nil
Kit.forceMotion(false)
pcall(function() HussBar.setClock(nil) end)
pcall(function() EventBanner.destroy() end)
EventBanner._now = nil
clean()
workspace:SetAttribute("ScreensFightRun", nil) -- M7 W2: a finished check run leaves no Workspace attribute behind (the on-screen mode keeps its own)
print(("ScreensFight: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ScreensFight: PASS" or "ScreensFight: FAIL")
