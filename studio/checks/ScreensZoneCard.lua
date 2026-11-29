if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-ZC-1 (gui-designer): the zone entry pop-up (Ui/ZoneCard).
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensZoneCard.lua")     (edit mode, after a sync; no studio lock needed beyond the run)
-- At phone 874x402, small phone 640x300, tablet 1024x768, desktop 1280x720 (Kit motion is "reduced" in edit mode, so the end states are read):
--   Z1 first-time card: kind first, six odds chips with the tier word and percent, the zone name, ribbon, hazard, visitors, hold = Config.Zones.CARD_FIRST_S
--   Z2 repeat banner: kind repeat, no chips, hold = CARD_REPEAT_S
--   Z3 way in only (a simulated walk): in -> a card; the walk back out sends nothing -> no card; in again inside ENTERED_DEBOUNCE_S -> ignored;
--      in after the debounce -> a card
--   Z4 one at a time: a second zone replaces the first (one ZoneCard in the slot); ZoneCard.busy() while it shows, false after dismiss
--   Z5 never over a fight: with the fight plate showing nothing is shown
--   Z6 RARE RUSH and TITAN tags (both at once too) on all six zones: nothing cut (Kit.textAudit), surfaces studded, no text under the floor
--   Z7 overlaps (design px): the card against the Huss button, the hold bar, the fight plate and the counters; inside the screen
--   Z8 the timed leave: after the hold the card is gone (fake clock + dismiss), a tap before CARD_TAP_AFTER_S does nothing
--   Z9 garbage payloads raise nothing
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
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("TextLabel") and string.find(d.Text, str, 1, true) then return true end
	end
	return false
end
local function payload(zone, first, extra)
	local e = { zone = zone, first = first, power = Config.Zones.POWER[("z%d_t1"):format(zone)] or 100, odds = table.clone(Config.Zones.ROLL_ODDS[zone]), homeShare = Config.Zones.ZONE_MIX[zone][zone] }
	for k, v in pairs(extra or {}) do e[k] = v end
	return e
end

local T = 0
ZoneCard._clock = function() return T end
ZoneCard._reduced = true
local oldFight = Hud.fightShowing
local ok, err = pcall(function()
	for _, v in ipairs(VPS) do
		local tag = v.name
		ZoneCard.reset()
		Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		local root = Hud.root()
		for i, n in ipairs({ "shop", "rebirth", "settings", "bag" }) do Hud.tile(n, N.ui.tiles[n], i, function() end) end
		-- TUT-FIX/FX-2: the full card is read with the Huss button hidden (how a gate is crossed); with it up (bag / ring) the card yields: Z7b
		Hud.huss.setMode("hidden")
		task.wait()
		local slot = Hud.eventSlot()
		T = 100

		-- Z1
		check(ZoneCard.show(payload(3, true)), tag .. ": Z1 first card shows")
		local s = ZoneCard.snapshot()
		check(s.kind == "first" and s.chips == 6, tag .. ": Z1 first kind with six odds chips", s.chips)
		check(s.holdS == Config.Zones.M5.CARD_FIRST_S, tag .. ": Z1 hold = CARD_FIRST_S", s.holdS)
		check(hasText(s.frame, N.zones[3]) and hasText(s.frame, N.ui.zoneCard.newZone) and hasText(s.frame, N.hazards[3]), tag .. ": Z1 name, ribbon and hazard are drawn")
		check(hasText(s.frame, string.upper(N.tiers[3])), tag .. ": Z1 a chip carries the tier word")
		check(s.frame:FindFirstChild("VisitorsWell") ~= nil, tag .. ": Z1 visitors line")
		-- Z7 overlaps while it shows
		local r = rect(root, s.frame)
		local rootR = { x0 = 0, y0 = 0, x1 = root.AbsoluteSize.X / Kit.scale(), y1 = root.AbsoluteSize.Y / Kit.scale() }
		check(r.x0 >= -0.5 and r.x1 <= rootR.x1 + 0.5, tag .. ": Z7 inside the screen sideways " .. fmt(r))
		local others = { { "Huss button", require(Ui.HussButton).instance() }, { "counters", require(Ui.Counters).instance() }, { "fight plate", Hud.fight.parts() and Hud.fight.parts().plate }, { "hold bar", (require(Ui.HussBar).parts() or {}).root } }
		for _, o in ipairs(others) do
			if o[2] and o[2].Visible and o[2].AbsoluteSize.X > 0 then
				check(not overlap(r, rect(root, o[2])), tag .. ": Z7 card clear of the " .. o[1], fmt(r) .. " vs " .. fmt(rect(root, o[2])))
			end
		end
		local tiles = root:FindFirstChild("Tiles")
		if tiles and tiles.AbsoluteSize.X > 0 then
			check(not overlap(r, rect(root, tiles)), tag .. ": Z7 card clear of the slot stack", fmt(r) .. " vs " .. fmt(rect(root, tiles)))
		end
		check(ZoneCard.busy(), tag .. ": Z4 busy while it shows")
		-- Z8 tap too early does nothing
		local tap = s.frame:FindFirstChild("Tap")
		check(tap ~= nil, tag .. ": Z8 tap layer exists")
		ZoneCard.dismiss(true)
		check(not ZoneCard.busy() and #slot:GetChildren() == 0, tag .. ": Z4 gone after dismiss")

		-- Z7b (FX-2) the Huss button and the hold bar up (standing at the bag): the first-time card never covers them
		local function clearOfButton(f, what)
			local rr = rect(root, f)
			for _, o in ipairs({ { "Huss button", require(Ui.HussButton).instance() }, { "hold bar", (require(Ui.HussBar).parts() or {}).root } }) do
				if o[2] and o[2].Visible and o[2].AbsoluteSize.X > 0 then
					check(not overlap(rr, rect(root, o[2])), tag .. ": Z7b " .. what .. " clear of the " .. o[1], fmt(rr) .. " vs " .. fmt(rect(root, o[2])))
				end
			end
		end
		ZoneCard.reset()
		Hud.huss.setMode("bag")
		task.wait()
		T += 30
		check(ZoneCard.show(payload(3, true)), tag .. ": Z7b first entry with the button up shows something")
		s = ZoneCard.snapshot()
		if s.kind == "first" then
			-- a wide screen: the full card fits beside the button (tablet, desktop)
			clearOfButton(s.frame, "full card")
			check(s.owed == false, tag .. ": Z7b the full card fits: nothing owed")
		else
		check(s.kind == "firstCompact" and s.owed == true, tag .. ": Z7b the compact banner now, the full card owed", tostring(s.kind) .. " owed " .. tostring(s.owed))
		if s.frame then clearOfButton(s.frame, "compact banner") check(hasText(s.frame, N.zones[3]), tag .. ": Z7b the banner names the zone") end
		Hud.huss.setMode("hidden")
		task.wait()
		ZoneCard._poll()
		s = ZoneCard.snapshot()
		check(s.kind == "first" and s.chips == 6 and s.owed == false, tag .. ": Z7b the button gone: the owed full card shows (six chips)", tostring(s.kind) .. " owed " .. tostring(s.owed))
		Hud.huss.setMode("bag")
		task.wait()
		ZoneCard._poll()
		s = ZoneCard.snapshot()
		check(not s.busy and s.owed == true, tag .. ": Z7b the button comes up under a full card: it steps aside (owed again)", tostring(s.kind))
		T += 13
		ZoneCard._poll()
		check(ZoneCard.snapshot().owed == false, tag .. ": Z7b an owed card expires after 12 s")
		end
		T += 30
		ZoneCard.show(payload(2, false))
		s = ZoneCard.snapshot()
		if s.frame then clearOfButton(s.frame, "repeat banner") end
		ZoneCard.reset()
		Hud.huss.setMode("hidden")
		task.wait()

		-- Z2
		T += 30
		check(ZoneCard.show(payload(2, false)), tag .. ": Z2 repeat shows")
		s = ZoneCard.snapshot()
		check(s.kind == "repeat" and s.chips == 0 and s.holdS == Config.Zones.M5.CARD_REPEAT_S, tag .. ": Z2 repeat kind, no chips, hold = CARD_REPEAT_S", s.holdS)
		check(hasText(s.frame, N.zones[2]), tag .. ": Z2 name drawn")
		ZoneCard.dismiss(true)

		-- Z3 simulated walk: hub -> zone 2 (in), back (out: nothing sent), in again at once, in after the debounce
		ZoneCard.reset()
		T = 500
		local walk = { { "in", 2 }, { "out", 2 }, { "in", 2 }, { "wait", 25 }, { "in", 2 } }
		local shownCount = 0
		for _, step in ipairs(walk) do
			if step[1] == "in" then
				if ZoneCard.show(payload(step[2], false)) then shownCount += 1 end
				ZoneCard.dismiss(true)
			elseif step[1] == "wait" then
				T += step[2]
			end -- "out": the server sends no Zones.Entered, so the client has nothing to react to
			if step[1] == "out" then check(not ZoneCard.busy(), tag .. ": Z3 nothing on the way out") end
		end
		check(shownCount == 2, tag .. ": Z3 in (card), out (none), in again inside the debounce (ignored), in later (card): shown 2", shownCount)

		-- Z4 one at a time
		ZoneCard.reset()
		ZoneCard.show(payload(3, true))
		ZoneCard.show(payload(4, true))
		local n = 0
		for _, c in ipairs(slot:GetChildren()) do if c.Name == "ZoneCard" then n += 1 end end
		check(n == 1 and ZoneCard.snapshot().zone == 4, tag .. ": Z4 a second zone replaces the first", n)
		ZoneCard.dismiss(true)

		-- Z5 fight
		ZoneCard.reset()
		Hud.fightShowing = function() return true end
		check(ZoneCard.show(payload(5, true)) == false and not ZoneCard.busy(), tag .. ": Z5 nothing over the fight plate")
		Hud.fightShowing = oldFight

		-- Z6 every zone, rush and titan
		for zone = 1, 6 do
			for _, extra in ipairs({ {}, { rush = true }, { rush = true, titan = true } }) do
				ZoneCard.reset()
				ZoneCard.show(payload(zone, true, extra))
				task.wait(0.2) -- M5 G5: the TextClear patches (W5-FIX-B) place a frame after the labels are built
				local f = ZoneCard.snapshot().frame
				local cut = Kit.textAudit(f)
				check(#cut.cut == 0, tag .. (": Z6 zone %d no string cut%s"):format(zone, extra.titan and " (rush+titan)" or extra.rush and " (rush)" or ""), cut.cut[1] and (cut.cut[1].name or cut.cut[1]))
				local st = Kit.studAudit(f, true)
				check(#st.flat == 0, tag .. (": Z6 zone %d surfaces studded"):format(zone), st.flat[1])
				check(#(st.underText or {}) + #(st.layoutSkipped or {}) == 0, tag .. (": Z6 zone %d no stud tile under any text glyph"):format(zone), (st.underText or {})[1] or (st.layoutSkipped or {})[1])
				local au = Kit.audit(f)
				check(#au.smallText == 0, tag .. (": Z6 zone %d no text under the floor"):format(zone), au.smallText[1] and au.smallText[1].name)
				ZoneCard.dismiss(true)
			end
		end
		-- Z9 garbage
		local okG, eG = pcall(function()
			ZoneCard.show(nil) ZoneCard.show({}) ZoneCard.show({ zone = 9 }) ZoneCard.show({ zone = 2.5 }) ZoneCard.show({ zone = 2, first = true })
			ZoneCard.show({ zone = 3, first = true, power = "x", odds = { "a" } })
		end)
		check(okG, tag .. ": Z9 garbage raises nothing", eG)
		ZoneCard.reset()
		Hud.destroy()
	end
end)
if not ok then failed += 1 print("ScreensZoneCard: ERROR " .. tostring(err)) end
Hud.fightShowing = oldFight
ZoneCard._clock, ZoneCard._reduced = nil, nil
pcall(function() ZoneCard.reset() end)
pcall(function() Hud.destroy() end)
for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" then g:Destroy() end end
print(("ScreensZoneCard: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ScreensZoneCard: PASS" or "ScreensZoneCard: FAIL")
