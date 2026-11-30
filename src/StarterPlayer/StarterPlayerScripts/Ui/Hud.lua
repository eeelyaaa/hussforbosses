--!nonstrict
-- Ui/Hud: assembles the HUD (m1-hud-ui-and-stud-button.md; ui-kit/phone-hud-base.png) inside one full-screen ScreenGui, one
-- container, one UIScale. The controllers drive the views through the module fields:
--   Hud.huss (HussButton), Hud.counters (Counters), Hud.fight (FightOverlay), Hud.prompts (Prompts)
--   Hud.start()                      builds into the local player's PlayerGui (called once by the client entry script)
--   Hud.build(playerGui, override?)  same, for a given parent; override = { viewport = Vector2, mouse = boolean } for checks
--   Hud.setViewport(vp, mouse)       re-applies the scale rule for a viewport (device checks)
--   Hud.destroy()
-- M2-13 adds the shared screen pieces (every plain screen is built from them; the kit polish is M3):
--   Hud.layer()                      the full-screen frame screens live in (above the HUD)
--   Hud.modal(name, p)               a studded panel with a blue header and an X, over an ink dim. p = { title, width, dismiss = true, stack, noClose }
--       m.open(build, focus?)        build(body, m) draws the content into body and returns its height (design px); opened lazily so sizes
--                                    follow the live scale. m.refresh() rebuilds (coalesced). m.close(). m.isOpen(). m.onClose(fn).
--   Hud.closeTop()                   closes the top modal (gamepad B, the key that opened it)
--   Hud.tile(name, text, order, fn)  a button in the tile row under the counters (hidden during a fight): returns { button, setVisible, bar }
--   Hud.textBox(parent, p)           a white well with scrolling, wrapped text: returns { well, label }
--   Hud.fill(text, values)           "{n}" placeholders
-- M3-31 (M6 UI-0: now TWO vertical columns, see SIDE / RIGHT_ORDER below; U.hudSlotCols is unused): the HUD slots, Kit.IconButton slots (stud square, icon, label), under the counters:
--   shop, upgrades, pets, rebirth, settings, bag (+ sell while carrying). Slot names: Hud.SLOTS. `upgrades` and `pets` are built by Hud itself; the
--   screens register on them:  Hud.onOpen(name, fn)  (fn runs when the slot is pressed; several may register)   Hud.open(name)  (press it from code, gamepad)
--   Hud.badge(name, text?, fill?)  puts a Kit.Badge on a slot (nil clears it; fill = its colour).   Hud.eventSlot()  the reserved top-centre frame (380 x 40 design px) for the M4 event banner:
--   nothing else is drawn there, toasts drop below it while it holds something, and it is nowhere near the Huss button (bottom right).
-- M5-U-1 (A-2 3.1): Hud.modal plays Kit.openPop only on a closed -> open change (a refresh() rebuild appears at rest) and Kit.closePop on close;
-- Hud.badge draws the 22 px "!" badge with Kit.Badge's appear / hop (the shared 3.0 s beat) and takes `still` (Rebirth after its first open);
-- Hud.topLayer() is the frame Kit.celebrate draws in; Hud.start hands the reduced-motion setting to the Kit.
-- Layout (design px, 874 x 402): Power and cash plates top left, to the right of Roblox's own top-bar buttons; the Huss button
-- bottom right beside the jump button (centre 184 px from the right edge and 142 px above the bottom, as the kit draws it).
-- The plates sit below Roblox's real top bar: y = GuiService.TopbarInset.Max.Y + 10 screen px (re-laid out when it changes, M1-25). The jump button's rectangle on screen is 80 px at 22 px from the
-- right and bottom edges (the kit's drawing); clearance is read back in the HUD check.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Skin = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Skin"))
local U, C, TY, N = Skin.Tokens.ui, Skin.Tokens.colors, Skin.Tokens.type, Skin.Names
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
local RunService = game:GetService("RunService") -- M6-G1: the save chip's remote is connected only in a running game
local FUN = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")).UiFun
local HussButton = require(script.Parent.HussButton)
local Counters = require(script.Parent.Counters)
local FightOverlay = require(script.Parent.FightOverlay)
local Prompts = require(script.Parent.Prompts)

local Hud = {}
Hud.huss = HussButton
Hud.counters = Counters
Hud.fight = FightOverlay
Hud.prompts = Prompts

local TOP_GAP_PX = U.safeGapPx -- screen px between the real top bar (GuiService.TopbarInset) and the plates
local SIDE_PAD = 16 -- design px from the left edge (plus the top bar's own left edge, for a notch)
local HUSS_FROM_BOTTOM = 142
local JUMP_PX, JUMP_MARGIN_PX, JUMP_GAP_PX = U.jumpPx, U.jumpMarginPx, U.jumpGapPx -- the kit draws the jump button 80 px across, 22 px from the right edge

Hud.SLOTS = { shop = "shop", upgrades = "upgrades", pets = "pets", rebirth = "rebirth", settings = "settings", bag = "bag", rewards = "rewards", sell = "sell", event = "event" }
local SLOT_ICON = { shop = "shop", upgrades = "upgrade", pets = "pets", rebirth = "rebirth", settings = "settings", bag = "bagPanel", rewards = "rewards", sell = "cash" } -- pets: the dedicated outlined Pets icon (Icons.pets, M5 look review M3; the pale pet_cash portrait read weakly on the white tile)
-- M3 look review F1 (art-director, 2026-11-28): the kit's slots are WHITE stud buttons; the icon carries the colour. Pink is a rarity
-- tier colour and orange means warning or can't-undo (both on the style guide's Never list for buttons), plate blue is for headers and
-- bars. Only the two money slots keep a job colour: gold is Robux (the shop), green spends earned cash (upgrades, sell). White slots
-- take the full 2-layer stud tile (Kit.Button gives the quiet one only to ink text), so the studs stay visible on white.
local SLOT_FILL = { shop = "shopGold", upgrades = "cashGreen", pets = "white", rebirth = "white", settings = "white", bag = "white", rewards = "white", sell = "cashGreen" }
local function slotColour(name: string?): Color3
	if name == "tierMythic" then
		return C.tier[6]
	end
	return (name and C[name]) or C.plateBlue
end
local handlers = {} -- slot name -> { fn }, kept across Hud.build so a screen registers once
-- M5 G9 (Ui/Alerts): listeners kept across Hud.build. modalOpened(name) runs whenever a modal opens; tileAdded(name) when a slot is
-- (re)built, so a badge drawn before its slot existed, or lost in a HUD rebuild, is drawn again.
local modalOpenedFns, tileAddedFns = {}, {}
function Hud.onModalOpened(fn)
	table.insert(modalOpenedFns, fn)
end
function Hud.onTileAdded(fn)
	table.insert(tileAddedFns, fn)
end

local gui, handle = nil, nil
local eventSlot, tilesGrid = nil, nil
local conn, insetConn, sizeConn = nil, nil, nil
local layer, tilesRow = nil, nil
-- M6 UI-0 (N4, the manager: "two columns, one on the left, one on the right, up and down instead of rows"): the slots form TWO vertical
-- columns. `Tiles` (left edge, under the counters) and `TilesR` (right edge, above the jump button); `TilesS` is the Sell slot, a one-cell
-- column just left of TilesR (it shows only while carrying). Tutorial targets are found by name (Tile_<slot>, searched recursively).
local tilesRowR, tilesRowS, gridR, gridS = nil, nil, nil, nil
local saveChip, saveConn, notSaving, saveGen = nil, nil, false, 0 -- M6 UI-1 (save-fix A2): the "NOT SAVING" chip under the counters, shown while Profile.Changed says saving = false
-- M6 UI-1 (contract s3, ContractM6 C10): one source. These are Config.UiScreens.HUD_COLUMNS, no longer Hud's own locals.
local HUDC = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")).UiScreens.HUD_COLUMNS
local SIDE = HUDC.SIDE -- slot name -> "L" | "R" | "S"
local RIGHT_ORDER = HUDC.RIGHT_ORDER -- top to bottom on the right: the daily reward, rebirth, settings
local COL_PAD = HUDC.COL_PAD -- design px between two cells of a column
local RIGHT_PAD = HUDC.RIGHT_PAD -- design px from the right edge (plus a notch / rounded corner)
local LEFT_THUMB_KEEP = HUDC.LEFT_THUMB_KEEP -- the left column stops this share of the thumb zone above the bottom edge (the resting thumb stays free)
local SELL_GAP = HUDC.SELL_GAP -- design px between the Sell column and the right column
local SC_CHIP = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")).UiScreens.SAVE_CHIP
local JUMP_CLEAR = HUDC.JUMP_CLEAR -- design px the right column keeps above the jump button's keep-out rectangle
local tiles = {}
local modalStack = {}
local fightConn = nil
local Clock = nil
local staggerOpen, tileEnterIdx = false, 0 -- M5-U-1: the tiles stagger in once per HUD build (the first 2 s), never on a resize
local topLayer = nil

-- left edge of a phone's notch / rounded corner in screen px (0 when the API or a notch is absent)
local function deviceLeftPx(): number
	local ok, r = pcall(function()
		return GuiService:GetSafeZoneOffsets()
	end)
	if ok and typeof(r) == "Rect" then
		return math.max(0, r.Min.X)
	end
	return 0
end

-- right edge of a phone's notch / rounded corner in screen px (0 when the API or a notch is absent)
local function deviceRightPx(): number
	local ok, r = pcall(function()
		return GuiService:GetSafeZoneOffsets()
	end)
	if ok and typeof(r) == "Rect" then
		return math.max(0, r.Max.X)
	end
	return 0
end

-- slot face size (design px): the 44 px touch floor, or more where 44 screen px needs it (also read by Hud.sizeTiles)
local function facePx(): number
	return math.min(64, math.max(U.touchMin, Kit.minDesign(U.touchMin)))
end

local placing, placeDirty = false, false
local placeNow

local function place()
	-- reparenting a slot changes sizes, which fire place again: run one at a time and re-run once if something asked meanwhile
	if placing then
		placeDirty = true
		return
	end
	placing = true
	local n = 0
	repeat
		placeDirty = false
		n += 1
		placeNow()
	until not placeDirty or n >= 3
	placing = false
end

function placeNow()
	if not handle then
		return
	end
	local s = Kit.scale()
	-- the plates sit BELOW Roblox's top bar (the bar's rect is GuiService.TopbarInset, screen px; the HUD ignores the GuiInset)
	local inset = GuiService.TopbarInset
	local c = Counters.instance()
	local cx = SIDE_PAD + math.ceil(deviceLeftPx() / s)
	local cy = math.ceil((inset.Max.Y + TOP_GAP_PX) / s)
	if c then
		c.Position = UDim2.fromOffset(cx, cy)
	end
	-- fight overlay: Run directly under the counter plates (kit: top left under the first row), fight plate under the bar
	local cw = c and (c.AbsoluteSize.X / s) or 0
	FightOverlay.place(cx, cy + Counters.height() + 4 + 8, math.ceil((inset.Max.Y + 8) / s), cx + cw + 8, handle.root.AbsoluteSize.X / s)
	if tilesRow and gridR then
		-- M6 UI-0: the two columns. Cell step = one cell + the pad. The left column starts under the counters and stops above the
		-- resting thumb; the right column stops above the jump button's keep-out rectangle (Kit.keepOut). A column that would be
		-- taller than its room wraps into a second column toward the centre, so nothing is ever cut or hidden.
		-- M6 UI-FIX-1 (G1 FAIL 1, TEAM CALL UIFIX1-1): where the Huss button's holder (its ring starts 216 across) reaches under the
		-- right column, the column never overlaps it: cells as narrow as their labels (beside the holder) when that fits, else only
		-- what fits above it; a slot that has no room moves to the end of the LEFT column (attribute Overflow on its holder).
		local rootW, rootH = handle.root.AbsoluteSize.X / s, handle.root.AbsoluteSize.Y / s
		local ko = Kit.keepOut(Vector2.new(rootW, rootH))
		local px = facePx()
		local cellH = tilesGrid.CellSize.Y.Offset
		local step = cellH + COL_PAD
		local natCell = tilesGrid.CellSize.X.Offset
		local leftTop = cy + Counters.height() + 12
		if saveChip then
			-- the chip sits in the 12 px gap's place under the counters; the left column steps down past it while it shows
			saveChip.Position = UDim2.fromOffset(cx, cy + Counters.height() + SC_CHIP.GAP)
			saveChip.Visible = notSaving and not Hud.fightShowing() -- the fight plate takes this spot
			if saveChip.Visible then
				leftTop += saveChip.AbsoluteSize.Y / s + SC_CHIP.GAP
			end
		end
		local rightTop = cy
		local rx = rootW - RIGHT_PAD - math.ceil(deviceRightPx() / s)
		-- the Huss button's holder rect (design px)
		local hb, hd = HussButton.instance(), HussButton.diameter()
		local hussTop, hussL, hussR = math.huge, math.huge, -math.huge
		if hb and hd then
			local D = hb.Size.X.Offset
			local fromRight = (JUMP_MARGIN_PX + JUMP_PX + JUMP_GAP_PX + (hd / 2 + U.bandThickPx) * s) / s
			hussTop, hussR = rootH - HUSS_FROM_BOTTOM - D / 2, rootW - fromRight + D / 2
			hussL = hussR - D
		end
		-- the wanted right-column slots, top to bottom, and the widest label among them
		local rt, needR = {}, px
		for name, t in pairs(tiles) do
			if SIDE[name] == "R" and t.wanted then
				table.insert(rt, { name = name, t = t })
				local bx = t.label and t.label.TextBounds.X or 0
				if bx > 0 then
					needR = math.max(needR, math.ceil(bx / s) + 4)
				end
			end
		end
		table.sort(rt, function(a, b)
			return (RIGHT_ORDER[a.name] or 9) < (RIGHT_ORDER[b.name] or 9)
		end)
		local jumpRoom = ko.jump.y0 - JUMP_CLEAR - rightTop
		local aboveCap = math.floor((hussTop - JUMP_CLEAR - rightTop + COL_PAD) / step)
		local reaches = hussR > rx - natCell
		local cellR, keep, wrap = natCell, #rt, true
		local rightLimit = ko.jump.y0 - JUMP_CLEAR
		if reaches and aboveCap < #rt then
			if needR <= rx - hussR then
				-- beside the holder: narrow cells, no wrap (a second column would run into the holder)
				cellR, wrap = needR, false
				keep = math.min(#rt, math.max(0, math.floor((jumpRoom + COL_PAD) / step)))
			else
				-- above the holder only
				rightLimit, wrap = hussTop - JUMP_CLEAR, false
				keep = math.max(0, aboveCap)
			end
		elseif reaches then
			rightLimit = hussTop - JUMP_CLEAR -- the whole column fits above the holder (tablet, desktop)
		end
		-- cell width of the right column
		if gridR.CellSize.X.Offset ~= cellR then
			gridR.CellSize = UDim2.fromOffset(cellR, cellH)
		end
		-- slots with no room go to the end of the left column; the others are home
		local moved = false
		for i, e in ipairs(rt) do
			local home = if i <= keep then tilesRowR else tilesRow
			local order = if home == tilesRowR then (RIGHT_ORDER[e.name] or 9) else 100 + (RIGHT_ORDER[e.name] or 9)
			if e.t.holder.Parent ~= home then
				e.t.holder.Parent = home
				moved = true
			end
			if e.t.holder.LayoutOrder ~= order then
				e.t.holder.LayoutOrder = order
			end
			e.t.holder:SetAttribute("Overflow", if home == tilesRow then true else nil)
			local w = if home == tilesRowR then cellR else natCell -- a slot in the left column takes that column's cell width
			if e.t.holder.Size.X.Offset ~= w then
				e.t.setSize(px, w)
			end
		end
		local colW = cellR
		local nR = math.max(0, math.min(#rt, keep))
		local capR = if wrap then math.max(1, math.floor((rightLimit - rightTop + COL_PAD) / step)) else math.max(1, nR)
		gridR.FillDirectionMaxCells = capR
		local colH = math.max(1, math.min(nR, capR)) * step - COL_PAD
		-- centred on a big screen (clear of Roblox's player list at the very top right), pushed up to clear the jump button on a phone
		local ry = math.clamp(rootH / 2 - colH / 2, rightTop, math.max(rightTop, rightLimit - colH))
		tilesRowR.Position = UDim2.fromOffset(rx, ry)
		-- the Sell slot sits left of the right column; where that would put it over the Huss button's holder it takes the first place
		-- in the left column instead
		local sell = tiles.sell
		local sx1 = rx - (if nR > 0 then colW else 0) - SELL_GAP
		if sell and sell.holder then
			local sx0 = sx1 - natCell
			local clash = reaches and sx1 > hussL and sx0 < hussR and ry + cellH > hussTop - 1
			local home = if clash then tilesRow else tilesRowS
			if sell.holder.Parent ~= home then
				sell.holder.Parent = home
				moved = true
			end
			local order = if clash then 0 else (sell.homeOrder or 90)
			if sell.holder.LayoutOrder ~= order then
				sell.holder.LayoutOrder = order
			end
			sell.holder:SetAttribute("Overflow", if clash then true else nil)
		end
		tilesRowS.Position = UDim2.fromOffset(sx1, ry)
		local leftLimit = rootH - (U.thumbZonePx / s) * LEFT_THUMB_KEEP
		local capL = math.max(1, math.floor((leftLimit - leftTop + COL_PAD) / step))
		tilesGrid.FillDirectionMaxCells = capL
		tilesRow.Position = UDim2.fromOffset(cx, leftTop)
		if moved then
			Hud.linkPad()
		end
	end
	if eventSlot then
		eventSlot.Position = UDim2.new(0.5, 0, 0, cy)
	end
	local h = HussButton.instance()
	if h then
		-- centre from the right edge in SCREEN px: the jump button's width, its margin, a gap, and the band's radius, so the
		-- button stays beside the jump button when the button grows on a small phone (at scale 1 this is the kit's 184)
		local radiusPx = (HussButton.diameter() / 2 + U.bandThickPx) * s
		local fromRight = (JUMP_MARGIN_PX + JUMP_PX + JUMP_GAP_PX + radiusPx) / s
		h.Position = UDim2.new(1, -fromRight, 1, -HUSS_FROM_BOTTOM)
	end
end

-- ---------------------------------------------------------------- shared screen pieces (M2-13)

function Hud.fill(text: string, values: { [string]: any }?): string
	local out = string.gsub(text, "{(%w+)}", function(k)
		local v = values and values[k]
		if v == nil then
			return nil
		end
		return tostring(v)
	end)
	return out
end

function Hud.layer()
	return layer
end

-- The frame Kit.celebrate draws its card in (above the screens and the toasts).
function Hud.topLayer()
	return topLayer
end

local function isGamepadOnly(): boolean
	return UserInputService.GamepadEnabled and not UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- M5 P4: the body height a modal can show without scrolling (design px), for screens that size a list to the screen.
function Hud.modalRoom(): number
	local root = handle and handle.root
	local s = Kit.scale()
	local h = if root and root.AbsoluteSize.Y > 0 then root.AbsoluteSize.Y / s else U.designH
	local ins = Kit.safeInsets()
	return math.max(160, h - ins.top - ins.bottom - 2 * (U.modalMarginPx or 8)) - math.max(U.header, Kit.minDesign(U.touchMin) + 8) - 2 * U.panelPad
end

function Hud.modal(name: string, p)
	local m = { name = name, params = p, callbacks = {}, builder = nil, opened = false, queued = false }
	local function header(): number
		return math.max(U.header, Kit.minDesign(U.touchMin) + 8)
	end

	local function destroyUi()
		if m.frame then
			m.frame:Destroy()
			m.frame, m.panel, m.body, m.header, m.bodyScroll = nil, nil, nil, nil, nil
		end
		if m.scaleConn then
			m.scaleConn.Disconnect()
			m.scaleConn = nil
		end
	end

	-- M5 P4 (no string may be cut): the panel never runs off the screen. The room is the root's height under the safe top (Roblox's
	-- top bar) less a margin each side; content taller than that scrolls inside the panel (a visible 8 px bar), so nothing is cut.
	local function room(): number
		local root = handle and handle.root
		local s = Kit.scale()
		local h = if root and root.AbsoluteSize.Y > 0 then root.AbsoluteSize.Y / s else U.designH
		local ins = Kit.safeInsets()
		return math.max(160, h - ins.top - ins.bottom - 2 * (U.modalMarginPx or 8)), ins.top - ins.bottom
	end
	local function layout()
		if not m.frame then
			return
		end
		local hh = header()
		m.header.Size = UDim2.new(1, 0, 0, hh)
		m.xbtn.root.Size = UDim2.fromOffset(hh - 8, hh - 8)
		local avail, shift = room()
		local contentH = m.contentH or 100
		local viewH = math.min(contentH, avail - hh - 2 * U.panelPad)
		local w = p.width or 600
		if contentH > viewH + 0.5 then
			-- too tall: the body moves into a scrolling frame (built once per build; the body keeps its name and children)
			local sf = m.bodyScroll
			if not sf then
				sf = Instance.new("ScrollingFrame")
				sf.Name = "BodyScroll"
				sf.BackgroundTransparency = 1
				sf.BorderSizePixel = 0
				sf.ScrollBarThickness = 8
				sf.ScrollBarImageColor3 = C.ink
				sf.ScrollingDirection = Enum.ScrollingDirection.Y
				sf.ZIndex = 3
				sf.Parent = m.panel
				m.bodyScroll = sf
				m.body.Parent = sf
			end
			local edge = 4 -- room for the outlines and lips at the body's edges, which a scrolling frame clips
			sf.Position = UDim2.fromOffset(U.panelPad - edge, hh + U.panelPad - edge)
			sf.Size = UDim2.fromOffset(w - 2 * U.panelPad + 2 * edge + 10, viewH + 2 * edge)
			sf.CanvasSize = UDim2.fromOffset(0, contentH + 2 * edge + U.lipPx)
			m.body.Position = UDim2.fromOffset(edge, edge)
			m.body.Size = UDim2.new(0, w - 2 * U.panelPad, 0, contentH)
			m.panel.Size = UDim2.fromOffset(w + 10, hh + U.panelPad * 2 + viewH)
			m.panel:SetAttribute("Scrolls", true)
		else
			m.body.Position = UDim2.fromOffset(U.panelPad, hh + U.panelPad)
			m.panel.Size = UDim2.fromOffset(w, hh + U.panelPad * 2 + contentH)
			m.panel:SetAttribute("Scrolls", false)
		end
		-- centred in the band under the top bar
		m.panel.Position = UDim2.new(0.5, 0, 0.5, math.floor(shift / 2))
	end

	local function build(animate: boolean?)
		destroyUi()
		local frame = Instance.new("Frame")
		frame.Name = "Modal_" .. name
		frame.BackgroundTransparency = 1
		frame.Size = UDim2.fromScale(1, 1)
		frame.ZIndex = p.stack and 2 or 1
		frame.Parent = layer
		m.frame = frame
		local dim = Instance.new("TextButton")
		dim.Name = "Dim"
		dim.Text = ""
		dim.AutoButtonColor = false
		dim.Selectable = false
		dim.BorderSizePixel = 0
		dim.BackgroundColor3 = C.ink
		dim.BackgroundTransparency = 1 - U.dimAlpha
		dim.Size = UDim2.fromScale(1, 1)
		dim.Parent = frame
		dim.Activated:Connect(function()
			if p.dismiss ~= false then
				m.close()
			end
		end)
		local panel = Kit.Panel(frame, { name = "Panel", size = UDim2.fromOffset(p.width or 600, 200), position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5) })
		panel.ZIndex = 2
		m.panel = panel
		local head = Kit.Plate(panel, { name = "Header", fill = C.plateBlue, size = UDim2.new(1, 0, 0, U.header) })
		head.ZIndex = 3
		m.header = head
		local title = Kit.Text(head, {
			name = "Title",
			text = p.titleText or p.title or "",
			size = TY.title,
			align = Enum.TextXAlignment.Left,
			position = UDim2.fromOffset(14, 0),
			sizeU = UDim2.new(1, -70, 1, 0),
		})
		title.ZIndex = 4
		title.TextTruncate = Enum.TextTruncate.AtEnd
		Kit.strongStroke(title) -- M5 P4: a heading on the studded header gets the strong stroke
		m.title = title
		local x = Kit.CloseButton(head, { position = UDim2.new(1, -6, 0.5, 0), anchor = Vector2.new(1, 0.5) })
		x.root.ZIndex = 5
		x.onActivated(function()
			m.close()
		end)
		if p.noClose then
			x.root.Visible = false
		end
		m.xbtn = x
		local body = Instance.new("Frame")
		body.Name = "Body"
		body.BackgroundTransparency = 1
		body.Size = UDim2.new(1, -2 * U.panelPad, 1, -(U.header + 2 * U.panelPad))
		body.ZIndex = 3
		body.Parent = panel
		m.body = body
		body.Size = UDim2.new(1, -2 * U.panelPad, 0, 0)
		body.AutomaticSize = Enum.AutomaticSize.None
		m.contentH = m.builder(body, m) or 100
		body.Size = UDim2.new(1, -2 * U.panelPad, 0, m.contentH)
		layout()
		m.scaleConn = Kit.onScale(function()
			if m.opened and m.frame then
				m.refresh()
			end
		end)
		if animate then
			Kit.openPop(panel, { dim = dim, body = body, restPos = panel.Position })
		end
	end

	function m.open(builder, focus)
		m.builder = builder
		if p.stack ~= true then
			for _, other in ipairs(table.clone(modalStack)) do
				if other ~= m then
					other.close()
				end
			end
		end
		if not table.find(modalStack, m) then
			table.insert(modalStack, m)
		end
		local wasOpen = m.opened
		if not wasOpen and m.name ~= "Offline" then
			Kit.emitSound("open", m) -- M4-05: Controllers/Audio plays ui_open
		end
		local fresh = not wasOpen
		m.opened = true
		m.closing = false
		build(fresh) -- the open animation plays only on closed -> open; an open() on an open modal, and every refresh(), appear at rest
		for _, fn in ipairs(modalOpenedFns) do
			task.spawn(fn, m.name)
		end
		m.focus = focus
		if focus and isGamepadOnly() then
			GuiService.SelectedObject = focus
		end
	end
	function m.refresh()
		if not m.opened or m.queued then
			return
		end
		m.queued = true
		task.defer(function()
			m.queued = false
			if m.opened and m.builder then
				build()
			end
		end)
	end
	function m.close()
		if not m.opened then
			return
		end
		m.opened = false
		local i = table.find(modalStack, m)
		if i then
			table.remove(modalStack, i)
		end
		if m.name ~= "Offline" then
			Kit.emitSound("close", m) -- M4-05: ui_close
		end
		-- the stack change is immediate (a second open is not blocked); the frame leaves in 0.12 s, or at once when motion is reduced.
		-- Opening this modal again during that close destroys the leaving frame in build() and the new one appears.
		local leaving = m.frame
		if leaving and m.panel and not Kit.reduced() then
			m.closing = true
			Kit.closePop(m.panel, { dim = leaving:FindFirstChild("Dim") }, function()
				if m.frame == leaving and not m.opened then
					destroyUi()
					m.closing = false
				end
			end)
		else
			destroyUi()
		end
		for _, fn in ipairs(table.clone(m.callbacks)) do
			task.spawn(fn)
		end
	end
	function m.isOpen()
		return m.opened
	end
	function m.onClose(fn)
		table.insert(m.callbacks, fn)
	end
	return m
end

function Hud.closeTop()
	local top = modalStack[#modalStack]
	if top and top.name ~= "Offline" then
		top.close()
		return true
	end
	return false
end

-- A white well with wrapped, scrolling ink text. p: size, position, text, textSize, name
function Hud.textBox(parent: Instance, p)
	local well = Kit.Plate(parent, { name = p.name or "TextBox", fill = C.white, size = p.size, position = p.position, textWell = true, outline = U.wellOutlinePx }) -- M5 P4: a clean text well (no studs under text)
	well.ZIndex = 3
	local sf = Instance.new("ScrollingFrame")
	sf.Name = "Scroll"
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.Size = UDim2.new(1, -10, 1, -10)
	sf.Position = UDim2.fromOffset(5, 5)
	sf.ScrollBarThickness = 4
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.CanvasSize = UDim2.new()
	sf.ScrollingDirection = Enum.ScrollingDirection.Y
	sf.ZIndex = 3
	sf.Parent = well
	local label = Kit.Text(sf, { name = "Text", text = p.text or "", size = p.textSize or TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, sizeU = UDim2.new(1, -8, 0, 0) })
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.TextWrapped = true
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.ZIndex = 4
	return { well = well, label = label, scroll = sf }
end

-- The slot stack under the counters (kit: the Shop and Rebirth buttons; phone-hud-base.png). Every slot is a stud button with its icon and label
-- (Kit.IconButton). Hidden while a fight plate shows (Run sits there). opts: { icon = key, fill = colour name }. `order` may be fractional.
-- Returns { button, setVisible, setProgress, holder, bar, barBack }.
function Hud.tile(name: string, text: string, order: number, fn, opts)
	if not tilesRow then
		return nil
	end
	local old = tiles[name]
	if old then
		old.scaleConn.Disconnect()
		old.holder:Destroy()
	end
	opts = opts or {}
	local fillName = opts.fill or SLOT_FILL[name]
	-- M6 UI-0 (A-2 / N16, TEAM CALL UI0-2): the HUD slots take the quiet stud tile (one layer, not two); the Huss button and the
	-- primary buttons keep the full tile.
	local side = SIDE[name] or "L"
	local home = if side == "R" then tilesRowR elseif side == "S" then tilesRowS else tilesRow
	local ib = Kit.IconButton(home, { name = "Tile_" .. name, icon = opts.icon or SLOT_ICON[name] or name, fill = slotColour(fillName), text = text, quiet = HUDC.QUIET ~= false })
	ib.holder.LayoutOrder = if side == "R" then RIGHT_ORDER[name] or 9 else math.floor(order * 10 + 0.5)
	ib.label:GetPropertyChangedSignal("TextBounds"):Connect(function()
		task.defer(Hud.sizeTiles)
	end)
	ib.button.onActivated(function()
		task.spawn(fn)
	end)
	if ib.icon then
		-- A-2 3.1: each tile's icon tilts -4 degrees at rest and goes to 0 while pressed
		Kit.tilt(ib.icon, FUN.TILE.TILT_DEG)
		ib.button.face.InputBegan:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
				ib.icon.Rotation = 0
			end
		end)
		ib.button.face.InputEnded:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
				ib.icon.Rotation = FUN.TILE.TILT_DEG
			end
		end)
	end
	if staggerOpen then
		tileEnterIdx += 1
		Kit.stagger({ ib.holder }, nil, nil, (tileEnterIdx - 1) * FUN.TILE.STAGGER_STEP)
	end
	local t = { homeOrder = ib.holder.LayoutOrder, holder = ib.holder, button = ib.button, barBack = ib.barBack, bar = ib.bar, label = ib.label, wanted = true, scaleConn = { Disconnect = function() end } }
	function t.setVisible(v: boolean)
		t.wanted = v
		ib.holder.Visible = v and not Hud.fightShowing()
		Hud.linkPad()
		place() -- the right column re-centres when a slot appears or goes
	end
	function t.setProgress(f: number?)
		ib.barBack.Visible = f ~= nil
		if f then
			ib.bar.Size = UDim2.fromScale(math.clamp(f, 0, 1), 1)
		end
	end
	t.setSize = ib.setSize
	tiles[name] = t
	Hud.sizeTiles()
	for _, fn in ipairs(tileAddedFns) do
		task.defer(fn, name)
	end
	return t
end

-- Slot face size: iconBtnPx, or more where 44 px on screen needs it (small phones), at most 64 design px. The grid's cell follows.
-- UI look pass: the cell widens to the widest label (the text floor makes a 14 px label 20 design px on the 640x300 phone, so
-- UPGRADES no longer fits 84), never narrower than iconBtnCellW.
function Hud.sizeTiles()
	-- M6 UI-0: a column of slots must fit beside the jump button, so the face is the 44 px touch floor (not the old 52)
	-- M6-G1: 44 DESIGN px (scaled like everything else), or more where 44 screen px needs it; without the max a desktop (scale > 1)
	-- drew the faces 44 SCREEN px (21 design px at 1920 x 1080, half the M5 size: ScreensW5 W2)
	local px = facePx()
	local s = Kit.scale()
	local cell = U.iconBtnCellW
	for _, t in pairs(tiles) do
		local bx = t.label and t.label.TextBounds.X or 0
		if bx > 0 then
			cell = math.max(cell, math.ceil(bx / s) + 4)
		end
	end
	if not (tilesGrid and gridR and gridS) then
		return
	end
	for _, g in ipairs({ tilesGrid, gridR, gridS }) do
		g.CellSize = UDim2.fromOffset(cell, px + U.lipPx + Kit.iconLabelH() + 8) -- M5 P4: the label box follows the text floor
	end
	for _, t in pairs(tiles) do
		t.setSize(px, cell)
	end
	Hud.linkPad()
	place()
end

local padExtra: (() -> GuiObject?)? = nil

-- M3-38 gamepad order, M6 UI-0: two columns. D-pad up/down walk a column in LayoutOrder; left/right cross to the other column at the same
-- height (the last slot when that column is shorter). The Sell slot (left of the right column) is the right column's first stop.
-- Re-linked whenever the slots change size or visibility.
function Hud.linkPad()
	local colL, colR, colS = {}, {}, {}
	for name, t in pairs(tiles) do
		if t.holder and t.holder.Parent and t.holder.Visible and t.button and t.button.face then
			local par = t.holder.Parent -- the column it is in now (a slot with no room sits in the left one)
			table.insert(if par == tilesRowR then colR elseif par == tilesRowS then colS else colL, t)
		end
	end
	local function sort(list)
		table.sort(list, function(a, b)
			if a.holder.LayoutOrder ~= b.holder.LayoutOrder then
				return a.holder.LayoutOrder < b.holder.LayoutOrder
			end
			return a.holder.Name < b.holder.Name
		end)
	end
	sort(colL)
	sort(colR)
	local function face(list, j: number): GuiObject?
		local o = list[math.clamp(j, 1, math.max(1, #list))]
		return o and o.button.face or nil
	end
	for i, t in ipairs(colL) do
		local f = t.button.face
		f.NextSelectionUp = if i > 1 then colL[i - 1].button.face else nil
		f.NextSelectionDown = colL[i + 1] and colL[i + 1].button.face or nil
		f.NextSelectionLeft = nil
		f.NextSelectionRight = if #colS > 0 and i == 1 then colS[1].button.face else face(colR, i)
	end
	for i, t in ipairs(colR) do
		local f = t.button.face
		f.NextSelectionUp = if i > 1 then colR[i - 1].button.face else nil
		f.NextSelectionDown = colR[i + 1] and colR[i + 1].button.face or nil
		f.NextSelectionRight = nil
		f.NextSelectionLeft = if #colS > 0 and i == 1 then colS[1].button.face else face(colL, i)
	end
	for _, t in ipairs(colS) do
		local f = t.button.face
		f.NextSelectionRight = face(colR, 1)
		f.NextSelectionLeft = face(colL, 1)
		f.NextSelectionDown = colR[2] and colR[2].button.face or nil
		f.NextSelectionUp = nil
	end
	local list = {}
	for _, t in ipairs(colL) do
		table.insert(list, t)
	end
	for _, t in ipairs(colR) do
		table.insert(list, t)
	end
	-- M4-05 (event banner): the banner button sits above the slot grid; d-pad up from the first row reaches it, down from it
	-- returns to the first slot. EventBanner registers the getter with Hud.setPadExtra (nil while no banner shows).
	local extra: GuiObject? = nil
	if padExtra then
		local ok, f = pcall(padExtra)
		if ok and typeof(f) == "Instance" and f:IsA("GuiObject") and f.Parent and f.Visible then
			extra = f
		end
	end
	if extra and #list > 0 then
		extra.NextSelectionDown = (colL[1] or colR[1]).button.face
		if colL[1] then
			colL[1].button.face.NextSelectionUp = extra
		end
		if colR[1] then
			colR[1].button.face.NextSelectionUp = extra
		end
	end
end

function Hud.setPadExtra(fn: (() -> GuiObject?)?)
	padExtra = fn
	Hud.linkPad()
end

-- A screen registers on a slot: fn runs when it is pressed (or Hud.open(name) is called). Upgrades and Pets are the slots built for the later screens.
function Hud.onOpen(name: string, fn)
	handlers[name] = handlers[name] or {}
	table.insert(handlers[name], fn)
end

function Hud.open(name: string)
	local list = handlers[name]
	if not list or #list == 0 then
		local t = tiles[name]
		if t then
			Kit.shake(t.button.face, 6, 2) -- nothing registered yet: the button answers with a shake, never silence
		end
		return false
	end
	for _, fn in ipairs(table.clone(list)) do
		task.spawn(fn)
	end
	return true
end

-- A count or NEW badge on a slot's top-right corner; nil text clears it. fill (W3 integration, fix-up list): a Tokens colour
-- for the badge (default Kit.Badge's Huss red), e.g. C.cashGreen for "you can afford an upgrade". M5-U-1: 22 px with a 16 px "!", it
-- appears with a pop only on an off -> on change, hops on the shared 3.0 s beat unless `still` (Rebirth after it was opened once), and goes
-- with a shrink.
function Hud.badge(name: string, text: string?, fill: Color3?, still: boolean?)
	local t = tiles[name]
	if not t then
		return
	end
	local old = t.holder:FindFirstChild("Badge", true)
	-- idempotent (UI look pass): the same text and colour already shown is left alone, so a screen may call this on every update
	-- (Upgrades no longer caches the last state, which went stale across a HUD rebuild: the W3 gate's badge failure)
	if old and text and old:GetAttribute("BadgeText") == text and old:GetAttribute("BadgeFill") == tostring(fill) then
		if still then
			Kit.badgeStop(old)
		elseif not Kit.badgeHopping(old) then
			Kit.badgeHop(old)
		end
		return
	end
	local fresh = old == nil
	if old then
		if text and text ~= "" then
			Kit.badgeStop(old)
			old:Destroy()
		else
			Kit.badgeGoes(old)
			return
		end
	end
	if text and text ~= "" then
		local b, _, ctl = Kit.Badge(t.button.face, { text = text, fill = fill, position = UDim2.new(1, 6, 0, -6), anchor = Vector2.new(1, 0), px = FUN.BADGE.PX, textSize = FUN.BADGE.TEXT })
		b:SetAttribute("BadgeText", text)
		b:SetAttribute("BadgeFill", tostring(fill))
		b.ZIndex = 8
		for _, d in ipairs(b:GetDescendants()) do
			if d:IsA("GuiObject") then
				d.ZIndex = 9
			end
		end
		if fresh then
			ctl.appear()
		else
			b.Rotation = FUN.BADGE.APPEAR_DEG
		end
		if not still then
			ctl.hop()
		end
	end
end

function Hud.eventSlot()
	return eventSlot
end

function Hud.fightShowing(): boolean
	local parts = FightOverlay.parts()
	return parts ~= nil and parts.plate ~= nil and parts.plate.Visible
end

-- a modal screen is open (any name)
function Hud.modalShowing(): boolean
	for _, m in ipairs(modalStack) do
		if m.opened and m.frame and m.frame.Parent and m.frame.Visible then
			return true
		end
	end
	return false
end

-- TUT-FIX-2: the tutorial gate for screens that open by themselves (Controllers/Tutorial.holdsAuto / later). Without the controller
-- (edit-mode checks) nothing is held and later() runs fn at once.
local function tutorialCtl()
	local ok, m = pcall(function()
		return require(script.Parent.Parent.Controllers.Tutorial)
	end)
	return if ok and type(m) == "table" and type(m.holdsAuto) == "function" then m else nil
end
function Hud.tutorialHolds(): boolean
	local t = tutorialCtl()
	return t ~= nil and t.holdsAuto() == true
end
function Hud.afterTutorial(key: string, fn: () -> ()): boolean
	local t = tutorialCtl()
	if t then
		return t.later(key, fn)
	end
	task.spawn(fn)
	return false
end

local function refreshTiles()
	local hide = Hud.fightShowing()
	for _, t in pairs(tiles) do
		t.holder.Visible = t.wanted and not hide
	end
	Hud.linkPad()
end

function Hud.build(playerGui: Instance, override)
	Hud.destroy()
	gui = Instance.new("ScreenGui")
	gui.Name = "HussHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 1
	gui.Parent = playerGui
	handle = Kit.Scale(gui, override)
	local root = handle.root
	Counters.build(root)
	FightOverlay.build(root)
	HussButton.build(root)
	Prompts.build(root)
	modalStack, tiles = {}, {}
	Clock = Clock or (function()
		local ok, m = pcall(function()
			return require(script.Parent.Parent.Controllers.Clock)
		end)
		return ok and m or nil
	end)()
	-- the tile row and the screen layer (above everything the HUD draws)
	local function column(name: string, anchor: Vector2, corner: Enum.StartCorner)
		local f = Instance.new("Frame")
		f.Name = name
		f.BackgroundTransparency = 1
		f.AutomaticSize = Enum.AutomaticSize.XY
		f.Size = UDim2.new()
		f.AnchorPoint = anchor
		local g = Instance.new("UIGridLayout")
		g.FillDirection = Enum.FillDirection.Vertical -- M6 UI-0: up and down, not rows
		g.FillDirectionMaxCells = 3
		g.StartCorner = corner
		g.SortOrder = Enum.SortOrder.LayoutOrder
		g.CellPadding = UDim2.fromOffset(COL_PAD, COL_PAD)
		g.CellSize = UDim2.fromOffset(U.iconBtnCellW, U.iconBtnPx + U.lipPx + U.iconBtnLabelH + 8)
		g.Parent = f
		f.Parent = root
		return f, g
	end
	-- save-fix A2 part 2: the persistent chip (a clean text well in the warning orange; ink text) while the profile is not saving
	saveChip = Kit.Plate(root, { name = "SaveChip", fill = C.alarmOrange, size = UDim2.fromOffset(0, SC_CHIP.H), outline = U.wellOutlinePx, textWell = true })
	saveChip.AutomaticSize = Enum.AutomaticSize.X
	saveChip.Visible = notSaving
	saveChip.ZIndex = 6
	local scl = Kit.Text(saveChip, { name = "Text", text = (N.ui.notices and N.ui.notices.savingChip) or "", size = TY.small, color = C.ink, plain = true })
	scl.AutomaticSize = Enum.AutomaticSize.X
	scl.Size = UDim2.fromOffset(0, SC_CHIP.H)
	scl.ZIndex = 7
	local scp = Instance.new("UIPadding")
	scp.PaddingLeft, scp.PaddingRight = UDim.new(0, SC_CHIP.PAD_X), UDim.new(0, SC_CHIP.PAD_X)
	scp.Parent = scl
	saveChip:SetAttribute("LabelOccluder", true)
	saveChip:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	if saveConn then
		saveConn:Disconnect()
	end
	Hud._onProfile = function(p) -- also called by checks/ScreensM6 with { saving = false | true }
		if typeof(p) == "table" and typeof(p.saving) == "boolean" then
			notSaving = p.saving == false
			if saveChip then
				place()
			end
		end
	end
	-- M6-G1: never block or throw the HUD build on the remote (Net.get waits 10 s, then errors where Remotes do not exist: every edit-mode
	-- screen check failed "the check ran to the end"); connect from a thread, only while this build is still the live one
	saveGen += 1
	local gen = saveGen
	if RunService:IsRunning() then
		task.spawn(function()
			local okN, r = pcall(Net.get, "Profile", "Changed")
			if okN and r and gen == saveGen then
				saveConn = r.OnClientEvent:Connect(Hud._onProfile)
			end
		end)
	end
	tilesRow, tilesGrid = column("Tiles", Vector2.zero, Enum.StartCorner.TopLeft)
	tilesRowR, gridR = column("TilesR", Vector2.new(1, 0), Enum.StartCorner.TopRight)
	tilesRowS, gridS = column("TilesS", Vector2.new(1, 0), Enum.StartCorner.TopRight)
	eventSlot = Instance.new("Frame")
	eventSlot.Name = "EventSlot"
	eventSlot.BackgroundTransparency = 1
	eventSlot.AnchorPoint = Vector2.new(0.5, 0)
	eventSlot.Size = UDim2.fromOffset(U.eventBannerW, U.eventBannerH)
	eventSlot.ZIndex = 40
	eventSlot.Parent = root
	layer = Instance.new("Frame")
	layer.Name = "Screens"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 50
	layer.Parent = root
	-- the card layer Kit.celebrate draws in: above the screens and the toasts, never over the safe top
	topLayer = Instance.new("Frame")
	topLayer.Name = "Celebrations"
	topLayer.BackgroundTransparency = 1
	topLayer.Size = UDim2.fromScale(1, 1)
	topLayer.ZIndex = 70
	topLayer.Parent = root
	Kit.setTopLayer(topLayer)
	Kit.warmPools()
	local fo = FightOverlay.parts()
	if fo and fo.plate then
		fightConn = fo.plate:GetPropertyChangedSignal("Visible"):Connect(function()
			refreshTiles()
			place()
		end)
	end
	-- the slots the later screens open from (Upgrades, Pets): built here, so the stack never changes shape when a screen lands
	Hud.tile("upgrades", N.ui.tiles.upgrades, 1.3, function()
		Hud.open("upgrades")
	end)
	Hud.tile("pets", N.ui.tiles.pets, 1.6, function()
		Hud.open("pets")
	end)
	-- M5 RU-1 (D 10): the Rewards tile takes the BAG tile's slot (order 4); BagPanel's own tile goes with UF-2
	Hud.tile("rewards", N.ui.tiles.rewards, 4.5, function()
		Hud.open("rewards")
	end)
	staggerOpen, tileEnterIdx = true, 0
	task.delay(2, function()
		staggerOpen = false
	end)
	conn = Kit.onScale(function()
		Hud.sizeTiles()
		place()
	end)
	local ci = Counters.instance()
	if ci then
		sizeConn = ci:GetPropertyChangedSignal("AbsoluteSize"):Connect(place) -- counters grow with the numbers
	end
	tilesRowR:GetPropertyChangedSignal("AbsoluteSize"):Connect(place) -- the Sell column sits beside the right column's real width
	insetConn = GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	place()
	return gui
end

function Hud.start()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local g = Hud.build(pg)
	-- A-2 2.0: the reduced-motion setting comes from Feel (Settings rows), checked again whenever Settings changes
	local okF, Feel = pcall(function()
		return require(script.Parent.Parent.Controllers.Feel)
	end)
	Kit.setReducedSource(function()
		local o = okF and type(Feel.options) == "function" and Feel.options() or nil
		return (o ~= nil and o.reducedMotion == true) or GuiService.ReducedMotionEnabled == true
	end)
	task.spawn(function()
		local okS, Settings = pcall(function()
			return require(script.Parent.Settings)
		end)
		if okS and type(Settings) == "table" and type(Settings.onChange) == "function" then
			Settings.onChange(function()
				Kit.refreshReduced()
			end)
		end
	end)
	task.spawn(function()
		local okT, FunShow = pcall(function()
			return require(script.Parent.FunShow)
		end)
		if okT and type(FunShow) == "table" and type(FunShow.start) == "function" then
			FunShow.start(Hud)
		end
	end)
	UserInputService.InputBegan:Connect(function(io)
		if io.KeyCode == Enum.KeyCode.ButtonB then
			Hud.closeTop()
		end
	end)
	return g
end

function Hud.setViewport(viewport: Vector2?, mouse: boolean?)
	if handle then
		handle.set(viewport, mouse)
	end
end

function Hud.destroy()
	if fightConn then
		fightConn:Disconnect()
		fightConn = nil
	end
	-- M5 G3: a modal left open when the HUD is torn down forgets it is open and stops listening to the scale, so it can never
	-- rebuild into the next HUD's screen layer (an edit-mode check built a second, stale Modal_Shop that way: ScreensC)
	for _, om in ipairs(modalStack) do
		om.opened = false
		if om.scaleConn then
			om.scaleConn.Disconnect()
			om.scaleConn = nil
		end
	end
	modalStack, tiles, layer, tilesRow, eventSlot, tilesGrid = {}, {}, nil, nil, nil, nil
	tilesRowR, tilesRowS, gridR, gridS = nil, nil, nil, nil
	saveChip = nil
	saveGen += 1 -- M6-G1: a connect still in flight for the torn-down build is dropped
	if saveConn then
		saveConn:Disconnect()
		saveConn = nil
	end
	topLayer = nil
	Kit.setTopLayer(nil)
	if conn then
		conn.Disconnect()
		conn = nil
	end
	if sizeConn then
		sizeConn:Disconnect()
		sizeConn = nil
	end
	if insetConn then
		insetConn:Disconnect()
		insetConn = nil
	end
	HussButton.destroy()
	Counters.destroy()
	FightOverlay.destroy()
	Prompts.destroy()
	if handle then
		handle.destroy()
		handle = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
	Kit.reset()
end

function Hud.gui()
	return gui
end

function Hud.root()
	return handle and handle.root
end

return Hud
