--!nonstrict
-- Ui/AdminGift: the creator's pet gift panel (ADMIN-GIFT; the manager, 2026-12-02) and every player's "<from> gave you <pet>!" toast.
-- The client decides nothing: the GIFT button and the panel exist only after the server sends Profile.GiftAccess { on = true }, which it
-- sends ONLY to Config.Admin.CREATORS (Systems/AdminGift). Every GIVE / REMOVE / SAVE GIFT is a Profile.Gift request the server checks again.
--   * GIFT button: in Roblox's top bar, just right of Roblox's own buttons (GuiService.TopbarInset), so it never meets the HUD columns,
--     the counters, the event banner or the toasts (all below the bar) on a phone or a desktop. Keyboard T, gamepad R1 open and close it.
--   * Panel (Hud.modal "AdminGift"): every player in this server, their 7 pets (4 + 3 cells): GIVE (not owned), REMOVE (given), BOUGHT
--     (bought through Roblox: no button). Below: "NOT IN THIS SERVER: USER ID" (a box, FIND), then that user's 7 pets: SAVE GIFT (waits
--     for their next join) or WAITING (press to take it back). A list longer than the screen scrolls (Hud.modal). Gamepad: D-pad / stick
--     between buttons, A presses, B closes (Hud.modal's own handling).
--   * Toasts: the receiver's gift line (Profile.Gifted); the creator's result lines (Profile.GiftState).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local AdminGift = { AUTO_START = true }

local W = 640 -- the panel's width (design px); fits the 874-wide design frame of the smallest phone
local COLS = 4
local ICON = 32

local access = false
local modal, button, buttonConns = nil, nil, {}
local players = {} -- the last GiftState's rows
local pending = nil -- { userId, name, pets = { petId } } for the id in the box
local busy = {} -- "<userId>|<petId>" -> true while a request is out
local idText = ""
local boxFocused, refreshWanted = false, false

local function words()
	return (N.ui and N.ui.adminGift) or {}
end
local function petName(petId)
	return (N.pets and N.pets[petId]) or petId
end

local function toast(text, kind)
	local ok, Toasts = pcall(function()
		return require(script.Parent.Toasts)
	end)
	if ok and type(Toasts) == "table" and type(Toasts.show) == "function" and typeof(text) == "string" and text ~= "" then
		Toasts.show(text, kind)
	end
end

local sendFn = nil -- checks: AdminGift._setSendFn(fn) records requests instead of firing the remote
local function send(payload)
	if sendFn then
		sendFn(payload)
		return
	end
	task.spawn(function()
		local ok, r = pcall(Net.get, "Profile", "Gift")
		if ok then
			r:FireServer(payload)
		end
	end)
end
AdminGift._send = send
function AdminGift._setSendFn(fn)
	sendFn = fn
end

local function refresh()
	if modal and modal.isOpen() then
		if boxFocused then
			refreshWanted = true -- a rebuild would drop the typing; it waits for the box to lose focus
		else
			modal.refresh()
		end
	end
end

-- ------------------------------------------------------------------------------------------------ the panel
-- One pet cell: a white well, the pet's picture and name, and the action button (or BOUGHT). Returns nothing.
local function cell(parent, x, y, cw, ch, bh, petId, label, enabled, fill, onPress)
	local well = Kit.Well(parent, { name = "Pet_" .. petId, picture = true, fill = C.white, size = UDim2.fromOffset(cw, ch), position = UDim2.fromOffset(x, y) })
	well.ZIndex = 3
	local pic = Kit.Icon(well, petId, { name = "Pic", size = ICON, position = UDim2.fromOffset(6, 6) })
	pic.ZIndex = 4
	local t = Kit.Text(well, { name = "Name", text = petName(petId), size = TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(ICON + 12, 6), sizeU = UDim2.fromOffset(cw - ICON - 18, ICON) })
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.ZIndex = 4
	if label then
		local b = Kit.Button(well, { name = "Act", text = label, fill = fill or C.white, ink = fill == nil, textSize = TY.small, size = UDim2.fromOffset(cw - 12, bh), position = UDim2.fromOffset(6, ICON + 10) })
		b.root.ZIndex = 4
		b.setEnabled(enabled)
		if enabled then
			b.onActivated(onPress)
		end
	end
end

local function grid(body, y, bw, rowKey, stateOf, onPress)
	local gap = U.gap
	local cw = math.floor((bw - (COLS - 1) * gap) / COLS)
	local bh = math.max(36, Kit.minDesign(U.touchMin))
	local ch = ICON + 10 + bh + U.lipPx + 6
	for i, petId in ipairs(Config.Pets.ORDER) do
		local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
		local label, enabled, fill = stateOf(petId)
		local key = rowKey .. "|" .. petId
		cell(body, col * (cw + gap), y + row * (ch + gap), cw, ch, bh, petId, label, enabled and not busy[key], fill, function()
			busy[key] = true
			onPress(petId, key)
			refresh()
		end)
	end
	local rows = math.ceil(#Config.Pets.ORDER / COLS)
	return y + rows * ch + (rows - 1) * gap
end

local function build(body)
	local w = words()
	local bw = W - 2 * U.panelPad
	local y = 0
	local lineH = 26
	for _, r in ipairs(players) do
		local name = Kit.Text(body, { name = "Player_" .. tostring(r.userId), text = ("%s  @%s"):format(r.name, r.user), size = TY.name, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(2, y), sizeU = UDim2.fromOffset(bw - 4, lineH) })
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.ZIndex = 4
		y += lineH + 2
		y = grid(body, y, bw, tostring(r.userId), function(petId)
			local own = r.pets and r.pets[petId]
			if own == "gift" then
				return w.remove, true, nil
			elseif own == "bought" or own == "both" then
				return w.bought, false, nil
			end
			return w.give, true, C.cashGreen
		end, function(petId)
			local own = r.pets and r.pets[petId]
			send({ action = if own == "gift" then "remove" else "give", userId = r.userId, petId = petId })
		end)
		y += 14
	end
	if #players == 0 then
		local t = Kit.Text(body, { name = "None", text = w.none or "", size = TY.name, align = Enum.TextXAlignment.Left, sizeU = UDim2.fromOffset(bw, lineH), position = UDim2.fromOffset(2, y) })
		t.ZIndex = 4
		y += lineH + 10
	end
	-- not in this server: by user id
	local head = Kit.Text(body, { name = "ById", text = w.byId or "", size = TY.name, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(2, y), sizeU = UDim2.fromOffset(bw - 4, lineH) })
	head.ZIndex = 4
	y += lineH + 4
	local bh = math.max(36, Kit.minDesign(U.touchMin))
	local findW = 120
	local well = Kit.Well(body, { name = "IdWell", picture = true, fill = C.white, size = UDim2.fromOffset(bw - findW - U.gap, bh), position = UDim2.fromOffset(0, y) })
	well.ZIndex = 3
	local box = Instance.new("TextBox")
	box.Name = "IdBox"
	box.BackgroundTransparency = 1
	box.ClearTextOnFocus = false
	box.Text = idText
	box.PlaceholderText = w.idHint or ""
	box.PlaceholderColor3 = Kit.lighten(C.ink, 0.5)
	box.TextColor3 = C.ink
	box.FontFace = Kit.Font(true)
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.Size = UDim2.new(1, -16, 1, 0)
	box.Position = UDim2.fromOffset(8, 0)
	box.ZIndex = 4
	box.Parent = well
	Kit.setTextSize(box, TY.name)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local clean = string.gsub(box.Text, "%D", "")
		clean = string.sub(clean, 1, 15)
		if clean ~= box.Text then
			box.Text = clean
		end
		idText = clean
	end)
	box.Focused:Connect(function()
		boxFocused = true
	end)
	box.FocusLost:Connect(function(enter)
		boxFocused = false
		if enter and idText ~= "" then
			send({ action = "peek", userId = tonumber(idText) })
		end
		if refreshWanted then
			refreshWanted = false
			refresh()
		end
	end)
	local find = Kit.Button(body, { name = "Find", text = w.find or "", fill = C.plateBlue, textSize = TY.button, size = UDim2.fromOffset(findW, bh), position = UDim2.fromOffset(bw - findW, y) })
	find.root.ZIndex = 4
	find.onActivated(function()
		local id = tonumber(idText)
		if id and id >= 1 then
			send({ action = "peek", userId = id })
		end
	end)
	y += bh + U.lipPx + 8
	local id = tonumber(idText)
	if pending and id and pending.userId == id then
		local nm = if pending.name ~= "" then pending.name else "?"
		local line = Hud.fill(w.pendingFor or "", { name = nm, id = tostring(id) })
		local t = Kit.Text(body, { name = "PendingFor", text = line, size = TY.small, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(2, y), sizeU = UDim2.fromOffset(bw - 4, 22) })
		t.TextTruncate = Enum.TextTruncate.AtEnd
		t.ZIndex = 4
		y += 24
		local waiting = {}
		for _, p in ipairs(pending.pets or {}) do
			waiting[p] = true
		end
		y = grid(body, y, bw, "id" .. tostring(id), function(petId)
			if waiting[petId] then
				return w.waiting, true, nil
			end
			return w.pend, true, C.cashGreen
		end, function(petId)
			send({ action = if waiting[petId] then "unpend" else "pend", userId = id, petId = petId })
		end)
		y += 6
	end
	return y
end

function AdminGift.open()
	if not access or not modal then
		return
	end
	modal.open(function(body)
		return build(body)
	end)
	send({ action = "list" })
end

function AdminGift.toggle()
	if modal and modal.isOpen() then
		modal.close()
	else
		AdminGift.open()
	end
end

function AdminGift.isOpen()
	return modal ~= nil and modal.isOpen()
end

-- ------------------------------------------------------------------------------------------------ the GIFT button
local function placeButton()
	if not button then
		return
	end
	local s = math.max(Kit.scale(), 0.01)
	local bar = AdminGift.testBar or GuiService.TopbarInset -- checks: a Rect standing in for a device's top bar (screen px)
	local barH = bar.Max.Y - bar.Min.Y
	local h = Kit.minDesign(U.touchMin)
	local wBtn = 72
	if barH >= 20 then
		-- in the bar, right of Roblox's own buttons, centred on it; the 44 px touch floor (screen px) even where the bar is thinner
		button.root.Size = UDim2.fromOffset(wBtn, h)
		button.root.Position = UDim2.fromOffset(math.ceil((bar.Min.X + 8) / s), math.max(0, math.floor((bar.Min.Y + barH / 2) / s - button.root.Size.Y.Offset / 2)))
	else
		-- no top bar (it is hidden): the top centre-left, above where the counters start
		button.root.Size = UDim2.fromOffset(wBtn, h)
		button.root.Position = UDim2.fromOffset(math.ceil(Kit.safeInsets().left) + 120, 4)
	end
end

local function buildButton()
	local root = Hud.root()
	if not root or button then
		return
	end
	button = Kit.Button(root, { name = "AdminGiftButton", text = words().tile or "", fill = C.white, ink = true, textSize = TY.small, size = UDim2.fromOffset(72, 44) })
	button.root.ZIndex = 20
	button.onActivated(AdminGift.toggle)
	placeButton()
	table.insert(buttonConns, GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeButton))
	local unsub = Kit.onScale(placeButton)
	table.insert(buttonConns, { Disconnect = function()
		if type(unsub) == "function" then
			unsub()
		elseif type(unsub) == "table" and unsub.Disconnect then
			unsub.Disconnect()
		end
	end })
end

local function dropButton()
	for _, c in ipairs(buttonConns) do
		pcall(function()
			c:Disconnect()
		end)
	end
	buttonConns = {}
	if button then
		button.root:Destroy()
		button = nil
	end
	if modal and modal.isOpen() then
		modal.close()
	end
end

function AdminGift.button()
	return button
end
function AdminGift.hasAccess()
	return access
end

-- ------------------------------------------------------------------------------------------------ server messages
function AdminGift.onAccess(p)
	if typeof(p) ~= "table" then
		return
	end
	if p.on == true then
		access = true
		buildButton()
	else
		access = false
		players, pending = {}, nil
		dropButton()
	end
end

function AdminGift.onState(p)
	if not access or typeof(p) ~= "table" then
		return
	end
	if typeof(p.players) == "table" then
		players = p.players
	end
	if typeof(p.pending) == "table" then
		pending = p.pending
	end
	busy = {}
	local w = words()
	local nameOf = ""
	for _, r in ipairs(players) do
		if r.userId == p.userId then
			nameOf = r.name
		end
	end
	if p.ok == true then
		local pet = if typeof(p.petId) == "string" then petName(p.petId) else ""
		local pn = if pending and typeof(pending.name) == "string" and pending.name ~= "" then pending.name else tostring(p.userId)
		if p.action == "give" then
			toast(Hud.fill(w.gave or "", { pet = pet, name = nameOf }), "good")
		elseif p.action == "remove" then
			toast(Hud.fill(w.took or "", { pet = pet, name = nameOf }), "info")
		elseif p.action == "pend" then
			toast(Hud.fill(w.pended or "", { pet = pet, name = pn, id = tostring(p.userId) }), "good")
		elseif p.action == "unpend" then
			toast(Hud.fill(w.unpended or "", { pet = pet, name = pn }), "info")
		elseif p.action == "peek" and pending and #(pending.pets or {}) == 0 then
			toast(Hud.fill(w.pendingNone or "", { name = pn, id = tostring(p.userId) }), "info")
		end
	elseif p.ok == false then
		local r = w.reasons or {}
		toast(r[p.reason] or r.bad or "", "warn")
	end
	refresh()
end

function AdminGift.onGifted(p)
	if typeof(p) ~= "table" or typeof(p.petId) ~= "string" or N.pets == nil or N.pets[p.petId] == nil then
		return
	end
	local from = if typeof(p.from) == "string" and p.from ~= "" then p.from else "?"
	toast(Hud.fill(words().toast or "", { from = from, pet = petName(p.petId) }), "good")
end

-- The panel object (also the checks' entry: Hud.build, then AdminGift.build, then onAccess / onState with fake data). Resets state.
function AdminGift.build()
	dropButton()
	access, players, pending, busy, idText = false, {}, nil, {}, ""
	modal = Hud.modal("AdminGift", { title = words().title, width = W })
end
function AdminGift.panel()
	return modal
end

function AdminGift.start(_ctx)
	if not Hud.root() then
		return
	end
	AdminGift.build()
	local function listen(name, fn)
		task.spawn(function()
			local ok, r = pcall(Net.get, "Profile", name)
			if ok then
				r.OnClientEvent:Connect(fn)
			end
		end)
	end
	listen("Gifted", AdminGift.onGifted)
	listen("GiftAccess", AdminGift.onAccess)
	listen("GiftState", AdminGift.onState)
	UserInputService.InputBegan:Connect(function(io, processed)
		if processed or not access then
			return
		end
		if io.KeyCode == Enum.KeyCode.T or io.KeyCode == Enum.KeyCode.ButtonR1 then
			AdminGift.toggle()
		end
	end)
end

return AdminGift
