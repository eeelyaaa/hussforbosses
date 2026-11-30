--!nonstrict
-- Ui/ZoneCard: the zone entry pop-up (G5; m5-design.md section 7, m5-fun-ui.md 3.8). Shows Zones.Entered, which the server sends on
-- the INWARD crossing of a gate only (not carrying, not fighting, 20 s debounce): this module never looks at the player's position, so
-- there is no card on the way out. A second line of defence: the same zone twice inside Config.Zones.ENTERED_DEBOUNCE_S is ignored here too.
--   first time in the zone (e.first): the card, Config.Zones.CARD_FIRST_S (4 s): NEW ZONE! ribbon, "ZONE n", the zone name, a white well with
--     "Bosses from X Power" + "You: Y" (an ink tag in the difficulty colour of that zone's Common for the player's Power) + the hazard, six
--     tier chips with the live odds ("RARE 12%"), the visitors share, RARE RUSH / TITAN tags.
--   repeat (not e.first): a compact banner, CARD_REPEAT_S (2 s): zone badge, name, "Bosses from X Power", the You tag.
-- It lives in Hud.eventSlot() (top centre, never over the Huss button, the hold bar or the fight overlay: it does not show while a fight plate
-- is up). One at a time (a new zone replaces the one showing); Ui/EventBanner waits while ZoneCard.busy().
--   ZoneCard.start(ctx)  ZoneCard.show(entered)  ZoneCard.busy()  ZoneCard.dismiss(now?)  ZoneCard.snapshot()
--   Test seams: ZoneCard._clock (function -> seconds), ZoneCard._reduced (boolean), ZoneCard.reset().
-- Display only: nothing is sent, nothing is believed from the client. Strings: Names.ui.zoneCard, Names.zones, Names.hazards, Names.tiers.
-- Sounds through Kit.emitSound: "zone_card" (in), "close" (the repeat banner out).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Counters = require(script.Parent.Counters)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local Net = require(Shared:WaitForChild("Net"))
local Config = require(Shared:WaitForChild("Config"))
local TestHooks = require(Shared:WaitForChild("TestHooks"))
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local ZoneCard = { AUTO_START = false }

-- design px (874 x 402 frame). Layout of the card, not tuning: the times are Config.Zones.CARD_*.
local L = {
	FIRST_W = 350, REPEAT_W = 290, REPEAT_H = 42, -- M6 UI-0 (N13, "a bit smaller"): was 440 x ~185-230 and 340 x 46; the card is about 72% of its old area
	OFF_Y = -190, -- off-screen rest above the slot (the spec's -170, plus the tallest card's overhang)
	IN_FIRST_T = 0.22, IN_REPEAT_T = 0.15, OUT_T = 0.15,
	ICON_FIRST = 76, ICON_REPEAT = 32, SLAM_AT = 0.10,
	CHIP_W = 106, CHIP_GAP = 3, CHIP_COLS = 3, CHIP_STAGGER = 0.04,
	ROW_H = 22, TAG_H = 22, TOP = 20, WELL_Y = 48,
}

local cur = nil -- { kind, zone, frame, token, shownAt, holdS, tapAfter, dx }
local lastAt = {} -- zone -> clock of the last accepted entry
local token = 0
local stats = { shown = 0, first = 0, repeats = 0, ignored = 0 }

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
	-- M5 G2: the card's numbers live in Config.Zones.M5 (C-1's block), not at the top level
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

-- the difficulty colour of this zone's Common for the player's Power (text colours only; they sit on an ink tag)
local function bandColour(power: number): Color3
	local ratio = power / math.max(myPower(), 1)
	local ok, band = pcall(function()
		return Config.Fight.band(ratio).id
	end)
	return (ok and C.band[band]) or C.white
end

-- ---------------------------------------------------------------- placement (the same rule as the event banner)

local function rootInfo()
	local root = Hud.root()
	if not root or root.AbsoluteSize.X <= 0 then
		return nil
	end
	return root, Kit.scale()
end

-- dx (design px from the centre) so a card of width w clears the counters (and the slot stack when tall) on the left and the screen edge
local function placeDx(w: number, tall: boolean): number
	local root, s = rootInfo()
	if not root then
		return 0
	end
	local rootW = root.AbsoluteSize.X / s
	local left = 0
	local function reach(inst)
		if inst and inst:IsA("GuiObject") and inst.Visible and inst.AbsoluteSize.X > 0 then
			left = math.max(left, (inst.AbsolutePosition.X - root.AbsolutePosition.X + inst.AbsoluteSize.X) / s)
		end
	end
	reach(Counters.instance())
	if tall and not Hud.fightShowing() then
		reach(root:FindFirstChild("Tiles"))
	end
	local lo, hi = left + 8, rootW - 8
	if tall and not Hud.fightShowing() then
		-- M6 UI-0: the right column of slots (and the Sell slot beside it) is a keep-out on the right as well
		for _, nm in ipairs({ "TilesR", "TilesS" }) do
			local r = root:FindFirstChild(nm)
			if r and r:IsA("GuiObject") and r.Visible and r.AbsoluteSize.X > 0 then
				hi = math.min(hi, (r.AbsolutePosition.X - root.AbsolutePosition.X) / s - 8)
			end
		end
	end
	local c = rootW / 2
	local x0 = c - w / 2
	if x0 < lo then
		x0 = lo
	end
	if x0 + w > hi then
		x0 = hi - w
	end
	return x0 + w / 2 - c
end

-- ---------------------------------------------------------------- what the card must never cover (FX-2, 2026-11-29)
-- G2 Z7: on phones the first-time card (440 x 205-230 design px) reaches the Huss button and the hold bar, and there is no room beside
-- them. TEAM CALL TUT-FIX/FX-2: while either shows, the first-time card yields: the compact banner (name + Power) now, and the full card
-- is OWED and shown as soon as both are gone (within OWE_S); a full card already up when the button appears steps aside the same way.

local OWE_S = 12 -- seconds an owed first-time card waits for the Huss button / hold bar to go (layout timing, not tuning)

local function lazyUi(name: string)
	local ok, m = pcall(function()
		return require(script.Parent[name])
	end)
	return if ok then m else nil
end

local function shownChain(o: Instance?): boolean
	local cur: Instance? = o
	while cur and not cur:IsA("LayerCollector") do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		cur = cur.Parent
	end
	return cur ~= nil and (cur :: any).Enabled ~= false
end

local function rectIn(root: GuiObject, o: GuiObject, s: number)
	local p, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end

local function overlaps(a, b): boolean
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end

-- the Huss button and the hold bar while they show (design px in the HUD root)
local function blockers(): { any }
	local root = Hud.root()
	local out = {}
	if not root or root.AbsoluteSize.X <= 0 then
		return out
	end
	local s = Kit.scale()
	local HB = lazyUi("HussButton")
	local bar = lazyUi("HussBar")
	local list = { HB and HB.instance and HB.instance() or nil }
	local parts = bar and bar.parts and bar.parts()
	table.insert(list, parts and parts.root or nil)
	for _, o in ipairs(list) do
		if typeof(o) == "Instance" and o:IsA("GuiObject") and o.AbsoluteSize.X > 0 and shownChain(o) then
			table.insert(out, rectIn(root, o, s))
		end
	end
	return out
end

local function coversBlocker(frame: GuiObject): boolean
	local root = Hud.root()
	if not root then
		return false
	end
	local r = rectIn(root, frame, Kit.scale())
	for _, b in ipairs(blockers()) do
		if overlaps(r, b) then
			return true
		end
	end
	return false
end

local owed = nil -- { e, at }: a first-time card that yielded to the Huss button / hold bar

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
	l.ZIndex = p.z or 4
	return l
end

-- a small plate with an optional icon and a word (RARE RUSH, TITAN, the ink "You" tag). Returns plate, width.
local function mkTag(parent, p)
	local textW = if p.text and p.text ~= "" then Kit.measure(p.text, p.size or TY.small, 400, p.body).X + 4 else 0
	local iconW = if p.icon then L.TAG_H + 2 else 0
	local w = math.ceil(textW + iconW + 14)
	local plate = Kit.Plate(parent, { name = p.name or "Tag", fill = p.fill, size = UDim2.fromOffset(w, p.h or L.TAG_H), textWell = true, outline = U.wellOutlinePx })
	plate.ZIndex = 5
	local x = 7
	if p.icon then
		local ic = Kit.Icon(plate, p.icon, { name = "Icon", size = (p.h or L.TAG_H) - 4, position = UDim2.fromOffset(4, 2) })
		ic.ZIndex = 6
		x = 4 + (p.h or L.TAG_H) - 4 + 2
	end
	if textW > 0 then
		local t = Kit.Text(plate, { name = "Text", text = p.text, size = p.size or TY.small, color = p.color or C.white, plain = p.plain, body = p.body, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(x, 0), sizeU = UDim2.new(1, -x - 4, 1, 0) })
		t.ZIndex = 6
		if not p.plain then
			Kit.outlineLabel(t)
		end
	end
	return plate, w
end

local function youTag(parent, entered)
	local txt = fill(N.ui.zoneCard.you, { power = Counters.short(myPower()) })
	-- the tag is ink; its text is the difficulty colour of the zone's Common for the player (ink outline would vanish on ink)
	local plate, w = mkTag(parent, { name = "YouTag", fill = C.ink, text = txt, color = bandColour(entered.power or 0), plain = true })
	return plate, w
end

local function destroyCard()
	if cur and cur.frame then
		cur.frame:Destroy()
	end
	cur = nil
end

function ZoneCard.busy(): boolean
	return cur ~= nil
end

-- leaves: up and out (0.15 s Quad In); a tap after CARD_TAP_AFTER_S does the same. now = at once.
function ZoneCard.dismiss(now: boolean?)
	local c = cur
	if not c or c.leaving then
		return
	end
	c.leaving = true
	local function gone()
		if cur == c then
			destroyCard()
		end
	end
	if c.kind == "repeat" then
		Kit.emitSound("close", c.frame)
	end
	if now or reduced() or not c.frame.Parent then
		gone()
		return
	end
	Kit.tween(c.frame, { Position = UDim2.new(0.5, c.dx, 0, L.OFF_Y) }, L.OUT_T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(L.OUT_T + 0.02, gone)
end

local function arm(c, holdS: number)
	token += 1
	local mine = token
	c.token = mine
	task.delay(holdS, function()
		if cur == c and c.token == mine then
			ZoneCard.dismiss()
		end
	end)
end

local function addTap(c)
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.AutoButtonColor = false
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = 30
	tap.Parent = c.frame
	tap.Activated:Connect(function()
		if cur == c and clock() - c.shownAt >= c.tapAfter then
			ZoneCard.dismiss()
		end
	end)
end

-- ---------------------------------------------------------------- the first-time card

local function buildFirst(slot, e)
	local T = N.ui.zoneCard
	local W = L.FIRST_W
	local panel = Kit.Panel(slot, { name = "ZoneCard", size = UDim2.fromOffset(W, 120), position = UDim2.new(0.5, 0, 0, L.OFF_Y), anchor = Vector2.new(0.5, 0) })
	panel.ZIndex = 60
	panel:SetAttribute("Kind", "first")
	local zone = e.zone
	-- the badge, overlapping the left and top edges by 12 px, tilted -6
	local badge = Kit.cornerIcon(panel, "zone" .. zone, { size = L.ICON_FIRST, position = UDim2.fromOffset(-12, -12), deg = -6, zindex = 8 })
	-- the ribbon, top right, 8 px outside; RARE RUSH / TITAN tags to its left
	local rib, ribLabel = Kit.Tag(panel, { name = "Ribbon", text = T.newZone, fill = C.plateBlue, size = TY.small })
	rib.AnchorPoint = Vector2.new(1, 0)
	rib.Position = UDim2.new(1, 8, 0, -8)
	rib.ZIndex = 9
	Kit.outlineLabel(ribLabel)
	Kit.tilt(rib, -6)
	local ribW = Kit.measure(T.newZone, TY.small, 300).X + 2 * U.chipPadX + 8
	local news = {}
	if e.rush then
		table.insert(news, { icon = "rareRush", text = T.rush })
	end
	if e.titan then
		table.insert(news, { icon = "titan", text = T.titan })
	end
	local tx = W - ribW - 6
	for _, n in ipairs(news) do
		local tag, w = mkTag(panel, { name = "News_" .. n.icon, fill = C.plateBlue, icon = n.icon, text = if #news == 1 then n.text else "", color = C.white })
		tag.AnchorPoint = Vector2.new(1, 0)
		tag.Position = UDim2.fromOffset(tx, 2)
		tag.ZIndex = 8
		tx -= w + 4
	end
	local x0 = L.ICON_FIRST - 4
	local zl = label(panel, fill(T.zone, { n = zone }), TY.small, { name = "ZoneNo", position = UDim2.fromOffset(x0, 0), sizeU = UDim2.fromOffset(110, 20) }) -- M5 G2: 20 tall (the 640x300 text floor grows 14 px text to ~19)
	Kit.outlineLabel(zl)
	local zoneName = N.zones[zone] or ""
	local nameSize = 22
	if Kit.measure(zoneName, nameSize, 400).X > W - x0 - 20 then
		nameSize = 18
	end
	local nm = label(panel, zoneName, nameSize, { name = "ZoneName", position = UDim2.fromOffset(x0, L.TOP), sizeU = UDim2.fromOffset(W - x0 - 12, 32) })
	Kit.strongStroke(nm)
	-- the well: "Bosses from X Power", the You tag, the hazard: flowed into rows of the well's inner width
	local wellW = W - x0 - 12
	local inner = wellW - 16
	local items = {}
	local fromText = fill(T.from, { power = Counters.short(e.power or 0) })
	table.insert(items, { kind = "text", text = fromText, w = Kit.measure(fromText, TY.small, 400, true).X + 4 })
	local you, youW = youTag(nil, e)
	table.insert(items, { kind = "tag", obj = you, w = youW })
	local hz = N.hazards[zone]
	local hzText = hz and fill(T.watchOut, { hazard = hz }) or nil
	if hzText then
		table.insert(items, { kind = "hazard", text = hzText, w = 24 + Kit.measure(hzText, TY.small, 400, true).X + 4 })
	end
	local rows, rx, ry = 1, 0, 0
	for _, it in ipairs(items) do
		if rx > 0 and rx + it.w > inner then
			rows += 1
			rx, ry = 0, ry + L.ROW_H
		end
		it.x, it.y = rx, ry
		rx += it.w + 8
	end
	local wellH = rows * L.ROW_H + 8
	local well = Kit.Well(panel, { name = "InfoWell", size = UDim2.fromOffset(wellW, wellH), position = UDim2.fromOffset(x0, L.WELL_Y) })
	well.ZIndex = 3
	for _, it in ipairs(items) do
		local px, py = 8 + it.x, 4 + it.y
		if it.kind == "text" then
			label(well, it.text, TY.small, { name = "From", color = C.ink, plain = true, body = true, position = UDim2.fromOffset(px, py), sizeU = UDim2.fromOffset(it.w, L.ROW_H) })
		elseif it.kind == "tag" then
			it.obj.Parent = well
			it.obj.Position = UDim2.fromOffset(px, py + 1)
		else
			local ic = Kit.Icon(well, "hazard", { name = "HazardIcon", size = 20, position = UDim2.fromOffset(px, py + 2) })
			ic.ZIndex = 5
			label(well, it.text, TY.small, { name = "Hazard", color = C.ink, plain = true, body = true, position = UDim2.fromOffset(px + 24, py), sizeU = UDim2.fromOffset(it.w - 24, L.ROW_H) })
		end
	end
	local y = L.WELL_Y + wellH + 6
	-- the six odds chips (two rows of three) and the visitors line
	local chips = {}
	if typeof(e.odds) == "table" and #e.odds >= 1 then
		-- M5 G2: chips as wide as their widest word at the text floor (640x300 grows 14 px text to 20 design px: "UNCOMMON 28%"
		-- was cut at 132); three columns while they fit in the card, else two (one more row)
		local texts, chipW = {}, L.CHIP_W
		for i = 1, 6 do
			local pct = e.odds[i]
			if type(pct) == "number" then
				texts[i] = string.format("%s %s%%", string.upper(N.tiers[i] or ""), pctText(pct))
				chipW = math.max(chipW, math.ceil(Kit.measure(texts[i], TY.small, 400).X) + 2 * U.chipPadX + 6)
			end
		end
		local cols = L.CHIP_COLS
		while cols > 1 and cols * chipW + (cols - 1) * L.CHIP_GAP > W - 16 do
			cols -= 1
		end
		local nRows = math.ceil(6 / cols)
		local cx0 = math.floor((W - (cols * chipW + (cols - 1) * L.CHIP_GAP)) / 2)
		for i = 1, 6 do
			local pct = e.odds[i]
			if type(pct) == "number" then
				local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
				local chip, cl = Kit.Chip(panel, { name = "Odds" .. i, tier = i, text = texts[i], size = TY.small, textColor = C.white })
				chip.AutomaticSize = Enum.AutomaticSize.None
				chip.Size = UDim2.fromOffset(chipW, U.tierChipH)
				cl.AutomaticSize = Enum.AutomaticSize.None
				cl.Size = UDim2.fromScale(1, 1)
				cl.TextXAlignment = Enum.TextXAlignment.Center
				Kit.outlineLabel(cl)
				chip.Position = UDim2.fromOffset(cx0 + col * (chipW + L.CHIP_GAP), y + row * (U.tierChipH + L.CHIP_GAP))
				chip.ZIndex = 5
				table.insert(chips, chip)
			end
		end
		y += nRows * U.tierChipH + (nRows - 1) * L.CHIP_GAP + 6
		if type(e.homeShare) == "number" then
			-- M6-G1 (ScreensZoneCard Z6 at 640 x 300): on the smaller card the chips go two columns and the visitors line ran past a
			-- well only two chips wide; the well takes the line's own width (+ padding), at most the card's inner width, centred
			local vText = fill(T.visitors, { n = pctText(math.max(0, 100 - e.homeShare)) })
			local span = cols * chipW + (cols - 1) * L.CHIP_GAP
			local vwW = math.min(W - 16, math.max(span, math.ceil(Kit.measure(vText, TY.small, 1000).X) + 16))
			local vw = Kit.Well(panel, { name = "VisitorsWell", size = UDim2.fromOffset(vwW, 22), position = UDim2.fromOffset(math.floor((W - vwW) / 2), y) })
			vw.ZIndex = 3
			label(vw, vText, TY.small, { name = "Visitors", color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(4, 0), sizeU = UDim2.new(1, -8, 1, 0) })
			y += 22 + 4
		end
	end
	local H = math.max(y + 6, L.WELL_Y + wellH + 10)
	panel.Size = UDim2.fromOffset(W, H)
	return panel, badge, chips, { holdS = cfg("CARD_FIRST_S", 4), inT = L.IN_FIRST_T }
end

-- ---------------------------------------------------------------- the repeat banner

local function buildRepeat(slot, e)
	local T = N.ui.zoneCard
	local zone = e.zone
	local W = L.REPEAT_W
	local plate = Kit.Plate(slot, { name = "ZoneCard", fill = C.plateBlue, size = UDim2.fromOffset(W, L.REPEAT_H), position = UDim2.new(0.5, 0, 0, L.OFF_Y), anchor = Vector2.new(0.5, 0) })
	plate.ZIndex = 60
	plate:SetAttribute("Kind", "repeat")
	local badge = Kit.Icon(plate, "zone" .. zone, { name = "Badge", size = L.ICON_REPEAT, position = UDim2.fromOffset(-8, 5) })
	badge.ZIndex = 8
	local you, youW = youTag(plate, e)
	you.AnchorPoint = Vector2.new(1, 0)
	you.Position = UDim2.new(1, -8, 0, 4)
	local x0 = 30
	local nm = label(plate, N.zones[zone] or "", 16, { name = "ZoneName", position = UDim2.fromOffset(x0, 2), sizeU = UDim2.fromOffset(W - x0 - youW - 16, 22) })
	nm.TextTruncate = Enum.TextTruncate.AtEnd
	local from = label(plate, fill(T.from, { power = Counters.short(e.power or 0) }), TY.small, { name = "From", position = UDim2.fromOffset(x0, 24), sizeU = UDim2.fromOffset(W - x0 - 8, 18), body = true })
	from.TextTruncate = Enum.TextTruncate.AtEnd
	return plate, badge, {}, { holdS = cfg("CARD_REPEAT_S", 2), inT = L.IN_REPEAT_T }
end

-- ---------------------------------------------------------------- show

local function eventStageUp(): boolean
	local ok, EB = pcall(function()
		return require(script.Parent.EventBanner)
	end)
	if not ok or not EB or type(EB.snapshot) ~= "function" then
		return false
	end
	local ok2, snap = pcall(EB.snapshot)
	return ok2 and typeof(snap) == "table" and snap.stage ~= nil
end

-- e = the Zones.Entered payload { zone, first, power, odds?, homeShare?, rush?, titan? }
function ZoneCard.show(e)
	if typeof(e) ~= "table" or type(e.zone) ~= "number" or e.zone < 1 or e.zone > 6 or e.zone % 1 ~= 0 then
		stats.ignored += 1
		return false
	end
	-- M5 G2 (Z9): a non-number power or a non-table odds is dropped, never drawn (the server always sends numbers)
	if e.power ~= nil and type(e.power) ~= "number" then
		e.power = nil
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
	if not slot or not slot.Parent then
		stats.ignored += 1
		return false
	end
	if Hud.fightShowing() then
		stats.ignored += 1 -- never over the fight plate
		return false
	end
	if not e._afterTutorial and Hud.tutorialHolds() then
		-- TUT-FIX-2: never over the tutorial (its plate shares the top slot). W5-FIX-A P1 (friction #4 / F5): dropped, not replayed
		-- at home: the server wrote zonesSeen at the crossing; the odds reach the player at the next crossing as the repeat banner
		stats.droppedForTutorial = (stats.droppedForTutorial or 0) + 1
		return false
	end
	-- a big event banner showing in the slot goes first (m5-design 7: one at a time); wait up to 6 s for it, then show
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
	if not e._owed and last and now - last < cfg("ENTERED_DEBOUNCE_S", 20) then
		stats.ignored += 1
		return false
	end
	lastAt[e.zone] = now
	if cur then
		destroyCard() -- one at a time: the new zone replaces the old
	end
	if owed and owed.e ~= e and owed.e.zone ~= e.zone then
		owed = nil -- a newer zone: the old owed card is stale
	end
	local first = e.first == true
	local compact = false
	local frame, badge, chips, info
	local dx
	if first then
		frame, badge, chips, info = buildFirst(slot, e)
		dx = placeDx(L.FIRST_W, true)
		frame.Position = UDim2.new(0.5, dx, 0, 0) -- measured at rest
		if coversBlocker(frame) then
			-- FX-2: the Huss button or the hold bar is up: the compact banner now, the full card owed
			frame:Destroy()
			compact = true
			owed = { e = e, at = now }
			stats.owed = (stats.owed or 0) + 1
		elseif e._owed then
			owed = nil
		end
	end
	if not first or compact then
		frame, badge, chips, info = buildRepeat(slot, e)
		if compact then
			frame:SetAttribute("Kind", "firstCompact")
		end
		dx = placeDx(L.REPEAT_W, false)
	end
	cur = { e = e, kind = if compact then "firstCompact" elseif first then "first" else "repeat", zone = e.zone, frame = frame, shownAt = now, holdS = info.holdS, tapAfter = cfg("CARD_TAP_AFTER_S", 0.8), dx = dx, leaving = false, chips = #chips }
	stats.shown += 1
	if first and not compact then
		stats.first += 1
	elseif not first then
		stats.repeats += 1
	end
	first = first and not compact
	local rest = UDim2.new(0.5, dx, 0, 0)
	Kit.emitSound("zone_card", frame)
	if reduced() then
		frame.Position = rest
	else
		frame.Position = UDim2.new(0.5, dx, 0, L.OFF_Y)
		local style = if first then Enum.EasingStyle.Back else Enum.EasingStyle.Quad
		Kit.tween(frame, { Position = rest }, info.inT, style, Enum.EasingDirection.Out)
		local c = cur
		if first then
			task.delay(info.inT, function()
				if cur == c and frame.Parent then
					Kit.shake(frame, 4, 1)
				end
			end)
			task.delay(L.SLAM_AT, function()
				if cur == c and badge.Parent then
					Kit.slam(badge)
				end
			end)
			if #chips > 0 then
				Kit.stagger(chips, L.CHIP_STAGGER, nil, 0.25)
			end
		end
	end
	addTap(cur)
	arm(cur, info.holdS)
	return true
end

-- FX-2: a full card steps aside when the Huss button / hold bar comes up under it; an owed card shows once they are gone (each frame
-- from start(); the check calls it by hand)
function ZoneCard._poll()
	if cur and cur.kind == "first" and not cur.leaving and cur.frame.Parent and coversBlocker(cur.frame) then
		local e = cur.e
		ZoneCard.dismiss(true)
		if e then
			owed = { e = e, at = clock() }
			stats.owed = (stats.owed or 0) + 1
		end
		return
	end
	if owed then
		if clock() - owed.at > OWE_S or Hud.fightShowing() then
			owed = nil
			return
		end
		if (cur == nil or cur.kind == "firstCompact") and #blockers() == 0 then
			local e2 = table.clone(owed.e)
			e2._owed, e2._waited = true, true
			ZoneCard.show(e2)
		end
	end
end

function ZoneCard.snapshot()
	return {
		owed = owed ~= nil,
		owedTotal = stats.owed or 0,
		busy = cur ~= nil,
		kind = cur and cur.kind,
		zone = cur and cur.zone,
		holdS = cur and cur.holdS,
		chips = cur and cur.chips,
		frame = cur and cur.frame,
		shown = stats.shown,
		dropped = stats.droppedForTutorial or 0,
		ignored = stats.ignored or 0,
		first = stats.first,
		repeats = stats.repeats,
		ignored = stats.ignored,
	}
end

-- test seam: forget the debounce memory and any card showing
function ZoneCard.reset()
	token += 1
	destroyCard()
	lastAt = {}
	owed = nil
	stats = { shown = 0, first = 0, repeats = 0, ignored = 0 }
end

-- HFB_ZoneCardShow "<zone>[:first|repeat][:rush][:titan]": the card from Config as if Zones.Entered came (display only)
local function fromHook(v)
	if type(v) ~= "string" or v == "" then
		return
	end
	local parts = string.split(v, ":")
	local zone = tonumber(parts[1])
	if not zone or zone < 1 or zone > 6 then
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
	local odds = Config.Zones.ROLL_ODDS and Config.Zones.ROLL_ODDS[zone]
	if odds then
		e.odds = table.clone(odds)
	end
	local mix = Config.Zones.ZONE_MIX and Config.Zones.ZONE_MIX[zone]
	e.homeShare = mix and mix[zone] or nil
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
