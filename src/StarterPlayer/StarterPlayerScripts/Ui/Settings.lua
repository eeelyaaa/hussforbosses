--!nonstrict
-- Ui/Settings: music and effects volume (brief controls: the gear tile or M; ui-kit/phone-settings.png), plain function version (M2-13).
--   Settings.open() / close() / toggle() / isOpen()      Settings.values() -> { music, effects } (0..1, the server's saved ones)
-- Each row: a slider (drag), "-" and "+" (steps of 0.1, for the gamepad and for fine taps), and the percentage. Changes go to
-- Profile.Settings { music, effects } 0.5 s after the last change (the server's rate is 2 a second) and when the panel closes.
-- The server rounds to 0.05 and keeps the number; the mix that uses the numbers is M4 (TEAM CALL M2-01-7).
-- UI look pass (m3-feel.md, Settings rows): two toggle rows, "Screen shake" (default on) and "Reduced motion" (default off). A press
-- calls Controllers/Feel.setOptions{ shake, reducedMotion } at once (guarded: no Feel, no error) and sends both booleans in the same
-- Profile.Settings payload. The server keeps only music and effects until the data owner adds the two keys (Schema DEFAULTS and
-- validate, Session's handler: team/verification/m3-ui-look-pass.md, "For the data owner"); onProfile reads them back when they exist.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local ScreenFun = require(script.Parent.ScreenFun)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local Settings = { AUTO_START = true }
local modal, tile = nil, nil
local vals = { music = 1, effects = 1, shake = true, reducedMotion = false }
local dirty, sendToken, dragging = false, 0, false

-- M4-05: Settings.onChange(fn(music, effects)) -> disconnect. Controllers/Audio drives its SoundGroups from it: fn runs at once with the
-- current values and again on every slider change (live, before the 0.5 s send) and every value the server's Profile.Changed brings.
local changeFns = {}
local function notify()
	for _, fn in ipairs(table.clone(changeFns)) do
		task.spawn(fn, vals.music, vals.effects)
	end
end
function Settings.onChange(fn)
	table.insert(changeFns, fn)
	task.spawn(fn, vals.music, vals.effects)
	return function()
		local i = table.find(changeFns, fn)
		if i then
			table.remove(changeFns, i)
		end
	end
end

local function snap(v: number): number
	return math.floor(math.clamp(v, 0, 1) / 0.05 + 0.5) * 0.05
end

local function flush()
	if not dirty then
		return
	end
	dirty = false
	local payload = { music = snap(vals.music), effects = snap(vals.effects), shake = vals.shake, reducedMotion = vals.reducedMotion }
	task.spawn(function()
		local ok, r = pcall(Net.get, "Profile", "Settings")
		if ok then
			r:FireServer(payload)
		end
	end)
end

local function schedule()
	notify()
	dirty = true
	sendToken += 1
	local my = sendToken
	task.delay(0.5, function()
		if my == sendToken then
			flush()
		end
	end)
end

local function slider(body: Frame, y: number, h: number, key: string, iconKey: string, label: string)
	local r = Kit.Bare(body, { name = "Row_" .. key, fill = C.white, size = UDim2.new(1, 0, 0, h), position = UDim2.fromOffset(0, y), quiet = true, outline = U.wellOutlinePx })
	r.ZIndex = 3
	local icon = Kit.Icon(r, iconKey, { size = 36, position = UDim2.new(0, 10, 0.5, 0), anchor = Vector2.new(0, 0.5), standIn = C.plateBlue })
	icon.ZIndex = 4
	local t = Kit.Text(r, { text = label, size = TY.name, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(54, 0), sizeU = UDim2.fromOffset(100, h) })
	t.ZIndex = 4
	local pct = Kit.Text(r, { name = "Percent", text = "", size = TY.name, color = C.ink, plain = true, align = Enum.TextXAlignment.Right, position = UDim2.new(1, -10, 0, 0), anchor = Vector2.new(1, 0), sizeU = UDim2.fromOffset(60, h) })
	pct.ZIndex = 4
	local bw = math.max(36, Kit.minDesign(U.touchMin))
	local function step(label2, x, anchorX, dv)
		local b = Kit.Button(r, { name = "Step", text = label2, fill = C.white, ink = true, textSize = TY.button, size = UDim2.fromOffset(bw, bw), position = UDim2.new(x, anchorX, 0.5, -bw / 2 - 2) })
		b.root.ZIndex = 4
		b.onActivated(function()
			vals[key] = snap(vals[key] + dv)
			schedule()
			modal.refresh()
		end)
		return b
	end
	local left = 160
	local minus = step(N.ui.settings.less, 0, left, -0.1)
	local plus = step(N.ui.settings.more, 1, -(10 + 60 + bw + 6), 0.1)
	local trackX0, trackX1 = left + bw + 8, 10 + 60 + bw + 6 + bw + 8 -- from the left, from the right
	local hit = Instance.new("Frame") -- the whole track row catches the touch (at least 44 px tall)
	hit.Name = "Hit"
	hit.BackgroundTransparency = 1
	hit.Active = true
	hit.Position = UDim2.new(0, trackX0, 0, 0)
	hit.Size = UDim2.new(1, -(trackX0 + trackX1), 1, 0)
	hit.ZIndex = 4
	hit.Parent = r
	-- REL-PT-7 (the generic overlap row: at 0 % and 100 % the knob, 26 wide with its outline, hung over the "-" / "+" buttons): the track is
	-- inset in its row by half the knob and its outline, so the knob's ends stay inside the touch row and clear of both buttons
	local kin = 13 + math.ceil(U.outlinePx / math.max(Kit.scale(), 0.01))
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = C.pipEmpty
	track.BorderSizePixel = 0
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.Position = UDim2.new(0, kin, 0.5, 0)
	track.Size = UDim2.new(1, -2 * kin, 0, 14)
	track.ZIndex = 4
	track.Parent = hit
	local fillBar = Instance.new("Frame")
	fillBar.Name = "Fill"
	fillBar.BackgroundColor3 = C.plateBlue
	fillBar.BorderSizePixel = 0
	fillBar.Size = UDim2.fromScale(vals[key], 1)
	fillBar.ZIndex = 5
	fillBar.Parent = track
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.BackgroundColor3 = C.white
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.new(vals[key], 0, 0.5, 0)
	knob.Size = UDim2.fromOffset(26, 34)
	knob.ZIndex = 6
	local kc = Instance.new("UICorner")
	kc.CornerRadius = UDim.new(0, U.radiusPx)
	kc.Parent = knob
	local ks = Instance.new("UIStroke")
	ks.Color = C.ink
	ks.Thickness = U.outlinePx
	ks.Parent = knob
	Kit.StudTile(knob) -- UI look pass: the knob is a surface too
	knob.Parent = track
	pct.Text = string.format("%d", math.floor(vals[key] * 100 + 0.5)) .. N.ui.percent

	local function setFrom(x: number)
		local f = snap((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)) -- REL-PT-7: the inset track is the 0..1 range
		vals[key] = f
		fillBar.Size = UDim2.fromScale(f, 1)
		knob.Position = UDim2.new(f, 0, 0.5, 0)
		pct.Text = string.format("%d", math.floor(f * 100 + 0.5)) .. N.ui.percent
		schedule()
	end
	local moveConn, endConn
	hit.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			Kit.popScale(knob, Config.UiScreens.SETTINGS.HANDLE_POP, 0.05, 0.08) -- A-2 3.6: the handle pops as it is grabbed
			setFrom(io.Position.X)
			moveConn = UserInputService.InputChanged:Connect(function(m)
				if m.UserInputType == Enum.UserInputType.MouseMovement or m.UserInputType == Enum.UserInputType.Touch then
					setFrom(m.Position.X)
				end
			end)
			endConn = UserInputService.InputEnded:Connect(function(e)
				if e.UserInputType == Enum.UserInputType.MouseButton1 or e.UserInputType == Enum.UserInputType.Touch then
					dragging = false
					moveConn:Disconnect()
					endConn:Disconnect()
				end
			end)
		end
	end)
	return minus.face
end

-- Feel is fetched when used (never at load: no require cycle); a missing module or setOptions is skipped.
local function applyFeel()
	local ok, Feel = pcall(function()
		return require(script.Parent.Parent.Controllers.Feel)
	end)
	if ok and type(Feel) == "table" and type(Feel.setOptions) == "function" then
		pcall(Feel.setOptions, { shake = vals.shake, reducedMotion = vals.reducedMotion })
	end
end
Settings._applyFeel = applyFeel

-- A toggle row: quiet-studded white well, the label, an ON / OFF stud button on the right (green ON, white OFF with ink text).
local function toggleRow(body: Frame, y: number, h: number, key: string, label: string)
	local r = Kit.Bare(body, { name = "Row_" .. key, fill = C.white, size = UDim2.new(1, 0, 0, h), position = UDim2.fromOffset(0, y), quiet = true, outline = U.wellOutlinePx })
	r.ZIndex = 3
	local t = Kit.Text(r, { name = "Label", text = label, size = TY.name, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(14, 0), sizeU = UDim2.new(1, -150, 1, 0) })
	t.ZIndex = 4
	local on = vals[key] == true
	-- the same sliding switch as the Auto Punch row (A-2 3.6): the knob slides in 0.10 s and pops, the toggle sound plays; the row is not rebuilt
	local b = ScreenFun.switch(r, on, function(now)
		vals[key] = now
		applyFeel()
		schedule()
	end)
	b.Name = "Toggle_" .. key
	b.Position = UDim2.new(1, -10, 0.5, 0)
	return b
end

local function build(body: Frame)
	local h = math.max(66, Kit.minDesign(U.touchMin) + 12)
	local f1 = slider(body, 0, h, "music", "music", N.ui.settings.music)
	slider(body, h + 8, h, "effects", "effects", N.ui.settings.effects)
	local th = math.max(52, Kit.minDesign(U.touchMin) + 4) -- four rows still fit the 640x300 phone's height
	toggleRow(body, 2 * (h + 8), th, "shake", N.ui.settings.shake)
	toggleRow(body, 2 * (h + 8) + th + 8, th, "reducedMotion", N.ui.settings.reducedMotion)
	return 2 * (h + 8) + 2 * th + 8, f1
end

function Settings.open()
	if not modal then
		return
	end
	modal.open(function(body)
		return (build(body))
	end)
end

function Settings.close()
	if modal then
		modal.close()
	end
end

function Settings.toggle()
	if modal and modal.isOpen() then
		modal.close()
	else
		Settings.open()
	end
end

function Settings.isOpen()
	return modal ~= nil and modal.isOpen()
end

function Settings.values()
	return { music = vals.music, effects = vals.effects, shake = vals.shake, reducedMotion = vals.reducedMotion }
end

function Settings.onProfile(p)
	if typeof(p) == "table" and typeof(p.settings) == "table" and not dragging and not dirty then
		for _, k in ipairs({ "music", "effects" }) do
			if typeof(p.settings[k]) == "number" then
				vals[k] = math.clamp(p.settings[k], 0, 1)
			end
		end
		local feelChanged = false
		for _, k in ipairs({ "shake", "reducedMotion" }) do
			if typeof(p.settings[k]) == "boolean" and vals[k] ~= p.settings[k] then
				vals[k] = p.settings[k]
				feelChanged = true
			end
		end
		if feelChanged then
			applyFeel()
		end
		notify()
		if modal and modal.isOpen() then
			modal.refresh()
		end
	end
end

function Settings.build()
	modal = Hud.modal("Settings", { title = N.ui.settings.title, width = 600 })
	modal.onClose(flush)
	tile = Hud.tile("settings", N.ui.tiles.settings, 3, Settings.toggle)
end

function Settings.start(ctx)
	if not Hud.root() then
		return
	end
	Settings.build()
	UserInputService.InputBegan:Connect(function(io, processed)
		if not processed and (io.KeyCode == Enum.KeyCode.M or (io.KeyCode == Enum.KeyCode.DPadLeft and game:GetService("GuiService").SelectedObject == nil)) then -- REL-CONSOLE: the D-pad walks a menu while one holds the selection
			Settings.toggle()
		end
	end)
	task.spawn(function()
		local ok, r = pcall(Net.get, "Profile", "Changed")
		if ok then
			r.OnClientEvent:Connect(Settings.onProfile)
		end
	end)
end

return Settings
