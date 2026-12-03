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
local Playtime = require(script.Parent.Playtime)

local Hud = {}
Hud.huss = HussButton
Hud.counters = Counters
Hud.fight = FightOverlay
Hud.prompts = Prompts

local TOP_GAP_PX = U.safeGapPx -- screen px between the real top bar (GuiService.TopbarInset) and the plates
local SIDE_PAD = 16 -- design px from the left edge (plus the top bar's own left edge, for a notch)
local HUSS_FROM_BOTTOM = 142
local JUMP_PX, JUMP_MARGIN_PX, JUMP_GAP_PX = U.jumpPx, U.jumpMarginPx, U.jumpGapPx -- the kit draws the jump button 80 px across, 22 px from the right edge

Hud.SLOTS = { shop = "shop", upgrades = "upgrades", pets = "pets", rebirth = "rebirth", settings = "settings", bag = "bag", rewards = "rewards", sell = "sell", drop = "drop", event = "event", speed = "speed" }
local SLOT_ICON = { shop = "shop", upgrades = "upgrade", pets = "pets", rebirth = "rebirth", settings = "settings", bag = "bagPanel", rewards = "rewards", sell = "cash", drop = "hazard", speed = "run" } -- speed: REL-HUD-3, the Run Speed row's shoe -- pets: the dedicated outlined Pets icon (Icons.pets, M5 look review M3; the pale pet_cash portrait read weakly on the white tile)
-- M3 look review F1 (art-director, 2026-11-28): the kit's slots are WHITE stud buttons; the icon carries the colour. Pink is a rarity
-- tier colour and orange means warning or can't-undo (both on the style guide's Never list for buttons), plate blue is for headers and
-- bars. Only the two money slots keep a job colour: gold is Robux (the shop), green spends earned cash (upgrades, sell). White slots
-- take the full 2-layer stud tile (Kit.Button gives the quiet one only to ink text), so the studs stay visible on white.
local SLOT_FILL = { shop = "shopGold", upgrades = "cashGreen", pets = "white", rebirth = "white", settings = "white", bag = "white", rewards = "white", sell = "cashGreen", drop = "white", speed = "cashGreen" }
local SCREEN_SLOT = { shop = true, upgrades = true, pets = true, rebirth = true, settings = true, rewards = true, speed = true } -- REL-PT-6: slots that open a screen
-- REL-UI-SMALL-3: the screens (modal names) a tap on another screen tile switches away from in one tap. Confirm cards, the offline summary and the
-- promo cards are not here: a tile never acts through them.
local SWITCH_FROM = { Shop = true, Upgrades = true, Pets = true, Rebirth = true, Settings = true, Rewards = true, Spin = true, Bag = true, Boss = true }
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
-- column just left of TilesR (it shows only while carrying; REL-CARRY-2: DROP shares it, a one-cell-tall row: SELL then DROP to its left). Tutorial targets are found by name (Tile_<slot>, searched recursively).
local tilesRowR, tilesRowS, gridR, gridS = nil, nil, nil, nil
local chipWords: { string } = {} -- REL-HUD-3 (Hud.setChipWords)
local tilesRowC, gridC = nil, nil -- REL-HUD-3: the Run Speed chip hangs right of the UPGRADES tile (SIDE "C")
local saveChip, saveConn, notSaving, saveGen = nil, nil, false, 0 -- M6 UI-1 (save-fix A2): the "NOT SAVING" chip under the counters, shown while Profile.Changed says saving = false
-- M6 UI-1 (contract s3, ContractM6 C10): one source. These are Config.UiScreens.HUD_COLUMNS, no longer Hud's own locals.
local HUDC = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")).UiScreens.HUD_COLUMNS
local SIDE = HUDC.SIDE -- slot name -> "L" | "R" | "S"
local RIGHT_ORDER = HUDC.RIGHT_ORDER -- top to bottom on the right: settings, the daily reward, rebirth (HUD-SWAP; where it wraps, REBIRTH sits left of SETTINGS: left of REWARDS would be under the Huss tap area at 640 x 300)
local COL_PAD = HUDC.COL_PAD -- design px between two cells of a column
local RIGHT_PAD = HUDC.RIGHT_PAD -- design px from the right edge (plus a notch / rounded corner)
local LEFT_THUMB_KEEP = HUDC.LEFT_THUMB_KEEP -- the left column stops this share of the thumb zone above the bottom edge (the resting thumb stays free)
local SELL_GAP = HUDC.SELL_GAP -- design px between the Sell column and the right column
local SC_CHIP = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")).UiScreens.SAVE_CHIP
local CHIP_BESIDE = "upgrades" -- HUD-SWAP (the manager, 2026-12-02): on a one-column left block (desktop, tablet) the Run Speed chip is beside UPGRADES, the top row; where the block wraps to two columns (phones) the chip is the next cell of the grid (below PETS, beside UPGRADES)
local leftWrapped = false -- HUD-SWAP: set by placeNow, read by linkPad: the left block is two columns and SPEED is its last cell
local JUMP_CLEAR = HUDC.JUMP_CLEAR -- design px the right column keeps above the jump button's keep-out rectangle
local tiles = {}
local modalStack = {}
local DIM_BLEED = 600 -- design px a modal's dim overhangs the HUD root on each side (the safe-area strips and the top bar are at most ~200 screen px)
local fightConn = nil
local Clock = nil
local staggerOpen, tileEnterIdx = false, 0 -- M5-U-1: the tiles stagger in once per HUD build (the first 2 s), never on a resize
local topLayer = nil

-- left edge of a phone's notch / rounded corner in screen px (0 when the API or a notch is absent)
local function deviceLeftPx(): number
	if Kit.testInsets then
		return math.max(0, Kit.testInsets.left or 0) -- REL-HUD-3: the checks' simulated notch (Kit.safeInsets reads the same table)
	end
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
	if Kit.testInsets then
		return math.max(0, Kit.testInsets.right or 0)
	end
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
		-- M6 UI-FIX-1 (TEAM CALL M6-ORC-HUD): phones keep THREE slots in each column. The Huss ring's start circle may pass over the bottom right
		-- slot (the ring is drawn above the slots); only the Huss TAP area and the Sell slot must touch no slot.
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
		-- the Huss button's holder rect (design px): the ring's start circle is drawn across all of it
		local hb, hd = HussButton.instance(), HussButton.diameter()
		local hussTop, hussL, hussR = math.huge, math.huge, -math.huge
		if hb and hd then
			local D = hb.Size.X.Offset
			local fromRight = (JUMP_MARGIN_PX + JUMP_PX + JUMP_GAP_PX + (hd / 2 + U.bandThickPx) * s) / s
			hussTop, hussR = rootH - HUSS_FROM_BOTTOM - D / 2, rootW - fromRight + D / 2
			hussL = hussR - D
		end
		local nRight = 0
		for name, t in pairs(tiles) do
			if SIDE[name] == "R" and t.wanted and t.holder.Parent then
				nRight += 1
			end
		end
		local rightLimit = ko.jump.y0 - JUMP_CLEAR
		local reaches = hussR > rx - natCell
		-- M6-G1 (F5): where the whole column fits above the holder (tablet, desktop) it stops above it. On a phone it does not fit: the
		-- column stays three tall at the right edge and the ring's start circle (drawn above the tiles: the columns sit at ZIndex 0) may cross its
		-- bottom tile; what must stay clear is the Huss TAP area (ScreensM6 M1), which lies well left of the column.
		if reaches and hussTop - JUMP_CLEAR - rightTop >= nRight * step - COL_PAD then
			rightLimit = hussTop - JUMP_CLEAR
		elseif not reaches and Kit.isMouse() then
			-- REL-HUD-5: a mouse has no jump button, so the right column is not pushed up for its keep-out: it stays centred on the screen
			rightLimit = rootH - RIGHT_PAD
		end
		local capCols = math.max(1, math.floor((rightLimit - rightTop + COL_PAD) / step))
		local ncols = math.max(1, math.ceil(nRight / capCols)) -- a column taller than its room wraps toward the centre
		local colW = ncols * natCell + (ncols - 1) * COL_PAD
		local capR = math.max(1, math.floor((rightLimit - rightTop + COL_PAD) / step))
		gridR.FillDirectionMaxCells = capR
		local colH = math.max(1, math.min(nRight, capR)) * step - COL_PAD
		-- centred on a big screen (clear of Roblox's player list at the very top right), pushed up to clear the jump button on a phone
		local ry = math.clamp(rootH / 2 - colH / 2, rightTop, math.max(rightTop, rightLimit - colH))
		tilesRowR.Position = UDim2.fromOffset(rx, ry)
		-- the Sell slot: a one-cell column just left of the right column. Its bar room (the 8 px under the label, unused by Sell) is
		-- trimmed where that is what keeps it off the Huss holder (640 x 300: 3 px).
		local sx1 = rx - (if nRight > 0 then colW else 0) - SELL_GAP
		tilesRowS.Position = UDim2.fromOffset(sx1, ry)
		-- REL-CARRY-2: the row holds SELL and DROP side by side (one cell tall: each wraps to a new cell toward the centre, so
		-- DROP sits left of SELL, or in SELL's place when SELL is hidden outside the base); the trim test spans the whole row
		if gridS.FillDirectionMaxCells ~= 1 then
			gridS.FillDirectionMaxCells = 1
		end
		local nS = 0
		for name, t in pairs(tiles) do
			if SIDE[name] == "S" and t.wanted and t.holder.Parent == tilesRowS then
				nS += 1
			end
		end
		local cellSW = gridS.CellSize.X.Offset
		local rowW = math.max(1, nS) * cellSW + math.max(0, nS - 1) * COL_PAD
		local touches = nS > 0 and sx1 > hussL and (sx1 - rowW) < hussR and ry + cellH > hussTop - 1
		-- the grid forces its cell size on a child, so the trim is the Sell column's cell height
		local sh = if touches then cellH - 8 else cellH
		if gridS.CellSize.Y.Offset ~= sh then
			gridS.CellSize = UDim2.fromOffset(gridS.CellSize.X.Offset, sh)
		end
		local leftLimit = rootH - (U.thumbZonePx / s) * LEFT_THUMB_KEEP
		local capL = math.max(1, math.floor((leftLimit - leftTop + COL_PAD) / step))
		-- HUD-SWAP (the manager, 2026-12-02): left block order. One column (desktop, tablet): UPGRADES, SHOP, PETS with SPEED beside UPGRADES.
		-- Wrapped to two columns (phones): SHOP, UPGRADES | PETS, SPEED (SPEED is the next grid cell, see the chip below). Counts the slots WANTED
		-- (not the shown ones), so a fight hiding the slots does not move anything.
		local nL = 0
		for name, t in pairs(tiles) do
			if (SIDE[name] or "L") == "L" and t.wanted and t.holder.Parent == tilesRow then
				nL += 1
			end
		end
		if not Kit.isMouse() and rootH < 500 and nL > 2 then
			capL = math.min(capL, 2) -- a phone (design height under 500) always shows the block as two columns: SHOP, UPGRADES | PETS, SPEED
		end
		tilesGrid.FillDirectionMaxCells = capL
		leftWrapped = nL > capL
		for name, ord in pairs(if leftWrapped then { shop = 10, upgrades = 13, pets = 16 } else { upgrades = 9, shop = 10, pets = 16 }) do
			local lt = tiles[name]
			if lt and lt.holder.LayoutOrder ~= ord then
				lt.holder.LayoutOrder = ord
			end
		end
		-- REL-HUD-5 (the manager, 2026-12-01: on desktop keep the buttons on the left and right edges but centred, so the players list and
		-- Roblox's chat never cover them): with a mouse the left block is centred on the screen's height, like the right column. It never
		-- rises above its phone place (under the counters and the save chip) nor sinks below its limit. Phones and tablets keep leftTop.
		if Kit.isMouse() then
			local colHL = math.max(1, math.min(nL, capL)) * step - COL_PAD
			leftTop = math.clamp(rootH / 2 - colHL / 2, leftTop, math.max(leftTop, leftLimit - colHL))
		end
		tilesRow.Position = UDim2.fromOffset(cx, leftTop)
		-- REL-HUD-3: the Run Speed chip: one cell hung just right of the left block, level with the SHOP tile (SPEED-ROW, 2026-12-02; was UPGRADES) (no new column, no wrap)
		if tilesRowC then
			local list = {}
			for name, t in pairs(tiles) do
				if SIDE[name] == "L" and t.holder.Parent == tilesRow and t.holder.Visible then
					table.insert(list, t)
				end
			end
			table.sort(list, function(a, b)
				return a.holder.LayoutOrder < b.holder.LayoutOrder
			end)
			local ncolsL = math.max(1, math.ceil(#list / capL))
			if leftWrapped then
				-- the next free grid cell: after the last shown tile, filling down then to the next column; centred on that cell
				local col, row = math.floor(#list / capL), #list % capL
				local chipW = gridC.CellSize.X.Offset
				tilesRowC.Position = UDim2.fromOffset(cx + col * (natCell + COL_PAD) + math.max(0, (natCell - chipW) / 2), leftTop + row * step)
			else
				local row = 0
				for i, t in ipairs(list) do
					if t == tiles[CHIP_BESIDE] then
						row = (i - 1) % capL
					end
				end
				tilesRowC.Position = UDim2.fromOffset(cx + ncolsL * natCell + (ncolsL - 1) * COL_PAD + 4, leftTop + row * step)
			end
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


-- REL-CONSOLE (2026-12-01): the selection inside a modal survives a rebuild (refresh) by its path of (name, n-th of that name) from the frame.
local function selPath(obj: Instance, root: Instance): { { any } }?
	local path = {}
	local c = obj
	while c and c ~= root do
		local parent = c.Parent
		if not parent then
			return nil
		end
		local n = 0
		for _, sib in ipairs(parent:GetChildren()) do
			if sib.Name == c.Name then
				n += 1
			end
			if sib == c then
				break
			end
		end
		table.insert(path, 1, { c.Name, n })
		c = parent
	end
	return if c == root then path else nil
end
local function fromPath(root: Instance, path: { { any } }?): Instance?
	if not path then
		return nil
	end
	local c = root
	for _, step in ipairs(path) do
		local n, found = 0, nil
		for _, sib in ipairs(c:GetChildren()) do
			if sib.Name == step[1] then
				n += 1
				if n == step[2] then
					found = sib
					break
				end
			end
		end
		if not found then
			return nil
		end
		c = found
	end
	return c
end

-- M5 P4: the body height a modal can show without scrolling (design px), for screens that size a list to the screen.
function Hud.modalRoom(): number
	local root = handle and handle.root
	local s = Kit.scale()
	local h = if root and root.AbsoluteSize.Y > 0 then root.AbsoluteSize.Y / s else U.designH
	local ins = Kit.safeInsets()
	return math.max(160, h - ins.top - ins.bottom - 2 * (U.modalMarginPx or 8)) - Hud.headerH() - 2 * U.panelPad
end

-- REL-UI-5: a modal header's height (design px). On touch the X's face must stay a full touch target (Kit.minDesign(U.touchMin)) AND keep the
-- small gap to the header's edges with its lip, so the header grows by the gap, outlines and lip there; with a mouse it stays as it was.
function Hud.headerH(): number
	local base = math.max(U.header, Kit.minDesign(U.touchMin) + 8)
	if Kit.isMouse() then
		return base
	end
	local g, o = Hud.closeGap()
	return math.max(base, math.ceil(Kit.minDesign(U.touchMin) + 2 * g + 2 * o + U.lipPx))
end

-- REL-UI-5: the close button's gap to the header's edges (design px) and the button outline in design px (UIStroke is screen px)
function Hud.closeGap(): (number, number)
	return (U.closeGapPx or U.gap / 2), U.outlinePx / math.max(Kit.scale(), 0.01)
end

function Hud.modal(name: string, p)
	local m = { name = name, params = p, callbacks = {}, builder = nil, opened = false, queued = false }
	local function header(): number
		return Hud.headerH()
	end

	-- REL-UI-SMALL-3: a tap on a HUD tile's catcher while this screen is open (checks call it directly: a script cannot press a button)
	function m.tileTap(tname: string)
		if not m.opened or p.dismiss == false or p.stack == true or not SWITCH_FROM[name] then
			return false
		end
		local t = tiles[tname]
		local own = string.lower(name) == tname
		m.close()
		if not own and t and t.press then
			t.press()
		end
		return true
	end

	local function destroyUi()
		if m.catchConns then
			for _, c in ipairs(m.catchConns) do
				c:Disconnect()
			end
			m.catchConns, m.catchers = nil, nil
		end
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
		-- REL-UI-5 (the manager, 2026-11-30: "the x buttons on mobile to close UI's are not have a gap on the bottom cleanly"): the X was
		-- hh - 8 tall and centred, so its lip (U.lipPx below the face) and outline ran 1 px past the header's bottom edge. The face is now
		-- sized so the face's outline, the face, the lip and the lip's outline sit inside the header with the kit's small gap (half U.gap)
		-- above and below, and the same gap to the right edge. Outlines are screen px, so they count / scale in design px.
		local g, o = Hud.closeGap()
		local xs = math.max(16, math.floor(hh - 2 * g - 2 * o - U.lipPx))
		m.xbtn.root.Size = UDim2.fromOffset(xs, xs)
		m.xbtn.root.AnchorPoint = Vector2.new(1, 0)
		m.xbtn.root.Position = UDim2.new(1, -math.ceil(g + o), 0, math.ceil(g + o))
		-- REL-UI-4 (the manager: "the upgrade should show cash at the top next to the header. maybe near the x"): the cash plate sits left of
		-- the X, centred on the header, as tall as the header allows with the same gap; the title stops short of it
		local reserve = xs + math.ceil(g + o) + 8
		if m.cashPlate then
			local ch = math.max(20, math.min(Counters.height(), math.floor(hh - 2 * g - 2 * o)))
			Counters.sizeHeaderCash(m.cashPlate, ch)
			m.cashPlate.AnchorPoint = Vector2.new(1, 0.5)
			m.cashPlate.Position = UDim2.new(1, -reserve - 4, 0.5, 0)
			reserve += 4 + Counters.headerCashWidth(ch) + 8
		end
		m.title.Size = UDim2.new(1, -(m.title.Position.X.Offset + reserve), 1, 0) -- from wherever the screen put the title (a corner icon moves it)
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
			local edge = math.max(4, Kit.edgePad()) -- room for the outlines and lips at the body's edges, which a scrolling frame clips (REL-UI-3: the outline is screen px, so more design px on a phone)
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

	-- REL-CONSOLE: where the gamepad selection goes after a build: the same element again (a refresh), else the screen's focus, else the
	-- first button in the body, else the X. Only while a gamepad is in use (Kit.padSelect); mouse and touch players see no highlight.
	function m.padFocus(path)
		if not m.frame or not Kit.padActive() then
			return
		end
		local again = fromPath(m.frame, path)
		local want = if again and Kit.padStop(again) then again else nil
		local cur = GuiService.SelectedObject
		if not want and cur and cur:IsDescendantOf(m.frame) and Kit.padStop(cur) then
			return -- the screen already chose (Upgrades' first row): keep it
		end
		for _, f in ipairs({ m.focus or false, m.buildFocus or false }) do
			if not want and f and f.Parent and f:IsDescendantOf(m.frame) and Kit.padStop(f) then
				want = f
			end
		end
		want = want or Kit.padFirst(m.body) or (m.xbtn and m.xbtn.root.Visible and m.xbtn.face or nil) or Kit.padFirst(m.frame)
		if want then
			Kit.padSelect(want)
		end
	end
	function m.padDefault(): GuiObject?
		if not m.frame then
			return nil
		end
		for _, f in ipairs({ m.focus or false, m.buildFocus or false }) do
			if f and f.Parent and f:IsDescendantOf(m.frame) and Kit.padStop(f) then
				return f
			end
		end
		return Kit.padFirst(m.body) or (m.xbtn and m.xbtn.root.Visible and m.xbtn.face or nil)
	end

	local function build(animate: boolean?)
		local sel = GuiService.SelectedObject
		local path = if sel and m.frame and sel:IsDescendantOf(m.frame) then selPath(sel, m.frame) else nil
		m.padPath = path
		destroyUi()
		local frame = Instance.new("Frame")
		frame.Name = "Modal_" .. name
		frame.BackgroundTransparency = 1
		frame.Size = UDim2.fromScale(1, 1)
		frame.ZIndex = p.stack and 2 or 1
		-- REL-CONSOLE: the stick and the D-pad stay inside an open screen (never wander onto the HUD slots or a screen under it)
		frame.SelectionGroup = true
		frame.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
		frame.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
		frame.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
		frame.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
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
		-- DIM-EDGES-1 (the manager's phone, 2026-12-02: "the grey bars when opening any menu ... don't cover the edges fully"): this ScreenGui lays
		-- its root out inside the device safe area (the notch strips) and below the top bar, so a dim sized to the root left bright strips there.
		-- The dim overhangs the root by DIM_BLEED design px on every side (nothing clips it; the screen is the only edge), which reaches the
		-- notch strips and the top bar area on any device. The panel and the buttons stay in the safe area: only this layer overhangs.
		dim.Position = UDim2.fromOffset(-DIM_BLEED, -DIM_BLEED)
		dim.Size = UDim2.new(1, 2 * DIM_BLEED, 1, 2 * DIM_BLEED)
		dim.Parent = frame
		dim.Activated:Connect(function()
			if p.dismiss ~= false then
				m.close()
			end
		end)
		-- REL-UI-SMALL-3 (the manager, 2026-12-01: "fix the three small things"; a tap on another HUD tile only closed the open screen and a
		-- second tap was needed): the dim covers the tiles, so each screen tile gets an invisible catcher over its cell, above the dim and
		-- under the panel. A tap on it closes this screen and then presses the tile exactly as a tap on the tile does (its own tile only closes).
		-- Only a dismissible, non-stacked screen from the screen slots has them: a confirm card (stacked, with its own full dim above this
		-- one) and any other modal keep the plain close, so a tile never acts through a card. Hidden tiles (a fight) get no catcher.
		if p.dismiss ~= false and p.stack ~= true and SWITCH_FROM[name] then
			m.catchConns = {}
			m.catchers = {}
			local function placeCatcher(tname: string, t)
				local c = m.catchers[tname]
				if not c or not c.Parent or not t.holder.Parent then
					return
				end
				local s = math.max(Kit.scale(), 0.01)
				local vis = t.wanted and t.holder.Visible and t.holder.AbsoluteSize.X > 0
				local px, py = (t.holder.AbsolutePosition.X - frame.AbsolutePosition.X) / s, (t.holder.AbsolutePosition.Y - frame.AbsolutePosition.Y) / s
				local w, h = t.holder.AbsoluteSize.X / s, t.holder.AbsoluteSize.Y / s
				if c.Visible ~= vis then
					c.Visible = vis
				end
				if c.Position.X.Offset ~= px or c.Position.Y.Offset ~= py then
					c.Position = UDim2.fromOffset(px, py)
				end
				if c.Size.X.Offset ~= w or c.Size.Y.Offset ~= h then
					c.Size = UDim2.fromOffset(w, h)
				end
			end
			for tname, t in pairs(tiles) do
				if SCREEN_SLOT[tname] then
					local c = Instance.new("TextButton")
					c.Name = "TileCatcher_" .. tname
					c.Text = ""
					c.AutoButtonColor = false
					c.Selectable = false
					c.BorderSizePixel = 0
					c.BackgroundTransparency = 1
					c.ZIndex = 2
					c.Parent = frame
					m.catchers[tname] = c
					c.Activated:Connect(function()
						m.tileTap(tname)
					end)
					placeCatcher(tname, t)
					for _, prop in ipairs({ "AbsolutePosition", "AbsoluteSize", "Visible" }) do
						table.insert(m.catchConns, t.holder:GetPropertyChangedSignal(prop):Connect(function()
							placeCatcher(tname, t)
						end))
					end
				end
			end
			-- the tiles move on their own (hops, a resize when a screen opens): follow them every frame while this screen is up (6 tiles, writes only on change)
			table.insert(m.catchConns, RunService.Heartbeat:Connect(function()
				for tname, t in pairs(tiles) do
					placeCatcher(tname, t)
				end
			end))
			table.insert(m.catchConns, frame:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
				for tname, t in pairs(tiles) do
					placeCatcher(tname, t)
				end
			end))
		end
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
		m.cashPlate = if p.cash then Counters.headerCash(head) else nil -- REL-UI-4: p.cash = the player's cash, live, left of the X
		local body = Instance.new("Frame")
		body.Name = "Body"
		body.BackgroundTransparency = 1
		body.Size = UDim2.new(1, -2 * U.panelPad, 1, -(U.header + 2 * U.panelPad))
		body.ZIndex = 3
		body.Parent = panel
		m.body = body
		body.Size = UDim2.new(1, -2 * U.panelPad, 0, 0)
		body.AutomaticSize = Enum.AutomaticSize.None
		local contentH, built = m.builder(body, m)
		m.contentH = contentH or 100
		m.buildFocus = if typeof(built) == "Instance" and built:IsA("GuiObject") then built else nil -- REL-CONSOLE: a builder's second answer is its focus (DropConfirm: CANCEL)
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
		-- REL-CONSOLE: was `focus and <gamepad only device>` (a console with no keyboard, and only for the screens that passed a focus): now every
		-- screen gets a selection whenever the gamepad is the input in use, on the next frame (after the layout has sizes)
		local path = m.padPath
		task.defer(function()
			if m.opened and m.frame then
				m.padFocus(path)
			end
		end)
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
				-- REL-CONSOLE: a rebuild destroys the selected button; the same one in the new tree is selected again
				local path = m.padPath
				task.defer(function()
					if m.opened and m.frame then
						m.padFocus(path)
					end
				end)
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
		-- REL-CONSOLE: the selection leaves with the screen (the D-pad shortcuts work again); a screen still open under it takes it back
		if m.frame then
			Kit.padClear(m.frame)
		end
		local under = modalStack[#modalStack]
		if under and under.opened and under.frame then
			task.defer(function()
				if under.opened and under.frame and GuiService.SelectedObject == nil then
					under.padFocus(nil)
				end
			end)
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

-- Wrapped, scrolling text. M6 TXT (the manager, 2026-11-30: "if something is just text it should be transparent"; TEAM CALL M6-TXT-1): by
-- default NO box: the words are white with the kit's ink outline (the heavy face) straight on the panel, in a transparent holder of the
-- same size (Kit.Bare). p.well = true keeps the old white well with plain ink body text, for a caller that needs the fill.
-- p: size, position, text, textSize, name, well. Measure the text for its height with Kit.measure(text, size, width, p.well == true).
function Hud.textBox(parent: Instance, p)
	local well
	if p.well then
		well = Kit.Plate(parent, { name = p.name or "TextBox", fill = C.white, size = p.size, position = p.position, textWell = true, outline = U.wellOutlinePx }) -- M5 P4: a clean text well (no studs under text)
	else
		well = Kit.Bare(parent, { name = p.name or "TextBox", size = p.size, position = p.position })
	end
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
	local label
	if p.well then
		label = Kit.Text(sf, { name = "Text", text = p.text or "", size = p.textSize or TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, sizeU = UDim2.new(1, -8, 0, 0) })
	else
		label = Kit.Text(sf, { name = "Text", text = p.text or "", size = p.textSize or TY.small, align = Enum.TextXAlignment.Left, sizeU = UDim2.new(1, -8, 0, 0) })
	end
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
	local home = if side == "R" then tilesRowR elseif side == "S" then tilesRowS elseif side == "C" then tilesRowC else tilesRow
	local ib = Kit.IconButton(home, { name = "Tile_" .. name, icon = opts.icon or SLOT_ICON[name] or name, fill = slotColour(fillName), text = text, quiet = HUDC.QUIET ~= false })
	-- REL-CARRY-2: the Sell row always reads SELL (right, next to the right column) then DROP to its left, whatever order is passed
	ib.holder.LayoutOrder = if side == "R" then RIGHT_ORDER[name] or 9 elseif side == "S" then (if name == "sell" then 1 elseif name == "drop" then 2 else 9) else math.floor(order * 10 + 0.5)
	ib.label:GetPropertyChangedSignal("TextBounds"):Connect(function()
		task.defer(Hud.sizeTiles)
	end)
	local function press()
		-- REL-PT-6 (the new-user playtest, 2026-11-30: the REBIRTH tile "does nothing visible" during the tutorial; not reproduced in code): a
		-- screen tile never answers with silence. When nothing was open before the press and no screen is open 0.35 s after it, the tile shakes
		-- and a toast says why in the skin's words (Names.ui.reasons.restricted, "Not right now.")
		local wasOpen = Hud.modalShowing()
		task.spawn(fn)
		if SCREEN_SLOT[name] and not wasOpen then
			task.delay(0.35, function()
				if tiles[name] == nil or tiles[name].holder ~= ib.holder or not ib.holder.Parent or Hud.modalShowing() then
					return
				end
				Hud.silentTaps = (Hud.silentTaps or 0) + 1
				Kit.shake(ib.button.face, 6, 2)
				local okT, Toasts = pcall(function()
					return require(script.Parent.Toasts)
				end)
				local why = (N.ui.reasons and (N.ui.reasons.restricted or N.ui.reasons.generic)) or ""
				if okT and type(Toasts) == "table" and type(Toasts.show) == "function" and why ~= "" then
					Toasts.show(why, "warn")
				end
			end)
		end
	end
	ib.button.onActivated(press)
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
	local t = { homeOrder = ib.holder.LayoutOrder, holder = ib.holder, button = ib.button, barBack = ib.barBack, bar = ib.bar, label = ib.label, icon = ib.icon, icons = { [opts.icon or SLOT_ICON[name] or name] = ib.icon }, wanted = true, scaleConn = { Disconnect = function() end } }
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
	t.press = press -- REL-UI-SMALL-3: an open screen's tile catcher presses the tile through here (the same path as a tap on it)
	tiles[name] = t
	if name == "rewards" then
		task.defer(Hud.playtimeChip) -- PTR-3: the countdown chip hangs on the Rewards slot (hidden until the server's State says the feature is on)
	end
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
	-- REL-CARRY-2: the Sell row (SELL, DROP side by side) takes cells only as wide as ITS labels and the face (+8), so the pair stays
	-- clear of the zone strip on a small phone (640 x 300: two 104-wide cells reached into it)
	local cellS = px + 8
	local cellC = px + 8
	for name, t in pairs(tiles) do
		local bx = t.label and t.label.TextBounds.X or 0
		if bx > 0 then
			if SIDE[name] ~= "C" then
				cell = math.max(cell, math.ceil(bx / s) + 4) -- (the chip's own words size only the chip: REL-HUD-3)
			end
			if SIDE[name] == "S" then
				cellS = math.max(cellS, math.ceil(bx / s) + 4)
			elseif SIDE[name] == "C" then
				cellC = math.max(cellC, math.ceil(bx / s) + 4) -- REL-HUD-3: the chip is as wide as its own label (SPEED), not UPGRADES
			end
		end
	end
	cellS = math.min(cellS, cell)
	for _, word in ipairs(chipWords) do
		-- REL-HUD-3: the chip is sized for its longest word (SPEED / CARRY SPEED), so the label switch never moves or resizes it
		cellC = math.max(cellC, math.ceil(Kit.measure(word, Skin.Tokens.type.small, 100000).X) + 4)
	end
	if not (tilesGrid and gridR and gridS) then
		return
	end
	for _, g in ipairs({ tilesGrid, gridR, gridS, gridC }) do
		g.CellSize = UDim2.fromOffset(if g == gridS then cellS elseif g == gridC then cellC else cell, px + U.lipPx + Kit.iconLabelH() + 8) -- M5 P4: the label box follows the text floor
	end
	for name, t in pairs(tiles) do
		t.setSize(px, if SIDE[name] == "S" then cellS elseif SIDE[name] == "C" then cellC else cell)
		for _, ic in pairs(t.icons or {}) do
			if ic ~= t.icon and t.icon then
				ic.Size = t.icon.Size -- the second icon of a switching slot follows the first (setSize resizes only that one)
			end
		end
	end
	Hud.linkPad()
	place()
end

local padExtra: (() -> GuiObject?)? = nil
local padSkip: (() -> GuiObject?)? = nil -- REL-CONSOLE: the tutorial's Skip
local padFirstTile: GuiObject? = nil

-- M3-38 gamepad order, M6 UI-0: two columns. D-pad up/down walk a column in LayoutOrder; left/right cross to the other column at the same
-- height (the last slot when that column is shorter). The Sell slot (left of the right column) is the right column's first stop.
-- Re-linked whenever the slots change size or visibility.
function Hud.linkPad()
	local colL, colR, colS = {}, {}, {}
	local chip = nil -- REL-HUD-3: the Run Speed chip is on no column's walk: UPGRADES' right and the chip's left reach each other
	for name, t in pairs(tiles) do
		if t.holder and t.holder.Parent and t.holder.Visible and t.button and t.button.face then
			local par = t.holder.Parent -- the column it is in now (a slot with no room sits in the left one)
			if par == tilesRowC then
				chip = t
			else
				table.insert(if par == tilesRowR then colR elseif par == tilesRowS then colS else colL, t)
			end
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
	if chip and leftWrapped then
		table.insert(colL, chip) -- HUD-SWAP: wrapped (phones) SPEED is the last cell of the left grid: SHOP, UPGRADES, PETS, SPEED
		chip = nil
	end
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
	-- REL-CARRY-2: the Sell row is SELL then DROP to its left (LayoutOrder order, right to left on screen)
	sort(colS)
	for i, t in ipairs(colS) do
		local f = t.button.face
		f.NextSelectionRight = if i > 1 then colS[i - 1].button.face else face(colR, 1)
		f.NextSelectionLeft = if colS[i + 1] then colS[i + 1].button.face else face(colL, 1)
		f.NextSelectionDown = colR[2] and colR[2].button.face or nil
		f.NextSelectionUp = nil
	end
	if #colS > 0 and colL[1] then
		colL[1].button.face.NextSelectionRight = colS[#colS].button.face -- the nearest cell of the row
	end
	if chip then
		-- REL-HUD-3: a gamepad reaches it from the tile it sits beside (UPGRADES since HUD-SWAP, one-column block) with D-pad right (and L1 then A is the same as for any slot); left or up and down leave it
		local up = tiles[CHIP_BESIDE]
		local cf = chip.button.face
		cf.NextSelectionLeft, cf.NextSelectionRight, cf.NextSelectionUp, cf.NextSelectionDown = nil, nil, nil, nil
		if up and up.holder.Visible and up.holder.Parent == tilesRow then
			cf.NextSelectionLeft = up.button.face
			up.button.face.NextSelectionRight = cf
		end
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
	-- REL-CONSOLE: the tutorial's Skip (Hud.setPadSkip) is a second extra, right of the banner (or alone when no banner shows).
	local extras: { GuiObject } = {}
	for _, getter in ipairs({ padExtra, padSkip }) do
		if getter then
			local ok, f = pcall(getter)
			if ok and typeof(f) == "Instance" and f:IsA("GuiObject") and f.Parent and Kit.padDrawn(f) then
				table.insert(extras, f)
			end
		end
	end
	for i, extra in ipairs(extras) do
		extra.NextSelectionLeft = extras[i - 1]
		extra.NextSelectionRight = extras[i + 1]
	end
	local extra = extras[1]
	if extra and #list > 0 then
		for _, e in ipairs(extras) do
			e.NextSelectionDown = (colL[1] or colR[1]).button.face
		end
		if colL[1] then
			colL[1].button.face.NextSelectionUp = extra
		end
		if colR[1] then
			colR[1].button.face.NextSelectionUp = extras[#extras]
		end
	elseif #list > 0 then
		if colL[1] then
			colL[1].button.face.NextSelectionUp = nil
		end
		if colR[1] then
			colR[1].button.face.NextSelectionUp = nil
		end
	end
	padFirstTile = if colL[1] then colL[1].button.face elseif colR[1] then colR[1].button.face else nil
end

-- REL-CONSOLE (2026-12-01; TEAM CALL CONSOLE-1): the gamepad's way onto the HUD. Gamepad L1 ("menu", Input.BINDINGS) puts the selection on the first
-- slot (top of the left column): the D-pad or the stick walks the slots (Hud.linkPad), A opens one, B or L1 again leaves. Off while a fight plate
-- shows (the slots are hidden then) and while a screen is open (that screen holds the selection).
function Hud.padMenu(): boolean
	local sel = GuiService.SelectedObject
	if sel and Hud.padOnHud(sel) then
		Kit.padClear(nil)
		return false
	end
	local topM = modalStack[#modalStack]
	if topM and #modalStack == 1 and SWITCH_FROM[topM.name] and topM.params.dismiss ~= false and topM.params.stack ~= true then
		-- REL-UI-SMALL-3: L1 with a screen open leaves it for the HUD menu, so the next A on a slot switches screens in two presses (a mouse or
		-- touch player does it in one tap); a confirm card on top (stacked) or any other modal keeps the selection and does not leave
		topM.close()
	end
	if modalStack[#modalStack] then
		local top = modalStack[#modalStack]
		if top.frame and not (sel and sel:IsDescendantOf(top.frame)) then
			top.padFocus(nil)
		end
		return false
	end
	Hud.linkPad()
	local first = padFirstTile
	if first and Kit.padStop(first) then
		local ok = pcall(function()
			GuiService.SelectedObject = first -- L1 is a gamepad press: select even if the last input read as another kind
		end)
		return ok and GuiService.SelectedObject == first
	end
	return false
end

-- true when obj is one of the HUD's own selectable things (a slot, the banner, the tutorial's Skip): B leaves the HUD menu
function Hud.padOnHud(obj: Instance?): boolean
	if not obj then
		return false
	end
	for _, col in ipairs({ tilesRow, tilesRowR, tilesRowS, tilesRowC }) do
		if col and obj:IsDescendantOf(col) then
			return true
		end
	end
	for _, getter in ipairs({ padExtra, padSkip }) do
		if getter then
			local ok, f = pcall(getter)
			if ok and typeof(f) == "Instance" and (obj == f or obj:IsDescendantOf(f)) then
				return true
			end
		end
	end
	return false
end

-- REL-CONSOLE: gamepad B, in one place. A registered back handler first (the tutorial's skip question: fn() -> true when it took the press),
-- then the top screen closes, else B leaves the HUD menu. Returns what it did ("handler" | "close" | "menu" | nil).
local backFns = {}
function Hud.onPadBack(fn: () -> boolean)
	table.insert(backFns, fn)
end
function Hud.padBack(): string?
	for i = #backFns, 1, -1 do
		local ok, took = pcall(backFns[i])
		if ok and took == true then
			return "handler"
		end
	end
	if Hud.closeTop() then
		return "close"
	end
	if Hud.padOnHud(GuiService.SelectedObject) then
		Kit.padClear(nil)
		return "menu"
	end
	return nil
end

-- the open screen on top (checks): the modal object, or nil
function Hud.topModal()
	return modalStack[#modalStack]
end

function Hud.setPadSkip(fn: (() -> GuiObject?)?)
	padSkip = fn
	Hud.linkPad()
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

-- REL-HUD-3: the words the chip may show (Ui/Upgrades: Run Speed, Carry Speed); the chip's cell fits the longest
function Hud.setChipWords(list: { string })
	chipWords = list
	Hud.sizeTiles()
end

-- REL-HUD-3: switch a slot's label and icon (the chip: SPEED + run shoe, CARRY SPEED + fast-carry). The icons are made once and toggled.
function Hud.setSlotFace(name: string, text: string, iconKey: string?)
	local t = tiles[name]
	if not t then
		return
	end
	if t.label.Text ~= text then
		t.label.Text = text
	end
	if iconKey and t.icons[iconKey] == nil then
		local id = Skin.Icons[iconKey]
		if id and id ~= 0 then
			local ref = t.icon
			local ic = Kit.Icon(t.button.face, iconKey, { name = "Icon_" .. iconKey, size = ref and ref.Size.X.Offset or U.iconBtnIconPx, position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5) })
			ic.ZIndex = 4
			Kit.tilt(ic, FUN.TILE.TILT_DEG)
			t.icons[iconKey] = ic
		end
	end
	for k, ic in pairs(t.icons) do
		ic.Visible = (k == iconKey)
	end
	if iconKey and t.icons[iconKey] == nil and t.icon then
		t.icon.Visible = true -- no art for that key yet: the first icon stays rather than an empty face
	end
end

-- REL-HUD-3: show or hide a slot the owning screen decides about (the Run Speed chip); the fight rule still hides it while a fight shows
function Hud.slotVisible(name: string, v: boolean)
	local t = tiles[name]
	if t then
		t.setVisible(v)
	end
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

-- ---------------------------------------------------------------- PTR-3: the playtime countdown chip beside the Rewards slot
-- (requirements/playtime-rewards.md 6.1) A Kit.Chip hung to the LEFT of the Rewards tile, vertically centred on its face, its right edge CHIP_GAP
-- from the face: the stopwatch and the time to the next gift (3:12; 1h 5m from an hour); when a gift is ready it is cash green, reads GIFT! and
-- hops on the shared 3.0 s beat; while the clock is paused the icon and time are greyed and frozen. Everything comes from Ui/Playtime (the
-- server's State): no State, a State that says off, the tutorial, a fight, all 8 claimed, or another slot in the chip's place (the Sell / DROP
-- column, a wrapped column) hide it; with the feature off it is never built visible. A tap opens Rewards on the PLAYTIME tab (the touch floor
-- is the Hit area's, as every Kit button; the chip is not a gamepad stop: L1 reaches Rewards as today).
local chipGen, chipUnsub = 0, nil
local PTCFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")).UiScreens.PLAYTIME

function Hud.playtimeChip()
	local t = tiles.rewards
	if not t or not t.holder.Parent then
		return nil
	end
	for _, nm in ipairs({ "PlaytimeChipAnchor", "PlaytimeChipHit" }) do
		local old = t.holder:FindFirstChild(nm)
		if old then
			old:Destroy()
		end
	end
	if chipUnsub then
		chipUnsub()
		chipUnsub = nil
	end
	chipGen += 1
	local gen = chipGen
	local CH = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")).UiScreens.CHIP
	local anchor = Instance.new("Frame")
	anchor.Name = "PlaytimeChipAnchor"
	anchor.BackgroundTransparency = 1
	anchor.Size = UDim2.fromOffset(0, 0)
	anchor.ZIndex = 6
	anchor.Visible = false
	anchor.Parent = t.holder
	local chip, label = Kit.Chip(anchor, { name = "PlaytimeChip", fill = C.white, text = "", height = CH.H, size = TY.small, textColor = C.ink, anchor = Vector2.new(1, 0.5), position = UDim2.fromOffset(0, 0) })
	chip.ZIndex = 6
	label.ZIndex = 8
	local pad = label:FindFirstChildOfClass("UIPadding")
	if pad then
		pad.PaddingLeft = UDim.new(0, 4 + CH.ICON + 2)
	end
	local icon = Kit.Icon(chip, "timer", { name = "Icon", size = CH.ICON, position = UDim2.fromOffset(4, (CH.H - CH.ICON) / 2) })
	icon.ZIndex = 9
	local hit = Instance.new("TextButton")
	hit.Name = "PlaytimeChipHit"
	hit.Text = ""
	hit.AutoButtonColor = false
	hit.BackgroundTransparency = 1
	hit.BorderSizePixel = 0
	hit.Selectable = false
	hit.AnchorPoint = Vector2.new(1, 0.5)
	hit.ZIndex = 10
	hit.Visible = false
	hit.Parent = t.holder
	local ready, shown = false, false
	local function dimIcon(on: boolean)
		if icon:IsA("ImageLabel") then
			icon.ImageTransparency = if on then 0.55 else 0
		else
			icon.BackgroundTransparency = if on then 0.55 else 0
		end
	end
	local function overlapsTile(): boolean
		local a0 = chip.AbsolutePosition
		local a1 = a0 + chip.AbsoluteSize
		for _, ot in pairs(tiles) do
			if ot ~= t and ot.holder.Parent and ot.holder.Visible then
				local b0 = ot.holder.AbsolutePosition
				local b1 = b0 + ot.holder.AbsoluteSize
				if a0.X < b1.X and a1.X > b0.X and a0.Y < b1.Y and a1.Y > b0.Y then
					return true
				end
			end
		end
		return false
	end
	local function layout()
		if not anchor.Parent then
			return
		end
		local r = t.button.root
		local px = r.Position.X.Offset - PTCFG.CHIP_GAP
		local py = r.Position.Y.Offset + r.Size.Y.Offset / 2
		anchor.Position = UDim2.fromOffset(px, py)
		local s = math.max(Kit.scale(), 0.01)
		local w, h = chip.AbsoluteSize.X / s, chip.AbsoluteSize.Y / s
		local want = Kit.minDesign(U.touchMin)
		hit.Size = UDim2.fromOffset(math.max(w, want) + 2, math.max(h, want))
		hit.Position = UDim2.fromOffset(px + 2, py)
	end
	local function refresh()
		if gen ~= chipGen or not anchor.Parent then
			return
		end
		local v = Playtime.view()
		local words = N.ui.playtime or {}
		local want = v.enabled and not v.held and not v.allClaimed
		local isReady = want and v.readyCount > 0
		if want then
			label.Text = if isReady then (words.chipReady or "") else Playtime.fmt.countdown(v.nextIn or 0)
			local fillC = if isReady then C.cashGreen else C.white
			chip.BackgroundColor3 = fillC
			local inset = chip:FindFirstChild("Inset")
			local edge = inset and inset:FindFirstChild("Edge")
			if edge then
				edge.Color = Kit.shade(fillC, U.insetShade or 0.82)
			end
			label.TextColor3 = if isReady then C.white else C.ink
			label.TextTransparency = if not isReady and not v.active then 0.45 else 0
			local ol = label:FindFirstChild("Outline")
			if isReady and not ol then
				Kit.outlineLabel(label)
			elseif ol then
				ol.Enabled = isReady
			end
			dimIcon(not isReady and not v.active)
		end
		layout()
		local visible = want and not Hud.fightShowing() and not overlapsTile()
		anchor.Visible = visible
		hit.Visible = visible
		if visible and isReady and not ready then
			Kit.badgeAppear(chip)
		end
		if visible and isReady then
			if not Kit.badgeHopping(chip) then
				Kit.badgeHop(chip)
			end
		else
			Kit.badgeStop(chip)
		end
		ready, shown = isReady == true, visible
	end
	hit.Activated:Connect(function()
		if not shown then
			return
		end
		Kit.emitSound("press", hit)
		Playtime.wantTab = "playtime"
		Hud.open("rewards")
	end)
	chip:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	t.button.root:GetPropertyChangedSignal("Position"):Connect(layout)
	t.button.root:GetPropertyChangedSignal("Size"):Connect(layout)
	t.holder:GetPropertyChangedSignal("Visible"):Connect(refresh)
	chipUnsub = Playtime.onChange(refresh)
	refresh()
	task.spawn(function()
		while gen == chipGen and anchor.Parent do
			task.wait(PTCFG.TICK_S)
			if gen ~= chipGen or not anchor.Parent then
				break
			end
			Playtime.poll()
			refresh()
		end
	end)
	Hud._chip = { anchor = anchor, chip = chip, label = label, icon = icon, hit = hit, refresh = refresh } -- for the checks
	return chip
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

-- REL-PT-1: the panels (and their headers) of the open modals, top of the stack last, for the overlays that must stay clear of them
-- (Ui/Tutorial's plate, arrow and Skip; the toasts). A modal that is closing is not open.
function Hud.openPanels(): { { panel: GuiObject, header: GuiObject?, name: string } }
	local out = {}
	for _, m in ipairs(modalStack) do
		if m.opened and m.frame and m.frame.Parent and m.frame.Visible and m.panel and m.panel.Parent then
			table.insert(out, { panel = m.panel, header = m.header, name = m.name })
		end
	end
	return out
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
		f.ZIndex = 0 -- M6 UI-FIX-1: below the Huss button (1) so its ring is drawn over a slot, under the hold bar (2)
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
	tilesRowC, gridC = column("TilesC", Vector2.zero, Enum.StartCorner.TopLeft) -- REL-HUD-3
	gridC.FillDirectionMaxCells = 1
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
	-- REL-HUD-3 (the manager: players "aren't finding the walk speed upgrade"): the Run Speed chip beside UPGRADES. Ui/Upgrades owns when it
	-- shows and its badge (Hud.slotVisible, Alerts rule `speed`); it opens the Upgrades screen at the Run Speed row (handler on "speed").
	Hud.tile("speed", N.ui.tiles.speed or "SPEED", 1.35, function()
		Hud.open("speed")
	end)
	do
		local sp = tiles.speed
		if sp then
			sp.wanted = false -- hidden until Upgrades says so (the tileAdded listener below runs it)
			sp.holder.Visible = false
		end
	end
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
			Hud.padBack()
		end
	end)
	-- REL-CONSOLE: the selection look, scroll-follow and the restore after a Robux prompt (Kit.startPad); L1 = the HUD menu (Input "menu")
	Kit.startPad(pg)
	task.spawn(function()
		local okI, Input = pcall(function()
			return require(script.Parent.Parent.Controllers.Input)
		end)
		if okI and type(Input) == "table" and type(Input.on) == "function" then
			Input.on("menu", function()
				Hud.padMenu()
			end)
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
	chipGen += 1 -- PTR-3: the chip's loop and its State subscription end with the HUD
	if chipUnsub then
		chipUnsub()
		chipUnsub = nil
	end
	Hud._chip = nil
	tilesRowR, tilesRowS, gridR, gridS = nil, nil, nil, nil
	tilesRowC, gridC = nil, nil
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
