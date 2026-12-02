--!nonstrict
-- Ui/Tutorial: the tutorial overlay (G15; m5-fun-ui.md 3.10; m5-design.md section 8). M5-T-2. Display only: it never decides a step.
--   The screen darkens (Config.Tutorial.DIM; 0.4 on the counter step) with a hard-stepped hole on the target (the target's bounds + 10 px, three
--   6 px rings at 15 / 30 / 45 percent of the dim, then the full dim), a white rim, a big yellow arrow bouncing at the hole, the speech plate at top
--   centre (the glove talks; ONE line), a progress strip, the Power goal chip, a small Skip with its confirm, the T3 ghost fill, the T14 reward card.
--   World steps do not darken: a 25 percent vignette (four edge bands) and, when the target is off screen, an edge pointer toward it; the tall voxel arrow
--   and its beacon belong to Controllers/Arrow (the controller aims it).
--   THE OVERLAY NEVER BLOCKS INPUT: every dim, rim, arrow and pointer frame is a plain Frame with Active = false (no button, nothing selectable); only
--   the Skip button, the skip confirm and the T14 CLAIM button are buttons. Holes are not cut out of anything: the dim is built AROUND them.
--
-- The spotlight API (Controllers/Tutorial calls it; screens may register their own targets with setTarget, this module registers defaults):
--   Tutorial.setTarget(name, getter)   getter() -> GuiObject | BasePart | Model | Vector3 | nil. Names (Config.Tutorial.STEPS[i].target; the controller splits
--                                      'a>b' into stages and passes 'a+b' whole): hussButton, holdBar, tile.<slot>, upgrades.strength, bossPanel.upgrade,
--                                      rewardCard (defaults here); bagPad, cashPad, emptySpot, placedBoss, bagBoss, fightBoss, powerGoal (the controller).
--   Tutorial.target(name) -> any?      the getter's answer now
--   Tutorial.show(spec)                spec = { kind = 'screen'|'world', target = 'a+b' | name | GuiObject | BasePart | Model | Vector3 | { items },
--                                      dim = 0..1, vignette = 0..1, line = string (filled) | nil, lineColor = 'normal'|'red', skip = boolean,
--                                      key = string? (a stable id of the target; a new key moves the hole in 0.25 s), arrow = boolean (default true on screen steps), chip = { have, need }?, progress = 0..1?, keepEdge = boolean? (leave
--                                      the screen edge undimmed: the fight's red flash lives there), noPlate = boolean? }
--   Tutorial.hide()                    removes everything at once (skip, completion)
--   Tutorial.pulse()                   the 45 s no-progress nudge: the plate shakes, the glove wobbles
--   Tutorial.complete()                a step is done: the rim flashes cashGreen, a small burst at the target, emits tut_done
--   Tutorial.ghost()                   T3: a ghost fill rises the hold bar to its yellow band and the band flashes
--   Tutorial.showReward(spec) / closeReward()   T14: the Kit.celebrate card with a CLAIM button; spec = { ribbon, big, sub, claimText }
--   Tutorial.onSkip(fn()) / onClaim(fn())      the confirm's SKIP press / the CLAIM press
--   Tutorial.build(parentGui?, override?) / destroy() / setViewport(vp, mouse)   (the checks build it into StarterGui at any size)
--   Tutorial.snapshot()                what is drawn (design px), for the checks
--   Tutorial.start(ctx)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local Tutorial = {}
Tutorial.AUTO_START = false

local T = Config.Funnel.TUT_UI
local RENDER_NAME = "HFB_TutorialOverlay"
-- TUT-PHONE-1: a phone is a touch layout at a small Kit scale (the kit's own size classes: Kit.isMouse() and Kit.scale()), not a new device test
local function isPhone(): boolean
	return not Kit.isMouse() and Kit.scale() <= T.PHONE_MAX_SCALE
end
local function P(key: string)
	if isPhone() then
		local v = T.PHONE[key]
		if v ~= nil then
			return v
		end
	end
	return T[key]
end
local ZI ={ DIM = 1, RIM = 3, GHOST = 4, ARROW = 6, PLATE = 8, SKIP = 9, CONFIRM = 20 }

local targets: { [string]: () -> any } = {}
local skipFns: { () -> () } = {}
local claimFns: { () -> () } = {}
local S = nil -- the built overlay (nil until build)

-- ---------------------------------------------------------------- targets

local function lazy(modName: string)
	local ok, m = pcall(function()
		return require(script.Parent[modName])
	end)
	return if ok then m else nil
end

local function hudRoot(): Instance?
	return Hud.root and Hud.root() or nil
end

local function tileGetter(slot: string): () -> any
	return function()
		local r = hudRoot()
		local holder = r and r:FindFirstChild("Tile_" .. slot, true)
		return holder and (holder:FindFirstChild("Button") or holder) or nil
	end
end

local function register(name: string, getter: () -> any)
	targets[name] = getter
end
register("hussButton", function()
	local HB = lazy("HussButton")
	return HB and HB.instance() or nil
end)
register("holdBar", function()
	local HBar = lazy("HussBar")
	local p = HBar and HBar.parts()
	return p and p.root or nil
end)
register("upgrades.strength", function()
	local r = hudRoot()
	return r and r:FindFirstChild("Row_strength", true) or nil
end)
register("bossPanel.upgrade", function()
	local r = hudRoot()
	local m = r and r:FindFirstChild("Modal_Boss", true)
	return m and m:FindFirstChild("Upgrade", true) or nil
end)
register("rewardCard", function()
	local r = hudRoot()
	return r and r:FindFirstChild("Celebrate", true) or nil
end)
local HIDDEN_OK = { holdBar = true } -- the bar's root is hidden until a hold: its rect is still where the ghost and the hole go

function Tutorial.setTarget(name: string, getter: () -> any)
	assert(typeof(name) == "string" and type(getter) == "function", "Ui/Tutorial.setTarget(name, getter)")
	targets[name] = getter
end

function Tutorial.target(name: string): any?
	local g = targets[name]
	if not g then
		local slot = string.match(name, "^tile%.(.+)$")
		if slot then
			g = tileGetter(slot)
		end
	end
	if not g then
		return nil
	end
	local ok, v = pcall(g)
	return if ok then v else nil
end

-- ---------------------------------------------------------------- geometry (design px in the overlay's root)

local function rootSize(): Vector2
	return S.root.AbsoluteSize / Kit.scale()
end

local function visibleChain(o: GuiObject, selfOk: boolean): boolean
	local cur: Instance? = o
	while cur and not cur:IsA("ScreenGui") do
		if cur:IsA("GuiObject") and not cur.Visible and not (selfOk and cur == o) then
			return false
		end
		cur = cur.Parent
	end
	return cur ~= nil and (cur :: ScreenGui).Enabled
end

local function guiRect(o: GuiObject)
	local s = Kit.scale()
	local p = (o.AbsolutePosition - S.root.AbsolutePosition) / s
	local sz = o.AbsoluteSize / s
	return { x0 = p.X, y0 = p.Y, x1 = p.X + sz.X, y1 = p.Y + sz.Y }
end

local function corners(cf: CFrame, size: Vector3)
	local out = {}
	for _, sx in ipairs({ -0.5, 0.5 }) do
		for _, sy in ipairs({ -0.5, 0.5 }) do
			for _, sz in ipairs({ -0.5, 0.5 }) do
				table.insert(out, (cf * CFrame.new(size.X * sx, size.Y * sy, size.Z * sz)).Position)
			end
		end
	end
	return out
end

local function distFromPlayer(p: Vector3): number?
	if Tutorial.testDist ~= nil then
		return Tutorial.testDist -- the checks (edit mode has no character): a number stands for the player's distance
	end
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	return if hrp then ((hrp :: BasePart).Position - p).Magnitude else nil
end

-- A world target (Vector3 / BasePart / Model) on the screen: { rect, world = true } on screen, { off = true, dir } off it (dir: unit vector in screen space).
local function worldDesc(tv)
	local cam = workspace.CurrentCamera
	if not cam then
		return nil
	end
	local s = Kit.scale()
	local pts, centre
	if typeof(tv) == "Vector3" then
		pts, centre = { tv }, tv
	elseif typeof(tv) == "Instance" and tv:IsA("BasePart") then
		pts, centre = corners(tv.CFrame, tv.Size), tv.Position
	elseif typeof(tv) == "Instance" and tv:IsA("Model") then
		local cf, size = tv:GetBoundingBox()
		pts, centre = corners(cf, size), cf.Position
	elseif type(tv) == "table" and type(tv.union) == "table" then
		-- TUT-FIX-2 (look review M4a): several world things as ONE hole (T1: the bag pad + the bag), the union of their projected bounds
		pts = {}
		local sum, n = Vector3.zero, 0
		for _, x in ipairs(tv.union) do
			local cf, size
			if typeof(x) == "Instance" and x:IsA("BasePart") then
				cf, size = x.CFrame, x.Size
			elseif typeof(x) == "Instance" and x:IsA("Model") then
				cf, size = x:GetBoundingBox()
			end
			if cf then
				for _, p in ipairs(corners(cf, size)) do
					table.insert(pts, p)
				end
				sum += cf.Position
				n += 1
			end
		end
		if n == 0 then
			return nil
		end
		centre = sum / n
	else
		return nil
	end
	local W, H = cam.ViewportSize.X, cam.ViewportSize.Y
	local minX, minY, maxX, maxY, front = math.huge, math.huge, -math.huge, -math.huge, 0
	for _, p in ipairs(pts) do
		local v = cam:WorldToViewportPoint(p)
		if v.Z > 0 then
			front += 1
			minX, minY, maxX, maxY = math.min(minX, v.X), math.min(minY, v.Y), math.max(maxX, v.X), math.max(maxY, v.Y)
		end
	end
	local cv = cam:WorldToViewportPoint(centre)
	local inView = cv.Z > 0 and cv.X >= 0 and cv.X <= W and cv.Y >= 0 and cv.Y <= H
	if front == 0 or not inView then
		-- TUT-ARROW-1: the direction in the CAMERA's space, so a target behind the player is still on the right side (left or right) and tilted
		-- toward the bottom edge ("turn around"), where a mirrored projection used to flip it
		local rel = cam.CFrame:PointToObjectSpace(centre)
		local d = Vector2.new(rel.X, -rel.Y)
		if rel.Z > 0 then
			d = Vector2.new(rel.X, math.abs(rel.Z))
		end
		if d.Magnitude < 1e-3 then
			d = Vector2.new(0, 1)
		end
		return { off = true, dir = d.Unit, world = true, dist = distFromPlayer(centre) }
	end
	local box = T.WORLD_BOX_PX * s
	local mx, my = (minX + maxX) / 2, (minY + maxY) / 2
	local w, h = math.max(maxX - minX, box), math.max(maxY - minY, box)
	-- TUT-FIX-1: viewport px -> the overlay root's space (the root's origin is the screen's with ScreenInsets None, so this is 0; it keeps the
	-- hole on its target if an engine ever lays the gui out inside an inset)
	local o = S.root.AbsolutePosition
	mx, my = mx - o.X, my - o.Y
	return { world = true, at = Vector2.new(mx / s, my / s), dist = distFromPlayer(centre), rect = { x0 = (mx - w / 2) / s, y0 = (my - h / 2) / s, x1 = (mx + w / 2) / s, y1 = (my + h / 2) / s } }
end

local function describe(tv, name: string?)
	if tv == nil then
		return nil
	end
	if typeof(tv) == "Instance" and tv:IsA("GuiObject") then
		if not visibleChain(tv, name ~= nil and HIDDEN_OK[name] == true) or tv.AbsoluteSize.X <= 0 or tv.AbsoluteSize.Y <= 0 then
			return nil
		end
		local r = guiRect(tv)
		local sz = rootSize()
		if r.x1 <= 0 or r.y1 <= 0 or r.x0 >= sz.X or r.y0 >= sz.Y then
			return nil
		end
		return { rect = r, world = false }
	end
	return worldDesc(tv)
end

-- ---------------------------------------------------------------- small builders

local function frame(parent: Instance, name: string, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = C.ink
	f.Active = false
	f.Selectable = false
	f.ZIndex = z
	f.Parent = parent
	return f
end

local function hideAll(list)
	for _, f in ipairs(list) do
		f.Visible = false
	end
end

local function lerpRect(a, b, t: number)
	return { x0 = a.x0 + (b.x0 - a.x0) * t, y0 = a.y0 + (b.y0 - a.y0) * t, x1 = a.x1 + (b.x1 - a.x1) * t, y1 = a.y1 + (b.y1 - a.y1) * t }
end

local function pad(r, p: number)
	return { x0 = r.x0 - p, y0 = r.y0 - p, x1 = r.x1 + p, y1 = r.y1 + p }
end

-- ---------------------------------------------------------------- dim: the grid of cells around the holes

-- M6 N1 (the manager's M5 playtest: "a weird line stretch across the screen from the fading"). Measured in the live walk: a UDim
-- Offset is a WHOLE number of design px, so a fractional hole edge (a world target projected every frame) was rounded once in the
-- cell's Position and again in its Size, and under the overlay's UIScale the cell above could end a design px (1 to 2 screen px)
-- before the cell below started: an undimmed line across the whole screen at the hole's edge (edges up to 0.5 screen px off a whole
-- pixel and seams on a quarter of the T1-T3 frames). Now every cell edge is a WHOLE SCREEN PIXEL, placed by Scale (a float, no
-- rounding) against the root's own size: the cell above ends on the exact pixel the cell below starts on, at rest, while the hole
-- moves and while the dim fades.
local function snapPx(v: number): number
	local s = Kit.scale()
	return math.floor(v * s + 0.5) / s
end

-- design px -> a frame on whole screen pixels (Scale of the root, so nothing is rounded again)
local function placeCell(f: Frame, x0: number, y0: number, x1: number, y1: number)
	local s = Kit.scale()
	local abs = S.root.AbsoluteSize
	if abs.X <= 0 or abs.Y <= 0 then
		f.Position = UDim2.fromOffset(x0, y0)
		f.Size = UDim2.fromOffset(x1 - x0, y1 - y0)
		return
	end
	local px0, py0 = math.floor(x0 * s + 0.5), math.floor(y0 * s + 0.5)
	local px1, py1 = math.floor(x1 * s + 0.5), math.floor(y1 * s + 0.5)
	f.Position = UDim2.fromScale(px0 / abs.X, py0 / abs.Y)
	f.Size = UDim2.fromScale((px1 - px0) / abs.X, (py1 - py0) / abs.Y)
end

local function paintDim(holes, level: number, keepEdge: boolean)
	local sz = rootSize()
	local W, H = snapPx(sz.X), snapPx(sz.Y)
	local R, steps = T.RING_PX, T.RING_STEPS
	local xs, ys = { 0, W }, { 0, H }
	local snapped = {}
	for _, h in ipairs(holes) do
		table.insert(snapped, { x0 = snapPx(h.x0), y0 = snapPx(h.y0), x1 = snapPx(h.x1), y1 = snapPx(h.y1) })
	end
	holes = snapped
	for _, h in ipairs(holes) do
		for k = 0, steps do
			table.insert(xs, snapPx(math.clamp(h.x0 - k * R, 0, W)))
			table.insert(xs, snapPx(math.clamp(h.x1 + k * R, 0, W)))
			table.insert(ys, snapPx(math.clamp(h.y0 - k * R, 0, H)))
			table.insert(ys, snapPx(math.clamp(h.y1 + k * R, 0, H)))
		end
	end
	if keepEdge then
		local e = T.EDGE_KEEP_PX
		table.insert(xs, snapPx(e))
		table.insert(xs, snapPx(W - e))
		table.insert(ys, snapPx(e))
		table.insert(ys, snapPx(H - e))
	end
	table.sort(xs)
	table.sort(ys)
	local function dedupe(a)
		local out = {}
		for _, v in ipairs(a) do
			if #out == 0 or v - out[#out] > 0.01 then
				table.insert(out, v)
			end
		end
		return out
	end
	xs, ys = dedupe(xs), dedupe(ys)
	local used = 0
	local function put(x0: number, y0: number, x1: number, y1: number, opacity: number)
		used += 1
		local f = S.dim[used]
		if not f then
			f = frame(S.root, "Dim", ZI.DIM)
			S.dim[used] = f
		end
		f.Visible = true
		placeCell(f, x0, y0, x1, y1)
		f.BackgroundTransparency = 1 - opacity
	end
	local function opacityAt(px: number, py: number): number
		if keepEdge then
			local e = T.EDGE_KEEP_PX
			if px < e or px > W - e or py < e or py > H - e then
				return 0
			end
		end
		local idx = steps + 1
		for _, h in ipairs(holes) do
			local dx = math.max(h.x0 - px, 0, px - h.x1)
			local dy = math.max(h.y0 - py, 0, py - h.y1)
			local d = math.max(dx, dy)
			local i = if d <= 0 then 0 else math.min(math.ceil(d / R), steps + 1)
			idx = math.min(idx, i)
		end
		return level * idx / (steps + 1)
	end
	for j = 1, #ys - 1 do
		local y0, y1 = ys[j], ys[j + 1]
		local py = (y0 + y1) / 2
		local runStart, runOp = nil, nil
		for i = 1, #xs - 1 do
			local op = opacityAt((xs[i] + xs[i + 1]) / 2, py)
			if runOp ~= nil and math.abs(op - runOp) < 0.0005 then
				-- the run goes on
			else
				if runOp ~= nil and runOp > 0.0005 then
					put(runStart, y0, xs[i], y1, runOp)
				end
				runStart, runOp = xs[i], op
			end
		end
		if runOp ~= nil and runOp > 0.0005 then
			put(runStart, y0, xs[#xs], y1, runOp)
		end
	end
	for i = used + 1, #S.dim do
		S.dim[i].Visible = false
	end
	S.dimUsed = used
end

local function paintVignette(level: number)
	local sz = rootSize()
	local W, H = sz.X, sz.Y
	local band = math.min(W, H) * P("VIGNETTE_SHARE")
	local defs = {
		{ 0, 0, W, band },
		{ 0, H - band, W, band },
		{ 0, band, band, H - 2 * band },
		{ W - band, band, band, H - 2 * band },
	}
	for i, d in ipairs(defs) do
		local f = S.vig[i]
		f.Visible = level > 0.0005
		placeCell(f, d[1], d[2], d[1] + d[3], d[2] + d[4]) -- M6 N1: whole screen pixels, no seam where the bands meet
		f.BackgroundTransparency = 1 - level
	end
end

-- ---------------------------------------------------------------- REL-PT-1: open screens (modals)
-- The new-user playtest (2026-11-30): with the tutorial at "GO BEAT THE BAG BRUTE!" (and earlier), opening Rewards, Shop, Upgrades, Pets or
-- Settings left the white plate over the screen's header (the title read "R...", "UPGRA...", the Upgrades cash plate hidden, the plate against
-- the X). This overlay is its own ScreenGui above the HUD, so a modal can never cover it: it steps aside itself.
--   * a modal that is NOT the step's own (no hole of the step lies in it): the plate, its progress bar and goal chip, the rims, the arrow, the edge
--     pointer, the dim / vignette and Skip all hide until it closes (the step and its state are untouched: everything comes back as it was)
--   * the step's own modal (T11's boss panel, T12's Upgrades: the hole is on a button inside it): the hole, rims and arrow stay (the step points
--     into it); the arrow stays below the modal's header; the plate moves above or below the panel when there is room, else it hides; Skip hides
-- Read every frame from Hud.openPanels(); edit-mode checks with no Hud get none.
local function modalRects()
	local out = {}
	local ok, list = pcall(function()
		return if type(Hud.openPanels) == "function" then Hud.openPanels() else {}
	end)
	if not ok or type(list) ~= "table" then
		return out
	end
	local o = U.outlinePx / math.max(Kit.scale(), 0.01)
	for _, e in ipairs(list) do
		local p = e.panel
		if p and p.Parent and p.AbsoluteSize.X > 0 and p.AbsoluteSize.Y > 0 then
			local r = guiRect(p)
			local hb = r.y0
			if e.header and e.header.Parent and e.header.AbsoluteSize.Y > 0 then
				hb = guiRect(e.header).y1
			end
			table.insert(out, { x0 = r.x0 - o, y0 = r.y0 - o, x1 = r.x1 + o, y1 = r.y1 + o, headerBottom = hb, name = e.name })
		end
	end
	return out
end

local function rectsCross(a, b): boolean
	return a.x0 < b.x1 and b.x0 < a.x1 and a.y0 < b.y1 and b.y0 < a.y1
end

-- nil when no modal is open; else { rects, own = the rect of the modal the step's hole lies in (or nil) }
local function modalState()
	local rects = modalRects()
	if #rects == 0 then
		return nil
	end
	-- own: a hole's target is a GuiObject INSIDE that modal (a tile under a big panel's rect is not "in" it)
	local own = nil
	for _, h in ipairs(S.holes or {}) do
		if h.modal then
			for _, r in ipairs(rects) do
				if r.name == h.modal then
					own = r
				end
			end
		end
	end
	return { rects = rects, own = own }
end

-- ---------------------------------------------------------------- plate, glove, chip, progress

local function plateBounds()
	local sz = rootSize()
	local ins = Kit.safeInsets()
	local lo, hi = ins.left + 8, sz.X - (ins.right + 8)
	local top = ins.top + T.TOP_GAP
	local counters = Hud.root and require(script.Parent.Counters).instance()
	if counters and counters.AbsoluteSize.X > 0 then
		local r = guiRect(counters)
		lo = math.max(lo, r.x1 + U.gap) -- REL-UI-SMALL-2: the kit's gap token between the counter row and the banner (was a bare 8)
	end
	if S.skipOn then
		hi = math.min(hi, sz.X - ins.right - 8 - T.SKIP_W - 8)
	end
	-- REL-UI-SMALL-2: the right-hand tile columns (daily reward, rebirth, settings, sell) too, where they reach up into the banner's band
	local hroot = Hud.root and Hud.root()
	if hroot then
		for _, nm in ipairs({ "TilesR", "TilesS" }) do
			local col = hroot:FindFirstChild(nm)
			if col then
				for _, h in ipairs(col:GetChildren()) do
					if h:IsA("GuiObject") and h.Visible and h.AbsoluteSize.X > 1 then
						local r = guiRect(h)
						if r.y0 < top + P("PLATE_H2") + 10 and r.y1 > top then
							hi = math.min(hi, r.x0 - U.gap)
						end
					end
				end
			end
		end
	end
	return lo, hi, top, sz
end

local function layoutPlate()
	local g = S.group
	if not g.Visible then
		return
	end
	local lo, hi, top, sz = plateBounds()
	local phone = isPhone()
	local PLATE_W, PLATE_H, PLATE_H2, GLOVE_PX, LINE_PX, LINE_PAD, PROGRESS_H = P("PLATE_W"), P("PLATE_H"), P("PLATE_H2"), P("GLOVE_PX"), P("LINE_PX"), P("LINE_PAD"), P("PROGRESS_H")
	local w = math.clamp(hi - lo, P("PLATE_MIN_W"), PLATE_W)
	local roomy = not phone and w >= PLATE_W - 80
	-- TUT-PHONE-1: the line's size, the glove's, the chip's and the bar's follow the size class
	if S.linePx ~= LINE_PX then
		S.linePx = LINE_PX
		Kit.setTextSize(S.label, LINE_PX)
	end
	S.glove.Size = UDim2.fromOffset(GLOVE_PX, GLOVE_PX)
	S.chip.Size = UDim2.fromOffset(P("CHIP_W"), T.CHIP_H)
	S.chipIcon.Size = UDim2.fromOffset(P("CHIP_ICON"), P("CHIP_ICON"))
	S.chipIcon.Position = UDim2.fromOffset(-P("CHIP_ICON") / 2 - 4, T.CHIP_H / 2 - P("CHIP_ICON") / 2)
	if roomy then
		-- REL-UI-SMALL-2 (the manager, 2026-12-01: "fix the three small things"; the glove touched the cash counter on a tablet): the glove
		-- hangs GLOVE_OVERLAP left of the plate, so the plate starts that much further right and the glove keeps the gap to the counters.
		-- When the narrower plate is no longer roomy, the glove goes inside it instead (no overhang).
		-- (the glove is tilted GLOVE_TILT degrees, which widens its box on each side by a few px)
		local rad = math.rad(T.GLOVE_TILT)
		local over = T.GLOVE_OVERLAP + math.ceil(GLOVE_PX * (math.cos(rad) + math.sin(rad) - 1) / 2) + 1 -- +1: whole-pixel rounding at a fractional UI scale
		local w2 = math.clamp(hi - (lo + over), P("PLATE_MIN_W"), PLATE_W)
		if w2 >= PLATE_W - 80 then
			lo, w = lo + over, w2
		else
			roomy = false
		end
	end
	local textX = if roomy then GLOVE_PX - T.GLOVE_OVERLAP + 8 else GLOVE_PX + (if phone then 6 else 10)
	if S.redTag.Visible then
		textX += if phone then 30 else 38
	end
	if phone then
		-- the plate is only as wide as its line needs (one line when it fits), at most PLATE_W
		local one = Kit.measure(S.lineText, LINE_PX, 10000, false)
		w = math.clamp(math.ceil(one.X / (1 - (U.measureSlack or 0.06))) + textX + LINE_PAD, P("PLATE_MIN_W"), math.max(P("PLATE_MIN_W"), math.min(PLATE_W, hi - lo))) -- max >= min: the room can be under the minimum for a frame at join (the error seen in Play, 2026-12-01)
	end
	local textW = w - textX - LINE_PAD
	local m = Kit.measure(S.lineText, LINE_PX, textW, false)
	local h = math.max(PLATE_H, math.ceil(m.Y) + (if phone then P("TEXT_PAD") else 16))
	if m.Y > Kit.textSize(LINE_PX) * 1.8 then
		h = math.max(h, PLATE_H2)
	end
	S.plate.Size = UDim2.fromOffset(w, h)
	S.shadow.Size = UDim2.fromOffset(w, h)
	S.label.Position = UDim2.fromOffset(textX, 0)
	S.label.Size = UDim2.fromOffset(textW, h)
	S.redTag.Position = UDim2.fromOffset(textX - (if phone then 28 else 36), h / 2 - 13)
	-- the glove: overlapping the plate's left edge when there is room, else inside it
	S.glove.Position = if roomy then UDim2.fromOffset(-T.GLOVE_OVERLAP, h / 2 - GLOVE_PX / 2) else UDim2.fromOffset(4, h / 2 - GLOVE_PX / 2)
	-- the group: left edge near the centre, kept inside [lo, hi]; under the fight plate while one shows
	local x0 = math.clamp(sz.X / 2 - w / 2, lo, math.max(lo, hi - w))
	local y = top
	local fo = lazy("FightOverlay")
	local fp = fo and fo.parts and fo.parts()
	if Hud.fightShowing and Hud.fightShowing() and fp and fp.plate and fp.plate.AbsoluteSize.Y > 0 then
		y = math.max(y, guiRect(fp.plate).y1 + 6)
	end
	-- REL-PT-1: an open screen. Not the step's own: the plate group hides. The step's own: above or below the panel where it fits, else hidden.
	local gap = if phone then P("PROGRESS_GAP") else 4
	local fullH = h + gap + PROGRESS_H + (if S.chip.Visible then 6 + T.CHIP_H else 0)
	local suppress = false
	local ms = S.modal
	if ms then
		if not ms.own then
			suppress = true
		else
			local P = ms.own
			local ins = Kit.safeInsets()
			if P.y0 - 8 - fullH >= top then
				y = P.y0 - 8 - fullH
			elseif P.y1 + 8 + fullH <= sz.Y - ins.bottom - 4 then
				y = P.y1 + 8
			else
				suppress = true
			end
			if not suppress then
				local pr = { x0 = x0, y0 = y, x1 = x0 + w, y1 = y + fullH }
				for _, r in ipairs(ms.rects) do
					if rectsCross(pr, r) then
						suppress = true
					end
				end
			end
		end
	end
	S.plateSuppressed = suppress
	S.plateWrap.Visible = not suppress
	g.Position = UDim2.fromOffset(x0, y)
	g.Size = UDim2.fromOffset(w, h)
	local yy = h + gap
	S.progress.frame.Position = UDim2.fromOffset(0, yy)
	S.progress.frame.Size = UDim2.fromOffset(w, PROGRESS_H)
	yy += PROGRESS_H + 6
	S.chip.Position = UDim2.fromOffset((w - P("CHIP_W")) / 2 + P("CHIP_ICON") / 4, yy)
	S.plateRect = if suppress then nil else { x0 = x0, y0 = y, x1 = x0 + w, y1 = y + fullH }
end

local function setLine(text: string?, red: boolean?)
	local g = S.group
	if text == nil or text == "" or S.spec.noPlate then
		g.Visible = false
		S.lineText = ""
		S.plateRect = nil
		return
	end
	local up = string.upper(text)
	local isNew = (S.lineText ~= up) or not g.Visible
	g.Visible = true
	S.lineText = up
	S.label.Text = up
	S.redTag.Visible = red == true
	if isNew then
		layoutPlate()
		Kit.popScale(g, 1.08, 0.06, 0.12)
		if not Kit.reduced() then
			S.glove.Rotation = -T.GLOVE_TILT
			local tw = TweenService:Create(S.glove, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Rotation = T.GLOVE_TILT })
			tw:Play()
			tw.Completed:Once(function()
				if S and S.glove.Parent then
					Kit.tween(S.glove, { Rotation = -T.GLOVE_TILT }, 0.12)
				end
			end)
		end
		Kit.emitSound("tut_step", g)
	end
end

-- ---------------------------------------------------------------- the screen arrow and the edge pointer

local function arrowSide(r)
	local sz = rootSize()
	local need = P("ARROW_PX") + T.ARROW_GAP
	local top = 0
	if S.plateRect then
		top = S.plateRect.y1 + 4
	else
		top = Kit.safeInsets().top
	end
	local room = { above = r.y0 - top, left = r.x0, right = sz.X - r.x1, below = sz.Y - r.y1 }
	-- TUT-FIX-2 (look review M4b): above (pointing down) whenever the hole's top is ARROW_PX + 2 x ARROW_GAP (88) below the plate's
	-- bottom; else the side FARTHER from the avatar on screen (the arrow never sits on the player), then the other side, then below
	local plateBottom = if S.plateRect then S.plateRect.y1 else Kit.safeInsets().top
	-- REL-PT-1: in the step's own screen the arrow stays under its header (the title and the X stay readable)
	if S.modal and S.modal.own then
		plateBottom = math.max(plateBottom, S.modal.own.headerBottom)
		top = math.max(top, S.modal.own.headerBottom + 4)
		room.above = r.y0 - top
	end
	if r.y0 - plateBottom >= P("ARROW_PX") + 2 * T.ARROW_GAP then
		return "above"
	end
	local order = { "left", "right" }
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	if hrp and cam then
		local v = cam:WorldToViewportPoint(hrp.Position)
		local ax = v.X / Kit.scale()
		if v.Z > 0 and math.abs(ax - r.x0) < math.abs(ax - r.x1) then
			order = { "right", "left" } -- the avatar is nearer the hole's left edge: the right side is farther
		end
	end
	table.insert(order, "below")
	for _, k in ipairs(order) do
		if room[k] >= need then
			return k
		end
	end
	local best, bv = "above", -math.huge
	for k, v in pairs(room) do
		if v > bv then
			best, bv = k, v
		end
	end
	return best
end

local SIDE = {
	above = { rot = 0, toward = Vector2.new(0, 1) },
	left = { rot = -90, toward = Vector2.new(1, 0) },
	right = { rot = 90, toward = Vector2.new(-1, 0) },
	below = { rot = 180, toward = Vector2.new(0, -1) },
}

local function startBounce(side: string)
	local a = S.arrow
	if a.tween then
		a.tween:Cancel()
		a.tween = nil
	end
	a.img.Position = UDim2.fromScale(0, 0)
	if Kit.reduced() then
		return
	end
	local d = SIDE[side].toward * T.ARROW_BOUNCE
	local tw = TweenService:Create(a.img, TweenInfo.new(T.ARROW_S, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(d.X, d.Y) })
	a.tween = tw
	tw:Play()
end

-- sets the arrow's size to the size class's (TUT-PHONE-1)
local function sizeArrow()
	local a = S.arrow
	local px = P("ARROW_PX")
	if a.px ~= px then
		a.px = px
		a.holder.Size = UDim2.fromOffset(px, px)
		a.img.Size = UDim2.fromOffset(px, px)
	end
	return px
end

-- the arrow drawn at (cx, cy) on a side (it points AT the target from that side); shared by the box arrow and the world arrow
local function placeArrowPose(cx: number, cy: number, side: string)
	local a = S.arrow
	local sz = rootSize()
	local half = sizeArrow() / 2
	cx, cy = math.clamp(cx, half, sz.X - half), math.clamp(cy, half, sz.Y - half)
	if S.modal and S.modal.own then
		cy = math.max(cy, S.modal.own.headerBottom + 4 + half) -- REL-PT-1: never over the step's own screen's header
	end
	a.holder.Position = UDim2.fromOffset(cx, cy)
	a.holder.Rotation = SIDE[side].rot
	a.holder.Visible = true
	if a.side ~= side or a.reduced ~= Kit.reduced() then
		a.side, a.reduced = side, Kit.reduced()
		startBounce(side)
	end
	a.rect = { x0 = cx - half, y0 = cy - half, x1 = cx + half, y1 = cy + half }
	if not a.shown then
		a.shown = true
		Kit.slam(a.holder)
		a.release = Kit.attention(S.attentionDummy, 100, { peak = 1 })
	end
end

local function placeArrow(r)
	local side = arrowSide(r)
	local half = sizeArrow() / 2
	local cx, cy
	if side == "above" then
		cx, cy = (r.x0 + r.x1) / 2, r.y0 - T.ARROW_GAP - half
	elseif side == "below" then
		cx, cy = (r.x0 + r.x1) / 2, r.y1 + T.ARROW_GAP + half
	elseif side == "left" then
		cx, cy = r.x0 - T.ARROW_GAP - half, (r.y0 + r.y1) / 2
	else
		cx, cy = r.x1 + T.ARROW_GAP + half, (r.y0 + r.y1) / 2
	end
	placeArrowPose(cx, cy, side)
	S.dist.Visible = false
end

-- TUT-ARROW-1: a world target on screen. Far (or the distance unknown): the arrow's tip sits ON the target's screen position, above it (below
-- it where the banner is in the way), with the distance in studs under the tip. Close (within ARROW_CLOSE_STUDS): the arrow steps aside to the
-- outside of the target's box and shows no distance.
local function placeWorldArrow(h)
	local close = h.dist ~= nil and h.dist <= T.ARROW_CLOSE_STUDS
	if close or h.at == nil then
		placeArrow(h.cur)
		return
	end
	local half = sizeArrow() / 2
	local top = if S.plateRect then S.plateRect.y1 + 4 else Kit.safeInsets().top
	local side, cy = "above", h.at.Y - half
	if cy - half < top then
		side, cy = "below", h.at.Y + half
	end
	placeArrowPose(h.at.X, cy, side)
	local d = S.dist
	local n = math.floor((h.dist or 0) + 0.5)
	if h.dist ~= nil then
		if S.distN ~= n then
			S.distN = n
			d.Text = string.upper(Hud.fill(N.ui.tutorial.distance, { n = n }))
		end
		local a = S.arrow.rect
		d.Position = UDim2.fromOffset((a.x0 + a.x1) / 2, a.y1 + T.DIST_GAP)
		d.Visible = true
	else
		d.Visible = false
	end
end

local function hideArrow()
	local a = S.arrow
	if a.shown then
		a.shown = false
		a.side = nil
		if a.tween then
			a.tween:Cancel()
			a.tween = nil
		end
		if a.release then
			a.release()
			a.release = nil
		end
	end
	a.holder.Visible = false
	a.rect = nil
	if S.dist then
		S.dist.Visible = false
	end
end

-- Everything the pointer must stay off (design px, root space): the banner group, the counters, the HUD tile columns, Skip, the Huss button and
-- hold bar, and on a touch layout the thumbstick and jump button zones.
local function pointerObstacles()
	local out = {}
	local function add(r, p: number?)
		if r then
			local g = p or 0
			table.insert(out, { x0 = r.x0 - g, y0 = r.y0 - g, x1 = r.x1 + g, y1 = r.y1 + g })
		end
	end
	local function addGui(o: Instance?)
		if o and o:IsA("GuiObject") and o.Visible and o.AbsoluteSize.X > 1 and o.AbsoluteSize.Y > 1 then
			add(guiRect(o), 2)
		end
	end
	add(S.plateRect, 4)
	local ok, counters = pcall(function()
		return require(script.Parent.Counters).instance()
	end)
	if ok then
		addGui(counters)
	end
	local hroot = Hud.root and Hud.root()
	if hroot then
		for _, nm in ipairs({ "Tiles", "TilesR", "TilesS" }) do
			local col = hroot:FindFirstChild(nm)
			if col then
				for _, h in ipairs(col:GetChildren()) do
					addGui(h)
				end
			end
		end
	end
	if S.skip and S.skip.root.Visible then
		addGui(S.skip.root)
	end
	for _, nm in ipairs({ "HussButton", "HussBar" }) do
		local m = lazy(nm)
		local inst = m and ((m.instance and m.instance()) or (m.parts and m.parts() and m.parts().root))
		if inst then
			addGui(inst)
		end
	end
	if not Kit.isMouse() then
		local ko = Kit.keepOut(rootSize())
		add(ko.jump)
		add(ko.thumb)
	end
	return out
end

local function startPointerBounce()
	local p = S.pointer
	if p.tween then
		p.tween:Cancel()
		p.tween = nil
	end
	p.img.Position = UDim2.fromScale(0, 0)
	if Kit.reduced() then
		return
	end
	-- the holder is rotated so its local "down" is the way to the target: bounce along it
	local tw = TweenService:Create(p.img, TweenInfo.new(T.ARROW_S, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(0, T.POINTER_BOUNCE) })
	p.tween = tw
	tw:Play()
end

local function placePointer(dir: Vector2)
	local p = S.pointer
	local sz = rootSize()
	local ins = Kit.safeInsets()
	local half = T.POINTER_PX / 2
	local m = T.POINTER_MARGIN
	local x0, x1 = ins.left + m + half, sz.X - ins.right - m - half
	local y0, y1 = ins.top + m + half, sz.Y - ins.bottom - m - half
	local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
	-- the point where the ray from the centre along dir leaves the inset box
	local tx = if dir.X > 1e-4 then (x1 - cx) / dir.X elseif dir.X < -1e-4 then (x0 - cx) / dir.X else math.huge
	local ty = if dir.Y > 1e-4 then (y1 - cy) / dir.Y elseif dir.Y < -1e-4 then (y0 - cy) / dir.Y else math.huge
	local t = math.min(tx, ty)
	local px, py = cx + dir.X * t, cy + dir.Y * t
	-- TUT-ARROW-1: clear of the banner, the tiles, Skip, the Huss controls and the touch controls: slide along the screen edge (the perimeter
	-- of the inset box) from the ideal point, the nearest clear spot either way
	local obs = pointerObstacles()
	local function clear(x: number, y: number): boolean
		local r = { x0 = x - half, y0 = y - half, x1 = x + half, y1 = y + half }
		for _, o in ipairs(obs) do
			if rectsCross(r, o) then
				return false
			end
		end
		return true
	end
	if not clear(px, py) then
		local W, H = x1 - x0, y1 - y0
		local per = 2 * (W + H)
		local u0
		if math.abs(py - y0) < 0.5 then
			u0 = px - x0
		elseif math.abs(px - x1) < 0.5 then
			u0 = W + (py - y0)
		elseif math.abs(py - y1) < 0.5 then
			u0 = W + H + (x1 - px)
		else
			u0 = 2 * W + H + (y1 - py)
		end
		local function at(u: number): (number, number)
			u = u % per
			if u <= W then
				return x0 + u, y0
			elseif u <= W + H then
				return x1, y0 + (u - W)
			elseif u <= 2 * W + H then
				return x1 - (u - W - H), y1
			end
			return x0, y1 - (u - 2 * W - H)
		end
		local step = T.POINTER_STEP
		for k = 1, math.ceil(per / 2 / step) do
			local ax, ay = at(u0 + k * step)
			if clear(ax, ay) then
				px, py = ax, ay
				break
			end
			local bx, by = at(u0 - k * step)
			if clear(bx, by) then
				px, py = bx, by
				break
			end
		end
	end
	p.holder.Position = UDim2.fromOffset(px, py)
	p.holder.Rotation = math.deg(math.atan2(-dir.X, dir.Y))
	p.holder.Visible = true
	p.rect = { x0 = px - half, y0 = py - half, x1 = px + half, y1 = py + half }
	p.dir = dir
	if not p.shown or p.reduced ~= Kit.reduced() then
		p.shown, p.reduced = true, Kit.reduced()
		startPointerBounce()
	end
end

-- TUT-ZONE1: the distance in studs beside the edge pointer too (a world target off screen), under it, or over it at the bottom edge
local function showPointerDist(dist: number?)
	local d = S.dist
	local r = S.pointer.rect
	if not (d and r and dist ~= nil) then
		return
	end
	local n = math.floor(dist + 0.5)
	if S.distN ~= n then
		S.distN = n
		d.Text = string.upper(Hud.fill(N.ui.tutorial.distance, { n = n }))
	end
	local sz = rootSize()
	local th = TY.small + 8
	local y = r.y1 + T.DIST_GAP
	if y + th > sz.Y - Kit.safeInsets().bottom then
		y = r.y0 - T.DIST_GAP - th
	end
	local halfW = 60
	d.Position = UDim2.fromOffset(math.clamp((r.x0 + r.x1) / 2, halfW, sz.X - halfW), y)
	d.Visible = true
end

local function hidePointer()
	local p = S.pointer
	p.holder.Visible = false
	p.rect = nil
	p.dir = nil
	if p.shown then
		p.shown = false
		if p.tween then
			p.tween:Cancel()
			p.tween = nil
		end
	end
end

-- ---------------------------------------------------------------- the T3 ghost

local function paintGhost(now: number)
	local g = S.ghostState
	local f = S.ghostFrames
	if not g then
		f.track.Visible = false
		return
	end
	local HBar = lazy("HussBar")
	local parts = HBar and HBar.parts()
	if not parts or not parts.root then
		f.track.Visible = false
		return
	end
	local r = guiRect(parts.root)
	local t = now - g.t0
	local perfTop, perfH = 0.3, 0.15
	if parts.perfect and parts.perfect.Size.Y.Scale > 0 then
		perfTop, perfH = parts.perfect.Position.Y.Scale, parts.perfect.Size.Y.Scale
	end
	local centreShare = 1 - (perfTop + perfH / 2) -- 0 bottom .. 1 top
	if t > T.GHOST_S + T.GHOST_HOLD_S then
		S.ghostState = nil
		f.track.Visible = false
		return
	end
	local a = if Kit.reduced() then 1 else 1 - (1 - math.clamp(t / T.GHOST_S, 0, 1)) ^ 2
	local w, h = r.x1 - r.x0, r.y1 - r.y0
	f.track.Visible = true
	f.track.Position = UDim2.fromOffset(r.x0, r.y0)
	f.track.Size = UDim2.fromOffset(w, h)
	local fh = h * centreShare * a
	f.fill.Position = UDim2.fromOffset(0, h - fh)
	f.fill.Size = UDim2.fromOffset(w, fh)
	f.band.Position = UDim2.fromScale(0, perfTop)
	f.band.Size = UDim2.fromScale(1, perfH)
	local arrived = t >= T.GHOST_S
	local blink = arrived and (math.floor((t - T.GHOST_S) / 0.12) % 2 == 0 or Kit.reduced())
	f.band.BackgroundTransparency = if blink then 0 else 0.55
end

-- ---------------------------------------------------------------- build

function Tutorial.build(parentGui: Instance?, override)
	Tutorial.destroy()
	local gui = Instance.new("ScreenGui")
	gui.Name = "HFB_Tutorial"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	-- TUT-FIX-1 (the manager's phone playtest: "tutorial left white spaces on the sides"): the dim must reach every screen edge. A ScreenGui on
	-- a notched phone is otherwise laid out inside the device safe area (ScreenInsets' default), which left an undimmed strip at the left
	-- and right. None = the whole screen; the plate, arrow, pointer and Skip keep to the safe area themselves through Kit.safeInsets().
	pcall(function()
		(gui :: any).ScreenInsets = Enum.ScreenInsets.None
	end)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 3 -- above the HUD (1) and Feel's overlay (0), under Feel's top layer (5)
	gui.Parent = parentGui or Players.LocalPlayer:WaitForChild("PlayerGui")
	local handle = Kit.Scale(gui, override)
	local root = handle.root
	S = {
		gui = gui, handle = handle, root = root, dim = {}, vig = {}, rims = {}, holes = {}, levels = { dim = 0, vig = 0 }, spec = nil, lineText = "",
		conns = {}, worldAt = 0, worldCache = {}, sig = "",
	}
	for i = 1, 4 do
		S.vig[i] = frame(root, "Vignette", ZI.DIM)
		S.vig[i].Visible = false
	end
	-- the rims (up to three holes): the ink line outside, the white rim inside it, both hollow
	for i = 1, 3 do
		local function ring(name: string, color: Color3, px: number)
			local f = frame(root, name, ZI.RIM)
			f.BackgroundTransparency = 1
			f:SetAttribute("TutorialHole", true) -- TUT-FIX-2: a cut-out's edge, never a surface (Kit.studAudit exempts it, StudTile refuses it)
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, T.CORNER)
			c.Parent = f
			local st = Instance.new("UIStroke")
			st.Color = color
			st.Thickness = px
			st.Parent = f
			f.Visible = false
			return f, st
		end
		local ink = ring("RimInk", C.ink, T.RIM_INK_PX)
		local white, whiteStroke = ring("Rim", C.white, T.RIM_PX)
		S.rims[i] = { ink = ink, white = white, stroke = whiteStroke }
	end
	-- the arrow (the firstArrow icon, pointing DOWN at rotation 0)
	local holder = frame(root, "Arrow", ZI.ARROW)
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Size = UDim2.fromOffset(T.ARROW_PX, T.ARROW_PX)
	holder.Visible = false
	local img = Kit.Icon(holder, "firstArrow", { name = "Img", size = T.ARROW_PX })
	img.Active = false
	S.arrow = { holder = holder, img = img }
	S.attentionDummy = frame(root, "AttentionHolder", ZI.DIM)
	S.attentionDummy.BackgroundTransparency = 1
	S.attentionDummy.Visible = false
	-- the edge pointer
	local ph = frame(root, "Pointer", ZI.ARROW)
	ph.BackgroundTransparency = 1
	ph.AnchorPoint = Vector2.new(0.5, 0.5)
	ph.Size = UDim2.fromOffset(T.POINTER_PX, T.POINTER_PX)
	ph.Visible = false
	local pi = Kit.Icon(ph, "firstArrow", { name = "Img", size = T.POINTER_PX })
	pi.Active = false
	S.pointer = { holder = ph, img = pi }
	-- TUT-ARROW-1: the distance in studs under a far world arrow (kit text, white with the ink outline)
	local dist = Kit.Text(root, { name = "Dist", text = "", size = TY.small, sizeU = UDim2.fromOffset(120, TY.small + 8) })
	dist.AnchorPoint = Vector2.new(0.5, 0)
	dist.ZIndex = ZI.ARROW
	dist.Visible = false
	S.dist = dist
	-- the ghost
	local gt = frame(root, "GhostTrack", ZI.GHOST)
	gt.BackgroundColor3 = C.pipEmpty
	gt.BackgroundTransparency = 0.35
	gt.Visible = false
	local gs = Instance.new("UIStroke")
	gs.Color = C.ink
	gs.Thickness = U.wellOutlinePx
	gs.Parent = gt
	local gband = frame(gt, "Band", ZI.GHOST)
	gband.BackgroundColor3 = C.flashYellow
	local gfill = frame(gt, "Fill", ZI.GHOST + 1)
	gfill.BackgroundColor3 = C.white
	gfill.BackgroundTransparency = 0.25
	S.ghostFrames = { track = gt, band = gband, fill = gfill }
	-- the speech plate group: shadow, plate (white text well), the glove, the red "!" tag, the progress strip, the chip
	-- REL-PT-1: the group lives in a full-screen holder that an open screen hides (the group's own Visible stays the step's)
	local wrap = frame(root, "PlateWrap", ZI.PLATE)
	wrap.BackgroundTransparency = 1
	wrap.Size = UDim2.fromScale(1, 1)
	S.plateWrap = wrap
	local g = frame(wrap, "PlateGroup", ZI.PLATE)
	g.BackgroundTransparency = 1
	g.Visible = false
	S.group = g
	local shadow = frame(g, "Shadow", ZI.PLATE)
	shadow.Position = UDim2.fromOffset(5, 5)
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, U.radiusPx)
	sc.Parent = shadow
	S.shadow = shadow
	local plate = Kit.Plate(g, { name = "Plate", fill = C.white, size = UDim2.fromOffset(T.PLATE_W, T.PLATE_H), textWell = true, outline = U.outlinePx })
	plate.ZIndex = ZI.PLATE + 1
	plate.Active = false
	S.plate = plate
	local label = Kit.Text(plate, { name = "Line", text = "", size = T.LINE_PX, color = C.ink, plain = true })
	label.ZIndex = ZI.PLATE + 3
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	S.label = label
	local tag, tagLabel = Kit.Tag(plate, { name = "RedTag", text = "!", fill = C.band.brutal, textColor = C.white, size = TY.small, height = 26 })
	tag.ZIndex = ZI.PLATE + 3
	tagLabel.ZIndex = ZI.PLATE + 4
	tag.Visible = false
	S.redTag = tag
	local glove = Kit.Icon(g, "hussGlove", { name = "Glove", size = T.GLOVE_PX })
	glove.ZIndex = ZI.PLATE + 5
	glove.Rotation = -T.GLOVE_TILT
	S.glove = glove
	S.progress = Kit.ProgressBar(g, { name = "Progress", size = UDim2.fromOffset(T.PLATE_W, T.PROGRESS_H), fill = C.plateBlue, value = 0 })
	S.progress.frame.ZIndex = ZI.PLATE + 1
	S.progress.label.Visible = false
	local chip = Kit.Plate(g, { name = "GoalChip", fill = C.white, size = UDim2.fromOffset(T.CHIP_W, T.CHIP_H), textWell = true, outline = U.wellOutlinePx })
	chip.ZIndex = ZI.PLATE + 1
	chip.Visible = false
	chip.Active = false
	S.chip = chip
	local chipBar = Instance.new("Frame")
	chipBar.Name = "Fill"
	chipBar.BackgroundColor3 = C.plateBlue
	chipBar.BorderSizePixel = 0
	chipBar.Active = false
	chipBar.ZIndex = ZI.PLATE + 2
	chipBar.Size = UDim2.fromScale(0, 1)
	chipBar.Parent = chip
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, U.radiusPx)
	cc.Parent = chipBar
	S.chipBar = chipBar
	local chipText = Kit.Text(chip, { name = "Text", text = "", size = TY.small, color = C.white, plain = false })
	chipText.ZIndex = ZI.PLATE + 3
	S.chipText = chipText
	local chipIcon = Kit.Icon(chip, "power", { name = "Icon", size = T.CHIP_ICON, position = UDim2.fromOffset(-T.CHIP_ICON / 2 - 4, T.CHIP_H / 2 - T.CHIP_ICON / 2) })
	chipIcon.ZIndex = ZI.PLATE + 4
	chipIcon.Active = false
	S.chipIcon = chipIcon
	-- Skip: a white 84 x 44 button top right
	local skip = Kit.Button(root, { name = "Skip", text = string.upper(N.ui.tutorial.skip), fill = C.white, ink = true, textSize = TY.small, size = UDim2.fromOffset(T.SKIP_W, T.SKIP_H) })
	skip.root.ZIndex = ZI.SKIP
	skip.root.Visible = false
	skip.onActivated(function()
		Tutorial.askSkip()
	end)
	S.skip = skip
	-- the confirm (its own blocking dim: it is a modal question, the only time the overlay takes input)
	local cf = Instance.new("TextButton")
	cf.Name = "ConfirmDim"
	cf.Text = ""
	cf.AutoButtonColor = false
	cf.Selectable = false
	cf.BackgroundColor3 = C.ink
	cf.BackgroundTransparency = 0.45
	cf.BorderSizePixel = 0
	cf.Size = UDim2.fromScale(1, 1)
	cf.ZIndex = ZI.CONFIRM
	cf.Visible = false
	cf.SelectionGroup = true -- REL-CONSOLE: the stick stays on KEEP GOING / SKIP while the question shows
	cf.SelectionBehaviorUp, cf.SelectionBehaviorDown = Enum.SelectionBehavior.Stop, Enum.SelectionBehavior.Stop
	cf.SelectionBehaviorLeft, cf.SelectionBehaviorRight = Enum.SelectionBehavior.Stop, Enum.SelectionBehavior.Stop
	cf.Parent = root
	local panel = Kit.Panel(cf, { name = "Panel", size = UDim2.fromOffset(T.CONFIRM_W, T.CONFIRM_H), position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5) })
	panel.ZIndex = ZI.CONFIRM + 1
	local well = Kit.Well(panel, { name = "Well", bare = true, size = UDim2.new(1, -24, 0, 64), position = UDim2.fromOffset(12, 12) })
	well.ZIndex = ZI.CONFIRM + 2
	local q = Kit.Text(well, { name = "Question", text = N.ui.tutorial.skipConfirm, size = TY.small, position = UDim2.fromOffset(8, 0), sizeU = UDim2.new(1, -16, 1, 0) })
	q.ZIndex = ZI.CONFIRM + 3
	q.TextWrapped = true
	local keep = Kit.Button(panel, { name = "Keep", text = string.upper(N.ui.tutorial.skipNo), fill = C.white, ink = true, textSize = TY.small, size = UDim2.fromOffset(150, 44), position = UDim2.new(0, 12, 1, -56) })
	keep.root.ZIndex = ZI.CONFIRM + 2
	local yes = Kit.Button(panel, { name = "Yes", text = string.upper(N.ui.tutorial.skipYes), fill = C.hussRed, textSize = TY.small, size = UDim2.fromOffset(150, 44), position = UDim2.new(1, -162, 1, -56) })
	yes.root.ZIndex = ZI.CONFIRM + 2
	keep.onActivated(function()
		Tutorial.closeConfirm()
	end)
	yes.onActivated(function()
		Tutorial.closeConfirm()
		for _, fn in ipairs(table.clone(skipFns)) do
			task.spawn(fn)
		end
	end)
	cf.Activated:Connect(function()
		Tutorial.closeConfirm()
	end)
	S.confirm = { dim = cf, keep = keep, yes = yes }
	-- TUT-FIX-2: the overlay is drawn right after the camera moves (RenderPriority.Camera + 1), so a hole and the arrow on a projected
	-- world point are on this frame's picture, not last frame's (G3: the T6 hole was 4.6 px behind the boss; the play look: the T1 arrow
	-- off the bag pad). Heartbeat only where a render step cannot be bound (edit-mode checks call _frame themselves anyway).
	local bound = pcall(function()
		RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, function(dt)
			Tutorial._frame(dt)
		end)
	end)
	if bound then
		S.renderBound = true
	else
		S.conns.hb = RunService.Heartbeat:Connect(function(dt)
			Tutorial._frame(dt)
		end)
	end
	return gui
end

function Tutorial.destroy()
	if not S then
		return
	end
	for _, c in pairs(S.conns) do
		c:Disconnect()
	end
	if S.renderBound then
		pcall(function()
			RunService:UnbindFromRenderStep(RENDER_NAME)
		end)
	end
	if S.arrow and S.arrow.release then
		S.arrow.release()
	end
	if S.arrow and S.arrow.tween then
		S.arrow.tween:Cancel()
	end
	S.handle.destroy()
	S.gui:Destroy()
	S = nil
end

function Tutorial.setViewport(vp: Vector2?, mouse: boolean?)
	if S then
		S.handle.set(vp, mouse)
		S.sig = ""
	end
end

function Tutorial.root(): Frame?
	return S and S.root
end

-- ---------------------------------------------------------------- public: show / hide

local function targetKey(spec): string
	if spec.key then
		return tostring(spec.key) -- the caller's stable key (its target getters are new closures every call)
	end
	local t = spec.target
	if type(t) == "string" then
		return t
	end
	if type(t) == "table" and typeof(t) ~= "Instance" then
		local parts = {}
		for _, x in ipairs(t) do
			table.insert(parts, tostring(x))
		end
		return table.concat(parts, "+")
	end
	return tostring(t)
end

local function items(spec): { any }
	local t = spec.target
	if t == nil then
		return {}
	end
	if type(t) == "string" then
		local out = {}
		for part in string.gmatch(t, "[^+]+") do
			table.insert(out, part)
		end
		return out
	end
	if type(t) == "table" and typeof(t) ~= "Instance" then
		return t
	end
	return { t }
end

function Tutorial.show(spec)
	if not S then
		return
	end
	spec = spec or {}
	local prev = S.spec
	S.spec = spec
	local key = targetKey(spec)
	if S.targetKey ~= key then
		S.targetKey = key
		S.moveAt = os.clock()
		S.worldAt = 0
		S.worldCache = {}
		for _, h in ipairs(S.holes) do
			h.from = h.cur
		end
	end
	S.skipOn = spec.skip == true
	S.skip.root.Visible = S.skipOn and S.modal == nil -- REL-PT-1: never over an open screen
	setLine(spec.line, spec.lineColor == "red")
	if spec.progress then
		S.progress.set(math.clamp(spec.progress, 0, 1), nil, prev ~= nil and not Kit.reduced())
	end
	S.progress.frame.Visible = S.group.Visible and spec.progress ~= nil
	if spec.chip then
		local have, need = spec.chip.have or 0, math.max(spec.chip.need or 1, 1)
		S.chip.Visible = true
		S.chipBar.Size = UDim2.fromScale(math.clamp(have / need, 0, 1), 1)
		S.chipText.Text = string.upper(Hud.fill(N.ui.tutorial.powerChip, { have = Hud.fill and require(script.Parent.Counters).short(have) or have, need = require(script.Parent.Counters).short(need) }))
	else
		S.chip.Visible = false
	end
	layoutPlate()
	S.sig = ""
end

-- M5 W5: true while a screen the player opened is up (Controllers/Tutorial decides); the overlay then draws only its plate.
function Tutorial.setDimHidden(on: boolean)
	if not S then
		return
	end
	on = on == true
	if S.dimHidden ~= on then
		S.dimHidden = on
		S.sig = ""
	end
end
function Tutorial.dimHidden(): boolean
	return S ~= nil and S.dimHidden == true
end

-- M6-G2: away (the player is in the review place, Controllers/Tutorial decides): the whole overlay is off (the ScreenGui disabled); back on as it was on return.
-- The tutorial's state is untouched, so the step resumes where it was.
function Tutorial.setAway(on: boolean)
	if not S or not S.gui then
		return
	end
	on = on == true
	if S.away ~= on then
		S.away = on
		S.gui.Enabled = not on
		S.sig = ""
	end
end
function Tutorial.away(): boolean
	return S ~= nil and S.away == true
end

function Tutorial.hide()
	if not S then
		return
	end
	S.dimHidden = false
	S.spec = nil
	S.targetKey = nil
	S.holes = {}
	S.lineText = ""
	S.group.Visible = false
	S.plateWrap.Visible = false -- REL-PT-1: the holder goes too (layoutPlate shows it again with the next line)
	S.plateRect = nil
	S.skipOn = false
	S.skip.root.Visible = false
	S.levels.dim, S.levels.vig = 0, 0
	hideAll(S.dim)
	S.dimUsed = 0
	paintVignette(0)
	for _, r in ipairs(S.rims) do
		r.ink.Visible, r.white.Visible = false, false
	end
	hideArrow()
	hidePointer()
	S.ghostState = nil
	S.ghostFrames.track.Visible = false
	S.sig = ""
	Tutorial.closeConfirm()
end

function Tutorial.pulse()
	if not S or not S.group.Visible then
		return
	end
	Kit.shake(S.group, T.NUDGE_SHAKE_PX, 2)
	if not Kit.reduced() then
		S.glove.Rotation = -T.GLOVE_TILT
		local tw = TweenService:Create(S.glove, TweenInfo.new(0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 3, true), { Rotation = T.GLOVE_TILT })
		tw:Play()
	end
end

function Tutorial.complete()
	if not S then
		return
	end
	Kit.emitSound("tut_done", S.root)
	local at
	for i, h in ipairs(S.holes) do
		local r = S.rims[i]
		if r and r.white.Visible then
			if not Kit.reduced() then
				r.stroke.Color = C.white
				local tw = TweenService:Create(r.stroke, TweenInfo.new(T.DONE_FLASH_S, Enum.EasingStyle.Linear), { Color = C.cashGreen })
				tw:Play()
				tw.Completed:Once(function()
					if r.stroke.Parent then
						r.stroke.Color = C.white
					end
				end)
			end
			at = at or Vector2.new((h.cur.x0 + h.cur.x1) / 2, (h.cur.y0 + h.cur.y1) / 2)
		end
	end
	if at then
		Kit.burst(S.root, at, { count = "small", colors = { C.cashGreen, C.white }, spread = 60 })
	end
end

function Tutorial.ghost()
	if S then
		S.ghostState = { t0 = os.clock() }
	end
end

function Tutorial.onSkip(fn: () -> ())
	table.insert(skipFns, fn)
end
function Tutorial.onClaim(fn: () -> ())
	table.insert(claimFns, fn)
end

function Tutorial.askSkip()
	if not S then
		return
	end
	S.confirm.dim.Visible = true
	Kit.padSelect(S.confirm.keep.face) -- REL-CONSOLE: only while a gamepad is in use (the kit's selection ring is not drawn for mouse or touch)
end

function Tutorial.closeConfirm()
	if not S or not S.confirm.dim.Visible then
		return
	end
	S.confirm.dim.Visible = false
	pcall(function()
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(S.confirm.dim) then
			GuiService.SelectedObject = nil
		end
	end)
end

function Tutorial.confirmOpen(): boolean
	return S ~= nil and S.confirm.dim.Visible
end

-- ---------------------------------------------------------------- the reward card (T14)

function Tutorial.showReward(spec)
	if not S then
		return
	end
	Tutorial.closeReward()
	local R = Config.Tutorial.REWARD
	local claimText = spec.claimText or N.ui.tutorial.claim
	local h = Kit.celebrate({
		ribbon = spec.ribbon or N.ui.tutorial.done,
		icon = "bossBeaten",
		title = "",
		big = spec.big or (N.ui.cashPrefix .. tostring(R.cash)),
		bigColor = C.cashGreen,
		sub = spec.sub,
		hold = math.huge,
	})
	S.reward = { h = h, claimText = claimText }
	task.spawn(function()
		-- the card is made now, or when the celebration queue reaches it
		local t0 = os.clock()
		while S and S.reward and S.reward.h == h and not h.card and os.clock() - t0 < 5 do
			task.wait(0.1)
		end
		if not (S and S.reward and S.reward.h == h and h.card) then
			return
		end
		local card = h.card
		local tap = card:FindFirstChild("Tap")
		if tap then
			tap:Destroy() -- a CLAIM press closes it, a stray tap does not
		end
		card.Size = UDim2.fromOffset(card.Size.X.Offset, card.Size.Y.Offset + T.CLAIM_H + 12)
		local btn = Kit.Button(card, { name = "Claim", text = string.upper(claimText), fill = C.cashGreen, textSize = TY.button, size = UDim2.fromOffset(T.CLAIM_W, T.CLAIM_H), position = UDim2.new(0.5, -T.CLAIM_W / 2, 1, -(T.CLAIM_H + 10)) })
		btn.root.ZIndex = 30
		S.reward.btn = btn
		local release = Kit.attention(btn.root, 80, {})
		btn.root.Destroying:Once(release)
		btn.onActivated(function()
			if S and S.reward and not S.reward.sent then
				S.reward.sent = true
				btn.setEnabled(false)
				for _, fn in ipairs(table.clone(claimFns)) do
					task.spawn(fn)
				end
			end
		end)
		Kit.padSelect(btn.face) -- REL-CONSOLE: as the confirm
	end)
end

-- the server answered: ok closes the card; not ok lets CLAIM be pressed again
function Tutorial.rewardResult(ok: boolean)
	if not S or not S.reward then
		return
	end
	if ok then
		Tutorial.closeReward()
	else
		S.reward.sent = false
		if S.reward.btn then
			S.reward.btn.setEnabled(true)
		end
	end
end

function Tutorial.closeReward()
	if S and S.reward then
		local r = S.reward
		S.reward = nil
		pcall(function()
			if GuiService.SelectedObject and r.btn and GuiService.SelectedObject:IsDescendantOf(r.btn.root) then
				GuiService.SelectedObject = nil
			end
			r.h.close()
		end)
	end
end

function Tutorial.rewardShowing(): boolean
	return S ~= nil and S.reward ~= nil
end

-- ---------------------------------------------------------------- the frame

local function targetsNow(now: number, dt: number)
	local spec = S.spec
	local list = items(spec)
	local holes, off = {}, nil
	-- TUT-FIX-2: a world target is projected EVERY frame (eight corners at most: cheap). Reading it every WORLD_READ_S and easing toward
	-- it left the hole behind a moving camera or boss (G3: T6 4.6 px; the play look's T1 arrow beside the pad). T.WORLD_READ_S and
	-- T.WORLD_TRACK are no longer used by the overlay.
	local readWorld = true
	S.worldAt = now
	for i, item in ipairs(list) do
		local tv, name = item, nil
		if type(item) == "string" then
			name = item
			tv = Tutorial.target(item)
		elseif type(item) == "function" then
			local ok, v = pcall(item)
			tv = if ok then v else nil
		end
		local d
		local inModal = nil -- REL-PT-1: the modal a GUI target lives in ("Modal_<name>" ancestor), if any
		if typeof(tv) == "Instance" and tv:IsA("GuiObject") then
			d = describe(tv, name)
			local cur = tv.Parent
			while cur and not cur:IsA("ScreenGui") do
				if string.sub(cur.Name, 1, 6) == "Modal_" then
					inModal = string.sub(cur.Name, 7)
					break
				end
				cur = cur.Parent
			end
		elseif tv ~= nil then
			if readWorld or S.worldCache[i] == nil then
				S.worldCache[i] = describe(tv, name) or false
			end
			d = S.worldCache[i] or nil
		end
		if d then
			if d.rect then
				table.insert(holes, { live = pad(d.rect, T.HOLE_PAD), world = d.world, modal = inModal, at = d.at, dist = d.dist })
			elseif d.off and not off then
				off = d
			end
		end
	end
	-- animate the shown rects toward the live ones
	local reduced = Kit.reduced()
	local old = S.holes
	local moveA = nil
	if S.moveAt then
		moveA = math.clamp((now - S.moveAt) / T.MOVE_S, 0, 1)
	end
	local out = {}
	for i, h in ipairs(holes) do
		local prev = old[i]
		local from = (prev and prev.cur) or (old[1] and old[1].cur) or h.live
		local cur
		if reduced or not prev and not S.moveAt then
			cur = h.live
		elseif moveA ~= nil and moveA < 1 then
			local e = 1 - (1 - moveA) ^ 2
			cur = lerpRect(prev and prev.from or from, h.live, e)
		else
			cur = h.live
		end
		out[i] = { cur = cur, live = h.live, from = (prev and prev.from) or from, world = h.world, modal = h.modal, at = h.at, dist = h.dist }
	end
	if moveA ~= nil and moveA >= 1 then
		S.moveAt = nil
	end
	S.holes = out
	return off
end

-- TUT-FIX-1: Kit.Scale sizes the root in WHOLE design px, which can end up to a design px (1 to 2 screen px) short of the right and bottom
-- edge (measured: 1178.65 of 1180). For the dim that is a bright sliver on the screen's edge, so this root is one design px larger than the
-- screen (the ScreenGui clips the excess). Asserted every frame: Kit sets the size again whenever the viewport changes.
local function coverScreen()
	local o = S.handle.override
	local cam = workspace.CurrentCamera
	-- TUT-FIX-1b (orchestrator, on screen 2026-12-01, phone emulator with a notch): the camera's ViewportSize is the SAFE area there
	-- (750 x 381 on an 874 x 401 screen), so the dim stopped short on the right and at the bottom. The ScreenGui itself (ScreenInsets None)
	-- reports the whole screen: size the root from it, and fall back to the camera only if the gui has no size yet.
	local gui = S.root:FindFirstAncestorWhichIsA("ScreenGui")
	-- Only in a running game: in edit mode (the checks) an unrendered ScreenGui reports a size that is not the check's viewport, which put the
	-- hole off its target at 1280 x 720 (ScreensTutorial, gate 2026-12-01); there the camera's size is the right one, as before.
	local full = game:GetService("RunService"):IsRunning() and gui and gui.AbsoluteSize or nil
	local vp = (o and o.viewport) or (full and full.X > 0 and full.Y > 0 and full) or (cam and cam.ViewportSize)
	if not vp then
		return
	end
	local s = Kit.scale()
	local w, h = math.ceil(vp.X / s - 1e-6) + 1, math.ceil(vp.Y / s - 1e-6) + 1
	local cur = S.root.Size
	if cur.X.Offset ~= w or cur.Y.Offset ~= h or cur.X.Scale ~= 0 then
		S.root.Size = UDim2.fromOffset(w, h)
	end
end

function Tutorial._frame(dt: number)
	if not S or not S.spec then
		return
	end
	coverScreen()
	local now = os.clock()
	local spec = S.spec
	local off = targetsNow(now, dt)
	local haveHoles = #S.holes > 0
	-- REL-PT-1: an open screen that is not the step's own hides the whole overlay; the step's own keeps the hole, rims and arrow. Skip waits
	-- for every screen to close (the screen's X is the way back).
	local ms = modalState()
	S.modal = ms
	local foreign = ms ~= nil and ms.own == nil
	S.skip.root.Visible = S.skipOn == true and ms == nil
	-- levels: a screen step with a hole dims; a world step (or a screen step whose target is not on screen) draws the vignette
	local dimT, vigT = 0, 0
	if spec.kind == "screen" and haveHoles then
		dimT = spec.dim or Config.Tutorial.DIM
	elseif spec.kind ~= "screen" or not haveHoles then
		vigT = spec.vignette or Config.Tutorial.VIGNETTE
	end
	if spec.kind == "screen" and spec.dim == 0 then
		dimT, vigT = 0, 0
	end
	-- TUT-PHONE-1 (the manager: "you can barely see under it"): on a phone a step that points at the WORLD (any hole on a world target) has no
	-- dim and no box over it: the world stays as it is, the arrows point. A screen step on a HUD button keeps its dim and hole (they are small).
	local phone = isPhone()
	local worldStep = false
	for _, h in ipairs(S.holes) do
		if h.world then
			worldStep = true
		end
	end
	if phone and worldStep then
		dimT, vigT = 0, spec.vignette or Config.Tutorial.VIGNETTE
	end
	-- M5 W5 (friction audit F8): a screen the player opened themselves hides the dim, the vignette, the rims, the arrow and the edge pointer
	-- until it closes (the plate stays); the dim sat over the screen and its close button, and a hole over a screen read as "opaque"
	local hidden = S.dimHidden == true or foreign
	if hidden then
		dimT, vigT = 0, 0
	end
	local lv = S.levels
	if Kit.reduced() then
		lv.dim, lv.vig = dimT, vigT
	else
		local step = dt / T.LEVEL_S
		lv.dim += math.clamp(dimT - lv.dim, -step * math.max(dimT, lv.dim, 0.25), step * math.max(dimT, lv.dim, 0.25))
		lv.vig += math.clamp(vigT - lv.vig, -step * math.max(vigT, lv.vig, 0.25), step * math.max(vigT, lv.vig, 0.25))
	end
	-- repaint only on change
	local sz = rootSize()
	local parts = { string.format("%.0f,%.0f|%.3f,%.3f|%s|%s|%s|%s", sz.X, sz.Y, lv.dim, lv.vig, tostring(spec.keepEdge), tostring(hidden), tostring(ms ~= nil and ms.own ~= nil), tostring(phone)) }
	for _, h in ipairs(S.holes) do
		table.insert(parts, string.format("%.1f,%.1f,%.1f,%.1f", h.cur.x0, h.cur.y0, h.cur.x1, h.cur.y1))
	end
	local sig = table.concat(parts, ";")
	if sig ~= S.sig then
		S.sig = sig
		if lv.dim > 0.0005 and haveHoles then
			local rects = {}
			for _, h in ipairs(S.holes) do
				table.insert(rects, h.cur)
			end
			paintDim(rects, lv.dim, spec.keepEdge == true)
		else
			hideAll(S.dim)
			S.dimUsed = 0
		end
		paintVignette(lv.vig)
		for i, r in ipairs(S.rims) do
			local h = S.holes[i]
			if h and spec.kind == "screen" and not hidden and not (phone and h.world) then
				local rc = h.cur
				r.white.Visible, r.ink.Visible = true, true
				r.white.Position = UDim2.fromOffset(rc.x0, rc.y0)
				r.white.Size = UDim2.fromOffset(rc.x1 - rc.x0, rc.y1 - rc.y0)
				r.ink.Position = UDim2.fromOffset(rc.x0 - T.RIM_PX, rc.y0 - T.RIM_PX)
				r.ink.Size = UDim2.fromOffset(rc.x1 - rc.x0 + 2 * T.RIM_PX, rc.y1 - rc.y0 + 2 * T.RIM_PX)
			else
				r.white.Visible, r.ink.Visible = false, false
			end
		end
	end
	layoutPlate()
	-- the arrow: at the first hole of a screen step
	-- TUT-ARROW-1: a world hole with no box drawn (a phone, or a world step) gets the world arrow on the target's screen position; a hole that is
	-- drawn (a HUD button, or a world box on a tablet or desktop) keeps the arrow beside its box
	local first = S.holes[1]
	local wantArrow = spec.arrow ~= false and haveHoles and not hidden and (spec.kind == "screen" or first.world == true)
	if wantArrow then
		if first.world and (phone or spec.kind ~= "screen") then
			placeWorldArrow(first)
		else
			placeArrow(first.cur)
		end
	else
		hideArrow()
	end
	-- the edge pointer: a world target not on screen (world steps and screen steps alike)
	if off and (not haveHoles or spec.kind == "world" or phone) and not hidden then
		placePointer(off.dir)
		showPointerDist(off.dist)
	else
		hidePointer()
	end
	paintGhost(now)
end

-- ---------------------------------------------------------------- inspection (the checks)

function Tutorial.snapshot()
	if not S then
		return { built = false }
	end
	local holes = {}
	for _, h in ipairs(S.holes) do
		table.insert(holes, { cur = h.cur, live = h.live })
	end
	local blockers = {}
	for _, d in ipairs(S.root:GetDescendants()) do
		if d:IsA("GuiObject") and d.Visible then
			local isButton = d:IsA("GuiButton")
			if (isButton or d.Active) and not (d:FindFirstAncestor("Skip") or d:FindFirstAncestor("ConfirmDim") or d:FindFirstAncestor("Claim")) and d.Name ~= "ConfirmDim" then
				table.insert(blockers, d:GetFullName())
			end
		end
	end
	return {
		built = true, active = S.spec ~= nil, kind = S.spec and S.spec.kind, holes = holes, dimLevel = S.levels.dim, vigLevel = S.levels.vig, dimFrames = S.dimUsed or 0,
		arrow = S.arrow.rect, arrowSide = S.arrow.side, arrowShown = S.arrow.shown == true, pointer = S.pointer.rect, pointerDir = S.pointer.dir, arrowPx = S.arrow.px, dist = S.dist.Visible and S.dist.Text or nil, distRect = S.dist.Visible and S.dist.AbsoluteSize or nil, phone = isPhone(), plate = S.plateRect, line = S.lineText,
		chipShown = S.chip.Visible, skipShown = S.skip.root.Visible, confirmOpen = S.confirm.dim.Visible, ghost = S.ghostState ~= nil,
		redTag = S.redTag.Visible, blockers = blockers, rootSize = rootSize(), reward = S.reward ~= nil,
		plateSuppressed = S.plateSuppressed == true, modalOpen = S.modal ~= nil, modalOwn = S.modal ~= nil and S.modal.own ~= nil and S.modal.own.name or nil,
		rimsShown = (function()
			for _, r in ipairs(S.rims) do
				if r.white.Visible then
					return true
				end
			end
			return false
		end)(),
	}
end

-- the live rect of a target name now (design px), for the check
function Tutorial.rectOf(name: string)
	if not S then
		return nil
	end
	-- M5 G2: 'a+b' (several holes in one step) resolves to the union of its parts' rects
	if string.find(name, "+", 1, true) then
		local u = nil
		for part in string.gmatch(name, "[^+]+") do
			local r = Tutorial.rectOf(part)
			if not r then
				return nil
			end
			u = if u then { x0 = math.min(u.x0, r.x0), y0 = math.min(u.y0, r.y0), x1 = math.max(u.x1, r.x1), y1 = math.max(u.y1, r.y1) } else table.clone(r)
		end
		return u
	end
	local d = describe(Tutorial.target(name), name)
	return d and d.rect or nil
end

function Tutorial.start(_ctx)
	if S then
		return
	end
	Tutorial.build(Players.LocalPlayer:WaitForChild("PlayerGui"))
	-- REL-CONSOLE: the Skip joins the HUD menu (gamepad L1, then up from the top slot); B answers the skip question with KEEP GOING
	Hud.setPadSkip(function()
		return if S and S.skip and S.skip.root.Visible then S.skip.face else nil
	end)
	Hud.onPadBack(function()
		if Tutorial.confirmOpen() then
			Tutorial.closeConfirm()
			return true
		end
		return false
	end)
end

return Tutorial
