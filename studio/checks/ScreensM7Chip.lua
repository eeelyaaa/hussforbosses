if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M7 W1 (gui-designer): the HUD event chip and the hours list (Ui/EventChip; spec m7-spec.md 4.2, 4.3; contract sections 1, 4, 7).
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensM7Chip.lua")     (edit mode, studio lock held, after a sync)
-- Driven with a fake server clock and tick(dt); the flags through EventChip._calendarOn / _bossHoursOn and the published FeatureFlags copy.
-- At 874x402, 640x300, tablet 1024x768 and desktop 1280x720 (mouse) it builds the HUD with every slot stand-in and checks:
--   M1 flag CALENDAR off: no chip; EventBanner's own timer chip is back exactly as in M6
--   M2 nothing to show: no chip. Giant next: "GIANT in 23:00", still; giant running: "GIANT HERE 8:12", red, pulses every PULSE_EVERY_S
--   M3 priority: giant over Titan Hour over Rush Weekend; the soonest next wins, a tie goes to the giant; the live Titan keeps its timer
--   M4 formats: under an hour M:SS, from an hour "Xh Ym"; Rush Weekend running reads "RUSH WEEKEND"; the won tick; BOSS_HOURS off drops the giant
--   M5 the "!" until the list is opened once, quiet while the tutorial holds the slot; the list opens, closes (modal close = gamepad B)
--   M6 the list: at most 7 rows in the player's local time (UTC-8 and UTC+0 cases worked out by hand), Wins n / 5, "Boss Hours end Sun 13 Dec",
--      after the event the giant's rows drop out, nothing raises on garbage
--   M7 overlap rows (design px): the chip against the Huss button, the hold bar, the counters, the left stack, the right and Sell columns, the fight
--      plate (in a fight it is icon-only under it) and the screen edge; the chip, a banner plate and a notice never share the slot
--   M8 look: stud audit of the slot (strict), no text under 14 px, touch target 44 px on touch
-- Leaves nothing behind (HUD destroyed, hooks restored). Prints INFO lines with the measured rectangles.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Toasts = require(Ui.Toasts)
local EventBanner = require(Ui.EventBanner)
local EventChip = require(Ui.EventChip)
local Skin = require(ReplicatedStorage.Shared.Skin)
local Config = require(ReplicatedStorage.Shared.Config)
local N, C = Skin.Names, Skin.Tokens.colors
local CFG = Config.Calendar

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
}

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("ScreensM7Chip: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end

local E = Config.Events
local BH = E.BOSS_HOURS
local T0 = 1000000
local T = T0
EventChip._now = function() return T end
EventBanner._now = function() return T end

local function rect(root, o)
	local s = Kit.scale()
	local p, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function fmt(r) return ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) end

local function auditTree(tag, tree, touch)
	local a = Kit.studAudit(tree, true)
	check(a.checked > 0 and #a.flat == 0, tag .. ": M8 every surface carries the stud tile (" .. a.studded .. " of " .. a.checked .. ")", a.flat[1])
	check(#a.weak == 0, tag .. ": M8 every tile is visible", a.weak[1])
	check(#(a.underText or {}) + #(a.layoutSkipped or {}) == 0, tag .. ": M8 every glyph straight on the studs and readable", (a.underText or {})[1] or (a.layoutSkipped or {})[1])
	local au = Kit.audit(tree)
	check(#au.smallText == 0, tag .. ": M8 no text under 14 px on screen (" .. au.texts .. " looked at)", au.smallText[1] and (au.smallText[1].name .. (" %.1f px"):format(au.smallText[1].px)))
	if touch then
		check(#au.smallTarget == 0, tag .. ": M8 every touch target 44 px (" .. au.targets .. ")", au.smallTarget[1] and (au.smallTarget[1].name .. (" %.0fx%.0f"):format(au.smallTarget[1].w, au.smallTarget[1].h)))
	end
end

local function setup(v)
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	Toasts.build(root)
	for i, n in ipairs({ "shop", "upgrades", "pets", "rewards", "rebirth", "settings", "bag" }) do
		Hud.tile(n, N.ui.tiles[n], i, function() end)
	end
	Hud.huss.setMode("bag")
	task.wait()
	T = T0
	EventBanner.build({ manual = true })
	EventBanner._reduced = true
	EventChip._reduced = true
	EventChip.markSeenLocal(false)
	EventChip.build({ manual = true })
	task.wait()
	return root
end

local function snap() return EventChip.snapshot() end
local function tick(dt) EventChip.tick(dt or 0); EventBanner.tick(0); task.wait() end
local function state(p) EventBanner.onState(p); EventChip.onState(p); tick() end

for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end

-- the published copy of the flags the EventBanner's giant state reads (edit mode: the loader may not have one)
local createdFlags = false
local Features = Config.Features
if ReplicatedStorage:FindFirstChild(Features.FOLDER) == nil then
	createdFlags = true
end
pcall(function() Features.publish() end)

local ok, err = pcall(function()
	for _, v in ipairs(VPS) do
		local tag = v.name
		local touch = not v.mouse
		EventChip._calendarOn, EventChip._bossHoursOn = true, true
		local root = setup(v)
		local slot = Hud.eventSlot()
		check(slot ~= nil, tag .. ": the event slot exists")

		-- M1 flag off: nothing of the chip, the old timer chip is back ------------------------------------------------------------------
		EventChip._calendarOn = false
		state({ titan = { zone = 3, creatureId = "z3_t5", endsAt = T + 137 }, giantNext = T + 1380 })
		check(not snap().visible and (snap().root == nil or not snap().root.Visible), tag .. ": M1 CALENDAR off: the chip is not visible")
		check(not EventChip.owns(), tag .. ": M1 CALENDAR off: EventChip does not own the slot")
		local eb = EventBanner.snapshot()
		check(eb.banner ~= nil and eb.banner.visible and eb.banner.timer == "2:17", tag .. ": M1 CALENDAR off: EventBanner's timer chip shows as in M6", eb.banner and eb.banner.timer)
		EventChip._calendarOn = true
		state({})
		check(EventBanner.snapshot().banner == nil, tag .. ": M1 CALENDAR on: EventBanner's own chip stays out of the slot")

		-- M2 hidden, giant next, giant running -------------------------------------------------------------------------------------------
		check(not snap().visible, tag .. ": M2 nothing to show: no chip")
		state({ giantNext = T + 1380 })
		local s = snap()
		check(s.visible and s.text == "GIANT in 23:00" or (s.visible and s.view and s.view.text == "GIANT in 23:00"), tag .. ": M2 giant next reads GIANT in 23:00", s.view and s.view.text)
		check(s.view and not s.view.running and not s.view.attention, tag .. ": M2 not running: still")
		check(s.badge ~= nil and s.badge.Visible and not s.seen, tag .. ": M5 the ! shows until the list is opened")
		state({ giant = { hour = 4, endsAt = T + 492, roamerId = "z1_giant" }, giantNext = T + 3492 })
		s = snap()
		check(s.view and s.view.text == "GIANT HERE 8:12" and s.view.running, tag .. ": M2 giant running reads GIANT HERE 8:12", s.view and s.view.text)
		check(s.visible and s.face and s.face.Parent.Parent.Parent ~= nil, tag .. ": M2 the chip is visible")
		check(EventChip.padFace() == s.face, tag .. ": M5 gamepad: the chip's face is the pad extra")
		local pulses = s.stats.pulses
		EventChip._reduced = false
		for _ = 1, 9 do
			T += 0.5
			EventChip.tick(0.5)
		end
		check(snap().stats.pulses >= pulses + 1, tag .. ": M2 running pulses every " .. CFG.PULSE_EVERY_S .. " s", snap().stats.pulses - pulses)
		EventChip._reduced = true

		-- M3 priority ------------------------------------------------------------------------------------------------------------------
		state({ giant = { hour = 4, endsAt = T + 300 }, titanHour = { endsAt = T + 2463 }, rushWeekend = { endsAt = T + 90000 } })
		check(EventChip.view().kind == "giant", tag .. ": M3 giant beats Titan Hour and Rush Weekend")
		state({ titanHour = { endsAt = T + 2463 }, rushWeekend = { endsAt = T + 90000 } })
		check(EventChip.view().text == "TITAN HOUR 41:03", tag .. ": M3 Titan Hour beats Rush Weekend and reads 41:03", EventChip.view().text)
		state({ rushWeekend = { endsAt = T + 90000 } })
		check(EventChip.view().text == "RUSH WEEKEND", tag .. ": M4 Rush Weekend running reads RUSH WEEKEND", EventChip.view().text)
		state({ titan = { zone = 3, endsAt = T + 257 }, titanHour = { endsAt = T + 2463 } })
		check(EventChip.view().kind == "titan" and EventChip.view().text == "TITAN 4:17", tag .. ": M3 the live Titan keeps its own timer", EventChip.view().text)
		state({ giantNext = T + 5000, titanHourNext = T + 3600 })
		check(EventChip.view().kind == "titanHour", tag .. ": M3 the soonest next wins")
		state({ giantNext = T + 3600, titanHourNext = T + 3600, rushWeekendNext = T + 3600 })
		check(EventChip.view().kind == "giant", tag .. ": M3 a tie goes to the giant")
		EventChip._bossHoursOn = false
		check(EventChip.view().kind == "titanHour", tag .. ": M4 BOSS_HOURS off: the giant is dropped")
		EventChip._bossHoursOn = true
		state({ titanHourNext = T + 8040 })
		check(EventChip.view().text == "TITAN HOUR in 2h 14m", tag .. ": M4 over an hour reads Xh Ym", EventChip.view().text)
		state({ titanHourNext = T + 3599 })
		check(EventChip.view().text == "TITAN HOUR in 59:59", tag .. ": M4 under an hour reads M:SS", EventChip.view().text)
		state({ giantNext = T + 3600 * 3, rushWeekendNext = T + 86400 * 2 + 3600 * 5 })
		check(EventChip.view().kind == "giant", tag .. ": M3 giant before the rush weekend")
		state({ rushWeekendNext = T + 86400 * 2 + 3600 * 5 })
		check(EventChip.view().text == "RUSH in 2d 5h", tag .. ": M4 over a day reads Xd Yh", EventChip.view().text)

		-- won tick -----------------------------------------------------------------------------------------------------------------------
		EventChip._wonHour = 4
		state({ giant = { hour = 4, endsAt = T + 300 } })
		check(snap().won ~= nil, tag .. ": M4 the tick shows when the player won this Boss Hour")
		EventChip._wonHour = 3
		state({ giant = { hour = 4, endsAt = T + 300 } })
		check(snap().won == nil, tag .. ": M4 no tick for another hour")
		EventChip._wonHour = nil

		-- overlap rows: giant running, the longest text ------------------------------------------------------------------------------------
		state({ giant = { hour = 4, endsAt = T + 492 }, titanHourNext = T + 8040 })
		s = snap()
		local cr = rect(root, s.root)
		local hr = rect(root, Hud.huss.instance())
		local bar = require(Ui.HussBar).parts()
		local barR = bar and rect(root, bar.root)
		local ctr = require(Ui.Counters).instance()
		local ctrR = ctr and rect(root, ctr)
		local rootW, rootH = root.AbsoluteSize.X / Kit.scale(), root.AbsoluteSize.Y / Kit.scale()
		local function clear(name, r, rr)
			check(not rr or not overlap(r, rr), tag .. ": M7 chip clear of " .. name, rr and (fmt(r) .. " vs " .. fmt(rr)))
		end
		local function rowsAgainst(r)
			clear("the Huss button", r, hr)
			clear("the hold bar", r, barR)
			clear("the counters", r, ctrR)
			for _, nm in ipairs({ "Tiles", "TilesR", "TilesS" }) do
				local rc = root:FindFirstChild(nm)
				if rc and rc.Visible then
					-- every tile holder, not the grid frame (the frame may be wider than its cells)
					for _, h in ipairs(rc:GetChildren()) do
						if h:IsA("GuiObject") and h.Visible and h.AbsoluteSize.X > 0 then
							clear(nm .. "." .. h.Name, r, rect(root, h))
						end
					end
				end
			end
			check(r.x0 >= 0 and r.x1 <= rootW and r.y0 >= 0 and r.y1 <= rootH, tag .. ": M7 chip inside the screen", fmt(r))
		end
		rowsAgainst(cr)
		local badgeR = s.badge and s.badge.Visible and rect(root, s.badge)
		if badgeR then
			rowsAgainst(badgeR)
		end
		print(("ScreensM7Chip: INFO %s scale %.3f mode %s chip %s text '%s' huss %s counters %s"):format(tag, Kit.scale(), tostring(s.mode), fmt(cr), tostring(s.text), fmt(hr), ctrR and fmt(ctrR) or "-"))
		check(cr.y1 - cr.y0 <= CFG.CHIP.H + 1, tag .. ": M7 the chip is one row high", fmt(cr))
		for _, mt in ipairs({ "TITAN HOUR in 2h 14m", "GIANT HERE 8:12", "RUSH WEEKEND" }) do
			state(mt == "RUSH WEEKEND" and { rushWeekend = { endsAt = T + 90000 } } or (mt == "GIANT HERE 8:12" and { giant = { hour = 4, endsAt = T + 492 } } or { titanHourNext = T + 8040 }))
			local r2 = rect(root, snap().root)
			rowsAgainst(r2)
			print(("ScreensM7Chip: INFO %s '%s' mode %s %s"):format(tag, mt, tostring(snap().mode), fmt(r2)))
		end
		state({ giant = { hour = 4, endsAt = T + 492 } })
		auditTree(tag .. " chip", slot, touch)

		-- a banner plate and a notice never share the slot ----------------------------------------------------------------------------------
		EventBanner.onAnnounce({ key = "giantHere" })
		task.wait(0.25)
		EventChip.tick(0)
		check(EventBanner.snapshot().stage ~= nil and EventBanner.snapshot().stage.key == "giantHere", tag .. ": M7 the giantHere callout plays")
		check(not snap().visible, tag .. ": M7 the chip steps aside while the callout shows")
		EventBanner.onAnnounce({ key = "giantSoon", seconds = 60 })
		check(N.events.giantSoon ~= nil and EventBanner.snapshot().queue >= 1, tag .. ": M7 giantSoon queues with its text")
		local guard = 0
		while (EventBanner.snapshot().stage or EventBanner.snapshot().queue > 0) and guard < 400 do
			T += 0.25
			EventBanner.tick(0.25)
			task.wait()
			guard += 1
		end
		EventChip.tick(0)
		check(snap().visible, tag .. ": M7 the chip is back after the callout")

		-- fight: icon only, under the fight plate -----------------------------------------------------------------------------------------------
		Hud.fight.show({ creatureId = "z1_t1", band = "hard", health = 150, maxHealth = 250, hearts = 3 })
		task.wait()
		tick()
		s = snap()
		local fp = Hud.fight.parts().plate
		local fr = rect(root, fp)
		local fcr = rect(root, s.root)
		check(s.visible and s.mode == "icon", tag .. ": M7 in a fight the chip shrinks to its icon", s.mode)
		check(not overlap(fcr, fr) and fcr.y0 >= fr.y1 - 0.5, tag .. ": M7 in a fight the chip sits under the fight plate", fmt(fcr) .. " vs " .. fmt(fr))
		rowsAgainst(fcr)
		Hud.fight.hide()
		task.wait()
		tick()

		-- M5 the ! and the list --------------------------------------------------------------------------------------------------------------
		check(snap().badge.Visible, tag .. ": M5 the ! is there before the first open")
		check(EventChip.openList(), tag .. ": M5 the list opens")
		task.wait()
		check(snap().listOpen and snap().seen, tag .. ": M5 opening sets seen")
		tick()
		check(not snap().badge.Visible, tag .. ": M5 the ! is gone after the first open")
		EventChip.closeList()
		check(not EventChip.isOpen(), tag .. ": M5 the list closes (the modal's close: gamepad B)")
		EventChip.markSeenLocal(false)

		-- M6 the list --------------------------------------------------------------------------------------------------------------------------
		local function titles(rows)
			local out = {}
			for _, r in ipairs(rows) do table.insert(out, r.title .. " / " .. r.sub) end
			return table.concat(out, " | ")
		end
		T = BH.START_UNIX - 1800 -- Sat 5 Dec 2026 13:30 UTC, half an hour before the first Boss Hour (Rush Weekend is on)
		EventChip._wins = 2
		EventChip._offsetS = -8 * 3600 -- the player's clock: UTC-8
		local rows = EventChip.rows()
		check(#rows == 7 and #rows <= CFG.LIST_MAX_ROWS, tag .. ": M6 seven rows at most (and seven here)", #rows)
		check(rows[1] and rows[1].title == "Giant  Sat 6 AM" and rows[1].sub == "Wins 2 / 5", tag .. ": M6 the first Boss Hour in UTC-8: Sat 6 AM, Wins 2 / 5", rows[1] and (rows[1].title .. " / " .. rows[1].sub))
		check(rows[2] and rows[2].title == "Giant  Sat 7 AM" and rows[3] and rows[3].title == "Giant  Sat 8 AM", tag .. ": M6 the next two follow hourly", titles(rows))
		check(rows[4] and rows[4].title == "Boss Hours end Sun 13 Dec", tag .. ": M6 the end row says Sun 13 Dec", rows[4] and rows[4].title)
		check(rows[5] and rows[5].title == "Titan Hours  today" and rows[5].sub == "11 AM, 5 PM", tag .. ": M6 Titan Hours today (local)", rows[5] and rows[5].sub)
		check(rows[6] and rows[6].title == "Titan Hours  tomorrow" and rows[6].sub == "3 AM, 11 AM, 5 PM", tag .. ": M6 Titan Hours tomorrow (local)", rows[6] and rows[6].sub)
		check(rows[7] and rows[7].live and rows[7].sub == "Fri 4 PM to Sun 10 PM", tag .. ": M6 Rush Weekend span in local time, live", rows[7] and rows[7].sub)
		EventChip._offsetS = 0
		rows = EventChip.rows()
		check(rows[1] and rows[1].title == "Giant  Sat 2 PM", tag .. ": M6 UTC+0: Sat 2 PM", rows[1] and rows[1].title)
		check(rows[5] and rows[5].sub == "7 PM" and rows[6] and rows[6].sub == "1 AM, 11 AM, 7 PM", tag .. ": M6 UTC+0 Titan Hours", titles(rows))
		EventChip._offsetS = 5.5 * 3600 -- a half-hour zone
		rows = EventChip.rows()
		check(rows[1] and rows[1].title == "Giant  Sat 7:30 PM", tag .. ": M6 UTC+5:30 shows 7:30 PM", rows[1] and rows[1].title)
		EventChip._offsetS = 0
		-- a live Boss Hour and the won mark
		T = BH.START_UNIX + 3600 * 2 + 120
		EventChip._wonHour = 2
		rows = EventChip.rows()
		check(rows[1] and rows[1].live and rows[1].won and rows[1].sub == "Wins 2 / 5. You beat this one!", tag .. ": M6 the live hour is NOW and marked beaten", rows[1] and (rows[1].title .. " / " .. rows[1].sub))
		EventChip._wonHour = nil
		-- the list on screen: the rows are drawn, one line each, inside the modal
		EventChip.openList()
		task.wait()
		local modalGui = Hud.layer()
		local drawn = 0
		for _, d in ipairs(modalGui:GetDescendants()) do
			if d:IsA("Frame") and string.match(d.Name, "^Row%d+$") then drawn += 1 end
		end
		check(drawn == #EventChip.rows(), tag .. ": M6 every row is drawn (" .. drawn .. ")", drawn)
		auditTree(tag .. " list", modalGui, touch)
		for _, d in ipairs(modalGui:GetDescendants()) do
			if d:IsA("Frame") and string.match(d.Name, "^Row%d+$") then
				local rr = rect(root, d)
				check(rr.x0 >= 0 and rr.x1 <= rootW, tag .. ": M6 a row is inside the screen width", fmt(rr))
			end
		end
		EventChip.closeList()
		-- after the event the giant's rows drop out
		T = BH.END_UNIX + 100
		rows = EventChip.rows()
		local giantRows = 0
		for _, r in ipairs(rows) do if r.kind == "giant" or r.kind == "ends" then giantRows += 1 end end
		check(giantRows == 0 and #rows >= 2, tag .. ": M6 after the event the giant's rows drop out, the Titan Hours stay", titles(rows))
		EventChip._bossHoursOn = false
		T = BH.START_UNIX - 1800
		rows = EventChip.rows()
		local g2 = 0
		for _, r in ipairs(rows) do if r.kind == "giant" or r.kind == "ends" then g2 += 1 end end
		check(g2 == 0, tag .. ": M6 BOSS_HOURS off: no giant rows")
		EventChip._bossHoursOn = true
		EventChip._wins, EventChip._offsetS = nil, nil
		T = T0

		-- garbage raises nothing ----------------------------------------------------------------------------------------------------------------
		local okG, eG = pcall(function()
			EventChip.onState("junk")
			EventChip.onState({ giant = 5, titanHour = "x", rushWeekend = {}, giantNext = "a", titanHourNext = {} })
			EventChip.onState({ giant = { endsAt = "b", hour = "c" } })
			EventChip.tick(0)
			EventChip.rows()
			EventChip.snapshot()
		end)
		check(okG, tag .. ": M6 garbage raises nothing", eG)
		state({})
		check(not snap().visible, tag .. ": M2 nothing left after the events end")

		EventChip.destroy()
		EventBanner.destroy()
		Hud.destroy()
	end
end)
if not ok then
	failed += 1
	print("ScreensM7Chip: ERROR " .. tostring(err))
end
EventChip._now, EventChip._offsetS, EventChip._reduced, EventChip._calendarOn, EventChip._bossHoursOn, EventChip._wins, EventChip._wonHour = nil, nil, nil, nil, nil, nil, nil
EventBanner._now, EventBanner._reduced = nil, nil
pcall(function() EventChip.destroy() end)
pcall(function() EventBanner.destroy() end)
pcall(function() Hud.destroy() end)
if createdFlags then
	local f = ReplicatedStorage:FindFirstChild(Features.FOLDER)
	if f then f:Destroy() end
end
for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end
print(("ScreensM7Chip: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ScreensM7Chip: PASS" or "ScreensM7Chip: FAIL")
