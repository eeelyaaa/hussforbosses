--!nonstrict
-- Ui/Confirm: the one shared confirm dialog for Sell and Swap (M2-17; brief screen 11; ui-kit/phone-confirm-sell.png, phone-confirm-swap-bought.png),
-- function version built on Hud.modal (same frame as the rebirth confirm). Every plate, chip and tag carries the quiet stud tile (manager 2026-11-26).
--   Confirm.sell(info)    "SELL THIS BOSS?"  CANCEL / HOLD TO SELL $n (green). The carried boss is sold when the hold completes; sends Base.Sell {}.
--   Confirm.swap(info)    "SWAP BOSSES?"     CANCEL / SWAP (orange). The placed boss is sold, the carried one takes its spot; sends Base.Swap { spotIndex }.
--   info = { creatureId, level, amount, bought = true|'spin'|'pack'|false, spotIndex? (swap) }
--          amount is the sale value the caller read (the server computes the real one and Base.Result.amount reports it; Confirm.estimate is for the caller's number).
--   A bought boss gets the gold BOUGHT tag and the line that selling it is for good (brief system 7, "Bought bosses").
--   Confirm.sellPlaced(info)  M6 N12 / REL-SELL-1: ANY placed boss from its panel: "Earns $Y/s. Sell for $X?" and a HOLD TO SELL
--                         button (Config.Base.SELL_HOLD_S, the same fill and time as the carried sale); only the completed hold sends
--                         Base.Sell { spotIndex, sure = true }. No timer: the card stays until CANCEL / X / B / a completed hold (REL-SELL-2).
--   Confirm.close()  Confirm.isOpen()  Confirm.estimate(income) -> income x Config.Base.SELL_MULT (display only)
-- Closes itself when the player stops carrying (Carry.State) and on the dim, the X, CANCEL or the B button. One press sends once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Counters = require(script.Parent.Counters)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local Confirm = { AUTO_START = true }
local modal = nil
local sentAt = 0
local openKind = nil -- M6 N12: 'sell' | 'swap' | 'sellPlaced' (a carry change closes only the carried-boss kinds)


local function fill(text: string, v): string
	return (string.gsub(text, "{(%w+)}", function(k)
		return if v[k] ~= nil then tostring(v[k]) else nil
	end))
end

function Confirm.estimate(income: number): number
	local mult = Config.Base and Config.Base.SELL_MULT
	return income * (if type(mult) == "number" then mult else 20)
end

function Confirm.isOpen(): boolean
	return modal ~= nil and modal.isOpen()
end

function Confirm.close()
	if modal then
		modal.close()
		modal = nil
	end
end

local function send(family: string, name: string, payload)
	if os.clock() - sentAt < 0.6 then
		return
	end
	sentAt = os.clock()
	task.spawn(function()
		local ok, r = pcall(Net.get, family, name)
		if ok then
			r:FireServer(payload)
		end
	end)
end

local function open(kind: string, info)
	Confirm.close()
	local isSwap = kind == "swap"
	local placedSale = kind == "sellPlaced"
	openKind = kind
	local cn = N.ui.confirm
	local bought = info.bought == true or info.bought == "spin" or info.bought == "pack"
	local titan = info.titan == true
	local stronger = not isSwap -- REL-SELL-1 (the manager, 2026-12-01): every sale, carried or placed, any boss, is the same HOLD to sell (a swap stays a tap)
	local amount = Counters.short(info.amount or 0)
	local vals = { boss = N.creatures[info.creatureId] or tostring(info.creatureId), n = info.level or 1, amount = amount, income = if (info.income or 0) < 1000 then string.format("%.2f", info.income or 0) else Counters.short(info.income) } -- as the boss panel writes it ($1.50/s)
	local text = fill(if isSwap then cn.swapText elseif placedSale and cn.preciousText then cn.preciousText else cn.sellText, vals)
	if bought then
		text ..= cn.boughtLine
	elseif titan and placedSale then
		text ..= cn.titanLine or ""
	end
	local _, tier = Ids.parseCreature(info.creatureId)
	modal = Hud.modal("Confirm", { width = 520, stack = true })
	local m = modal
	m.open(function(body)
		m.title.Text = string.upper(if isSwap then cn.swapTitle else cn.sellTitle)
		local th = math.max(U.buttonH, Kit.minDesign(U.touchMin))
		-- M5 P4: the text box is as tall as its measured text (no hidden inner scroll); 150 at least, the picture's height
		local yTag = if bought then U.tierChipH + 4 + 6 else 0
		local contentH = math.max(150, yTag + Kit.measure(text, TY.small, 520 - 2 * U.panelPad - 128 - 18, false).Y + 14)
		local pic = Kit.Plate(body, { name = "Pic", fill = C.padStone, size = UDim2.fromOffset(120, contentH), quiet = true, outline = U.wellOutlinePx })
		pic.ZIndex = 3
		local nm = Kit.Text(pic, { name = "BossName", text = vals.boss, size = TY.name, color = C.ink, plain = true, position = UDim2.fromOffset(6, 8), sizeU = UDim2.new(1, -12, 0, 70) })
		nm.TextWrapped = true
		nm.ZIndex = 4
		local chip = Kit.Plate(pic, { name = "TierChip", fill = (Kit.rarityStyle(info.creatureId, tier)), size = UDim2.new(1, -4, 0, U.tierChipH), position = UDim2.new(0, 2, 1, -(U.tierChipH + 8)), quiet = true, outline = U.wellOutlinePx }) -- UI look pass: 12 px wider so LEGENDARY fits at the 640x300 floor size
		chip.ZIndex = 4
		local ct = Kit.Text(chip, { name = "Text", text = select(2, Kit.rarityStyle(info.creatureId, tier)), size = TY.small, color = C.ink, plain = true })
		ct.ZIndex = 5
		local y = 0
		if bought then
			local tag = Kit.Plate(body, { name = "BoughtTag", fill = C.shopGold, size = UDim2.fromOffset(84, U.tierChipH + 4), position = UDim2.fromOffset(128, 0), quiet = true, outline = U.wellOutlinePx })
			tag.ZIndex = 4
			local tl = Kit.Text(tag, { name = "Text", text = N.ui.bought, size = TY.small, color = C.ink, plain = true })
			tl.ZIndex = 5
			y = U.tierChipH + 4 + 6
		end
		local tb = Hud.textBox(body, { name = "ConfirmText", size = UDim2.new(1, -128, 0, contentH - y), position = UDim2.fromOffset(128, y), text = text, textSize = TY.small })
		-- M6 TXT: Hud.textBox is a bare box (outlined white text straight on the panel, no well); measured in the heavy face above
		local cancel = Kit.Button(body, { name = "Cancel", text = cn.cancel, fill = C.white, ink = true, textSize = TY.button, size = UDim2.new(0.5, -6, 0, th), position = UDim2.fromOffset(0, contentH + 12) })
		cancel.root.ZIndex = 3
		cancel.onActivated(Confirm.close)
		local label = if isSwap then cn.swap elseif stronger and cn.holdSell then fill(cn.holdSell, vals) else fill(cn.sell, vals)
		local go = Kit.Button(body, { name = "Confirm", text = label, fill = if isSwap then C.alarmOrange else C.cashGreen, textSize = TY.button, size = UDim2.new(0.5, -6, 0, th), position = UDim2.new(0.5, 6, 0, contentH + 12) })
		go.root.ZIndex = 3
		go.root:SetAttribute("Stronger", stronger)
		Confirm._go = go -- the checks press it (its callbacks) as a tap would
		local function commit()
			if isSwap then
				send("Base", "Swap", { spotIndex = info.spotIndex })
			elseif placedSale then
				send("Base", "Sell", { spotIndex = info.spotIndex, sure = true })
			else
				send("Base", "Sell", { sure = true }) -- M75-SEC L3: the confirm is the hold; the server refuses a carried special without it
			end
			Confirm.close()
		end
		if stronger then
			-- REL-SELL-1 (M6 N12 before it): a boss sells only by HOLDING the button for Config.Base.SELL_HOLD_S
			-- (a fill runs across it; letting go early empties it). Mouse, touch, gamepad A and Enter all hold.
			local holdS = Config.Base.SELL_HOLD_S or 0.8
			local fillF = Instance.new("Frame")
			fillF.Name = "HoldFill"
			fillF.BorderSizePixel = 0
			fillF.BackgroundColor3 = C.white
			fillF.BackgroundTransparency = 0.55
			fillF.Size = UDim2.fromScale(0, 1)
			fillF.ZIndex = (go.face.ZIndex or 3) + 1
			fillF.Active = false
			fillF.Parent = go.face
			local holding = nil
			local function endHold()
				holding = nil
				fillF.Size = UDim2.fromScale(0, 1)
				go.root:SetAttribute("Holding", false)
			end
			local function beginHold()
				if holding then
					return
				end
				local me = {}
				holding = me
				go.root:SetAttribute("Holding", true)
				local t0 = os.clock()
				task.spawn(function()
					while holding == me and go.root.Parent do
						local a = math.clamp((os.clock() - t0) / holdS, 0, 1)
						fillF.Size = UDim2.fromScale(a, 1)
						if a >= 1 then
							holding = nil
							commit()
							return
						end
						task.wait()
					end
				end)
			end
			local HOLD_INPUT = { [Enum.UserInputType.MouseButton1] = true, [Enum.UserInputType.Touch] = true }
			local HOLD_KEY = { [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.Return] = true }
			for _, o in ipairs({ go.face, go.root:FindFirstChild("Hit", true) }) do
				if o and o:IsA("GuiObject") then
					o.InputBegan:Connect(function(io)
						if HOLD_INPUT[io.UserInputType] or HOLD_KEY[io.KeyCode] then
							beginHold()
						end
					end)
					o.InputEnded:Connect(function(io)
						if HOLD_INPUT[io.UserInputType] or HOLD_KEY[io.KeyCode] then
							endHold()
						end
					end)
				end
			end
			Confirm._beginHold, Confirm._endHold = beginHold, endHold -- the checks hold it as a finger would
		else
			go.onActivated(commit)
		end
		return contentH + 12 + th, cancel.face
	end)
	return m
end

function Confirm.sell(info)
	return open("sell", info)
end

function Confirm.swap(info)
	return open("swap", info)
end

function Confirm.sellPlaced(info)
	return open("sellPlaced", info)
end

function Confirm.kind(): string?
	return if Confirm.isOpen() then openKind else nil
end

function Confirm.start(ctx)
	task.spawn(function()
		local ok, r = pcall(Net.get, "Carry", "State")
		if ok then
			r.OnClientEvent:Connect(function(p)
				if typeof(p) == "table" and p.state ~= "carrying" and openKind ~= "sellPlaced" then
					Confirm.close()
				end
			end)
		end
	end)
end

return Confirm
