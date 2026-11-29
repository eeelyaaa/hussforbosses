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
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local Pets = {}
Pets.AUTO_START = false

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
	local ok, why = fn(key)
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
			toast(Hud.fill(SECTION().limit, { max = maxFollow() }), "warn") -- the 4th tap says why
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
	return math.max(U.header, Kit.minDesign(U.touchMin) + 8)
end

local CARD_H_BASE = 112 -- name row, benefit, one-line well, then the buttons
local DESC_WELL_MIN = 40 -- the one-line well's height; M5 G0: grows to the measured description (TextFit at 640 x 300)
local PORTRAIT_W = 108

-- M5 G0 (M5-P45 TextFit fail): the DescWell's height for the widest description of every pet at this card width,
-- measured with Kit.measure at the text floor (the Desc label is the well minus 10 x 4), so no description is cut.
local function descWellH(cardW: number): number
	local S = SECTION()
	local cw = cardW - (8 + PORTRAIT_W + 8) - 8
	local h = DESC_WELL_MIN
	for _, petId in ipairs(Config.Pets.ORDER) do
		local text = S.desc[petId]
		if text and text ~= "" then
			h = math.max(h, math.ceil(Kit.measure(text, TY.small, cw - 10, true).Y) + 4)
		end
	end
	return h
end

local function cardH(wellH: number?): number
	return math.max(CARD_H_BASE + ((wellH or DESC_WELL_MIN) - DESC_WELL_MIN) + thH() + 8, 156)
end

local STRIP_H = 30

-- One card. Returns the card and its first pressable face (the gamepad's start).
local function card(parent: Instance, petId: string, x: number, y: number, w: number, h: number, wellH: number)
	local S = SECTION()
	local f = Kit.Plate(parent, { name = "Card_" .. petId, fill = C.panelGrey, size = UDim2.fromOffset(w, h), position = UDim2.fromOffset(x, y) }) -- M5 P4 (gui-designer): the card is a studded surface; its body text sits in the DescWell text well
	f.ZIndex = 3
	local pname = N.pets[petId] or petId
	local nm = Kit.Text(f, { name = "Name", text = string.upper(pname), size = TY.name, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(10, 4), sizeU = UDim2.new(1, -20, 0, 22) })
	nm.TextTruncate = Enum.TextTruncate.AtEnd
	nm.ZIndex = 4

	-- the portrait: the petCard ground (quiet stud tile: the manager's "no flat surface", M3-33-1) with the render on it, or while the id is 0 the same well carrying the pet's name
	local ground = C.petCard or Kit.lighten(C.panelGrey, 0.5)
	local pw, ph = PORTRAIT_W, h - 34 - 8
	local id = Skin.Icons[petId] -- Icons.pet_<id>; 0 until the portraits are uploaded
	local portrait
	if id and id ~= 0 then
		portrait = Kit.Plate(f, { name = "Portrait", fill = ground, size = UDim2.fromOffset(pw, ph), position = UDim2.fromOffset(8, 30), quiet = true, outline = U.wellOutlinePx })
		local pic = Kit.Icon(portrait, petId, { name = "Pic", size = pw - 8, position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5) })
		pic.ZIndex = 5
	else
		portrait = Kit.Plate(f, { name = "Portrait", fill = ground, size = UDim2.fromOffset(pw, ph), position = UDim2.fromOffset(8, 30), quiet = true, outline = U.wellOutlinePx })
		local t = Kit.Text(portrait, { name = "PortraitName", text = string.upper(pname), size = TY.name, color = C.ink, plain = true })
		t.TextWrapped = true
		t.ZIndex = 5
	end
	portrait.ZIndex = 4

	local cx = 8 + pw + 8
	local cw = w - cx - 8
	local ben = Kit.Text(f, { name = "Benefit", text = S.benefit[petId] or "", size = TY.button, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(cx, 30), sizeU = UDim2.fromOffset(cw, 24) })
	ben.TextTruncate = Enum.TextTruncate.AtEnd
	ben.ZIndex = 4
	local well = Kit.Plate(f, { name = "DescWell", fill = C.white, size = UDim2.fromOffset(cw, wellH), position = UDim2.fromOffset(cx, 56), quiet = true, outline = U.wellOutlinePx })
	well.ZIndex = 4
	local d = Kit.Text(well, { name = "Desc", text = S.desc[petId] or "", size = TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(5, 2), sizeU = UDim2.new(1, -10, 1, -4) })
	d.TextWrapped = true
	d.TextTruncate = Enum.TextTruncate.AtEnd
	d.ZIndex = 5

	local by = 56 + wellH + 6
	local th = thH()
	local first = nil
	if Pets.owned(petId) then
		local tagW = 100
		local tag = Kit.Plate(f, { name = "OwnedTag", fill = C.shopGold, size = UDim2.fromOffset(tagW, th), position = UDim2.fromOffset(cx, by), quiet = true })
		tag.ZIndex = 4
		local tt = Kit.Text(tag, { name = "Text", text = S.owned, size = TY.button, color = C.ink, plain = true })
		tt.ZIndex = 6
		local on = Pets.following(petId)
		local b = Kit.Button(f, { name = "Follow", text = on and S.followOn or S.follow, fill = on and C.plateBlue or C.white, ink = not on, textSize = TY.name, size = UDim2.fromOffset(cw - tagW - 8, th), position = UDim2.fromOffset(cx + tagW + 8, by) })
		b.root.ZIndex = 4
		b.onActivated(function()
			local ok, why = Pets.toggle(petId)
			if not ok and (why == "limit" or why == "rate") then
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
	return f, first
end

local function layout(scroll: ScrollingFrame, W: number)
	local gap = 8
	local cols = 2
	local cw = math.floor((W - gap * (cols - 1)) / cols)
	local wellH = descWellH(cw)
	local ch = cardH(wellH)
	local first = nil
	local rows = 0
	for i, petId in ipairs(Config.Pets.ORDER) do
		local col = (i - 1) % cols
		local row = (i - 1) // cols
		rows = math.max(rows, row + 1)
		local _, face = card(scroll, petId, col * (cw + gap), row * (ch + gap), cw, ch, wellH)
		first = first or face
	end
	return rows * (ch + gap) - gap, first
end

local function build(body: Frame, m)
	local S = SECTION()
	local w = m.params.width
	local inner = w - 2 * U.panelPad
	-- M5 G2: with UNFOLLOW ALL beside it the hint wraps; the strip is as tall as the wrapped hint at the text floor
	local bwAll = if #shown > 0 and S.unfollowAll then math.ceil(Kit.measure(S.unfollowAll, TY.small, 300).X) + 28 else 0
	local hintW = inner - 212 - (if bwAll > 0 then bwAll + 8 else 0)
	local hintH = math.ceil(Kit.measure(Hud.fill(S.hint, { max = maxFollow() }), TY.small, hintW, true).Y) + 4
	local stripH = math.max(STRIP_H, thH(), hintH)
	-- the strip: how many follow, and the one rule
	local strip = Kit.Plate(body, { name = "Strip", fill = C.white, size = UDim2.fromOffset(inner, stripH), quiet = true, outline = U.wellOutlinePx })
	strip.ZIndex = 3
	local count = Kit.Text(strip, { name = "Count", text = Hud.fill(S.following, { n = #shown, max = maxFollow() }), size = TY.name, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(8, 0), sizeU = UDim2.fromOffset(190, stripH) })
	count.ZIndex = 4
	local hint = Kit.Text(strip, { name = "Hint", text = Hud.fill(S.hint, { max = maxFollow() }), size = TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(204, 0), sizeU = UDim2.new(1, -212, 1, 0) })
	hint.TextWrapped = true -- M5 G2 (was truncated at the end)
	hint.ZIndex = 4
	if #shown > 0 and S.unfollowAll then
		-- UNFOLLOW ALL (P1): shown only while something follows; the hint gives it the room
		local bw = bwAll
		hint.Size = UDim2.new(1, -(212 + bw + 8), 1, 0)
		local ub = Kit.Button(strip, { name = "UnfollowAll", text = S.unfollowAll, fill = C.white, ink = true, textSize = TY.small, size = UDim2.fromOffset(bw, stripH - 6), position = UDim2.new(1, -(bw + 4), 0, 1) })
		ub.root.ZIndex = 5
		ub.onActivated(function()
			Pets.unfollowAll()
		end)
	end

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Scroll"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Position = UDim2.fromOffset(0, stripH + 6)
	scroll.ZIndex = 3
	scroll.Parent = body
	local total, first = layout(scroll, inner - 12)
	local _, dh = designSize()
	local ins = Kit.safeInsets()
	local avail = dh - 2 * math.max(ins.top, ins.bottom) - headerH() - 2 * U.panelPad - stripH - 6 - 12
	local viewH = math.max(math.min(total, avail), 120)
	scroll.Size = UDim2.fromOffset(inner, viewH)
	scroll.CanvasSize = UDim2.fromOffset(0, total)
	scroll.CanvasPosition = Vector2.new(0, math.min(scrollY, math.max(total - viewH, 0)))
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scrollY = scroll.CanvasPosition.Y
	end)
	return stripH + 6 + viewH, first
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

function Pets.open()
	if not modal then
		Pets.build()
	end
	if not modal then
		return
	end
	local dw = designSize()
	local ins = Kit.safeInsets()
	modal.params.width = math.min(780, dw - 24 - ins.left - ins.right)
	scrollY = 0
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
	elseif typeof(p.shown) == "table" then
		shown = table.clone(p.shown)
	end
	pendingPrev = nil
	Pets.refresh()
end

function Pets.reset()
	owned, shown, pendingPrev = {}, {}, nil
	lastShow, lastBuy, buyCount, scrollY = 0, 0, 0, 0
	buyFn, sendFn = nil, nil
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
