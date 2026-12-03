--!nonstrict
-- Ui/Kit: the shared pieces every view is built from (m1-contract.md section I). Reads Skin.Tokens only: no hex, no asset id.
--   Kit.Scale(gui, override?)   the one UIScale rule: min(w/874, h/402), x0.75 on mouse and keyboard. Returns a handle
--                               { root, uiScale, set(viewport, mouse), apply(), destroy() }. Everything is laid out in
--                               DESIGN px (the 874 x 402 frame) inside handle.root, which is the full screen / scale.
--   Kit.scale()                 the current scale; Kit.onScale(fn) subscribes (fn(scale)); Kit.minDesign(px) = design px
--                               that render as at least px on screen (touch targets, the Huss button floor).
--   Kit.Font / Kit.Text         Montserrat, outlined, with a text floor (never renders under 14 px on screen, boost capped at 1.3x).
--   Kit.Plate / Kit.Panel       studded rectangle in a job colour: corner, ink outline, stud tile (plain fill while uiTileId == 0).
--   Kit.StudTile                the tiled ImageLabel (ScaleType Tile; TileSize in Offset = studTilePx x scale, clamped studTileMin (14) to 32 on screen),
--                               drawn as studTileLayers stacked copies (quiet: studTileQuietLayers); Kit.studAlpha(studs) = its effective dark-L alpha.
--   Kit.Button                  lip, top line, hover, pressed, disabled.  Kit.Counter is built in Ui/Counters from Kit.Plate.
--   Kit.Icon                    the icon by key, or a plain square stand-in while its id is 0.
-- M3-30 (the kit layer every rebuilt screen sits on; ui-kit boards 01 to 03):
--   Kit.safeInsets()            { top, left, right, bottom } in DESIGN px: Roblox's top bar, a notch, rounded corners.
--   handle.getSafe()            a transparent frame inside the root that follows those insets (made on first call): lay a screen out in it.
--   Kit.keepOut()               the jump button's and the thumbstick's rectangles (design px, root space) for the touch layout.
--   Kit.hussDiameter()          the Huss button's size in design px: 120, never under 96 screen px.
--   Kit.Well / Kit.Chip / Kit.Tag / Kit.Counter   white well, tier chip, BOUGHT-style tag, counter plate (sizes from the skin table).
--   Kit.Glyph / Kit.glyphLabel / Kit.glyphKind     the key or button letter for an action on the input in use (nothing on touch).
-- M3-31 (what the later screens need; Kit is frozen after this wave):
--   Kit.IconButton              stud square button with an icon on its face and a label under it (the HUD slots): returns { holder, button, label }.
--   Kit.CloseButton             white stud X, 36 px (Hit area grows it to 44 on screen).
--   Kit.Header                  coloured stud header bar with an outlined title; Kit.Panel is the studded body.
--   Kit.Row                     list row (white well): icon, title, subtitle, right slot. Kit.Card: tier-colour studded card with portrait, name, rarity tag.
--   Kit.Price                   price button: cash (green, cash icon + amount) or Robux (gold, R$ amount); states default, disabled, spent.
--   Kit.ProgressBar             pipEmpty back, plateBlue (or any job colour) fill, text over it: set(fraction, text).
--   Kit.TabBar                  tabs as buttons, the selected one plate blue: { root, select(key), onSelect(fn) }.
--   Kit.Badge                   small count / NEW badge in Huss red. Kit.RarityTag: the six tier colours with the tier word from Skin.Names.tiers.
--   Kit.ScrollList              vertical ScrollingFrame with a list layout and automatic canvas.
--   Kit.Button b.setSpent(on)   the used-up look: fill x spentFill, label faded, taps ignored (not the disabled grey).
--   Stud tile rule: panels, headers, buttons, counters, cards, toasts carry it. Wells, list rows, chips, tags, glyph plates and bar fills are the
--   kit's smooth white or colour parts (boards 02 and 03 draw them smooth): they sit on a studded surface.
--   Kit.audit(root)             text under 14 px on screen, pressable things under 44 px on screen, the Huss button under 96: for the checks.
--   Kit.Button adds an invisible Hit area when the face is under 44 px on screen, so a small button is still a fair touch target.
-- M5-U-1 (the fun layer, A-2 requirements/m5-fun-ui.md section 2; Kit is frozen after wave 1, so every primitive is here):
--   Kit.setReduced(on) / Kit.reduced()   every primitive goes to its end state (also true outside play: edit-mode checks see end states
--                                        unless Kit.forceMotion(true)); Kit.motionStats() the cost counters the UiFun check reads.
--   Kit.openPop / closePop / stagger / dropIn / swap / tilt / popScale / slam / shake    entrances, the squash press is inside Kit.Button.
--   Kit.countTo / bump / nowNext        numbers.   ProgressBar.set(f, text, animate) shine.   TabBar.select pops and slides.
--   Kit.attention(obj, priority, opts?) -> release    one pulse at a time.   Kit.Badge -> f, label, ctl { appear, hop, stop, goes }.
--   Kit.burst / fly / celebrate / cornerIcon / saveBar    bursts, flyers (pooled), the shared reward card, the corner icon, the saving strip.
--   Kit.onSound kinds added: tab, tick, pop, badge, fly, celebrate (A-2 section 5).
-- Stroke thickness is in design px under the UIScale (assumed to scale with it; checked on screen, and by M1-15).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Skin = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Skin"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Ids = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ids")) -- M6 UI-1: rarityOf for the tier chip
local FUN = Config.UiFun
local Tokens = Skin.Tokens
local C = Tokens.colors
local U = Tokens.ui

local TEXT_FLOOR_PX = 14 -- style guide 6, "Type": no text renders under 14 px on any device
-- UI look pass (2026-11-28): 1.3 stopped 14 design px text at 13.2 px on the 640x300 phone (scale 0.732 needs 20 design px = 1.43x).
-- 1.45 lets every type size reach 14 px at that scale; at scale 1 and above nothing changes (the floor is not reached).
local TEXT_FLOOR_MAX_BOOST = 1.45

local Kit = {}
Kit.Tokens = Tokens
Kit.C = C
Kit.U = U

-- M4-05 sound hook (scripter-sound): Controllers/Audio subscribes with Kit.onSound(fn(kind, obj)); kind is "press" (a Kit.Button
-- activated), "refuse" (a disabled one pressed), "toggle" (a button built with p.sound = "toggle"), "hover" (mouse only), and
-- "open" / "close" (Hud.modal). Kit itself makes no sound and knows no asset id. p.sound = false on a Kit.Button: silent press.
local soundListeners: { (string, any?) -> () } = {}
function Kit.onSound(fn: (string, any?) -> ()): () -> ()
	table.insert(soundListeners, fn)
	return function()
		local i = table.find(soundListeners, fn)
		if i then
			table.remove(soundListeners, i)
		end
	end
end
function Kit.emitSound(kind: string, obj: any?)
	for _, fn in ipairs(table.clone(soundListeners)) do
		local ok, err = pcall(fn, kind, obj)
		if not ok then
			warn("[HFB] Kit.onSound listener failed: " .. tostring(err))
		end
	end
end

-- ---------------------------------------------------------------- motion core (M5-U-1, A-2 section 2.0)

-- Reduced motion: the player's setting (Hud.start and Settings.onChange call Kit.setReduced), else the engine's. Outside play (the edit-mode
-- checks, which have no running tweens to wait on) motion is off too unless a check turns it on with Kit.forceMotion(true).
local reducedFlag: boolean? = nil
local forced = false
local stats = { started = 0, running = 0, pulses = 0, hops = 0, countUps = 0, perFrame = 0, burstPool = 0, flyPool = 0, burstsLive = 0, flyersLive = 0 }
local reducedListeners: { (boolean) -> () } = {}
local function engineReduced(): boolean
	local ok, v = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and v == true
end
local reducedSource: (() -> boolean)? = nil
local lastReduced = false
local function userReduced(): boolean
	if reducedFlag ~= nil then
		return reducedFlag
	end
	if reducedSource then
		local ok, v = pcall(reducedSource)
		if ok then
			return v == true
		end
	end
	return engineReduced()
end
function Kit.reduced(): boolean
	if forced then
		return userReduced()
	end
	if not RunService:IsRunning() then
		return true
	end
	return userReduced()
end
-- Recompute and tell the listeners (stops pulses and hops) when it changed; Hud.start calls it from Settings.onChange.
function Kit.refreshReduced()
	local now = Kit.reduced()
	if now ~= lastReduced then
		lastReduced = now
		for _, fn in ipairs(table.clone(reducedListeners)) do
			pcall(fn, now)
		end
	end
end
-- Whether tweens can run at all: in play, or forced by a check (outside play the checks read end states and nothing flashes).
function Kit.motionLive(): boolean
	return forced or RunService:IsRunning()
end
function Kit.setReduced(on: boolean?)
	if on == nil then
		reducedFlag = nil -- back to the setting source
	else
		reducedFlag = on == true
	end
	Kit.refreshReduced()
end
-- Where the player's setting lives (Hud.start passes Feel.options().reducedMotion); an explicit Kit.setReduced wins over it.
function Kit.setReducedSource(fn: (() -> boolean)?)
	reducedSource = fn
	Kit.refreshReduced()
end
function Kit.forceMotion(on: boolean)
	forced = on == true
	Kit.refreshReduced()
end
function Kit.onReduced(fn: (boolean) -> ())
	table.insert(reducedListeners, fn)
	return function()
		local i = table.find(reducedListeners, fn)
		if i then
			table.remove(reducedListeners, i)
		end
	end
end
function Kit.motionStats()
	return table.clone(stats)
end

local state = {
	scale = 1,
	mouse = false,
	viewport = Vector2.new(U.designW, U.designH),
	listeners = {},
	texts = setmetatable({}, { __mode = "k" }), -- label -> design size
	tiles = setmetatable({}, { __mode = "k" }), -- ImageLabel -> true
}

-- ---------------------------------------------------------------- scale

function Kit.scale(): number
	return state.scale
end

function Kit.isMouse(): boolean
	return state.mouse
end

function Kit.minDesign(screenPx: number): number
	return math.ceil(screenPx / state.scale)
end

function Kit.computeScale(viewport: Vector2, mouse: boolean): number
	local s = math.min(viewport.X / U.designW, viewport.Y / U.designH)
	if mouse then
		s = s * U.mouseScale
	end
	return s
end

local function floorSize(designSize: number): number
	local want = math.ceil(TEXT_FLOOR_PX / state.scale)
	return math.min(math.max(designSize, want), math.floor(designSize * TEXT_FLOOR_MAX_BOOST))
end

local function tileDesignPx(scale: number?): number
	local sc = scale or state.scale
	local onScreen = math.clamp(U.studTilePx * sc, U.studTileMin, U.studTileMax)
	-- UDim Offset is a whole number: round UP so a tile clamped to its 12 px floor is never drawn under it
	return math.ceil(onScreen / sc - 1e-6)
end

local function fire()
	for label, ds in pairs(state.texts) do
		if label.Parent then
			label.TextSize = floorSize(ds)
		end
	end
	for tile in pairs(state.tiles) do
		if tile.Parent then
			local t = tileDesignPx()
			tile.TileSize = UDim2.fromOffset(t, t)
		end
	end
	for _, entry in ipairs(table.clone(state.listeners)) do
		entry.fn(state.scale)
	end
end

function Kit.onScale(fn)
	local entry = { fn = fn }
	table.insert(state.listeners, entry)
	return {
		Disconnect = function()
			local i = table.find(state.listeners, entry)
			if i then
				table.remove(state.listeners, i)
			end
		end,
	}
end

function Kit.reset()
	state.listeners = {}
end

function Kit.Scale(gui: ScreenGui, override: { viewport: Vector2?, mouse: boolean? }?)
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Parent = gui
	local uiScale = Instance.new("UIScale")
	uiScale.Name = "UIScale"
	uiScale.Parent = root

	local handle = { root = root, uiScale = uiScale, override = override or {}, conns = {} }
	-- M5 W5: every label added under this screen gets its clear patch once the builder has finished with it (the labels that Kit.Text made
	-- before their parent was on a studded surface, and the ones other modules create by hand)
	table.insert(handle.conns, root.DescendantAdded:Connect(function(d)
		if d:IsA("TextLabel") then
			task.defer(Kit.clearUnder, d)
		end
	end))

	function handle.apply()
		local o = handle.override
		local cam = workspace.CurrentCamera
		local vp = o.viewport or (cam and cam.ViewportSize) or Vector2.new(U.designW, U.designH)
		local mouse = o.mouse
		if mouse == nil then
			mouse = UserInputService.KeyboardEnabled and UserInputService.MouseEnabled and not UserInputService.TouchEnabled
		end
		local s = Kit.computeScale(vp, mouse)
		state.scale, state.mouse, state.viewport = s, mouse, vp
		uiScale.Scale = s
		-- the root is the whole screen in design px: (screen px) / s, drawn through the UIScale
		root.Size = UDim2.fromOffset(vp.X / s, vp.Y / s)
		fire()
		if handle.safe then
			handle.placeSafe()
		end
	end

	-- The safe frame: inside the insets, transparent, made on first call (so a screen that never asks has nothing extra in its tree).
	function handle.placeSafe()
		local ins = Kit.safeInsets()
		local safe = handle.safe
		safe.Position = UDim2.fromOffset(ins.left, ins.top)
		safe.Size = UDim2.new(1, -(ins.left + ins.right), 1, -(ins.top + ins.bottom))
	end
	function handle.getSafe(): Frame
		if not handle.safe then
			local safe = Instance.new("Frame")
			safe.Name = "Safe"
			safe.BackgroundTransparency = 1
			safe.BorderSizePixel = 0
			safe.Parent = root
			handle.safe = safe
			table.insert(handle.conns, GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(handle.placeSafe))
			handle.placeSafe()
		end
		return handle.safe
	end

	function handle.set(viewport: Vector2?, mouse: boolean?)
		handle.override = { viewport = viewport, mouse = mouse }
		handle.apply()
	end

	function handle.destroy()
		for _, c in ipairs(handle.conns) do
			c:Disconnect()
		end
		handle.conns = {}
		root:Destroy()
	end

	local function watchCamera()
		local cam = workspace.CurrentCamera
		if cam then
			table.insert(handle.conns, cam:GetPropertyChangedSignal("ViewportSize"):Connect(handle.apply))
		end
	end
	watchCamera()
	table.insert(handle.conns, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		watchCamera()
		handle.apply()
	end))

	handle.apply()
	return handle
end

-- Centre of a gui object in design px relative to the root (AbsolutePosition is in screen px).
function Kit.toDesign(root: GuiObject, obj: GuiObject): Vector2
	local centre = obj.AbsolutePosition + obj.AbsoluteSize / 2
	return (centre - root.AbsolutePosition) / state.scale
end

-- ---------------------------------------------------------------- colour helpers

function Kit.lighten(c: Color3, f: number): Color3
	return c:Lerp(C.white, f)
end

function Kit.shade(c: Color3, f: number): Color3
	local h, s, v = c:ToHSV() -- scaling V scales every channel: the kit's "fill x 0.72"
	return Color3.fromHSV(h, s, v * f)
end

-- ---------------------------------------------------------------- font and text

local function makeFont(spec): Font
	local ok, weight = pcall(function()
		return Enum.FontWeight[spec.weight]
	end)
	return Font.new("rbxasset://fonts/families/" .. spec.family .. ".json", ok and weight or Enum.FontWeight.Bold, Enum.FontStyle.Normal)
end

Kit.fontHeavy = makeFont(Tokens.font)
Kit.fontBody = makeFont(Tokens.fontBody or Tokens.font)

function Kit.Font(body: boolean?): Font
	return body and Kit.fontBody or Kit.fontHeavy
end

function Kit.commas(n: number): string
	local s = string.format("%d", math.floor(n + 0.5))
	local neg = string.sub(s, 1, 1) == "-"
	if neg then
		s = string.sub(s, 2)
	end
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if string.sub(out, 1, 1) == "," then
		out = string.sub(out, 2)
	end
	return (neg and "-" or "") .. out
end

-- p: name, text, size (design px), color, body (Bold, sentence case), plain (no outline: dark text on a light well),
--    align, position, anchor, sizeU
function Kit.Text(parent: Instance?, p): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = p.name or "Text"
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.FontFace = Kit.Font(p.body)
	l.Text = p.text or ""
	l.TextColor3 = p.color or C.white
	l.TextXAlignment = p.align or Enum.TextXAlignment.Center
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextWrapped = false
	l.RichText = false
	l.Size = p.sizeU or UDim2.fromScale(1, 1)
	l.Position = p.position or UDim2.new()
	l.AnchorPoint = p.anchor or Vector2.zero
	local ds = p.size or Tokens.type.button
	state.texts[l] = ds
	l.TextSize = floorSize(ds)
	if not p.plain then
		local stroke = Instance.new("UIStroke")
		stroke.Name = "Outline"
		stroke.Color = C.ink
		stroke.Thickness = U.textOutlinePx
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Parent = l
	end
	l.Parent = parent
	if parent then
		if p.plain and Kit.onBare(l) then
			Kit.unplain(l, p.color) -- REL-UI-1: plain ink words in a box that lost its fill stand on the studs: white (or their colour) with the ink outline
		elseif not p.plain and Kit.onBare(l) then
			-- REL-UI-1: a coloured number that sat on a white well (NEXT in the group accent, the bag's x-number in Huss red) now stands on the
			-- grey studs: its colour is lightened toward white until it reads 4.5:1 against its ink outline (same hue, the meaning stays)
			l.TextColor3 = Kit.readableOnInk(l.TextColor3)
		end
		Kit.clearUnder(l) -- REL-UI-1: a no-op now (no patch behind any glyph)
	end
	return l
end

-- REL-UI-1: true when the label's nearest drawn ground is a bare box (Kit.Bare: no fill), i.e. its words will stand on the studded surface
-- behind it. A filled frame on the way (a button face, a chip, a picture slot) means the words keep that ground.
function Kit.onBare(label: Instance): boolean
	local cur = label.Parent
	while cur and cur:IsA("GuiObject") do
		if cur:GetAttribute("TextBare") == true then
			return true
		end
		if cur.BackgroundTransparency < 0.9 or cur:FindFirstChild("Studs") then
			return false
		end
		cur = cur.Parent
	end
	return false
end

-- REL-UI-1: the colour lightened toward white in small steps until it is 4.5:1 against the ink (unchanged when it already is)
function Kit.readableOnInk(col: Color3): Color3
	local c = col
	local i = 0
	while Kit.contrast(c, C.ink) < 4.5 and i < 20 do
		i += 1
		c = col:Lerp(C.white, i * 0.05)
	end
	return c
end

-- REL-UI-1: turn a plain label (ink, no outline, maybe the body face) into the kit's outlined words: the heavy face (TextFit T3: no body
-- face on studs), white for ink or any dark colour (a colour that carries meaning, such as cash green, keeps it), the ink outline.
function Kit.unplain(l: TextLabel, color: Color3?)
	local col = color or C.ink
	if Kit.contrast(col, C.ink) < 3 then
		col = C.white -- ink or a dark colour: white
	else
		col = Kit.readableOnInk(col) -- a colour with a meaning: kept, lightened to read 4.5:1 on its outline
	end
	l.TextColor3 = col
	l.FontFace = Kit.fontHeavy
	if not l:FindFirstChild("Outline") then
		local stroke = Instance.new("UIStroke")
		stroke.Name = "Outline"
		stroke.Color = C.ink
		stroke.Thickness = U.textOutlinePx
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Parent = l
	end
	l:SetAttribute("Unplained", true)
	return l
end

-- ---------------------------------------------------------------- stud tile, plate, panel

local warnedUrl = false
local function assetUrl(id: number): string?
	-- The one place an id becomes a content string is the skin (nothing outside Skins/ writes the prefix). Until Skin.assetUrl
	-- exists (contract issue reported by M1-08) a non-zero id draws the plain fill.
	local f = Skin.assetUrl
	if type(f) == "function" then
		return f(id)
	end
	if not warnedUrl then
		warnedUrl = true
		warn("[Ui.Kit] Tokens.stud.uiTileId is set but Skin.assetUrl(id) does not exist: drawing plain fills")
	end
	return nil
end

-- Tile over a surface; the frame keeps its colour. Returns nil while the tile id is 0.
-- fixedScale (the M1-15 proof only): size the tile for this UIScale and do not follow the live scale.
-- quiet (M3-30): the lighter tile for a white well carrying ink body text.
-- UI look pass (2026-11-28, the manager: "all these UI elements should definitely have the stud UI texture on them"): the approved
-- tile's dark L is 84/255 alpha and about 1/16 of the tile wide, so one layer at a 12 px tile is a half-pixel line at 33%: invisible
-- at a glance. The tile is now drawn as U.studTileLayers stacked copies (2: dark L 55%, light line 34%) on every surface, and
-- U.studTileQuietLayers (1: the 33% the M1 proof showed) under ink text on white wells; the on-screen tile floor is U.studTileMin.
-- The copies are SIBLINGS named "Studs2", "Studs3" next to "Studs" (same size, tile, corner and ZIndex, which follows "Studs"), so one
-- "Studs" child still marks a surface. Not nested: a scale-sized child inside a scale-sized child makes an AutomaticSize parent grow
-- without end (measured in Studio: a 96 px counter became 2,208 px).
local STUD_ART_ALPHA = 84 / 255 -- the dark L's alpha in the approved tile (assets-src/stud/stud-ui-overlay-64.png, measured)
Kit.STUD_ART_ALPHA = STUD_ART_ALPHA
local function tileLayer(name: string, url: string, transparency: number, t: number, zindex: number, cornerScale: number?)
	local img = Instance.new("ImageLabel")
	img.Name = name
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.Size = UDim2.fromScale(1, 1)
	img.Image = url
	img.ScaleType = Enum.ScaleType.Tile
	img.ImageTransparency = transparency
	img.TileSize = UDim2.fromOffset(t, t)
	img.ZIndex = zindex
	local corner = Instance.new("UICorner")
	corner.CornerRadius = cornerScale and UDim.new(cornerScale, 0) or UDim.new(0, U.radiusPx)
	corner.Parent = img
	return img
end

-- the copies of a "Studs" layer (siblings "Studs2".."Studs9")
local function studCopies(studs: Instance): { ImageLabel }
	local out = {}
	local parent = studs.Parent
	if parent then
		for i = 2, 9 do
			local c = parent:FindFirstChild("Studs" .. i)
			if c and c:IsA("ImageLabel") then
				table.insert(out, c)
			end
		end
	end
	return out
end

-- keep the copies in step with "Studs": position and size (padding fit), ZIndex (screens lower it under their content), Visible, removal
local function linkCopy(studs: ImageLabel, extra: ImageLabel)
	local function sync()
		extra.Position, extra.Size, extra.ZIndex, extra.Visible = studs.Position, studs.Size, studs.ZIndex, studs.Visible
	end
	sync()
	for _, prop in ipairs({ "Position", "Size", "ZIndex", "Visible" }) do
		studs:GetPropertyChangedSignal(prop):Connect(sync)
	end
	studs.Destroying:Connect(function()
		extra:Destroy()
	end)
	studs:GetPropertyChangedSignal("Parent"):Connect(function()
		if studs.Parent and extra.Parent ~= studs.Parent then
			extra.Parent = studs.Parent
		end
	end)
end

local function addCopy(studs: ImageLabel, i: number)
	local corner = studs:FindFirstChildWhichIsA("UICorner")
	local extra = tileLayer("Studs" .. i, studs.Image, studs.ImageTransparency, studs.TileSize.X.Offset, studs.ZIndex, nil)
	if corner then
		extra:FindFirstChildWhichIsA("UICorner").CornerRadius = corner.CornerRadius
	end
	extra.Parent = studs.Parent
	linkCopy(studs, extra)
	return extra
end

function Kit.StudTile(parent: GuiObject, cornerScale: number?, fixedScale: number?, quiet: boolean?): ImageLabel?
	local id = Tokens.stud.uiTileId
	if id == 0 or parent:GetAttribute("TutorialHole") == true then
		return nil -- TUT-FIX-2: never on the tutorial's spotlight hole
	end
	local url = assetUrl(id)
	if not url then
		return nil
	end
	local transparency = if quiet then U.studTileQuietTransparency else U.studTileTransparency
	local layers = math.max(1, (if quiet then U.studTileQuietLayers else U.studTileLayers) or 1)
	local t = tileDesignPx(fixedScale)
	local img = tileLayer("Studs", url, transparency, t, parent.ZIndex, cornerScale)
	img:SetAttribute("StudLayers", layers)
	img:SetAttribute("Quiet", quiet == true)
	img.Parent = parent
	if not fixedScale then
		state.tiles[img] = true
	end
	for i = 2, layers do
		local extra = addCopy(img, i)
		if not fixedScale then
			state.tiles[extra] = true
		end
	end
	-- A UIPadding on the surface shrinks the tile with the content: grow it back over the padding so the studs reach every edge
	-- (watches for a padding added after the tile). Not on an AutomaticSize surface: a positive size offset there feeds back into the
	-- automatic size; those surfaces keep their padding on the label instead (Counter, Chip, Badge, Toasts, the fight tier chip).
	local function fit()
		local pad = parent:FindFirstChildWhichIsA("UIPadding")
		if pad and parent.AutomaticSize == Enum.AutomaticSize.None then
			local l, r, t2, b = pad.PaddingLeft.Offset, pad.PaddingRight.Offset, pad.PaddingTop.Offset, pad.PaddingBottom.Offset
			img.Position = UDim2.fromOffset(-l, -t2)
			img.Size = UDim2.new(1, l + r, 1, t2 + b)
		end
	end
	fit()
	parent.ChildAdded:Connect(function(c)
		if c:IsA("UIPadding") then
			fit()
		end
	end)
	return img
end

-- Switch a tile between full and quiet after building (a tab or toggle whose text turns from white to ink): adds or removes the copies.
function Kit.setStudQuiet(studs: Instance?, quiet: boolean)
	if not studs or not studs:IsA("ImageLabel") or not studs.Parent then
		return
	end
	local want = math.max(1, (if quiet then U.studTileQuietLayers else U.studTileLayers) or 1)
	local tr = if quiet then U.studTileQuietTransparency else U.studTileTransparency
	studs.ImageTransparency = tr
	for i = 2, 9 do
		local c = studs.Parent:FindFirstChild("Studs" .. i)
		if c and i > want then
			c:Destroy()
		elseif c then
			c.ImageTransparency = tr
		elseif i <= want then
			state.tiles[addCopy(studs, i)] = true
		end
	end
	studs:SetAttribute("StudLayers", want)
	studs:SetAttribute("Quiet", quiet)
end

-- The stud layer's effective dark-L alpha on screen: 1 - (1 - a)^n over the drawn layers, a = art alpha x (1 - ImageTransparency).
function Kit.studAlpha(studs: Instance): number
	local keep = 1
	local function one(img: Instance)
		if img:IsA("ImageLabel") and img.Visible and img.ScaleType == Enum.ScaleType.Tile then
			keep *= 1 - STUD_ART_ALPHA * (1 - img.ImageTransparency)
		end
	end
	one(studs)
	for _, c in ipairs(studCopies(studs)) do
		one(c)
	end
	return 1 - keep
end

-- M5 P4 (the manager, 2026-11-28: "stud textures in UI seem to overlap especially where there is the text"; TEAM CALL M5-P4-1).
-- Text never sits on a stud field. A TEXT WELL is the clean inset panel body text sits in: a solid fill, the ink outline, and a 1 px
-- inner edge (a frame named "Inset", the fill shaded x U.insetShade) just inside it. No stud tile, ever: the studs stay on the frame,
-- the header, the buttons and the margins around it (the approved kit's boards 02 and 03 draw wells and rows smooth). Marked with the
-- attribute TextWell = true, which the audits read as "clean on purpose". Kit.Plate makes one for p.quiet or p.textWell (every
-- former quiet-tile plate held text), Kit.Well always.
function Kit.textWell(f: Frame, fill: Color3?)
	f:SetAttribute("TextWell", true)
	if f:FindFirstChild("Inset") then
		return f
	end
	local inset = Instance.new("Frame")
	inset.Name = "Inset"
	inset.BackgroundTransparency = 1
	inset.BorderSizePixel = 0
	local w = U.insetPx or 2
	inset.Position = UDim2.fromOffset(w, w)
	inset.Size = UDim2.new(1, -2 * w, 1, -2 * w)
	inset.ZIndex = f.ZIndex
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, math.max(0, U.radiusPx - 1))
	corner.Parent = inset
	local st = Instance.new("UIStroke")
	st.Name = "Edge"
	st.Color = Kit.shade(fill or f.BackgroundColor3, U.insetShade or 0.82)
	st.Thickness = 1
	st.Parent = inset
	inset.Parent = f
	return f
end

-- M5 W5 (art review M2; the manager's P4: "stud textures in UI seem to overlap especially where there is the text"; TEAM CALL M5-W5-1).
-- P4 cleared BODY text (text wells). Titles, card names, counter numbers and button words still sat on the grid. The manager also wants
-- studs on every element, so the studs stay on every frame, margin and button body, and only the glyph's own rectangle is cleared:
-- Kit.clearUnder(label) puts a solid Frame named "TextClear" (no outline: it is not a surface) between the stud tile and the text. Its
-- colour is the surface's own fill (follows hover, press, disabled), its rectangle the text's TextBounds plus the outline's thickness plus
-- CLEAR_PAD_PX on every side (clamped to the label's box), its corner the kit radius. A sibling of the label, so scale, ZIndex and
-- visibility follow it. Called by Kit.Text for every label it makes and by the sweep Kit.Scale runs on every label added under its
-- ScreenGui; idempotent, and a label on no studded surface (a text well, a chip, a solid fill, the world) gets nothing.
-- A label inside a list layout cannot take a sibling (the layout would count it): one that auto-sizes in X wears the fill on its own
-- background instead; anything else is reported by Kit.studUnderText (out.layoutSkipped) and built by hand.
local CLEAR_PAD_PX = 2
local clears = setmetatable({}, { __mode = "k" }) -- label -> its TextClear frame

local function clearSurface(label: Instance): (GuiObject?, ImageLabel?)
	local cur = label.Parent
	while cur and cur:IsA("GuiObject") do
		if cur:GetAttribute("TextWell") == true or cur:GetAttribute("TutorialHole") == true then
			return nil, nil
		end
		local st = cur:FindFirstChild("Studs")
		if st and st:IsA("ImageLabel") then
			return cur, st
		end
		if cur.BackgroundTransparency < 0.9 then
			return nil, nil -- a solid fill with no tile: the text already sits on a clean ground
		end
		cur = cur.Parent
	end
	return nil, nil
end

local function addU(a: UDim, scale: number, offset: number): UDim
	return UDim.new(a.Scale + scale, a.Offset + offset)
end

-- the label's glyph rectangle plus its outline and the pad, as a UDim2 position + anchor + offset size in the label's parent space
local function clearGeometry(label: TextLabel, patch: Frame)
	local sc = state.scale
	-- M5 G5: TextBounds is in screen px (scaled by the UIScale); the patch's size is in design px under that UIScale
	local b = label.TextBounds / math.max(sc, 0.01)
	local stroke = label:FindFirstChild("Outline")
	local th = (stroke and stroke:IsA("UIStroke") and stroke.Enabled) and stroke.Thickness or 0
	-- inside an automatically sized surface (counter, chip, toast) the patch stays within the label's own box: a rectangle poking out would
	-- grow the surface; elsewhere it reaches past the glyph by the outline and the pad
	local par = label.Parent
	local tight = par ~= nil and par:IsA("GuiObject") and par.AutomaticSize ~= Enum.AutomaticSize.None
	local grow = if tight then 0 else CLEAR_PAD_PX + th
	local pad = label:FindFirstChildWhichIsA("UIPadding")
	local pl, pr = pad and pad.PaddingLeft.Offset or 0, pad and pad.PaddingRight.Offset or 0
	local pt, pb = pad and pad.PaddingTop.Offset or 0, pad and pad.PaddingBottom.Offset or 0
	local autoX = label.AutomaticSize == Enum.AutomaticSize.X or label.AutomaticSize == Enum.AutomaticSize.XY
	local autoY = label.AutomaticSize == Enum.AutomaticSize.Y or label.AutomaticSize == Enum.AutomaticSize.XY
	local sx = if autoX then UDim.new(0, label.AbsoluteSize.X / sc) else label.Size.X
	local sy = if autoY then UDim.new(0, label.AbsoluteSize.Y / sc) else label.Size.Y
	local a = label.AnchorPoint
	local left = UDim.new(label.Position.X.Scale - a.X * sx.Scale, label.Position.X.Offset - a.X * sx.Offset)
	local top = UDim.new(label.Position.Y.Scale - a.Y * sy.Scale, label.Position.Y.Offset - a.Y * sy.Offset)
	local boxW = label.AbsoluteSize.X / sc
	local boxH = label.AbsoluteSize.Y / sc
	-- M5 G5: in a tight (auto-sized) surface the rendered glyph can run a pixel past the padded area at a large UIScale (measured 13.96 vs
	-- 13 design px at 1.648): clamp to the label's whole box there (still inside the surface, so it never grows it)
	local w = if tight then math.min(b.X, boxW) else math.min(b.X + 2 * grow, boxW - pl - pr + 2 * grow)
	local h = if tight then math.min(b.Y, boxH) else math.min(b.Y + 2 * grow, boxH - pt - pb + 2 * grow)
	local ax, px
	if label.TextXAlignment == Enum.TextXAlignment.Left then
		ax, px = 0, addU(left, 0, pl - grow)
	elseif label.TextXAlignment == Enum.TextXAlignment.Right then
		ax, px = 1, addU(left, sx.Scale, sx.Offset - pr + grow)
	else
		ax, px = 0.5, addU(left, 0.5 * sx.Scale, 0.5 * sx.Offset + (pl - pr) / 2)
	end
	local ay, py
	if label.TextYAlignment == Enum.TextYAlignment.Top then
		ay, py = 0, addU(top, 0, pt - grow)
	elseif label.TextYAlignment == Enum.TextYAlignment.Bottom then
		ay, py = 1, addU(top, sy.Scale, sy.Offset - pb + grow)
	else
		ay, py = 0.5, addU(top, 0.5 * sy.Scale, 0.5 * sy.Offset + (pt - pb) / 2)
	end
	patch.AnchorPoint = Vector2.new(ax, ay)
	patch.Position = UDim2.new(px, py)
	-- M5 G5: UDim offsets are integers (13.96 became 13 and left the glyph's last 1.5 screen px bare at 1.648): round up
	patch.Size = UDim2.fromOffset(math.max(0, math.ceil(w)), math.max(0, math.ceil(h)))
end

local function inLayout(label: Instance): boolean
	local p = label.Parent
	return p ~= nil and p:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil
end

-- REL-UI-1 (the manager, 2026-11-30: "let's remove the background color from text boxes. let it be transparent"; it reverses the M6-TXT
-- "keep patch"): no colour behind text hides the studs any more. Kit.clearUnder makes nothing: every label stands straight on the studded
-- surface with the kit's ink outline (or, ink words on a light button face, the contrast S5 measures with the tile's darkening).
-- Kit.studUnderText now asserts that (no patch, no self fill, outline or contrast). The old body is kept below, unreachable, so the
-- rule can be put back by deleting the CLEAR_OFF line.
local CLEAR_OFF = true
Kit.CLEAR_OFF = CLEAR_OFF
function Kit.clearUnder(label: Instance): Frame?
	if CLEAR_OFF then
		return nil
	end
	if not label or not label:IsA("TextLabel") or label:GetAttribute("NoClear") == true then
		return nil
	end
	local existing = clears[label]
	if existing then
		return existing
	end
	local surf = clearSurface(label)
	if not surf then
		return nil
	end
	-- a label in a list layout: the self-background when it auto-sizes in X (its box is its text), else left for the audit to report
	if inLayout(label) then
		if (label.AutomaticSize == Enum.AutomaticSize.X or label.AutomaticSize == Enum.AutomaticSize.XY) and label.BackgroundTransparency >= 1 then
			label.BackgroundTransparency = surf.BackgroundTransparency
			label.BackgroundColor3 = surf.BackgroundColor3
			label:SetAttribute("SelfClear", true)
			if not label:FindFirstChildWhichIsA("UICorner") then
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, math.max(1, U.radiusPx - 1))
				c.Parent = label
			end
			surf:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
				label.BackgroundColor3 = surf.BackgroundColor3
			end)
		end
		return nil
	end
	local patch = Instance.new("Frame")
	patch.Name = "TextClear"
	patch.BorderSizePixel = 0
	patch.Active = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, math.max(1, U.radiusPx - 1))
	corner.Parent = patch
	clears[label] = patch
	local scheduled = false
	local function place()
		scheduled = false
		if not patch.Parent and not label.Parent then
			return
		end
		local s, st = clearSurface(label)
		if not s or label.Text == "" or label.TextBounds.X < 1 then
			patch.Visible = false
			return
		end
		if patch.Parent ~= label.Parent then
			patch.Parent = label.Parent
		end
		patch.BackgroundColor3 = s.BackgroundColor3
		patch.BackgroundTransparency = s.BackgroundTransparency
		-- between the stud tile and the text: one under the label; when the label shares the tile's ZIndex (a direct child of the surface),
		-- the label goes one above the patch, which goes one above the tile
		local z = label.ZIndex - 1
		if label.Parent == s and z <= st.ZIndex then
			z = st.ZIndex + 1
			label.ZIndex = z + 1
		end
		patch.ZIndex = z
		clearGeometry(label, patch)
		patch.Visible = label.Visible
	end
	-- M5 G5: TextBounds settles a frame after a UIScale change and its own changed signal does not always fire then (measured: the patch
	-- kept the pre-scale 13 design px while the glyph read 13.96 at 1.648): one settle pass 0.1 s after the last change (one pending at most)
	local settlePending = false
	local function schedule()
		if not scheduled then
			scheduled = true
			task.defer(place)
		end
		if not settlePending then
			settlePending = true
			task.delay(0.1, function()
				settlePending = false
				place()
			end)
		end
	end
	for _, prop in ipairs({ "Text", "TextBounds", "Position", "Size", "AnchorPoint", "Visible", "ZIndex", "TextXAlignment", "TextYAlignment", "AbsoluteSize", "AutomaticSize", "FontFace", "TextSize" }) do
		label:GetPropertyChangedSignal(prop):Connect(schedule)
	end
	label:GetPropertyChangedSignal("Parent"):Connect(schedule)
	label.Destroying:Connect(function()
		clears[label] = nil
		patch:Destroy()
	end)
	surf:GetPropertyChangedSignal("BackgroundColor3"):Connect(schedule)
	surf:GetPropertyChangedSignal("BackgroundTransparency"):Connect(schedule)
	patch.Visible = false
	patch.Parent = label.Parent
	schedule()
	return patch
end

-- The TextClear frame of a label (the checks read it), or nil.
function Kit.clearOf(label: Instance): Frame?
	return clears[label]
end

-- Run Kit.clearUnder over every label under root (a sweep for a tree built outside Kit.Text).
function Kit.clearSweep(root: Instance)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") then
			Kit.clearUnder(d)
		end
	end
end

-- p: name, fill, size, position, anchor, outline, radius, studs (default true), quiet / textWell (a clean text well: no studs, see
-- Kit.textWell), fixedScale (M1-15 proof only: tile sized for that UIScale)
function Kit.Plate(parent: Instance?, p): Frame
	local f = Instance.new("Frame")
	f.Name = p.name or "Plate"
	f.BackgroundColor3 = p.fill or C.panelGrey
	f.BorderSizePixel = 0
	f.Size = p.size or UDim2.fromOffset(100, 32)
	f.Position = p.position or UDim2.new()
	f.AnchorPoint = p.anchor or Vector2.zero
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, p.radius or U.radiusPx)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.Name = "Outline"
	stroke.Color = C.ink
	stroke.Thickness = p.outline or U.outlinePx
	stroke.Parent = f
	if p.textWell or (p.quiet and not p.fixedScale) then
		Kit.textWell(f, f.BackgroundColor3)
	elseif p.studs ~= false then
		Kit.StudTile(f, nil, p.fixedScale, p.quiet)
	end
	f.Parent = parent
	return f
end

function Kit.Panel(parent: Instance?, p): Frame
	p.fill = p.fill or C.panelGrey
	p.name = p.name or "Panel"
	return Kit.Plate(parent, p)
end

-- ---------------------------------------------------------------- tween helpers

local OPEN, PRESS, BUMP, BAR, TAB, BADGE, BURST, FLY = FUN.OPEN, FUN.PRESS, FUN.BUMP, FUN.BAR, FUN.TAB, FUN.BADGE, FUN.BURST, FUN.FLY
local rng = Random.new()

function Kit.tween(obj: Instance, props, t: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	stats.started += 1
	stats.running += 1
	tw.Completed:Once(function()
		stats.running -= 1
	end)
	tw:Play()
	return tw
end

-- The child UIScale a primitive owns by name ("Pop", "Open", "Pulse"): they multiply, so primitives never fight over one.
local function scaleChild(obj: Instance, name: string): UIScale
	local s = obj:FindFirstChild(name)
	if not s then
		s = Instance.new("UIScale")
		s.Name = name
		s.Parent = obj
	end
	return s :: UIScale
end
Kit.scaleChild = scaleChild

-- Scale pop through a child UIScale named "Pop": 1 -> peak in upT, back to 1 in downT. A new pop cancels the old. Peak is kept
-- between 0.85 and 1.25 (the style guide's squash limits); Kit.slam owns the one bigger start.
function Kit.popScale(obj: GuiObject, peak: number, upT: number, downT: number)
	if Kit.reduced() then
		return
	end
	local s = scaleChild(obj, "Pop")
	local gen = (s:GetAttribute("gen") or 0) + 1
	s:SetAttribute("gen", gen)
	s.Scale = 1
	Kit.tween(s, { Scale = math.clamp(peak, 0.85, 1.25) }, upT)
	task.delay(upT, function()
		if s.Parent and s:GetAttribute("gen") == gen then
			Kit.tween(s, { Scale = 1 }, downT)
		end
	end)
end

-- Sideways shake: offsets in px, 0.03 s each, then back to base. Reduced motion: none.
function Kit.shake(obj: GuiObject, px: number, times: number)
	if Kit.reduced() then
		return
	end
	local base = obj.Position
	local gen = (obj:GetAttribute("shakeGen") or 0) + 1
	obj:SetAttribute("shakeGen", gen)
	task.spawn(function()
		for i = 1, times * 2 do
			if obj.Parent == nil or obj:GetAttribute("shakeGen") ~= gen then
				return
			end
			local dx = (i % 2 == 1) and px or -px
			obj.Position = base + UDim2.fromOffset(dx, 0)
			task.wait(0.0375)
		end
		if obj.Parent and obj:GetAttribute("shakeGen") == gen then
			obj.Position = base
		end
	end)
end

-- A big number or a stamp lands: Pop 1.6 -> 1.0 in 0.10 s (Quad In), then a 4 px shake. Reduced: appears at rest.
function Kit.slam(obj: GuiObject)
	if Kit.reduced() then
		return
	end
	local s = scaleChild(obj, "Pop")
	local gen = (s:GetAttribute("gen") or 0) + 1
	s:SetAttribute("gen", gen)
	s.Scale = FUN.SLAM.FROM
	local tw = Kit.tween(s, { Scale = 1 }, FUN.SLAM.T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tw.Completed:Once(function(st)
		if st == Enum.PlaybackState.Completed and obj.Parent then
			Kit.shake(obj, FUN.SLAM.SHAKE_PX, 1)
		end
	end)
end

-- Set the tilt of a sticker, ribbon, corner icon (at most 8 degrees) or card (at most 3); never a text well or body text.
-- Returns the rotation applied (0 when refused).
function Kit.tilt(obj: GuiObject, deg: number, kind: string?): number
	local max = if kind == "card" then FUN.TILT.CARD_MAX else FUN.TILT.STICKER_MAX
	for _, d in ipairs(obj:GetDescendants()) do
		if d:IsA("TextLabel") and d.FontFace == Kit.fontBody then
			obj.Rotation = 0
			return 0
		end
	end
	if obj.Name == "Well" or string.find(obj.Name, "^Well") then
		obj.Rotation = 0
		return 0
	end
	local r = math.clamp(deg, -max, max)
	obj.Rotation = r
	return r
end

local function underLayout(obj: GuiObject): boolean
	return obj.Parent ~= nil and obj.Parent:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil
end

-- Staggered entrance of a list of items (rows, cards, wells), in the order given: from Pop 0.90 and 8 px low, 0.12 s Back Out, each
-- `step` (0.03 s) after the last; items past the `max`th (8) start with the max-th. Only on first fill, never on a refresh.
function Kit.stagger(items: { GuiObject }, step: number?, max: number?, delay0: number?)
	if Kit.reduced() then
		return
	end
	step, max = step or OPEN.STEP, max or OPEN.MAX
	local n = 0
	for _, it in ipairs(items) do
		if it:IsA("GuiObject") and it.Visible then
			n += 1
			local s = scaleChild(it, "Pop")
			s:SetAttribute("gen", (s:GetAttribute("gen") or 0) + 1)
			s.Scale = OPEN.ITEM_SCALE
			local moved = not underLayout(it)
			local base = it.Position
			if moved then
				it.Position = base + UDim2.fromOffset(0, OPEN.ITEM_DROP_PX)
			end
			task.delay((delay0 or 0) + step * (math.min(n, max) - 1), function()
				if not it.Parent then
					return
				end
				Kit.tween(s, { Scale = 1 }, OPEN.ITEM_T, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				if moved then
					Kit.tween(it, { Position = base }, OPEN.ITEM_T, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				end
			end)
		end
	end
end

-- A corner icon (or any picture) drops in: hidden until `delay`, then Pop 1.25 -> 1.0 in 0.12 s (Quad Out).
function Kit.dropIn(obj: GuiObject, delay: number?)
	if Kit.reduced() then
		return
	end
	local s = scaleChild(obj, "Pop")
	s:SetAttribute("gen", (s:GetAttribute("gen") or 0) + 1)
	obj.Visible = false
	task.delay(delay or OPEN.ICON_AT, function()
		if not obj.Parent then
			return
		end
		s.Scale = OPEN.ICON_FROM
		obj.Visible = true
		Kit.tween(s, { Scale = 1 }, OPEN.ICON_T)
	end)
end

-- 2.1 open: the panel's Open UIScale 0.85 -> 1 and 12 px low -> rest (0.18 s Back Out), the dim in 0.12 s, the body's direct children
-- staggered, the corner icon last. o: { dim, body, restPos }. Reduced: everything at rest at once.
function Kit.openPop(panel: GuiObject, o)
	o = o or {}
	local dimTo = 1 - U.dimAlpha
	if Kit.reduced() then
		if o.dim then
			o.dim.BackgroundTransparency = dimTo
		end
		return
	end
	local s = scaleChild(panel, "Open")
	s.Scale = OPEN.SCALE0
	local rest = o.restPos or panel.Position
	panel.Position = rest + UDim2.fromOffset(0, OPEN.DROP_PX)
	Kit.tween(s, { Scale = 1 }, OPEN.T, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	Kit.tween(panel, { Position = rest }, OPEN.T, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	if o.dim then
		o.dim.BackgroundTransparency = 1
		Kit.tween(o.dim, { BackgroundTransparency = dimTo }, OPEN.DIM_T, Enum.EasingStyle.Linear)
	end
	if o.body then
		local list = {}
		for _, c in ipairs(o.body:GetChildren()) do
			if c:IsA("GuiObject") then
				table.insert(list, c)
			end
		end
		Kit.stagger(list)
	end
	local icon = panel:FindFirstChild("CornerIcon", true)
	if icon and icon:IsA("GuiObject") then
		Kit.dropIn(icon, OPEN.ICON_AT)
	end
end

-- 2.1 close: Open 1.0 -> 0.9 in 0.12 s (Quad In), the dim to clear; `done` runs when it is over (at once when reduced).
function Kit.closePop(panel: GuiObject, o, done: (() -> ())?)
	if Kit.reduced() then
		if done then
			done()
		end
		return
	end
	local s = scaleChild(panel, "Open")
	Kit.tween(s, { Scale = OPEN.CLOSE_SCALE }, OPEN.CLOSE_T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	if o and o.dim then
		Kit.tween(o.dim, { BackgroundTransparency = 1 }, OPEN.CLOSE_T, Enum.EasingStyle.Linear)
	end
	task.delay(OPEN.CLOSE_T, function()
		if done then
			done()
		end
	end)
end

-- 2.4 swap: new tab content starts 16 px to the side the tab is on and slides to rest in 0.12 s (no fade). dir: 1 from the right, -1 left.
function Kit.swap(body: GuiObject, dir: number?)
	if Kit.reduced() or underLayout(body) then
		return
	end
	local base = body:GetAttribute("SwapBase")
	if typeof(base) ~= "UDim2" then
		base = body.Position
		body:SetAttribute("SwapBase", base)
	end
	body.Position = base + UDim2.fromOffset((dir or 1) * TAB.SLIDE_PX, 0)
	Kit.tween(body, { Position = base }, TAB.SLIDE_T, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end

-- ---------------------------------------------------------------- numbers (2.3)

local function defaultFmt(n: number): string
	local ok, Counters = pcall(function()
		return require(script.Parent.Counters)
	end)
	if ok and type(Counters) == "table" and Counters.short then
		return Counters.short(n)
	end
	return Kit.commas(n)
end

local rolls = setmetatable({}, { __mode = "k" })

-- Rolls a number: 0.4 s Quad Out on a NumberValue (a Changed handler for at most the roll, nothing at rest); the text is written only
-- when the formatted string changes; the label pops; opts.tick emits "tick" at most 6 times, evenly spaced (opts.cash marks a cash roll).
-- opts: fmt(n) -> string, dur, tick, cash. Ends on exactly fmt(to). Reduced: the text is set at once. Returns { cancel }.
function Kit.countTo(label: TextLabel, from: number, to: number, opts)
	opts = opts or {}
	local fmt = opts.fmt or defaultFmt
	local old = rolls[label]
	if old then
		old.cancel()
	end
	local handle = { cancel = function() end }
	if Kit.reduced() or from == to then
		label.Text = fmt(to)
		return handle
	end
	local dur = opts.dur or FUN.COUNT.T
	local nv = Instance.new("NumberValue")
	nv.Value = from
	stats.countUps += 1
	local live = true
	local last = fmt(from)
	label.Text = last
	local conn = nv.Changed:Connect(function(v)
		local t = fmt(v)
		if t ~= last then
			last = t
			label.Text = t
		end
	end)
	local tw = Kit.tween(nv, { Value = to }, dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local function cleanup()
		if not live then
			return
		end
		live = false
		conn:Disconnect()
		nv:Destroy()
		stats.countUps -= 1
		if rolls[label] == handle then
			rolls[label] = nil
		end
	end
	tw.Completed:Once(function(st)
		local done = live
		cleanup()
		if done and st == Enum.PlaybackState.Completed and label.Parent then
			label.Text = fmt(to)
		end
	end)
	function handle.cancel()
		if live then
			tw:Cancel()
			cleanup()
		end
	end
	rolls[label] = handle
	if not opts.noPop then
		Kit.popScale(label, FUN.COUNT.POP, 0.05, 0.10)
	end
	if opts.tick then
		label:SetAttribute("TickCash", opts.cash == true)
		local n = FUN.COUNT.TICKS
		for k = 0, n - 1 do
			task.delay(dur * k / n, function()
				if live and label.Parent then
					Kit.emitSound("tick", label)
				end
			end)
		end
	end
	return handle
end

-- A stat tile answers a gain: Pop 1.1 (1.2 big), the fill flashes lighter for 0.10 s, the icon child wobbles in from -12 degrees.
-- At most one bump per tile per 0.10 s. Reduced: the flash only.
function Kit.bump(plate: GuiObject, big: boolean?)
	if not Kit.motionLive() then
		return
	end
	local now = os.clock()
	local last = plate:GetAttribute("BumpAt")
	if typeof(last) == "number" and now - last < BUMP.GAP_S then
		return
	end
	plate:SetAttribute("BumpAt", now)
	if not plate:GetAttribute("Flashing") then
		plate:SetAttribute("BumpBase", plate.BackgroundColor3)
		plate:SetAttribute("Flashing", true)
		plate.BackgroundColor3 = Kit.lighten(plate.BackgroundColor3, BUMP.FLASH)
		task.delay(BUMP.FLASH_T, function()
			local base = plate:GetAttribute("BumpBase")
			if plate.Parent and typeof(base) == "Color3" then
				plate.BackgroundColor3 = base
			end
			plate:SetAttribute("Flashing", nil)
		end)
	end
	if Kit.reduced() then
		return
	end
	Kit.popScale(plate, if big then BUMP.BIG else BUMP.SMALL, 0.06, 0.10)
	local icon = plate:FindFirstChild("Icon")
	if icon and icon:IsA("GuiObject") then
		icon.Rotation = BUMP.ICON_DEG
		Kit.tween(icon, { Rotation = 0 }, BUMP.ICON_T, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end
end

-- The "NOW -> NEXT" block: NOW in the big size (plain ink on the well it sits on), an arrow, NEXT in p.color with the ink outline.
-- p: now, next (strings), color, size (default FUN.TYPE.big), position, anchor, name. Returns { frame, nowLabel, nextLabel, set(now, next, animate) }.
function Kit.nowNext(parent: Instance?, p)
	local size = p.size or FUN.TYPE.big
	local h = Kit.textSize(size) + 8
	local frame = Instance.new("Frame")
	frame.Name = p.name or "NowNext"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.AutomaticSize = Enum.AutomaticSize.X
	frame.Size = UDim2.fromOffset(0, h)
	frame.Position = p.position or UDim2.new()
	frame.AnchorPoint = p.anchor or Vector2.zero
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = frame
	frame.Parent = parent
	local nowL = Kit.Text(frame, { name = "Now", text = p.now or "", size = size, color = C.ink, plain = true })
	nowL.AutomaticSize = Enum.AutomaticSize.X
	nowL.Size = UDim2.fromOffset(0, h)
	nowL.LayoutOrder = 1
	local arrow = Kit.Icon(frame, "upgrade", { name = "Arrow", size = FUN.NOWNEXT.ARROW_PX })
	arrow.Rotation = 90
	arrow.LayoutOrder = 2
	local nextL = Kit.Text(frame, { name = "Next", text = p.next or "", size = size, color = p.color or C.white })
	nextL.AutomaticSize = Enum.AutomaticSize.X
	nextL.Size = UDim2.fromOffset(0, h)
	nextL.LayoutOrder = 3
	local o = { frame = frame, nowLabel = nowL, nextLabel = nextL, arrow = arrow }
	function o.set(nowText: string, nextText: string, animate: boolean?)
		if not animate or Kit.reduced() or not nextL.Parent then
			nowL.Text, nextL.Text = nowText, nextText
			return
		end
		-- NEXT slides left onto NOW (a ghost of it, so the layout stays put), then NOW lands as the new value and the new NEXT pops in
		local ghost = Kit.Text(frame.Parent, { name = "NextGhost", text = nextL.Text, size = size, color = p.color or C.white, anchor = Vector2.zero })
		ghost.AutomaticSize = Enum.AutomaticSize.None
		ghost.Size = UDim2.fromOffset(nextL.AbsoluteSize.X / state.scale, h)
		local s = state.scale
		local origin = frame.Parent.AbsolutePosition
		local from = (nextL.AbsolutePosition - origin) / s
		local toPos = (nowL.AbsolutePosition - origin) / s
		ghost.Position = UDim2.fromOffset(from.X, from.Y)
		ghost.ZIndex = nextL.ZIndex + 5
		nextL.TextTransparency = 1
		local stroke = nextL:FindFirstChild("Outline")
		if stroke then
			stroke.Enabled = false
		end
		local tw = Kit.tween(ghost, { Position = UDim2.fromOffset(toPos.X, toPos.Y) }, FUN.NOWNEXT.SLIDE_T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw.Completed:Once(function()
			ghost:Destroy()
			if not nextL.Parent then
				return
			end
			nowL.Text = nowText
			Kit.slam(nowL)
			nextL.Text = nextText
			nextL.TextTransparency = 0
			if stroke then
				stroke.Enabled = true
			end
			local ps = scaleChild(nextL, "Pop")
			ps.Scale = 0.85
			Kit.tween(ps, { Scale = 1 }, FUN.NOWNEXT.POP_T, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end)
	end
	return o
end

-- ---------------------------------------------------------------- icons

-- Icon by key (Skin.Icons), or a plain square stand-in while the id is 0 or unresolved.
function Kit.Icon(parent: Instance?, key: string, p): GuiObject
	local px = p.size or U.glyphPx
	local id = Skin.Icons[key]
	if (not id or id == 0) and FUN.ICON_FALLBACK[key] then
		-- M5 (A-2 section 4.3): an icon made but not uploaded yet falls back to the one it stands in for, else the stand-in square
		local fb = Skin.Icons[FUN.ICON_FALLBACK[key]]
		if fb and fb ~= 0 then
			id = fb
		end
	end
	local url = (id and id ~= 0) and assetUrl(id) or nil
	local obj
	if url then
		obj = Instance.new("ImageLabel")
		obj.BackgroundTransparency = 1
		obj.Image = url
		obj.ScaleType = Enum.ScaleType.Fit
	else
		obj = Instance.new("Frame")
		obj.BackgroundColor3 = p.standIn or C.white
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, U.radiusPx)
		corner.Parent = obj
		local stroke = Instance.new("UIStroke")
		stroke.Color = C.ink
		stroke.Thickness = U.wellOutlinePx
		stroke.Parent = obj
		obj.Size = UDim2.fromOffset(px, px)
		Kit.StudTile(obj, nil, nil, true) -- W3 integration: the stand-in square is a surface too (quiet tile)
	end
	obj.Name = p.name or ("Icon_" .. key)
	obj.BorderSizePixel = 0
	obj.Size = UDim2.fromOffset(px, px)
	obj.Position = p.position or UDim2.new()
	obj.AnchorPoint = p.anchor or Vector2.zero
	obj.Parent = parent
	return obj
end

-- M6 UI-0 (N11, the manager: the Rare Rush reveal showed an empty picture): a portrait slot is never empty. A key with a drawn
-- image (or a fallback image) is Kit.Icon; a key with none is a SILHOUETTE in the slot's rarity colour (the fill darkened toward ink):
-- a head cube on a shoulders block, built from frames, named `p.name`, attribute Silhouette = true. p: size, position, anchor, name,
-- fill (the well colour the picture sits on; the silhouette is its darker shade). Returns the object.
function Kit.hasImage(key: string?): boolean
	local id = key and Skin.Icons[key]
	if (not id or id == 0) and key and FUN.ICON_FALLBACK[key] then
		id = Skin.Icons[FUN.ICON_FALLBACK[key]]
	end
	return id ~= nil and id ~= 0
end

-- REL-UI-2 (the manager, 2026-11-30: "i captured a bumble brute and there was no picture"; the rule: only real models). Only seven portrait
-- images were ever uploaded (Icons.portraitZ<n>T<n> for the six zone bosses and the Bag Brute); every other creature, batch A-C and Champ Roo
-- included, drew the grey silhouette. A creature's picture is now a ViewportFrame holding a clone of its REAL model (the same template the
-- world draws: Controllers/BossVisuals.portraitModel), facing the camera three-quarters on. The image, then the silhouette, are only the
-- fallbacks for a model that is not on this client. The creature is p.creatureId, else read back from the portrait key.
function Kit.creatureOfPortrait(key: string?): string?
	if type(key) ~= "string" then
		return nil
	end
	for id, k in pairs(Ids.PORTRAIT_SPECIAL or {}) do
		if k == key then
			return id
		end
	end
	local z, t = string.match(key, "^portraitZ(%d+)T(%d+)$")
	if z then
		return ("z%s_t%s"):format(z, t)
	end
	-- M7.5 (M75-UI, additive): a second creature's key ("portraitZ7T1b", Ids.portraitKey) reads back as "z7_t1b", so its card shows its real model
	local zb, tb = string.match(key, "^portraitZ(%d+)T(%d+)b$")
	if zb then
		return ("z%s_t%sb"):format(zb, tb)
	end
	return nil
end

local PORTRAIT_YAW, PORTRAIT_RISE, PORTRAIT_FOV, PORTRAIT_FILL = 25, 0.22, 30, 0.86 -- degrees off the face, camera rise, field of view, share of the slot
function Kit.ModelView(parent: Instance?, creatureId: string?, p): ViewportFrame?
	p = p or {}
	if type(creatureId) ~= "string" then
		return nil
	end
	local Controllers = script.Parent.Parent:FindFirstChild("Controllers")
	local mod = Controllers and Controllers:FindFirstChild("BossVisuals")
	if not mod then
		return nil
	end
	local okB, BV = pcall(require, mod)
	if not okB or type(BV) ~= "table" or type(BV.portraitModel) ~= "function" then
		return nil
	end
	local okM, m = pcall(BV.portraitModel, creatureId)
	if not okM or typeof(m) ~= "Instance" or not m:IsA("Model") then
		return nil
	end
	local px = p.size or U.glyphPx
	local vf = Instance.new("ViewportFrame")
	vf.Name = p.name or "Pic"
	vf.BackgroundTransparency = 1
	vf.BorderSizePixel = 0
	vf.Size = UDim2.fromOffset(px, px)
	vf.Position = p.position or UDim2.new()
	vf.AnchorPoint = p.anchor or Vector2.zero
	vf.Ambient = C.white:Lerp(C.ink, 0.25)
	vf.LightColor = C.white
	vf.LightDirection = Vector3.new(-0.6, -1, -0.8)
	vf:SetAttribute("ModelView", true)
	vf:SetAttribute("CreatureId", creatureId)
	m:PivotTo(CFrame.new())
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.LocalTransparencyModifier = 0
		elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ParticleEmitter") or d:IsA("Sound") then
			d:Destroy()
		end
	end
	m.Parent = vf
	local box, size = m:GetBoundingBox()
	local a = math.rad(PORTRAIT_YAW)
	local dir = Vector3.new(math.sin(a), PORTRAIT_RISE, -math.cos(a)).Unit -- the model faces its pivot's LookVector (-Z), as BossVisuals places it
	local r = size.Magnitude / 2
	local dist = r / math.sin(math.rad(PORTRAIT_FOV / 2)) * PORTRAIT_FILL
	local cam = Instance.new("Camera")
	cam.FieldOfView = PORTRAIT_FOV
	cam.CFrame = CFrame.lookAt(box.Position + dir * dist, box.Position)
	cam.Parent = vf
	vf.CurrentCamera = cam
	vf.Parent = parent
	return vf
end

function Kit.Portrait(parent: Instance?, key: string?, p): GuiObject
	p = p or {}
	local view = Kit.ModelView(parent, p.creatureId or Kit.creatureOfPortrait(key), p)
	if view then
		return view
	end
	if key and Kit.hasImage(key) then
		return Kit.Icon(parent, key, p)
	end
	local px = p.size or U.glyphPx
	local tint = (p.fill or C.white):Lerp(C.ink, 0.55)
	local holder = Instance.new("Frame")
	holder.Name = p.name or "Pic"
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Size = UDim2.fromOffset(px, px)
	holder.Position = p.position or UDim2.new()
	holder.AnchorPoint = p.anchor or Vector2.zero
	holder:SetAttribute("Silhouette", true)
	holder.Parent = parent
	local function block(name: string, x: number, y: number, w: number, h: number)
		local f = Instance.new("Frame")
		f.Name = name
		f.BackgroundColor3 = tint
		f.BorderSizePixel = 0
		f.Position = UDim2.fromScale(x, y)
		f.Size = UDim2.fromScale(w, h)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, U.radiusPx)
		c.Parent = f
		f.Parent = holder
	end
	block("Head", 0.28, 0.06, 0.44, 0.40)
	block("Body", 0.10, 0.52, 0.80, 0.42)
	return holder
end

-- A square-built heart (7 x 6 cells), the stand-in while Icons.heart is 0. Returns the holder; setColor(c) recolours it.
local HEART = { "0110110", "1111111", "1111111", "0111110", "0011100", "0001000" }
function Kit.PixelHeart(parent: Instance?, color: Color3, cell: number)
	local holder = Instance.new("Frame")
	holder.Name = "Heart"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(cell * 7, cell * 6)
	holder.Parent = parent
	local cells = {}
	for r, row in ipairs(HEART) do
		for c = 1, 7 do
			if string.sub(row, c, c) == "1" then
				local f = Instance.new("Frame")
				f.Name = "Cell"
				f.BorderSizePixel = 0
				f.BackgroundColor3 = color
				f.Size = UDim2.fromOffset(cell, cell)
				f.Position = UDim2.fromOffset((c - 1) * cell, (r - 1) * cell)
				f.Parent = holder
				table.insert(cells, f)
			end
		end
	end
	local obj = { holder = holder }
	function obj.setColor(col: Color3)
		for _, f in ipairs(cells) do
			f.BackgroundColor3 = col
		end
	end
	return obj
end

-- ---------------------------------------------------------------- button

-- p: name, text, fill, textColor, ink (dark text, no outline), textSize, size (UDim2, design px), position, anchor
-- Returns { root, face, lip, label, setText, setEnabled, onActivated, setSize, enabled }.
function Kit.Button(parent: Instance?, p)
	local fill = p.fill or C.white
	local textCol = p.textColor or (p.ink and C.ink or C.white)
	local b = { enabled = true, spent = false, hover = false, down = false, callbacks = {} }

	local root = Instance.new("Frame")
	root.Name = p.name or "Button"
	root.BackgroundTransparency = 1
	root.Size = p.size or UDim2.fromOffset(120, U.buttonH)
	root.Position = p.position or UDim2.new()
	root.AnchorPoint = p.anchor or Vector2.zero
	root.Parent = parent

	local lip = Instance.new("Frame")
	lip.Name = "Lip"
	lip.BorderSizePixel = 0
	lip.Size = UDim2.fromScale(1, 1)
	lip.Position = UDim2.fromOffset(0, U.lipPx)
	local lc = Instance.new("UICorner")
	lc.CornerRadius = UDim.new(0, U.radiusPx)
	lc.Parent = lip
	local ls = Instance.new("UIStroke")
	ls.Color = C.ink
	ls.Thickness = U.outlinePx
	ls.Parent = lip
	lip.Parent = root

	local face = Instance.new("TextButton")
	face.Name = "Face"
	face.AutoButtonColor = false
	face.Text = ""
	face.BorderSizePixel = 0
	face.Size = UDim2.fromScale(1, 1)
	face.ZIndex = 2
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, U.radiusPx)
	fc.Parent = face
	local fs = Instance.new("UIStroke")
	fs.Color = C.ink
	fs.Thickness = U.outlinePx
	fs.Parent = face
	face.Parent = root
	-- UI look pass: ink text (white X, gold Robux price, white tabs) sits on the quiet tile so its darkest stud pixel keeps 4.5:1
	local studs = Kit.StudTile(face, nil, nil, p.quiet or p.ink or p.secondary) -- M6 UI-1 (A-2 / N16): `secondary` = the quiet stud tile for a non-primary button (Cancel, Later, Pick up); CTAs keep the full tile

	local top = Instance.new("Frame")
	top.Name = "TopLine"
	top.BorderSizePixel = 0
	top.Size = UDim2.new(1, -2 * U.radiusPx, 0, 2)
	top.Position = UDim2.fromOffset(U.radiusPx, 2)
	top.ZIndex = 3
	top.Parent = face

	local label = Kit.Text(face, { name = "Label", text = p.text or "", size = p.textSize or Tokens.type.button, color = p.textColor or (p.ink and C.ink or C.white), plain = p.ink })
	label.ZIndex = 4

	b.root, b.face, b.lip, b.label = root, face, lip, label

	-- Touch floor: an invisible Hit area behind the face, grown only as far as it takes to reach 44 px on screen. A tap on it counts as a tap on the face.
	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.Text = ""
	hit.AutoButtonColor = false
	hit.BackgroundTransparency = 1
	hit.BorderSizePixel = 0
	hit.AnchorPoint = Vector2.new(0.5, 0.5)
	hit.Position = UDim2.fromScale(0.5, 0.5)
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 1
	hit.Selectable = false -- REL-CONSOLE: the gamepad stops on the face only (the invisible touch floor is not a second stop)
	hit.Parent = root
	b.hit = hit
	local function growHit()
		local s = state.scale
		local w, h = root.AbsoluteSize.X / s, root.AbsoluteSize.Y / s
		local want = Kit.minDesign(U.touchMin)
		hit.Size = UDim2.new(1, math.max(0, math.ceil(want - w)), 1, math.max(0, math.ceil(want - h)))
	end
	growHit()
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(growHit)
	b.scaleSub = Kit.onScale(growHit)
	root.Destroying:Connect(function()
		b.scaleSub.Disconnect()
	end)
	b.growHit = growHit

	-- M5-U-1 (A-2 2.2): the squash press. refresh() tweens `face` to a pose (rest, hover, press) instead of setting its Position; root
	-- keeps the layout cell and the lip never moves except its enabled/disabled spot. Released inside 0.06 s of the press still plays
	-- press then release (queued), so a quick tap squashes. Reduced: press is the 4 px drop only, everything else at once.
	face:SetAttribute("PressTween", true)
	b.pose, b.poseGen, b.pressedAt = "rest", 0, 0
	local REST_SIZE = UDim2.fromScale(1, 1)
	local function wobble()
		if Kit.reduced() then
			return
		end
		if b.rotTween then
			b.rotTween:Cancel()
		end
		local d = PRESS.WOBBLE_DEG
		local steps = { -d, d, 0 }
		local i = 0
		local function nextStep()
			i += 1
			if i > #steps or not face.Parent then
				return
			end
			local tw = Kit.tween(face, { Rotation = steps[i] }, PRESS.WOBBLE_T, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			b.rotTween = tw
			tw.Completed:Once(function(st)
				if st == Enum.PlaybackState.Completed then
					nextStep()
				end
			end)
		end
		nextStep()
	end
	local function setPose(want: string)
		local prev = b.pose
		if want == prev then
			return
		end
		b.pose = want
		b.poseGen += 1
		local gen = b.poseGen
		-- M5 G1: a release inside PRESS.T lets the press squash finish (queued release below); cancelling it here stopped a quick
		-- tap from squashing at all (UiFun A2)
		local pressLeft = if prev == "press" and want ~= "press" then PRESS.T - (os.clock() - b.pressedAt) else 0
		if b.poseTween and not (pressLeft > 0.001 and not Kit.reduced()) then
			b.poseTween:Cancel()
			b.poseTween = nil
		end
		local reduced = Kit.reduced()
		local target = if want == "hover" then UDim2.fromOffset(0, PRESS.HOVER_LIFT_PX) else UDim2.new()
		if want == "press" then
			b.pressedAt = os.clock()
			if b.rotTween then
				b.rotTween:Cancel()
			end
			face.Rotation = 0
			if reduced then
				face.Position = UDim2.fromOffset(0, U.pressedDropPx)
				return
			end
			b.poseTween = Kit.tween(face, { Size = UDim2.fromScale(PRESS.SIZE[1], PRESS.SIZE[2]), Position = UDim2.new(PRESS.POS[1], 0, PRESS.POS[2], U.pressedDropPx) }, PRESS.T, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			return
		end
		if reduced then
			face.Size, face.Position, face.Rotation = REST_SIZE, target, 0
			return
		end
		if prev == "press" then
			local function release()
				if b.poseGen ~= gen or not face.Parent then
					return
				end
				local tw1 = Kit.tween(face, { Size = UDim2.fromScale(PRESS.REL1_SIZE[1], PRESS.REL1_SIZE[2]), Position = UDim2.new(PRESS.REL1_POS[1], 0, PRESS.REL1_POS[2], target.Y.Offset) }, PRESS.REL1_T, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				b.poseTween = tw1
				tw1.Completed:Once(function(st)
					if st ~= Enum.PlaybackState.Completed or b.poseGen ~= gen or not face.Parent then
						return
					end
					b.poseTween = Kit.tween(face, { Size = REST_SIZE, Position = target }, PRESS.REL2_T, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				end)
			end
			local wait = PRESS.T - (os.clock() - b.pressedAt)
			if wait > 0.001 then
				task.delay(wait, release)
			else
				release()
			end
			return
		end
		b.poseTween = Kit.tween(face, { Size = REST_SIZE, Position = target }, PRESS.HOVER_T, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		if want == "hover" then
			wobble()
		end
	end
	b.setPose = setPose
	b.wobble = wobble

	local function refresh()
		local base = b.enabled and fill or C.disabledGrey
		if b.spent and b.enabled then
			base = Kit.shade(fill, U.spentFill) -- spent: the job colour, dimmed (the Huss button's spent ring look), not the disabled grey
		end
		if b.enabled and not b.spent and b.hover and not b.down then
			base = Kit.lighten(base, U.hoverLighten)
		end
		if b.down and b.enabled and not b.spent then
			base = Kit.shade(base, U.pressedFill)
		end
		face.BackgroundColor3 = base
		lip.BackgroundColor3 = Kit.shade(b.enabled and fill or C.disabledGrey, U.lipFactor)
		top.BackgroundColor3 = Kit.lighten(base, U.topLineLighten)
		top.Visible = b.enabled
		label.TextColor3 = b.enabled and textCol or C.disabledText
		-- REL-UI-1: with no patch behind the words, the pale disabled text on the studded grey needs the kit's ink outline (an ink-text button
		-- has none of its own: one is added, shown only while disabled)
		local ol = label:FindFirstChild("Outline")
		if not b.enabled and not ol then
			ol = Instance.new("UIStroke")
			ol.Name = "Outline"
			ol.Color = C.ink
			ol.Thickness = U.textOutlinePx
			ol.LineJoinMode = Enum.LineJoinMode.Round
			ol:SetAttribute("DisabledOnly", true)
			ol.Parent = label
		end
		if ol and ol:GetAttribute("DisabledOnly") then
			ol.Enabled = not b.enabled
		end
		label.TextTransparency = b.spent and U.spentTextAlpha or 0
		if b.down and b.enabled and not b.spent then
			setPose("press")
		elseif b.hover and b.enabled then
			setPose("hover")
		else
			setPose("rest")
		end
		lip.Position = UDim2.fromOffset(0, b.enabled and U.lipPx or 2)
	end
	refresh()
	b.refresh = refresh

	face.MouseEnter:Connect(function()
		b.hover = true
		if b.enabled and not b.spent and p.sound ~= false and state.mouse then
			Kit.emitSound("hover", face) -- mouse only (state.mouse); Audio rate-limits it
		end
		refresh()
	end)
	face.MouseLeave:Connect(function()
		b.hover = false
		b.down = false
		refresh()
	end)
	face.SelectionGained:Connect(function()
		if b.enabled and not b.spent and Kit.glyphKind() == "gamepad" then
			wobble()
			Kit.popScale(root, PRESS.PAD_POP, 0.05, 0.08)
		end
	end)
	face.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			b.down = true
			refresh()
		end
	end)
	face.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			b.down = false
			refresh()
		end
	end)
	local function activated()
		if b.spent then
			return -- spent: already used, a tap does nothing
		end
		if not b.enabled then
			Kit.shake(face, 6, 2) -- a tap on a disabled button shakes it
			if p.sound ~= false then
				Kit.emitSound("refuse", face)
			end
			return
		end
		if p.sound ~= false then
			Kit.emitSound(if p.sound == "toggle" then "toggle" else "press", face)
		end
		for _, fn in ipairs(b.callbacks) do
			task.spawn(fn)
		end
	end
	face.Activated:Connect(activated)
	hit.Activated:Connect(activated)
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			b.down = true
			refresh()
		end
	end)
	hit.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			b.down = false
			refresh()
		end
	end)

	function b.setText(t: string)
		label.Text = t
	end
	function b.setEnabled(on: boolean)
		b.enabled = on
		refresh()
	end
	function b.onActivated(fn)
		table.insert(b.callbacks, fn)
	end
	-- change the job colour and text colour after building (the selected tab); the outline switches on for light text, off for ink text
	function b.restyle(newFill: Color3, newText: Color3)
		fill, textCol = newFill, newText
		local ol = label:FindFirstChild("Outline")
		local light = newText ~= C.ink
		if light and not ol then
			ol = Instance.new("UIStroke")
			ol.Name = "Outline"
			ol.Color = C.ink
			ol.Thickness = U.textOutlinePx
			ol.LineJoinMode = Enum.LineJoinMode.Round
			ol.Parent = label
		end
		if ol then
			ol.Enabled = light
		end
		Kit.setStudQuiet(studs, not light) -- full tile under outlined white text, quiet under ink text
		refresh()
	end
	function b.setSpent(on: boolean)
		b.spent = on
		refresh()
	end
	return b
end

-- ---------------------------------------------------------------- safe areas, keep-out zones, the Huss size (M3-30)

-- Insets in DESIGN px. Top: Roblox's real top bar (GuiService.TopbarInset, screen px; the HUD ignores the GuiInset) plus the safe gap, or a notch
-- if that is deeper. Left, right, bottom: GetSafeZoneOffsets (a notch, rounded corners, a home bar), 0 where the API is absent.
function Kit.safeInsets()
	local s = state.scale
	local left, right, top, bottom = 0, 0, 0, 0
	local ok, r = pcall(function()
		return GuiService:GetSafeZoneOffsets()
	end)
	if ok and typeof(r) == "Rect" then
		left, top, right, bottom = math.max(0, r.Min.X), math.max(0, r.Min.Y), math.max(0, r.Max.X), math.max(0, r.Max.Y)
	end
	-- REL-UI-SMALL-1: Kit.testInsets = { left, top, right, bottom } in SCREEN px replaces the device's answer (checks only: Studio's
	-- viewport override has no notch; a real iPhone in landscape reports about 62 left and right and 21 at the bottom)
	local ti = Kit.testInsets
	if ti then
		left, top, right, bottom = ti.left or 0, ti.top or 0, ti.right or 0, ti.bottom or 0
	end
	local bar = GuiService.TopbarInset.Max.Y
	if bar > 0 then
		bar += U.safeGapPx
	end
	return {
		top = math.ceil(math.max(bar, top) / s),
		left = math.ceil(left / s),
		right = math.ceil(right / s),
		bottom = math.ceil(bottom / s),
	}
end

-- The rectangles Roblox's own touch controls take, in design px in the root's space (x0, y0, x1, y1): the jump button (bottom right,
-- with its gap) and the thumbstick zone (bottom left). Nothing pressable goes in them on a phone.
function Kit.keepOut(rootSize: Vector2?)
	local s = state.scale
	local size = (rootSize or state.viewport / s)
	local jp, jm, jg = U.jumpPx / s, U.jumpMarginPx / s, U.jumpGapPx / s
	local tz = U.thumbZonePx / s
	return {
		jump = { x0 = size.X - jm - jp - jg, y0 = size.Y - jm - jp - jg, x1 = size.X, y1 = size.Y },
		thumb = { x0 = 0, y0 = size.Y - tz, x1 = tz, y1 = size.Y },
	}
end

function Kit.hussDiameter(): number
	return math.max(U.hussButtonPx, Kit.minDesign(U.hussButtonMinPx))
end

-- ---------------------------------------------------------------- well, chip, tag, counter

-- White well: a lighter rectangle that holds a number, a line or a picture. W3 integration (orchestrator's call, the manager's
-- "no flat surface"): wells carry the QUIET stud tile (lower contrast under text); p.studs = false still opts out (a proof).
-- M5 P4: a well is a clean text well (Kit.textWell), never studded; p.studs is ignored.
-- REL-UI-1 (the manager, 2026-11-30: "let's remove the background color from text boxes. let it be transparent"): a well is a BARE box by
-- default (Kit.Bare: same size and place, no fill), so every text line, row and number box stands on the studs. p.picture = true keeps the
-- old filled well for a slot that holds a picture or an icon (a portrait, an emblem, the celebrate picture): not text.
function Kit.Well(parent: Instance?, p): Frame
	if p.bare or not p.picture then
		return Kit.Bare(parent, p)
	end
	p.fill = p.fill or C.white
	p.name = p.name or "Well"
	p.outline = p.outline or U.wellOutlinePx
	p.textWell = true
	return Kit.Plate(parent, p)
end

-- M6 TXT (the manager, 2026-11-30: "if something is just text it should be transparent"; TEAM CALL M6-TXT-1): the box a text-only line sits
-- in, with no fill, no outline, no stud tile and no inset: the words stand straight on the surface behind them, in white with the kit's ink
-- outline (Kit.Text's default, the heavy face), so they read on every panel colour. The same box size and position the well had, so no layout
-- moves. Marked TextBare = true (the audits read it as "text only on purpose": a bare box is never a flat surface, and Hud.textBox's scroll
-- inside one is still checked for hidden text). Only for a line that is JUST text: a box that holds an icon, a button or a colour with a
-- meaning keeps its fill (Kit.Well / Kit.Chip / Kit.Tag). Kit.Well(parent, { bare = true, ... }) returns this.
function Kit.Bare(parent: Instance?, p): Frame
	local f = Instance.new("Frame")
	f.Name = p.name or "Bare"
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Size = p.size or UDim2.fromOffset(100, 32)
	f.Position = p.position or UDim2.new()
	f.AnchorPoint = p.anchor or Vector2.zero
	f:SetAttribute("TextBare", true)
	f.Parent = parent
	return f
end

function Kit.isTextBare(d: Instance): boolean
	return d:GetAttribute("TextBare") == true
end

-- Tier chip: a quiet-studded chip in the tier's colour with its word, as wide as its text plus the padding. p: name, text (already from the skin),
-- tier (1 to 6) or fill, size (design px, default Tokens.type.small), position, anchor. Returns chip, label.
function Kit.Chip(parent: Instance?, p)
	local fill = p.fill or C.tier[p.tier or 1]
	-- W3 integration: chips and tags carry the quiet stud tile too (the orchestrator's call: no flat surface)
	local chip = Kit.Plate(parent, { name = p.name or "Chip", fill = fill, size = UDim2.fromOffset(0, p.height or U.tierChipH), position = p.position, anchor = p.anchor, outline = U.wellOutlinePx, textWell = true }) -- M5 P4: a chip holds a word, so it is a clean text well (board 02 draws chips smooth)
	chip.AutomaticSize = Enum.AutomaticSize.X
	local label = Kit.Text(chip, { name = "Text", text = p.text or "", size = p.size or Tokens.type.small, color = p.textColor or C.ink, plain = true })
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, p.height or U.tierChipH)
	local pad = Instance.new("UIPadding") -- on the label, not the chip (UI look pass: the stud tile then reaches the chip's edges)
	pad.PaddingLeft = UDim.new(0, U.chipPadX)
	pad.PaddingRight = UDim.new(0, U.chipPadX)
	pad.Parent = label
	return chip, label
end

-- A tag (the gold BOUGHT mark): a chip in a job colour (default Robux gold), 4 px taller than a tier chip.
function Kit.Tag(parent: Instance?, p)
	p.fill = p.fill or C.shopGold
	p.name = p.name or "Tag"
	p.height = p.height or U.tagH
	return Kit.Chip(parent, p)
end

-- Counter plate: studded plate, the icon overlapping its left edge, the number. p: name, fill, iconKey, standIn, text, minWidth (default 96),
-- size (number text, default Tokens.type.button). Returns plate, valueLabel. Ui/Counters builds Power and cash from this.
function Kit.Counter(parent: Instance?, p)
	local minW = p.minWidth or 96
	local H = p.height or U.counterH -- M5-U-1: Ui/Counters passes Config.UiFun.COUNTER (38 / 44 / 10); the skin's 32 / 36 / 8 stay the default
	local ICON = p.iconPx or U.counterIconPx
	local OVER = p.overlap or U.counterIconOverlapPx
	local f = Kit.Plate(parent, { name = p.name or "Counter", fill = p.fill or C.panelGrey, size = UDim2.fromOffset(minW, H), position = p.position, anchor = p.anchor })
	f.AutomaticSize = Enum.AutomaticSize.X
	local min = Instance.new("UISizeConstraint")
	min.MinSize = Vector2.new(minW, H)
	min.Parent = f
	local value = Kit.Text(f, {
		name = "Value",
		text = p.text or "0",
		size = p.size or Tokens.type.button,
		align = Enum.TextXAlignment.Left,
		position = UDim2.fromOffset(ICON - OVER + 6, 0),
		sizeU = UDim2.fromOffset(0, H),
	})
	value.AutomaticSize = Enum.AutomaticSize.X
	value.ZIndex = 3
	local vpad = Instance.new("UIPadding") -- the right margin lives on the label (UI look pass: no padding on a studded automatic surface)
	vpad.PaddingRight = UDim.new(0, 12)
	vpad.Parent = value
	local icon = Kit.Icon(f, p.iconKey, {
		name = "Icon",
		size = ICON,
		position = UDim2.fromOffset(-OVER, (H - ICON) / 2),
		standIn = p.standIn,
	})
	icon.ZIndex = 4
	return f, value
end

-- ---------------------------------------------------------------- M3-31: components the later screens are built from

-- Icon button for the HUD slots: a square stud button (icon on its face) with its label under it, in outlined white.
-- p: name, icon (Skin.Icons key), fill (colour, default white), text (the label), size (px, default Tokens.ui.iconBtnPx), cell (holder width, default iconBtnCellW)
-- Returns { holder, button (a Kit.Button), label, icon, barBack, bar, setSize(px) } ; holder is iconBtnCellW wide and tall enough for the label and a 5 px bar.
-- M5 P4: the slot label's box is at least as tall as its floored text (16 design px, 20 on the 640x300 phone)
function Kit.iconLabelH(): number
	return math.max(U.iconBtnLabelH, floorSize(Tokens.type.small) + 1)
end

function Kit.IconButton(parent: Instance?, p)
	local size = p.size or U.iconBtnPx
	local cellW = p.cell or U.iconBtnCellW
	local holder = Instance.new("Frame")
	holder.Name = p.name or "IconButton"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(cellW, size + U.lipPx + U.iconBtnLabelH + 8)
	holder.Parent = parent
	local b = Kit.Button(holder, { name = "Button", text = "", fill = p.fill or C.plateBlue, quiet = p.quiet, size = UDim2.fromOffset(size, size), position = UDim2.fromOffset((cellW - size) / 2, 0) })
	-- UI look pass: an icon whose id is still 0 draws nothing on the face (no stand-in square): the coloured stud face and the label carry the slot
	local icon = nil
	local iconId = Skin.Icons[p.icon or ""]
	if iconId and iconId ~= 0 then
		icon = Kit.Icon(b.face, p.icon, { name = "Icon", size = U.iconBtnIconPx, position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5) })
		icon.ZIndex = 4
	end
	local label = Kit.Text(holder, { name = "Label", text = p.text or "", size = Tokens.type.small, position = UDim2.fromOffset(0, size + U.lipPx + 2), sizeU = UDim2.fromOffset(cellW, U.iconBtnLabelH) })
	label.TextWrapped = false
	local barBack = Instance.new("Frame")
	barBack.Name = "BarBack"
	barBack.BackgroundColor3 = C.pipEmpty
	barBack.BorderSizePixel = 0
	barBack.Position = UDim2.fromOffset((cellW - size) / 2, size + U.lipPx + U.iconBtnLabelH + 3)
	barBack.Size = UDim2.fromOffset(size, 5)
	barBack.Visible = false
	barBack.Parent = holder
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.BackgroundColor3 = C.plateBlue
	bar.BorderSizePixel = 0
	bar.Size = UDim2.fromScale(0, 1)
	bar.Parent = barBack
	local ib = { holder = holder, button = b, label = label, icon = icon, barBack = barBack, bar = bar }
	-- the face grows with the scale so it stays 44 px on screen (the HUD calls this from its scale listener); label and bar follow
	function ib.setSize(px: number, cell: number?)
		cellW = cell or cellW
		local lh = Kit.iconLabelH()
		label.Size = UDim2.fromOffset(cellW, lh)
		b.root.Size = UDim2.fromOffset(px, px)
		b.root.Position = UDim2.fromOffset((cellW - px) / 2, 0)
		if icon then
			local ip = math.min(U.iconBtnIconPx, px - 6) -- M6 UI-0: the icon stays inside a 44 px face
			icon.Size = UDim2.fromOffset(ip, ip)
		end
		label.Position = UDim2.fromOffset(0, px + U.lipPx + 2)
		barBack.Position = UDim2.fromOffset((cellW - px) / 2, px + U.lipPx + lh + 3)
		barBack.Size = UDim2.fromOffset(px, 5)
		holder.Size = UDim2.fromOffset(cellW, px + U.lipPx + lh + 8)
		b.growHit()
	end
	return ib
end

-- White stud X, 36 px; Kit.Button's Hit area makes the touch target 44 on screen. p: position, anchor, name.
function Kit.CloseButton(parent: Instance?, p)
	p = p or {}
	local x = Kit.Button(parent, { name = p.name or "Close", text = Skin.Names.ui.close, fill = C.white, ink = true, textSize = Tokens.type.button, size = UDim2.fromOffset(U.closePx, U.closePx), position = p.position, anchor = p.anchor })
	return x
end

-- Header bar: studded, in a job colour (plate blue; gold for the shop), with the title in outlined white. p: name, text, fill, height, size (UDim2)
function Kit.Header(parent: Instance?, p)
	local h = p.height or U.header
	local head = Kit.Plate(parent, { name = p.name or "Header", fill = p.fill or C.plateBlue, size = p.size or UDim2.new(1, 0, 0, h), position = p.position })
	local title = Kit.Text(head, { name = "Title", text = p.text or "", size = Tokens.type.title, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(14, 0), sizeU = UDim2.new(1, -70, 1, 0) })
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.ZIndex = head.ZIndex + 2
	Kit.strongStroke(title)
	return head, title
end

-- M5 P4: a heading that sits on a stud field gets the strong stroke (U.headingOutlinePx, thicker than body outlines).
function Kit.strongStroke(label: TextLabel)
	local ol = label:FindFirstChild("Outline")
	if ol and ol:IsA("UIStroke") then
		ol.Thickness = math.max(ol.Thickness, U.headingOutlinePx or 3)
	end
	return label
end

-- M5 P5: a section header inside a list: a plate-blue backing strip (clean, no studs: a heading never sits on a stud field) with the
-- word in outlined white, left aligned. p: name, text, height (default U.sectionH or 28), layoutOrder. Returns strip, label.
function Kit.SectionHeader(parent: Instance?, p)
	local h = p.height or U.sectionH or 28
	local strip = Kit.Plate(parent, { name = p.name or "Section", fill = C.plateBlue, size = UDim2.new(1, 0, 0, h), outline = U.wellOutlinePx, textWell = true })
	if p.layoutOrder then
		strip.LayoutOrder = p.layoutOrder
	end
	local l = Kit.Text(strip, { name = "Label", text = p.text or "", size = Tokens.type.name, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(10, 0), sizeU = UDim2.new(1, -20, 1, 0) })
	l.ZIndex = strip.ZIndex + 2
	return strip, l
end

-- M5 P4: text measuring for layout (synchronous; the check measures again with GetTextBoundsAsync). The height a wrapped string needs at a
-- design size and width, in design px, with the text floor applied. Montserrat Black stands for the Heavy face, Bold for the body face,
-- and the width is narrowed by U.measureSlack (default 6%) so a line the engine wraps a little earlier still fits.
local TextService = game:GetService("TextService")
function Kit.textSize(designSize: number): number
	return floorSize(designSize)
end
-- TUT-PHONE-1: change a Kit.Text label's design size later (the floor and the rescale keep working)
function Kit.setTextSize(label: TextLabel, designSize: number)
	state.texts[label] = designSize
	label.TextSize = floorSize(designSize)
end
function Kit.measure(text: string, designSize: number, width: number, body: boolean?): Vector2
	-- REL-UI-1: text that sat in a well in the body face now stands on the studs in the heavy face (Kit.unplain), so every measure is
	-- the heavy face's: a box measured for body text would cut the wider heavy words. `body` is kept in the signature for the callers.
	local _ = body
	local font = Enum.Font.MontserratBlack
	local slack = U.measureSlack or 0.06
	local ok, v = pcall(function()
		return TextService:GetTextSize(text, floorSize(designSize), font, Vector2.new(math.max(1, width * (1 - slack)), 100000))
	end)
	if ok and typeof(v) == "Vector2" then
		return Vector2.new(v.X, math.ceil(v.Y * 1.04) + 2)
	end
	local lines = math.max(1, #string.split(text, "\n"))
	return Vector2.new(width, lines * floorSize(designSize) * 1.3)
end

-- M6 UI-1 (contract s2: "rarityOf == special -> Tokens.colors.rarity.special and Names.rarity.special"): the chip colour, word and text
-- colour of a creature by Ids.rarityOf. Starter and special have their own tokens and words; the six tiers use Tokens.colors.tier / Names.tiers.
function Kit.rarityStyle(creatureId: string?, tierFallback: number?): (Color3, string, Color3)
	local r = Ids.rarityOf(creatureId)
	if r == Ids.RARITY_SPECIAL then
		return C.rarity.special, string.upper(Skin.Names.rarity.special), C.ink
	elseif r == Ids.RARITY_STARTER then
		return C.rarity.starter, string.upper(Skin.Names.rarity.starter), C.ink
	end
	local _, t = Ids.parseCreature(creatureId)
	local tier = math.clamp(t or tierFallback or 1, 1, 6)
	return C.tier[tier], string.upper(Skin.Names.tiers[tier] or ""), if tier == 1 or tier == 5 then C.ink else C.white
end

-- Rarity tag: the tier's colour and word (Skin.Names.tiers), the six rarities. p: tier (1..6), name, position, anchor.
-- M6 UI-1: p.creatureId (instead of tier) picks the chip by Ids.rarityOf, so the day-7 special reads SPECIAL in champion teal, never EPIC.
function Kit.RarityTag(parent: Instance?, p)
	if p.creatureId then
		local fill, word, textCol = Kit.rarityStyle(p.creatureId, p.tier)
		return Kit.Chip(parent, { name = p.name or "RarityTag", fill = fill, text = word, textColor = textCol, position = p.position, anchor = p.anchor })
	end
	local tier = math.clamp(p.tier or 1, 1, 6)
	local text = string.upper(Skin.Names.tiers[tier] or "")
	local ink = tier == 1 or tier == 5 -- the pale colours take ink text, the saturated ones white (the kit's chips)
	return Kit.Chip(parent, { name = p.name or "RarityTag", tier = tier, text = text, textColor = ink and C.ink or C.white, position = p.position, anchor = p.anchor })
end

-- Small badge in Huss red with a count or word ("NEW"), at least badgeMinPx square (p.px: the "!" action badge is 22, A-2 2.5). p: text, name,
-- position, anchor, px, textSize. Returns f, label, ctl: ctl.appear() (Pop 0 -> 1.25 -> 1, tilts 12 degrees, emits "badge"), ctl.hop() (on the
-- shared 3.0 s beat), ctl.stop(), ctl.goes(done?) (Pop 1 -> 0 in 0.08 s, then destroyed).
function Kit.Badge(parent: Instance?, p)
	local px = p.px or U.badgeMinPx
	local f = Kit.Plate(parent, { name = p.name or "Badge", fill = p.fill or C.hussRed, size = UDim2.fromOffset(px, px), position = p.position, anchor = p.anchor, outline = U.wellOutlinePx, textWell = true }) -- M5 P4: clean (it holds a character)
	f.AutomaticSize = Enum.AutomaticSize.X
	local min = Instance.new("UISizeConstraint")
	min.MinSize = Vector2.new(px, px)
	min.Parent = f
	local l = Kit.Text(f, { name = "Text", text = p.text or "", size = p.textSize or Tokens.type.small })
	l.AutomaticSize = Enum.AutomaticSize.X
	l.Size = UDim2.fromOffset(0, px)
	local pad = Instance.new("UIPadding") -- on the label (UI look pass: the tile reaches the badge's edges)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 5), UDim.new(0, 5)
	pad.Parent = l
	local ctl = {}
	function ctl.appear()
		Kit.badgeAppear(f)
	end
	function ctl.hop()
		Kit.badgeHop(f)
	end
	function ctl.stop()
		Kit.badgeStop(f)
	end
	function ctl.goes(done)
		Kit.badgeGoes(f, done)
	end
	return f, l, ctl
end

-- List row: a white well (smooth) with an optional icon on the left, a title, a smaller line under it, and a right-hand slot for a price or switch.
-- p: name, height (default rowH), size, position, icon (key), title, sub. Returns row, { icon, title, sub, right } (right is an empty frame, rowH wide).
function Kit.Row(parent: Instance?, p)
	local h = p.height or U.rowH
	local row = Kit.Well(parent, { name = p.name or "Row", size = p.size or UDim2.new(1, 0, 0, h), position = p.position })
	local x = 8
	local parts = {}
	if p.icon then
		parts.icon = Kit.Icon(row, p.icon, { name = "Icon", size = h - 12, position = UDim2.fromOffset(6, 6) })
		x = h
	end
	local right = Instance.new("Frame")
	right.Name = "Right"
	right.BackgroundTransparency = 1
	right.AnchorPoint = Vector2.new(1, 0.5)
	right.Position = UDim2.new(1, -6, 0.5, 0)
	right.Size = UDim2.fromOffset(120, h - 12)
	right.Parent = row
	parts.right = right
	parts.title = Kit.Text(row, { name = "Title", text = p.title or "", size = Tokens.type.name, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(x, 4), sizeU = UDim2.new(1, -(x + 132), 0, math.floor(h * 0.5) - 2) })
	parts.title.TextTruncate = Enum.TextTruncate.AtEnd
	parts.sub = Kit.Text(row, { name = "Sub", text = p.sub or "", size = Tokens.type.small, body = true, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(x, math.floor(h * 0.5) + 2), sizeU = UDim2.new(1, -(x + 132), 0, math.floor(h * 0.5) - 6) })
	parts.sub.TextTruncate = Enum.TextTruncate.AtEnd
	return row, parts
end

-- Card with a portrait: a quiet-stud plate in the rarity colour, a portrait well (an icon by key, or the stand-in square), the name, the rarity tag.
-- p: name, tier (1..6), text (the name), portrait (Skin.Icons key; 0 or missing = stand-in), size, position. Returns card, { portrait, name, tag }.
function Kit.Card(parent: Instance?, p)
	local tier = math.clamp(p.tier or 1, 1, 6)
	local w, h = U.cardW, U.cardH
	-- M6 UI-1: p.creatureId picks colour, word and portrait key by Ids.rarityOf / Ids.portraitKey (the special is teal and reads SPECIAL)
	local fill = if p.creatureId then (Kit.rarityStyle(p.creatureId, tier)) else C.tier[tier]
	local card = Kit.Plate(parent, { name = p.name or "Card", fill = fill, size = p.size or UDim2.fromOffset(w, h), position = p.position })
	local well = Kit.Well(card, { name = "Portrait", picture = true, fill = Kit.lighten(fill, 0.55), size = UDim2.new(1, -16, 0, U.cardPortraitH), position = UDim2.fromOffset(8, 8) })
	local pic = Kit.Portrait(well, p.portrait or (p.creatureId and Ids.portraitKey(p.creatureId)), { name = "Pic", size = U.cardPortraitH - 12, position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), fill = Kit.lighten(fill, 0.55) })
	local nm = Kit.Text(card, { name = "Name", text = p.text or "", size = Tokens.type.small, position = UDim2.fromOffset(4, U.cardPortraitH + 14), sizeU = UDim2.new(1, -8, 0, 20) })
	nm.TextTruncate = Enum.TextTruncate.AtEnd
	local tag = Kit.RarityTag(card, { tier = tier, creatureId = p.creatureId, position = UDim2.new(0.5, 0, 1, -8), anchor = Vector2.new(0.5, 1) })
	return card, { portrait = pic, name = nm, tag = tag }
end

-- Price button. p: kind "cash" | "robux", amount (a number, formatted with commas), state "default" | "disabled" | "spent", size, position, anchor, name,
-- text (overrides the amount, e.g. "OWNED"). Cash: green with the cash icon; Robux: gold with ink text and the R$ prefix from the skin.
-- Returns the Kit.Button (setEnabled, setSpent, onActivated, setText).
function Kit.Price(parent: Instance?, p)
	local robux = p.kind == "robux"
	local amount = p.amount and Kit.commas(p.amount) or ""
	local text = p.text or (robux and (Skin.Names.ui.robuxPrefix .. amount) or amount)
	local b = Kit.Button(parent, { name = p.name or "Price", text = text, fill = robux and C.shopGold or C.cashGreen, ink = robux, size = p.size or UDim2.fromOffset(120, U.buttonH), position = p.position, anchor = p.anchor })
	if not robux and not p.text then
		local icon = Kit.Icon(b.face, "cash", { name = "CashIcon", size = U.glyphPx, position = UDim2.new(0, 8, 0.5, 0), anchor = Vector2.new(0, 0.5), standIn = C.white })
		icon.ZIndex = 4
		b.label.Position = UDim2.fromOffset(U.glyphPx + 6, 0)
		b.label.Size = UDim2.new(1, -(U.glyphPx + 6), 1, 0)
	end
	if p.state == "disabled" then
		b.setEnabled(false)
	elseif p.state == "spent" then
		b.setSpent(true)
	end
	return b
end

-- Progress bar: pipEmpty back, fill in a job colour (default plate blue), text centred over it. p: name, size, position, fill, text, value (0..1)
-- Returns { frame, bar, label, value, set(fraction, text?, animate?) }. With animate the fill tweens 0.25 s Quad Out and, when it grew, a shine
-- (an opaque slanted frame, 14 px wide) crosses it once in 0.35 s; at full the bar pops (1.08) and emits "pop". Reduced: set at once, no shine.
function Kit.ProgressBar(parent: Instance?, p)
	local back = Kit.Plate(parent, { name = p.name or "Progress", fill = C.pipEmpty, size = p.size or UDim2.new(1, 0, 0, U.progressH), position = p.position, outline = U.wellOutlinePx, textWell = true }) -- M5 P4: text sits on it
	local bar = Instance.new("Frame")
	bar.Name = "Fill"
	bar.BackgroundColor3 = p.fill or C.plateBlue
	bar.BorderSizePixel = 0
	bar.Size = UDim2.fromScale(math.clamp(p.value or 0, 0, 1), 1)
	bar.ClipsDescendants = true
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, U.radiusPx)
	c.Parent = bar
	bar.Parent = back
	local label = Kit.Text(back, { name = "Text", text = p.text or "", size = p.textSize or Tokens.type.small })
	label.ZIndex = back.ZIndex + 2
	local o = { frame = back, bar = bar, label = label, value = math.clamp(p.value or 0, 0, 1) }
	local gen = 0
	local shine = nil
	local function doShine()
		if not shine then
			shine = Instance.new("Frame")
			shine.Name = "Shine"
			shine.BorderSizePixel = 0
			shine.AnchorPoint = Vector2.new(0.5, 0.5)
			shine.Rotation = BAR.SHINE_DEG
			shine.ZIndex = back.ZIndex + 1
			shine.Visible = false
			shine.Parent = bar
		end
		local w = bar.AbsoluteSize.X / state.scale
		local h = bar.AbsoluteSize.Y / state.scale
		shine.BackgroundColor3 = Kit.lighten(bar.BackgroundColor3, 0.25)
		shine.Size = UDim2.fromOffset(BAR.SHINE_W, h + BAR.SHINE_PAD)
		shine.Position = UDim2.fromOffset(-20, h / 2)
		shine.Visible = true
		local tw = Kit.tween(shine, { Position = UDim2.fromOffset(w + 20, h / 2) }, BAR.SHINE_T, Enum.EasingStyle.Linear)
		tw.Completed:Once(function()
			if shine then
				shine.Visible = false
			end
		end)
	end
	function o.set(f: number, textOrNil: string?, animate: boolean?)
		f = math.clamp(f, 0, 1)
		local grew = f > o.value + 1e-6
		o.value = f
		if textOrNil then
			label.Text = textOrNil
		end
		gen += 1
		local mine = gen
		if not animate or Kit.reduced() then
			bar.Size = UDim2.fromScale(f, 1)
			return
		end
		local tw = Kit.tween(bar, { Size = UDim2.fromScale(f, 1) }, BAR.T, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		tw.Completed:Once(function(st)
			if st ~= Enum.PlaybackState.Completed or mine ~= gen or not bar.Parent then
				return
			end
			if grew then
				doShine()
			end
			if f >= 1 then
				Kit.popScale(back, BAR.FULL_POP, 0.06, 0.12)
				Kit.emitSound("pop", back)
			end
		end)
	end
	return o
end

-- Tab bar: one Kit.Button per tab in a row, the selected one in plate blue with white text, the rest white with ink text.
-- p: tabs = { { key, text } ... }, size (UDim2, default full width x tabH), position, selected (key). Returns { root, buttons, select(key), onSelect(fn), selected }.
function Kit.TabBar(parent: Instance?, p)
	local root = Instance.new("Frame")
	root.Name = p.name or "Tabs"
	root.BackgroundTransparency = 1
	root.Size = p.size or UDim2.new(1, 0, 0, U.tabH + U.lipPx)
	root.Position = p.position or UDim2.new()
	root.Parent = parent
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, U.gap)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = root
	local o = { root = root, buttons = {}, callbacks = {}, selected = nil }
	local n = #p.tabs
	local function paint()
		for key, b in pairs(o.buttons) do
			local on = key == o.selected
			b.restyle(on and C.plateBlue or C.white, on and C.white or C.ink)
		end
	end
	local order = {}
	for i, t in ipairs(p.tabs) do
		order[t.key] = i
	end
	function o.select(key: string)
		local prev = o.selected
		o.selected = key
		paint()
		local changed = prev ~= key
		if changed and o.buttons[key] then
			Kit.popScale(o.buttons[key].root, TAB.POP, 0.05, 0.10) -- A-2 2.4: the chosen tab pops, the tab sound plays
			Kit.emitSound("tab", o.buttons[key].face)
		end
		local dir = if (order[key] or 0) >= (order[prev or key] or 0) then 1 else -1 -- the content slides in from the side the tab is on
		for _, fn in ipairs(table.clone(o.callbacks)) do
			task.spawn(fn, key, dir)
		end
	end
	function o.onSelect(fn)
		table.insert(o.callbacks, fn)
	end
	for i, t in ipairs(p.tabs) do
		local b = Kit.Button(root, { name = "Tab_" .. t.key, text = t.text, fill = C.white, ink = true, textSize = Tokens.type.name, size = UDim2.new(1 / n, -math.ceil(U.gap * (n - 1) / n), 0, U.tabH), sound = false }) -- the tab sound is played by select
		b.root.LayoutOrder = i
		o.buttons[t.key] = b
		b.onActivated(function()
			if o.selected == t.key then
				Kit.emitSound("press", b.face) -- the same tab again: an ordinary press (a change plays the tab sound in select)
			end
			o.select(t.key)
		end)
	end
	o.selected = p.selected or (p.tabs[1] and p.tabs[1].key)
	paint()
	return o
end

-- Vertical scrolling list: transparent ScrollingFrame, list layout, canvas follows the content. p: name, size, position, gap. Children go in the returned frame.
-- REL-UI-3 (the manager, 2026-11-30: "the border elements ... are cut off on the cards. specifically left side of cards. actualy this happens on pc
-- too"): a ScrollingFrame clips its content at its own edge, and a card's outline (a UIStroke, U.outlinePx SCREEN px, drawn outside the frame)
-- or a button's lip below it then loses its outer pixels when the card starts at x = 0. Every scroller keeps this much room inside each edge,
-- in design px at the live scale: the outline, plus 2.
function Kit.edgePad(): number
	return math.ceil(U.outlinePx / math.max(state.scale, 0.01)) + 2
end

function Kit.ScrollList(parent: Instance?, p)
	local sf = Instance.new("ScrollingFrame")
	sf.Name = p.name or "List"
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.Size = p.size or UDim2.fromScale(1, 1)
	sf.Position = p.position or UDim2.new()
	sf.ScrollBarThickness = 6
	sf.ScrollBarImageColor3 = C.ink
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.CanvasSize = UDim2.new()
	sf.ScrollingDirection = Enum.ScrollingDirection.Y
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, p.gap or U.gap)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = sf
	-- REL-UI-3: the kit's edge on every side (AutomaticCanvasSize counts the padding, so the last row's outline and lip stay reachable)
	local e = Kit.edgePad()
	local pad = Instance.new("UIPadding")
	pad.Name = "EdgePad"
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop = UDim.new(0, e), UDim.new(0, e), UDim.new(0, e)
	pad.PaddingBottom = UDim.new(0, e + U.lipPx)
	pad.Parent = sf
	sf.Parent = parent
	return sf
end

-- ---------------------------------------------------------------- M5-U-1: attention, badges, burst, fly, celebrate (A-2 2.5 to 2.8)

-- 2.5 attention: only the highest-priority live claim pulses (a "Pulse" UIScale 1.0 <-> 1.06, 0.8 s Sine InOut, one tween with
-- RepeatCount -1, reversing); the others sit still, and when the owner releases the next takes over. opts: { peak, t } for another
-- pulse, or { mode = "hop", px, t, period } for a bounce on Position (the Rewards tile). Reduced: nothing pulses. Returns release().
local claims: { any } = {}
local claimSeq = 0
local activeClaim, activeTween = nil, nil
local function stopActive()
	if activeTween then
		activeTween:Cancel()
		activeTween = nil
		stats.pulses = math.max(0, stats.pulses - 1)
	end
	if activeClaim then
		local c = activeClaim
		activeClaim = nil
		if c.obj.Parent then
			if c.mode == "hop" then
				c.obj.Position = c.base
			else
				local ps = c.obj:FindFirstChild("Pulse")
				if ps then
					ps.Scale = 1
				end
			end
		end
	end
end
local function arbitrate()
	local best = nil
	for i = #claims, 1, -1 do
		local c = claims[i]
		if not c.obj.Parent then
			table.remove(claims, i)
		end
	end
	for _, c in ipairs(claims) do
		if not best or c.priority > best.priority or (c.priority == best.priority and c.seq > best.seq) then
			best = c
		end
	end
	if best == activeClaim and (activeTween ~= nil or best == nil) then
		if Kit.reduced() and activeTween then
			stopActive()
		end
		return
	end
	stopActive()
	if not best or Kit.reduced() then
		return
	end
	local o = best.opts
	if o.mode == "hop" then
		local t = o.t or 0.16
		best.mode, best.base = "hop", best.obj.Position
		activeTween = TweenService:Create(best.obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, true, math.max(0, (o.period or 1.6) - 2 * t)), { Position = best.base - UDim2.fromOffset(0, o.px or 6) })
	else
		local ps = scaleChild(best.obj, "Pulse")
		ps.Scale = 1
		activeTween = TweenService:Create(ps, TweenInfo.new(o.t or FUN.ATTENTION.T, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = o.peak or FUN.ATTENTION.PEAK })
	end
	activeClaim = best
	stats.pulses += 1
	stats.started += 1
	activeTween:Play()
end
function Kit.attention(obj: GuiObject, priority: number, opts)
	claimSeq += 1
	local c = { obj = obj, priority = priority, opts = opts or {}, seq = claimSeq }
	table.insert(claims, c)
	local released = false
	local function release()
		if released then
			return
		end
		released = true
		local i = table.find(claims, c)
		if i then
			table.remove(claims, i)
		end
		if activeClaim == c then
			stopActive()
		end
		arbitrate()
	end
	obj.Destroying:Once(release)
	arbitrate()
	return release
end
function Kit.attentionOwner(): GuiObject?
	return activeClaim and activeClaim.obj or nil
end

-- 2.5 the "!" badge: appears with a pop and a tilt, hops once every 3.0 s on the shared beat, goes with a shrink.
local hopTokens = setmetatable({}, { __mode = "k" })
local lastBadgeSound = -100
function Kit.badgeAppear(f: GuiObject)
	local now = os.clock()
	if now - lastBadgeSound >= BADGE.SOUND_GAP_S then
		lastBadgeSound = now
		Kit.emitSound("badge", f)
	end
	if Kit.reduced() then
		f.Rotation = BADGE.APPEAR_DEG
		return
	end
	local s = scaleChild(f, "Pop")
	s:SetAttribute("gen", (s:GetAttribute("gen") or 0) + 1)
	s.Scale = 0
	f.Rotation = 0
	local tw = Kit.tween(s, { Scale = BADGE.APPEAR_PEAK }, 0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Kit.tween(f, { Rotation = BADGE.APPEAR_DEG }, 0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	tw.Completed:Once(function(st)
		if st == Enum.PlaybackState.Completed and f.Parent then
			Kit.tween(s, { Scale = 1 }, 0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
end
function Kit.badgeStop(f: GuiObject)
	local t = hopTokens[f]
	if not t then
		return
	end
	hopTokens[f] = nil
	stats.hops = math.max(0, stats.hops - 1)
	if t.tween then
		t.tween:Cancel()
		if f.Parent then
			f.Position = t.base
		end
	end
end
function Kit.badgeHop(f: GuiObject)
	-- integration gate 2026-12-02 (UiFun A8): count the hops that are really live. hopTokens is weak-keyed, so a badge dropped without
	-- Destroy (a rebuilt HUD) left stats.hops one too high for good; after six such leaks no badge hopped for the rest of the session.
	local live = 0
	for g in pairs(hopTokens) do
		if g.Parent then
			live += 1
		else
			hopTokens[g] = nil
		end
	end
	stats.hops = live
	if hopTokens[f] or Kit.reduced() or stats.hops >= BADGE.MAX_HOPS then
		return
	end
	local token = {}
	hopTokens[f] = token
	stats.hops += 1
	f.Destroying:Once(function()
		Kit.badgeStop(f)
	end)
	-- every badge starts on the same beat: the next multiple of BEAT on the clock
	task.delay(BADGE.BEAT - (os.clock() % BADGE.BEAT), function()
		if hopTokens[f] ~= token or not f.Parent then
			return
		end
		token.base = f.Position
		token.tween = TweenService:Create(f, TweenInfo.new(BADGE.HOP_T, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, true, BADGE.BEAT - 2 * BADGE.HOP_T), { Position = token.base - UDim2.fromOffset(0, BADGE.HOP_PX) })
		stats.started += 1
		token.tween:Play()
	end)
end
function Kit.badgeHopping(f: GuiObject): boolean
	return hopTokens[f] ~= nil
end
function Kit.badgeGoes(f: GuiObject, done: (() -> ())?)
	Kit.badgeStop(f)
	if Kit.reduced() or not f.Parent then
		f:Destroy()
		if done then
			done()
		end
		return
	end
	local s = scaleChild(f, "Pop")
	Kit.tween(s, { Scale = 0 }, BADGE.GOES_T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(BADGE.GOES_T, function()
		f:Destroy()
		if done then
			done()
		end
	end)
end

Kit.onReduced(function(on: boolean)
	if on then
		for f in pairs(hopTokens) do
			Kit.badgeStop(f)
		end
	end
	arbitrate()
end)

-- 2.6 burst / 2.7 fly: pooled (32 squares, 12 flyers made once), never an instance per use
local burstFree, flyFree = {}, {}
local poolsMade = false
local function ensurePools()
	if poolsMade then
		return
	end
	poolsMade = true
	for _ = 1, BURST.POOL do
		local f = Instance.new("Frame")
		f.Name = "BurstSquare"
		f.BorderSizePixel = 0
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.ZIndex = BURST.ZINDEX
		local st = Instance.new("UIStroke")
		st.Color = C.ink
		st.Thickness = 1
		st.Parent = f
		table.insert(burstFree, f)
	end
	for _ = 1, FLY.POOL do
		local f = Instance.new("ImageLabel")
		f.Name = "Flyer"
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 1
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Size = UDim2.fromOffset(FLY.ICON_PX, FLY.ICON_PX)
		f.ScaleType = Enum.ScaleType.Fit
		f.ZIndex = FLY.ZINDEX
		local st = Instance.new("UIStroke")
		st.Name = "Edge"
		st.Color = C.ink
		st.Thickness = 1
		st.Enabled = false
		st.Parent = f
		table.insert(flyFree, f)
	end
	stats.burstPool, stats.flyPool = BURST.POOL, FLY.POOL
end
function Kit.warmPools()
	ensurePools()
end

-- Hard squares fly from `at` (design px in root) out to a ring 0.5 to 1.0 x spread away, +20 px of fall, spinning, shrinking in the last
-- third (0.45 s Quad Out). p: count (number or "small" 8 / "buy" 14 / "big" 24; halved on touch), colors, spread. Reduced: nothing.
function Kit.burst(root: GuiObject, at: Vector2, p)
	if Kit.reduced() or not root or not root.Parent then
		return
	end
	ensurePools()
	p = p or {}
	local n = if type(p.count) == "string" then BURST[string.upper(p.count)] else p.count
	n = n or BURST.BUY
	if not Kit.isMouse() then
		n = math.max(1, math.floor(n * BURST.TOUCH + 0.5))
	end
	local colors = p.colors or { C.white }
	local spread = p.spread or 70
	for i = 1, n do
		local f = table.remove(burstFree)
		if not f then
			break
		end
		local sz = rng:NextInteger(BURST.SIZE_MIN, BURST.SIZE_MAX)
		f.Size = UDim2.fromOffset(sz, sz)
		f.BackgroundColor3 = colors[(i - 1) % #colors + 1]
		f.Rotation = 0
		f.Position = UDim2.fromOffset(at.X, at.Y)
		f.Parent = root
		local ang = rng:NextNumber(0, 2 * math.pi)
		local r = spread * rng:NextNumber(0.5, 1)
		local to = Vector2.new(at.X + math.cos(ang) * r, at.Y + math.sin(ang) * r + BURST.FALL_PX)
		local t = BURST.T
		local move = TweenService:Create(f, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(to.X, to.Y), Rotation = rng:NextInteger(-180, 180) })
		local shrink = TweenService:Create(f, TweenInfo.new(t / 3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, t * 2 / 3), { Size = UDim2.fromOffset(0, 0) })
		stats.started += 2
		stats.burstsLive += 1
		move.Completed:Once(function()
			stats.burstsLive -= 1
			f.Parent = nil
			table.insert(burstFree, f)
		end)
		move:Play()
		shrink:Play()
	end
end

-- Icons (20 px, at most 8) leave `from` (design px in root, jittered 18 px) 0.04 s apart and fly 0.35 s (Quad In) to the centre of `to`;
-- each landing bumps `to`; onLand runs at the first landing. p: icon (Skin key), from, to, count, onLand, noBump. Emits "fly" once.
-- Reduced: no flyers, onLand at once.
function Kit.fly(root: GuiObject, p)
	local to = p.to
	local function landNow()
		if p.onLand then
			p.onLand()
		end
		if to and to.Parent and not p.noBump then
			Kit.bump(to)
		end
	end
	if Kit.reduced() or not root or not root.Parent or not to or not to.Parent then
		landNow()
		return
	end
	ensurePools()
	local count = math.min(p.count or FLY.MAX, FLY.MAX)
	local id = Skin.Icons[p.icon or "cash"]
	local url = (id and id ~= 0) and assetUrl(id) or nil
	Kit.emitSound("fly", p)
	local made, landed = 0, 0
	for i = 1, count do
		local f = table.remove(flyFree)
		if not f then
			break
		end
		made += 1
		local edge = f:FindFirstChild("Edge")
		if url then
			f.Image = url
			f.BackgroundTransparency = 1
			if edge then
				edge.Enabled = false
			end
		else
			f.Image = ""
			f.BackgroundTransparency = 0
			f.BackgroundColor3 = if p.icon == "cash" or p.icon == nil then C.cashGreen else C.white
			if edge then
				edge.Enabled = true
			end
		end
		local function park()
			f.Parent = nil
			table.insert(flyFree, f)
		end
		task.delay((i - 1) * FLY.STEP, function()
			if not (root.Parent and to.Parent) then
				park()
				if landed == 0 then
					landed = 1
					if p.onLand then
						p.onLand()
					end
				end
				return
			end
			local from = p.from or Kit.toDesign(root, to)
			local j = FLY.JITTER_PX
			f.Position = UDim2.fromOffset(from.X + rng:NextNumber(-j, j), from.Y + rng:NextNumber(-j, j))
			f.Parent = root
			local dest = Kit.toDesign(root, to)
			local tw = TweenService:Create(f, TweenInfo.new(FLY.T, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(dest.X, dest.Y) })
			stats.started += 1
			stats.flyersLive += 1
			tw.Completed:Once(function()
				stats.flyersLive -= 1
				park()
				landed += 1
				if not p.noBump and to.Parent then
					Kit.bump(to)
				end
				if landed == 1 and p.onLand then
					p.onLand()
				end
			end)
			tw:Play()
		end)
	end
	if made == 0 then
		landNow()
	end
end

-- ---------------------------------------------------------------- small shared pieces the P2 screens use

-- A text label gets the ink outline (white text on a coloured sticker).
function Kit.outlineLabel(l: TextLabel)
	if not l:FindFirstChild("Outline") then
		local st = Instance.new("UIStroke")
		st.Name = "Outline"
		st.Color = C.ink
		st.Thickness = U.textOutlinePx
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.Parent = l
	end
	return l
end

-- The corner icon: a picture hanging off a panel's corner, tilted, which Kit.openPop drops in last. p: size (72), position, deg (-8), zindex.
function Kit.cornerIcon(parent: Instance?, key: string, p)
	p = p or {}
	local icon = Kit.Icon(parent, key, { name = "CornerIcon", size = p.size or 72, position = p.position or UDim2.fromOffset(-16, -16) })
	icon.ZIndex = p.zindex or 6
	Kit.tilt(icon, p.deg or -8)
	return icon
end

-- A tilted stamp / sticker: a Kit.Tag in a job colour (default cash green) with outlined white text, slammed in with the "stamp" sound.
-- p: text, fill, deg, height, size (text), position, anchor, name, still (no slam).
function Kit.stamp(parent: Instance?, p)
	local tag, label = Kit.Tag(parent, { name = p.name or "Stamp", text = p.text or "", fill = p.fill or C.cashGreen, textColor = C.white, size = p.size or Tokens.type.small, height = p.height or 26, position = p.position, anchor = p.anchor })
	Kit.outlineLabel(label)
	Kit.tilt(tag, p.deg or -8)
	if not p.still then
		Kit.emitSound("stamp", tag)
		Kit.slam(tag)
	end
	return tag, label
end

-- Level pips: square pips 12 px with 3 px between (filled = colour, empty = pipEmpty, 2 px ink outline). set(value, animate) pops the pip
-- that just filled (1.25) and emits "pop". p: max, value, color, position, anchor, name.
function Kit.Pips(parent: Instance?, p)
	local max = p.max or 5
	local frame = Instance.new("Frame")
	frame.Name = p.name or "Pips"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(max * 12 + (max - 1) * 3, 12)
	frame.Position = p.position or UDim2.new()
	frame.AnchorPoint = p.anchor or Vector2.zero
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, 3)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = frame
	frame.Parent = parent
	local pips = {}
	for i = 1, max do
		local pip = Instance.new("Frame")
		pip.Name = "Pip" .. i
		pip.BorderSizePixel = 0
		pip.Size = UDim2.fromOffset(12, 12)
		pip.LayoutOrder = i
		pip.BackgroundColor3 = C.pipEmpty
		local st = Instance.new("UIStroke")
		st.Color = C.ink
		st.Thickness = 2
		st.Parent = pip
		pip.Parent = frame
		pips[i] = pip
	end
	local o = { frame = frame, pips = pips, value = 0 }
	function o.set(value: number, animate: boolean?)
		local prev = o.value
		o.value = value
		for i, pip in ipairs(pips) do
			pip.BackgroundColor3 = if i <= value then (p.color or C.cashGreen) else C.pipEmpty
		end
		if animate and value > prev and pips[value] then
			Kit.popScale(pips[value], 1.25, 0.06, 0.10)
			Kit.emitSound("pop", pips[value])
		end
	end
	o.set(p.value or 0)
	return o
end

-- The saving strip of a not-affordable buy button (A-2 3.2): a 6 px track along the face's bottom edge, fill = cash / price.
-- Returns { track, fill, set(fraction), reached() } (reached: the button turns green with a pop, once, and emits "pop").
function Kit.SaveBar(b, p)
	p = p or {}
	local track = Instance.new("Frame")
	track.Name = "SaveTrack"
	track.BackgroundColor3 = C.pipEmpty
	track.BorderSizePixel = 0
	track.Position = UDim2.new(0, 6, 1, -10)
	track.Size = UDim2.new(1, -12, 0, 6)
	track.ZIndex = 6
	local fill = Instance.new("Frame")
	fill.Name = "SaveFill"
	fill.BackgroundColor3 = p.fill or C.cashGreen
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = 7
	fill.Parent = track
	track.Parent = b.face
	local o = { track = track, fill = fill, value = 0 }
	function o.set(f: number)
		o.value = math.clamp(f, 0, 1)
		fill.Size = UDim2.fromScale(o.value, 1)
		track.Visible = o.value < 1
	end
	function o.reached()
		Kit.popScale(b.root, 1.12, 0.06, 0.12)
		Kit.emitSound("pop", b.face)
	end
	return o
end

-- 2.8 the celebration card: one shared card for every reward moment, in the HUD's top layer, one at a time (a second waits).
-- p = { ribbon, title, big (string, or a number counted up from bigFrom), bigFrom, fmt, bigDur, bigColor, sub, icon | portrait (Skin keys), fill,
--       burst = { colors }, hold (seconds; math.huge = until close()), onClose }. Returns { close }.
local topLayer: GuiObject? = nil
local celebActive: any = nil
local celebQueue: { any } = {}
local startNextCelebrate: () -> ()
function Kit.setTopLayer(f: GuiObject?)
	-- M5 G3: a new (or no) layer drops the cards of the old one: a card whose layer was destroyed never reaches its close
	-- (its timers check card.Parent), so it held the queue for good and no later celebration was drawn (edit-mode checks)
	if f ~= topLayer then
		celebActive = nil
		table.clear(celebQueue)
	end
	topLayer = f
end

-- WCAG contrast of two colours (the 4.5:1 rule the style guide uses for text)
function Kit.contrast(a: Color3, b: Color3): number
	local function lin(c: number): number
		return if c <= 0.03928 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
	end
	local function lum(col: Color3): number
		return 0.2126 * lin(col.R) + 0.7152 * lin(col.G) + 0.0722 * lin(col.B)
	end
	local la, lb = lum(a), lum(b)
	if la < lb then
		la, lb = lb, la
	end
	return (la + 0.05) / (lb + 0.05)
end

local function showCelebrate(h)
	local p, K = h.p, FUN.CELEBRATE
	local layer = topLayer
	if not layer or not layer.Parent then
		h.finish()
		return
	end
	local card = Kit.Panel(layer, { name = "Celebrate", size = UDim2.fromOffset(K.W, K.H), position = UDim2.fromScale(0.5, K.AT_Y), anchor = Vector2.new(0.5, 0.5) })
	card.ZIndex = K.ZINDEX
	h.card = card
	local picFill = p.fill or C.white
	local reveal = p.reveal and not Kit.reduced() -- the "what is it" beat: a grey square shakes, then the picture slams in
	local pic = Kit.Well(card, { name = "Picture", picture = true, fill = if reveal then C.pipEmpty else picFill, size = UDim2.fromOffset(K.PIC, K.PIC), position = UDim2.fromOffset((K.W - K.PIC) / 2, -K.PIC_OVER) })
	pic.ZIndex = 3
	local picKey = p.icon or p.portrait
	if picKey then
		local ic = Kit.Portrait(pic, picKey, { name = "Pic", size = 96, position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), fill = picFill })
		ic.ZIndex = 4
		ic.Visible = not reveal
		h.pic = ic
	end
	if p.ribbon then
		local tag, label = Kit.Tag(card, { name = "Ribbon", text = string.upper(p.ribbon), fill = C.plateBlue, textColor = C.white, size = Tokens.type.small, height = K.RIBBON_H, position = UDim2.fromOffset((K.W - K.PIC) / 2 - 8, -K.PIC_OVER - 8) })
		Kit.outlineLabel(label)
		tag.ZIndex = 6
		for _, d in ipairs(tag:GetDescendants()) do
			if d:IsA("GuiObject") then
				d.ZIndex = 7
			end
		end
		Kit.tilt(tag, -6)
	end
	local title = Kit.Text(card, { name = "Title", text = p.title or "", size = Tokens.type.title, position = UDim2.fromOffset(8, K.PIC - K.PIC_OVER + 8), sizeU = UDim2.new(1, -16, 0, Kit.textSize(Tokens.type.title) + 6) })
	title.ZIndex = 3
	title.TextTruncate = Enum.TextTruncate.AtEnd
	Kit.strongStroke(title)
	local bigH = Kit.textSize(FUN.TYPE.hero) + 8
	local subH = (p.sub and (Kit.textSize(Tokens.type.small) + 6)) or 0
	local wellH = bigH + subH + 4
	local wellY = K.PIC - K.PIC_OVER + 8 + Kit.textSize(Tokens.type.title) + 6 + 6
	-- M6 TXT (TEAM CALL M6-TXT-1): the number and its line are just text, so there is no well behind them: the number keeps its own colour
	-- (the meaning it carries) with the kit's ink outline, which reads on any card colour; the line under it is white with the same outline
	local bigColor = p.bigColor or C.white
	local well = Kit.Well(card, { name = "BigWell", bare = true, size = UDim2.fromOffset(K.WELL_W, wellH), position = UDim2.fromOffset((K.W - K.WELL_W) / 2, wellY) })
	well.ZIndex = 3
	local big = Kit.Text(well, { name = "Big", text = "", size = FUN.TYPE.hero, color = bigColor, sizeU = UDim2.new(1, 0, 0, bigH) })
	big.ZIndex = 4
	if p.sub then
		local sub = Kit.Text(well, { name = "Sub", text = p.sub, size = Tokens.type.small, color = C.white, position = UDim2.fromOffset(0, bigH), sizeU = UDim2.new(1, 0, 0, subH) })
		sub.ZIndex = 4
	end
	card.Size = UDim2.fromOffset(K.W, math.max(K.H, wellY + wellH + 14))
	local numeric = type(p.big) == "number"
	local fmt = p.fmt
	if numeric then
		fmt = fmt or defaultFmt
		big.Text = fmt(if Kit.reduced() then p.big else (p.bigFrom or 0))
	else
		big.Text = tostring(p.big or "")
	end
	-- tap anywhere on the card after 0.6 s closes it
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = 20
	tap.Parent = card
	local shownAt = os.clock()
	tap.Activated:Connect(function()
		if os.clock() - shownAt >= K.TAP_AFTER then
			h.close()
		end
	end)
	Kit.emitSound("celebrate", card)
	Kit.openPop(card, {})
	local function at(t: number, fn: () -> ())
		task.delay(t, function()
			if h.card == card and card.Parent then
				fn()
			end
		end)
	end
	local t0 = 0
	if reveal then
		t0 = 0.6
		at(0.3, function()
			Kit.shake(pic, 4, 2)
		end)
		at(t0, function()
			pic.BackgroundColor3 = picFill
			if h.pic then
				h.pic.Visible = true
			end
			Kit.emitSound("reveal", pic)
		end)
	end
	at(t0 + 0.08, function()
		Kit.slam(pic)
	end)
	at(t0 + 0.14, function()
		local c = p.burst and p.burst.colors or { C.white }
		Kit.burst(layer, Kit.toDesign(layer, pic), { count = "big", colors = c, spread = 100 })
	end)
	if numeric and not Kit.reduced() then
		at(t0 + 0.2, function()
			Kit.countTo(big, p.bigFrom or 0, p.big, { dur = p.bigDur or 0.5, tick = true, fmt = fmt })
		end)
	end
	local hold = (p.hold or K.HOLD) + t0
	if hold < math.huge then
		at(hold, function()
			h.close()
		end)
	end
end

startNextCelebrate = function()
	if celebActive then
		return
	end
	local nextH = table.remove(celebQueue, 1)
	if not nextH then
		return
	end
	celebActive = nextH
	showCelebrate(nextH)
end

function Kit.celebrate(p)
	local h = { p = p, closed = false }
	function h.finish()
		if celebActive == h then
			celebActive = nil
		end
		if h.card then
			h.card:Destroy()
			h.card = nil
		end
		if p.onClose then
			task.spawn(p.onClose)
		end
		startNextCelebrate()
	end
	function h.close()
		if h.closed then
			return
		end
		h.closed = true
		local i = table.find(celebQueue, h)
		if i then
			table.remove(celebQueue, i) -- never shown
			if p.onClose then
				task.spawn(p.onClose)
			end
			return
		end
		local card = h.card
		if not card then
			h.finish()
			return
		end
		-- TUT-FIX-2: the tutorial's T14 card removes its "Tap" (only CLAIM closes it); indexing it threw here, so the card never left and
		-- celebrateActive() stayed true for the session (measured in the live walk: every held screen waited behind it)
		local tap = card:FindFirstChild("Tap")
		if tap then
			tap.Active = false
		end
		Kit.closePop(card, {}, function()
			h.finish()
		end)
	end
	table.insert(celebQueue, h)
	startNextCelebrate()
	return h
end

-- the pooled instances and open celebration cards (for the checks)
function Kit.celebrateActive()
	return celebActive ~= nil
end

-- ---------------------------------------------------------------- input glyphs (docs/controls.md: key letters are controls, not skin names)

local GLYPHS = {
	punch = { keyboard = "F", gamepad = "RT" },
	interact = { keyboard = "E", gamepad = "X" },
	run = { keyboard = "BKSP", gamepad = "B" },
	shop = { keyboard = "B", gamepad = "UP" },
	rebirth = { keyboard = "N", gamepad = "RIGHT" },
	settings = { keyboard = "M", gamepad = "LEFT" },
	sell = { gamepad = "DOWN" }, -- keyboard: a click
	close = { keyboard = nil, gamepad = "B" }, -- keyboard: click the X (or the key that opened it)
	menu = { gamepad = "LB" }, -- REL-CONSOLE: gamepad L1 puts the selection on the HUD slots (docs/controls.md)
	drop = { keyboard = "G", gamepad = "Y" },
}

-- "keyboard" | "gamepad" | "touch": the input in use (Controllers/Input.kind, which honours the ForceInput test hook).
function Kit.glyphKind(): string
	local ok, Input = pcall(function()
		return require(script.Parent.Parent.Controllers.Input)
	end)
	if ok and Input and Input.kind then
		return Input.kind()
	end
	if UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
		return "gamepad"
	end
	return if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keyboard"
end

-- The letters for an action on an input; nil on touch (the plate itself is the control) and where the action has no key there.
function Kit.glyphLabel(action: string, kind: string?): string?
	local row = GLYPHS[action]
	if not row then
		return nil
	end
	return row[kind or Kit.glyphKind()]
end

-- The ink plate with the letters, at least glyphPlatePx square and wider for a longer word. Returns plate, label, or nil when there is no glyph.
-- p: name, position, anchor, size (text, default Tokens.type.button)
function Kit.Glyph(parent: Instance?, action: string, kind: string?, p)
	p = p or {}
	local letters = Kit.glyphLabel(action, kind)
	if not letters then
		return nil, nil
	end
	local plate = Kit.Plate(parent, { name = p.name or "Glyph", fill = C.ink, size = UDim2.fromOffset(U.glyphPlatePx, U.glyphPlatePx), position = p.position, anchor = p.anchor, outline = U.wellOutlinePx, textWell = true })
	local label = Kit.Text(plate, { name = "Letter", text = letters, size = p.size or Tokens.type.small })
	label.ZIndex = plate.ZIndex + 1
	if #letters > 2 then
		plate.AutomaticSize = Enum.AutomaticSize.X
		plate.Size = UDim2.fromOffset(0, U.glyphPlatePx)
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Size = UDim2.fromOffset(0, U.glyphPlatePx)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 6)
		pad.PaddingRight = UDim.new(0, 6)
		pad.Parent = plate
	end
	return plate, label
end


-- ---------------------------------------------------------------- gamepad selection (REL-CONSOLE, 2026-12-01: Console turned on)
-- One place for what a console player needs from every screen (docs/controls.md "Move in a menu and choose" / "Close a menu"):
--   Kit.padActive()              the input in use is a gamepad (Input.kind, so a PC pad and Studio's emulator count, not only a console)
--   Kit.selectionImage()         the selection look: an arrowYellow ring (U.padRingPx) between two ink lines, readable on white and on ink;
--                                set as PlayerGui.SelectionImageObject by Kit.startPad, so every selectable object uses it
--   Kit.padFirst(container)      the first drawn, selectable button in a container, top to bottom then left to right (the default selection)
--   Kit.padSelect(obj)           selects obj when a gamepad is in use (no highlight is forced on mouse or touch players)
--   Kit.padClear(container?)     clears the selection when it is inside container (nil = any): a closed screen gives the D-pad back
--   Kit.startPad(playerGui)      once, on the client: the selection look, scroll-follow (a ScrollingFrame scrolls the selected row into view)
--                                and the restore after a Robux prompt or Roblox's menu closes (the selection the game had comes back)
local padState = { started = false, last = nil :: GuiObject?, conns = {} }
Kit._pad = padState

function Kit.padActive(): boolean
	return Kit.glyphKind() == "gamepad"
end

local selTemplate: Frame? = nil
function Kit.selectionImage(): Frame
	if selTemplate then
		return selTemplate
	end
	local ring = U.padRingPx or 4
	local function layer(name: string, grow: number, color: Color3, thick: number, parent: Instance?): Frame
		local f = Instance.new("Frame")
		f.Name = name
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Size = UDim2.new(1, grow * 2, 1, grow * 2)
		f.Position = UDim2.fromOffset(-grow, -grow)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, U.radiusPx + grow)
		c.Parent = f
		local st = Instance.new("UIStroke")
		st.Color = color
		st.Thickness = thick
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = f
		f.Parent = parent
		return f
	end
	local root = layer("PadSelection", 2, C.ink, 2, nil)
	layer("Ring", 2 + ring / 2, C.arrowYellow, ring, root)
	layer("Outer", 4 + ring, C.ink, 2, root)
	root:SetAttribute("PadSelection", true)
	selTemplate = root
	return root
end

local function drawnIn(o: Instance): boolean
	local c = o
	while c do
		if c:IsA("GuiObject") and not c.Visible then
			return false
		end
		if c:IsA("LayerCollector") then
			return not c:IsA("ScreenGui") or (c :: ScreenGui).Enabled
		end
		c = c.Parent
	end
	return false
end
Kit.padDrawn = drawnIn

-- A pressable stop for the gamepad: a selectable, drawn GuiButton with a size (Hit areas and dims are not selectable, Kit.Button / Hud.modal).
function Kit.padStop(o: Instance): boolean
	return o:IsA("GuiButton") and (o :: GuiButton).Selectable and (o :: GuiButton).AbsoluteSize.X > 1 and (o :: GuiButton).AbsoluteSize.Y > 1 and drawnIn(o)
end

function Kit.padFirst(container: Instance?, skip: Instance?): GuiObject?
	if not container then
		return nil
	end
	local best, bx, by = nil, math.huge, math.huge
	for _, d in ipairs(container:GetDescendants()) do
		if Kit.padStop(d) and not (skip and (d == skip or d:IsDescendantOf(skip))) then
			local p = (d :: GuiObject).AbsolutePosition
			local y = math.floor(p.Y / 8) -- same row within 8 px: leftmost first
			if y < by or (y == by and p.X < bx) then
				best, bx, by = d, p.X, y
			end
		end
	end
	return best
end

function Kit.padSelect(obj: GuiObject?): boolean
	if not obj or not Kit.padActive() then
		return false
	end
	local ok = pcall(function()
		GuiService.SelectedObject = obj
	end)
	return ok and GuiService.SelectedObject == obj
end

function Kit.padClear(container: Instance?)
	local sel = GuiService.SelectedObject
	if sel and (container == nil or sel:IsDescendantOf(container)) then
		pcall(function()
			GuiService.SelectedObject = nil
		end)
	end
	local last = padState.last
	if last and (container == nil or last:IsDescendantOf(container)) then
		padState.last = nil
	end
end

-- Scroll-follow: the selected object, inside a ScrollingFrame, is scrolled into view with a margin (the kit's gap). CanvasPosition's units
-- against screen px are measured, not assumed (the HUD's UIScale sits above the frame): one step at the scale, then up to two corrections
-- from how far the row really moved (measured in play: one step at the scale alone left the last shop row 15 px under the edge).
local function scrollNeed(obj: GuiObject, sf: ScrollingFrame, s: number): number
	local margin = U.gap * s
	local top = obj.AbsolutePosition.Y - sf.AbsolutePosition.Y
	local bottom = top + obj.AbsoluteSize.Y + U.lipPx * s
	local win = sf.AbsoluteWindowSize.Y
	if top < margin then
		return top - margin
	elseif bottom > win - margin then
		return math.min(bottom - (win - margin), top - margin)
	end
	return 0
end
function Kit.padFollow(obj: GuiObject?)
	if not obj then
		return
	end
	local c = obj.Parent
	while c and not c:IsA("LayerCollector") do
		if c:IsA("ScrollingFrame") then
			local sf = c :: ScrollingFrame
			local s = math.max(state.scale, 0.01)
			local k = s -- screen px per canvas unit (first guess)
			for _ = 1, 3 do
				local dy = scrollNeed(obj, sf, s)
				if math.abs(dy) <= 0.5 or not obj.Parent then
					break
				end
				local y0, c0 = obj.AbsolutePosition.Y, sf.CanvasPosition.Y
				local want = math.max(0, c0 + dy / k) -- the frame itself keeps CanvasPosition inside its canvas
				sf.CanvasPosition = Vector2.new(sf.CanvasPosition.X, want)
				game:GetService("RunService").Heartbeat:Wait()
				local moved = y0 - obj.AbsolutePosition.Y
				local units = sf.CanvasPosition.Y - c0
				if math.abs(moved) <= 0.5 or math.abs(units) < 0.01 then
					break -- nothing moved: the end of the canvas
				end
				k = math.abs(moved / units)
			end
		end
		c = c.Parent
	end
end

-- After a Robux prompt or Roblox's own menu: the selection the game had comes back (only if nothing took its place and it still shows).
function Kit.padRestore(): boolean
	local last = padState.last
	if not Kit.padActive() or GuiService.SelectedObject ~= nil or not last or not last.Parent or not Kit.padStop(last) then
		return false
	end
	return Kit.padSelect(last)
end

function Kit.startPad(playerGui: Instance?)
	if padState.started then
		return
	end
	padState.started = true
	if playerGui and playerGui:IsA("PlayerGui") then
		pcall(function()
			(playerGui :: PlayerGui).SelectionImageObject = Kit.selectionImage()
		end)
	end
	table.insert(padState.conns, GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		local sel = GuiService.SelectedObject
		if sel then
			if playerGui and sel:IsDescendantOf(playerGui) then
				padState.last = sel
			end
			task.defer(Kit.padFollow, sel)
		end
	end))
	local function later()
		task.delay(0.15, Kit.padRestore)
	end
	local okM, MarketplaceService = pcall(game.GetService, game, "MarketplaceService")
	if okM and MarketplaceService then
		for _, ev in ipairs({ "PromptGamePassPurchaseFinished", "PromptProductPurchaseFinished", "PromptPurchaseFinished", "PromptBundlePurchaseFinished" }) do
			pcall(function()
				table.insert(padState.conns, (MarketplaceService :: any)[ev]:Connect(later))
			end)
		end
	end
	pcall(function()
		table.insert(padState.conns, GuiService.MenuClosed:Connect(later))
	end)
end

-- Stud-tile audit (M3-31; manager 2026-11-26: every panel, tile, button and timer carries the stud tile). Kit.studAudit(root, strict?).
-- Walks drawn descendants of root: a Frame or
-- button with an ink UIStroke (a Kit surface) and no "Studs" child is flat, unless it is one of the kit's smooth parts (wells, rows, chips, tags,
-- glyph plates, badges, bar tracks, portraits, icon stand-ins, lips, hit areas). Returns { checked, studded, flat = { full names } }.
local SMOOTH = { "^Lip$", "^Hit$", "^TopLine$", "^Well", "^Row", "Chip$", "^Chip", "^Tag$", "^BoughtTag$", "^Glyph", "^Badge", "^Progress", "^PowerBar", "^Portrait$", "^Pic",
	"^Icon", "^CashIcon$", "^Cell", "^Earned$", "^Earns$", "^Note$", "^TextBox$", "^Column", "^Tier", "^Back$", "^Dim$", "Pip", "^Heart", "^Track", "^Fill$", "^Bar",
	-- W3 integration: the same smooth families when the word ends the name (HealthTrack, HoldGlyph), and switches (a toggle and its knob)
	"Track$", "Glyph$", "^Toggle$", "^Knob$", "^Inset$" }
-- strict (W3 integration; the rule ScreensB/C/Up already applied by hand): every Frame / TextButton with an ink UIStroke, 20 px
-- or more both ways, holds a "Studs" child; only the kit's lips, hit areas and dims are exempt (STRICT_SMOOTH).
-- M5 P4: a text well (attribute TextWell, Kit.textWell) is clean on purpose and its inner edge ("Inset") is not a surface: both are
-- exempt, and a text well that DOES carry a stud tile is reported (out.studdedWells): text must never sit on studs.
local STRICT_SMOOTH = { "^Lip$", "^Hit$", "^Dim$", "^Inset$" }
-- TUT-FIX-2: the tutorial's spotlight hole is a CUT-OUT, never a surface: its rim frames ("Rim", "RimInk": an empty frame with a stroke)
-- carry the attribute TutorialHole and are exempt from both audits, and Kit.StudTile refuses them (a stud layer there would cover what
-- the hole must show: the play look's "opaque stud panel" over the bag). out.holes counts the exempted frames.
SMOOTH[#SMOOTH + 1] = "^Rim"
STRICT_SMOOTH[#STRICT_SMOOTH + 1] = "^Rim"
function Kit.isTextWell(d: Instance): boolean
	return d:GetAttribute("TextWell") == true
end
-- Strict also measures (UI look pass): out.weak lists surfaces whose tile is too faint, too small or not covering the face.
-- Thresholds: STUD_MIN_ALPHA 0.45 for every coloured surface (one layer, 0.33, is what the orchestrator saw as "not visible" in play;
-- two layers give 0.55); STUD_MIN_ALPHA_QUIET 0.30 for a quiet well under ink text (the 0.33 level of the M1 proof the manager approved;
-- the 0.20 quiet tile before this pass fails it). Tile on screen at least U.studTileMin.
-- M5 P4: one grid per surface (U.studTileLayers 1): the effective dark L is the art's 33%; the thresholds follow (0.30 both).
Kit.STUD_MIN_ALPHA = 0.30
Kit.STUD_MIN_ALPHA_QUIET = 0.30
-- M5 W5 (art review M2): the label's glyph rectangle on screen (px): TextBounds placed by the alignment inside the label's box less its padding
local function glyphRect(label: TextLabel): { x0: number, y0: number, x1: number, y1: number }
	local sc = state.scale
	-- M5 G5: TextBounds is already in screen px (it scales with the UIScale; measured 113 px at 0.75 and 248 px at 1.648 for one label)
	local b = label.TextBounds
	local pos, size = label.AbsolutePosition, label.AbsoluteSize
	local pad = label:FindFirstChildWhichIsA("UIPadding")
	local pl, pr = pad and pad.PaddingLeft.Offset * sc or 0, pad and pad.PaddingRight.Offset * sc or 0
	local pt, pb = pad and pad.PaddingTop.Offset * sc or 0, pad and pad.PaddingBottom.Offset * sc or 0
	local x0, y0
	if label.TextXAlignment == Enum.TextXAlignment.Left then
		x0 = pos.X + pl
	elseif label.TextXAlignment == Enum.TextXAlignment.Right then
		x0 = pos.X + size.X - pr - b.X
	else
		x0 = pos.X + pl + (size.X - pl - pr - b.X) / 2
	end
	if label.TextYAlignment == Enum.TextYAlignment.Top then
		y0 = pos.Y + pt
	elseif label.TextYAlignment == Enum.TextYAlignment.Bottom then
		y0 = pos.Y + size.Y - pb - b.Y
	else
		y0 = pos.Y + pt + (size.Y - pt - pb - b.Y) / 2
	end
	return { x0 = x0, y0 = y0, x1 = x0 + b.X, y1 = y0 + b.Y }
end
Kit.glyphRect = glyphRect

-- The row for the manager's P4 on every surface: every drawn TextLabel with text that sits on a studded surface (clearSurface) must have its
-- glyph rectangle covered by a TextClear patch (same parent, between the tile and the label in ZIndex, drawn, opaque, colour = the surface's
-- fill within 0.02) or wear the fill on its own background (a label in a list layout). Returns
--   checked   the labels on a studded surface
--   bare      { path }   a glyph with a stud tile under it (no patch, patch not covering it, patch under the tile or over the label)
--   layoutSkipped { path }   in a list layout and not auto-sizing in X: needs a hand-built backing
--   patched   the labels covered
-- A rotated ancestor (a tilted card) skips the rectangle test and keeps the rest.
function Kit.studUnderText(root: Instance)
	local out = { checked = 0, patched = 0, bare = {}, layoutSkipped = {} }
	local function drawn(o: Instance): boolean
		local cur = o
		while cur and cur ~= root.Parent do
			if cur:IsA("GuiObject") and not cur.Visible then
				return false
			end
			if cur:IsA("ScreenGui") and not cur.Enabled then
				return false
			end
			cur = cur.Parent
		end
		return true
	end
	local function rotated(o: Instance): boolean
		local cur = o
		while cur and cur ~= root.Parent do
			if cur:IsA("GuiObject") and cur.Rotation ~= 0 then
				return true
			end
			cur = cur.Parent
		end
		return false
	end
	if CLEAR_OFF then
		-- REL-UI-1 (the manager, 2026-11-30: "let's remove the background color from text boxes. let it be transparent"): the rule is turned
		-- round. Every drawn label whose ground is a studded surface must stand STRAIGHT on it: no TextClear patch beside it, no fill of its
		-- own, no filled frame between it and the studs (clearSurface stops at the first filled frame, so a label it reaches has none), and
		-- it must read: the kit's ink outline (enabled, ink, >= 1 px) with words >= 4.5:1 against that ink, or, words without an outline
		-- (ink words on a light button face), >= 4.5:1 against the face darkened by its stud tile (UiLook S5's worst pixel).
		-- Keys kept for the callers: bare = the labels that break it ("covered" or "unreadable"), patched = the labels that pass.
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("TextLabel") and d.Text ~= "" and drawn(d) then
				local surf, studs = clearSurface(d)
				if surf and studs and studs.Visible then
					out.checked += 1
					local why = nil
					local sib = d.Parent and d.Parent:FindFirstChild("TextClear")
					if sib and sib:IsA("GuiObject") and sib.Visible and sib.BackgroundTransparency < 0.9 then
						why = "a TextClear patch behind it"
					elseif d.BackgroundTransparency < 0.9 then
						why = "its own fill"
					else
						local ol = d:FindFirstChild("Outline")
						if ol and ol:IsA("UIStroke") and ol.Enabled and ol.Thickness >= 1 and Kit.contrastless(ol.Color, C.ink) then
							if Kit.contrast(d.TextColor3, C.ink) < 4.5 then
								why = ("words %.1f:1 against the ink outline"):format(Kit.contrast(d.TextColor3, C.ink))
							end
						else
							local worst = surf.BackgroundColor3:Lerp(C.ink, Kit.studAlpha(studs))
							if Kit.contrast(d.TextColor3, worst) < 4.5 then
								why = ("no outline and %.1f:1 on the studded ground"):format(Kit.contrast(d.TextColor3, worst))
							end
						end
					end
					if why then
						table.insert(out.bare, d:GetFullName() .. " (" .. why .. ")")
					else
						out.patched += 1
					end
				end
			end
		end
		return out
	end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" and d:GetAttribute("NoClear") ~= true and drawn(d) then
			local surf, studs = clearSurface(d)
			if surf and studs and studs.Visible then
				out.checked += 1
				local ok = false
				if d:GetAttribute("SelfClear") == true then
					ok = d.BackgroundTransparency < 0.1 and Kit.contrastless(d.BackgroundColor3, surf.BackgroundColor3)
				else
					local patch = clears[d]
					if patch and patch.Parent and patch.Visible and patch.BackgroundTransparency < 0.1 and Kit.contrastless(patch.BackgroundColor3, surf.BackgroundColor3) then
						ok = true
						if patch.Parent == studs.Parent then
							ok = patch.ZIndex > studs.ZIndex and patch.ZIndex < d.ZIndex
						else
							ok = patch.ZIndex < d.ZIndex
						end
						if ok and not rotated(d) and d.TextBounds.X >= 1 then
							local g = glyphRect(d)
							local pa, ps = patch.AbsolutePosition, patch.AbsoluteSize
							ok = g.x0 >= pa.X - 1.5 and g.y0 >= pa.Y - 1.5 and g.x1 <= pa.X + ps.X + 1.5 and g.y1 <= pa.Y + ps.Y + 1.5
						end
					elseif inLayout(d) then
						table.insert(out.layoutSkipped, d:GetFullName())
						continue
					end
				end
				if ok then
					out.patched += 1
				else
					table.insert(out.bare, d:GetFullName())
				end
			end
		end
	end
	return out
end

-- two colours within 0.02 in every channel (the patch is the surface's own fill)
function Kit.contrastless(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) < 0.02 and math.abs(a.G - b.G) < 0.02 and math.abs(a.B - b.B) < 0.02
end

function Kit.studAudit(root: Instance, strict: boolean?)
	local out = { checked = 0, studded = 0, flat = {}, weak = {}, minAlpha = nil, minTilePx = nil, wells = 0, studdedWells = {}, stacked = {} }
	if strict then
		local u = Kit.studUnderText(root)
		out.underChecked, out.underText, out.layoutSkipped, out.underPatched = u.checked, u.bare, u.layoutSkipped, u.patched
	end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("ImageLabel") and string.match(d.Name, "^Studs%d$") then
			table.insert(out.stacked, d:GetFullName()) -- a second grid stacked on a surface
		end
		if d:GetAttribute("TutorialHole") == true then
			out.holes = (out.holes or 0) + 1 -- TUT-FIX-2: the spotlight hole is exempt (a cut-out, not a surface)
			continue
		end
		if Kit.isTextWell(d) then
			out.wells += 1
			if d:FindFirstChild("Studs") then
				table.insert(out.studdedWells, d:GetFullName())
			end
			continue
		end
		local kindOk = if strict then (d:IsA("Frame") or d:IsA("TextButton")) else (d:IsA("GuiObject") and not d:IsA("ImageLabel"))
		if kindOk and d:FindFirstChildWhichIsA("UIStroke") and d.AbsoluteSize.X >= 20 and d.AbsoluteSize.Y >= 20 then
			local smooth = false
			for _, pat in ipairs(if strict then STRICT_SMOOTH else SMOOTH) do
				if string.find(d.Name, pat) then
					smooth = true
					break
				end
			end
			-- a surface inside a smooth part (text label with an outline stroke) is not a surface
			if not smooth and not d:IsA("TextLabel") and not d:IsA("ScrollingFrame") then
				out.checked += 1
				local st = d:FindFirstChild("Studs")
				if st then
					out.studded += 1
					if strict and st:IsA("ImageLabel") then
						-- UI look pass: the tile must be SEEN, not only present (effective dark-L alpha, tile size on screen, covers the face)
						local a = Kit.studAlpha(st)
						local quiet = st:GetAttribute("Quiet") == true
						local need = if quiet then Kit.STUD_MIN_ALPHA_QUIET else Kit.STUD_MIN_ALPHA
						out.minAlpha = math.min(out.minAlpha or 1, a)
						local tilePx = st.TileSize.X.Offset * state.scale
						out.minTilePx = math.min(out.minTilePx or math.huge, tilePx)
						local covers = st.Visible and st.AbsoluteSize.X >= d.AbsoluteSize.X - 1 and st.AbsoluteSize.Y >= d.AbsoluteSize.Y - 1
						-- a surface smaller than one tile shows part of a stud; its size is not judged, its alpha is
						local small = d.AbsoluteSize.X < U.studTileMin or d.AbsoluteSize.Y < U.studTileMin
						if a < need - 1e-6 or (tilePx < U.studTileMin - 0.5 and not small) or not covers then
							table.insert(out.weak, ("%s alpha %.2f (need %.2f) tile %.1f px%s"):format(d:GetFullName(), a, need, tilePx, covers and "" or " NOT COVERING"))
						end
					end
				else
					table.insert(out.flat, d:GetFullName())
				end
			end
		end
	end
	return out
end

-- ---------------------------------------------------------------- text fit (M5 P4: "no string may be cut")

-- Kit.textAudit(root) YIELDS (TextService:GetTextBoundsAsync, the vault's rule: TextBounds is stale and measures truncated text).
-- Walks every drawn TextLabel / TextButton with text under root and returns
--   cut      { name, text, need = Vector2, have = Vector2 }  the string needs more room than its box (design px, 1 px slack) on an axis
--            the label does not auto-size on. Wrapped text is measured at the box's width; a single line at unlimited width.
--   hidden   { name, view, canvas }  a text box's own scroll ("Scroll", Hud.textBox) whose text runs past its view: the reader can't
--            see it is cut (the Rebirth columns of the 2026-11-28 playtest). Screen lists ("List") and the modal body scroll are fine.
--   onStuds  { name }  body-face text whose nearest surface carries a stud tile (it must sit in a text well)
--   checked  the count measured
function Kit.textAudit(root: Instance)
	local out = { cut = {}, hidden = {}, onStuds = {}, checked = 0 }
	local function shown(o: Instance): boolean
		local cur = o
		while cur and cur ~= root.Parent do
			if cur:IsA("GuiObject") and not cur.Visible then
				return false
			end
			if cur:IsA("ScreenGui") and not cur.Enabled then
				return false
			end
			cur = cur.Parent
		end
		return true
	end
	local sc = state.scale
	for _, d in ipairs(root:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and shown(d) and d.AbsoluteSize.X > 0 then
			out.checked += 1
			local pad = d:FindFirstChildWhichIsA("UIPadding")
			local padX = pad and (pad.PaddingLeft.Offset + pad.PaddingRight.Offset) or 0
			local padY = pad and (pad.PaddingTop.Offset + pad.PaddingBottom.Offset) or 0
			local haveW = d.AbsoluteSize.X / sc - padX
			local haveH = d.AbsoluteSize.Y / sc - padY
			local params = Instance.new("GetTextBoundsParams")
			params.Text = d.Text
			params.Font = d.FontFace
			params.Size = d.TextSize
			params.RichText = d.RichText
			params.Width = if d.TextWrapped then math.max(1, haveW) else 100000
			local ok, need = pcall(function()
				return TextService:GetTextBoundsAsync(params)
			end)
			if ok and typeof(need) == "Vector2" then
				local auto = d.AutomaticSize
				local autoX = auto == Enum.AutomaticSize.X or auto == Enum.AutomaticSize.XY
				local autoY = auto == Enum.AutomaticSize.Y or auto == Enum.AutomaticSize.XY
				local overX = not autoX and need.X > haveW + 1
				local overY = not autoY and need.Y > haveH + 1
				if overX or overY then
					table.insert(out.cut, { name = d:GetFullName(), text = d.Text, need = need, have = Vector2.new(haveW, haveH) })
				end
			end
			-- body text on studs: the nearest ancestor that is a surface (has a UIStroke outline or a Studs tile)
			if d.FontFace == Kit.fontBody then
				local cur = d.Parent
				while cur and cur ~= root and cur:IsA("GuiObject") do
					if Kit.isTextWell(cur) then
						break
					end
					if cur:FindFirstChild("Studs") then
						table.insert(out.onStuds, d:GetFullName())
						break
					end
					cur = cur.Parent
				end
			end
		elseif d:IsA("ScrollingFrame") and d.Name == "Scroll" and d.Parent and (Kit.isTextWell(d.Parent) or Kit.isTextBare(d.Parent)) and shown(d) then
			local view = d.AbsoluteWindowSize.Y
			local canvas = d.AbsoluteCanvasSize.Y
			if canvas > view + 2 then
				table.insert(out.hidden, { name = d:GetFullName(), view = view, canvas = canvas })
			end
		end
	end
	return out
end

-- ---------------------------------------------------------------- audit (checks; gate G9)

-- Walks root's descendants that are drawn (every ancestor Visible) and returns three lists plus the counts looked at:
--   smallText   { name, px }       a TextLabel/TextButton whose TextSize x the live scale is under 14 px
--   smallTarget { name, w, h }     a pressable thing whose on-screen size, with its Hit area where it has one, is under 44 px either way
--   huss        { name, px }       the Huss button's press area (HussButton's Hit) under 96 px on screen
-- Only checks; changes nothing. Scale is the Kit's live scale (a UIScale under root, as built by Kit.Scale).
function Kit.audit(root: Instance)
	local out = { smallText = {}, smallTarget = {}, huss = {}, texts = 0, targets = 0 }
	local function shown(o: Instance): boolean
		local cur = o
		while cur and cur ~= root do
			if cur:IsA("GuiObject") and not cur.Visible then
				return false
			end
			if cur:IsA("ScreenGui") and not cur.Enabled then
				return false
			end
			cur = cur.Parent
		end
		return true
	end
	local sc = state.scale
	for _, d in ipairs(root:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and shown(d) then
			out.texts += 1
			local px = d.TextSize * sc
			if px < TEXT_FLOOR_PX - 0.01 then
				table.insert(out.smallText, { name = d:GetFullName(), px = px, text = d.Text })
			end
		elseif d:IsA("GuiButton") and shown(d) and d.AbsoluteSize.X > 0 and not (d.Name == "Hit" and d.Parent and d.Parent:FindFirstChild("Face")) then
			out.targets += 1
			local w, h = d.AbsoluteSize.X, d.AbsoluteSize.Y
			local hit = d.Parent and d.Parent:FindFirstChild("Hit")
			if hit and hit:IsA("GuiObject") then
				w, h = math.max(w, hit.AbsoluteSize.X), math.max(h, hit.AbsoluteSize.Y)
			end
			if w < U.touchMin - 0.5 or h < U.touchMin - 0.5 then
				table.insert(out.smallTarget, { name = d:GetFullName(), w = w, h = h })
			end
			if d.Parent and d.Parent.Name == "HussButton" then
				local px = math.min(d.AbsoluteSize.X, d.AbsoluteSize.Y)
				if px < U.hussButtonMinPx - 0.5 then
					table.insert(out.huss, { name = d:GetFullName(), px = px })
				end
			end
		end
	end
	return out
end

return Kit
