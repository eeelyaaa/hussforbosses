--!nonstrict
-- Ui/Offline: "While you were away" (brief system 11; ui-kit/phone-offline-earnings.png), plain function version (M2-13).
-- Offline.Summary { seconds, total, perBoss } opens it; COLLECT sends Offline.Collect {}; Offline.Result { ok, amount } closes it and flies the cash
-- to the cash plate. It has no X and no dim dismiss: the one way out is Collect (the server clears the summary on collect).
--   Offline.show(summary)   Offline.isOpen()   Offline.onResult(result)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Counters = require(script.Parent.Counters)
local ScreenFun = require(script.Parent.ScreenFun)
local BonusChips = require(script.Parent.BonusChips) -- M7 W2 (PET_PROMPTS): the Vault Hamster line
local PetTile = require(script.Parent.PetTile) -- M7 W2 (PET_PROMPTS): the offlineCapped tile
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local Offline = { AUTO_START = true }
Offline.flies = 0 -- collect flights started (the check reads it)
Offline._fresh = false
local modal = nil
local collectFrom: Vector2? = nil -- where the Collect button was when it was pressed (design px), for the coins' flight
local pending = nil
local collecting = false
local afterCollect: (() -> ())? = nil -- the tile's free route: COLLECT first (the cash pays for the upgrade), then open the upgrade

local function duration(sec: number): string
	local m = math.max(1, math.floor(sec / 60 + 0.5))
	local h = m // 60
	m = m % 60
	local T = N.ui.away
	if h > 0 and m > 0 then
		return Hud.fill(T.hm, { h = h, m = m })
	elseif h > 0 then
		return Hud.fill(T.h, { h = h })
	end
	return Hud.fill(T.m, { m = m })
end

local function build(body: Frame)
	local th = math.max(U.buttonH, Kit.minDesign(U.touchMin))
	local bigH = Kit.textSize(Config.UiFun.TYPE.hero) + 8
	local wellH = math.max(110, 58 + bigH + 8)
	local well = Kit.Bare(body, { name = "Earned", fill = C.white, size = UDim2.new(1, 0, 0, wellH), quiet = true, outline = U.wellOutlinePx })
	well.ZIndex = 3
	local icon = Kit.Icon(well, "cash", { size = 64, position = UDim2.new(0, 14, 0.5, 0), anchor = Vector2.new(0, 0.5), standIn = C.cashGreen })
	icon.ZIndex = 4
	local function line(text, y, h, size, plain)
		local l = Kit.Text(well, { text = text, size = size, color = C.ink, plain = true, body = not plain, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(92, y), sizeU = UDim2.new(1, -100, 0, h) })
		l.ZIndex = 4
		return l
	end
	line(Hud.fill(N.ui.away.away, { t = duration(pending.seconds) }), 8, 24, TY.name)
	line(N.ui.away.earned, 32, 24, TY.name)
	-- A-2 3.6: the amount in the hero size, cash green with the ink outline, rolling up from 0 in 0.8 s with ticks (once, as the panel opens)
	local fmt = function(n: number): string
		return N.ui.cashPrefix .. (if n < 1e9 then Kit.commas(math.floor(n + 0.5)) else Counters.short(n))
	end
	local amount = Kit.Text(well, { name = "Amount", text = fmt(pending.total), size = Config.UiFun.TYPE.hero, color = C.cashGreen, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(92, 58), sizeU = UDim2.new(1, -100, 0, bigH) })
	amount.ZIndex = 4
	if Offline._fresh then
		Offline._fresh = false
		task.defer(function()
			if amount.Parent then
				Kit.countTo(amount, 0, pending.total, { fmt = fmt, dur = Config.UiScreens.OFFLINE.COUNT_DUR, tick = true, cash = true })
			end
		end)
	end
	-- M7 W2 (m7-spec 7.3, PET_PROMPTS): "Vault Hamster: +$12,400", the cash the pet's extra hours really held (Offline.Summary.vaultCash)
	local y = wellH + 12
	local vc = pending.vaultCash
	if typeof(vc) == "number" and vc > 0 and BonusChips.active("pet_vault") then
		local chip = BonusChips.make(body, "pet_vault", "vault", { cash = fmt(vc) })
		if chip then
			chip.Position = UDim2.fromOffset(0, wellH + 8)
			chip.ZIndex = 3
			y = wellH + 8 + chip.Size.Y.Offset + 8
		end
	end
	local doCollect -- set below: the tile's free route presses COLLECT through it
	-- M7 W2 (m7-spec 7.2, PET_PROMPTS): the offlineCapped tile: only when the server sent `offer` (it decided every cap); drawn once per summary
	if pending.offer == "offlineCapped" then
		local bodyW = if body.AbsoluteSize.X > 50 then body.AbsoluteSize.X / math.max(Kit.scale(), 0.01) else 520 - 2 * U.panelPad
		local tile, th2 = PetTile.build(body, "offlineCapped", {
			width = bodyW,
			cappedS = pending.cappedS,
			stacked = true,
			onFree = function(key)
				afterCollect = function()
					PetTile.openFree(key)
				end
				if doCollect then
					doCollect()
				end
			end,
		})
		if tile then
			tile.Position = UDim2.fromOffset(0, y)
			tile.ZIndex = 3
			y += th2 + 10
		end
	end
	local collect = Kit.Button(body, { name = "Collect", text = N.ui.away.collect, fill = C.cashGreen, textSize = TY.title, size = UDim2.new(1, 0, 0, th), position = UDim2.fromOffset(0, y) })
	collect.root.ZIndex = 3
	collect.setEnabled(not collecting)
	if not collecting then
		Kit.attention(collect.root, 80) -- the one pulse on this screen (released when the panel goes)
	end
	doCollect = function()
		if collecting then
			return
		end
		local root = Hud.root()
		collectFrom = if root then Kit.toDesign(root, collect.face) else nil
		collecting = true
		collect.setEnabled(false)
		task.spawn(function()
			local ok, r = pcall(Net.get, "Offline", "Collect")
			if ok then
				r:FireServer({})
			end
		end)
		task.delay(5, function() -- no answer: let the player try again
			if collecting and modal and modal.isOpen() then
				collecting = false
				afterCollect = nil
				modal.refresh()
			end
		end)
	end
	collect.onActivated(function()
		afterCollect = nil -- a plain COLLECT: nothing opens after it
		doCollect()
	end)
	return y + th, collect.face
end

function Offline.show(summary)
	if not modal or typeof(summary) ~= "table" or typeof(summary.total) ~= "number" or typeof(summary.seconds) ~= "number" then
		return
	end
	if modal.isOpen() then -- the server resends the summary until collected (2, 6, 15 s): leave the open panel alone
		return
	end
	if Hud.tutorialHolds() then
		-- TUT-FIX-2: never over the tutorial; the newest summary opens once it is done or skipped
		Hud.afterTutorial("offline", function()
			Offline.show(summary)
		end)
		return
	end
	-- M7 W2: cappedS / vaultCash / offer only while PET_PROMPTS is on (the server sends none otherwise; a client of an off flag draws none)
	local on = BonusChips.on()
	pending = {
		seconds = summary.seconds,
		total = summary.total,
		vaultCash = if on and typeof(summary.vaultCash) == "number" then summary.vaultCash else nil,
		cappedS = if on and typeof(summary.cappedS) == "number" then summary.cappedS else nil,
		offer = if on and summary.offer == "offlineCapped" then summary.offer else nil,
	}
	collecting = false
	Offline._fresh = true
	modal.open(function(body)
		return (build(body))
	end)
end

function Offline.isOpen()
	return modal ~= nil and modal.isOpen()
end

function Offline.onResult(p)
	if typeof(p) ~= "table" then
		return
	end
	if p.ok or p.reason == "none" then
		pending, collecting = nil, false
		if modal then
			modal.close()
		end
		local after = afterCollect
		afterCollect = nil
		if after then
			task.delay(0.45, after) -- the cash has landed on the plate; now the upgrade it pays for
		end
		if p.ok and typeof(p.amount) == "number" and p.amount > 0 then
			-- the "+$N" flyer without its own coins: eight cash icons leave the Collect button for the plate (A-2 3.6)
			Counters.popCash(p.amount, nil, false)
			local root = Hud.root()
			local parts = Counters.parts()
			if root and parts and parts.cashPlate then
				Offline.flies += 1
				Kit.fly(root, { icon = "cash", from = collectFrom, to = parts.cashPlate, count = Config.UiScreens.OFFLINE.FLY_COUNT })
			end
		end
	else
		collecting = false
		if modal and modal.isOpen() then
			modal.refresh()
		end
	end
end

function Offline.build()
	modal = Hud.modal("Offline", { title = N.ui.away.title, width = 520, dismiss = false, noClose = true })
end

function Offline.start()
	if not Hud.root() then
		return
	end
	Offline.build()
	task.spawn(function()
		for _, e in ipairs({ { "Offline", "Summary", Offline.show }, { "Offline", "Result", Offline.onResult } }) do
			local ok, r = pcall(Net.get, e[1], e[2])
			if ok then
				r.OnClientEvent:Connect(e[3])
			end
		end
	end)
end

return Offline
