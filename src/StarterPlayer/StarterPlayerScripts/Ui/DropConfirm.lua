--!nonstrict
-- Ui/DropConfirm (REL-CARRY-2; the manager, 2026-11-30: "need a drop button when holding a boss that you fought /hussed and are
-- carrying back. to get rid of it."): the card the DROP tile, G and gamepad Y open. Built like Ui/Confirm's precious-sale card (Hud.modal,
-- the boss's name and rarity chip on the left, the text on the right, CANCEL and the confirm button).
-- REL-CARRY-10 (the manager, 2026-11-30: "it can stay for the regular 8 - 10 secfonds like when they run into an obstacle"): DROP is
-- the hazard drop. The text says what happens, reading the seconds from Config.Carry.GRAB_S:
--   a fight boss : dropText (on the ground for {seconds} s, walk into it or GRAB, then gone); a Titan adds dropTitanLine;
--   a crate boss : dropCrateText (back in the crate);  a spot boss: dropSpotText (back on its spot); a bought one adds dropBoughtLine.
-- TEAM CALL REL-CARRY-10b: one TAP on DROP confirms (the drop can be undone for GRAB_S, a crate or spot boss is never lost); a Titan
-- keeps the HOLD (Config.Base.SELL_HOLD_S), as it is gone for good when its timer ends. The text is a bare text box (outlined text on
-- the panel, no filled background: the manager's rule for text-only lines).
--   DropConfirm.open(info)  info = { creatureId, level, bought = 'spin'|'pack'|true|false, titan = boolean, origin = 'fight'|'crate'|'spot'? }
--   (no origin: a bought boss is read as a crate boss, anything else as a fight boss)
--   DropConfirm.close()  DropConfirm.isOpen()
-- Closes itself when the carry ends (Carry.State not 'carrying'), on the dim, the X, CANCEL or the B button. One hold sends once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local DropConfirm = { AUTO_START = true }
local modal = nil
local sentAt = 0
DropConfirm.sent = 0 -- the checks read how many drops were sent

local function fill(text: string, v): string
	return (string.gsub(text, "{(%w+)}", function(k)
		return if v[k] ~= nil then tostring(v[k]) else nil
	end))
end

function DropConfirm.isOpen(): boolean
	return modal ~= nil and modal.isOpen()
end

function DropConfirm.close()
	if modal then
		modal.close()
		modal = nil
	end
end

local function send()
	if os.clock() - sentAt < 1.1 then -- Carry.Drop's rate is 1 a second (Shared/Net)
		return
	end
	sentAt = os.clock()
	DropConfirm.sent += 1
	task.spawn(function()
		local ok, r = pcall(Net.get, "Carry", "Drop")
		if ok then
			r:FireServer({ sure = true })
		end
	end)
end

function DropConfirm.open(info)
	DropConfirm.close()
	local cn = N.ui.confirm
	local bought = info.bought == true or info.bought == "spin" or info.bought == "pack"
	local titan = info.titan == true
	local origin = info.origin
	if origin ~= "fight" and origin ~= "crate" and origin ~= "spot" then
		origin = if bought then "crate" else "fight"
	end
	local vals = { boss = N.creatures[info.creatureId] or tostring(info.creatureId), n = info.level or 1, seconds = Config.Carry.GRAB_S }
	local text = fill(if origin == "crate" then cn.dropCrateText elseif origin == "spot" then cn.dropSpotText else cn.dropText, vals)
	if bought then
		text ..= cn.dropBoughtLine
	elseif titan and origin == "fight" then
		text ..= fill(cn.dropTitanLine, vals)
	end
	-- M7.5 friction F3: a fight boss dropped in a Stampede loses the pack for this carry (Systems/Carry: a re-grab never re-arms it). The
	-- attribute is the server's (Player.Stampede); DropConfirm._stampede overrides it for the checks.
	local stampede = DropConfirm._stampede
	if stampede == nil then
		local lp = game:GetService("Players").LocalPlayer
		stampede = lp ~= nil and lp:GetAttribute("Stampede") == true
	end
	if stampede == true and origin == "fight" and cn.dropPackLine then
		text ..= cn.dropPackLine
	end
	DropConfirm.text = text -- the checks read the card's words
	local hold = titan and origin == "fight" -- REL-CARRY-10b: only a Titan that can be lost keeps the hold
	DropConfirm.hold = hold
	local _, tier = Ids.parseCreature(info.creatureId)
	modal = Hud.modal("DropConfirm", { width = 520, stack = true })
	local m = modal
	m.open(function(body)
		m.title.Text = string.upper(cn.dropTitle)
		local th = math.max(U.buttonH, Kit.minDesign(U.touchMin))
		local yTag = if bought then U.tierChipH + 4 + 6 else 0
		local contentH = math.max(150, yTag + Kit.measure(text, TY.small, 520 - 2 * U.panelPad - 128 - 18, false).Y + 14)
		local pic = Kit.Plate(body, { name = "Pic", fill = C.padStone, size = UDim2.fromOffset(120, contentH), quiet = true, outline = U.wellOutlinePx })
		pic.ZIndex = 3
		local nm = Kit.Text(pic, { name = "BossName", text = vals.boss, size = TY.name, color = C.ink, plain = true, position = UDim2.fromOffset(6, 8), sizeU = UDim2.new(1, -12, 0, 70) })
		nm.TextWrapped = true
		nm.ZIndex = 4
		local chip = Kit.Plate(pic, { name = "TierChip", fill = (Kit.rarityStyle(info.creatureId, tier)), size = UDim2.new(1, -4, 0, U.tierChipH), position = UDim2.new(0, 2, 1, -(U.tierChipH + 8)), quiet = true, outline = U.wellOutlinePx })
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
		-- a bare text box: no filled background behind the text (the manager's rule)
		Hud.textBox(body, { name = "DropText", size = UDim2.new(1, -128, 0, contentH - y), position = UDim2.fromOffset(128, y), text = text, textSize = TY.small })
		local cancel = Kit.Button(body, { name = "Cancel", text = cn.cancel, fill = C.white, ink = true, textSize = TY.button, size = UDim2.new(0.5, -6, 0, th), position = UDim2.fromOffset(0, contentH + 12) })
		cancel.root.ZIndex = 3
		cancel.onActivated(DropConfirm.close)
		local go = Kit.Button(body, { name = "Confirm", text = if hold then cn.holdDrop else cn.confirmDrop, fill = C.alarmOrange, textSize = TY.button, size = UDim2.new(0.5, -6, 0, th), position = UDim2.new(0.5, 6, 0, contentH + 12) })
		go.root.ZIndex = 3
		go.root:SetAttribute("Stronger", true)
		DropConfirm._go = go
		local function commit()
			send()
			DropConfirm.close()
		end
		DropConfirm._commit = commit -- the checks press it as a finger would
		if not hold then
			-- REL-CARRY-10b: one tap (mouse, touch, gamepad A on the selected button) confirms
			go.root:SetAttribute("Holding", false)
			go.onActivated(commit)
			DropConfirm._beginHold, DropConfirm._endHold = commit, function() end
			return contentH + 12 + th, cancel.face
		end
		-- hold to drop (as Ui/Confirm's precious sale): a fill runs across the button; letting go early empties it. Mouse, touch,
		-- gamepad A and Enter all hold.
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
		DropConfirm._beginHold, DropConfirm._endHold = beginHold, endHold -- the checks hold it as a finger would
		return contentH + 12 + th, cancel.face
	end)
	return m
end

function DropConfirm.start(_ctx)
	task.spawn(function()
		local ok, r = pcall(Net.get, "Carry", "State")
		if ok then
			r.OnClientEvent:Connect(function(p)
				if typeof(p) == "table" and p.state ~= "carrying" then
					DropConfirm.close()
				end
			end)
		end
	end)
end

return DropConfirm
