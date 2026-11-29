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
-- Stroke thickness is in design px under the UIScale (assumed to scale with it; checked on screen, and by M1-15).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Skin = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Skin"))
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
	if id == 0 then
		return nil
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

function Kit.tween(obj: Instance, props, t: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Scale pop through a child UIScale named "Pop": 1 -> peak in upT, back to 1 in downT. A new pop cancels the old.
function Kit.popScale(obj: GuiObject, peak: number, upT: number, downT: number)
	local s = obj:FindFirstChild("Pop")
	if not s then
		s = Instance.new("UIScale")
		s.Name = "Pop"
		s.Parent = obj
	end
	local gen = (s:GetAttribute("gen") or 0) + 1
	s:SetAttribute("gen", gen)
	s.Scale = 1
	Kit.tween(s, { Scale = peak }, upT)
	task.delay(upT, function()
		if s.Parent and s:GetAttribute("gen") == gen then
			Kit.tween(s, { Scale = 1 }, downT)
		end
	end)
end

-- Sideways shake: offsets in px, 0.03 s each, then back to base.
function Kit.shake(obj: GuiObject, px: number, times: number)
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

-- ---------------------------------------------------------------- icons

-- Icon by key (Skin.Icons), or a plain square stand-in while the id is 0 or unresolved.
function Kit.Icon(parent: Instance?, key: string, p): GuiObject
	local px = p.size or U.glyphPx
	local id = Skin.Icons[key]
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
	local studs = Kit.StudTile(face, nil, nil, p.quiet or p.ink)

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
		label.TextTransparency = b.spent and U.spentTextAlpha or 0
		local dy = 0
		if b.down and b.enabled and not b.spent then
			dy = U.pressedDropPx
		elseif b.hover and b.enabled then
			dy = -1
		end
		face.Position = UDim2.fromOffset(0, dy)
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
function Kit.Well(parent: Instance?, p): Frame
	p.fill = p.fill or C.white
	p.name = p.name or "Well"
	p.outline = p.outline or U.wellOutlinePx
	p.textWell = true
	return Kit.Plate(parent, p)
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
	local f = Kit.Plate(parent, { name = p.name or "Counter", fill = p.fill or C.panelGrey, size = UDim2.fromOffset(minW, U.counterH), position = p.position, anchor = p.anchor })
	f.AutomaticSize = Enum.AutomaticSize.X
	local min = Instance.new("UISizeConstraint")
	min.MinSize = Vector2.new(minW, U.counterH)
	min.Parent = f
	local value = Kit.Text(f, {
		name = "Value",
		text = p.text or "0",
		size = p.size or Tokens.type.button,
		align = Enum.TextXAlignment.Left,
		position = UDim2.fromOffset(U.counterIconPx - U.counterIconOverlapPx + 6, 0),
		sizeU = UDim2.fromOffset(0, U.counterH),
	})
	value.AutomaticSize = Enum.AutomaticSize.X
	value.ZIndex = 3
	local vpad = Instance.new("UIPadding") -- the right margin lives on the label (UI look pass: no padding on a studded automatic surface)
	vpad.PaddingRight = UDim.new(0, 12)
	vpad.Parent = value
	local icon = Kit.Icon(f, p.iconKey, {
		name = "Icon",
		size = U.counterIconPx,
		position = UDim2.fromOffset(-U.counterIconOverlapPx, (U.counterH - U.counterIconPx) / 2),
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
	local b = Kit.Button(holder, { name = "Button", text = "", fill = p.fill or C.plateBlue, size = UDim2.fromOffset(size, size), position = UDim2.fromOffset((cellW - size) / 2, 0) })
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
function Kit.measure(text: string, designSize: number, width: number, body: boolean?): Vector2
	local font = if body then Enum.Font.MontserratBold else Enum.Font.MontserratBlack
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

-- Rarity tag: the tier's colour and word (Skin.Names.tiers), the six rarities. p: tier (1..6), name, position, anchor
function Kit.RarityTag(parent: Instance?, p)
	local tier = math.clamp(p.tier or 1, 1, 6)
	local text = string.upper(Skin.Names.tiers[tier] or "")
	local ink = tier == 1 or tier == 5 -- the pale colours take ink text, the saturated ones white (the kit's chips)
	return Kit.Chip(parent, { name = p.name or "RarityTag", tier = tier, text = text, textColor = ink and C.ink or C.white, position = p.position, anchor = p.anchor })
end

-- Small badge in Huss red with a count or word ("NEW"), at least badgeMinPx square. p: text, name, position, anchor
function Kit.Badge(parent: Instance?, p)
	local f = Kit.Plate(parent, { name = p.name or "Badge", fill = p.fill or C.hussRed, size = UDim2.fromOffset(U.badgeMinPx, U.badgeMinPx), position = p.position, anchor = p.anchor, outline = U.wellOutlinePx, textWell = true }) -- M5 P4: clean (it holds a character)
	f.AutomaticSize = Enum.AutomaticSize.X
	local min = Instance.new("UISizeConstraint")
	min.MinSize = Vector2.new(U.badgeMinPx, U.badgeMinPx)
	min.Parent = f
	local l = Kit.Text(f, { name = "Text", text = p.text or "", size = Tokens.type.small })
	l.AutomaticSize = Enum.AutomaticSize.X
	l.Size = UDim2.fromOffset(0, U.badgeMinPx)
	local pad = Instance.new("UIPadding") -- on the label (UI look pass: the tile reaches the badge's edges)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 5), UDim.new(0, 5)
	pad.Parent = l
	return f, l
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
	local card = Kit.Plate(parent, { name = p.name or "Card", fill = C.tier[tier], size = p.size or UDim2.fromOffset(w, h), position = p.position })
	local well = Kit.Well(card, { name = "Portrait", fill = Kit.lighten(C.tier[tier], 0.55), size = UDim2.new(1, -16, 0, U.cardPortraitH), position = UDim2.fromOffset(8, 8) })
	local pic = Kit.Icon(well, p.portrait or "", { name = "Pic", size = U.cardPortraitH - 12, position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), standIn = C.white })
	local nm = Kit.Text(card, { name = "Name", text = p.text or "", size = Tokens.type.small, position = UDim2.fromOffset(4, U.cardPortraitH + 14), sizeU = UDim2.new(1, -8, 0, 20) })
	nm.TextTruncate = Enum.TextTruncate.AtEnd
	local tag = Kit.RarityTag(card, { tier = tier, position = UDim2.new(0.5, 0, 1, -8), anchor = Vector2.new(0.5, 1) })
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
-- Returns { frame, bar, label, set(fraction, text?) }.
function Kit.ProgressBar(parent: Instance?, p)
	local back = Kit.Plate(parent, { name = p.name or "Progress", fill = C.pipEmpty, size = p.size or UDim2.new(1, 0, 0, U.progressH), position = p.position, outline = U.wellOutlinePx, textWell = true }) -- M5 P4: text sits on it
	local bar = Instance.new("Frame")
	bar.Name = "Fill"
	bar.BackgroundColor3 = p.fill or C.plateBlue
	bar.BorderSizePixel = 0
	bar.Size = UDim2.fromScale(math.clamp(p.value or 0, 0, 1), 1)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, U.radiusPx)
	c.Parent = bar
	bar.Parent = back
	local label = Kit.Text(back, { name = "Text", text = p.text or "", size = Tokens.type.small })
	label.ZIndex = back.ZIndex + 2
	local o = { frame = back, bar = bar, label = label }
	function o.set(f: number, text: string?)
		bar.Size = UDim2.fromScale(math.clamp(f, 0, 1), 1)
		if text then
			label.Text = text
		end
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
	function o.select(key: string)
		o.selected = key
		paint()
		for _, fn in ipairs(table.clone(o.callbacks)) do
			task.spawn(fn, key)
		end
	end
	function o.onSelect(fn)
		table.insert(o.callbacks, fn)
	end
	for i, t in ipairs(p.tabs) do
		local b = Kit.Button(root, { name = "Tab_" .. t.key, text = t.text, fill = C.white, ink = true, textSize = Tokens.type.name, size = UDim2.new(1 / n, -math.ceil(U.gap * (n - 1) / n), 0, U.tabH) })
		b.root.LayoutOrder = i
		o.buttons[t.key] = b
		b.onActivated(function()
			o.select(t.key)
		end)
	end
	o.selected = p.selected or (p.tabs[1] and p.tabs[1].key)
	paint()
	return o
end

-- Vertical scrolling list: transparent ScrollingFrame, list layout, canvas follows the content. p: name, size, position, gap. Children go in the returned frame.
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
	sf.Parent = parent
	return sf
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
function Kit.studAudit(root: Instance, strict: boolean?)
	local out = { checked = 0, studded = 0, flat = {}, weak = {}, minAlpha = nil, minTilePx = nil, wells = 0, studdedWells = {}, stacked = {} }
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("ImageLabel") and string.match(d.Name, "^Studs%d$") then
			table.insert(out.stacked, d:GetFullName()) -- a second grid stacked on a surface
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
		elseif d:IsA("ScrollingFrame") and d.Name == "Scroll" and d.Parent and Kit.isTextWell(d.Parent) and shown(d) then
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
