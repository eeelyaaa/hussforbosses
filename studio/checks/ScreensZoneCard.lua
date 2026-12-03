if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-ZS (gui-designer, 2026-11-30; was M5-ZC-1): the zone entry pieces of Ui/ZoneCard, the top strip (ZoneStrip) and the first-visit odds
-- panel (ZoneOdds). The manager: "make it smaller thing on the top ... percentages appear in bottom right ... only on first visit".
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensZoneCard.lua")     (edit mode, after a sync, studio lock held)
-- At phone 874x402, small phone 640x300, tablet 1024x768, desktop 1280x720, desktop 1920x1080 (motion reduced: end states are read). S1..S4
-- read a gate crossing as it happens (the Huss button hidden); S4b / S4c put the button UP (mode "bag", its ring holder and the hold bar).
-- The rows fail on the old centred card (121 FAIL, 2026-11-30: named ZoneCard, a tap layer, compact or 180+ px tall, no odds panel):
--   S1 first entry: a ZoneStrip shows (kind first), at most two text rows tall, holding name, hazard, the Power line and the You tag; no odds
--      chip inside the strip; hold = CARD_FIRST_S
--   S2 nothing in either piece takes a tap (no GuiButton, nothing Active) and nothing dims the screen (no piece wider than 70% of the screen
--      or taller than 40% of it)
--   S2b text-only lines (name, Power line, You, NEW ZONE!, visitors) sit straight on the studded surface, no filled box (the manager, 2026-11-30)
--   S3 the odds panel shows on the first entry with six chips and the visitors line, at the bottom right (spot bottomRight, right half,
--      lower half); hold ODDS_HOLD_S, longer than the strip's; prints the layout and spot it chose
--   S4b the Huss button up at the entry: both pieces clear of its ring holder and the hold bar (the panel takes the next free spot; printed)
--   S4c the button comes up under a panel already showing: the next poll moves the panel off it or lets it go
--   S4 overlaps (design px): strip and panel clear of the counters, both slot columns, the Sell column, the save chip, the Huss button
--      holder, the hold bar, the jump and thumbstick keep-outs, each other; both inside the screen
--   S5 repeat entry (e.first false, no odds sent): the strip shows (kind repeat, shorter than the first strip, no hazard), NO odds panel
--   S6 the tutorial's speech plate across the top: the strip sits under it (no overlap)
--   S7 a first entry while the tutorial holds: nothing shows; the odds are owed, and the zone's next entry (a repeat) shows the panel
--   S8 never over a fight: nothing shows
--   S9 one zone at a time: a second zone replaces both pieces (one strip, one panel)
--   S10 the walk: in (strip), out (nothing sent), in again inside the debounce (ignored), in later (strip)
--   S11 every zone with RARE RUSH and TITAN: no string cut, surfaces studded, every glyph straight on the studs and readable (REL-UI-1: no patch),
--       no text under the floor (strip and panel)
--   S12 garbage payloads raise nothing
--   S13 (once, real time, holds shortened at runtime) the strip leaves after its hold, the panel a little later, then nothing is left
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local ZoneCard = require(Ui.ZoneCard)
local Config = require(ReplicatedStorage.Shared.Config)
local Skin = require(ReplicatedStorage.Shared.Skin)
local N = Skin.Names

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
}
local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 print(("ScreensZoneCard: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or "")) end
end
local function rect(root, o)
	local s = Kit.scale()
	local p, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end
local function overlap(a, b) return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5 end
local function fmt(r) return ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) end
local function hasText(tree, str)
	if not tree then return false end
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("TextLabel") and string.find(d.Text, str, 1, true) then return true end
	end
	return false
end
local function payload(zone, first, extra)
	local e = { zone = zone, first = first, power = Config.Zones.POWER[("z%d_t1"):format(zone)] or 100 }
	if first then
		e.odds = table.clone(Config.Zones.ROLL_ODDS[zone])
		e.homeShare = Config.Zones.ZONE_MIX[zone][zone]
	end
	for k, v in pairs(extra or {}) do e[k] = v end
	return e
end
local function strips(root)
	local n = 0
	for _, d in ipairs(root:GetDescendants()) do if d.Name == "ZoneStrip" or d.Name == "ZoneCard" then n += 1 end end
	return n
end
local function oddsPanels(root)
	local n = 0
	for _, d in ipairs(root:GetDescendants()) do if d.Name == "ZoneOdds" then n += 1 end end
	return n
end
local function inputs(f)
	local out = {}
	if not f then return out end
	for _, d in ipairs(f:GetDescendants()) do
		if d:IsA("GuiButton") or (d:IsA("GuiObject") and d.Active) then table.insert(out, d.Name) end
	end
	if f:IsA("GuiButton") or f.Active then table.insert(out, f.Name) end
	return out
end

local T = 0
ZoneCard._clock = function() return T end
ZoneCard._reduced = true
local oldFight, oldHolds = Hud.fightShowing, Hud.tutorialHolds
local M5 = Config.Zones.M5
local saved = { CARD_FIRST_S = M5.CARD_FIRST_S, CARD_REPEAT_S = M5.CARD_REPEAT_S, ODDS_HOLD_S = M5.ODDS_HOLD_S }
local spots = {}
local ok, err = pcall(function()
	for _, v in ipairs(VPS) do
		local tag = v.name
		ZoneCard.reset()
		Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		local root = Hud.root()
		-- REL75 regression (2026-12-03): the strip's "You: <Power>" reads the HUD counter, which an earlier edit check (TextFit sets 10.4M)
		-- left behind, so S1 depended on the run order (872/0 alone, 871/1 after TextFit). Pin it to the first-entry Power of zone 4 (its
		-- Common's), the Power a player has on that first visit. The 10.4M case is reported to the gui-designer, not hidden here.
		require(Ui.Counters).setPower(Config.Zones.POWER.z4_t1)
		for i, n in ipairs({ "shop", "rebirth", "settings", "bag" }) do Hud.tile(n, N.ui.tiles[n], i, function() end) end
		Hud.tile("pets", N.ui.tiles.pets, 1.6, function() end)
		Hud.tile("upgrades", N.ui.tiles.upgrades, 1.3, function() end)
		Hud.huss.setMode("hidden") -- a gate is crossed walking, away from the bag
		task.wait()
		local s = Kit.scale()
		local rootR = { x0 = 0, y0 = 0, x1 = root.AbsoluteSize.X / s, y1 = root.AbsoluteSize.Y / s }
		T = 100

		-- S1
		check(ZoneCard.show(payload(4, true)), tag .. ": S1 first entry shows")
		local snap = ZoneCard.snapshot()
		local strip = snap.frame
		check(strip ~= nil and strip.Name == "ZoneStrip" and snap.kind == "first", tag .. ": S1 a ZoneStrip, kind first", strip and strip.Name)
		local sr = strip and rect(root, strip)
		local rowMax = Kit.measure(N.zones[4], Skin.Tokens.type.name, 1000).Y
		check(sr ~= nil and (sr.y1 - sr.y0) <= 2 * math.max(rowMax, Skin.Tokens.ui.tierChipH + 4) + 16, tag .. ": S1 the strip is at most two rows tall", sr and fmt(sr))
		check(hasText(strip, N.zones[4]) and hasText(strip, N.hazards[4]) and hasText(strip, (N.ui.zoneCard.from:gsub("{power}.*", ""))) and strip:FindFirstChild("YouTag", true) ~= nil, tag .. ": S1 name, hazard, Power line and You tag in the strip")
		local chipsIn = 0
		if strip then for _, d in ipairs(strip:GetDescendants()) do if d.Name:match("^Odds%d") then chipsIn += 1 end end end
		check(strip ~= nil and chipsIn == 0, tag .. ": S1 no odds chip inside the strip", chipsIn)
		check(snap.holdS == M5.CARD_FIRST_S, tag .. ": S1 hold = CARD_FIRST_S", snap.holdS)
		-- S2
		local odds = snap.odds
		local ins = inputs(strip)
		for _, n in ipairs(inputs(odds)) do table.insert(ins, n) end
		check(strip ~= nil and #ins == 0, tag .. ": S2 nothing takes a tap", table.concat(ins, ","))
		local big = {}
		for _, f in ipairs({ strip, odds }) do
			if f then
				local r = rect(root, f)
				if r.x1 - r.x0 > 0.7 * rootR.x1 or r.y1 - r.y0 > 0.4 * rootR.y1 then table.insert(big, f.Name .. fmt(r)) end
			end
		end
		check(strip ~= nil and #big == 0, tag .. ": S2 no piece dims or covers the screen (<= 70% wide, <= 40% tall)", table.concat(big, " "))
		-- S2b (the manager 2026-11-30: "if something is just text it should be transparent"): the text-only lines (name, Power line, You,
		-- NEW ZONE!, visitors) sit straight on the studded strip / panel: no filled frame between the label and the surface
		local boxed = {}
		for _, f in ipairs({ strip, odds }) do
			if f then
				for _, d in ipairs(f:GetDescendants()) do
					if d:IsA("TextLabel") and (d.Name == "ZoneName" or d.Name == "From" or d.Name == "YouTag" or d.Name == "NewZone" or d.Name == "Visitors") then
						local p = d.Parent
						if d.BackgroundTransparency < 1 or (p ~= strip and p ~= odds) then table.insert(boxed, d.Name .. " in " .. p.Name) end
					end
				end
			end
		end
		check(strip ~= nil and #boxed == 0, tag .. ": S2b text-only lines have no box behind them (straight on the studs)", table.concat(boxed, ", "))
		check(strip ~= nil and strip:FindFirstChild("YouTag") ~= nil and strip:FindFirstChild("NewZone") ~= nil and (odds == nil or odds:FindFirstChild("Visitors") ~= nil), tag .. ": S2b You, NEW ZONE! and the visitors line are labels on the surface itself")
		-- S3
		check(odds ~= nil and odds.Name == "ZoneOdds", tag .. ": S3 the odds panel shows on the first entry", snap.oddsSkipped and "skipped: no room" or nil)
		if odds then
			local nChips = 0
			for _, d in ipairs(odds:GetChildren()) do if d.Name:match("^Odds%d") then nChips += 1 end end
			check(nChips == 6 and hasText(odds, (N.ui.zoneCard.visitors:gsub("{n}.*", ""))), tag .. ": S3 six chips and the visitors line", nChips)
			local orr = rect(root, odds)
			check(snap.oddsSpot == "bottomRight" and (orr.x0 + orr.x1) / 2 > rootR.x1 / 2 and (orr.y0 + orr.y1) / 2 > rootR.y1 / 2, tag .. ": S3 the panel sits at the bottom right", tostring(snap.oddsSpot) .. " " .. fmt(orr))
			check(snap.oddsHoldS == M5.ODDS_HOLD_S and snap.oddsHoldS > snap.holdS, tag .. ": S3 the panel holds ODDS_HOLD_S, longer than the strip", snap.oddsHoldS)
			spots[tag] = ("%s / %s %s"):format(tostring(snap.oddsSpot), tostring(snap.oddsLayout), fmt(orr))
			print(("ScreensZoneCard: %s strip %s, odds %s"):format(tag, sr and fmt(sr) or "-", spots[tag]))
		end
		-- S4
		local function others()
			local list = {}
			local function add(nm, o) if o and o:IsA("GuiObject") and o.Visible and o.AbsoluteSize.X > 0 then table.insert(list, { nm, rect(root, o) }) end end
			add("counters", require(Ui.Counters).instance())
			for _, nm in ipairs({ "Tiles", "TilesR", "TilesS", "SaveChip" }) do add(nm, root:FindFirstChild(nm)) end
			add("Huss button", require(Ui.HussButton).instance())
			add("hold bar", (require(Ui.HussBar).parts() or {}).root)
			local ko = Kit.keepOut(Vector2.new(rootR.x1, rootR.y1))
			table.insert(list, { "jump keep-out", ko.jump })
			table.insert(list, { "thumb keep-out", ko.thumb })
			return list
		end
		for _, piece in ipairs({ { "strip", strip }, { "odds panel", odds } }) do
			if piece[2] then
				local r = rect(root, piece[2])
				check(r.x0 >= -0.5 and r.x1 <= rootR.x1 + 0.5 and r.y0 >= -0.5 and r.y1 <= rootR.y1 + 0.5, tag .. ": S4 the " .. piece[1] .. " is inside the screen", fmt(r))
				for _, o in ipairs(others()) do
					check(not overlap(r, o[2]), tag .. (": S4 the %s is clear of the %s"):format(piece[1], o[1]), fmt(r) .. " vs " .. fmt(o[2]))
				end
			end
		end
		if strip and odds then check(not overlap(rect(root, strip), rect(root, odds)), tag .. ": S4 the strip and the panel do not touch") end
		local firstH = sr and (sr.y1 - sr.y0) or 0
		ZoneCard.dismiss(true)
		check(not ZoneCard.busy() and strips(root) == 0 and oddsPanels(root) == 0, tag .. ": S9 nothing left after dismiss")

		-- S4b the Huss button up at the entry
		local function buttonRects()
			local list = {}
			for _, o in ipairs({ { "Huss button", require(Ui.HussButton).instance() }, { "hold bar", (require(Ui.HussBar).parts() or {}).root } }) do
				if o[2] and o[2].Visible and o[2].AbsoluteSize.X > 0 then table.insert(list, { o[1], rect(root, o[2]) }) end
			end
			return list
		end
		Hud.huss.setMode("bag")
		task.wait()
		T += 30
		ZoneCard.show(payload(4, true))
		snap = ZoneCard.snapshot()
		check(#buttonRects() >= 1, tag .. ": S4b the Huss button is up")
		check(snap.frame ~= nil and snap.odds ~= nil, tag .. ": S4b both pieces show with the button up", snap.oddsSkipped and "odds skipped: no room" or nil)
		for _, piece in ipairs({ { "strip", snap.frame }, { "odds panel", snap.odds } }) do
			if piece[2] then
				local r = rect(root, piece[2])
				for _, o in ipairs(others()) do check(not overlap(r, o[2]), tag .. (": S4b the %s is clear of the %s (button up)"):format(piece[1], o[1]), fmt(r) .. " vs " .. fmt(o[2])) end
			end
		end
		if snap.odds then print(("ScreensZoneCard: %s button up: odds %s / %s %s"):format(tag, tostring(snap.oddsSpot), tostring(snap.oddsLayout), fmt(rect(root, snap.odds)))) end
		ZoneCard.dismiss(true)
		-- S4c the button comes up under a panel already showing
		Hud.huss.setMode("hidden")
		task.wait()
		T += 30
		ZoneCard.show(payload(5, true))
		Hud.huss.setMode("bag")
		task.wait()
		ZoneCard._poll()
		snap = ZoneCard.snapshot()
		local bad = {}
		if snap.odds then
			for _, o in ipairs(buttonRects()) do if overlap(rect(root, snap.odds), o[2]) then table.insert(bad, o[1]) end end
		end
		check(#bad == 0, tag .. ": S4c after the poll the panel is off the button (moved to " .. tostring(snap.odds and snap.oddsSpot or "gone") .. ")", table.concat(bad, ","))
		ZoneCard.dismiss(true)
		Hud.huss.setMode("hidden")
		task.wait()

		-- S5 repeat
		T += 30
		check(ZoneCard.show(payload(2, false)), tag .. ": S5 repeat shows")
		snap = ZoneCard.snapshot()
		local rs = snap.frame and rect(root, snap.frame)
		check(snap.frame ~= nil and snap.frame.Name == "ZoneStrip" and snap.kind == "repeat", tag .. ": S5 a ZoneStrip, kind repeat")
		check(rs ~= nil and (rs.y1 - rs.y0) < firstH, tag .. ": S5 the repeat strip is shorter than the first", rs and fmt(rs))
		check(snap.frame ~= nil and not hasText(snap.frame, N.hazards[2]), tag .. ": S5 no hazard on a repeat")
		check(snap.odds == nil and oddsPanels(root) == 0, tag .. ": S5 no odds panel on a repeat (first visit only)")
		check(snap.holdS == M5.CARD_REPEAT_S, tag .. ": S5 hold = CARD_REPEAT_S", snap.holdS)
		if snap.frame then
			for _, o in ipairs(others()) do check(not overlap(rs, o[2]), tag .. ": S5 the repeat strip is clear of the " .. o[1], fmt(rs) .. " vs " .. fmt(o[2])) end
		end
		ZoneCard.dismiss(true)

		-- S6 the tutorial plate across the top
		local slot = Hud.eventSlot()
		local slotY = (slot.AbsolutePosition.Y - root.AbsolutePosition.Y) / s
		local plate = { x0 = rootR.x1 / 2 - 180, y0 = slotY, x1 = rootR.x1 / 2 + 180, y1 = slotY + 70 }
		ZoneCard._tutorialPlate = function() return plate end
		T += 30
		ZoneCard.show(payload(3, true))
		snap = ZoneCard.snapshot()
		check(snap.frame ~= nil and not overlap(rect(root, snap.frame), plate), tag .. ": S6 the strip sits under the tutorial plate", snap.frame and fmt(rect(root, snap.frame)))
		if snap.odds then check(not overlap(rect(root, snap.odds), plate), tag .. ": S6 the panel is clear of the tutorial plate") end
		ZoneCard._tutorialPlate = nil
		ZoneCard.reset()

		-- S7 the tutorial holds: dropped now, the odds owed to the zone's next entry
		Hud.tutorialHolds = function() return true end
		T += 30
		check(ZoneCard.show(payload(1, true)) == false and not ZoneCard.busy() and strips(root) == 0, tag .. ": S7 nothing over the tutorial")
		check(ZoneCard.snapshot().owed == true, tag .. ": S7 the odds are owed to zone 1")
		Hud.tutorialHolds = oldHolds
		T += 30
		ZoneCard.show(payload(1, false))
		snap = ZoneCard.snapshot()
		check(snap.odds ~= nil and snap.kind == "repeat" and snap.owed == false, tag .. ": S7 the next entry shows the owed odds panel", tostring(snap.kind))
		ZoneCard.reset()

		-- S8 fight
		Hud.fightShowing = function() return true end
		check(ZoneCard.show(payload(5, true)) == false and not ZoneCard.busy(), tag .. ": S8 nothing over the fight plate")
		Hud.fightShowing = oldFight

		-- S9 one at a time
		ZoneCard.reset()
		ZoneCard.show(payload(3, true))
		ZoneCard.show(payload(4, true))
		check(strips(root) == 1 and oddsPanels(root) <= 1 and ZoneCard.snapshot().zone == 4, tag .. ": S9 a second zone replaces both pieces", strips(root) .. "/" .. oddsPanels(root))
		ZoneCard.dismiss(true)

		-- S10 the walk
		ZoneCard.reset()
		T = 500
		local shownCount = 0
		for _, step in ipairs({ { "in", 2 }, { "out", 2 }, { "in", 2 }, { "wait", 25 }, { "in", 2 } }) do
			if step[1] == "in" then
				if ZoneCard.show(payload(step[2], false)) then shownCount += 1 end
				ZoneCard.dismiss(true)
			elseif step[1] == "wait" then
				T += step[2]
			else
				check(not ZoneCard.busy(), tag .. ": S10 nothing on the way out")
			end
		end
		check(shownCount == 2, tag .. ": S10 in, out, in inside the debounce (ignored), in later: shown 2", shownCount)

		-- S11 every zone, rush and titan
		for zone = 1, 6 do
			for _, extra in ipairs({ {}, { rush = true, titan = true } }) do
				ZoneCard.reset()
				ZoneCard.show(payload(zone, true, extra))
				task.wait(0.2) -- the TextClear patches place a frame after the labels are built
				local sn = ZoneCard.snapshot()
				local what = (" zone %d%s"):format(zone, extra.titan and " (rush+titan)" or "")
				check(sn.frame ~= nil and sn.odds ~= nil, tag .. ": S11" .. what .. " strip and panel show")
				for _, f in ipairs({ sn.frame, sn.odds }) do
					if f then
						local cut = Kit.textAudit(f)
						check(#cut.cut == 0, tag .. ": S11" .. what .. " " .. f.Name .. " no string cut", cut.cut[1] and (cut.cut[1].name .. " '" .. tostring(cut.cut[1].text) .. "'"))
						local st = Kit.studAudit(f, true)
						check(#st.flat == 0, tag .. ": S11" .. what .. " " .. f.Name .. " surfaces studded", st.flat[1])
						check(#(st.underText or {}) + #(st.layoutSkipped or {}) == 0, tag .. ": S11" .. what .. " " .. f.Name .. " every glyph straight on the studs and readable (REL-UI-1)", (st.underText or {})[1] or (st.layoutSkipped or {})[1])
						local au = Kit.audit(f)
						check(#au.smallText == 0, tag .. ": S11" .. what .. " " .. f.Name .. " no text under the floor", au.smallText[1] and au.smallText[1].name)
					end
				end
				ZoneCard.dismiss(true)
			end
		end
		-- S12 garbage
		local okG, eG = pcall(function()
			ZoneCard.show(nil) ZoneCard.show({}) ZoneCard.show({ zone = 9 }) ZoneCard.show({ zone = 2.5 }) ZoneCard.show({ zone = 2, first = true })
			ZoneCard.show({ zone = 3, first = true, power = "x", odds = { "a" }, homeShare = "y" })
		end)
		check(okG, tag .. ": S12 garbage raises nothing", eG)
		ZoneCard.reset()
		Hud.destroy()
	end

	-- S13 the timed leave, real time (once, phone)
	Hud.build(StarterGui, { viewport = VPS[1].vp, mouse = false })
	Hud.huss.setMode("hidden")
	task.wait()
	M5.CARD_FIRST_S, M5.ODDS_HOLD_S = 0.3, 0.7
	ZoneCard.reset()
	T = 2000
	ZoneCard.show(payload(4, true))
	task.wait(0.5)
	local sn = ZoneCard.snapshot()
	check(sn.frame == nil and sn.odds ~= nil, "S13 after the strip's hold the strip is gone and the panel stays", tostring(sn.frame) .. " / " .. tostring(sn.odds))
	task.wait(0.5)
	check(not ZoneCard.busy() and strips(Hud.root()) == 0 and oddsPanels(Hud.root()) == 0, "S13 after the panel's hold nothing is left")
end)
if not ok then failed += 1 print("ScreensZoneCard: ERROR " .. tostring(err)) end
for k, v in pairs(saved) do M5[k] = v end
Hud.fightShowing, Hud.tutorialHolds = oldFight, oldHolds
ZoneCard._clock, ZoneCard._reduced, ZoneCard._tutorialPlate = nil, nil, nil
pcall(function() ZoneCard.reset() end)
pcall(function() Hud.destroy() end)
for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" then g:Destroy() end end
print(("ScreensZoneCard: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ScreensZoneCard: PASS" or "ScreensZoneCard: FAIL")
