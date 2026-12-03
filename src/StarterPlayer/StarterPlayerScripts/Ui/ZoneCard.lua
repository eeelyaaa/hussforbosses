--!nonstrict
-- Ui/ZoneCard: what a player sees on entering a zone (M6-ZS, the manager 2026-11-30: "make it smaller thing on the top ... percentages appear in
-- bottom right of screen for anyone interested ... only on first visit"; mockup team/requirements/m6-zone-strip/zone-strip.figcraft). Two
-- information pieces, NO button, no dim, nothing to tap (Active stays false everywhere: taps and the camera go through):
--   ZoneStrip  top centre (in Hud.eventSlot()), a plate-blue studded strip one or two rows tall: the zone icon, the zone name, the hazard (alarm
--              orange tag: hazard icon + its name), "Bosses from X Power" and "You: Y" (outlined text, no box) in the difficulty colour of that zone's Common
--              for the player's Power. Every entry shows it: the first visit (e.first) has the hazard and NEW ZONE! (text) and holds
--              Config.Zones.M5.CARD_FIRST_S; a repeat is ONE line (name, Power line, You tag; a second row only where one line does not fit)
--              and holds CARD_REPEAT_S. It sits under the tutorial's speech plate when that shows, and clears the counters and both slot columns.
--   ZoneOdds   the six tier chips with this zone's odds and the visitors share, on the first visit of each zone ONLY (the server's saved
--              zonesSeen decides e.first and sends the odds only then). It looks for the free spot nearest the bottom right: under the Huss
--              button and left of the jump button, else just above the Huss button, else under the strip; it keeps clear of the counters, the
--              slot columns, the Huss button, the hold bar, the jump and thumbstick zones, the strip and the tutorial plate. Layouts, most
--              readable first: tier word + percent in 3 columns (visitors beside, then below), 2 columns, then colour chips with the percent
--              only (the small phone, where no word layout fits). It holds Config.Zones.M5.ODDS_HOLD_S (longer than the strip).
-- A first entry met while the tutorial holds (Hud.tutorialHolds) is dropped as in M5 (W5-FIX-A P1, friction F5), but its odds are OWED for that
-- zone for the session: the next entry into it shows the panel. Never over a fight plate. One zone at a time (a new zone replaces both pieces).
-- Same-zone entries inside ENTERED_DEBOUNCE_S are ignored (the server debounces too). A big event banner in the slot goes first (up to 6 s).
--   ZoneCard.start(ctx)  ZoneCard.show(entered)  ZoneCard.busy()  ZoneCard.dismiss(now?)  ZoneCard.snapshot()
--   Test seams: ZoneCard._clock (function -> seconds), ZoneCard._reduced (boolean), ZoneCard._tutorialPlate (function -> rect?), ZoneCard.reset().
-- Display only: nothing is sent, nothing is believed from the client. Strings: Names.ui.zoneCard, Names.zones, Names.hazards, Names.tiers.
-- Sound through Kit.emitSound: "zone_card" (in). Motion: Config.UiFun.TOAST (the kit's toast slide, 0.15 s in / 0.12 s out).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Counters = require(script.Parent.Counters)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local Net = require(Shared:WaitForChild("Net"))
local Config = require(Shared:WaitForChild("Config"))
local TestHooks = require(Shared:WaitForChild("TestHooks"))
local Ids = require(Shared:WaitForChild("Ids"))
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names
local MOVE = Config.UiFun.TOAST

local ZoneCard = { AUTO_START = false }

-- design px (874 x 402 frame): layout, not tuning (the times are Config.Zones.M5.CARD_* / ODDS_HOLD_S)
local L = {
	PAD_X = 8, PAD_Y = 5, ICON = 40, ICON_OUT = 10, TEXT_X = 36, GAP = 8, ROW_GAP = 3, TAG_H = 22, EDGE = 8,
	ODDS_PAD = 5, CHIP_GAP = 3, ODDS_EDGE = 6, ODDS_STEP = 4,
	Z_STRIP = 60, Z_ODDS = 45, -- REL-PT-1: the odds panel lives on the HUD root: 45 keeps it under the screens' layer (50), so an open screen covers it
}

local cur = nil -- { e, kind, zone, frame, odds, shownAt, holdS, oddsHoldS, leaving, ... }
local lastAt = {} -- zone -> clock of the last accepted entry
local owedOdds = {} -- zone -> { odds, homeShare }: a first entry dropped for the tutorial; shown at that zone's next entry this session
local token = 0
local stats = { shown = 0, first = 0, repeats = 0, ignored = 0, odds = 0 }

local function clock(): number
	return if ZoneCard._clock then ZoneCard._clock() else os.clock()
end

local function reduced(): boolean
	if ZoneCard._reduced ~= nil then
		return ZoneCard._reduced
	end
	return Kit.reduced()
end

local function cfg(key: string, default: number): number
	local v = Config.Zones and ((Config.Zones.M5 and Config.Zones.M5[key]) or Config.Zones[key])
	return if type(v) == "number" then v else default
end

local function fill(text: string, vals): string
	return Hud.fill(text, vals)
end

local function pctText(n: number): string
	if n >= 10 or n % 1 == 0 then
		return string.format("%d", math.floor(n + 0.5))
	end
	return string.format("%.1f", n)
end

local function myPower(): number
	local parts = Counters.parts()
	return (parts and parts.power) or 0
end

-- the difficulty colour of this zone's Common for the player's Power (text colour on the ink tag)
local function bandColour(power: number): Color3
	local ratio = power / math.max(myPower(), 1)
	local ok, band = pcall(function()
		return Config.Fight.band(ratio).id
	end)
	return (ok and C.band[band]) or C.white
end

local function lazyUi(name: string)
	local ok, m = pcall(function()
		return require(script.Parent[name])
	end)
	return if ok then m else nil
end

local function shownChain(o: Instance?): boolean
	local c: Instance? = o
	while c and not c:IsA("LayerCollector") do
		if c:IsA("GuiObject") and not c.Visible then
			return false
		end
		c = c.Parent
	end
	return c ~= nil and (c :: any).Enabled ~= false
end

-- ---------------------------------------------------------------- rectangles (design px in the HUD root)

local function rectIn(root: GuiObject, o: GuiObject)
	local s = Kit.scale()
	local p, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end

local function overlaps(a, b): boolean
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end

local function shownRect(root, o)
	if typeof(o) == "Instance" and o:IsA("GuiObject") and o.AbsoluteSize.X > 0 and shownChain(o) then
		return rectIn(root, o)
	end
	return nil
end

-- the tutorial's speech plate while it shows (design px; the tutorial's root uses the same scale rule as the HUD)
local function tutorialPlate()
	if ZoneCard._tutorialPlate then
		return ZoneCard._tutorialPlate()
	end
	local T = lazyUi("Tutorial")
	if not T or type(T.snapshot) ~= "function" then
		return nil
	end
	local ok, snap = pcall(T.snapshot)
	return if ok and typeof(snap) == "table" and typeof(snap.plate) == "table" then snap.plate else nil
end

-- everything on screen the two pieces must never cover: { name = rect }
local function keepOuts(root): { [string]: any }
	local out = {}
	local function add(name, o)
		local r = shownRect(root, o)
		if r then
			out[name] = r
		end
	end
	add("counters", Counters.instance())
	for _, nm in ipairs({ "Tiles", "TilesR", "TilesS", "SaveChip" }) do
		add(nm, root:FindFirstChild(nm))
	end
	local HB = lazyUi("HussButton")
	add("huss", HB and HB.instance and HB.instance() or nil)
	local bar = lazyUi("HussBar")
	local parts = bar and bar.parts and bar.parts()
	add("holdBar", parts and parts.root or nil)
	local fp = Hud.fight.parts and Hud.fight.parts()
	add("fight", fp and fp.plate or nil)
	local s = Kit.scale()
	local ko = Kit.keepOut(Vector2.new(root.AbsoluteSize.X / s, root.AbsoluteSize.Y / s))
	out.jump, out.thumb = ko.jump, ko.thumb
	local tp = tutorialPlate()
	if tp then
		out.tutorial = tp
	end
	return out
end
ZoneCard.keepOuts = keepOuts -- the check reads the same list

-- ---------------------------------------------------------------- pieces

local function label(parent, text: string, size: number, p)
	p = p or {}
	local l = Kit.Text(parent, {
		name = p.name or "Text",
		text = text,
		size = size,
		color = p.color or C.white,
		plain = p.plain,
		body = p.body,
		align = p.align or Enum.TextXAlignment.Left,
		position = p.position,
		sizeU = p.sizeU,
	})
	l.ZIndex = p.z or 64
	return l
end

-- a small plate with an optional icon and a word (the hazard, the You tag, RARE RUSH / TITAN). Returns plate, width.
local function mkTag(parent, p)
	local size = p.size or TY.small
	local textW = if p.text and p.text ~= "" then Kit.measure(p.text, size, 1000, p.body).X + 4 else 0
	local h = math.max(p.h or L.TAG_H, if textW > 0 then Kit.measure(p.text, size, 1000, p.body).Y else 0)
	local iconPx = h - 4
	local iconW = if p.icon then iconPx + 2 else 0
	local w = math.ceil(textW + iconW + (if textW > 0 then 14 else 8))
	local plate = Kit.Plate(parent, { name = p.name or "Tag", fill = p.fill, size = UDim2.fromOffset(w, h), textWell = true, outline = U.wellOutlinePx })
	plate.ZIndex = p.z or 63
	local x = 7
	if p.icon then
		local ic = Kit.Icon(plate, p.icon, { name = "Icon", size = iconPx, position = UDim2.fromOffset(4, 2) })
		ic.ZIndex = plate.ZIndex + 1
		x = 4 + iconPx + 2
	end
	if textW > 0 then
		local t = Kit.Text(plate, { name = "Text", text = p.text, size = size, color = p.color or C.white, plain = p.plain, body = p.body, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(x, 0), sizeU = UDim2.new(1, -x - 3, 1, 0) })
		t.ZIndex = plate.ZIndex + 1
	end
	return plate, w, h
end

local function noInput(frame: Instance)
	-- information only: nothing in it takes a tap (a stray Active frame would eat touches on a phone)
	for _, d in ipairs(frame:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.Active = false
		end
	end
	if frame:IsA("GuiObject") then
		frame.Active = false
	end
end

-- ---------------------------------------------------------------- the strip

-- items flow into rows no wider than maxInner; `brk` forces a new row before an item. Returns rows of items, the widest row's width.
local function flow(items, maxInner: number)
	local rows, row, rw, widest = {}, {}, 0, 0
	for _, it in ipairs(items) do
		local need = if #row == 0 then it.w else rw + L.GAP + it.w
		if #row > 0 and (it.brk or need > maxInner) then
			table.insert(rows, { items = row, w = rw })
			widest = math.max(widest, rw)
			row, rw = {}, 0
			need = it.w
		end
		table.insert(row, it)
		rw = need
	end
	if #row > 0 then
		table.insert(rows, { items = row, w = rw })
		widest = math.max(widest, rw)
	end
	return rows, widest
end

local function buildStrip(slot, e, first: boolean, maxW: number)
	local T = N.ui.zoneCard
	local zone = e.zone
	local strip = Kit.Plate(slot, { name = "ZoneStrip", fill = C.plateBlue, size = UDim2.fromOffset(200, 40), anchor = Vector2.new(0.5, 0) })
	strip.ZIndex = L.Z_STRIP
	strip:SetAttribute("Kind", if first then "first" else "repeat")
	local maxInner = math.max(120, maxW - L.TEXT_X - L.PAD_X)
	local items = {}
	-- the zone name (the strip's title)
	local zoneName = N.zones[zone] or ""
	local nameSz = Kit.measure(zoneName, TY.name, 1000)
	table.insert(items, { kind = "name", w = math.min(maxInner, math.ceil(nameSz.X) + 4), h = nameSz.Y })
	if first and N.hazards[zone] then
		local tag, w, h = mkTag(nil, { name = "HazardTag", fill = C.alarmOrange, icon = "hazard", text = N.hazards[zone], color = C.white })
		table.insert(items, { kind = "obj", obj = tag, w = w, h = h })
	end
	local fromText = fill(T.from, { power = Counters.short(e.power or 0) })
	local fromSz = Kit.measure(fromText, TY.small, 1000)
	table.insert(items, { kind = "from", text = fromText, w = math.min(maxInner, math.ceil(fromSz.X) + 4), h = fromSz.Y, brk = first })
	-- M6-ZS-7 (the manager 2026-11-30, "if something is just text it should be transparent"): "You: Y" is outlined text in the difficulty
	-- colour straight on the studded strip (it was an ink tag)
	local youText = fill(T.you, { power = Counters.short(myPower()) })
	local youSz = Kit.measure(youText, TY.small, 1000)
	table.insert(items, { kind = "you", text = youText, w = math.ceil(youSz.X) + 4, h = youSz.Y })
	local rows, widest = flow(items, maxInner)
	local y = L.PAD_Y
	for _, r in ipairs(rows) do
		local rh = 0
		for _, it in ipairs(r.items) do
			rh = math.max(rh, it.h)
		end
		local x = L.TEXT_X
		for _, it in ipairs(r.items) do
			local yy = y + math.floor((rh - it.h) / 2)
			if it.kind == "name" then
				local nm = label(strip, zoneName, TY.name, { name = "ZoneName", position = UDim2.fromOffset(x, yy), sizeU = UDim2.fromOffset(it.w, it.h) })
				nm.TextTruncate = Enum.TextTruncate.AtEnd
				Kit.strongStroke(nm)
			elseif it.kind == "you" then
				label(strip, it.text, TY.small, { name = "YouTag", color = bandColour(e.power or 0), position = UDim2.fromOffset(x, yy), sizeU = UDim2.fromOffset(it.w, it.h) })
			elseif it.kind == "from" then
				local fl = label(strip, it.text, TY.small, { name = "From", position = UDim2.fromOffset(x, yy), sizeU = UDim2.fromOffset(it.w, it.h) })
				fl.TextTruncate = Enum.TextTruncate.AtEnd
			else
				it.obj.Position = UDim2.fromOffset(x, yy)
				it.obj.Parent = strip
				Kit.clearSweep(it.obj)
			end
			x += it.w + L.GAP
		end
		y += rh + L.ROW_GAP
	end
	local W = L.TEXT_X + widest + L.PAD_X
	local H = y - L.ROW_GAP + L.PAD_Y
	strip.Size = UDim2.fromOffset(W, H)
	-- the zone icon, hanging off the left edge (a sticker: never the strip's only way to tell the zone)
	local icon = Kit.cornerIcon(strip, "zone" .. zone, { size = L.ICON, position = UDim2.fromOffset(-L.ICON_OUT, math.floor((H - L.ICON) / 2)), deg = -6, zindex = 66 })
	icon.Name = "ZoneIcon"
	-- the news tags on the top edge, right: NEW ZONE! (first visit), RARE RUSH / TITAN (icon only)
	local tx = W - 4
	if first then
		-- M6-ZS-7: just text, no tag behind it (outlined white, riding the top edge)
		local nz = Kit.measure(T.newZone, TY.small, 1000)
		local rib = label(strip, T.newZone, TY.small, { name = "NewZone", align = Enum.TextXAlignment.Right, position = UDim2.fromOffset(tx, 10), sizeU = UDim2.fromOffset(math.ceil(nz.X) + 4, nz.Y), z = 68 })
		rib.AnchorPoint = Vector2.new(1, 1)
		Kit.tilt(rib, -4)
		tx -= nz.X + 12
	end
	for _, n in ipairs({ { on = e.rush, icon = "rareRush" }, { on = e.titan, icon = "titan" } }) do
		if n.on then
			local tag, w = mkTag(strip, { name = "News_" .. n.icon, fill = C.plateBlue, icon = n.icon, text = "", z = 67 })
			tag.AnchorPoint = Vector2.new(1, 1)
			tag.Position = UDim2.fromOffset(tx, 8)
			tx -= w + 4
		end
	end
	noInput(strip)
	return strip, W, H
end

-- the free span for a piece at rows y0..y1: everything on screen that shares those rows pushes the span in from its side
local function freeSpan(root, ko, y0: number, y1: number)
	local s = Kit.scale()
	local rootW = root.AbsoluteSize.X / s
	local safe = Kit.safeInsets()
	local lo, hi = safe.left + L.EDGE, rootW - safe.right - L.EDGE
	local mid = rootW / 2
	for name, r in pairs(ko) do
		if name ~= "jump" and name ~= "thumb" and name ~= "tutorial" and r.y0 < y1 and r.y1 > y0 then
			if (r.x0 + r.x1) / 2 < mid then
				lo = math.max(lo, r.x1 + L.EDGE)
			else
				hi = math.min(hi, r.x0 - L.EDGE)
			end
		end
	end
	return lo, hi, rootW
end

-- ---------------------------------------------------------------- the odds panel

local LAYOUTS = {
	{ id = "words3beside", words = true, cols = 3, visitors = "beside" },
	{ id = "words3below", words = true, cols = 3, visitors = "below" },
	{ id = "words2below", words = true, cols = 2, visitors = "below" },
	{ id = "pct3beside", words = false, cols = 3, visitors = "beside" },
	{ id = "pct6beside", words = false, cols = 6, visitors = "beside" },
	{ id = "pct3below", words = false, cols = 3, visitors = "below" },
}

-- M7.5: a tier with two creatures (zone 7 tiers 1..4) is still ONE row at the tier's share (never half each: it would read as a rarer boss); the row
-- records both names in its "Pair" attribute ("{a} or {b}", Names.ui.zoneCard.pair) for the checks and the accessibility read. nil for a one-creature tier.
local function pairText(zone: number?, tier: number): string?
	local list = if zone then Ids.tierCreatures(zone, tier) else nil
	if not list or #list < 2 or not N.ui.zoneCard.pair then
		return nil
	end
	return fill(N.ui.zoneCard.pair, { a = N.creatures[list[1]] or "", b = N.creatures[list[2]] or "" })
end
ZoneCard.pairText = pairText

local function buildOdds(parent, odds, homeShare, lay, zone)
	local T = N.ui.zoneCard
	local panel = Kit.Panel(parent, { name = "ZoneOdds", size = UDim2.fromOffset(100, 60) })
	panel.ZIndex = L.Z_ODDS
	panel:SetAttribute("Layout", lay.id)
	local texts, chipW, chipH = {}, 0, U.tierChipH
	for i = 1, 6 do
		local pct = odds[i]
		if type(pct) == "number" then
			texts[i] = if lay.words then string.format("%s %s%%", string.upper(N.tiers[i] or ""), pctText(pct)) else string.format("%s%%", pctText(pct))
			local m = Kit.measure(texts[i], TY.small, 1000)
			chipW = math.max(chipW, math.ceil(m.X) + 2 * U.chipPadX + 6)
			chipH = math.max(chipH, math.ceil(m.Y))
		end
	end
	local cols = lay.cols
	local nRows = math.ceil(6 / cols)
	local gridW = cols * chipW + (cols - 1) * L.CHIP_GAP
	local gridH = nRows * chipH + (nRows - 1) * L.CHIP_GAP
	local P = L.ODDS_PAD
	local gx, gy = P, P
	local W, H = P + gridW + P, P + gridH + P
	local vText = if type(homeShare) == "number" then fill(T.visitors, { n = pctText(math.max(0, 100 - homeShare)) }) else nil
	if vText then
		local one = Kit.measure(vText, TY.small, 1000)
		if lay.visitors == "beside" then
			-- M6-ZS-7: the line is just text, straight on the studded panel (outlined white), wrapped beside the grid (2-3 lines)
			local vw = math.ceil(one.X * 0.55) + 14
			local m = Kit.measure(vText, TY.small, vw - 6)
			local vh = math.max(gridH, m.Y + 4)
			local vl = label(panel, vText, TY.small, { name = "Visitors", position = UDim2.fromOffset(P + 2, P), sizeU = UDim2.fromOffset(vw - 4, vh), z = L.Z_ODDS + 2 })
			vl.TextWrapped = true
			gx = P + vw + 6
			gy = P + math.floor((vh - gridH) / 2)
			W, H = gx + gridW + P, P + vh + P
		else
			local vw = math.max(gridW, math.ceil(one.X) + 12)
			local vh = one.Y
			if vw > gridW then
				-- wrap into the grid's width rather than widen the panel
				vw = gridW
				vh = Kit.measure(vText, TY.small, vw - 6).Y + 2
			end
			local vl = label(panel, vText, TY.small, { name = "Visitors", align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(P, P + gridH + L.CHIP_GAP + 2), sizeU = UDim2.fromOffset(vw, vh), z = L.Z_ODDS + 2 })
			vl.TextWrapped = true
			H = P + gridH + L.CHIP_GAP + 2 + vh + P
		end
	end
	local chips = {}
	for i = 1, 6 do
		if texts[i] then
			local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
			local chip, cl = Kit.Chip(panel, { name = "Odds" .. i, tier = i, text = texts[i], size = TY.small, textColor = C.white, height = chipH })
			chip:SetAttribute("Pair", pairText(zone, i))
			chip.AutomaticSize = Enum.AutomaticSize.None
			chip.Size = UDim2.fromOffset(chipW, chipH)
			chip.Position = UDim2.fromOffset(gx + col * (chipW + L.CHIP_GAP), gy + row * (chipH + L.CHIP_GAP))
			chip.ZIndex = L.Z_ODDS + 1
			cl.AutomaticSize = Enum.AutomaticSize.None
			cl.Size = UDim2.fromScale(1, 1)
			cl.TextXAlignment = Enum.TextXAlignment.Center
			cl.ZIndex = L.Z_ODDS + 2
			Kit.outlineLabel(cl)
			table.insert(chips, chip)
		end
	end
	panel.Size = UDim2.fromOffset(W, H)
	noInput(panel)
	return panel, W, H, chips
end

-- the first free place, nearest the bottom right: returns x0, y0, spot name, or nil
local function findSpot(root, ko, W: number, H: number)
	local s = Kit.scale()
	local rootW, rootH = root.AbsoluteSize.X / s, root.AbsoluteSize.Y / s
	local safe = Kit.safeInsets()
	local left, right = safe.left + L.ODDS_EDGE, rootW - safe.right - L.ODDS_EDGE
	local top, bottom = safe.top, rootH - safe.bottom - L.ODDS_EDGE
	local function fits(r)
		if r.x0 < left - 0.5 or r.x1 > right + 0.5 or r.y0 < top - 0.5 or r.y1 > bottom + 0.5 then
			return false
		end
		for _, k in pairs(ko) do
			if overlaps(r, k) then
				return false
			end
		end
		return true
	end
	local function slide(y0)
		local x1 = right
		while x1 - W >= left - 0.5 do
			local r = { x0 = x1 - W, y0 = y0, x1 = x1, y1 = y0 + H }
			if fits(r) then
				return r
			end
			x1 -= L.ODDS_STEP
		end
		return nil
	end
	local rows = { { "bottomRight", bottom - H } }
	if ko.huss or ko.holdBar then
		-- just above the Huss button and the hold bar beside it
		local top = math.min(ko.huss and ko.huss.y0 or math.huge, ko.holdBar and ko.holdBar.y0 or math.huge)
		table.insert(rows, { "aboveHuss", top - L.ODDS_EDGE - H })
	end
	if ko.strip then
		table.insert(rows, { "underStrip", ko.strip.y1 + L.ODDS_EDGE })
	end
	for _, row in ipairs(rows) do
		local r = slide(row[2])
		if r then
			return r, row[1]
		end
	end
	return nil
end

-- ---------------------------------------------------------------- show / leave

local function destroyCur()
	if cur then
		if cur.frame then
			cur.frame:Destroy()
		end
		if cur.odds then
			cur.odds:Destroy()
		end
	end
	cur = nil
end

function ZoneCard.busy(): boolean
	return cur ~= nil
end

local function leave(c, which: string, now: boolean?)
	local f = if which == "odds" then c.odds else c.frame
	if not f or c["gone_" .. which] then
		return
	end
	c["gone_" .. which] = true
	local function gone()
		f:Destroy()
		if which == "odds" then
			c.odds = nil
		else
			c.frame = nil
		end
		if cur == c and c.frame == nil and c.odds == nil then
			cur = nil
		end
	end
	if now or reduced() or not f.Parent then
		gone()
		return
	end
	local p = f.Position
	local to = if which == "odds" then p + UDim2.fromOffset(0, MOVE.IN_PX) else UDim2.new(p.X.Scale, p.X.Offset, 0, -(f.AbsoluteSize.Y / Kit.scale()) - 24)
	Kit.tween(f, { Position = to }, MOVE.OUT_T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(MOVE.OUT_T + 0.02, gone)
end

-- both pieces leave (the strip up, the panel down); now = at once
function ZoneCard.dismiss(now: boolean?)
	local c = cur
	if not c then
		return
	end
	c.leaving = true
	leave(c, "strip", now)
	leave(c, "odds", now)
	if now then
		cur = nil
	end
end

local function eventStageUp(): boolean
	local EB = lazyUi("EventBanner")
	if not EB or type(EB.snapshot) ~= "function" then
		return false
	end
	local ok2, snap = pcall(EB.snapshot)
	return ok2 and typeof(snap) == "table" and snap.stage ~= nil
end

-- e = the Zones.Entered payload { zone, first, power, odds?, homeShare?, rush?, titan? }
function ZoneCard.show(e)
	if typeof(e) ~= "table" or type(e.zone) ~= "number" or not Config.Zones.isLive(e.zone) then
		stats.ignored += 1
		return false
	end
	if e.power ~= nil and type(e.power) ~= "number" then
		e.power = nil
	end
	if e.homeShare ~= nil and type(e.homeShare) ~= "number" then
		e.homeShare = nil
	end
	if e.odds ~= nil and type(e.odds) ~= "table" then
		e.odds = nil
	elseif type(e.odds) == "table" then
		for k, v in pairs(e.odds) do
			if type(v) ~= "number" then
				e.odds[k] = nil
			end
		end
	end
	local slot = Hud.eventSlot()
	local root = Hud.root()
	if not slot or not slot.Parent or not root or root.AbsoluteSize.X <= 0 then
		stats.ignored += 1
		return false
	end
	if Hud.fightShowing() then
		stats.ignored += 1 -- never over the fight plate
		return false
	end
	if Hud.tutorialHolds() then
		-- TUT-FIX-2 / W5-FIX-A P1 (friction F5): nothing new over the tutorial. The odds of a first entry are owed to this zone's next entry.
		if e.first == true and type(e.odds) == "table" then
			owedOdds[e.zone] = { odds = table.clone(e.odds), homeShare = e.homeShare }
		end
		stats.droppedForTutorial = (stats.droppedForTutorial or 0) + 1
		return false
	end
	if not e._waited and eventStageUp() then
		task.spawn(function()
			for _ = 1, 24 do
				task.wait(0.25)
				if not eventStageUp() then
					break
				end
			end
			e._waited = true
			ZoneCard.show(e)
		end)
		return true
	end
	local now = clock()
	local last = lastAt[e.zone]
	if last and now - last < cfg("ENTERED_DEBOUNCE_S", 20) then
		stats.ignored += 1
		return false
	end
	lastAt[e.zone] = now
	destroyCur() -- one zone at a time
	local first = e.first == true
	-- the odds: the first visit's (sent by the server only then), or owed from a first visit the tutorial held back
	local odds, homeShare = nil, nil
	if first and type(e.odds) == "table" then
		odds, homeShare = e.odds, e.homeShare
	elseif owedOdds[e.zone] then
		odds, homeShare = owedOdds[e.zone].odds, owedOdds[e.zone].homeShare
	end
	owedOdds[e.zone] = nil
	-- the strip: under the tutorial plate if it shows, inside the free span between the counters and the right column
	local s = Kit.scale()
	local slotY = (slot.AbsolutePosition.Y - root.AbsolutePosition.Y) / s
	local ko = keepOuts(root)
	local y0 = slotY
	if ko.tutorial and ko.tutorial.y1 > slotY then
		y0 = ko.tutorial.y1 + 6
	end
	local guessH = if first then 64 else 40
	local lo, hi, rootW = freeSpan(root, ko, y0, y0 + guessH)
	local strip, W, H = buildStrip(slot, e, first, hi - lo)
	lo, hi = freeSpan(root, ko, y0, y0 + H)
	local x0 = math.clamp(rootW / 2 - W / 2, lo, math.max(lo, hi - W))
	local dx = x0 + W / 2 - rootW / 2
	local rest = UDim2.new(0.5, dx, 0, y0 - slotY)
	strip.Position = rest
	local c = { e = e, kind = if first then "first" else "repeat", zone = e.zone, frame = strip, shownAt = now, realAt = os.clock(), leaving = false, chips = 0, rest = rest }
	c.holdS = if first then cfg("CARD_FIRST_S", 4) else cfg("CARD_REPEAT_S", 2)
	cur = c
	stats.shown += 1
	if first then
		stats.first += 1
	else
		stats.repeats += 1
	end
	-- the odds panel, nearest the bottom right
	local oddsIn = nil
	if odds then
		ko.strip = rectIn(root, strip)
		ko.tutorial = nil -- the plate only matters at the top; it is kept in the list for the strip
		local tp = tutorialPlate()
		if tp then
			ko.tutorial = tp
		end
		for _, lay in ipairs(LAYOUTS) do
			local panel, pw, ph, chips = buildOdds(root, odds, homeShare, lay, e.zone)
			local r, spot = findSpot(root, ko, pw, ph)
			if r then
				panel.Position = UDim2.fromOffset(r.x0, r.y0)
				panel:SetAttribute("Spot", spot)
				c.odds, c.oddsLayout, c.oddsSpot, c.chips = panel, lay.id, spot, #chips
				c.oddsHoldS = cfg("ODDS_HOLD_S", 6)
				oddsIn = { panel = panel, rest = panel.Position, chips = chips }
				stats.odds += 1
				break
			end
			panel:Destroy()
		end
		if not c.odds then
			c.oddsSkipped = true
			stats.oddsSkipped = (stats.oddsSkipped or 0) + 1
		end
	end
	Kit.emitSound("zone_card", strip)
	if not reduced() then
		strip.Position = UDim2.new(0.5, dx, 0, -(H + 24) - slotY)
		Kit.tween(strip, { Position = rest }, MOVE.IN_T, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		if oddsIn then
			oddsIn.panel.Position = oddsIn.rest + UDim2.fromOffset(0, MOVE.IN_PX)
			Kit.tween(oddsIn.panel, { Position = oddsIn.rest }, MOVE.IN_T, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			Kit.stagger(oddsIn.chips, nil, nil, MOVE.IN_T)
		end
	end
	token += 1
	local mine = token
	c.token = mine
	task.delay(c.holdS, function()
		if cur == c and c.token == mine then
			leave(c, "strip")
		end
	end)
	if c.odds then
		task.delay(c.oddsHoldS, function()
			if cur == c and c.token == mine then
				leave(c, "odds")
			end
		end)
	end
	return true
end

-- each 0.2 s: a strip that the tutorial plate came down over steps below it; a fight plate sends both pieces away
function ZoneCard._poll()
	local c = cur
	if not c then
		return
	end
	if Hud.fightShowing() then
		ZoneCard.dismiss(true)
		return
	end
	local root = Hud.root()
	-- the Huss button (or its hold bar) came up under the odds panel: move it to the next free spot, or let it go now
	if c.odds and c.odds.Parent and root and not c.gone_odds and (reduced() or os.clock() - (c.realAt or 0) > MOVE.IN_T + 0.1) then
		local ko = keepOuts(root)
		if c.frame and c.frame.Parent then
			ko.strip = rectIn(root, c.frame)
		end
		local r = rectIn(root, c.odds)
		local hit = false
		for _, k in pairs(ko) do
			if overlaps(r, k) then
				hit = true
				break
			end
		end
		if hit then
			local nr, spot = findSpot(root, ko, r.x1 - r.x0, r.y1 - r.y0)
			if nr then
				c.odds.Position = UDim2.fromOffset(nr.x0, nr.y0)
				c.odds:SetAttribute("Spot", spot)
				c.oddsSpot = spot
			else
				leave(c, "odds", true)
			end
		end
	end
	if c.frame and c.frame.Parent and root and not c.gone_strip then
		local tp = tutorialPlate()
		if tp and overlaps(rectIn(root, c.frame), tp) then
			local slot = c.frame.Parent :: GuiObject
			local slotY = (slot.AbsolutePosition.Y - root.AbsolutePosition.Y) / Kit.scale()
			c.rest = UDim2.new(0.5, c.rest.X.Offset, 0, tp.y1 + 6 - slotY)
			c.frame.Position = c.rest
		end
	end
end

function ZoneCard.snapshot()
	local c = cur
	return {
		owed = next(owedOdds) ~= nil,
		owedZones = (function()
			local z = {}
			for k in pairs(owedOdds) do
				table.insert(z, k)
			end
			table.sort(z)
			return z
		end)(),
		busy = c ~= nil,
		kind = c and c.kind,
		zone = c and c.zone,
		holdS = c and c.holdS,
		oddsHoldS = c and c.oddsHoldS,
		chips = c and c.chips,
		frame = c and c.frame,
		odds = c and c.odds,
		oddsLayout = c and c.oddsLayout,
		oddsSpot = c and c.oddsSpot,
		oddsSkipped = c and c.oddsSkipped == true,
		shown = stats.shown,
		dropped = stats.droppedForTutorial or 0,
		ignored = stats.ignored or 0,
		first = stats.first,
		repeats = stats.repeats,
		oddsShown = stats.odds,
	}
end

-- test seam: forget the debounce memory, the owed odds and anything showing
function ZoneCard.reset()
	token += 1
	destroyCur()
	lastAt = {}
	owedOdds = {}
	stats = { shown = 0, first = 0, repeats = 0, ignored = 0, odds = 0 }
end

-- HFB_ZoneCardShow "<zone>[:first|repeat][:rush][:titan]": the pieces from Config as if Zones.Entered came (display only)
local function fromHook(v)
	if type(v) ~= "string" or v == "" then
		return
	end
	local parts = string.split(v, ":")
	local zone = tonumber(parts[1])
	if not zone or not Config.Zones.isLive(zone) then
		return
	end
	local e = { zone = zone, first = true, power = Config.Zones.POWER[string.format("z%d_t1", zone)] or 0 }
	for i = 2, #parts do
		if parts[i] == "repeat" then
			e.first = false
		elseif parts[i] == "rush" then
			e.rush = true
		elseif parts[i] == "titan" then
			e.titan = true
		end
	end
	if e.first then
		local odds = Config.Zones.oddsRow(zone) -- M7.5 (contract 1.1): the switch's rows (zone 7's included while ZONE7 is on)
		if odds then
			e.odds = table.clone(odds)
		end
		local mix = Config.Zones.mixRow(zone)
		e.homeShare = mix and mix[zone] or nil
	end
	lastAt[zone] = nil -- a hook always shows
	ZoneCard.show(e)
end
ZoneCard._fromHook = fromHook

local started = false
function ZoneCard.start(_ctx: any)
	if started then
		return
	end
	started = true
	local acc = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.2 then
			acc = 0
			local ok, err = pcall(ZoneCard._poll)
			if not ok then
				warn("[HFB] ZoneCard poll: " .. tostring(err))
			end
		end
	end)
	task.spawn(function()
		local ok, remote = pcall(Net.get, "Zones", "Entered")
		if ok and remote then
			remote.OnClientEvent:Connect(function(e)
				if typeof(e) == "table" then
					ZoneCard.show(e)
				end
			end)
		end
	end)
	pcall(function()
		TestHooks.onSet("ZoneCardShow", function(v)
			fromHook(v)
			if v ~= nil then
				workspace:SetAttribute("HFB_ZoneCardShow", nil) -- read once and cleared
			end
		end)
	end)
end

return ZoneCard
