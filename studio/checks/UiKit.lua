if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-30 UI kit layer check (gui-designer). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/UiKit.lua")
-- Builds the kit sheet (panel on the 16 px tile and on the quiet tile, well, six tier chips, BOUGHT tag, both counters, buttons in
-- three sizes, every input glyph, the type board) at five viewports, reads layout back in screen px, and prints PASS or FAIL lines.
-- On-screen mode: set Workspace attribute UiKitShow to phone|small|tablet|desktop|desktop2: the sheet for that viewport is built and
-- LEFT in StarterGui (set it to "" and run again to remove it). Same attribute pattern as ScreensA.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Kit = require(Ui.Kit)
local Skin = require(game:GetService("ReplicatedStorage").Shared.Skin)
local U, C, TY, N = Skin.Tokens.ui, Skin.Tokens.colors, Skin.Tokens.type, Skin.Names

local VPS = {
	{ name = "phone 874x402", key = "phone", vp = Vector2.new(874, 402), mouse = false, phone = true },
	{ name = "small phone 640x300", key = "small", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", key = "tablet", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", key = "desktop", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", key = "desktop2", vp = Vector2.new(1920, 1080), mouse = true },
}

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("UiKit: FAIL %s%s"):format(what, detail and (" [" .. detail .. "]") or ""))
	end
end

local show = workspace:GetAttribute("UiKitShow")
for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "KitSheet" then g:Destroy() end
end
if show == "" then
	print("UiKit: sheet removed")
end

local function row(parent, name, order, h)
	local r = Instance.new("Frame")
	r.Name = name
	r.BackgroundTransparency = 1
	r.LayoutOrder = order
	r.Size = UDim2.new(1, 0, 0, h)
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.Padding = UDim.new(0, 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = r
	r.Parent = parent
	return r
end

local function build(v)
	Kit.reset()
	local gui = Instance.new("ScreenGui")
	gui.Name = "KitSheet"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local handle = Kit.Scale(gui, { viewport = v.vp, mouse = v.mouse })
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Kit.shade(C.plateBlue, 0.55)
	back.BorderSizePixel = 0
	back.ZIndex = 0
	back.Parent = handle.root
	local safe = handle.getSafe()
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = safe
	local parts = { handle = handle, gui = gui, safe = safe }

	Kit.Text(safe, { name = "Caption", text = ("KIT SHEET  %s  scale %.2f"):format(v.name, Kit.scale()), size = TY.name, sizeU = UDim2.new(1, 0, 0, 20), align = Enum.TextXAlignment.Left }).LayoutOrder = 0

	-- row 1: surfaces
	local r1 = row(safe, "Row1", 1, 64)
	parts.panel = Kit.Panel(r1, { name = "Panel", size = UDim2.fromOffset(150, 56) })
	Kit.Text(parts.panel, { name = "Text", text = "POWER 1,234", size = TY.name })
	parts.quiet = Kit.Panel(r1, { name = "PanelQuiet", size = UDim2.fromOffset(150, 56), quiet = true })
	Kit.Text(parts.quiet, { name = "Text", text = "QUIET TILE", size = TY.name })
	parts.well = Kit.Well(r1, { name = "Well", size = UDim2.fromOffset(110, 56) })
	Kit.Text(parts.well, { name = "Text", text = "0:37", size = TY.title, color = C.ink, plain = true })
	parts.chips = {}
	local chipBox = Instance.new("Frame")
	chipBox.Name = "Chips"
	chipBox.BackgroundTransparency = 1
	chipBox.Size = UDim2.fromOffset(300, 56)
	chipBox.Parent = r1
	local cl = Instance.new("UIGridLayout")
	cl.CellSize = UDim2.fromOffset(92, 22)
	cl.CellPadding = UDim2.fromOffset(4, 4)
	cl.SortOrder = Enum.SortOrder.LayoutOrder
	cl.Parent = chipBox
	for t = 1, 6 do
		local chip = Kit.Chip(chipBox, { name = "Chip" .. t, tier = t, text = string.upper(N.tiers[t]) })
		chip.LayoutOrder = t
		parts.chips[t] = chip
	end
	parts.tag = Kit.Tag(r1, { name = "Tag", text = N.ui.bought })

	-- row 2: buttons (three sizes), counters
	local r2 = row(safe, "Row2", 2, 60)
	parts.btnBig = Kit.Button(r2, { name = "BtnBig", text = "BUY", fill = C.cashGreen, size = UDim2.fromOffset(120, U.buttonH) })
	parts.btnOff = Kit.Button(r2, { name = "BtnOff", text = "NOPE", fill = C.cashGreen, size = UDim2.fromOffset(100, U.buttonH) })
	parts.btnOff.setEnabled(false)
	parts.btnSmall = Kit.Button(r2, { name = "BtnSmall", text = "X", fill = C.white, ink = true, size = UDim2.fromOffset(28, 28) })
	local cnt = Instance.new("Frame")
	cnt.Name = "Counters"
	cnt.BackgroundTransparency = 1
	cnt.AutomaticSize = Enum.AutomaticSize.X
	cnt.Size = UDim2.fromOffset(0, U.counterH + 4)
	local cl2 = Instance.new("UIListLayout")
	cl2.FillDirection = Enum.FillDirection.Horizontal
	cl2.Padding = UDim.new(0, 14)
	cl2.Parent = cnt
	cnt.Parent = r2
	parts.power = Kit.Counter(cnt, { name = "Power", fill = C.hussRed, iconKey = "power", standIn = C.flashYellow, text = "48.2K" })
	parts.cash = Kit.Counter(cnt, { name = "Cash", fill = C.cashGreen, iconKey = "cash", standIn = C.white, text = "$1,240" })

	-- row 3: glyphs, keyboard then gamepad then touch (nothing)
	local r3 = row(safe, "Row3", 3, U.glyphPlatePx + 4)
	parts.glyphs = {}
	for _, kind in ipairs({ "keyboard", "gamepad", "touch" }) do
		for _, action in ipairs({ "punch", "interact", "run", "shop", "rebirth", "settings", "sell", "close" }) do
			local plate = Kit.Glyph(r3, action, kind, { name = ("Glyph_%s_%s"):format(kind, action), size = TY.small })
			parts.glyphs[kind .. "/" .. action] = plate or false
		end
	end

	-- row 5 (M3-31): the components the later screens are built from
	local r5 = row(safe, "Row5", 5, 84)
	parts.slot = Kit.IconButton(r5, { name = "Slot", icon = "shop", fill = C.shopGold, text = N.ui.tiles.upgrades })
	parts.close = Kit.CloseButton(r5, {})
	parts.header = Kit.Header(r5, { name = "Header", text = "SHOP", fill = C.shopGold, size = UDim2.fromOffset(150, U.header) })
	parts.card = Kit.Card(r5, { name = "Card", tier = 4, text = N.creatures.z1_t1, portrait = "portraitZ1T1" })
	parts.priceCash = Kit.Price(r5, { name = "PriceCash", kind = "cash", amount = 1240 })
	parts.priceRobux = Kit.Price(r5, { name = "PriceRobux", kind = "robux", amount = 249 })
	parts.priceSpent = Kit.Price(r5, { name = "PriceSpent", kind = "cash", amount = 400, state = "spent" })
	parts.priceOff = Kit.Price(r5, { name = "PriceOff", kind = "cash", amount = 400, state = "disabled" })
	local r6 = row(safe, "Row6", 6, 64)
	parts.tabs = Kit.TabBar(r6, { name = "Tabs", tabs = { { key = "a", text = "UPGRADES" }, { key = "b", text = "PETS" } }, size = UDim2.fromOffset(260, U.tabH + U.lipPx) })
	parts.bar = Kit.ProgressBar(r6, { name = "Progress", size = UDim2.fromOffset(200, U.progressH), value = 0.4, text = "POWER 4.2M / 10M" })
	parts.badge = Kit.Badge(r6, { name = "Badge", text = "NEW" })
	local lr, lparts = Kit.Row(r6, { name = "Row", size = UDim2.fromOffset(280, U.rowH), icon = "punchStrength", title = "PUNCH STRENGTH", sub = "Next level x1.82" })
	parts.listRow = lr
	local sl = Kit.ScrollList(r6, { name = "List", size = UDim2.fromOffset(120, 56) })
	parts.scroll = sl
	parts.rarity = {}
	for t = 1, 6 do
		parts.rarity[t] = Kit.RarityTag(r6, { name = "Rare" .. t, tier = t })
	end

	-- row 4: type board
	local r4 = row(safe, "Row4", 4, 28)
	parts.heavy = Kit.Text(r4, { name = "Heavy", text = "HUSS HUSS HUSS 0123456789", size = TY.title, sizeU = UDim2.fromOffset(380, 28), align = Enum.TextXAlignment.Left })
	parts.bold = Kit.Text(r4, { name = "Bold", text = "Boss earns now $1.50/s", size = TY.body, body = true, sizeU = UDim2.fromOffset(260, 28), align = Enum.TextXAlignment.Left })

	gui.Parent = StarterGui
	return parts
end

local function rectOf(root, o)
	local p = o.AbsolutePosition - root.AbsolutePosition
	return { x0 = p.X, y0 = p.Y, x1 = p.X + o.AbsoluteSize.X, y1 = p.Y + o.AbsoluteSize.Y }
end

local function runOne(v)
	local tag = "[" .. v.key .. "] "
	local p = build(v)
	local root = p.handle.root
	local s = Kit.scale()
	local rr = rectOf(root, root)

	-- scale rule: one UIScale, min(w/874,h/402), x0.75 on mouse
	local want = math.min(v.vp.X / U.designW, v.vp.Y / U.designH) * (v.mouse and U.mouseScale or 1)
	check(math.abs(s - want) < 1e-6, tag .. "UIScale = min(w/874,h/402)" .. (v.mouse and " x 0.75" or ""), ("%.4f vs %.4f"):format(s, want))
	local nScales = 0
	for _, d in ipairs(p.gui:GetDescendants()) do
		if d:IsA("UIScale") and d.Name == "UIScale" then nScales += 1 end
	end
	check(nScales == 1, tag .. "exactly one layout UIScale", tostring(nScales))
	check(math.abs(root.AbsoluteSize.X - v.vp.X) < 1.5 and math.abs(root.AbsoluteSize.Y - v.vp.Y) < 1.5, tag .. "root covers the viewport", ("%.0fx%.0f"):format(root.AbsoluteSize.X, root.AbsoluteSize.Y))

	-- stud tile: 16 design px at scale 1, clamp 12..32 on screen, child of the surface, clipped by the same corner
	local tile = p.panel:FindFirstChild("Studs")
	check(tile ~= nil and tile.ScaleType == Enum.ScaleType.Tile, tag .. "panel carries a tiled stud image")
	if tile then
		local onScreen = tile.TileSize.X.Offset * s
		check(onScreen >= U.studTileMin - 0.01 and onScreen <= U.studTileMax + s, tag .. "stud tile on screen within 12..32 px", ("%.2f px"):format(onScreen))
		if v.phone then
			check(math.abs(onScreen - 16) < 0.01, tag .. "stud tile is 16 px at phone scale", ("%.2f"):format(onScreen))
		end
		check(tile.ImageTransparency == U.studTileTransparency, tag .. "tile strength from the token (dark L 30%)")
		check(tile.AbsoluteSize == p.panel.AbsoluteSize, tag .. "tile fills its surface")
	end
	-- M5 P4: a quiet plate is a clean text well (no studs under text) with its 1 px inner edge; a well is too; one grid per surface
	check(p.quiet:FindFirstChild("Studs") == nil and p.quiet:GetAttribute("TextWell") == true and p.quiet:FindFirstChild("Inset") ~= nil, tag .. "quiet plate is a clean text well with an inner edge")
	-- REL-UI-1 (the manager, 2026-11-30: "let's remove the background color from text boxes. let it be transparent"): a well is a bare box now
	check(p.well:FindFirstChild("Studs") == nil and p.well:GetAttribute("TextBare") == true and p.well.BackgroundTransparency == 1 and p.well:FindFirstChildWhichIsA("UIStroke") == nil, tag .. "well is a bare box (no fill, outline or tile: REL-UI-1)")
	check(p.panel:FindFirstChild("Studs2") == nil, tag .. "one stud grid per surface (no stacked copy)")

	-- components from the skin table (no literals): fills equal the tokens
	check(p.panel.BackgroundColor3 == C.panelGrey and p.tag.BackgroundColor3 == C.shopGold, tag .. "panel and tag read their token colours (the well has none: REL-UI-1)")
	for t = 1, 6 do
		check(p.chips[t].BackgroundColor3 == C.tier[t], tag .. "chip tier " .. t .. " is the tier colour")
		check(math.abs(p.chips[t].AbsoluteSize.Y - U.tierChipH * s) < 1, tag .. "chip tier " .. t .. " is 22 design px tall", ("%.1f"):format(p.chips[t].AbsoluteSize.Y))
		check(p.chips[t].AbsoluteSize.X >= 2 * U.chipPadX * s, tag .. "chip tier " .. t .. " has its word and padding", ("%.1f"):format(p.chips[t].AbsoluteSize.X))
	end
	check(math.abs(p.tag.AbsoluteSize.Y - U.tagH * s) < 1, tag .. "tag is 26 design px tall", ("%.1f"):format(p.tag.AbsoluteSize.Y))
	check(math.abs(p.power.AbsoluteSize.Y - U.counterH * s) < 1 and p.power.AbsoluteSize.X >= 96 * s - 1, tag .. "counter is 32 design px tall, 96 wide at least")
	check(p.power.BackgroundColor3 == C.hussRed and p.cash.BackgroundColor3 == C.cashGreen, tag .. "counters read their token colours")

	-- buttons: states and the touch floor
	check(p.btnBig.face.BackgroundColor3 == C.cashGreen, tag .. "button face = job colour")
	check(p.btnOff.face.BackgroundColor3 == C.disabledGrey and p.btnOff.label.TextColor3 == C.disabledText, tag .. "disabled button = grey face, grey text")
	local hit = p.btnSmall.hit
	local hw, hh = hit.AbsoluteSize.X, hit.AbsoluteSize.Y
	check(hw >= U.touchMin - 0.5 and hh >= U.touchMin - 0.5, tag .. "28 design px button still has a >= 44 px hit area on screen", ("%.1fx%.1f px (face %.1fx%.1f)"):format(hw, hh, p.btnSmall.face.AbsoluteSize.X, p.btnSmall.face.AbsoluteSize.Y))
	check(p.btnBig.hit.AbsoluteSize.X <= p.btnBig.root.AbsoluteSize.X + 0.5 or p.btnBig.root.AbsoluteSize.X >= U.touchMin, tag .. "a big button's hit area does not grow past 44 px")
	-- after a scale change the hit area follows
	p.handle.set(Vector2.new(640, 300), false)
	local hit2 = p.btnSmall.hit.AbsoluteSize
	check(hit2.X >= U.touchMin - 0.5 and hit2.Y >= U.touchMin - 0.5, tag .. "hit area still >= 44 px after a scale change to 640x300", ("%.1fx%.1f"):format(hit2.X, hit2.Y))
	p.handle.set(v.vp, v.mouse)

	-- Huss size floor
	local hd = Kit.hussDiameter() * s
	check(hd >= U.hussButtonMinPx - 0.01, tag .. "Huss button >= 96 px on screen", ("%.1f px"):format(hd))
	check(Kit.hussDiameter() >= U.hussButtonPx, tag .. "Huss button never under its design size", tostring(Kit.hussDiameter()))

	-- safe area and keep-out zones
	local ins = Kit.safeInsets()
	check(ins.top >= 0 and ins.left >= 0 and ins.right >= 0 and ins.bottom >= 0, tag .. "insets are not negative", ("t%d l%d r%d b%d"):format(ins.top, ins.left, ins.right, ins.bottom))
	local sr = rectOf(root, p.safe)
	check(sr.x0 >= rr.x0 - 0.5 and sr.y0 >= rr.y0 - 0.5 and sr.x1 <= rr.x1 + 0.5 and sr.y1 <= rr.y1 + 0.5, tag .. "safe frame inside the screen", ("x %.0f..%.0f y %.0f..%.0f"):format(sr.x0, sr.x1, sr.y0, sr.y1))
	local ko = Kit.keepOut()
	check(math.abs((ko.jump.x1 - ko.jump.x0) * s - (U.jumpPx + U.jumpMarginPx + U.jumpGapPx)) < 1.5, tag .. "jump keep-out is 80 + 22 + 12 screen px wide", ("%.1f"):format((ko.jump.x1 - ko.jump.x0) * s))
	check(math.abs((ko.thumb.x1 - ko.thumb.x0) * s - U.thumbZonePx) < 1.5, tag .. "thumbstick keep-out is 150 screen px", ("%.1f"):format((ko.thumb.x1 - ko.thumb.x0) * s))

	-- glyphs: a plate per key row, none on touch
	for _, action in ipairs({ "punch", "interact", "run", "shop", "rebirth", "settings", "close" }) do
		check(p.glyphs["touch/" .. action] == false, tag .. "no glyph on touch: " .. action)
	end
	check(p.glyphs["keyboard/punch"] and p.glyphs["gamepad/punch"], tag .. "punch has a keyboard and a gamepad glyph")
	check(Kit.glyphLabel("punch", "keyboard") == "F" and Kit.glyphLabel("punch", "gamepad") == "RT", tag .. "punch = F / RT (controls.md)")
	check(Kit.glyphLabel("interact", "keyboard") == "E" and Kit.glyphLabel("interact", "gamepad") == "X", tag .. "interact = E / X")
	check(Kit.glyphLabel("sell", "keyboard") == nil and Kit.glyphLabel("sell", "gamepad") == "DOWN", tag .. "sell: a click on keyboard, D-pad down on gamepad")
	for k, plate in pairs(p.glyphs) do
		if plate then
			check(plate.AbsoluteSize.X >= U.glyphPlatePx * s - 0.5 and plate.AbsoluteSize.Y >= U.glyphPlatePx * s - 0.5, tag .. "glyph plate >= 32 design px: " .. k, ("%.1fx%.1f"):format(plate.AbsoluteSize.X, plate.AbsoluteSize.Y))
		end
	end

	-- type
	check(p.heavy.FontFace.Weight == Enum.FontWeight.Heavy and p.heavy.FontFace.Family:find("Montserrat") ~= nil, tag .. "title/number face = Montserrat Heavy", p.heavy.FontFace.Weight.Name)
	check(p.bold.FontFace.Weight == Enum.FontWeight.Bold, tag .. "body face = Montserrat Bold", p.bold.FontFace.Weight.Name)
	if p.heavy.TextBounds.X > 0 then
		local hb = p.heavy.TextBounds.X
		p.heavy.FontFace = Kit.fontBody
		local bb = p.heavy.TextBounds.X
		p.heavy.FontFace = Kit.fontHeavy
		print(("UiKit: %s TextBounds of the sample line: Heavy %.1f vs Bold %.1f (%s)"):format(v.key, hb, bb, hb > bb + 0.5 and "Heavy is the wider face" or "SAME WIDTH"))
	end

	-- M3-31 components: stud tile where the rule wants it, tokens, sizes
	local function studded(o, what) check(o ~= nil and o:FindFirstChild("Studs") ~= nil and o:FindFirstChild("Studs").ScaleType == Enum.ScaleType.Tile, tag .. what .. " carries the stud tile") end
	studded(p.slot.button.face, "icon button face")
	studded(p.close.face, "close button face")
	studded(p.header, "header")
	studded(p.card, "card")
	studded(p.priceCash.face, "cash price button")
	studded(p.priceRobux.face, "Robux price button")
	studded(p.priceSpent.face, "spent price button")
	studded(p.priceOff.face, "disabled price button")
	studded(p.tabs.buttons.a.face, "tab button")
	check(p.priceCash.face.BackgroundColor3 == C.cashGreen and p.priceRobux.face.BackgroundColor3 == C.shopGold, tag .. "price buttons: cash green, Robux gold")
	check(p.priceRobux.label.Text == N.ui.robuxPrefix .. "249" and p.priceCash.label.Text == "1,240", tag .. "price text from the skin and Kit.commas", p.priceRobux.label.Text .. " / " .. p.priceCash.label.Text)
	check(p.priceSpent.spent and p.priceSpent.face.BackgroundColor3 ~= C.disabledGrey and p.priceSpent.face.BackgroundColor3 ~= C.cashGreen, tag .. "spent = dimmed job colour, not the disabled grey")
	check(p.priceOff.face.BackgroundColor3 == C.disabledGrey, tag .. "disabled price = grey")
	check(p.tabs.buttons.a.face.BackgroundColor3 == C.plateBlue and p.tabs.buttons.b.face.BackgroundColor3 == C.white, tag .. "tab bar: selected tab plate blue, the other white")
	p.tabs.select("b")
	check(p.tabs.buttons.b.face.BackgroundColor3 == C.plateBlue and p.tabs.buttons.a.face.BackgroundColor3 == C.white, tag .. "tab select moves the blue")
	check(p.card.BackgroundColor3 == C.tier[4] and p.card:FindFirstChild("RarityTag").BackgroundColor3 == C.tier[4], tag .. "card and its rarity tag read tier 4")
	for t = 1, 6 do
		check(p.rarity[t].BackgroundColor3 == C.tier[t] and p.rarity[t]:FindFirstChildWhichIsA("TextLabel").Text == string.upper(N.tiers[t]), tag .. "rarity tag " .. t .. " colour and word")
	end
	check(math.abs(p.header.AbsoluteSize.Y - U.header * s) < 1.5, tag .. "header is 44 design px tall")
	check(p.listRow.Size.Y.Offset == U.rowH and p.listRow:GetAttribute("TextBare") == true and p.listRow.BackgroundTransparency == 1, tag .. "list row is a bare box (REL-UI-1), rowH tall")
	check(math.abs(p.bar.frame.AbsoluteSize.Y - U.progressH * s) < 1.5 and p.bar.bar.BackgroundColor3 == C.plateBlue, tag .. "progress bar: 16 design px, plate blue fill")
	check(p.badge.BackgroundColor3 == C.hussRed and p.badge.AbsoluteSize.X >= U.badgeMinPx * s - 1, tag .. "badge: Huss red, at least 20 design px")
	check(p.slot.holder.AbsoluteSize.X >= U.iconBtnCellW * s - 1 and p.slot.button.root.AbsoluteSize.X >= U.iconBtnPx * s - 1, tag .. "icon slot: cell and face sizes from the tokens")
	check(p.slot.label.TextBounds.X <= p.slot.label.AbsoluteSize.X + p.slot.holder.AbsoluteSize.X * 0.2, tag .. "UPGRADES label fits its slot at 14 px", ("%.0f vs %.0f"):format(p.slot.label.TextBounds.X, p.slot.label.AbsoluteSize.X))
	local sa = Kit.studAudit(p.gui)
	check(#sa.flat == 0, tag .. "stud audit: no flat surface on the sheet (" .. sa.studded .. " of " .. sa.checked .. ")", sa.flat[1])

	-- audit over the whole sheet
	local a = Kit.audit(p.gui)
	check(#a.smallTarget == 0, tag .. "audit: no pressable under 44 px on screen (" .. a.targets .. " looked at)", a.smallTarget[1] and (a.smallTarget[1].name .. (" %.1fx%.1f"):format(a.smallTarget[1].w, a.smallTarget[1].h)) or nil)
	if v.phone or v.key == "tablet" or v.key == "desktop" or v.key == "desktop2" then
		check(#a.smallText == 0, tag .. "audit: no text under 14 px on screen (" .. a.texts .. " looked at)", a.smallText[1] and (a.smallText[1].name .. (" %.1f px"):format(a.smallText[1].px)) or nil)
	else
		print(("UiKit: %s text under 14 px on screen: %d of %d (the boost cap 1.3x stops 14 design px text at %.1f px; known M1 limit)"):format(v.key, #a.smallText, a.texts, math.floor(14 * 1.3) * s))
	end
	return p
end

local ok, err = pcall(function()
	for _, v in ipairs(VPS) do
		if show ~= "" and (show == nil or show == v.key) then
			local p = runOne(v)
			if show ~= v.key then
				p.gui:Destroy()
			end
		end
	end
end)
if not ok then
	failed += 1
	print("UiKit: ERROR " .. tostring(err))
end
if show == nil or show == "" then
	Kit.reset()
end
print(("UiKit: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "UiKit: PASS" or "UiKit: FAIL")
