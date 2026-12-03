if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M2-20 plain screens C check (gui-designer). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensC.lua")
-- Builds the HUD and the wave C screens (shop, Lucky Spin, Starter Pack offer, the bag panel's Perfect Auto Punch row) into StarterGui at five
-- viewports, drives each with the contract's payloads through the modules' own handlers (Shop.onState / onQuotes / onProfile, Spin.onResult,
-- StarterOffer.onOffer: no remote, no hook, no purchase), reads layout back in screen px.
-- M3-33: every surface in the shop, spin and offer carries the stud tile (strictStuds below, wells and chips included); the Pets card replaces the three pet passes.
-- On-screen mode: set workspace attribute ScreensCShow to
--   shop | shopNoAuto | shopRestricted | spin | spinNone | spinResult | spinRestricted | starter | bag | bagNoAuto
-- (and ScreensCVp to phone | small | tablet | desktop | desktop2); the run builds that one screen, LEAVES it in StarterGui for a look, and clears
-- both attributes (nothing is left armed). Run once more with neither set to remove it.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPS = StarterPlayer:WaitForChild("StarterPlayerScripts")
local Ui = SPS:WaitForChild("Ui")
local ShopCtl = require(SPS.Controllers.Shop) -- the M2-19 controller the screens are views over (driven through its _on* seams, never a remote)
local SpinCtl = require(SPS.Controllers.Spin)
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Shop = require(Ui.Shop)
local Spin = require(Ui.Spin)
local StarterOffer = require(Ui.StarterOffer)
local BagPanel = require(Ui.BagPanel)
local Toasts = require(Ui.Toasts)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Ids = require(Shared.Ids)
local SpinTable = require(Shared.SpinTable)
local Config = require(Shared.Config)
local U, C, N = Skin.Tokens.ui, Skin.Tokens.colors, Skin.Names

local VPS = {
	{ name = "phone 874x402", key = "phone", vp = Vector2.new(874, 402), mouse = false },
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
		print(("ScreensC: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end
local function rect(root, obj)
	local p = obj.AbsolutePosition - root.AbsolutePosition
	return { x0 = p.X, y0 = p.Y, x1 = p.X + obj.AbsoluteSize.X, y1 = p.Y + obj.AbsoluteSize.Y }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function fmt(r)
	return ("x %.0f..%.0f y %.0f..%.0f"):format(r.x0, r.x1, r.y0, r.y1)
end
local function shown(o, stop)
	local p = o
	while p and p ~= stop do
		if p:IsA("GuiObject") and not p.Visible then
			return false
		end
		p = p.Parent
	end
	return true
end

-- M3-33: no flat surface (manager 2026-11-26). Stricter than Kit.studAudit: wells, chips, tags and glyph plates count too. Every Frame / TextButton with an ink
-- UIStroke, 20 px or more both ways, must hold a "Studs" child; only the kit's lips, hit areas and dims are exempt. Returns checked, flat (names).
local function strictStuds(container)
	local checked, flat = 0, {}
	for _, d in ipairs(container:GetDescendants()) do
		if (d:IsA("Frame") or d:IsA("TextButton")) and d:FindFirstChildWhichIsA("UIStroke") and d.AbsoluteSize.X >= 20 and d.AbsoluteSize.Y >= 20
			and d.Name ~= "Lip" and d.Name ~= "Hit" and d.Name ~= "Dim" and d.Name ~= "Inset" and d:GetAttribute("TextWell") ~= true then -- M5 P4: text wells are clean on purpose
			checked += 1
			if not d:FindFirstChild("Studs") then
				table.insert(flat, d:GetFullName())
			end
		end
	end
	return checked, flat
end
local studTotal, studOk = 0, 0
local function studCheck(tag, container)
	local n, flat = strictStuds(container)
	studTotal += n
	studOk += n - #flat
	check(n > 0 and #flat == 0, tag .. ": every surface carries the stud tile (" .. (n - #flat) .. " of " .. n .. ")", flat[1])
	local k = Kit.studAudit(container)
	check(#k.flat == 0, tag .. ": Kit.studAudit finds no flat surface", k.flat[1])
end

local smallest = math.huge
-- every shown label under `container`: text >= 13 px on screen, fits its box, inside its parent (cards and wells), every shown button >= 43.5 px.
-- Content inside the scrolling list is checked against its own card, not the screen (the list scrolls).
local function audit(tag, root, container, touch, noStuds)
	if not noStuds then
		studCheck(tag, container)
	end
	for _, o in ipairs(container:GetDescendants()) do
		if o:IsA("TextLabel") and o.Text ~= "" and shown(o, root) then
			local px = o.TextSize * Kit.scale()
			smallest = math.min(smallest, px)
			local short = string.sub(o.Text, 1, 28):gsub("\n", "|")
			check(px >= 13, tag .. ": text size " .. o.Name, ("%.1f px"):format(px))
			if o.TextWrapped then
				check(o.TextBounds.Y <= o.AbsoluteSize.Y + 1.5, tag .. ": wrapped label fits " .. o.Name .. " '" .. short .. "'", ("%.0f > %.0f"):format(o.TextBounds.Y, o.AbsoluteSize.Y))
			else
				check(o.TextBounds.X <= o.AbsoluteSize.X + 1.5 and o.TextBounds.Y <= o.AbsoluteSize.Y + 1.5, tag .. ": label fits " .. o.Name .. " '" .. short .. "'", ("%.0f x %.0f in %.0f x %.0f"):format(o.TextBounds.X, o.TextBounds.Y, o.AbsoluteSize.X, o.AbsoluteSize.Y))
			end
			local par = o.Parent
			if par and par:IsA("GuiObject") and not par:IsA("ScrollingFrame") then
				local lr, pr = rect(root, o), rect(root, par)
				check(lr.x0 >= pr.x0 - 1.5 and lr.x1 <= pr.x1 + 1.5 and lr.y0 >= pr.y0 - 1.5 and lr.y1 <= pr.y1 + 1.5, tag .. ": label inside its box " .. o.Name .. " '" .. short .. "'", fmt(lr) .. " in " .. fmt(pr))
			end
		elseif o:IsA("TextButton") and o.Name == "Face" and shown(o, root) then
			local r = rect(root, o)
			check(r.y1 - r.y0 >= 43.5 or not touch, tag .. ": touch target " .. o.Parent.Name, ("%.1f px tall"):format(r.y1 - r.y0))
			check(r.x1 - r.x0 >= 43.5 or not touch, tag .. ": touch target wide " .. o.Parent.Name, ("%.1f px wide"):format(r.x1 - r.x0))
		end
	end
end

local function disabled(frame, name)
	local b = frame and frame:FindFirstChild(name, true)
	local face = b and b:FindFirstChild("Face")
	return face ~= nil and face.BackgroundColor3 == C.disabledGrey
end
local function btnText(frame, name)
	local b = frame and frame:FindFirstChild(name, true)
	local face = b and b:FindFirstChild("Face")
	return face and face.Label.Text or ""
end
-- M5 UF-1: an owned pass is a tilted cash-green tag with the done tick where the button was (the Buy button stays in the tree, hidden)
local function ownedTag(card)
	local t = card and card:FindFirstChild("OwnedTag")
	local b = card and card:FindFirstChild("Buy")
	return t ~= nil and t.BackgroundColor3 == C.cashGreen and t.BackgroundColor3 ~= C.shopGold and t:FindFirstChild("Done") ~= nil and b ~= nil and b.Visible == false
end
local function modalFrame(name)
	return Hud.layer() and Hud.layer():FindFirstChild("Modal_" .. name)
end

local started = false
local function ST(st) -- Shop.State
	ShopCtl._onState(st)
	SpinCtl._onState(st)
end
local function PR(p) -- Profile.Changed
	ShopCtl._onProfile(p)
	SpinCtl._onProfile(p)
	Shop.onProfile(p)
end
local function setup(v)
	ShopCtl._reset(); SpinCtl._reset()
	ShopCtl._noSend(true); SpinCtl._noSend(true) -- nothing reaches a remote, no prompt, no purchase
	StarterOffer.reset()
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	Shop.build()
	Hud.tile("shop", N.ui.tiles.shop, 1, ShopCtl.toggle) -- the controller builds this tile in the game (Names.ui.tiles.shop)
	if not started and not ShopCtl._screensCWired then -- listeners stay on the cached controller: wire once per sync
		started = true
		ShopCtl._screensCWired = true
		ShopCtl.onChange(Shop.refresh)
		ShopCtl.onGrant(Shop.onGrant)
	end
	Hud.tile("rebirth", N.ui.tiles.rebirth, 2, function() end)
	Hud.tile("settings", N.ui.tiles.settings, 3, function() end)
	Hud.tile("bag", N.ui.tiles.bag, 4, function() end)
	Toasts.build(root)
	Spin.build()
	if not SpinCtl._screensCWired then
		SpinCtl._screensCWired = true
		SpinCtl.onResult(Spin.onResult)
		SpinCtl.onChange(Spin.refresh)
	end
	StarterOffer.build()
	BagPanel.build()
	task.wait()
	return root
end

local QUOTES = { packs = {
	product_cash_small = { amount = 4500, quoteKey = "q1", expiresAt = workspace:GetServerTimeNow() + 300 },
	product_cash_medium = { amount = 18000, quoteKey = "q2", expiresAt = workspace:GetServerTimeNow() + 300 },
	product_cash_large = { amount = 72000, quoteKey = "q3", expiresAt = workspace:GetServerTimeNow() + 300 },
	product_cash_huge = { amount = 216000, quoteKey = "q4", expiresAt = workspace:GetServerTimeNow() + 300 },
} }
local function state(passes, restricted, starterGiven)
	return { passes = passes, policy = { randomItemsRestricted = restricted }, starterPackGiven = starterGiven or false, promptOpen = false }
end
local function drive(show)
	Shop.setPlot(nil)
	ShopCtl._onQuotes(QUOTES)
	local owned = { pass_auto_punch = true, pass_2x_power = true }
	if show == "shopNoAuto" or show == "bagNoAuto" then
		owned = { pass_2x_power = true }
	end
	ST(state(owned, show == "shopRestricted" or show == "spinRestricted"))
	PR({ boughtCash = 5000, spinTickets = if show == "spinNone" then 0 else 2, zonesBeaten = if show == "spinNone" then {} else { 1, 2 } })
	if show == "shop" or show == "shopNoAuto" or show == "shopRestricted" then
		ShopCtl.open()
	elseif show == "spin" or show == "spinNone" or show == "spinResult" or show == "spinRestricted" then
		SpinCtl.selectZone(1)
		SpinCtl.open()
		if show == "spinResult" then
			SpinCtl._onResult({ ok = true, zone = 1, creatureId = "z1_t3", tier = 3, uid = "u1" })
		end
	elseif show == "starter" then
		StarterOffer.show(true)
	elseif show == "bag" or show == "bagNoAuto" then
		BagPanel.onState({ strengthLevel = 1, speedLevel = 1, autoOn = false, perfectOn = false, autoOwned = show == "bag", perfectOwned = false, nextStrengthCost = 100, nextSpeedCost = 200 })
		BagPanel.open()
	end
end

local show = workspace:GetAttribute("ScreensCShow")
local vpKey = workspace:GetAttribute("ScreensCVp")
workspace:SetAttribute("ScreensCShow", nil) -- consumed: never left armed
workspace:SetAttribute("ScreensCVp", nil)
if type(show) == "string" and show ~= "" then
	local v = VPS[1]
	for _, c in ipairs(VPS) do if c.key == (vpKey or "phone") then v = c end end
	setup(v)
	drive(show)
	print(("ScreensC: left %s on screen at %s (run again with neither attribute set to remove it)"):format(show, v.name))
else
	local ok, err = pcall(function()
		-- 2x Power, 2x Cash and Fast Carry are sold as pets now (Ui/Pets): the shop has the Pets card instead of those three cards
		local PET_PASSES = { "pass_2x_power", "pass_2x_cash", "pass_fast_carry" }
		for _, k in ipairs(Ids.PET_PASSES_NEW) do table.insert(PET_PASSES, k) end -- W3: the four new pet passes are in Ids.PASSES; sold on the Pets screen
		local EXPECT_CARDS = {}
		for _, k in ipairs(Ids.SHOP_KEYS) do
			if not table.find(Ids.SPIN_PRODUCTS, k) and not table.find(PET_PASSES, k) then
				EXPECT_CARDS[k] = true
			end
		end
		EXPECT_CARDS.pets_card = true
		EXPECT_CARDS.pass_auto_collect = nil -- ACP-UI: drawn only while its flag is on (its own block below; absent in the rows above, where the flag copy is off)
		local function noPetPassCards(keys, tag)
			for _, k in ipairs(PET_PASSES) do
				check(keys[k] == nil, tag .. ": no card for " .. k .. " (a pet, not listed twice)")
			end
		end
		local function cardKeys(frame)
			local out, n = {}, 0
			for _, o in ipairs(frame:GetDescendants()) do
				if o.Name:sub(1, 5) == "Card_" then
					out[o.Name:sub(6)] = o
					n += 1
				end
			end
			return out, n
		end

		for _, v in ipairs(VPS) do
			local tag = v.name
			local touch = not v.mouse
			local root = setup(v)
			local rr = rect(root, root)

			-- ===================================================== before Shop.State arrives (fresh controller): no spin UI
			do
				check(Shop.restricted() and not SpinCtl.available(), tag .. ": before State the controllers count the player as restricted")
				ShopCtl.open()
				task.wait()
				local f0 = modalFrame("Shop")
				local k0, n0 = cardKeys(f0)
				check(k0.spin_card == nil and n0 == 8, tag .. ": before State: no Spin card (8 cards: Auto Punch, Extra Spots, Starter Pack, Pets, 4 packs)", n0)
				local w0 = {}
				for _, o in ipairs(f0:GetDescendants()) do
					if o:IsA("TextLabel") then table.insert(w0, string.lower(o.Text)) end
				end
				check(not table.concat(w0, " "):find("spin") and not table.concat(w0, " "):find("odds"), tag .. ": before State: no spin wording in the shop")
				SpinCtl.open()
				Spin.open()
				task.wait()
				check(modalFrame("Spin") == nil and not Spin.isOpen(), tag .. ": before State: the Spin screen does not open")
				ShopCtl.close()
			end

			-- ===================================================== the shop, an Auto Punch owner
			Shop.setPlot(nil)
			ShopCtl._onQuotes(QUOTES)
			ST(state({ pass_auto_punch = true, pass_2x_power = true }, false))
			PR({ boughtCash = 5000, spinTickets = 2, zonesBeaten = { 1, 2 } })
			check(Hud.layer() ~= nil and root:FindFirstChild("Tiles") and root.Tiles:FindFirstChild("Tile_shop") ~= nil, tag .. ": SHOP tile in the tile row")
			ShopCtl.open()
			task.wait()
			local f = modalFrame("Shop")
			check(f ~= nil and Shop.isOpen(), tag .. ": shop opens")
			if f then
				local keys, n = cardKeys(f)
				check(n == 10, tag .. ": 10 cards (4 passes with Perfect + the Pets card + 4 packs + the Lucky Spin card), Auto Punch owner", n)
				noPetPassCards(keys, tag)
				check(keys.pets_card ~= nil and btnText(keys.pets_card, "Buy") == "SEE THE PETS" and not disabled(keys.pets_card, "Buy"), tag .. ": the Pets card opens the Pets screen (SEE THE PETS, enabled)", btnText(keys.pets_card, "Buy"))
				check(keys.pets_card.Title.Text == "PETS", tag .. ": Pets card title")
				check(#f:GetDescendants() > 0 and print(("ScreensC: %s shop instances %d"):format(tag, #f:GetDescendants())) == nil, tag .. ": shop instance count measured")
				for k in pairs(EXPECT_CARDS) do
					check(keys[k] ~= nil, tag .. ": card for " .. k)
				end
				check(keys.spin_card ~= nil, tag .. ": Lucky Spin card shown (not restricted)")
				-- M5 UF-1 (A-2 3.4): the featured banner first, big icons over the cards' tops, amount stickers on the cash packs, no timer / % off / pulse
				local ban = f:FindFirstChild("Featured", true)
				check(ban ~= nil and ban.BackgroundColor3 == C.shopGold and ban:FindFirstChild("Ribbon") ~= nil and ban:FindFirstChild("Icon") ~= nil and ban.Icon.Rotation ~= 0 and math.abs(ban.Ribbon.Rotation) <= 8, tag .. ": a gold featured banner with a tilted ribbon and a tilted icon over its top")
				check(ban ~= nil and ban:FindFirstChild("Buy") ~= nil and ban.Buy.Face:GetAttribute("PressTween") == true and ban.Buy:FindFirstChild("Pulse") == nil, tag .. ": the banner's price button squashes on press and never pulses (a Robux button)")
				local bt = {}
				for _, d in ipairs(ban and ban:GetDescendants() or {}) do if d:IsA("TextLabel") then table.insert(bt, string.lower(d.Text)) end end
				local bj = table.concat(bt, " ")
				check(not bj:find("%%") and not bj:find(" off") and not bj:find("%d:%d%d") and not bj:find("sale"), tag .. ": the banner has no timer, no % off, no sale word", bj)
				local ic = keys.product_cash_small and keys.product_cash_small:FindFirstChild("Icon")
				check(ic ~= nil and ic.Size.X.Offset == Config.UiScreens.SHOP.ICON and ic.Position.Y.Offset == -Config.UiScreens.SHOP.ICON_OVER, tag .. ": card icons are 80 px and hang 8 px over the card's top")
				local st = keys.product_cash_small and keys.product_cash_small:FindFirstChild("AmountSticker")
				check(st ~= nil and st.BackgroundColor3 == C.cashGreen and math.abs(st.Rotation) <= 8, tag .. ": a cash pack's amount is a cash-green tilted sticker on its icon")
				-- a purchase answered ok: one GOT IT! card (a resent Grant inside a second is the same purchase)
				local g0 = Shop.grants
				ShopCtl._onGrant({ key = "product_cash_large", ok = true, amount = 72000 })
				ShopCtl._onGrant({ key = "product_cash_large", ok = true, amount = 72000 })
				task.wait(0.3)
				-- M5 G3: celebrations queue in Kit across HUD rebuilds (an earlier viewport's card can hold the queue in edit mode): the
				-- card is drawn now, or queued behind the active one (the look itself is on the on-screen list)
				local Kit = require(game:GetService("StarterPlayer").StarterPlayerScripts.Ui.Kit)
				check(Shop.grants == g0 + 1 and Hud.topLayer() ~= nil and (Hud.topLayer():FindFirstChild("Celebrate") ~= nil or Kit.celebrateActive()), tag .. ": Shop.Grant ok shows one purchase card (drawn or queued)", Shop.grants - g0)
				-- M5 G3: a Grant refreshes the open shop (a new frame): read the rows below from the frame on screen now
				f = modalFrame("Shop") or f
				keys = cardKeys(f)
				check(f:FindFirstChild("BoughtCash", true) ~= nil, tag .. ": the bought-cash well")
				check(f:FindFirstChild("BoughtCash", true).Value.Text == "$5,000", tag .. ": bought cash $5,000", f:FindFirstChild("BoughtCash", true).Value.Text)
				-- the three spin products complete the 14: their buttons are on the Spin screen (below)
				local function cb(k) return btnText(keys[k], "Buy") end
				local function cdis(k) return disabled(keys[k], "Buy") end
				check(ownedTag(keys.pass_auto_punch), tag .. ": Auto Punch shows the cash-green OWNED tag with the done tick (no grey button; gold means Robux)")
				check(cb("pass_perfect_auto_punch") == "R$ 399" and not cdis("pass_perfect_auto_punch"), tag .. ": Perfect Auto Punch R$ 399 for an Auto Punch owner", cb("pass_perfect_auto_punch"))
				local want = { pass_extra_spots = 249, pass_starter_pack = 99 }
				for k, p in pairs(want) do
					check(cb(k) == "R$ " .. p and not cdis(k), tag .. ": " .. k .. " R$ " .. p, cb(k))
				end
				check(cb("product_cash_small") == "$4,500  R$ 29", tag .. ": small pack amount and price", cb("product_cash_small"))
				check(cb("product_cash_medium") == "$18K  R$ 79", tag .. ": medium pack", cb("product_cash_medium"))
				check(cb("product_cash_large") == "$72K  R$ 199", tag .. ": large pack", cb("product_cash_large"))
				check(cb("product_cash_huge") == "$216K  R$ 399", tag .. ": huge pack", cb("product_cash_huge"))
				check(cb("spin_card") == "SEE THE ODDS" and not cdis("spin_card"), tag .. ": Lucky Spin card SEE THE ODDS")
				-- text from the skin: titles
				check(keys.pass_extra_spots.Title.Text == "EXTRA SPOTS" and keys.product_cash_medium.Title.Text == "MEDIUM CASH PACK", tag .. ": card titles from the skin", keys.pass_extra_spots.Title.Text)
				check(keys.pass_starter_pack.DescWell.Desc.Text == "$100,000 and a Headbutt Ram. Kept through rebirth.", tag .. ": Starter Pack text (REL75-SP-1)", keys.pass_starter_pack.DescWell.Desc.Text)
				-- the list scrolls and ends inside its canvas
				local sc = f:FindFirstChild("Scroll", true)
				local lastY = 0
				for _, o in pairs(keys) do
					lastY = math.max(lastY, o.Position.Y.Offset + o.Size.Y.Offset)
				end
				check(sc ~= nil and sc.CanvasSize.Y.Offset >= lastY, tag .. ": canvas holds every card", sc and sc.CanvasSize.Y.Offset)
				local pr = rect(root, f.Panel)
				check(pr.x0 >= -0.5 and pr.y0 >= -0.5 and pr.x1 <= rr.x1 + 0.5 and pr.y1 <= rr.y1 + 0.5, tag .. ": shop panel inside the screen", fmt(pr))
				check(f.Panel:FindFirstChild("Close", true) ~= nil, tag .. ": close button")
				audit(tag .. " shop", root, f, touch)
				-- the fresh quote is sent with a cash pack Buy; a card is a view: sending is Shop.buy (no remote in edit mode, so just no error)
				-- an expired quote greys the button
				ShopCtl._onQuotes({ packs = { product_cash_small = { amount = 4500, quoteKey = "q1", expiresAt = workspace:GetServerTimeNow() - 1 } } })
				task.wait()
				local f2 = modalFrame("Shop")
				local k2 = cardKeys(f2)
				check(btnText(k2.product_cash_small, "Buy") == "..." and disabled(k2.product_cash_small, "Buy"), tag .. ": no live quote: greyed, no amount")
				ShopCtl._onQuotes(QUOTES)
			end

			-- no Auto Punch: no Perfect card
			ST(state({ pass_2x_power = true }, false))
			task.wait()
			do
				local keys, n = cardKeys(modalFrame("Shop"))
				check(keys.pass_perfect_auto_punch == nil and n == 9, tag .. ": no Perfect Auto Punch card without Auto Punch", n)
				check(btnText(keys.pass_auto_punch, "Buy") == "R$ 249" and not disabled(keys.pass_auto_punch, "Buy"), tag .. ": Auto Punch buyable when not owned")
			end
			-- Perfect owned: it shows OWNED
			ST(state({ pass_auto_punch = true, pass_perfect_auto_punch = true }, false))
			task.wait()
			do
				local keys = cardKeys(modalFrame("Shop"))
				check(ownedTag(keys.pass_perfect_auto_punch), tag .. ": Perfect owned shows the OWNED tag")
			end
			-- Starter Pack given: OWNED
			ST(state({ pass_auto_punch = true }, false, true))
			task.wait()
			do
				local keys = cardKeys(modalFrame("Shop"))
				check(ownedTag(keys.pass_starter_pack), tag .. ": Starter Pack given shows the OWNED tag")
			end

			-- ===================================================== ACP-UI: the Auto Collect card (flag-gated; stand-in "AUTO" sticker icon; the passes row)
			do
				local FF = ReplicatedStorage:FindFirstChild("FeatureFlags")
				local madeFF = false
				if not FF then
					FF = Instance.new("Configuration"); FF.Name = "FeatureFlags"; FF.Parent = ReplicatedStorage; madeFF = true
				end
				local hadFlag = FF:GetAttribute("AUTO_COLLECT")
				local function flag(v) FF:SetAttribute("AUTO_COLLECT", v); Shop.refresh(); task.wait() end
				local function shopFrame() return modalFrame("Shop") end
				local function wordsOf(fr)
					local w = {}
					for _, o in ipairs(fr:GetDescendants()) do if o:IsA("TextLabel") then table.insert(w, string.lower(o.Text)) end end
					return table.concat(w, " ")
				end
				-- flag off (and an id of 0 / a missing remote changes nothing): no card, no sticker, no words, the other cards as before
				ST(state({ pass_auto_punch = true }, false))
				flag(false)
				local k0, n0 = cardKeys(shopFrame())
				check(k0.pass_auto_collect == nil and n0 == 10 and not wordsOf(shopFrame()):find("auto collect") and not wordsOf(shopFrame()):find("every 10 seconds"), tag .. ": AUTO_COLLECT flag off: no Auto Collect card, no words of it, the other 10 cards unchanged", n0)
				-- flag on, not owned, an Auto Punch owner: Auto Punch, Perfect, Auto Collect in one row, then Extra Spots...
				flag(true)
				local f1 = shopFrame()
				local k1, n1 = cardKeys(f1)
				local c = k1.pass_auto_collect
				check(c ~= nil and n1 == n0 + 1, tag .. ": flag on: the Auto Collect card is added (one more card)", n1)
				if c then
					local pr1, cr = rect(root, f1.Panel), rect(root, c)
					check(cr.x0 >= pr1.x0 - 0.5 and cr.x1 <= pr1.x1 + 0.5, tag .. ": the card is inside the shop panel (x)", fmt(cr) .. " in " .. fmt(pr1))
					check(c.Title.Text == "AUTO COLLECT", tag .. ": title from the skin", c.Title.Text)
					check(c.DescWell.Desc.Text == "Your boss pads' cash comes to you every 10 seconds while you're in the game.", tag .. ": line from the skin", c.DescWell.Desc.Text)
					check(c.BackgroundColor3 == C.cashGreen, tag .. ": card fill is the cash accent")
					check(btnText(c, "Buy") == "R$ 99" and not disabled(c, "Buy"), tag .. ": buy button R$ 99 (the skin's fallback), enabled", btnText(c, "Buy"))
					local ic, st = c:FindFirstChild("Icon"), c:FindFirstChild("AutoSticker")
					check(ic ~= nil and ic:IsA("ImageLabel") and ic.Image:find(tostring(Skin.Icons.autoCollect), 1, true) ~= nil and ic.Size.X.Offset == Config.UiScreens.SHOP.ICON, tag .. ": icon = the skin's autoCollect id (the cash icon for now), 80 px", ic and ic.Image)
					check(Skin.Icons.autoCollect == 77865582015880 and Skin.Icons.autoCollectSticker == false, tag .. ": the real icon id is wired and the AUTO sticker flag is off")
					local hadS0 = Skin.Icons.autoCollectSticker; Skin.Icons.autoCollectSticker = true; Shop.refresh(); task.wait(); do local f9 = cardKeys(shopFrame()).pass_auto_collect; st = f9 and f9:FindFirstChild("AutoSticker") end; c = cardKeys(shopFrame()).pass_auto_collect; cr = rect(root, c)
					check(st ~= nil and st.BackgroundColor3 == C.plateBlue and math.abs(st.Rotation) <= 8, tag .. ": the AUTO sticker is on the icon (plate blue, tilted)")
					local lab = st and st:FindFirstChildWhichIsA("TextLabel", true)
					check(lab ~= nil and lab.Text == N.ui.fun.autoSticker and lab.Text == "AUTO", tag .. ": the sticker's word comes from Names.ui.fun.autoSticker", lab and lab.Text)
					if st then
						local sr = rect(root, st)
						check(sr.x0 >= cr.x0 - 0.5 and sr.x1 <= cr.x1 + 0.5, tag .. ": the sticker stays inside the card", fmt(sr) .. " in " .. fmt(cr))
					end
					Skin.Icons.autoCollectSticker = hadS0; Shop.refresh(); task.wait(); f1 = shopFrame(); k1 = cardKeys(f1); c = k1.pass_auto_collect
					-- gamepad: the Buy face is a stop, and the passes row reads Auto Punch, Perfect, Auto Collect left to right (the engine walks by position)
					local face = c.Buy.Face
					local function cx(card) return card.AbsolutePosition.X end
					check(face:IsA("GuiButton") and face.Selectable == true and face.Active == true, tag .. ": gamepad: the Buy face is selectable")
					check(k1.pass_auto_punch and k1.pass_perfect_auto_punch and cx(k1.pass_auto_punch) < cx(k1.pass_perfect_auto_punch) and cx(k1.pass_perfect_auto_punch) < cx(c) and c:GetAttribute("ShopRow") == k1.pass_perfect_auto_punch:GetAttribute("ShopRow"), tag .. ": gamepad order: Auto Punch, Perfect Auto Punch, Auto Collect in one row")
					check(k1.pass_extra_spots and (k1.pass_extra_spots:GetAttribute("ShopRow") or 0) >= (c:GetAttribute("ShopRow") or 0), tag .. ": the cards after it keep their order (Extra Spots follows)")
				end
				audit(tag .. " shop + Auto Collect", root, f1, touch)
				-- the real price from Roblox's product info wins over the fallback
				ShopCtl._onPrices({ prices = { pass_auto_collect = 120 } })
				task.wait()
				check(btnText(cardKeys(shopFrame()).pass_auto_collect, "Buy") == "R$ 120", tag .. ": the price is Roblox's when it answered (R$ 120 stand-in)", btnText(cardKeys(shopFrame()).pass_auto_collect, "Buy"))
				ShopCtl._onPrices({ prices = {} })
				-- not an Auto Punch owner: the card sits after Auto Punch
				ST(state({}, false))
				task.wait()
				local k2 = cardKeys(shopFrame())
				check(k2.pass_auto_collect ~= nil and k2.pass_perfect_auto_punch == nil and k2.pass_auto_punch.AbsolutePosition.X < k2.pass_auto_collect.AbsolutePosition.X and k2.pass_auto_collect.AbsolutePosition.X < k2.pass_extra_spots.AbsolutePosition.X, tag .. ": without Auto Punch the card follows Auto Punch, before Extra Spots")
				-- owned: the cash-green OWNED tag, no buy button
				ST(state({ pass_auto_punch = true, pass_auto_collect = true }, false))
				task.wait()
				local k3 = cardKeys(shopFrame())
				check(ownedTag(k3.pass_auto_collect), tag .. ": owned shows the OWNED tag with the done tick")
				audit(tag .. " shop + Auto Collect owned", root, shopFrame(), touch)
				-- the sticker is removable by the one flag in Icons.lua: with it false, the card is the plain icon
				local hadSticker = Skin.Icons.autoCollectSticker
				Skin.Icons.autoCollectSticker = false
				ST(state({ pass_auto_punch = true }, false))
				task.wait()
				local k4 = cardKeys(shopFrame())
				check(k4.pass_auto_collect ~= nil and k4.pass_auto_collect:FindFirstChild("AutoSticker") == nil, tag .. ": autoCollectSticker = false removes the sticker (nothing else changes)")
				Skin.Icons.autoCollectSticker = hadSticker
				-- back: flag off again, the card goes
				ST(state({ pass_auto_punch = true }, false))
				flag(false)
				check(cardKeys(shopFrame()).pass_auto_collect == nil, tag .. ": flag off again: the card is gone")
				if madeFF then FF:Destroy() else FF:SetAttribute("AUTO_COLLECT", hadFlag) end
				Shop.refresh()
			end

			-- ===================================================== restricted: the Spin card, screen and spin products are gone, the rest unchanged
			ST(state({ pass_auto_punch = true }, false))
			task.wait()
			local before = cardKeys(modalFrame("Shop"))
			ST(state({ pass_auto_punch = true }, true))
			task.wait()
			local fr = modalFrame("Shop")
			local after, na = cardKeys(fr)
			check(after.spin_card == nil and na == 9 and after.pets_card ~= nil, tag .. ": restricted: no Spin card (9 cards, the Pets card stays)", na)
			for k in pairs(before) do
				if k ~= "spin_card" then
					check(after[k] ~= nil, tag .. ": restricted: card kept " .. k)
				end
			end
			local words = {}
			for _, o in ipairs(fr:GetDescendants()) do
				if o:IsA("TextLabel") then
					table.insert(words, string.lower(o.Text))
				end
			end
			local all = table.concat(words, " ")
			check(not all:find("spin") and not all:find("odds"), tag .. ": restricted: no spin wording in the shop")
			audit(tag .. " shop restricted", root, fr, touch)
			SpinCtl.open()
			task.wait()
			check(modalFrame("Spin") == nil and not Spin.isOpen(), tag .. ": restricted: the Spin screen does not open")
			ST(state({ pass_auto_punch = true }, false))
			check(not Shop.restricted(), tag .. ": restricted = false opens the Spin card")
			ShopCtl.close()

			-- ===================================================== the Spin screen
			PR({ spinTickets = 2, zonesBeaten = { 1, 2 } })
			SpinCtl.selectZone(1)
			SpinCtl.open()
			task.wait()
			local sf = modalFrame("Spin")
			check(sf ~= nil and Spin.isOpen(), tag .. ": Spin screen opens")
			if sf then
				local body = sf.Panel:FindFirstChild("Body", true) -- REL-UI-5: at 640 x 300 the taller touch header moves the body into the modal's BodyScroll: found wherever it is
				local kids = body:GetChildren()
				local idx = {}
				for i, o in ipairs(kids) do
					idx[o.Name] = i
				end
				-- the odds list comes first: six columns from SpinTable.ODDS, and every Buy / Spin button is made after them
				check(Spin.oddsListed(), tag .. ": the odds list is complete (6 outcomes, 100%)")
				local lastOdds, firstBtn = 0, math.huge
				for _, o in ipairs(SpinTable.ODDS) do
					local col = body:FindFirstChild("Outcome" .. o.tier)
					check(col ~= nil, tag .. ": outcome column " .. o.tier)
					if col then
						lastOdds = math.max(lastOdds, idx[col.Name])
						check(col.Percent.Text == o.percent .. "%", tag .. ": odds " .. o.tier .. " = SpinTable " .. o.percent .. "%", col.Percent.Text)
						local nm = col:FindFirstChild("Name")
						check(nm.Text == string.upper(N.creatures[Ids.creature(1, o.tier)]), tag .. ": outcome name zone 1 tier " .. o.tier, nm.Text)
						check(col.TierChip.Tier.Text == string.upper(N.tiers[o.tier]), tag .. ": tier chip " .. o.tier)
						check(col.BackgroundColor3 == C.tier[o.tier], tag .. ": tier colour " .. o.tier)
					end
				end
				for _, nme in ipairs({ "Spin", "Buy1", "Buy3", "Buy10" }) do
					firstBtn = math.min(firstBtn, idx[nme] or math.huge)
				end
				check(lastOdds > 0 and lastOdds < firstBtn, tag .. ": every odds column is built before any Spin or Buy button", ("%d < %d"):format(lastOdds, firstBtn))
				check(btnText(sf, "Spin") == "SPIN" and not disabled(sf, "Spin"), tag .. ": SPIN enabled with a ticket on a beaten zone")
				check(btnText(sf, "Buy1") == "x1  R$ 49" and btnText(sf, "Buy3") == "x3  R$ 129" and btnText(sf, "Buy10") == "x10  R$ 399", tag .. ": the three ticket products with prices", btnText(sf, "Buy1") .. "|" .. btnText(sf, "Buy3") .. "|" .. btnText(sf, "Buy10"))
				check(not disabled(sf, "Buy1") and not disabled(sf, "Buy3") and not disabled(sf, "Buy10"), tag .. ": ticket buttons enabled once the odds are listed")
				check(body.Tickets.Text.Text == "TICKETS 2", tag .. ": tickets owned", body.Tickets.Text.Text)
				check(not disabled(sf, "Zone1") and not disabled(sf, "Zone2") and disabled(sf, "Zone3") and disabled(sf, "Zone6"), tag .. ": zones beaten are pressable, the rest greyed")
				check(body.Note.Text.Text == "Every spin gives one of these six bosses. The odds never change.", tag .. ": the note", body.Note.Text.Text)
				-- all 14 products are reachable: 11 shop cards + the 3 ticket products above
				local pr = rect(root, sf.Panel)
				check(pr.x0 >= -0.5 and pr.y0 >= -0.5 and pr.x1 <= rr.x1 + 0.5 and pr.y1 <= rr.y1 + 0.5, tag .. ": spin panel inside the screen", fmt(pr))
				audit(tag .. " spin", root, sf, touch)
				-- bottom row: no overlap
				local rects = {}
				for _, nme in ipairs({ "Tickets", "Spin", "Buy1", "Buy3", "Buy10" }) do
					rects[nme] = rect(root, body[nme])
				end
				local names = { "Tickets", "Spin", "Buy1", "Buy3", "Buy10" }
				for i = 1, #names do
					for j = i + 1, #names do
						check(not overlap(rects[names[i]], rects[names[j]]), tag .. ": " .. names[i] .. " clear of " .. names[j])
					end
					check(rects[names[i]].x1 <= pr.x1 and rects[names[i]].y1 <= pr.y1, tag .. ": " .. names[i] .. " inside the panel")
				end
				local lastCol = rect(root, body.Outcome6)
				check(lastCol.y1 <= rects.Spin.y0 + 0.5, tag .. ": odds columns above the buttons")
				-- the zone picker changes the names (zone 2), odds stay the same
				SpinCtl.selectZone(2)
				task.wait()
				sf = modalFrame("Spin")
				body = sf.Panel:FindFirstChild("Body", true)
				for _, o in ipairs(SpinTable.ODDS) do
					local col = body["Outcome" .. o.tier]
					check(col:FindFirstChild("Name").Text == string.upper(N.creatures[Ids.creature(2, o.tier)]) and col.Percent.Text == o.percent .. "%", tag .. ": zone 2 outcome " .. o.tier)
				end
				audit(tag .. " spin zone2", root, sf, touch)
				-- a result: the won line and the won column marked
				SpinCtl._onResult({ ok = true, zone = 2, creatureId = "z2_t3", tier = 3, uid = "u1" })
				task.wait()
				sf = modalFrame("Spin")
				body = sf.Panel:FindFirstChild("Body", true)
				check(body.Note.Text.Text == "You won Prickle Gecko! It is in your crate.", tag .. ": result line", body.Note.Text.Text)
				check(body.Outcome3.Outline.Color == C.flashYellow and body.Outcome1.Outline.Color ~= C.flashYellow, tag .. ": the won outcome is marked")
				audit(tag .. " spin result", root, sf, touch)
				-- a refusal gives one toast with the skin's words
				local nT = 0
				SpinCtl._onResult({ ok = false, reason = "tickets", zone = 2 })
				task.wait()
				for _, c in ipairs(Toasts.instance():GetChildren()) do
					if c.Name == "Toast" then nT += 1 end
				end
				check(nT == 1, tag .. ": a refused spin gives exactly one toast", nT)
				-- no tickets: SPIN greyed, odds still listed, tickets buyable
				PR({ spinTickets = 0 })
				SpinCtl.selectZone(1)
				task.wait()
				sf = modalFrame("Spin")
				check(disabled(sf, "Spin") and not disabled(sf, "Buy1"), tag .. ": no tickets: SPIN greyed, Buy still there")
				check(Spin.oddsListed() and sf.Panel:FindFirstChild("Body", true):FindFirstChild("Outcome6") ~= nil, tag .. ": no tickets: the odds are still listed")
				-- nothing beaten: "Beat a boss first", zone 1 greyed, odds listed, SPIN greyed
				PR({ spinTickets = 2, zonesBeaten = {} })
				task.wait()
				sf = modalFrame("Spin")
				body = sf.Panel:FindFirstChild("Body", true)
				check(body.Note.Text.Text == "Beat a boss first", tag .. ": no zone beaten: 'Beat a boss first'", body.Note.Text.Text)
				check(disabled(sf, "Zone1") and disabled(sf, "Spin"), tag .. ": no zone beaten: zone 1 locked, SPIN greyed")
				check(body:FindFirstChild("Outcome1") ~= nil and body:FindFirstChild("Outcome6") ~= nil, tag .. ": no zone beaten: the six outcomes are shown")
				audit(tag .. " spin none beaten", root, sf, touch)
				-- the policy flips while open: the screen closes
				ST(state({}, true))
				task.wait()
				check(modalFrame("Spin") == nil, tag .. ": restricted while open: the Spin screen closes")
				ST(state({ pass_auto_punch = true }, false))
				PR({ zonesBeaten = { 1, 2 } })
			end

			-- ===================================================== the Starter Pack offer
			ST(state({}, false))
			ShopCtl.open()
			task.wait()
			check(StarterOffer.show() == false and not StarterOffer.isOpen(), tag .. ": the offer is not drawn while another screen is open (show -> false)")
			ShopCtl._onOffer({ key = "pass_starter_pack" }) -- the controller retries until the screens clear; OfferSeen is not sent (noSend)
			task.wait(0.8)
			check(not StarterOffer.isOpen(), tag .. ": the offer waits for the shop to close")
			ShopCtl.close()
			task.wait(1.3)
			local function offerWhy() -- what holds the offer back (M4 integration: the row printed no detail)
				local mods = {}
				local layer = Hud.layer()
				for _, c in ipairs(layer and layer:GetChildren() or {}) do
					if string.sub(c.Name, 1, 6) == "Modal_" then table.insert(mods, c.Name) end
				end
				local okA, ask = pcall(ShopCtl.canAsk)
				return ("shopOpen=%s canAsk=%s fight=%s modals=%s"):format(tostring(ShopCtl.isOpen()), tostring(okA and ask), tostring(Hud.fightShowing()), table.concat(mods, ","))
			end
			check(StarterOffer.isOpen(), tag .. ": the offer appears after the screens close (controller -> Ui/StarterOffer.show)", offerWhy())
			local of = modalFrame("StarterOffer")
			check(of ~= nil and StarterOffer.isOpen(), tag .. ": the offer shows")
			if of then
				local labels = {}
				for _, o in ipairs(of:GetDescendants()) do
					if o:IsA("TextLabel") and o.Text ~= "" then
						table.insert(labels, o.Text)
					end
				end
				local joined = table.concat(labels, " | ")
				check(of:FindFirstChild("Title", true).Text == "STARTER PACK", tag .. ": title")
				check(of.Panel.Body.CashWell.Amount.Text == "$100,000" and of.Panel.Body.CashWell.Label.Text == "CASH", tag .. ": the cash ($100,000, REL75-SP-1)", of.Panel.Body.CashWell.Amount.Text)
				check(of.Panel.Body.BossWell:FindFirstChild("Name").Text == "HEADBUTT RAM" and of.Panel.Body.BossWell.TierChip.Tier.Text == "EPIC" and of.Panel.Body.BossWell.Income.Text == ("$%.2f/s"):format(Config.Zones.INCOME[Config.Shop.STARTER_CREATURE] * Config.Income.EARN_SCALE), tag .. ": the Headbutt Ram, EPIC, $8/s x EARN_SCALE = $5.33/s (REL75-CASH 2.2 item 6)", joined)
				check(of.Panel.Body.Note.Text.Text == "Bought once. Both are kept through rebirth.", tag .. ": note")
				check(btnText(of, "Buy") == "BUY R$ 99" and not disabled(of, "Buy"), tag .. ": BUY R$ 99", btnText(of, "Buy"))
				local low = string.lower(joined)
				check(not low:find("%%") and not low:find(" off") and not low:find("%d:%d%d") and not low:find("left") and not low:find("hurry") and not low:find("limited") and not low:find("only"), tag .. ": no countdown, no % off, no urgent wording", joined)
				local pr = rect(root, of.Panel)
				check(pr.x0 >= -0.5 and pr.y0 >= -0.5 and pr.x1 <= rr.x1 + 0.5 and pr.y1 <= rr.y1 + 0.5, tag .. ": offer panel inside the screen", fmt(pr))
				audit(tag .. " starter offer", root, of, touch)
			end
			StarterOffer.close()
			-- once a session: a second offer is ignored
			check(StarterOffer.show() == false and not StarterOffer.isOpen(), tag .. ": the offer comes once a session (show -> false)")
			ST(state({ pass_starter_pack = true }, false))
			StarterOffer.reset()
			check(StarterOffer.show() == false, tag .. ": never shown when the pack is owned")

			-- a refused purchase: one toast (owned), none for cancelled
			do
				local function toasts()
					local n = 0
					for _, c in ipairs(Toasts.instance():GetChildren()) do
						if c.Name == "Toast" then n += 1 end
					end
					return n
				end
				local n0 = toasts()
				ShopCtl._onGrant({ key = "pass_2x_cash", ok = false, reason = "cancelled" })
				task.wait()
				check(toasts() == n0, tag .. ": a cancelled purchase gives no toast")
				ShopCtl._onGrant({ key = "pass_2x_cash", ok = false, reason = "needAuto" })
				task.wait()
				check(toasts() == n0 + 1, tag .. ": a refused purchase gives one toast", toasts() - n0)
				for _, r in ipairs({ "cancelled", "stale", "busy", "owned", "restricted", "needAuto", "state", "unknown" }) do
					check(N.ui.reasons[r] ~= nil, tag .. ": Names.ui.reasons." .. r)
				end
			end

			-- ===================================================== the bag panel's Perfect Auto Punch row
			local function bagRows(autoOwned, perfectOwned)
				BagPanel.onState({ strengthLevel = 1, speedLevel = 1, autoOn = false, perfectOn = false, autoOwned = autoOwned, perfectOwned = perfectOwned, nextStrengthCost = 100, nextSpeedCost = 200 })
				BagPanel.open()
				task.wait()
				local bf = modalFrame("Bag")
				local rows = {}
				for _, o in ipairs(bf:GetDescendants()) do
					if o.Name == "Row" then
						rows[#rows + 1] = o
					end
				end
				return bf, rows
			end
			local bf, rows = bagRows(false, false)
			check(#rows == 1, tag .. ": bag panel: 1 Row without Auto Punch (the hero block is BagHero; no Perfect row; M5 P5)", #rows)
			bf, rows = bagRows(true, false)
			check(#rows == 2, tag .. ": bag panel: Perfect row for an Auto Punch owner (hero + 2 rows)", #rows)
			if rows[2] then
				check(rows[2].Title.Text == N.ui.bag.perfect, tag .. ": Perfect row title")
				check(rows[2].Right.Buy.Face.Label.Text == "R$ 399", tag .. ": Perfect row shows R$ 399", rows[2].Right.Buy.Face.Label.Text)
				audit(tag .. " bag perfect row", root, rows[2], touch, true) -- the bag is M3-31's
			end
			BagPanel.close()
			BagPanel.onState({ autoOwned = false, perfectOwned = false })

			-- the HUD is rebuilt for the next viewport
		end

		-- ===================================================== once: prices, the skins, scans
		do
			local root = setup(VPS[1])
			ST(state({ pass_auto_punch = true }, false))
			ShopCtl._onQuotes(QUOTES)
			-- Config.Shop.PRICES wins over the skin's fallback
			local had = Config.Shop.PRICES
			Config.Shop.PRICES = { pass_extra_spots = 111 }
			ShopCtl.open()
			task.wait()
			local keys = cardKeys(modalFrame("Shop"))
			check(btnText(keys.pass_extra_spots, "Buy") == "R$ 111", "Config.Shop.PRICES wins over the skin's price", btnText(keys.pass_extra_spots, "Buy"))
			check(btnText(keys.pass_starter_pack, "Buy") == "R$ 99", "a price missing from Config.Shop.PRICES falls back to the skin")
			Config.Shop.PRICES = had
			ShopCtl.close()
			-- both skins have the same keys in every new table
			local stub = Skin.load("stub").Names.ui
			local function same(a, b, path)
				for k, v in pairs(a) do
					check(b[k] ~= nil, "stub skin has " .. path .. "." .. tostring(k))
					if type(v) == "table" and type(b[k]) == "table" then
						same(v, b[k], path .. "." .. tostring(k))
					end
				end
				for k in pairs(b) do
					check(a[k] ~= nil, "brickbrawl skin has " .. path .. "." .. tostring(k))
				end
			end
			for _, k in ipairs({ "shop", "spin", "starter", "prices", "tiles", "reasons" }) do
				same(N.ui[k], stub[k], "ui." .. k)
			end
			-- every shop key has a price and a description
			for k in pairs(EXPECT_CARDS) do
				-- the Pets card opens the Pets screen (a link, no price of its own; each pet's pass price is the Pets screen's): W3
				if k ~= "pets_card" then check(N.ui.prices[k] ~= nil, "price for " .. k) end
				check(N.ui.shop.desc[k] ~= nil, "description for " .. k)
			end
			for _, k in ipairs(Ids.SPIN_PRODUCTS) do
				check(N.ui.prices[k] ~= nil, "price for " .. k)
			end
			check(N.ui.shop.desc.spin_card ~= nil and N.ui.shop.desc.pets_card ~= nil and N.ui.shop.petsTitle ~= nil and N.ui.shop.seePets ~= nil, "description, title and button text for the Spin and Pets cards")
			-- no urgent, discount or countdown wording anywhere in the new text
			local function walk(t, out)
				for _, v in pairs(t) do
					if type(v) == "string" then
						table.insert(out, string.lower(v))
					elseif type(v) == "table" then
						walk(v, out)
					end
				end
			end
			local texts = {}
			walk(N.ui.shop, texts); walk(N.ui.spin, texts); walk(N.ui.starter, texts)
			local joined = table.concat(texts, " | ")
			for _, bad in ipairs({ "%% off", "limited", "hurry", "last chance", "countdown", "expires", "sale", "discount", "best value", "don't miss", "now or never" }) do
				check(not joined:find(bad), "no '" .. bad .. "' wording in the shop, spin and offer text")
			end
			-- source scans: Shop.Grant is M2-19's remote; no view fires purchases or spins by itself
			local function src(name) return Ui[name].Source end
			check(not src("Shop"):find('"Shop", "Grant"'), "Ui/Shop has no Shop.Grant listener (M2-19's controller wires onGrant)")
			for _, name in ipairs({ "Shop", "Spin", "StarterOffer" }) do
				check(not src(name):find("PromptProductPurchase") and not src(name):find("PromptGamePassPurchase"), "Ui/" .. name .. " never prompts a purchase itself")
			end
			-- the Pets entry calls Pets.open (guarded); the repo scan covers the removed items; the shop has exactly the 14 keys of Ids
			check(src("Shop"):find("Pets.open()", 1, true) ~= nil and src("Shop"):find("pets_card", 1, true) ~= nil, "Ui/Shop: the Pets entry calls Pets.open()")
			check(#Ids.SHOP_KEYS == (if table.find(Ids.PASSES, "pass_auto_collect") then 19 else 18), "Ids.SHOP_KEYS has 18 keys (11 passes incl. the 4 pet passes, W3; 7 products), 19 with pass_auto_collect", #Ids.SHOP_KEYS)
			check(N.ui.shop.desc.pass_auto_collect ~= nil and N.products.pass_auto_collect ~= nil and N.ui.prices.pass_auto_collect == 99, "Auto Collect: name, line and the R$ 99 fallback in the skin")
			check(src("Spin"):find("SpinTable.ODDS", 1, true) ~= nil, "Ui/Spin reads the one odds table (Shared/SpinTable)")
			check(not src("Spin"):find("percent%s*=%s*%d"), "Ui/Spin holds no odds number of its own")
			for _, name in ipairs({ "Shop", "Spin", "StarterOffer" }) do
				check(not src(name):find("FireServer"), "Ui/" .. name .. " sends no remote itself (the controllers do)")
			end
		end
		print(("ScreensC: smallest text on screen %.1f px; stud tile on %d of %d surfaces"):format(smallest, studOk, studTotal))
	end)
	if not ok then
		failed += 1
		print("ScreensC: ERROR " .. tostring(err))
	end
	for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" then g:Destroy() end end
	print(("ScreensC: %d passed, %d failed"):format(passed, failed))
end
