--!nonstrict
-- Ui/PetTile: the two point-of-need pet prompts (M7 W2, m7-spec 7.2; contract sections 1, 4; flag PET_PROMPTS). Both are a TILE inside a screen that is
-- already open; neither opens Roblox's purchase prompt. The server decides whether one may show (Systems/Offers) and sends it:
--   fightLost      Fight.State { state = "loss", offer = "fightLost" }    -> a tile under the loss toast (Ui/Toasts' holder), for LOSS_LIFE_S
--   offlineCapped  Offline.Summary { offer = "offlineCapped", cappedS }   -> a tile in "While you were away" (Ui/Offline calls PetTile.build)
-- The tile: one honest line ("2 more hearts would help." / "Your pads were full for 3 h 20 min."), then the FREE route first (the track's real next
-- price, a green button) and the pet's offer under it at the same size (a gold button: the pet's face, its name and what it does). Tapping the
-- pet opens that pet's card in the Pets screen (effect and Roblox's real price; only BUY there opens the Roblox prompt) and reports
-- Shop.OfferSeen { key, offer } ("opened"). Nothing is timed on the words: no countdown, no "last chance"; ignoring the tile costs nothing.
--   PetTile.build(parent, key, p) -> Frame, height     p = { width, cappedS, onFree = fn?, stacked = bool? }; nil when off, owned or not drawable
--   PetTile.start()                                    AUTO_START: listens to Fight.State (the loss tile) and Upgrades.State (the free route's price)
--   PetTile.price(track) -> number?                    the free route's next price (State.next, else Config.Training.cost), nil at the cap
--   PetTile.freeText(key) / PetTile.sayText(key, p)    the words, from the skin
--   check seams: PetTile.press(tile, "free" | "pet"), PetTile._on (boolean overrides the flag), PetTile._sendFn(fn(payload)), PetTile.state()
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local BonusChips = require(script.Parent.BonusChips)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local PetTile = { AUTO_START = true }
PetTile._on = nil
PetTile._sendFn = nil
PetTile.LOSS_LIFE_S = 8 -- how long the loss tile stays under the toast (the toast itself is 2.6 s: too short to read and tap)
PetTile.opened = 0 -- tiles whose pet row was tapped (the check reads it)
PetTile.shown = 0
local upg = { levels = {}, next = {} } -- the last Upgrades.State
local lossTile: Frame? = nil

function PetTile.on(): boolean
	if PetTile._on ~= nil then
		return PetTile._on == true
	end
	return BonusChips.on()
end

function PetTile.state()
	return { upg = upg, lossTile = lossTile }
end

local function words(key: string)
	local t = N.ui and N.ui.petTile and N.ui.petTile[key]
	return if typeof(t) == "table" then t else nil
end

local function cash(n: number): string
	local ok, Counters = pcall(function()
		return require(script.Parent.Counters)
	end)
	local body = if n < 1e9 or not ok then Kit.commas(math.floor(n + 0.5)) else Counters.short(n)
	return (N.ui.cashPrefix or "") .. body
end

-- The free route's next price: the server's (Upgrades.State.next), else Config.Training.cost at the level it knows (1 until a State arrives);
-- nil when the track is at its cap (nothing to buy: the row is left out, never shown as a price).
function PetTile.price(track: string): number?
	local spec = Config.Training.TRACKS[track]
	if not spec then
		return nil
	end
	local level = upg.levels[track]
	level = if typeof(level) == "number" then level else 1
	if level >= spec.max then
		return nil
	end
	local v = upg.next[track]
	if typeof(v) == "number" then
		return v
	end
	local ok, c = pcall(Config.Training.cost, track, level)
	return if ok and typeof(c) == "number" then c else nil
end

function PetTile.freeText(key: string): string?
	local W, K = words(key), Config.PetPrompts.KEYS[key]
	local price = K and PetTile.price(K.freeTrack)
	if not W or typeof(W.free) ~= "string" or not price then
		return nil
	end
	return (string.gsub(W.free, "{price}", cash(price)))
end

local function duration(sec: number): string
	local m = math.max(1, math.floor(sec / 60 + 0.5))
	local h, mm = m // 60, m % 60
	local T = N.ui.away
	local function fill(t: string, v)
		return (string.gsub(t, "{(%w+)}", function(k)
			return tostring(v[k])
		end))
	end
	if h > 0 and mm > 0 then
		return fill(T.hm, { h = h, m = mm })
	elseif h > 0 then
		return fill(T.h, { h = h })
	end
	return fill(T.m, { m = mm })
end

function PetTile.sayText(key: string, p): string?
	local W = words(key)
	if not W or typeof(W.say) ~= "string" then
		return nil
	end
	local t = (string.gsub(W.say, "{t}", function()
		return if p and typeof(p.cappedS) == "number" then duration(p.cappedS) else ""
	end))
	return t
end

local function report(key: string)
	PetTile.opened += 1
	local fn = PetTile._sendFn
	local K = Config.PetPrompts.KEYS[key]
	local passKey = K and Config.Pets.PASS[K.pet]
	local payload = { key = passKey, offer = key }
	if fn then
		fn(payload)
		return
	end
	task.spawn(function()
		local ok, r = pcall(Net.get, "Shop", "OfferSeen")
		if ok and r then
			r:FireServer(payload)
		end
	end)
end

local function openPet(key: string, stacked: boolean?)
	local K = Config.PetPrompts.KEYS[key]
	report(key)
	local ok, Pets = pcall(function()
		return require(script.Parent.Pets)
	end)
	if ok and type(Pets.open) == "function" then
		Pets.open({ pet = K.pet, offer = key, stack = stacked == true })
	end
end

local function openFree(key: string)
	local K = Config.PetPrompts.KEYS[key]
	local ok, Upgrades = pcall(function()
		return require(script.Parent.Upgrades)
	end)
	if ok and type(Upgrades.openAt) == "function" then
		Upgrades.openAt(K.freeTrack)
	elseif ok and type(Upgrades.open) == "function" then
		Upgrades.open()
	end
end

PetTile.openFree = openFree

-- check seam: a script cannot press a button, so the check runs what the tapped button runs. which = "free" | "pet"
local buttons = setmetatable({}, { __mode = "k" })
function PetTile.press(tile: Instance, which: string): boolean
	local b = buttons[tile] and buttons[tile][which]
	if not b then
		return false
	end
	for _, fn in ipairs(table.clone(b.callbacks)) do
		fn()
	end
	return true
end

-- Builds the tile into `parent` (width p.width design px, or the parent's width). Returns the tile Frame and its height (design px).
function PetTile.build(parent: Instance, key: string, p): (Frame?, number)
	p = p or {}
	local K = Config.PetPrompts.KEYS[key]
	local W = words(key)
	if not PetTile.on() or not K or not W or BonusChips.owns(K.pet) then
		return nil, 0
	end
	local say = PetTile.sayText(key, p)
	local free = PetTile.freeText(key)
	if not say or typeof(W.pet) ~= "string" then
		return nil, 0
	end
	local width = p.width or 260
	local pad = U.panelPad
	local inner = width - 2 * pad
	local rowH0 = math.max(U.buttonH, Kit.minDesign(U.touchMin))
	local size = TY.small
	local lip = U.lipPx
	local btnPad = 10
	local facePx = 28
	local hasFace = (Skin.Icons[K.pet] or 0) ~= 0
	local sayH = math.ceil(Kit.measure(say, size, inner, true).Y) + 4
	-- wide enough (the away panel, a phone's loss tile beside the Huss bar): the free route and the pet's offer sit side by side, the free route first
	local side = free ~= nil and inner >= 340
	local colW = if side then (inner - 8) // 2 else inner
	local freeH = if free then math.max(rowH0, math.ceil(Kit.measure(free, size, colW - 2 * btnPad, true).Y) + 14) else 0
	local petTextW = colW - 2 * btnPad - (if hasFace then facePx + 6 else 0)
	local petH = math.max(rowH0, math.ceil(Kit.measure(W.pet, size, petTextW, true).Y) + 14)
	local rowH = math.max(freeH, petH) -- the free route is never smaller than the pet's row
	local total = pad + sayH + 6 + (if free and not side then rowH + lip + 6 else 0) + rowH + lip + pad

	local tile = Kit.Plate(parent, { name = "PetTile_" .. key, fill = C.white, size = UDim2.new(1, 0, 0, total), quiet = true, outline = U.wellOutlinePx })
	tile:SetAttribute("OfferKey", key)
	local sayLabel = Kit.Text(tile, { name = "Say", text = say, size = size, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(pad, pad), sizeU = UDim2.fromOffset(inner, sayH) })
	sayLabel.TextWrapped = true
	sayLabel.ZIndex = 4
	local y = pad + sayH + 6
	local freeBtn = nil
	if free then
		freeBtn = Kit.Button(tile, { name = "FreeRoute", text = free, fill = C.cashGreen, textSize = size, size = UDim2.fromOffset(colW, rowH), position = UDim2.fromOffset(pad, y) })
		freeBtn.root.ZIndex = 3
		freeBtn.label.TextWrapped = true
		freeBtn.label.Position = UDim2.fromOffset(btnPad, 0)
		freeBtn.label.Size = UDim2.new(1, -2 * btnPad, 1, 0)
		freeBtn.onActivated(function()
			if p.onFree then
				p.onFree(key)
			else
				openFree(key)
			end
		end)
		if not side then
			y += rowH + lip + 6
		end
	end
	local petX = if side then pad + colW + 8 else pad
	local petBtn = Kit.Button(tile, { name = "PetOffer", text = W.pet, fill = C.shopGold, ink = true, textSize = size, size = UDim2.fromOffset(colW, rowH), position = UDim2.fromOffset(petX, y) })
	petBtn.root.ZIndex = 3
	local tx = btnPad
	if hasFace then
		local icon = Kit.Icon(petBtn.face, K.pet, { name = "Face", size = facePx, position = UDim2.new(0, btnPad, 0.5, 0), anchor = Vector2.new(0, 0.5) })
		icon.ZIndex = 5
		tx = btnPad + facePx + 6
	end
	petBtn.label.TextWrapped = true
	petBtn.label.TextXAlignment = Enum.TextXAlignment.Left
	petBtn.label.Position = UDim2.fromOffset(tx, 0)
	petBtn.label.Size = UDim2.new(1, -(tx + btnPad), 1, 0)
	petBtn.onActivated(function()
		openPet(key, p.stacked)
		if p.onPet then
			p.onPet(key)
		end
	end)
	buttons[tile] = { free = freeBtn, pet = petBtn }
	PetTile.shown += 1
	return tile, total
end

-- the loss tile: under the toast, in Ui/Toasts' holder (LayoutOrder after every toast); it leaves silently after LOSS_LIFE_S or when a fight starts.
-- On a short screen the stacked tile would reach the Huss button / hold bar (right) or the screen's foot: then it is drawn wide, side by side,
-- at the HUD root, left of the bar, at the same height.
local function lift(tile: Instance)
	for _, d in ipairs(tile:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex += 58 -- the toasts' layer (61): the tile's own layers 3..5 ride on it
		end
	end
	tile.ZIndex = 61
end

function PetTile.showLoss(p)
	if not PetTile.on() or typeof(p) ~= "table" or p.offer ~= "fightLost" then
		return nil
	end
	local okT, Toasts = pcall(function()
		return require(script.Parent.Toasts)
	end)
	local holder = okT and Toasts.instance()
	local okH, Hud = pcall(function()
		return require(script.Parent.Hud)
	end)
	local root = okH and Hud.root()
	if not holder then
		return nil
	end
	PetTile.clearLoss()
	local sc = math.max(Kit.scale(), 0.01)
	local tile = PetTile.build(holder, "fightLost", { width = holder.AbsoluteSize.X / sc, stacked = false })
	if not tile then
		return nil
	end
	tile.LayoutOrder = 1000
	lift(tile)
	lossTile = tile
	pcall(Toasts.place)
	task.wait() -- one frame: the list layout places the tile
	if lossTile ~= tile then
		return nil
	end
	if root then
		local ap, as = tile.AbsolutePosition - root.AbsolutePosition, tile.AbsoluteSize
		local r = { x0 = ap.X / sc, y0 = ap.Y / sc, x1 = (ap.X + as.X) / sc, y1 = (ap.Y + as.Y) / sc }
		local rootW, rootH = root.AbsoluteSize.X / sc, root.AbsoluteSize.Y / sc
		local edge = rootW
		local blockTop = rootH
		local hb = pcall(function() return Hud.huss.instance() end) and Hud.huss.instance() or nil
		local hbar = require(script.Parent.HussBar).parts()
		for _, o in ipairs({ hb, hbar and hbar.root or nil }) do
			if o and o.Visible then
				local q = o.AbsolutePosition - root.AbsolutePosition
				local qx0, qy0 = q.X / sc, q.Y / sc
				if r.x1 > qx0 - 0.5 and r.y1 > qy0 + 0.5 then -- the tile's columns reach this piece, and it hangs down to it
					edge = math.min(edge, qx0)
				end
			end
		end
		if edge < rootW or r.y1 > rootH - 8 then
			tile:Destroy()
			local w = math.clamp(math.min(edge, rootW) - 24, 260, 440)
			local wide, h = PetTile.build(root, "fightLost", { width = w, stacked = false })
			if wide then
				wide.Size = UDim2.fromOffset(w, h)
				wide.Position = UDim2.fromOffset(math.max(8, math.min(edge, rootW) - 8 - w), r.y0)
				lift(wide)
				tile = wide
				lossTile = wide
			end
		end
	end
	task.delay(PetTile.LOSS_LIFE_S, function()
		if lossTile == tile then
			PetTile.clearLoss()
		end
	end)
	return tile
end

function PetTile.clearLoss()
	if lossTile then
		lossTile:Destroy()
		lossTile = nil
		local ok, Toasts = pcall(function()
			return require(script.Parent.Toasts)
		end)
		if ok then
			pcall(Toasts.place)
		end
	end
end

function PetTile.onFight(p)
	if typeof(p) ~= "table" then
		return
	end
	if p.state == "loss" and p.offer == "fightLost" then
		task.defer(PetTile.showLoss, p) -- after Ui/Toasts' own listener has put the loss toast up
	elseif p.state == "started" then
		PetTile.clearLoss()
	end
end

function PetTile.onUpgrades(p)
	if typeof(p) ~= "table" then
		return
	end
	if typeof(p.levels) == "table" then
		upg.levels = p.levels
	end
	if typeof(p.next) == "table" then
		upg.next = p.next
	end
end

function PetTile.start()
	for _, e in ipairs({ { "Fight", "State", PetTile.onFight }, { "Upgrades", "State", PetTile.onUpgrades } }) do
		task.spawn(function()
			local ok, r = pcall(Net.get, e[1], e[2])
			if ok and r then
				r.OnClientEvent:Connect(e[3])
			end
		end)
	end
end

return PetTile
