--!nonstrict
-- Ui/Shop: the shop SCREEN (brief system 13 and screen 5; ui-kit/05-shop-full-list.png, phone-shop.png), plain function version (M2-20).
-- A view over Controllers/Shop (M2-19): the controller owns the Shop tile, B / D-pad, Shop.Open, quotes, passes, policy, tickets, the prompt
-- guard and every send; this module draws what it reads and calls its Shop.buy. The controller calls open() / close() / isOpen() here.
-- Cards: 4 passes (Auto Punch, Perfect Auto Punch only for owners of Auto Punch, Extra Spots, Starter Pack), the Pets card (opens Ui/Pets; the three
-- passes 2x Power, 2x Cash and Fast Carry are sold there as pets and are not listed twice), 4 cash packs with the exact amount on the button, the bought-cash
-- well, and the Lucky Boss Spin card ("SEE THE ODDS", opens the Spin screen; its section is gone for a player restricted from paid random
-- items). The three spin products are bought on the Spin screen; the three pet passes on the Pets screen: with them the shop reaches all 14 products.
-- Every card, well and button carries the stud tile (manager 2026-11-26; the quiet tile under text, kit board 03). Text, prices and descriptions come from the skin (Names.ui.shop,
-- Names.ui.prices); Config.Shop.PRICES wins over the skin's fallback prices once it exists.
--   Shop.open()  Shop.close()  Shop.isOpen()  Shop.price(key)  Shop.robux(key)  Shop.owned(key)  Shop.refresh()
-- Own listeners (start): Profile.Changed boughtCash (the well), Base.State (the player's plot), the controller's onChange (redraw) and onGrant (a refused purchase gives one toast from Names.ui.reasons). No tile, no key, no remote sent here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Counters = require(script.Parent.Counters)
local Toasts = require(script.Parent.Toasts)
local ScreenFun = require(script.Parent.ScreenFun)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names
local SC = Config.UiScreens.SHOP

local function ctl()
	return require(script.Parent.Parent.Controllers.Shop)
end
local function spinCtl()
	return require(script.Parent.Parent.Controllers.Spin)
end

local Shop = { AUTO_START = true }
local modal, tile = nil, nil
local listeners = {}
local myPlot = nil
local scrollY = 0
local focusKey = nil -- LOCKED-SPOTS: the card Shop.openAt scrolls to
local cardY = {} -- card key -> its top y in the scroll canvas (set by layout)
local curScroll = nil
Shop.grants = 0 -- purchase cards shown (the check reads it)
Shop._fresh = false

-- what only this view reads (the controller keeps everything else)
local own = { boughtCash = 0 }
Shop.own = own


-- 2x Power, 2x Cash and Fast Carry are pets now (m3-feedback-design 4.4, 5.2): their cards live on the Pets screen, behind the Pets card here
local CARDS_PASSES = { "pass_auto_punch", "pass_perfect_auto_punch", "pass_auto_collect", "pass_extra_spots", "pass_starter_pack", "pets_card" }
-- ACP-UI-1: Auto Collect is drawn only while the server's copy of its feature flag is on (Features.client, drawing only; the server decides what is allowed)
local FLAGGED = { pass_auto_collect = "AUTO_COLLECT" }
local function flagOn(flagName: string): boolean
	local ok, on = pcall(function()
		return Config.Features.client(flagName)
	end)
	return ok and on == true
end
function Shop.cardShown(key: string): boolean -- the check reads it
	local f = FLAGGED[key]
	return f == nil or flagOn(f)
end
local CARDS_PACKS = { "product_cash_small", "product_cash_medium", "product_cash_large", "product_cash_huge" }
local CARDS_SPIN = { "spin_card" }

-- structure only: which token colours a card, which icon key it uses (names and pictures are the skin's)
local FILL = {
	product_cash_small = "cashGreen", product_cash_medium = "cashGreen", product_cash_large = "cashGreen", product_cash_huge = "cashGreen",
	spin_card = "shopGold", pets_card = "plateBlue", pass_auto_collect = "cashGreen",
}
local ICON = {
	pass_auto_punch = "autoPunch", pass_perfect_auto_punch = "perfectAutoPunch", pass_auto_collect = "autoCollect",
	pass_2x_power = "power2x", pass_2x_cash = "cash2x", pass_fast_carry = "fastCarry", product_spin_1 = "spin1", product_spin_3 = "spin3", product_spin_10 = "spin10", -- only the purchase card reads these (their cards live on Pets and Spin)
	pass_extra_spots = "extraSpots", pass_starter_pack = "starterPack", product_cash_small = "cashPackSmall",
	product_cash_medium = "cashPackMedium", product_cash_large = "cashPackLarge", product_cash_huge = "cashPackHuge", spin_card = "luckySpin", pets_card = "pets",
}

function Shop.refresh()
	if modal and modal.isOpen() then
		modal.refresh()
	end
end

-- M6-SAVE-FIX (A3): Roblox's price as the server read it (Shop.Prices), else Config.Shop.PRICES, else the skin's
-- Names.ui.prices fallback (a read that failed, or Studio before the read lands).
function Shop.price(key: string): number?
	local okC, live = pcall(function()
		local c = ctl()
		return if type(c.robuxPrice) == "function" then c.robuxPrice(key) else nil
	end)
	if okC and type(live) == "number" then
		return live
	end
	local p = Config.Shop and Config.Shop.PRICES
	local v = p and p[key]
	if type(v) ~= "number" then
		v = N.ui.prices[key]
	end
	return v
end

function Shop.robux(key: string): string
	return Hud.fill(N.ui.shop.robux, { n = Shop.price(key) or "?" })
end

function Shop.owned(key: string): boolean
	local c = ctl()
	if key == "pass_starter_pack" and c.starterPackGiven() then
		return true
	end
	return c.owns(key)
end

function Shop.restricted(): boolean
	return ctl().restricted()
end

function Shop.buy(key: string)
	return ctl().buy(key)
end

-- ---------------------------------------------------------------- the screen

local function isPass(key: string): boolean
	return string.sub(key, 1, 5) == "pass_"
end

local function thH(): number
	return math.max(U.buttonH, Kit.minDesign(U.touchMin))
end

local function designSize(): (number, number)
	local root = Hud.root()
	if root then
		return root.Size.X.Offset, root.Size.Y.Offset
	end
	return U.designW, U.designH
end

local function headerH(): number
	return Hud.headerH() -- REL-UI-5: the modal header's own height (taller on touch)
end

local DESC_H = 66

-- A-2 3.4: the card's icon is 80 px and hangs 8 px over its top; the description well starts under it
local function cardH(): number
	return 8 + SC.ICON + 4 + DESC_H + 6 + thH() + 10
end

-- A card: a big icon hanging off the top, name, description well, one button (or the OWNED tag). Returns the card and its button.
local function card(parent: Instance, key: string, x: number, y: number, w: number, h: number)
	local fillName = FILL[key]
	local f = Kit.Plate(parent, { name = "Card_" .. key, fill = fillName and C[fillName] or C.panelGrey, size = UDim2.fromOffset(w, h), position = UDim2.fromOffset(x, y) })
	f.ZIndex = 3
	local icon = Kit.Icon(f, ICON[key], { name = "Icon", size = SC.ICON, position = UDim2.fromOffset(8, -SC.ICON_OVER), standIn = C.white })
	icon.ZIndex = 6
	Kit.tilt(icon, -4)
	if key == "pass_auto_collect" and Skin.Icons.autoCollectSticker == true then
		-- ACP-UI-2: the stand-in for the icon that is not made yet: the cash icon with an "AUTO" sticker (one flag in Skins/<skin>/Icons.lua removes it)
		local st = ScreenFun.sticker(f, { name = "AutoSticker", text = ScreenFun.word("autoSticker"), fill = C.plateBlue, height = SC.STICKER_H, size = 18, deg = SC.STICKER_DEG, position = UDim2.fromOffset(8 + SC.ICON - 6, SC.ICON - SC.ICON_OVER + 2), anchor = Vector2.new(1, 1) })
		st.ZIndex = 7
		for _, d in ipairs(st:GetDescendants()) do
			if d:IsA("GuiObject") then
				d.ZIndex = 8
			end
		end
	end
	local title = if key == "spin_card" then N.ui.spin.title elseif key == "pets_card" then N.ui.shop.petsTitle else N.products[key]
	local t = Kit.Text(f, { name = "Title", text = string.upper(title), size = TY.name, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(SC.ICON + 16, 6), sizeU = UDim2.new(1, -(SC.ICON + 24), 0, 44) })
	t.TextWrapped = true
	t.ZIndex = 4
	local well = Kit.Bare(f, { name = "DescWell", fill = C.white, size = UDim2.new(1, -16, 0, DESC_H), position = UDim2.fromOffset(8, SC.ICON - SC.ICON_OVER + 4), quiet = true, outline = U.wellOutlinePx })
	well.ZIndex = 4
	local text = N.ui.shop.desc[key]
	local d = Kit.Text(well, { name = "Desc", text = text, size = TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(6, 4), sizeU = UDim2.new(1, -12, 1, -8) })
	d.TextWrapped = true
	d.TextYAlignment = Enum.TextYAlignment.Top
	d.ZIndex = 5
	local th = thH()
	local b = Kit.Button(f, { name = "Buy", text = "", fill = if key == "spin_card" or key == "pets_card" then C.white else C.shopGold, ink = true, textSize = TY.button, size = UDim2.new(1, -16, 0, th), position = UDim2.fromOffset(8, SC.ICON - SC.ICON_OVER + 4 + DESC_H + 6) })
	b.root.ZIndex = 4
	return f, b, icon
end

-- the OWNED stamp: a cash-green tag with the done tick, tilted, where the button was (a state, never a grey button)
local function ownedTag(f: GuiObject, b)
	b.root.Visible = false
	local th = thH()
	local tag, label = Kit.Tag(f, { name = "OwnedTag", text = N.ui.shop.owned, fill = C.cashGreen, textColor = C.white, size = TY.button, height = math.max(30, th - 8), position = UDim2.new(0.5, 0, 0, SC.ICON - SC.ICON_OVER + 4 + DESC_H + 6 + th / 2), anchor = Vector2.new(0.5, 0.5) })
	Kit.outlineLabel(label)
	label.Position = UDim2.fromOffset(24, 0)
	tag.ZIndex = 4
	label.ZIndex = 6
	local ok = Kit.Icon(tag, "done", { name = "Done", size = 22, position = UDim2.fromOffset(6, 4) })
	ok.ZIndex = 6
	Kit.tilt(tag, SC.OWNED_DEG)
	return tag
end

-- the amount of a cash pack as a sticker on its icon ("+$50K"), cash green, tilted
local function amountSticker(f: GuiObject, key: string)
	local q = ctl().quoteFor(key)
	if not q then
		return nil
	end
	local st = ScreenFun.sticker(f, { name = "AmountSticker", text = "+" .. N.ui.cashPrefix .. Counters.short(q.amount), fill = C.cashGreen, height = SC.STICKER_H, size = 20, deg = SC.STICKER_DEG, position = UDim2.fromOffset(8 + SC.ICON - 6, SC.ICON - SC.ICON_OVER + 2), anchor = Vector2.new(1, 1) })
	st.ZIndex = 7
	for _, d in ipairs(st:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = 8
		end
	end
	return st
end

local function cardButton(key: string, b, f)
	local N2 = N.ui.shop
	local function disabled(text: string)
		b.setText(text)
		b.setEnabled(false)
	end
	if key == "spin_card" then
		b.setText(N2.seeOdds)
		b.onActivated(function()
			spinCtl().open()
		end)
		return
	end
	if key == "pets_card" then
		b.setText(N2.seePets)
		b.onActivated(function()
			-- Ui/Pets may require this module (to buy): fetch it when pressed, never at load (no circular require); a missing open() must not error
			local ok, Pets = pcall(require, script.Parent.Pets)
			if ok and type(Pets) == "table" and type(Pets.open) == "function" then
				Pets.open()
			end
		end)
		return
	end
	if isPass(key) then
		if Shop.owned(key) then
			if f then
				ownedTag(f, b)
				return
			end
			return disabled(N2.owned)
		end
	end
	if table.find(CARDS_PACKS, key) then
		local q = ctl().quoteFor(key)
		if not q then
			return disabled(N2.waiting) -- the exact amount is not here yet: no button to press
		end
		b.setText(Hud.fill(N2.pack, { amount = N.ui.cashPrefix .. Counters.short(q.amount), n = Shop.price(key) or "?" }))
	else
		b.setText(Shop.robux(key))
	end
	b.setEnabled(true)
	b.onActivated(function()
		Shop.buy(key)
	end)
end

-- REL-PT-4 (the new-user playtest, 2026-11-30: "BOUGHT CASH $0" floated alone beside the Huge Cash Pack with a large empty area to its right and
-- below): the bought-cash box is a full-width info strip under the cash packs, as tall as its content: the cash icon, the title and the amount on
-- the left, the explanation wrapped beside them. Returns the strip and its height.
local BOUGHT_LEFT = 230 -- the icon + title + amount block
local function boughtCashH(w: number): number
	local bodyW = w - BOUGHT_LEFT - 10 - 10
	local bh = math.ceil(Kit.measure(N.ui.shop.boughtCashBody or "", TY.small, bodyW - 4, true).Y)
	local lh = 6 + math.max(Kit.textSize(TY.name), 22) + math.max(Kit.textSize(TY.title), 28) + 6
	return math.max(60, lh, bh + 12)
end
local function boughtCashWell(parent: Instance, x: number, y: number, w: number)
	local h = boughtCashH(w)
	local f = Kit.Bare(parent, { name = "BoughtCash", fill = C.white, size = UDim2.fromOffset(w, h), position = UDim2.fromOffset(x, y), quiet = true })
	f.ZIndex = 3
	local icon = Kit.Icon(f, "cash", { size = 44, position = UDim2.new(0, 10, 0.5, 0), anchor = Vector2.new(0, 0.5), standIn = C.cashGreen })
	icon.ZIndex = 4
	local th = math.max(Kit.textSize(TY.name), 22)
	local vh = math.max(Kit.textSize(TY.title), 28)
	local top = math.floor((h - th - vh) / 2)
	local t = Kit.Text(f, { name = "Title", text = N.ui.shop.boughtCash, size = TY.name, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(64, top), sizeU = UDim2.fromOffset(BOUGHT_LEFT - 64, th) })
	t.ZIndex = 4
	local v = Kit.Text(f, { name = "Value", text = N.ui.cashPrefix .. Kit.commas(own.boughtCash), size = TY.title, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(64, top + th), sizeU = UDim2.fromOffset(BOUGHT_LEFT - 64, vh) })
	v.ZIndex = 4
	local d = Kit.Text(f, { name = "Body", text = N.ui.shop.boughtCashBody, size = TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(BOUGHT_LEFT + 10, 0), sizeU = UDim2.new(1, -(BOUGHT_LEFT + 20), 1, 0) })
	d.TextWrapped = true
	d.TextYAlignment = Enum.TextYAlignment.Center
	d.ZIndex = 4
	return f, h
end

-- Lay the sections out in a ScrollingFrame; returns the total height and the first button's face.
local function layout(scroll: ScrollingFrame, W: number)
	local gap = 8
	local cols = 3
	local cw = math.floor((W - gap * (cols - 1)) / cols) -- REL-PT-4: whole px, so a centred row is centred to the pixel
	-- M5 P4: the description well is as tall as the longest description measured at this width (66 at least): no text is cut
	DESC_H = 66
	for dk, text in pairs(N.ui.shop.desc) do
		if type(text) == "string" and Shop.cardShown(dk) then -- ACP-UI-1: an off feature's text does not change the layout
			DESC_H = math.max(DESC_H, Kit.measure(text, TY.small, cw - 16 - 12, true).Y + 8)
		end
	end
	local ch = cardH()
	cardY = {}
	local y = SC.ICON_OVER + 2 -- the first icons hang over their cards' tops: room above them
	local first = nil
	local items = {} -- what arrives one after another when the screen opens
	-- A-2 3.4 the featured banner: the Starter Pack while it is neither owned nor given, else the best-value cash pack (the Large).
	-- A gold studded plate, its icon tilted and hanging over the top, the name in outlined white straight on the gold (M6 TXT: no well), the gold price button, a blue ribbon. No timer,
	-- no "% off", no struck-out price, no pulse.
	local featuredKey = if Shop.owned("pass_starter_pack") then "product_cash_large" else "pass_starter_pack"
	do
		local bh = math.max(SC.BANNER_H, thH() + 28)
		local ban = Kit.Plate(scroll, { name = "Featured", fill = C.shopGold, size = UDim2.fromOffset(W, bh), position = UDim2.fromOffset(0, y) })
		ban.ZIndex = 3
		local bi = Kit.Icon(ban, ICON[featuredKey], { name = "Icon", size = SC.BANNER_ICON, position = UDim2.fromOffset(10, -SC.ICON_OVER), standIn = C.white })
		bi.ZIndex = 6
		Kit.tilt(bi, SC.RIBBON_DEG)
		local nx = SC.BANNER_ICON + 22
		local nameH = Kit.textSize(TY.title) + 12
		local nameWell = Kit.Well(ban, { name = "NameWell", bare = true, size = UDim2.new(1, -(nx + SC.PRICE_W + 28), 0, nameH), position = UDim2.fromOffset(nx, (bh - nameH) / 2 - 2) })
		nameWell.ZIndex = 4
		local nt = Kit.Text(nameWell, { name = "Name", text = string.upper(N.products[featuredKey]), size = TY.title, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(10, 0), sizeU = UDim2.new(1, -20, 1, 0) })
		nt.TextWrapped = true
		nt.ZIndex = 5
		local pb = Kit.Button(ban, { name = "Buy", text = "", fill = C.shopGold, ink = true, textSize = TY.button, size = UDim2.fromOffset(SC.PRICE_W, math.max(SC.PRICE_H, thH())), position = UDim2.new(1, -(SC.PRICE_W + 12), 0.5, -math.max(SC.PRICE_H, thH()) / 2 - 2) })
		pb.root.ZIndex = 4
		cardButton(featuredKey, pb, ban)
		local ribbon, rl = ScreenFun.sticker(ban, { name = "Ribbon", text = ScreenFun.word(if featuredKey == "pass_starter_pack" then "bannerStart" else "bannerCash"), fill = C.plateBlue, height = 26, size = TY.small, deg = SC.RIBBON_DEG, position = UDim2.fromOffset(-4, -8) })
		ribbon.ZIndex = 7
		for _, d in ipairs(ribbon:GetDescendants()) do
			if d:IsA("GuiObject") then
				d.ZIndex = 8
			end
		end
		first = first or pb.face
		table.insert(items, ban)
		y += bh + gap + SC.ICON_OVER
	end
	local function header(text: string)
		local h = Kit.Text(scroll, { name = "Header", text = text, size = TY.name, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(2, y), sizeU = UDim2.new(1, -4, 0, 28) })
		h.ZIndex = 3
		h.TextTruncate = Enum.TextTruncate.AtEnd
		Kit.strongStroke(h) -- M5 P4: a heading on the panel's studs gets the strong stroke
		y += 32 + SC.ICON_OVER
	end
	-- REL-PT-4: a row with fewer cards than columns (the last pack, the one Lucky Boss Spin card, a short passes row) is centred, so no card
	-- sits alone in the first column with an empty area beside it
	local function grid(list)
		local rowsOf, row = {}, {}
		for _, it in ipairs(list) do
			if #row >= cols then
				table.insert(rowsOf, row)
				row = {}
			end
			table.insert(row, it)
		end
		if #row > 0 then
			table.insert(rowsOf, row)
		end
		for ri, r in ipairs(rowsOf) do
			local used = #r * cw + (#r - 1) * gap
			local x0 = math.floor((W - used) / 2)
			for ci, it in ipairs(r) do
				local x = x0 + (ci - 1) * (cw + gap)
				local cf, b = card(scroll, it.key, x, y, cw, ch)
				cardY[it.key] = y
				cf:SetAttribute("ShopRow", ri)
				cardButton(it.key, b, cf)
				if table.find(CARDS_PACKS, it.key) then
					amountSticker(cf, it.key)
				end
				table.insert(items, cf)
				first = first or b.face
			end
			y += ch + gap
		end
	end
	-- passes: Perfect Auto Punch only for an owner of Auto Punch (or of Perfect itself)
	local passes = {}
	for _, k in ipairs(CARDS_PASSES) do
		if (k ~= "pass_perfect_auto_punch" or Shop.owned("pass_auto_punch") or Shop.owned("pass_perfect_auto_punch")) and Shop.cardShown(k) then
			table.insert(passes, { key = k })
		end
	end
	header(N.ui.shop.passes)
	grid(passes)
	header(N.ui.shop.packs)
	local packs = {}
	for _, k in ipairs(CARDS_PACKS) do
		table.insert(packs, { key = k })
	end
	grid(packs)
	do
		local _, bh = boughtCashWell(scroll, 0, y, W)
		y += bh + gap
	end
	if not ctl().restricted() then
		header(N.ui.shop.spinSection)
		local sp = {}
		for _, k in ipairs(CARDS_SPIN) do
			table.insert(sp, { key = k })
		end
		grid(sp)
	end
	return y - gap, first, items
end

local function build(body: Frame, m)
	local w = m.params.width
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Scroll"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ZIndex = 3
	scroll.Parent = body
	-- REL-UI-3 (the manager: "the border elements ... are cut off on the cards. specifically left side of cards. actualy this happens on pc too"):
	-- the cards started at x = 0 and their outline (screen px, outside the frame) was clipped by the scroll. The content now sits inside the
	-- kit's edge (Kit.edgePad) on the left and right; the width the cards share is narrowed by it.
	local e = Kit.edgePad()
	local pad = Instance.new("UIPadding")
	pad.Name = "EdgePad"
	pad.PaddingLeft, pad.PaddingTop = UDim.new(0, e), UDim.new(0, e)
	pad.Parent = scroll
	local total, first, items = layout(scroll, w - 2 * U.panelPad - 12 - 2 * e)
	-- REL-UI-6 (the manager: "can't scroll down to the bottom of the shop on mobile. lucky boss spins don't show up nice."): the view was sized
	-- from the screen height less the header only, so on a phone it was taller than the modal's room (which also takes Roblox's top bar, the
	-- safe area and the margins): the modal then put this scroll inside its own BodyScroll, and a touch drag moved the inner scroll, which
	-- could never bring the outer one's lower part (the Lucky Boss Spin cards) into view. Now: the view is the modal's own room (Hud.modalRoom,
	-- as Upgrades does), and the canvas is the content plus the top edge, the bottom edge, the lip and a gap, so the last card shows whole.
	local canvasH = e + total + e + U.lipPx + U.gap
	local avail = Hud.modalRoom()
	local viewH = math.max(math.min(canvasH, avail), 80)
	scroll.Size = UDim2.new(1, 0, 0, viewH)
	scroll.CanvasSize = UDim2.fromOffset(0, canvasH)
	curScroll = scroll
	if focusKey and cardY[focusKey] then
		scrollY = math.max(cardY[focusKey] - SC.ICON_OVER - 12, 0) -- LOCKED-SPOTS: the card on top (its icon hangs over the top)
	end
	focusKey = nil
	scroll.CanvasPosition = Vector2.new(0, math.min(scrollY, math.max(canvasH - viewH, 0)))
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scrollY = scroll.CanvasPosition.Y
	end)
	if Shop._fresh then
		Shop._fresh = false
		Kit.stagger(items, 0.04, nil, 0.1) -- the cards arrive one after another once per open
	end
	return viewH, first
end

function Shop.open()
	if not modal then
		return
	end
	local dw = designSize()
	modal.params.width = math.min(780, dw - 24)
	scrollY = 0
	Shop._fresh = not modal.isOpen()
	modal.open(function(body, m)
		return build(body, m)
	end)
end

-- LOCKED-SPOTS: open the shop with a card brought to the top (nothing prompts: the player still presses BUY). Open already: it scrolls there.
function Shop.openAt(key: string): boolean
	if modal and modal.isOpen() then
		local y = cardY[key]
		if y and curScroll and curScroll.Parent then
			scrollY = math.max(y - SC.ICON_OVER - 12, 0)
			curScroll.CanvasPosition = Vector2.new(0, math.min(scrollY, math.max(curScroll.CanvasSize.Y.Offset - curScroll.AbsoluteSize.Y, 0)))
		end
		return true
	end
	focusKey = key
	local ok = ctl().open()
	focusKey = nil
	return ok == true
end

function Shop.close()
	if modal then
		modal.close()
	end
end

function Shop.isOpen(): boolean
	return modal ~= nil and modal.isOpen()
end

-- ---------------------------------------------------------------- handlers

function Shop.onProfile(p)
	if typeof(p) == "table" and typeof(p.boughtCash) == "number" and own.boughtCash ~= p.boughtCash then
		own.boughtCash = p.boughtCash
		Shop.refresh()
	end
end

function Shop.setPlot(plotId: number?) -- the check's seam (no LocalPlayer in edit mode)
	myPlot = plotId
end

function Shop.onBaseState(p)
	local lp = Players.LocalPlayer
	if typeof(p) == "table" and lp and p.ownerUserId == lp.UserId then
		myPlot = p.plotId
	end
end

-- a refused purchase: one toast with the skin's words (cancelled, stale and busy are silent: the quote and prompt notices say them)
local SILENT = { cancelled = true, stale = true, busy = true }
local lastCard = { key = nil, at = -10 }
function Shop.onGrant(p)
	if typeof(p) == "table" and p.ok == false and not SILENT[p.reason] then
		Toasts.reason(p.reason)
	elseif typeof(p) == "table" and p.ok == true and typeof(p.key) == "string" then
		-- A-2 3.4 purchase done: the GOT IT! card (a resent Grant inside a second is the same purchase)
		if lastCard.key == p.key and os.clock() - lastCard.at < 1 then
			return
		end
		lastCard.key, lastCard.at = p.key, os.clock()
		local petId = nil
		for id, passKey in pairs(Config.Pets and Config.Pets.PASS or {}) do
			if passKey == p.key then
				petId = id
			end
		end
		local k = string.match(p.key, "^product_spin_(%d+)$")
		Shop.grants += 1
		-- TUT-FIX-2: never over the tutorial (held, shown after it)
		Hud.afterTutorial("grant:" .. p.key, function()
			ScreenFun.grantCard({
				icon = petId or ICON[p.key] or "shop",
				title = N.products[p.key] or (petId and N.pets[petId]) or p.key,
				cash = if string.sub(p.key, 1, 13) == "product_cash_" then p.amount else nil,
				big = if k then ScreenFun.word("multFmt", { n = k }) else N.ui.shop.owned,
			})
		end)
	end
end

function Shop.build()
	modal = Hud.modal("Shop", { title = N.ui.shop.title, width = 780 })
	modal.onClose(function()
		ctl().close() -- the X, the dim or another screen closed it: the controller keeps its open flag true to the screen
	end)
end

local function watchFlag()
	local ok = pcall(function()
		Config.Features.clientChanged("AUTO_COLLECT", function()
			Shop.refresh()
		end)
	end)
	return ok
end

function Shop.start()
	if not Hud.root() then
		return
	end
	Shop.build()
	local c = ctl()
	c.onChange(Shop.refresh)
	c.onGrant(Shop.onGrant)
	watchFlag() -- ACP-UI-1: the card appears or goes when the server's flag copy changes
	for _, e in ipairs({ { "Base", "State", Shop.onBaseState }, { "Profile", "Changed", Shop.onProfile } }) do
		task.spawn(function()
			local ok, r = pcall(Net.get, e[1], e[2])
			if ok then
				r.OnClientEvent:Connect(e[3])
			end
		end)
	end
end

return Shop
