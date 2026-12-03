if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M7 W1 + M7 HUD (gui-designer): the calendar's model, the start notifications and the hours list (Ui/EventChip, Ui/EventBanner).
--   M7 HUD (the manager, 2026-12-02): there is NO permanent event chip in any state; a Titan Hour / Rush Weekend / Boss Hour START is a brief
--   notification; a live Titan / Rare Rush shows the small M6 timer banner as in the released game; the hours list is the Rewards screen's EVENTS tab.
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensM7Chip.lua")     (edit mode, studio lock held, after a sync)
-- Driven with a fake server clock and tick(dt); the flags through EventChip._calendarOn / _bossHoursOn and the published FeatureFlags copy.
-- At 874x402, 640x300, tablet 1024x768 and desktop 1280x720 (mouse) it builds the HUD with every slot stand-in and checks:
--   M1 no chip at any state (giant next / running, Titan Hour next / running, Rush Weekend, live Titan, live Rare Rush, idle), flag CALENDAR on and off:
--      nothing named CalendarChip anywhere in the HUD; the top slot holds no calendar object; EventChip.owns() and padFace() are false / nil
--   M1b the live Titan and Rare Rush keep the M6 small timer banner (CALENDAR on too); a Boss Hour / Titan Hour / Rush Weekend state draws no timer chip
--   M1c the start notifications: titanHourStart, rushWeekendStart (notices) and giantHere (the brief plate) appear with their words and are GONE
--      again within a few seconds (4 s notice, NOTIFY_S plate)
--   M2-M4 the model: priority, formats (M:SS, Xh Ym, Xd Yh), the won mark, BOSS_HOURS off drops the giant (EventChip.view)
--   M5 the "!" (EventChip.unseen) until the list is opened once; the modal list opens and closes
--   M6 the list: at most 7 rows in the player's local time (UTC-8 and UTC+0 cases worked out by hand), Wins n / 5; M7R2-C (the manager 2026-12-02):
--      Boss Hours every 4 h with NO end, so there is no "Boss Hours end" row and a year on the giant's rows are still there, nothing raises on garbage; every row drawn, inside the screen, studs and text floors
--   M7 the Rewards EVENTS tab is covered in ScreensRewards.
-- Leaves nothing behind (HUD destroyed, hooks restored).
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

		-- M1 no chip, any state, flag on and off ----------------------------------------------------------------------------------------------
		local function noChip(why)
			local found = nil
			for _, d in ipairs(root:GetDescendants()) do
				if d.Name == "CalendarChip" then found = d break end
			end
			check(found == nil, tag .. ": M1 no CalendarChip anywhere in the HUD (" .. why .. ")")
			check(not snap().visible and snap().root == nil, tag .. ": M1 EventChip draws nothing (" .. why .. ")")
			check(EventChip.padFace() == nil, tag .. ": M1 no calendar face in the gamepad chain (" .. why .. ")")
		end
		local STATES = {
			{ "idle", {} },
			{ "giant next", { giantNext = T + 1380 } },
			{ "giant running", { giant = { hour = 4, endsAt = T + 492, roamerId = "z1_giant" }, giantNext = T + 3492 } },
			{ "titan hour next", { titanHourNext = T + 8040 } },
			{ "titan hour running", { titanHour = { endsAt = T + 2463 } } },
			{ "rush weekend running", { rushWeekend = { endsAt = T + 90000 } } },
			{ "rush weekend next", { rushWeekendNext = T + 86400 } },
			{ "all windows", { giant = { hour = 4, endsAt = T + 300 }, titanHour = { endsAt = T + 2463 }, rushWeekend = { endsAt = T + 90000 } } },
		}
		for _, calOn in ipairs({ true, false }) do
			EventChip._calendarOn = calOn
			for _, st in ipairs(STATES) do
				state(st[2])
				noChip(st[1] .. (calOn and ", CALENDAR on" or ", CALENDAR off"))
				check(EventBanner.snapshot().banner == nil, tag .. ": M1b " .. st[1] .. " draws no timer chip", EventBanner.snapshot().banner and EventBanner.snapshot().banner.timer)
			end
			-- the live Titan and Rare Rush: the M6 small banner, exactly as in the released game
			state({ titan = { zone = 3, creatureId = "z3_t5", endsAt = T + 137 } })
			local eb = EventBanner.snapshot()
			check(eb.banner ~= nil and eb.banner.visible and eb.banner.timer == "2:17", tag .. ": M1b a live Titan keeps the M6 timer banner (CALENDAR " .. tostring(calOn) .. ")", eb.banner and eb.banner.timer)
			noChip("live Titan")
			state({ rush = { endsAt = T + 95 } })
			eb = EventBanner.snapshot()
			check(eb.banner ~= nil and eb.banner.visible and eb.banner.timer == "1:35", tag .. ": M1b a live Rare Rush keeps the M6 timer banner (CALENDAR " .. tostring(calOn) .. ")", eb.banner and eb.banner.timer)
			state({ titan = { zone = 3, endsAt = T + 137 }, giant = { hour = 4, endsAt = T + 300 } })
			eb = EventBanner.snapshot()
			check(eb.banner ~= nil and eb.banner.timer == "2:17", tag .. ": M1b Titan + Boss Hour: only the Titan's timer shows", eb.banner and eb.banner.timer)
			state({})
		end
		EventChip._calendarOn = true
		check(not EventChip.owns(), tag .. ": M1 EventChip owns nothing")

		-- M1c the start notifications come and go ------------------------------------------------------------------------------------------------
		local function drain(maxS)
			local t0, guard = T, 0
			while (EventBanner.snapshot().stage or EventBanner.snapshot().queue > 0) and guard < 800 do
				T += 0.25
				EventBanner.tick(0.25)
				task.wait()
				guard += 1
			end
			return T - t0
		end
		for _, key in ipairs({ "titanHourStart", "rushWeekendStart", "giantHere" }) do
			EventBanner.onAnnounce({ key = key, zone = 2 })
			task.wait(0.25)
			local st = EventBanner.snapshot().stage
			check(st ~= nil and st.key == key, tag .. ": M1c " .. key .. " shows a notification", st and st.key)
			check(st ~= nil and st.text ~= nil and #st.text > 3 and not string.find(st.text, "{"), tag .. ": M1c " .. key .. " has its words", st and st.text)
			if st and st.plate then
				local pr = rect(root, st.plate)
				local rootW = root.AbsoluteSize.X / Kit.scale()
				check(pr.x0 >= 0 and pr.x1 <= rootW, tag .. ": M1c " .. key .. " plate inside the screen", fmt(pr))
			end
			noChip("during " .. key)
			local took = drain()
			check(EventBanner.snapshot().stage == nil and took <= 8, tag .. ": M1c " .. key .. " is gone again within 8 s", took)
			noChip("after " .. key)
		end
		EventBanner.onAnnounce({ key = "giantSoon", seconds = 60 })
		check(N.events.giantSoon ~= nil and (EventBanner.snapshot().queue >= 1 or (EventBanner.snapshot().stage ~= nil and EventBanner.snapshot().stage.key == "giantSoon")), tag .. ": M1c giantSoon shows with its text")
		drain()

		-- M2 the model -------------------------------------------------------------------------------------------------------------------------
		state({})
		check(EventChip.view() == nil, tag .. ": M2 nothing to show: no view")
		state({ giantNext = T + 1380 })
		local s = snap()
		check(s.view and s.view.text == "GIANT in 23:00", tag .. ": M2 giant next reads GIANT in 23:00", s.view and s.view.text)
		check(s.view and not s.view.running and not s.view.attention, tag .. ": M2 not running: still")
		check(EventChip.unseen(), tag .. ": M5 the ! is owed until the list is opened")
		state({ giant = { hour = 4, endsAt = T + 492, roamerId = "z1_giant" }, giantNext = T + 3492 })
		s = snap()
		check(s.view and s.view.text == "GIANT HERE 8:12" and s.view.running, tag .. ": M2 giant running reads GIANT HERE 8:12", s.view and s.view.text)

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

		-- won mark ------------------------------------------------------------------------------------------------------------------------
		EventChip._wonHour = 4
		state({ giant = { hour = 4, endsAt = T + 300 } })
		check(EventChip.view().won == true, tag .. ": M4 the won mark is set when the player won this Boss Hour")
		EventChip._wonHour = 3
		state({ giant = { hour = 4, endsAt = T + 300 } })
		check(not EventChip.view().won, tag .. ": M4 no mark for another hour")
		EventChip._wonHour = nil
		state({})

		-- M5 the ! and the list --------------------------------------------------------------------------------------------------------------
		check(EventChip.unseen(), tag .. ": M5 the ! is owed before the first open")
		check(EventChip.openList(), tag .. ": M5 the list opens")
		task.wait()
		check(snap().listOpen and snap().seen and not EventChip.unseen(), tag .. ": M5 opening sets seen")
		EventChip.closeList()
		check(not EventChip.isOpen(), tag .. ": M5 the list closes (the modal's close: gamepad B)")
		EventChip.markSeenLocal(false)

		local rootW = root.AbsoluteSize.X / Kit.scale()
		-- M6 the list --------------------------------------------------------------------------------------------------------------------------
		local function titles(rows)
			local out = {}
			for _, r in ipairs(rows) do table.insert(out, r.title .. " / " .. r.sub) end
			return table.concat(out, " | ")
		end
		-- M7R2-C: Thu 3 Dec 2026 03:30 UTC (Wed 2 Dec 7:30 PM Pacific), half an hour before the first Boss Hour (20:00 Pacific)
		T = BH.START_UNIX - 1800
		EventChip._wins = 2
		EventChip._offsetS = -8 * 3600 -- the player's clock: UTC-8 (the manager's)
		local rows = EventChip.rows()
		check(#rows == 6 and #rows <= CFG.LIST_MAX_ROWS, tag .. ": M6 six rows (3 Boss Hours, no end row, 2 Titan days, the rush)", titles(rows))
		check(rows[1] and rows[1].title == "Giant  Wed 8 PM" and rows[1].sub == "Wins 2 / 5", tag .. ": M6 the first Boss Hour in UTC-8: Wed 8 PM, Wins 2 / 5", rows[1] and (rows[1].title .. " / " .. rows[1].sub))
		check(rows[2] and rows[2].title == "Giant  Thu 12 AM" and rows[3] and rows[3].title == "Giant  Thu 4 AM", tag .. ": M6 the next two follow every 4 hours (midnight, 4 AM)", titles(rows))
		local endRow = false
		for _, rr in ipairs(rows) do if rr.kind == "ends" then endRow = true end end
		check(not endRow, tag .. ": M6 no 'Boss Hours end' row (M7R2-C: no end)", titles(rows))
		check(rows[4] and rows[4].title == "Titan Hours  today" and rows[4].sub == N.ui.calendar.rowTitanNone, tag .. ": M6 Titan Hours today (local): none left", rows[4] and rows[4].sub)
		check(rows[5] and rows[5].title == "Titan Hours  tomorrow" and rows[5].sub == "3 AM, 11 AM, 5 PM", tag .. ": M6 Titan Hours tomorrow (local)", rows[5] and rows[5].sub)
		check(rows[6] and not rows[6].live and rows[6].sub == "Fri 4 PM to Sun 10 PM", tag .. ": M6 Rush Weekend span in local time, next", rows[6] and rows[6].sub)
		EventChip._offsetS = 0
		rows = EventChip.rows()
		check(rows[1] and rows[1].title == "Giant  Thu 4 AM", tag .. ": M6 UTC+0: Thu 4 AM", rows[1] and rows[1].title)
		check(rows[4] and rows[4].sub == "11 AM, 7 PM" and rows[5] and rows[5].sub == "1 AM, 11 AM, 7 PM", tag .. ": M6 UTC+0 Titan Hours", titles(rows))
		EventChip._offsetS = 5.5 * 3600 -- a half-hour zone
		rows = EventChip.rows()
		check(rows[1] and rows[1].title == "Giant  Thu 9:30 AM", tag .. ": M6 UTC+5:30 shows 9:30 AM", rows[1] and rows[1].title)
		EventChip._offsetS = 0
		-- a live Boss Hour and the won mark
		T = BH.START_UNIX + BH.EVERY_S * 2 + 120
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
		-- M7R2-C: no end. A year on the giant's three rows are still listed and there is no end row
		T = BH.START_UNIX + 2190 * BH.EVERY_S + 1800
		rows = EventChip.rows()
		local giantRows, endRows = 0, 0
		for _, r in ipairs(rows) do if r.kind == "giant" then giantRows += 1 elseif r.kind == "ends" then endRows += 1 end end
		check(giantRows == 3 and endRows == 0, tag .. ": M6 a year on: three Boss Hour rows, no end row (no end)", titles(rows))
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
