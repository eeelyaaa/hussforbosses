--!nonstrict
-- Ui/StarterOffer: the Starter Pack offer SCREEN (brief system 13 and screen 9; ui-kit/phone-starter-pack.png), plain version (M2-20).
-- Controllers/Shop (M2-19) owns when: on Shop.Offer it calls show() until it returns true (boss panel closed, nothing blocking), then sends
-- Shop.OfferSeen once; on an owned pack it calls hide(). show() returns false (and the controller retries) while any other screen is open, and
-- true once drawn. Once a session: after it was drawn, show() returns false. BUY sends nothing itself: Shop.buy through the controller.
-- Contents: the cash and the Headbutt Ram with its income, the price on the BUY button, a close button. No countdown, no "% off", no struck-out
-- price, no urgent wording (brief, "No countdown, no '% off', no struck-out price").
--   StarterOffer.show(_) -> drawn   StarterOffer.hide()   StarterOffer.close()   StarterOffer.isOpen()
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Shop = require(script.Parent.Shop)
local Counters = require(script.Parent.Counters)
local function shopCtl()
	return require(script.Parent.Parent.Controllers.Shop)
end
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local KEY = "pass_starter_pack"
local StarterOffer = { AUTO_START = true }
local modal = nil
local shownThisSession = false
StarterOffer.slams = 0 -- the two cards' slams played (the check reads it)
local slamNext = false

-- M6 TXT (the manager, 2026-11-30: "if something is just text it should be transparent"; was M5 look review M5, a white text well): the
-- card's title is Montserrat Black caps, type.name, outlined white straight on the header (the header's own title, as Kit.Header draws it). The modal's own title label stays (hidden) so nothing that reads it breaks.
local function titleWell(m)
	if not (m and m.header and m.title) then
		return
	end
	local old = m.header:FindFirstChild("TitleWell")
	if old then
		old:Destroy()
	end
	local word = string.upper(N.ui.starter.title)
	local w = math.ceil(Kit.measure(word, TY.name, 400).X / (1 - (U.measureSlack or 0.06))) + 24
	local well = Kit.Well(m.header, { name = "TitleWell", bare = true, size = UDim2.fromOffset(w, 28), position = UDim2.new(0, 12, 0.5, 0), anchor = Vector2.new(0, 0.5) })
	well.ZIndex = m.header.ZIndex + 1
	local t = Kit.Text(well, { name = "Title", text = word, size = TY.name })
	Kit.strongStroke(t)
	t.ZIndex = well.ZIndex + 1
	m.title.Visible = false
end

local function build(body: Frame, m)
	titleWell(m)
	local W = modal.params.width - 2 * U.panelPad
	local gap = 8
	local th = math.max(U.buttonH, Kit.minDesign(U.touchMin))
	local colH = 130
	local half = (W - gap) / 2
	local cash = Kit.Plate(body, { name = "CashWell", fill = C.cashGreen, size = UDim2.fromOffset(half, colH), quiet = true })
	cash.ZIndex = 3
	local ci = Kit.Icon(cash, "cash", { size = 44, position = UDim2.new(0.5, 0, 0, 8), anchor = Vector2.new(0.5, 0), standIn = C.white })
	ci.ZIndex = 4
	local cv = Kit.Text(cash, { name = "Amount", text = N.ui.cashPrefix .. Kit.commas(Config.Shop.STARTER_CASH), size = TY.title, position = UDim2.fromOffset(4, 58), sizeU = UDim2.new(1, -8, 0, 30) })
	cv.ZIndex = 4
	local cl = Kit.Text(cash, { name = "Label", text = N.ui.starter.cash, size = TY.name, position = UDim2.fromOffset(4, 92), sizeU = UDim2.new(1, -8, 0, 24) })
	cl.ZIndex = 4

	local id = Config.Shop.STARTER_CREATURE
	local _, tier = string.match(id, "z(%d+)_t(%d+)")
	tier = tonumber(tier) or 4
	local ram = Kit.Plate(body, { name = "BossWell", fill = C.tier[tier], size = UDim2.fromOffset(half, colH), position = UDim2.fromOffset(half + gap, 0), quiet = true })
	ram.ZIndex = 3
	local nm = Kit.Text(ram, { name = "Name", text = string.upper(N.creatures[id] or id), size = TY.button, position = UDim2.fromOffset(4, 10), sizeU = UDim2.new(1, -8, 0, 28) })
	nm.ZIndex = 4
	local chip = Kit.Plate(ram, { name = "TierChip", fill = C.ink, size = UDim2.fromOffset(110, U.tierChipH), position = UDim2.new(0.5, -55, 0, 46), quiet = true, outline = U.wellOutlinePx })
	chip.ZIndex = 4
	local ct = Kit.Text(chip, { name = "Tier", text = string.upper(N.tiers[tier]), size = TY.small })
	ct.ZIndex = 5
	-- REL75-CASH (requirements/rel75-cash.md 2.2 item 6): the server's perSecond at level 1 (row x earn scale), two decimals below $1,000
	local income = (Config.Zones.INCOME[id] or 0) * Config.Income.EARN_SCALE
	local incomeText = if income < 1000 then string.format("%.2f", income) else Counters.short(income)
	local ev = Kit.Text(ram, { name = "Income", text = Hud.fill(N.ui.starter.earns, { n = N.ui.cashPrefix .. incomeText }), size = TY.title, position = UDim2.fromOffset(4, 46 + U.tierChipH + 12), sizeU = UDim2.new(1, -8, 0, 30) })
	ev.ZIndex = 4
	local y = colH + gap

	local noteH = math.max(34, math.ceil(Kit.measure(N.ui.starter.note, TY.small, W - 12).Y) + 4) -- REL-UI-1: measured heavy words on the studs
	local note = Kit.Bare(body, { name = "Note", fill = C.white, size = UDim2.new(1, 0, 0, noteH), position = UDim2.fromOffset(0, y), quiet = true, outline = U.wellOutlinePx })
	note.ZIndex = 3
	local nt = Kit.Text(note, { name = "Text", text = N.ui.starter.note, size = TY.small, color = C.ink, plain = true, body = true, position = UDim2.fromOffset(6, 0), sizeU = UDim2.new(1, -12, 1, 0) })
	nt.TextWrapped = true
	nt.ZIndex = 4
	y += noteH + gap

	local buy
	if Shop.owned(KEY) then
		-- M5 look review M5: OWNED is a tag, never a button (the Shop's green tilted tag with the tick; nothing to press)
		local tag = Kit.stamp(body, { name = "OwnedTag", text = N.ui.shop.owned, fill = C.cashGreen, height = math.max(30, th - 8), size = TY.button, deg = 3, position = UDim2.new(0.5, 0, 0, y + th / 2), anchor = Vector2.new(0.5, 0.5), still = true })
		tag.ZIndex = 4
		buy = { face = tag }
	else
		buy = Kit.Button(body, { name = "Buy", text = Hud.fill(N.ui.starter.buy, { n = Shop.price(KEY) or "?" }), fill = C.shopGold, ink = true, textSize = TY.button, size = UDim2.new(1, 0, 0, th), position = UDim2.fromOffset(0, y) })
		buy.root.ZIndex = 4
		buy.onActivated(function()
			shopCtl().buy(KEY)
		end)
	end
	if slamNext then
		-- A-2 3.4: the two cards slam in, 0.08 s apart, once as the offer opens (its close button stays full size)
		slamNext = false
		for i, card in ipairs({ cash, ram }) do
			task.delay(0.12 + (i - 1) * 0.08, function()
				if card.Parent then
					StarterOffer.slams += 1
					Kit.slam(card)
				end
			end)
		end
	end
	return y + th + 6, buy.face
end

local function screensClear(): boolean
	local layer = Hud.layer()
	if not layer or Hud.fightShowing() then
		return false
	end
	for _, c in ipairs(layer:GetChildren()) do
		if string.sub(c.Name, 1, 6) == "Modal_" then
			return false
		end
	end
	return true
end

function StarterOffer.show(_): boolean
	if not modal or shownThisSession or Shop.owned(KEY) then
		return false
	end
	if not screensClear() then
		return false
	end
	if Hud.tutorialHolds() then
		return false -- TUT-FIX-2: never over the tutorial (Controllers/Shop keeps asking, without counting the wait)
	end
	if shopCtl().owns(KEY) or shopCtl().starterPackGiven() then
		return false -- TUT-FIX-2: an offer for something owned never opens (the controller's answer, not only the screen's)
	end
	shownThisSession = true
	slamNext = true
	local root = Hud.root()
	modal.params.width = math.min(640, (root and root.Size.X.Offset or U.designW) - 24)
	modal.open(function(body, m)
		return build(body, m)
	end)
	return true
end

function StarterOffer.hide()
	StarterOffer.close()
end

function StarterOffer.reset() -- the check only: a new session
	shownThisSession = false
end

function StarterOffer.close()
	if modal then
		modal.close()
	end
end

function StarterOffer.isOpen(): boolean
	return modal ~= nil and modal.isOpen()
end

function StarterOffer.build()
	modal = Hud.modal("StarterOffer", { title = N.ui.starter.title, width = 640 })
end

function StarterOffer.start()
	if not Hud.root() then
		return
	end
	StarterOffer.build()
end

return StarterOffer
