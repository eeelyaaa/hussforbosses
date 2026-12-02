--!nonstrict
-- ReplicatedFirst/Loading.client.lua (LOAD-1, gui-loading 2026-12-01; the manager: "some sort of loading to help when things are full").
-- The join loading screen, started from ReplicatedFirst so it is up from the first frame. It covers the game (and blocks touch, mouse, keys and
-- gamepad underneath) until BOTH are true: the client says every join state has arrived (Players.LocalPlayer attribute Config.Loading.READY_ATTR == true,
-- set by the join handshake; this script only READS it) and the HUD's ScreenGui exists in PlayerGui. Then it fades and destroys itself.
-- Hard timeout (Config.Loading.TIMEOUT_S, 25 s): after it the screen fades anyway and logs a warning, so a player is never trapped.
-- Progress bar = the preload of the skin's first icons (light on purpose: icons only, no big files) + READY_ATTR progress (PROGRESS_ATTR 0..1) if set.
-- Why it does not use Ui/Kit: Kit lives in StarterPlayerScripts, which does not exist yet at ReplicatedFirst time. It follows the Kit's scale rule
-- (min(w/874, h/402), x0.75 on mouse and keyboard), the 14 px text floor and the Brick Brawl look from Skin.Tokens only: no colour literal, no asset id,
-- no display name here (Skin.Tokens / Skin.Icons / Skin.Names.loading). Test hooks: LoadingForce, LoadingDelay, LoadingTimeout (team/test-hooks.md).
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local startedAt = os.clock()

local Shared = ReplicatedStorage:WaitForChild("Shared", 30)
if not Shared then
	ReplicatedFirst:RemoveDefaultLoadingScreen()
	return
end
local okS, Skin = pcall(function()
	return require(Shared:WaitForChild("Skin"))
end)
local okC, Config = pcall(function()
	return require(Shared:WaitForChild("Config"))
end)
local okT, TestHooks = pcall(function()
	return require(Shared:WaitForChild("TestHooks"))
end)
if not (okS and okC) or type(Config.Loading) ~= "table" then
	warn("[HFB] Loading: shared modules did not load; no loading screen")
	ReplicatedFirst:RemoveDefaultLoadingScreen()
	return
end
local CFG = Config.Loading
local Tokens = Skin.Tokens
local C = Tokens.colors
local U = Tokens.ui
local words = Skin.get("Names.loading") or {}

local function hook(name: string): any
	if not okT then
		return nil
	end
	local ok, v = pcall(TestHooks.get, name)
	return ok and v or nil
end

local playerGui = player:WaitForChild("PlayerGui")

-- ---------------------------------------------------------------- build

local gui = Instance.new("ScreenGui")
gui.Name = "HussLoading"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = CFG.DISPLAY_ORDER
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local group = Instance.new("CanvasGroup")
group.Name = "Cover"
group.Size = UDim2.fromScale(1, 1)
group.BackgroundColor3 = C.ink
group.BackgroundTransparency = 0
group.BorderSizePixel = 0
group.Parent = gui

-- Blocks touch and mouse underneath (an invisible full-screen button that sinks the input).
local sink = Instance.new("TextButton")
sink.Name = "InputSink"
sink.Size = UDim2.fromScale(1, 1)
sink.BackgroundTransparency = 1
sink.Text = ""
sink.AutoButtonColor = false
sink.Active = true
sink.Modal = true
sink.Selectable = false
sink.ZIndex = 50
sink.Parent = gui

local root = Instance.new("Frame") -- the design frame (874 x 402) centred on the screen, drawn through a UIScale
root.Name = "Root"
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.5)
root.Size = UDim2.fromOffset(U.designW, U.designH)
root.BackgroundTransparency = 1
root.Parent = group
local uiScale = Instance.new("UIScale")
uiScale.Parent = root

local FONT = (function()
	local ok, weight = pcall(function()
		return Enum.FontWeight[Tokens.font.weight]
	end)
	return Font.new("rbxasset://fonts/families/" .. Tokens.font.family .. ".json", ok and weight or Enum.FontWeight.Bold, Enum.FontStyle.Normal)
end)()

local function textFloor(designPx: number): number
	local s = uiScale.Scale
	return math.max(designPx, math.ceil(14 / math.max(s, 0.1))) -- never under 14 px on screen
end

local function label(parent, name, text, size, color, y, h)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, -20, 0, h)
	l.Position = UDim2.new(0.5, 0, 0, y)
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.FontFace = FONT
	l.Text = text
	l.TextColor3 = color
	l.TextSize = size
	l.TextScaled = false
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	local st = Instance.new("UIStroke")
	st.Color = C.ink
	st.Thickness = U.outlinePx
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Parent = l
	return l
end

-- The panel: grey body, ink outline, hard shadow below (style guide 6; no stud tile here, to stay light).
local PW, PH = 560, 250
local shadow = Instance.new("Frame")
shadow.Name = "Shadow"
shadow.AnchorPoint = Vector2.new(0.5, 0.5)
shadow.Position = UDim2.new(0.5, 0, 0.5, U.shadowPx)
shadow.Size = UDim2.fromOffset(PW, PH)
shadow.BackgroundColor3 = C.ink
shadow.BackgroundTransparency = 1 - U.shadowAlpha
shadow.BorderSizePixel = 0
shadow.Parent = root
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(PW, PH)
panel.BackgroundColor3 = C.panelGrey
panel.BorderSizePixel = 0
panel.Parent = root
do
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, U.radiusPx)
	corner.Parent = panel
	local st = Instance.new("UIStroke")
	st.Color = C.ink
	st.Thickness = U.outlinePx
	st.Parent = panel
end

-- Emblem: the glove icon when the skin has one uploaded, else nothing (never a stand-in square on a loading screen).
local emblem
do
	local url = Skin.assetUrl(Skin.Icons and Skin.Icons.hussGlove)
	if url then
		emblem = Instance.new("ImageLabel")
		emblem.Name = "Glove"
		emblem.BackgroundTransparency = 1
		emblem.Image = url
		emblem.AnchorPoint = Vector2.new(0.5, 0)
		emblem.Position = UDim2.new(0.5, 0, 0, 14)
		emblem.Size = UDim2.fromOffset(CFG.GLOVE, CFG.GLOVE)
		emblem.Parent = panel
	end
end
local titleY = emblem and (14 + CFG.GLOVE + 4) or 28
local title = label(panel, "Title", string.upper(Skin.Names.game or ""), CFG.TITLE, C.white, titleY, CFG.TITLE + 6)
local barY = titleY + CFG.TITLE + 18

local back = Instance.new("Frame")
back.Name = "BarBack"
back.AnchorPoint = Vector2.new(0.5, 0)
back.Position = UDim2.new(0.5, 0, 0, barY)
back.Size = UDim2.fromOffset(CFG.BAR_W, CFG.BAR_H)
back.BackgroundColor3 = C.pipEmpty
back.BorderSizePixel = 0
back.Parent = panel
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, U.radiusPx)
	c.Parent = back
	local st = Instance.new("UIStroke")
	st.Color = C.ink
	st.Thickness = U.wellOutlinePx
	st.Parent = back
end
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.BackgroundColor3 = C.hussRed
fill.BorderSizePixel = 0
fill.Size = UDim2.fromScale(0, 1)
fill.Parent = back
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, U.radiusPx)
	c.Parent = fill
end
local lineLabel = label(panel, "Line", words.line or "", CFG.LINE, C.white, barY + CFG.BAR_H + 14, CFG.LINE + 8)

local function fit()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(U.designW, U.designH)
	local mouse = UserInputService.KeyboardEnabled and UserInputService.MouseEnabled and not UserInputService.TouchEnabled
	local s = math.min(vp.X / U.designW, vp.Y / U.designH)
	if mouse then
		s *= U.mouseScale
	end
	uiScale.Scale = math.max(s, 0.1)
	root.Size = UDim2.fromOffset(vp.X / uiScale.Scale, vp.Y / uiScale.Scale)
	root.Position = UDim2.fromScale(0.5, 0.5)
	for _, l in ipairs({ title, lineLabel }) do
		local design = if l == title then CFG.TITLE else CFG.LINE
		l.TextSize = textFloor(design)
	end
end
fit()
local camConn
local function watchCamera()
	local cam = workspace.CurrentCamera
	if cam then
		if camConn then
			camConn:Disconnect()
		end
		camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end
end
watchCamera()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	watchCamera()
	fit()
end)

-- Our cover is up: the engine's default screen can go.
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- Gamepad and keyboard: swallow movement and the action keys underneath for as long as the screen shows.
local SINK_NAME = "HFB_LoadingSink"
local function sinkInput()
	return Enum.ContextActionResult.Sink
end
ContextActionService:BindActionAtPriority(
	SINK_NAME,
	sinkInput,
	false,
	3000,
	Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Space,
	Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right,
	Enum.KeyCode.E, Enum.KeyCode.F, Enum.KeyCode.Q, Enum.KeyCode.R, Enum.KeyCode.Return,
	Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY,
	Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1, Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonR2,
	Enum.KeyCode.ButtonL3, Enum.KeyCode.ButtonR3, Enum.KeyCode.ButtonStart, Enum.KeyCode.ButtonSelect,
	Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight,
	Enum.KeyCode.Thumbstick1, Enum.KeyCode.Thumbstick2
)

-- ---------------------------------------------------------------- progress

local preloadFrac = 0
local preloadDone = false
task.spawn(function()
	local urls = {}
	local keys = {}
	for k, v in pairs(Skin.Icons or {}) do
		if type(v) == "number" and v > 0 then
			table.insert(keys, k)
		end
	end
	table.sort(keys)
	for i = 1, math.min(#keys, CFG.PRELOAD_ICONS) do
		local img = Instance.new("ImageLabel")
		img.Image = Skin.assetUrl(Skin.Icons[keys[i]]) :: string
		table.insert(urls, img)
	end
	if #urls == 0 then
		preloadFrac, preloadDone = 1, true
		return
	end
	local n = 0
	local ok, err = pcall(ContentProvider.PreloadAsync, ContentProvider, urls, function()
		n += 1
		preloadFrac = n / #urls
	end)
	if not ok then
		warn("[HFB] Loading: preload failed: " .. tostring(err))
	end
	for _, i in ipairs(urls) do
		i:Destroy()
	end
	preloadFrac, preloadDone = 1, true
end)

local function hudExists(): boolean
	return playerGui:FindFirstChild(CFG.HUD_GUI) ~= nil
end

local function clientReady(): boolean
	local force = hook("LoadingForce")
	if force == "ready" then
		return true
	elseif force == "hold" then
		return false
	end
	if not CFG.NEEDS_HANDSHAKE then
		return true
	end
	return player:GetAttribute(CFG.READY_ATTR) == true
end

local function target(): number
	local pre = if preloadDone then 1 else preloadFrac
	local state
	if clientReady() then
		state = 1
	else
		local p = player:GetAttribute(CFG.PROGRESS_ATTR)
		state = if type(p) == "number" then math.clamp(p, 0, 0.95) else 0
	end
	local hud = if hudExists() then 1 else 0
	return math.clamp(pre * 0.3 + state * 0.55 + hud * 0.15, 0, 1)
end

-- ---------------------------------------------------------------- run

local reduced = false
pcall(function()
	reduced = GuiService.ReducedMotionEnabled
end)

local shown = 0
local slowShown = false
local finished = false
local timedOut = false
local conn
local function finish()
	if finished then
		return
	end
	finished = true
	if conn then
		conn:Disconnect()
	end
	if timedOut then
		warn(string.format("[HFB] Loading: timed out after %.0f s (ready=%s hud=%s); showing the game anyway", os.clock() - startedAt, tostring(clientReady()), tostring(hudExists())))
	end
	fill.Size = UDim2.fromScale(1, 1)
	lineLabel.Text = words.done or lineLabel.Text
	ContextActionService:UnbindAction(SINK_NAME)
	local t = if reduced then 0.01 else CFG.FADE_S
	local tw = TweenService:Create(group, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 1 })
	tw.Completed:Once(function()
		sink.Active = false
		sink.Modal = false
		player:SetAttribute("HFB_LoadingDone", true)
		gui:Destroy()
	end)
	sink.Visible = false -- the fade must not eat taps: input is free the moment the player can see the game
	tw:Play()
end

conn = RunService.Heartbeat:Connect(function(dt)
	if finished then
		return
	end
	local elapsed = os.clock() - startedAt
	-- the bar eases toward its target and never goes back
	local goal = target()
	shown = math.max(shown, math.min(goal, shown + CFG.BAR_CATCHUP * dt))
	fill.Size = UDim2.fromScale(math.min(shown, 0.99), 1)
	if emblem and not reduced then
		emblem.Position = UDim2.new(0.5, 0, 0, 14 + math.sin(elapsed * math.pi * 2 / CFG.BOB_S) * CFG.BOB_PX * 0.5)
	end
	if not slowShown and elapsed >= CFG.SLOW_S and words.slow then
		slowShown = true
		lineLabel.Text = words.slow
	end
	local timeout = tonumber(hook("LoadingTimeout")) or CFG.TIMEOUT_S
	local minShow = math.max(CFG.MIN_SHOW_S, tonumber(hook("LoadingDelay")) or 0)
	if elapsed >= timeout then
		timedOut = true
		finish()
	elseif elapsed >= minShow and clientReady() and hudExists() and shown >= goal - 0.001 then
		finish()
	end
end)
