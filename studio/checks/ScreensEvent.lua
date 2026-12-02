if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M4-F10-2 (gui-designer): the event banner and server announcement UI (Ui/EventBanner).
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensEvent.lua")     (edit mode, studio lock held, after a sync)
-- The module is driven with a fake server clock and tick(dt), so nothing waits in real time. At each viewport (phone 874x402, small phone 640x300,
-- tablet, desktop 1280x720) it builds the HUD (slot stack, toasts), builds EventBanner into Hud.eventSlot() and checks:
--   E1 late join (State with a Titan 137 s from its end): the small banner shows at once, "TITAN ZONE 3", timer 2:17, no big plate; time passes, 1:17
--   E2 announce -> big -> small: Events.Announce titanHere gives the big plate (headline, creature name, rarity chip, countdown), the small banner
--      is hidden while it shows, after the hold (Config.Events.BANNER_S) it shrinks and the small banner is back with the right timer
--   E3 notices (titanBeaten with a player id, titanMore, titanLeaving, titanGone, rushEnd): text from the skin, one at a time, queued in order,
--      the queue is capped at Config.Events.BANNER_QUEUE_MAX; the end of the event (State cleared + titanGone) removes the banner
--   E4 a Rare Rush: rushStart big plate with the rush line, banner "RARE RUSH ZONE n"; both events at once alternate every BANNER_S
--   E5 fight: with the fight plate showing a big arrival is skipped, the banner sits UNDER the fight plate, a notice waits and plays after the fight;
--      a fight starting during a big plate ends it
--   E6 the card (tap): "Once per player." for the Titan only, zone and remaining time, closes
--   E7 reduced motion: the plate only fades (starts transparent, no drop, no shake, no shrink); with motion it drops from above and shakes once
--   E8 guards: missing fields, garbage payloads, unknown keys, an overdue state, nothing raises
--   E9 look: strict stud audit (Kit.studAudit) of the slot, the card; no text under 14 px on screen (Kit.audit); touch target 44 px; tile alpha
--   E11 EVT-UI-1 (the manager, 2026-12-01): the brief plate (<= 300 x 50 design px, NOTIFY_S) flies into the timer chip; chip clear of everything, ticking m:ss,
--      warning colour in the last CHIP_WARN_S s, tap re-shows the plate, gone with the event, hidden while the tutorial holds the slot
--   E10 overlap rows (design px, measured rects): the big plate, notice and banner against the Huss button, the hold bar, the fight plate, the
--      counters and the left slot stack; inside the screen
-- Leaves nothing behind (HUD destroyed, Config restored). Prints INFO lines with the measured rectangles.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Toasts = require(Ui.Toasts)
local EventBanner = require(Ui.EventBanner)
local Skin = require(ReplicatedStorage.Shared.Skin)
local Config = require(ReplicatedStorage.Shared.Config)
local U, C, N = Skin.Tokens.ui, Skin.Tokens.colors, Skin.Names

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
		print(("ScreensEvent: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end

local T0 = 1000000
local T = T0
EventBanner._now = function() return T end

local function snap() return EventBanner.snapshot() end
-- put the plate where its tween ends (a tween may not have run in edit mode) so its rectangle is the settled one
local function settled()
	local st = snap().stage
	if st then
		st.group.Position = UDim2.new(0.5, st.dx, 0, st.y)
		local sc = st.group:FindFirstChild("Shrink")
		if sc then sc.Scale = 1 end
	end
	return st
end

-- design-px rectangle of an instance in the HUD root's space
local function rect(root, o)
	local s = Kit.scale()
	local p, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function fmt(r) return ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) end

local function shown(o, top)
	local cur = o
	while cur and cur ~= top do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		cur = cur.Parent
	end
	return true
end

local function findText(tree, pred)
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("TextLabel") and pred(d) then return d end
	end
	return nil
end

local function auditTree(tag, tree, touch)
	local a = Kit.studAudit(tree, true)
	check(a.checked > 0 and #a.flat == 0, tag .. ": E9 every surface carries the stud tile (" .. a.studded .. " of " .. a.checked .. ")", a.flat[1])
	check(#a.weak == 0, tag .. ": E9 every tile is visible (alpha, size, cover)", a.weak[1])
	check(#(a.underText or {}) + #(a.layoutSkipped or {}) == 0, tag .. ": E9 REL-UI-1 every glyph straight on the studs and readable (" .. (a.underPatched or 0) .. " of " .. (a.underChecked or 0) .. " cleared)", (a.underText or {})[1] or (a.layoutSkipped or {})[1])
	local au = Kit.audit(tree)
	check(#au.smallText == 0, tag .. ": E9 no text under 14 px on screen (" .. au.texts .. " looked at)", au.smallText[1] and (au.smallText[1].name .. (" %.1f px"):format(au.smallText[1].px)))
	if touch then
		check(#au.smallTarget == 0, tag .. ": E9 every touch target 44 px (" .. au.targets .. ")", au.smallTarget[1] and (au.smallTarget[1].name .. (" %.0fx%.0f"):format(au.smallTarget[1].w, au.smallTarget[1].h)))
	end
	return a
end

local function setup(v)
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	Toasts.build(root)
	for i, n in ipairs({ "shop", "rebirth", "settings", "bag" }) do
		Hud.tile(n, N.ui.tiles[n], i, function() end)
	end
	Hud.huss.setMode("bag") -- the hold bar is drawn in the bag and fight modes
	task.wait()
	T = T0
	EventBanner.build({ manual = true })
	EventBanner._reduced = false
	task.wait()
	return root
end

local function advance(sec, step)
	step = step or 0.5
	local left = sec
	while left > 1e-6 do
		local d = math.min(step, left)
		T += d
		EventBanner.tick(d)
		left -= d
	end
end

local function drain() -- let every stage run out
	local guard = 0
	while (snap().stage or snap().queue > 0) and guard < 400 do
		advance(0.25, 0.25)
		guard += 1
	end
end

for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end
local oldBanner, oldQueue = Config.Events.BANNER_S, Config.Events.BANNER_QUEUE_MAX
local BANNER_S = Config.Events.BANNER_S
local NOTIFY_S = Config.Events.NOTIFY_S -- EVT-UI-1: the brief plate's hold (E2 and E7 replaced their 4 s rows)

local ok, err = pcall(function()
	for vi, v in ipairs(VPS) do
		local tag = v.name
		local touch = not v.mouse
		local root = setup(v)
		local slot = Hud.eventSlot()
		check(slot ~= nil and slot.Name == "EventSlot", tag .. ": the HUD's event slot exists")

		-- E1 late join ----------------------------------------------------------------------------------------------------------------
		EventBanner.onState({ titan = { zone = 3, creatureId = "z3_t5", roamerId = "z3_titan", endsAt = T + 137 } })
		EventBanner.tick(0)
		task.wait()
		local s = snap()
		check(s.stage == nil, tag .. ": E1 late join shows no big plate")
		check(s.banner ~= nil and s.banner.visible, tag .. ": E1 late join shows the small banner at once")
		check(s.banner ~= nil and s.banner.text == "TITAN ZONE 3", tag .. ": E1 banner text from the skin", s.banner and s.banner.text)
		check(s.banner ~= nil and s.banner.timer == "2:17", tag .. ": E1 remaining time 2:17", s.banner and s.banner.timer)
		T += 60
		EventBanner.tick(0)
		s = snap()
		check(s.banner ~= nil and s.banner.timer == "1:17", tag .. ": E1 the timer is live (1:17 after 60 s)", s.banner and s.banner.timer)
		check(#slot:GetChildren() == 1, tag .. ": E1 the slot holds only the banner", #slot:GetChildren())
				auditTree(tag .. " banner", slot, touch)
		local br = rect(root, s.banner.face)
		local hr = rect(root, Hud.huss.instance())
		local bar = Hud.huss.parts() and require(Ui.HussBar).parts()
		local barR = bar and rect(root, bar.root)
		check(not overlap(br, hr), tag .. ": E10 banner clear of the Huss button", fmt(br) .. " vs " .. fmt(hr))
		check(not barR or not overlap(br, barR), tag .. ": E10 banner clear of the hold bar", barR and (fmt(br) .. " vs " .. fmt(barR)))
		local ctr = require(Ui.Counters).instance()
		local cr = ctr and rect(root, ctr)
		check(not cr or not overlap(br, cr), tag .. ": E10 banner clear of the counters", cr and (fmt(br) .. " vs " .. fmt(cr)))
		local tiles = root:FindFirstChild("Tiles")
		local tr = tiles and rect(root, tiles)
		check(not tr or not overlap(br, tr), tag .. ": E10 banner clear of the left slot stack", tr and (fmt(br) .. " vs " .. fmt(tr)))
		for _, nm in ipairs({ "TilesR", "TilesS" }) do -- M6 UI-1: the right column and the Sell column
			local rc = root:FindFirstChild(nm)
			local rr = rc and rc.Visible and rect(root, rc)
			check(not rr or not overlap(br, rr), tag .. ": E10 banner clear of " .. nm, rr and (fmt(br) .. " vs " .. fmt(rr)))
		end
		local rootW = root.AbsoluteSize.X / Kit.scale()
		check(br.x0 >= 0 and br.x1 <= rootW, tag .. ": E10 banner inside the screen", fmt(br))
		check(br.x1 - br.x0 >= 80 and br.x1 - br.x0 <= 100 and br.y1 - br.y0 <= 36, tag .. ": E1 EVT-UI-1 the chip is compact (80 to 100 x <= 36 design px; was 340 x 40)", fmt(br))
		print(("ScreensEvent: INFO %s scale %.3f banner %s huss %s bar %s counters %s tiles %s"):format(tag, Kit.scale(), fmt(br), fmt(hr), barR and fmt(barR) or "-", cr and fmt(cr) or "-", tr and fmt(tr) or "-"))
		-- toasts drop under the banner (the slot holds a child)
		Toasts.show("x")
		task.wait()

		-- E2 announce -> big -> small -------------------------------------------------------------------------------------------------
		EventBanner.build({ manual = true })
		EventBanner._reduced = false
		T = T0
		EventBanner.onState({ titan = { zone = 3, creatureId = "z3_t5", roamerId = "z3_titan", endsAt = T + 300 } })
		EventBanner.onAnnounce({ key = "titanHere", zone = 3, creatureId = "z3_t5" })
		task.wait(0.25)
		s = snap()
		check(s.stage ~= nil and s.stage.kind == "big" and s.stage.key == "titanHere", tag .. ": E2 the announcement shows the big plate")
		check(s.stage ~= nil and s.stage.text == "TITAN IN ZONE 3!", tag .. ": E2 headline TITAN IN ZONE 3!", s.stage and s.stage.text)
		check(s.banner == nil or not s.banner.visible, tag .. ": E2 the small banner is hidden while the big plate shows")
		EventBanner.tick(0.2)
		local plate = s.stage and s.stage.plate
		local nm = plate and findText(plate, function(d) return d.Name == "Sub" end)
		check(nm ~= nil and nm.Text == N.creatures.z3_t5, tag .. ": E2 (EVT-UI-1) second line is the creature name from the skin", nm and nm.Text)
		check(plate ~= nil and plate:FindFirstChild("Countdown", true) == nil and plate:FindFirstChild("Rarity", true) == nil, tag .. ": E2 (EVT-UI-1) the brief plate has no countdown and no rarity chip (the chip has the time)")
		check(plate ~= nil and plate.BackgroundColor3 == C.alarmOrange, tag .. ": E2 Titan plate is alarm orange (not a tier colour)")
		check(plate ~= nil and plate:FindFirstChild("Studs") ~= nil, tag .. ": E2 big plate carries the stud tile")
		task.wait(0.25)
		auditTree(tag .. " big", slot, touch)
		-- overlap rows for the big plate
		local pr = rect(root, settled().plate)
		local hr2 = rect(root, Hud.huss.instance())
		check(not overlap(pr, hr2), tag .. ": E10 big plate clear of the Huss button", fmt(pr) .. " vs " .. fmt(hr2))
		check(not barR or not overlap(pr, barR), tag .. ": E10 big plate clear of the hold bar", barR and (fmt(pr) .. " vs " .. fmt(barR)))
		check(not cr or not overlap(pr, cr), tag .. ": E10 big plate clear of the counters", cr and (fmt(pr) .. " vs " .. fmt(cr)))
		tr = root:FindFirstChild("Tiles") and rect(root, root.Tiles)
		check(not tr or not overlap(pr, tr), tag .. ": E10 big plate clear of the left slot stack", tr and (fmt(pr) .. " vs " .. fmt(tr)))
		for _, nm in ipairs({ "TilesR", "TilesS" }) do -- M6 UI-1
			local rc = root:FindFirstChild(nm)
			local rr = rc and rc.Visible and rect(root, rc)
			check(not rr or not overlap(pr, rr), tag .. ": E10 big plate clear of " .. nm, rr and (fmt(pr) .. " vs " .. fmt(rr)))
		end
		check(pr.x0 >= 0 and pr.x1 <= rootW, tag .. ": E10 big plate inside the screen", fmt(pr))
		print(("ScreensEvent: INFO %s big plate %s (%.0f x %.0f design px)"):format(tag, fmt(pr), pr.x1 - pr.x0, pr.y1 - pr.y0))
		advance(NOTIFY_S - 0.2 + 0.05, 0.05)
		s = snap()
		check(s.stage ~= nil and s.stage.phase == "out", tag .. ": E2 after the 3 s hold (Config.Events.NOTIFY_S) the big plate shrinks away", s.stage and s.stage.phase)
		advance(0.3)
		s = snap()
		check(s.stage == nil and s.banner ~= nil and s.banner.visible, tag .. ": E2 then the small banner is back")
		check(s.banner ~= nil and (s.banner.timer == "4:56" or s.banner.timer == "4:57"), tag .. ": E2 timer after the arrival", s.banner and s.banner.timer)

		-- E3 notices ------------------------------------------------------------------------------------------------------------------
		EventBanner.onAnnounce({ key = "titanBeaten", userId = -5, creatureId = "z3_t5" })
		EventBanner.onAnnounce({ key = "titanMore", count = 4 })
		EventBanner.onAnnounce({ key = "titanLeaving", seconds = 30 })
		task.wait(0.25)
		s = snap()
		check(s.stage ~= nil and s.stage.kind == "notice" and s.stage.key == "titanBeaten", tag .. ": E3 a notice shows one at a time")
		check(s.queue == 2, tag .. ": E3 the others wait in the queue", s.queue)
		check(s.stage ~= nil and s.stage.text == "A player beat the Cannon Turtle!", tag .. ": E3 {player} and {creature} filled", s.stage and s.stage.text)
		check(s.banner == nil or not s.banner.visible, tag .. ": E3 the banner yields to the notice")
		task.wait(0.25)
		auditTree(tag .. " notice", slot, touch)
		local nr = rect(root, settled().plate)
		check(not overlap(nr, hr2) and (not barR or not overlap(nr, barR)) and (not cr or not overlap(nr, cr)) and (not tr or not overlap(nr, tr)), tag .. ": E10 notice clear of Huss button, hold bar, counters, slot stack", fmt(nr))
		local order = {}
		local guard = 0
		while (snap().stage or snap().queue > 0) and guard < 200 do
			local st = snap().stage
			if st and order[#order] ~= st.key then table.insert(order, st.key) end
			advance(0.25, 0.25)
			guard += 1
		end
		check(table.concat(order, ",") == "titanBeaten,titanMore,titanLeaving", tag .. ": E3 queued notices play in order", table.concat(order, ","))
		-- the cap
		for i = 1, 12 do
			EventBanner.onAnnounce({ key = "titanMore", count = i })
		end
		check(snap().queue <= Config.Events.BANNER_QUEUE_MAX, tag .. ": E3 the queue is capped", snap().queue)
		drain()
		-- the end of the event
		EventBanner.onState({})
		EventBanner.onAnnounce({ key = "titanGone", creatureId = "z3_t5" })
		task.wait(0.25)
		s = snap()
		check(s.stage ~= nil and s.stage.text == "The Cannon Turtle Titan is gone.", tag .. ": E3 end toast text", s.stage and s.stage.text)
		check(s.banner == nil, tag .. ": E3 State cleared removes the small banner")
		drain()
		check(snap().banner == nil and #slot:GetChildren() == 0, tag .. ": E3 the slot is empty again", #slot:GetChildren())

		-- E4 Rare Rush, both at once -----------------------------------------------------------------------------------------------------
		EventBanner.onState({ rush = { zone = 2, endsAt = T + 180 } })
		EventBanner.onAnnounce({ key = "rushStart", zone = 2, minutes = 3 })
		task.wait(0.25)
		s = snap()
		check(s.stage ~= nil and s.stage.kind == "big" and s.stage.ev == "rush" and s.stage.text == "RARE RUSH IN ZONE 2!", tag .. ": E4 rushStart big plate", s.stage and s.stage.text)
		check(s.stage ~= nil and s.stage.plate.BackgroundColor3 == C.plateBlue, tag .. ": E4 Rush plate is plate blue")
		local line = s.stage and findText(s.stage.plate, function(d) return d.Name == "Sub" end)
		check(line ~= nil and line.Text == N.ui.events.rushLine, tag .. ": E4 rush line from the skin")
		drain()
		s = snap()
		check(s.banner ~= nil and s.banner.visible and s.banner.text == "RARE RUSH ZONE 2", tag .. ": E4 banner RARE RUSH ZONE 2", s.banner and s.banner.text)
		EventBanner.onState({ titan = { zone = 3, creatureId = "z3_t4", endsAt = T + 200 }, rush = { zone = 2, endsAt = T + 100 } })
		EventBanner.tick(0)
		local k1 = snap().banner.kind
		advance(BANNER_S + 0.25)
		local k2 = snap().banner.kind
		check(k1 ~= k2, tag .. ": E4 two events alternate on the banner", tostring(k1) .. " -> " .. tostring(k2))
		check(#slot:GetChildren() == 1, tag .. ": E4 still one thing in the slot", #slot:GetChildren())

		-- E6 the card -----------------------------------------------------------------------------------------------------------------
		EventBanner.onState({ titan = { zone = 3, creatureId = "z3_t5", endsAt = T + 125 } })
		EventBanner.tick(0)
		check(EventBanner.openCard("titan"), tag .. ": E6 the card opens")
		task.wait()
		local modal = Hud.layer():FindFirstChild("Modal_Event")
		check(modal ~= nil, tag .. ": E6 the card is a HUD modal")
		if modal then
			local t = findText(modal, function(d) return d.Name == "Text" and d.Parent and d.Parent.Name == "Scroll" end)
			local txt = t and t.Text or ""
			check(string.find(txt, "Once per player.", 1, true) ~= nil, tag .. ": E6 Titan card says Once per player.")
			check(string.find(txt, "Zone 3", 1, true) ~= nil, tag .. ": E6 card names the zone")
			check(string.find(txt, "Cannon Turtle", 1, true) ~= nil, tag .. ": E6 card names the creature")
			check(string.find(txt, "Ends in 2:05", 1, true) ~= nil, tag .. ": E6 card has the remaining time", txt)
			check(string.find(txt, tostring(Config.Events.TITAN.INCOME_MULT) .. "x income", 1, true) ~= nil, tag .. ": E6 card reward from Config")
			-- M6 TXT (the manager 2026-11-30: "if something is just text it should be transparent"): the card text has no white well behind it
			local box = modal:FindFirstChild("CardText", true)
			check(box ~= nil and box:GetAttribute("TextBare") == true and box.BackgroundTransparency == 1 and box:FindFirstChildWhichIsA("UIStroke") == nil and t ~= nil and t:FindFirstChild("Outline") ~= nil and t.TextColor3 == Skin.Tokens.colors.white, tag .. ": M6 TXT the card text is outlined white with no box behind it")
			auditTree(tag .. " card", modal, touch)
			advance(10)
			local t2 = findText(modal, function(d) return d.Name == "Text" and d.Parent and d.Parent.Name == "Scroll" end)
			check(t2 ~= nil and string.find(t2.Text, "Ends in 1:55", 1, true) ~= nil, tag .. ": E6 the card timer is live", t2 and t2.Text)
		end
		EventBanner.closeCard()
		check(not snap().cardOpen, tag .. ": E6 the card closes")
		EventBanner.onState({ rush = { zone = 2, endsAt = T + 100 } })
		EventBanner.openCard("rush")
		task.wait()
		local m2 = Hud.layer():FindFirstChild("Modal_Event")
		local t3 = m2 and findText(m2, function(d) return d.Name == "Text" and d.Parent and d.Parent.Name == "Scroll" end)
		check(t3 ~= nil and string.find(t3.Text, "Once per player.", 1, true) == nil and string.find(t3.Text, "Zone 2", 1, true) ~= nil, tag .. ": E6 Rush card: where and reward, no once-per-player line", t3 and t3.Text)
		EventBanner.closeCard()
		EventBanner.onState({})
		EventBanner.tick(0)

		-- E5 fight --------------------------------------------------------------------------------------------------------------------
		Hud.fight.show({ creatureId = "z1_t1", band = "hard", health = 150, maxHealth = 250, hearts = 3 })
		task.wait()
		check(Hud.fightShowing(), tag .. ": E5 the fight plate shows")
		EventBanner.onState({ titan = { zone = 3, creatureId = "z3_t5", endsAt = T + 200 } })
		EventBanner.onAnnounce({ key = "titanHere", zone = 3, creatureId = "z3_t5" })
		EventBanner.onAnnounce({ key = "titanBeaten", userId = -5, creatureId = "z3_t5" })
		task.wait()
		EventBanner.tick(0)
		task.wait()
		s = snap()
		check(s.stage == nil, tag .. ": E5 no big plate and no notice during a fight")
		check(s.stats.skippedInFight >= 1, tag .. ": E5 the big arrival was skipped, not queued", s.stats.skippedInFight)
		check(s.queue == 1, tag .. ": E5 the notice waits", s.queue)
		check(s.banner ~= nil and s.banner.visible, tag .. ": E5 the small banner stays")
		local fp = Hud.fight.parts().plate
		local fr = rect(root, fp)
		local br2 = rect(root, snap().banner.face)
		check(not overlap(br2, fr) and br2.y0 >= fr.y1 - 0.5, tag .. ": E10 banner sits under the fight plate", fmt(br2) .. " vs " .. fmt(fr))
		local run = Hud.fight.parts().run and Hud.fight.parts().run.root
		local rr = run and rect(root, run)
		check(not rr or not overlap(br2, rr), tag .. ": E10 banner clear of the fight Run strip", rr and (fmt(br2) .. " vs " .. fmt(rr)))
		local hr3 = rect(root, Hud.huss.instance())
		check(not overlap(br2, hr3), tag .. ": E10 banner clear of the Huss button in a fight", fmt(br2) .. " vs " .. fmt(hr3)) -- M5 G0: rects in the line
		check(not barR or not overlap(br2, barR), tag .. ": E10 banner clear of the hold bar in a fight")
		print(("ScreensEvent: INFO %s fight: plate %s banner %s"):format(tag, fmt(fr), fmt(br2)))
		Hud.fight.hide()
		task.wait()
		EventBanner.tick(0)
		s = snap()
		check(s.stage ~= nil and s.stage.key == "titanBeaten", tag .. ": E5 the waiting notice plays after the fight", s.stage and s.stage.key)
		-- a fight starting during a notice ends it
		Hud.fight.show({ creatureId = "z1_t1", band = "hard", health = 150, maxHealth = 250, hearts = 3 })
		task.wait()
		EventBanner.tick(0.1)
		check(snap().stage ~= nil and snap().stage.phase == "out", tag .. ": E5 a fight starting ends the plate at once", snap().stage and snap().stage.phase)
		Hud.fight.hide()
		drain()

		-- E7 reduced motion ---------------------------------------------------------------------------------------------------------------
		EventBanner.onState({ titan = { zone = 3, creatureId = "z3_t5", endsAt = T + 300 } })
		EventBanner._reduced = true
		EventBanner.onAnnounce({ key = "titanHere", zone = 3, creatureId = "z3_t5" })
		s = snap()
		local g = s.stage and s.stage.group
		check(g ~= nil and g.GroupTransparency >= 0.99 and g.Position.Y.Offset >= -0.5, tag .. ": E7 reduced: starts transparent at its place (no drop)", g and ("gt %.2f y %.0f"):format(g.GroupTransparency, g.Position.Y.Offset))
		EventBanner.tick(0.2)
		task.wait(0.05)
		check(g ~= nil and math.abs(g.Position.X.Offset - snap().stage.dx) < 0.5, tag .. ": E7 reduced: no shake", g and g.Position.X.Offset)
		advance(NOTIFY_S - 0.2 + 0.05, 0.05)
		task.wait(0.25)
		local sc = g and g.Parent and g:FindFirstChild("Shrink")
		check(sc ~= nil and math.abs(sc.Scale - 1) < 0.01, tag .. ": E7 reduced: no shrink (the plate only fades)", sc and sc.Scale)
		drain()
		EventBanner._reduced = false
		EventBanner.onAnnounce({ key = "titanHere", zone = 3, creatureId = "z3_t5" })
		s = snap()
		g = s.stage and s.stage.group
		check(g ~= nil and g.GroupTransparency < 0.01 and g.Position.Y.Offset < -20, tag .. ": E7 with motion the plate starts above its place and opaque", g and ("gt %.2f y %.0f"):format(g.GroupTransparency, g.Position.Y.Offset))
		local dx0 = s.stage.dx
		Kit.forceMotion(true) -- M5 G1: Kit.shake is still outside play since M5-U-1 (M5-U1-1); this row measures the shake
		EventBanner.tick(0.2)
		Kit.forceMotion(false)
		task.wait(0.01)
		check(g ~= nil and math.abs(g.Position.X.Offset - dx0) > 0.5, tag .. ": E7 with motion the plate shakes once", g and g.Position.X.Offset)
		drain()

		-- E11 EVT-UI-1: the brief plate, then the chip -----------------------------------------------------------------------------------
		EventBanner.onState({})
		EventBanner.tick(0)
		drain()
		T = T0
		EventBanner.onState({ rush = { zone = 2, endsAt = T + 40 } })
		EventBanner.onAnnounce({ key = "rushStart", zone = 2, minutes = 3 })
		task.wait(0.25)
		local ps = settled()
		local pr11 = rect(root, ps.plate)
		local pw, ph = pr11.x1 - pr11.x0, pr11.y1 - pr11.y0
		check(pw <= 302 and ph <= 52, tag .. ": E11 the brief plate is compact (<= 300 x 50 design px; was 400 x 92)", ("%.0f x %.0f"):format(pw, ph))
		local topInset = game:GetService("GuiService").TopbarInset.Max.Y / Kit.scale()
		check(pr11.y0 >= topInset - 0.5, tag .. ": E11 the plate sits below Roblox's top bar", ("%.1f vs %.1f"):format(pr11.y0, topInset))
		local vpArea = v.vp.X * v.vp.Y
		print(("ScreensEvent: INFO %s E11 brief plate %s %.0f x %.0f design = %.1f%% of the screen (was 400 x 92 = %.1f%% for 4 s, then 340 x 40 = %.1f%% for the whole event)"):format(tag, fmt(pr11), pw, ph, pw * ph * Kit.scale() ^ 2 / vpArea * 100, 400 * 92 * Kit.scale() ^ 2 / vpArea * 100, 340 * 40 * Kit.scale() ^ 2 / vpArea * 100))
		advance(NOTIFY_S + 0.05, 0.05)
		check(snap().stage ~= nil and snap().stage.phase == "out", tag .. ": E11 the plate leaves after NOTIFY_S (3 s)")
		advance(0.3)
		s = snap()
		check(s.stage == nil and s.banner ~= nil and s.banner.visible, tag .. ": E11 then the chip shows")
		task.wait()
		local cr11 = rect(root, s.banner.face)
		local cw, ch = cr11.x1 - cr11.x0, cr11.y1 - cr11.y0
		check(string.match(s.banner.timer, "^%d+:%d%d$") ~= nil, tag .. ": E11 the chip shows m:ss", s.banner.timer)
		check(cw <= 100 and ch <= 36, tag .. ": E11 chip size", ("%.0f x %.0f"):format(cw, ch))
		print(("ScreensEvent: INFO %s E11 chip %s %.0f x %.0f design = %.2f%% of the screen"):format(tag, fmt(cr11), cw, ch, cw * ch * Kit.scale() ^ 2 / vpArea * 100))
		check(cr11.y0 >= topInset - 0.5 and cr11.x0 >= 0 and cr11.x1 <= rootW, tag .. ": E11 chip inside the safe area", fmt(cr11))
		local others = { { "Huss button", Hud.huss.instance() }, { "hold bar", bar and bar.root }, { "counters", require(Ui.Counters).instance() }, { "Tiles", root:FindFirstChild("Tiles") }, { "TilesR", root:FindFirstChild("TilesR") }, { "TilesS", root:FindFirstChild("TilesS") } }
		for _, o in ipairs(others) do
			local inst = o[2]
			local rr11 = inst and inst:IsA("GuiObject") and inst.Visible and inst.AbsoluteSize.X > 0 and rect(root, inst)
			check(not rr11 or not overlap(cr11, rr11), tag .. ": E11 chip clear of the " .. o[1], rr11 and (fmt(cr11) .. " vs " .. fmt(rr11)))
		end
		local pc = root:FindFirstChild("PlaytimeChipAnchor", true)
		local pcc = pc and pc:FindFirstChild("PlaytimeChip")
		local pcr = pcc and pcc.Visible and rect(root, pcc)
		check(not pcr or not overlap(cr11, pcr), tag .. ": E11 chip clear of the playtime chip", pcr and fmt(pcr))
		local t0txt = snap().banner.timer
		advance(5, 0.5)
		check(snap().banner.timer ~= t0txt and string.match(snap().banner.timer, "^0:%d%d$") ~= nil, tag .. ": E11 the chip counts down (" .. t0txt .. " -> " .. snap().banner.timer .. ")")
		check(snap().banner.face.BackgroundColor3 ~= C.alarmOrange, tag .. ": E11 not in the warning colour before the last 10 s", tostring(snap().banner.face.BackgroundColor3))
		advance(T0 + 40 - 9.5 - T, 0.5) -- 9.5 s left
		check(snap().banner.face.BackgroundColor3 == C.alarmOrange, tag .. ": E11 warning colour in the last 10 s", tostring(snap().banner.face.BackgroundColor3))
		check(EventBanner.reshow("rush"), tag .. ": E11 a tap re-shows the brief plate")
		task.wait(0.25)
		s = snap()
		check(s.stage ~= nil and s.stage.kind == "big" and s.stage.text == "RARE RUSH IN ZONE 2!", tag .. ": E11 the re-shown plate is the same arrival text", s.stage and s.stage.text)
		advance(NOTIFY_S + 0.3, 0.1)
		check(snap().stage == nil and snap().banner ~= nil and snap().banner.visible, tag .. ": E11 the re-shown plate leaves after 3 s and the chip is back")
		-- the tutorial holds the slot: the chip yields (Hud.tutorialHolds is the live gate; checked in play with the tutorial, here only the end)
		EventBanner.onState({}) -- the server's State without the event
		EventBanner.tick(0)
		check(snap().banner == nil, tag .. ": E11 the chip is gone when the event ends", snap().banner and snap().banner.timer)
		drain()

		-- E8 guards -------------------------------------------------------------------------------------------------------------------
		local okG, eG = pcall(function()
			EventBanner.onState("junk")
			EventBanner.onState({ titan = "x", rush = 5 })
			EventBanner.onAnnounce("junk")
			EventBanner.onAnnounce({ key = "nope" })
			EventBanner.onAnnounce({ key = 7 })
			EventBanner.onAnnounce({ key = "titanHere" }) -- no zone, no creature
			EventBanner.onAnnounce({ key = "titanBeaten", userId = "x", creatureId = 5 })
			EventBanner.onAnnounce({ key = "rushEnd", zone = "z" })
			EventBanner.onState({ titan = { zone = "a", endsAt = "b" } })
			EventBanner.tick(0)
			drain()
			EventBanner.openCard("rush")
			EventBanner.closeCard()
		end)
		check(okG, tag .. ": E8 missing fields and garbage raise nothing", eG)
		EventBanner.onState({ titan = { zone = 3, creatureId = "z3_t5", endsAt = T - 10 } })
		EventBanner.tick(0)
		check(snap().banner == nil, tag .. ": E8 an overdue state hides the banner")
		EventBanner.onState({})
		EventBanner.tick(0)
		check(snap().banner == nil and #slot:GetChildren() == 0, tag .. ": E8 nothing left after the events end")

		EventBanner.destroy()
		Hud.destroy()
	end
end)
if not ok then
	failed += 1
	print("ScreensEvent: ERROR " .. tostring(err))
end
Config.Events.BANNER_S, Config.Events.BANNER_QUEUE_MAX = oldBanner, oldQueue
pcall(function() EventBanner.destroy() end)
EventBanner._now, EventBanner._reduced = nil, nil
pcall(function() Hud.destroy() end)
for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end
print(("ScreensEvent: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ScreensEvent: PASS" or "ScreensEvent: FAIL")
