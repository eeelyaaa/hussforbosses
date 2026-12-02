--!nonstrict
-- Ui/Pets: the Pets screen, shop band and equip (F9). M3-F9-6 (gui-designer). Contract: team/requirements/m3-feedback-contract.md sections 5, 6.
--   Opens from the HUD slot "pets" (Hud.onOpen("pets", Pets.open), M3-31) and from the shop's Pets entry (Pets.open()).
--   Seven pet cards (Config.Pets.ORDER), two to a row, in a scroll. Each card: the name, the portrait (Skin.Icons pet_<id>; while the id is 0
--   a stud well carrying the name), the benefit in big plain words (Names.ui.petsScreen.benefit), one line saying what it does, then
--     not owned, pass id set    a gold Robux button with the pass's live price (the shop's Shop.price; never the proposed price)
--     not owned, pass id 0      "COMING SOON" (no button, nothing to prompt)
--     owned                     an OWNED tag and a FOLLOW ME / FOLLOWING toggle (Config.Pets.FOLLOW_MAX at a time)
--   Buying: the shop's controller (Controllers/Shop.buy, which sends Shop.Buy { key = Config.Pets.PASS[petId] } and guards fights, carrying
--   and a second prompt). Showing: Pets.Show { shown } (2/s, Config.Pets.SHOW_RATE). Reads Pets.State, Pets.Result, and the shop's passes.
--   Pets are passes with fixed benefits, nothing random, so no policy restriction applies. Prices are never typed here; names and words are the skin's.
--   Seams for checks: Pets._setBuyFn(fn), Pets._setSendFn(fn), Pets.state(), Pets.onState(p), Pets.onResult(p), Pets.build().
-- Started once by Main.client (start(ctx)).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Toasts = require(script.Parent.Toasts)
local ScreenFun = require(script.Parent.ScreenFun)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names
local SC = Config.UiScreens.PETS

local Pets = {}
Pets.AUTO_START = false
Pets.fxCount = 0 -- equip celebrations played (the check reads it)
local fxPet: string? = nil -- a pet the server just confirmed as followed: its card plays the equip moment when it is drawn
local wantFx: string? = nil -- the pet this player just asked to follow (becomes fxPet when the Result says ok)

local modal = nil
local registered = false
local owned: { [string]: boolean } = {}
local shown: { string } = {}
local pendingPrev: { string }? = nil
local lastShow, lastBuy = 0, 0
local scrollY = 0
local buyFn = nil
local sendFn = nil
local buyCount = 0
-- M7 W2 (m7-spec 7.2, flag PET_PROMPTS): the card was opened from a pet tile (Ui/PetTile): which offer, which pet, when. BUY on THAT pet's card
-- carries the offer key (attribution only: the server validates it and never lets it change a price or an eligibility). Valid for
-- Config.PetPrompts.OPEN_WINDOW_S after the open; any plain open clears it.
local offerKey: string? = nil
local offerPet: string? = nil
local offerAt = 0
local focusPet: string? = nil -- scroll this pet's card into view at the next build

local BUY_GAP_S = 2 -- one prompt per tap: a second tap inside this is ignored (the server's prompt guard is the other half)
local SECTION = function()
	return N.ui.petsScreen
end

-- ---------------------------------------------------------------- data (reads only)

local function ctl()
	local ok, m = pcall(function()
		return require(script.Parent.Parent.Controllers.Shop)
	end)
	return ok and m or nil
end

local function passKey(petId: string): string?
	return Config.Pets and Config.Pets.PASS and Config.Pets.PASS[petId]
end

-- 0 = the stand-in (the manager has not created the pass yet): never prompted
local function passId(petId: string): number
	local k = passKey(petId)
	local ids = Config.Shop and Config.Shop.IDS
	local v = k and ids and ids[k]
	return type(v) == "number" and v or 0
end

function Pets.owned(petId: string): boolean
	if owned[petId] then
		return true
	end
	local c, k = ctl(), passKey(petId)
	if c and k and type(c.owns) == "function" then
		local ok, r = pcall(c.owns, k)
		return ok and r == true
	end
	return false
end

-- The live price of the pet's pass: the shop's own price for that pass key (Ui/Shop.price: Config.Shop.PRICES, else the
-- skin's live price list), so pet_zoom shows Fast Carry's real 149. Never Config.Pets.PROPOSED_ROBUX (a proposal for the
-- manager, not a price). nil for a pass id 0 (COMING SOON, no button) or a pass whose price is not known yet (the button
-- then reads BUY and Roblox's own dialog shows the price). W3 integration fix-up (2026-11-28).
function Pets.price(petId: string): number?
	if passId(petId) == 0 then
		return nil
	end
	local k = passKey(petId)
	local ok, Shop = pcall(function()
		return require(script.Parent.Shop)
	end)
	if not (ok and type(Shop) == "table" and type(Shop.price) == "function" and k) then
		return nil
	end
	local good, v = pcall(Shop.price, k)
	return if good and type(v) == "number" then v else nil
end

function Pets.following(petId: string): boolean
	return table.find(shown, petId) ~= nil
end

function Pets.state()
	return { owned = table.clone(owned), shown = table.clone(shown) }
end

local function maxFollow(): number
	return (Config.Pets and Config.Pets.FOLLOW_MAX) or 3
end

-- ---------------------------------------------------------------- actions

function Pets._setBuyFn(fn)
	buyFn = fn
end
function Pets._setSendFn(fn)
	sendFn = fn
end
function Pets.buyCount(): number
	return buyCount
end

local function toast(text: string, kind: string?)
	pcall(Toasts.show, text, kind or "warn")
end

Pets.lastBuyOffer = nil -- the offer key the last BUY carried (the check reads it)

-- The offer key a BUY on this pet carries: the tile's key while the card was opened from it, in time, for that pet; else nil.
function Pets.offerFor(petId: string): string?
	if offerKey and offerPet == petId and os.clock() - offerAt <= (Config.PetPrompts.OPEN_WINDOW_S or 120) then
		return offerKey
	end
	return nil
end

-- Buy a pet: its pass goes to the prompt function once. Returns ok, reason (owned | soon | busy | unknown | the controller's refusal).
function Pets.buy(petId: string): (boolean, string?)
	local key = passKey(petId)
	if not key then
		return false, "unknown"
	end
	if Pets.owned(petId) then
		return false, "owned"
	end
	if passId(petId) == 0 then
		return false, "soon" -- stand-in id: no prompt, ever
	end
	if os.clock() - lastBuy < BUY_GAP_S then
		return false, "busy"
	end
	lastBuy = os.clock()
	local fn = buyFn
	if not fn then
		local c = ctl()
		fn = c and c.buy
	end
	if not fn then
		return false, "unknown"
	end
	buyCount += 1
	local offer = Pets.offerFor(petId)
	local ok, why = fn(key, offer) -- Controllers/Shop.buy(key, offer?) sends it as Shop.Buy.offer; an older Shop.buy ignores the second argument
	Pets.lastBuyOffer = offer
	if ok == false then
		lastBuy = 0
		pcall(Toasts.reason, why)
		return false, why
	end
	return true, nil
end

local function send(list: { string })
	if sendFn then
		sendFn(list)
		return
	end
	local ok, r = pcall(Net.get, "Pets", "Show")
	if ok and r then
		r:FireServer({ shown = list })
	else
		warn("[HFB] Ui/Pets: Net.Pets.Show not there: " .. tostring(r))
	end
end

-- Follow toggle. Returns ok, reason (notOwned | limit | rate).
function Pets.toggle(petId: string): (boolean, string?)
	if not Pets.owned(petId) then
		return false, "notOwned"
	end
	local list = table.clone(shown)
	local at = table.find(list, petId)
	if at then
		table.remove(list, at)
	else
		if #list >= maxFollow() then
			toast(Hud.fill((Kit.padActive() and SECTION().limitPad) or SECTION().limit, { max = maxFollow() }), "warn") -- the 4th tap says why
			return false, "limit"
		end
		table.insert(list, petId)
	end
	local gap = 1 / math.max((Config.Pets and Config.Pets.SHOW_RATE) or 2, 1)
	if os.clock() - lastShow < gap then
		return false, "rate"
	end
	lastShow = os.clock()
	pendingPrev = shown
	shown = list -- shown at once; the server's Pets.Result keeps or reverts it
	wantFx = if at == nil then petId else nil
	send(list)
	Pets.refresh()
	return true, nil
end

-- M5 P1 / G13 (ZC-1): UNFOLLOW ALL sends an empty list; with petsChosen set by the server, zero followers stays zero (the default three do not come back).
function Pets.unfollowAll(): (boolean, string?)
	if #shown == 0 then
		return false, "none"
	end
	local gap = 1 / math.max((Config.Pets and Config.Pets.SHOW_RATE) or 2, 1)
	if os.clock() - lastShow < gap then
		return false, "rate"
	end
	lastShow = os.clock()
	pendingPrev = shown
	shown = {}
	wantFx = nil
	send({})
	Pets.refresh()
	return true, nil
end

-- ---------------------------------------------------------------- the screen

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

local PICW = SC.PIC -- the picture well, 128; the pet's portrait 120 on its shelf
local DESC_WELL_MIN = 40 -- the description well's height; M5 G0: grows to the measured description (TextFit at 640 x 300)
local X0 = 6 -- room at the scroll's left and right edges for a tilted card's corners
-- REL-UI-3 (the manager, 2026-11-30: "the border elements ... are cut off on the cards. specifically left side"): the cards' outline is 3 SCREEN px,
-- so at a small phone's scale it is more than 6 design px and the scroll clipped it. The margin is the kit's edge (Kit.edgePad: the outline in
-- design px + 2) plus the tilt's corner room, never less than the old 6.
local function x0(): number
	return math.max(X0, Kit.edgePad() + 4)
end

-- REL-PT-5 (the new-user playtest, 2026-11-30: each card's hanging stat badge, "2x POWER", "1.25x SPEED", "1.5x DAMAGE", covered the left end of the
-- FOLLOWING / FOLLOW ME button): the badge hangs centred on the portrait's bottom edge, inside the portrait's column, clear of the right column
-- (name, description, button). Where its words on one line are wider than the portrait allows (the text floor makes them wider on a phone), they
-- break at the first space onto two lines ("1.5x" over "DAMAGE") instead of widening the column (a wider column cut the pet names on a phone).
local STICKER_TEXT = 20
local function outlineD(): number
	return math.ceil(U.outlinePx / math.max(Kit.scale(), 0.01))
end
local function badgePad(): number
	return 2 * U.chipPadX + 2 * math.ceil(U.wellOutlinePx / math.max(Kit.scale(), 0.01)) + 4 -- padding, outline, the tilt's corners
end
-- the badge's words as drawn (one line, or two) and its line count
local function badgeText(t: string): (string, number)
	local room = PICW - badgePad()
	if Kit.measure(t, STICKER_TEXT, 1000).X <= room then
		return t, 1
	end
	local a, b = string.match(t, "^(%S+)%s+(.+)$")
	if a and b then
		return a .. "\n" .. b, 2
	end
	return t, 1
end
local function leftW(): number
	local S = SECTION()
	local w = PICW
	for _, petId in ipairs(Config.Pets.ORDER) do
		local t = S.benefit and S.benefit[petId]
		if t and t ~= "" then
			local shown = badgeText(t)
			local widest = 0
			for line in string.gmatch(shown, "[^\n]+") do
				widest = math.max(widest, Kit.measure(line, STICKER_TEXT, 1000).X)
			end
			w = math.max(w, math.ceil(widest) + badgePad())
		end
	end
	return w
end
local function colX(): number
	local lw = leftW()
	-- the old 8 px gap while the badge stays inside the portrait's width; the kit gap + outline once a badge widens the column
	return if lw <= PICW then 8 + PICW + 8 else 8 + lw + U.gap + outlineD()
end

-- M5 G0 (M5-P45 TextFit fail): the DescWell's height for the widest description of every pet at this card width,
-- measured with Kit.measure at the text floor (the Desc label is the well minus 10 x 4), so no description is cut.
local function descWellH(cardW: number): number
	local S = SECTION()
	local cw = cardW - colX() - 8
	local h = DESC_WELL_MIN
	for _, petId in ipairs(Config.Pets.ORDER) do
		local text = S.desc[petId]
		if text and text ~= "" then
			h = math.max(h, math.ceil(Kit.measure(text, TY.small, cw - 10, true).Y) + 4)
		end
	end
	return h
end

-- the right column: name, description well, the button row; the card is never shorter than the picture and its sticker (A-2 3.3: 150)
local NAME_H = 22
local function cardH(wellH: number?): number
	-- REL-PT-7: under the button its lip and outline (screen px: more design px on a phone) and 1 more, so the button never crosses the card's bottom
	return math.max(150, 4 + NAME_H + 4 + (wellH or DESC_WELL_MIN) + 6 + math.max(SC.BTN_H, thH()) + math.max(8, U.lipPx + outlineD() + 1), PICW - SC.PIC_OVER + SC.STICKER_H + 6)
end

local STRIP_H = 30

-- One card: a plain holder (so the text never tilts) with the studded Backing behind it tilted 1.5 degrees, alternating. Returns the holder and its
-- first pressable face (the gamepad's start). `index` decides the tilt's side.
local function card(parent: Instance, petId: string, x: number, y: number, w: number, h: number, wellH: number, index: number)
	local S = SECTION()
	local f = Instance.new("Frame")
	f.Name = "Card_" .. petId
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(w, h)
	f.Position = UDim2.fromOffset(x, y)
	f.ZIndex = 3
	f.Parent = parent
	local back = Kit.Plate(f, { name = "Backing", fill = C.panelGrey, size = UDim2.fromScale(1, 1) }) -- M5 P4: the card is a studded surface; its body text sits in the DescWell text well
	back.ZIndex = 3
	local tilt = (if index % 2 == 1 then -1 else 1) * SC.TILT
	back.Rotation = tilt
	f:SetAttribute("Tilt", tilt)
	-- hover or a just-equipped card stands straight and pops; the rest keep the tilt (mouse only: a touch card never hovers)
	local function straight(on: boolean)
		if Kit.reduced() then
			back.Rotation = if on then 0 else tilt
			return
		end
		Kit.tween(back, { Rotation = if on then 0 else tilt }, 0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		if on then
			Kit.popScale(f, 1.04, 0.06, 0.10)
		end
	end
	f.MouseEnter:Connect(function()
		straight(true)
	end)
	f.MouseLeave:Connect(function()
		straight(false)
	end)
	local pname = N.pets[petId] or petId
	local LW = leftW()
	local cx = colX()
	local cw = w - cx - 8
	local px = 8 + math.floor((LW - PICW) / 2) -- the portrait, centred in the left column
	local nm = Kit.Text(f, { name = "Name", text = string.upper(pname), size = TY.name, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(cx, 4), sizeU = UDim2.fromOffset(cw, NAME_H) })
	nm.TextTruncate = Enum.TextTruncate.AtEnd
	Kit.strongStroke(nm)
	nm.ZIndex = 4

	-- the picture: the petCard ground, 128 square, hanging 10 px over the card's top edge; the pet 120 px standing on a blue shelf
	local ground = C.petCard or Kit.lighten(C.panelGrey, 0.5)
	local portrait = Kit.Plate(f, { name = "Portrait", fill = ground, size = UDim2.fromOffset(PICW, PICW), position = UDim2.fromOffset(px, -SC.PIC_OVER), quiet = true, outline = U.wellOutlinePx })
	portrait.ZIndex = 4
	local shelfY = PICW - SC.SHELF_H - SC.SHELF_LIP - 8
	local shelf = Kit.Plate(portrait, { name = "Shelf", fill = C.plateBlue, size = UDim2.fromOffset(SC.SHELF_W, SC.SHELF_H), position = UDim2.fromOffset((PICW - SC.SHELF_W) / 2, shelfY), outline = 2 })
	shelf.ZIndex = 5
	local lip = Instance.new("Frame")
	lip.Name = "ShelfLip"
	lip.BorderSizePixel = 0
	lip.BackgroundColor3 = Kit.shade(C.plateBlue, 0.72)
	lip.Size = UDim2.fromOffset(SC.SHELF_W, SC.SHELF_LIP)
	lip.Position = UDim2.fromOffset((PICW - SC.SHELF_W) / 2, shelfY + SC.SHELF_H)
	lip.ZIndex = 5
	lip.Parent = portrait
	local id = Skin.Icons[petId] -- Icons.pet_<id>; 0 until the portraits are uploaded
	local pic
	if id and id ~= 0 then
		pic = Kit.Icon(portrait, petId, { name = "Pic", size = SC.PIC_ICON, position = UDim2.fromOffset((PICW - SC.PIC_ICON) / 2, shelfY + SC.SHELF_H - SC.PIC_ICON + 6) })
		pic.ZIndex = 6
	else
		local t = Kit.Text(portrait, { name = "PortraitName", text = string.upper(pname), size = TY.name, color = C.ink, plain = true })
		t.TextWrapped = true
		t.ZIndex = 6
		pic = t
	end
	-- the benefit sticker hangs centred on the picture's bottom edge, tilted, inside the left column (REL-PT-5: it covered the button before)
	local bText, bLines = badgeText(S.benefit[petId] or "")
	local bH = if bLines > 1 then SC.STICKER_H + math.ceil(Kit.measure("X", STICKER_TEXT, 1000).Y) - 6 else SC.STICKER_H
	local sticker = ScreenFun.sticker(f, { name = "Benefit", text = bText, fill = ScreenFun.color(SC.BENEFIT[petId]), height = bH, size = STICKER_TEXT, deg = SC.STICKER_DEG, position = UDim2.fromOffset(8 + LW / 2, -SC.PIC_OVER + PICW - (if bLines > 1 then 10 else 0)), anchor = Vector2.new(0.5, 0.5) })
	sticker.ZIndex = 7
	for _, d in ipairs(sticker:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = 8
		end
	end

	local well = Kit.Bare(f, { name = "DescWell", fill = C.white, size = UDim2.fromOffset(cw, wellH), position = UDim2.fromOffset(cx, 4 + NAME_H + 4), quiet = true, outline = U.wellOutlinePx })
	well.ZIndex = 4
	local d = Kit.Text(well, { name = "Desc", text = S.desc[petId] or "", size = TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(5, 2), sizeU = UDim2.new(1, -10, 1, -4) })
	d.TextWrapped = true
	d.TextTruncate = Enum.TextTruncate.AtEnd
	d.ZIndex = 5

	local by = 4 + NAME_H + 4 + wellH + 6
	local th = math.max(SC.BTN_H, thH())
	local first = nil
	if Pets.owned(petId) then
		local on = Pets.following(petId)
		local btnText = on and S.followOn or S.follow
		local tw = math.ceil(Kit.measure(S.owned, TY.small, 400).X) + 24 + 26
		local bw = math.max(80, cw - tw - 8)
		-- M5 G3 (TextFit, UF-2's card): the button's word does not fit beside the OWNED tag at every size (FOLLOWING + its tick: 73 px
		-- for 93 at 874 x 402; FOLLOW ME: 80 for 115 at 640 x 300). Only an owned pet has a FOLLOW / FOLLOWING button (the others show
		-- a price), so where the word does not fit the OWNED tag gives the room.
		local need = math.ceil(Kit.measure(btnText, TY.name, 400).X) + (if on then 28 else 0) + 16
		local showTag = need <= bw
		local bx = cx + tw + 8
		if showTag then
			local tag, tagLabel = Kit.Tag(f, { name = "OwnedTag", text = S.owned, fill = C.cashGreen, textColor = C.white, size = TY.small, height = 30, position = UDim2.fromOffset(cx, by + (th - 30) / 2) })
			Kit.outlineLabel(tagLabel)
			tag.ZIndex = 4
			tagLabel.ZIndex = 6
			tagLabel.Position = UDim2.fromOffset(26, 0)
			local ok = Kit.Icon(tag, "done", { name = "Done", size = 20, position = UDim2.fromOffset(4, 3) })
			ok.ZIndex = 6
			Kit.tilt(tag, -4)
		else
			bw, bx = cw, cx
		end
		local b = Kit.Button(f, { name = "Follow", text = btnText, fill = on and C.cashGreen or C.white, ink = not on, textSize = TY.name, size = UDim2.fromOffset(bw, th), position = UDim2.fromOffset(bx, by) })
		b.root.ZIndex = 4
		if on then
			local dn = Kit.Icon(b.face, "done", { name = "Done", size = 24, position = UDim2.new(0, 8, 0.5, 0), anchor = Vector2.new(0, 0.5) })
			dn.ZIndex = 6
			b.label.Position = UDim2.fromOffset(28, 0)
			b.label.Size = UDim2.new(1, -28, 1, 0)
		end
		b.onActivated(function()
			local ok2, why = Pets.toggle(petId)
			if not ok2 and (why == "limit" or why == "rate") then
				Kit.shake(b.face, 6, 2)
			end
		end)
		first = b.face
	elseif passId(petId) == 0 then
		local soon = Kit.Plate(f, { name = "ComingSoon", fill = C.disabledGrey, size = UDim2.fromOffset(cw, th), position = UDim2.fromOffset(cx, by), quiet = true })
		soon.ZIndex = 4
		local st = Kit.Text(soon, { name = "Text", text = S.soon, size = TY.name, color = C.disabledText, plain = true })
		st.ZIndex = 6
	else
		local price = Pets.price(petId)
		local b = Kit.Price(f, { name = "Buy", kind = "robux", amount = price, text = price == nil and Skin.Names.ui.bag.buy or nil, size = UDim2.fromOffset(cw, th), position = UDim2.fromOffset(cx, by) })
		b.root.ZIndex = 4
		b.onActivated(function()
			Pets.buy(petId)
		end)
		first = b.face
	end
	-- a pet just followed (the server said ok): it stands straight, the picture slams, a burst at it, the sticker hops once
	if fxPet == petId then
		fxPet = nil
		Pets.fxCount += 1
		back.Rotation = 0
		task.defer(function()
			if not portrait.Parent then
				return
			end
			Kit.slam(portrait)
			local root = Hud.root()
			if root then
				Kit.burst(root, Kit.toDesign(root, portrait), { count = "buy", colors = { C.petCard, C.white }, spread = 70 })
			end
			Kit.popScale(sticker, 1.25, 0.06, 0.10)
		end)
	end
	return f, first
end

local function layout(scroll: ScrollingFrame, W: number, yTop: number)
	local gap = 8
	local cols = 2
	local cw = math.floor((W - gap * (cols - 1)) / cols)
	local wellH = descWellH(cw)
	local ch = cardH(wellH)
	local first = nil
	local rows = 0
	local cards = {}
	for i, petId in ipairs(Config.Pets.ORDER) do
		local col = (i - 1) % cols
		local row = (i - 1) // cols
		rows = math.max(rows, row + 1)
		local cardF, face = card(scroll, petId, x0() + col * (cw + gap), yTop + SC.PIC_OVER + row * (ch + gap), -- REL-UI-3: the hanging portrait's outline stays inside the canvas top
			 cw, ch, wellH, i + row)
		table.insert(cards, cardF)
		first = first or face
	end
	return yTop + SC.PIC_OVER + rows * (ch + gap) - gap + math.max(6, Kit.edgePad()), first, cards -- REL-UI-6: the last row's outline stays inside the canvas (REL-PT-5: the button's lip is inside the card now, so no extra gap: on a 640 x 300 phone the last card must fit the short window whole)
end

local function build(body: Frame, m)
	local S = SECTION()
	local w = m.params.width
	local inner = w - 2 * U.panelPad
	-- 2026-12-02 (the manager, on a phone: "its header should be same height as upgrades and shop UI. it's a little hard to scroll"): the follow
	-- strip used to sit ABOVE the list and take its height (and more when the hint wrapped), so the list was shorter than Upgrades' and
	-- Shop's. The strip is now the first thing INSIDE the list's canvas: the list fills the modal's whole room (Hud.modalRoom, like them)
	-- and the strip scrolls away with the cards.
	local listW = inner - 12 - 2 * x0() -- the strip's and the cards' width inside the canvas
	-- M5 G2: with UNFOLLOW ALL beside it the hint wraps; the strip is as tall as the wrapped hint at the text floor
	local bwAll = if #shown > 0 and S.unfollowAll then math.ceil(Kit.measure(S.unfollowAll, TY.small, 300).X) + 28 + 22 else 0
	local countW0 = math.ceil(Kit.measure(Hud.fill(S.following, { n = #shown, max = maxFollow() }), TY.name, 400).X) + 8
	local hintW = listW - (8 + countW0 + 4 + (maxFollow() * 15 - 3) + 12) - 8 - (if bwAll > 0 then bwAll + 4 else 0)
	local hintH = math.ceil(Kit.measure(Hud.fill(S.hint, { max = maxFollow() }), TY.small, hintW, true).Y) + 4
	local stripH = math.max(STRIP_H, thH(), hintH)
	-- the strip: how many follow (a pip for each, then the sentence), and the one rule
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Scroll"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ZIndex = 3
	scroll.Parent = body
	local strip = Kit.Bare(scroll, { name = "Strip", fill = C.white, position = UDim2.fromOffset(x0(), Kit.edgePad()), size = UDim2.fromOffset(listW, stripH), quiet = true, outline = U.wellOutlinePx })
	strip.ZIndex = 3
	local countText = Hud.fill(S.following, { n = #shown, max = maxFollow() })
	local countW = math.ceil(Kit.measure(countText, TY.name, 400).X) + 8
	local count = Kit.Text(strip, { name = "Count", text = countText, size = TY.name, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(8, 0), sizeU = UDim2.fromOffset(countW, stripH) })
	count.ZIndex = 4
	local pipsW = maxFollow() * 15 - 3
	local pips = Kit.Pips(strip, { name = "FollowPips", max = maxFollow(), value = #shown, color = C.cashGreen, position = UDim2.fromOffset(8 + countW + 4, (stripH - 12) / 2) })
	for _, d in ipairs(pips.frame:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = 4
		end
	end
	local hx = 8 + countW + 4 + pipsW + 12
	local hint = Kit.Text(strip, { name = "Hint", text = Hud.fill(S.hint, { max = maxFollow() }), size = TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(hx, 0), sizeU = UDim2.new(1, -(hx + 8), 1, 0) })
	hint.TextWrapped = true -- M5 G2 (was truncated at the end)
	hint.ZIndex = 4
	if #shown > 0 and S.unfollowAll then
		-- UNFOLLOW ALL (P1): shown only while something follows; the hint gives it the room. A plain white button with the swap arrows.
		local bw = bwAll
		hint.Size = UDim2.new(1, -(hx + bw + 12), 1, 0)
		local ub = Kit.Button(strip, { name = "UnfollowAll", text = S.unfollowAll, fill = C.white, ink = true, textSize = TY.small, size = UDim2.fromOffset(bw, stripH - 6), position = UDim2.new(1, -(bw + 4), 0, 1) })
		ub.root.ZIndex = 5
		local sw = Kit.Icon(ub.face, "swap", { name = "SwapIcon", size = 20, position = UDim2.new(0, 6, 0.5, 0), anchor = Vector2.new(0, 0.5) })
		sw.ZIndex = 6
		ub.label.Position = UDim2.fromOffset(26, 0)
		ub.label.Size = UDim2.new(1, -26, 1, 0)
		ub.onActivated(function()
			Pets.unfollowAll()
		end)
	end

	local total, first, cards = layout(scroll, listW, Kit.edgePad() + stripH + 6)
	local avail = Hud.modalRoom() -- the same room Upgrades and Shop give their list: the strip is inside it now
	local viewH = math.max(math.min(total, avail), 120)
	scroll.Size = UDim2.new(1, 0, 0, viewH)
	scroll.CanvasSize = UDim2.fromOffset(0, total)
	if focusPet then
		local at = table.find(Config.Pets.ORDER, focusPet)
		local cardF = at and cards[at]
		if cardF then
			scrollY = math.max(0, cardF.Position.Y.Offset - Kit.edgePad() - SC.PIC_OVER) -- the offered pet's card at the top of the list
		end
		focusPet = nil
	end
	scroll.CanvasPosition = Vector2.new(0, math.min(scrollY, math.max(total - viewH, 0)))
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scrollY = scroll.CanvasPosition.Y
	end)
	if Pets._fresh then
		Pets._fresh = false
		Kit.stagger(cards, SC.STAGGER or 0.04, nil, 0.1) -- the cards arrive one after another once per open
	end
	return viewH, first
end

function Pets.build()
	if not Hud.root() then
		return
	end
	modal = Hud.modal("Pets", { title = SECTION().title, width = 780 })
end

function Pets.refresh()
	if modal and modal.isOpen() then
		modal.refresh()
	end
end

-- opts (M7 W2, from Ui/PetTile): { pet = petId, offer = offerKey, stack = true } = the card of `pet` at the top, BUY there carries `offer`;
-- stack = open over the screen that holds the tile ("While you were away" stays under it, its COLLECT still there when the card is closed).
function Pets.open(opts)
	if typeof(opts) == "table" and typeof(opts.offer) == "string" and typeof(opts.pet) == "string" then
		offerKey, offerPet, offerAt, focusPet = opts.offer, opts.pet, os.clock(), opts.pet
	else
		opts = nil
		offerKey, offerPet, focusPet = nil, nil, nil
	end
	if not modal then
		Pets.build()
	end
	if not modal then
		return
	end
	local dw = designSize()
	modal.params.width = math.min(780, dw - 24) -- as Shop and Upgrades
	scrollY = 0
	modal.params.stack = if opts and opts.stack == true then true else nil
	Pets._fresh = not modal.isOpen()
	modal.open(function(body, m)
		return build(body, m)
	end)
end

function Pets.close()
	if modal then
		modal.close()
	end
end

function Pets.isOpen(): boolean
	return modal ~= nil and modal.isOpen()
end

-- ---------------------------------------------------------------- handlers (server messages; tables guarded, a missing field leaves the old value)

function Pets.onState(p)
	if typeof(p) ~= "table" then
		return
	end
	if typeof(p.owned) == "table" then
		owned = {}
		for _, id in ipairs(p.owned) do
			if typeof(id) == "string" then
				owned[id] = true
			end
		end
	end
	if typeof(p.shown) == "table" then
		shown = {}
		for _, id in ipairs(p.shown) do
			if typeof(id) == "string" then
				table.insert(shown, id)
			end
		end
	end
	pendingPrev = nil
	Pets.refresh()
end

function Pets.onResult(p)
	if typeof(p) ~= "table" then
		return
	end
	if p.ok == false then
		local S = SECTION()
		local text = S.reasons[p.reason or "bad"] or S.reasons.bad
		toast(Hud.fill(text, { max = maxFollow() }), "warn")
		if typeof(p.shown) == "table" then
			shown = table.clone(p.shown)
		elseif pendingPrev then
			shown = pendingPrev
		end
		wantFx = nil
	else
		if typeof(p.shown) == "table" then
			shown = table.clone(p.shown)
		end
		if wantFx and table.find(shown, wantFx) then
			fxPet = wantFx -- the card draws straight, the picture slams, a burst, the sticker hops (once)
		end
		wantFx = nil
	end
	pendingPrev = nil
	Pets.refresh()
end

function Pets.reset()
	owned, shown, pendingPrev = {}, {}, nil
	lastShow, lastBuy, buyCount, scrollY = 0, 0, 0, 0
	buyFn, sendFn = nil, nil
	offerKey, offerPet, focusPet, Pets.lastBuyOffer = nil, nil, nil, nil
	fxPet, wantFx, Pets.fxCount = nil, nil, 0
end

function Pets.start(_ctx: any)
	if not registered then
		registered = true
		Hud.onOpen("pets", Pets.open) -- handlers outlive Hud.build, so the slot is wired once
	end
	if not Hud.root() then
		return
	end
	Pets.build()
	for _, e in ipairs({ { "State", Pets.onState }, { "Result", Pets.onResult } }) do
		task.spawn(function()
			local ok, r = pcall(Net.get, "Pets", e[1])
			if ok and r then
				r.OnClientEvent:Connect(e[2])
			end
		end)
	end
	local c = ctl()
	if c and type(c.onChange) == "function" then
		c.onChange(Pets.refresh) -- a bought pass (Shop.State) redraws the card as OWNED
	end
end

return Pets
