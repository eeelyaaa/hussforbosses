--!nonstrict
-- Ui/BagPanel: the punching bag sign (brief system 2; ui-kit/phone-bag-panel.png), plain function version (M2-13).
-- M5 P5: the bag row (which bag, the next bag, an UPGRADES button to the Upgrades screen; nothing is bought with cash here), Auto Punch (toggle; BUY when the pass is not owned), Perfect Auto Punch (toggle,
-- or BUY; the row exists only for owners of Auto Punch or Perfect, brief "offered ... only to owners of Auto Punch").
--   BagPanel.open()  BagPanel.close()  BagPanel.isOpen()
-- A tile "BAG" appears in the tile row while the player stands on their own bag pad (the Interact prompt on the pad is M2-12's and calls open()).
-- Views only: Bag.BuyStrength / BuySpeed / AutoToggle / PerfectToggle carry no number; costs and levels come from Bag.State
-- (the server's). Perfect row polish and the real price are M2-20 (the BUY button sends Shop.Buy { key } and the server prompts).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Counters = require(script.Parent.Counters)
local Shop = require(script.Parent.Shop) -- M2-20: the Perfect Auto Punch price
local ScreenFun = require(script.Parent.ScreenFun)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names
local SC = Config.UiScreens.BAG
local FUN = Config.UiFun

local BagPanel = { AUTO_START = true }
local modal, tile = nil, nil
local state = { tier = nil, strengthLevel = 1, speedLevel = 1, autoOn = false, perfectOn = false, autoOwned = false, perfectOwned = false }
local cash = 0
local STRENGTH_CAP, SPEED_CAP = 30, 10

local function send(family: string, name: string, payload)
	task.spawn(function()
		local ok, r = pcall(Net.get, family, name)
		if ok then
			r:FireServer(payload or {})
		end
	end)
end

local function mult(v: number): string
	return if v < 10 then string.format("%.2f", v) elseif v < 100 then string.format("%.1f", v) else Counters.short(v)
end

local function ringTime(level: number): number
	local r = Config.Punch.RING
	return r[math.clamp(level, 1, #r)]
end

local toggle = ScreenFun.switch -- A-2 3.6: the knob slides in 0.10 s and pops; nothing is rebuilt

-- M5 P4: every row is a clean text well whose height follows its measured text (never cut at 640x300). Returns row, right slot, height.
local RIGHT_W = 140
local function row(body: Frame, y: number, iconKey: string, title: string, lines: string, rightW: number?)
	local rw = rightW or RIGHT_W
	local W = (modal and modal.params.width or 640) - 2 * U.panelPad
	local textW = W - 66 - rw - 18
	local titleH = math.max(22, Kit.measure(title, TY.name, 100000).Y)
	local bodyH = Kit.measure(lines, TY.small, textW, true).Y
	local th = math.max(U.buttonH, Kit.minDesign(U.touchMin))
	local h = math.max(66, 4 + titleH + 2 + bodyH + 8, th + 16)
	local r = Kit.Well(body, { name = "Row", size = UDim2.new(1, 0, 0, h), position = UDim2.fromOffset(0, y) })
	r.ZIndex = 3
	local icon = Kit.Icon(r, iconKey, { size = 44, position = UDim2.new(0, 10, 0.5, 0), anchor = Vector2.new(0, 0.5), standIn = C.hussRed })
	icon.ZIndex = 4
	local t = Kit.Text(r, { name = "Title", text = title, size = TY.name, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(66, 4), sizeU = UDim2.new(1, -66 - rw - 18, 0, titleH) })
	t.ZIndex = 4
	local d = Kit.Text(r, { name = "Body", text = lines, size = TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(66, 4 + titleH + 2), sizeU = UDim2.new(1, -66 - rw - 18, 0, bodyH) })
	d.TextWrapped = true
	d.TextYAlignment = Enum.TextYAlignment.Top
	d.ZIndex = 4
	local right = Instance.new("Frame")
	right.Name = "Right"
	right.BackgroundTransparency = 1
	right.AnchorPoint = Vector2.new(1, 0)
	right.Position = UDim2.new(1, -8, 0, 0)
	right.Size = UDim2.new(0, rw, 1, 0)
	right.ZIndex = 4
	right.Parent = r
	return r, right, h
end

local function buyButton(right: Frame, text: string, fill: Color3, enabled: boolean, fn, ink: boolean?)
	local th = math.max(U.buttonH, Kit.minDesign(U.touchMin))
	local b = Kit.Button(right, { name = "Buy", text = text, fill = fill, ink = ink, textSize = TY.button, size = UDim2.new(1, 0, 0, th), position = UDim2.new(0, 0, 0.5, -th / 2 - 2) })
	b.root.ZIndex = 4
	b.setEnabled(enabled)
	b.onActivated(fn)
	return b
end

-- M5 P5 (the manager: "we have both on upgrades tab and bag one only bag one"): the bag panel shows the bag only: which bag it is
-- (tier from Bag.State, its name from the skin), what Punch Strength does for it, the next bag, and an UPGRADES button that opens the
-- Upgrades screen, the one place cash is spent. The Auto Punch rows stay: they switch the bag's own behaviour and cost Robux, not cash.
local function build(body: Frame)
	local y = 0
	local first
	local sl = if typeof(state.strengthLevel) == "number" then state.strengthLevel else 1 -- a malformed Bag.State never breaks the panel (UI look pass)
	local per = Config.Bag.LEVELS_PER_TIER or 5
	local tier = if typeof(state.tier) == "number" then state.tier else Config.Bag.TIER(sl)
	local maxTier = math.min(#N.bags, Config.Bag.tierMax()) -- M7.5: seven names exist in the skin, the panel counts the bags that are live (BAG7 off = six, as today)
	local bagName = string.upper(N.bags[tier] or "")
	local title = Hud.fill(N.ui.bag.tierTitle, { name = bagName, n = tier, max = maxTier })
	local lines = Hud.fill(N.ui.bag.tierBody, { v = mult(Config.Bag.STRENGTH_VALUE(sl)), k = per })
	if tier < maxTier then
		lines ..= "\n" .. Hud.fill(N.ui.bag.nextTier, { name = N.bags[tier + 1] or "", n = tier * per + 1 })
	else
		lines ..= "\n" .. N.ui.bag.topTier
	end
	-- A-2 3.6: the corner icon, "Power per huss" as one big number, the next bag as a progress bar, UPGRADES with its icon
	if modal then
		ScreenFun.corner(modal, "bagPanel", SC.CORNER)
	end
	local W = (modal and modal.params.width or 640) - 2 * U.panelPad
	local th = math.max(SC.UPG_H, math.max(U.buttonH, Kit.minDesign(U.touchMin)))
	local heroW, upgW = 190, 150
	local midW = W - heroW - upgW - 44
	local needed = tier * per + 1
	local nextText = if tier < maxTier then Hud.fill(N.ui.bag.nextTier, { name = N.bags[tier + 1] or "", n = needed }) else N.ui.bag.topTier
	local titleH = math.max(22, Kit.measure(title, TY.name, heroW).Y)
	local bigH = Kit.textSize(FUN.TYPE.hero) + 8
	local perH = Kit.textSize(TY.small) + 6
	local barH = math.max(SC.BAR_H, Kit.textSize(TY.small) + 2)
	local nextH = Kit.measure(nextText, TY.small, midW, true).Y
	local h0 = math.max(8 + titleH + bigH + perH + 8, 8 + barH + 6 + nextH + 8, th + 16)
	local hero = Kit.Well(body, { name = "BagHero", size = UDim2.new(1, 0, 0, h0), position = UDim2.fromOffset(0, y) })
	hero.ZIndex = 3
	local tl = Kit.Text(hero, { name = "Title", text = title, size = TY.name, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(14, 6), sizeU = UDim2.fromOffset(heroW, titleH) })
	tl.TextWrapped = true
	tl.ZIndex = 4
	local big = Kit.Text(hero, { name = "Big", text = ScreenFun.word("multFmt", { n = mult(Config.Bag.STRENGTH_VALUE(sl)) }), size = FUN.TYPE.hero, color = C.hussRed, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(14, 6 + titleH), sizeU = UDim2.fromOffset(heroW, bigH) })
	big.ZIndex = 4
	local perL = Kit.Text(hero, { name = "PerHuss", text = ScreenFun.word("perHuss"), size = TY.small, body = true, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(14, 6 + titleH + bigH), sizeU = UDim2.fromOffset(heroW, perH) })
	perL.ZIndex = 4
	local frac = if tier >= maxTier then 1 else math.clamp((sl - 1 - (tier - 1) * per) / per, 0, 1)
	local barText = if tier >= maxTier then N.ui.bag.topTier else ScreenFun.word("bagBar", { a = sl, b = needed })
	local nb = Kit.ProgressBar(hero, { name = "NextBar", size = UDim2.fromOffset(midW, barH), position = UDim2.fromOffset(heroW + 20, 10), fill = C.plateBlue, value = 0, text = barText })
	nb.frame.ZIndex = 3
	nb.bar.ZIndex = 4
	nb.label.ZIndex = 5
	if BagPanel._fresh then
		BagPanel._fresh = false
		task.defer(function()
			if nb.frame.Parent then
				nb.set(frac, barText, true)
			end
		end)
	else
		nb.set(frac, barText, false)
	end
	local nxt = Kit.Text(hero, { name = "NextBag", text = nextText, size = TY.small, body = true, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(heroW + 20, 10 + barH + 6), sizeU = UDim2.fromOffset(midW, nextH) })
	nxt.TextWrapped = true
	nxt.TextYAlignment = Enum.TextYAlignment.Top
	nxt.ZIndex = 4
	local up = Kit.Button(hero, { name = "Upgrades", text = N.ui.bag.upgrades, fill = C.white, ink = true, textSize = TY.button, size = UDim2.fromOffset(upgW, th), position = UDim2.new(1, -(upgW + 10), 0.5, -th / 2 - 2) })
	up.root.ZIndex = 4
	local ui = Kit.Icon(up.face, "upgrade", { name = "UpgradeIcon", size = 28, position = UDim2.new(0, 8, 0.5, 0), anchor = Vector2.new(0, 0.5) })
	ui.ZIndex = 6
	up.label.Position = UDim2.fromOffset(34, 0)
	up.label.Size = UDim2.new(1, -34, 1, 0)
	up.onActivated(function()
		BagPanel.close()
		Hud.open("upgrades")
	end)
	first = up.face
	y += h0 + 6
	-- auto punch
	local _, right3, h3 = row(body, y, "bagPanel", N.ui.bag.auto, N.ui.bag.autoBody)
	if state.autoOwned then
		toggle(right3, state.autoOn, function(on)
			state.autoOn = on -- the server's Bag.State has the last word
			send("Bag", "AutoToggle", { on = state.autoOn })
		end)
	else
		buyButton(right3, N.ui.bag.buy, C.shopGold, true, function()
			Shop.buy("pass_auto_punch") -- NET-RATE-2: through the controller's pending gate, like every other buy button
		end, true)
	end
	y += h3 + 6
	-- perfect auto punch: only for owners of Auto Punch (or of Perfect itself)
	if state.autoOwned or state.perfectOwned then
		local _, right4, h4 = row(body, y, "bagPanel", N.ui.bag.perfect, N.ui.bag.perfectBody)
		if state.perfectOwned then
			toggle(right4, state.perfectOn, function(on)
				state.perfectOn = on
				send("Bag", "PerfectToggle", { on = state.perfectOn })
			end)
		else
			buyButton(right4, Shop.robux("pass_perfect_auto_punch"), C.shopGold, true, function()
				Shop.buy("pass_perfect_auto_punch") -- NET-RATE-2: the controller's pending gate
			end, true)
		end
		y += h4 + 6
	end
	return y - 6, first
end

function BagPanel.open()
	if not modal then
		return
	end
	local parts = Counters.parts()
	if parts then
		cash = parts.cash
	end
	BagPanel._fresh = not modal.isOpen()
	modal.open(function(body)
		return (build(body))
	end)
end

function BagPanel.close()
	if modal then
		modal.close()
	end
end

function BagPanel.isOpen()
	return modal ~= nil and modal.isOpen()
end

function BagPanel.onState(p)
	if typeof(p) ~= "table" then
		return
	end
	for _, k in ipairs({ "tier", "strengthLevel", "speedLevel", "autoOn", "perfectOn", "autoOwned", "perfectOwned", "nextStrengthCost", "nextSpeedCost" }) do
		state[k] = p[k] -- a missing cost is the cap (nil), as in the contract
	end
	if modal and modal.isOpen() then
		modal.refresh()
	end
end

function BagPanel.onProfile(p)
	if typeof(p) ~= "table" then
		return
	end
	if typeof(p.cash) == "number" then
		cash = p.cash
	end
	if typeof(p.strengthLevel) == "number" and state.nextStrengthCost == nil then
		state.strengthLevel = p.strengthLevel
	end
	if modal and modal.isOpen() then
		modal.refresh()
	end
end

function BagPanel.build()
	modal = Hud.modal("Bag", { title = N.ui.bag.title, width = 640 })
	-- M5 G2 (m5-design 10, M5-RU-1 patch): the BAG HUD tile goes; its slot is the Rewards tile. The panel still opens from the
	-- bag pad's prompt (open()) and from Upgrades. `tile` stays nil, so the pad loop below has nothing to show.
	tile = nil
end

function BagPanel.start(_ctx)
	if not Hud.root() then
		return
	end
	BagPanel.build()
	task.spawn(function()
		for _, e in ipairs({ { "Bag", "State", BagPanel.onState }, { "Profile", "Changed", BagPanel.onProfile } }) do
			local ok, r = pcall(Net.get, e[1], e[2])
			if ok then
				r.OnClientEvent:Connect(e[3])
			end
		end
	end)
end

return BagPanel
