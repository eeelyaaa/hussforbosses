--!nonstrict
-- Ui/WorldLabel: the one way to put UI over a thing in the world (M2-05; the manager's rule, 2026-11-25: world labels shrink
-- with distance like the world, or they do not exist). A BillboardGui whose Size is in STUDS (the Scale part of a
-- BillboardGui Size is studs, the Offset part is pixels). Never pass pixel sizes, never AlwaysOnTop, no huge MaxDistance:
-- a label that must be read from far away belongs in the HUD. tools/check_labels.py fails on a BillboardGui with an
-- Offset Size anywhere in src/ or studio/. Display only.
--
-- WorldLabel owns each label's Size (a factor f of its stud size, set every frame by one RenderStepped for all):
--   * far: f = 1, the stud size: it shrinks with distance like the world.
--   * near (M3 close): inside `nearStuds` of the camera f = distance / nearStuds, so it stops growing at nearStuds.
--   * M5 W1-FIX (the orchestrator's look items 3 and 4): a SCREEN-SPACE cap. The label is projected (its depth along the
--     view axis, which is what the screen draws by) and f is cut so its on-screen height is at most
--     clamp(viewport height x CAP_FRAC, CAP_MIN_PX, CAP_MAX_PX) pixels at every device size; the old clamp measured the
--     straight-line distance, so a boss beside or behind the camera's edge (near in depth, farther in a straight line)
--     still drew giant letters. Past the distance where the cap binds it shrinks with distance exactly as before.
--   * when the cap would need f below NEAR_MIN (the thing is right at the lens), and when the label's screen rect overlaps
--     a HUD button or the fight overlay (WorldLabel.occluders, refreshed twice a second), it SHRINKS OUT over OUT_S (and
--     back in when clear, with hysteresis), so it never draws over or under the HUD stack. Callers keep Enabled and the
--     contents: only Size is WorldLabel's.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local WorldLabel = {}

WorldLabel.MAX_DISTANCE = 150 -- studs; past this the label is simply not drawn
WorldLabel.NEAR_MIN = 0.25 -- the smallest f a label is drawn at; below it it shrinks out
-- M5 W1-FIX: the on-screen height cap, per device (a phone's 402 px tall viewport: 64 px; desktop 900: 126 -> 120)
WorldLabel.CAP_FRAC = 0.16
WorldLabel.CAP_MIN_PX = 44
WorldLabel.CAP_MAX_PX = 120
WorldLabel.OUT_S = 0.15 -- shrink out / in
WorldLabel.OCCLUDE_PAD_PX, WorldLabel.CLEAR_PAD_PX = 2, 10 -- hysteresis on the HUD overlap
WorldLabel.OCCLUDER_EVERY_S = 0.5
local entries = {} -- gui -> { w, h, near, f, k (0..1 shrink-out factor), out (bool), rect }
local linked = false

-- ------------------------------------------------------------------------------------------------ the HUD's screen rects
-- Every visible GuiButton of the local player's ScreenGuis (the HUD stack, the Huss/FIGHT button, screens' buttons) and every
-- visible GuiObject named in OCCLUDER_NAMES or carrying the attribute LabelOccluder = true. Viewport pixels.
local OCCLUDER_NAMES = { FightOverlay = true }
local rects = {}
local rectsAt = -1
-- (a button covering more than BIG_SHARE of the screen, e.g. a modal's dim or a tap catcher, is not an occluder)
local BIG_SHARE = 0.4
local function collect(o: Instance, inset: Vector2, out, maxArea: number)
	for _, c in ipairs(o:GetChildren()) do
		if c:IsA("GuiObject") then
			if c.Visible then
				local s = c.AbsoluteSize
				if (c:IsA("GuiButton") or OCCLUDER_NAMES[c.Name] or c:GetAttribute("LabelOccluder") == true) and s.X > 4 and s.X * s.Y < maxArea then
					local p = c.AbsolutePosition + inset
					table.insert(out, { x0 = p.X, y0 = p.Y, x1 = p.X + s.X, y1 = p.Y + s.Y })
				end
				collect(c, inset, out, maxArea)
			end
		elseif c:IsA("Folder") then
			collect(c, inset, out, maxArea)
		end
	end
end
function WorldLabel.occluders(force: boolean?)
	local t = os.clock()
	if not force and t - rectsAt < WorldLabel.OCCLUDER_EVERY_S then
		return rects
	end
	rectsAt = t
	local out = {}
	local lp = Players.LocalPlayer
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	if pg then
		local topInset = GuiService:GetGuiInset()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1, 1)
		for _, sg in ipairs(pg:GetChildren()) do
			if sg:IsA("ScreenGui") and sg.Enabled then
				collect(sg, if sg.IgnoreGuiInset then Vector2.zero else topInset, out, vp.X * vp.Y * BIG_SHARE)
			end
		end
	end
	rects = out
	return out
end

local function overlaps(r, x0, y0, x1, y1, pad)
	for _, q in ipairs(r) do
		if x0 < q.x1 + pad and x1 > q.x0 - pad and y0 < q.y1 + pad and y1 > q.y0 - pad then
			return true
		end
	end
	return false
end

-- The on-screen height cap (pixels) for a viewport height.
function WorldLabel.capPx(viewportY: number): number
	return math.clamp(viewportY * WorldLabel.CAP_FRAC, WorldLabel.CAP_MIN_PX, WorldLabel.CAP_MAX_PX)
end

local lastClock = os.clock()
local function step()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local clk = os.clock()
	local dt = math.min(clk - lastClock, 0.1)
	lastClock = clk
	local cp = cam.CFrame.Position
	local vp = cam.ViewportSize
	local pxPerStudAt1 = vp.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2)) -- pixels per stud at depth 1
	local cap = WorldLabel.capPx(vp.Y)
	local occ = nil
	for gui, e in pairs(entries) do
		if not gui.Parent then
			entries[gui] = nil
		elseif gui.Enabled then
			local a = gui.Adornee
			if a and a:IsA("BasePart") then
				local wp = a.CFrame:PointToWorldSpace(Vector3.zero) + gui.StudsOffset
				local d = (wp - cp).Magnitude
				local f = math.clamp(d / e.near, 0, 1)
				local sp, onScreen = cam:WorldToViewportPoint(wp)
				local wantOut = false
				local atLens = false
				local rect = nil
				if sp.Z > 0.05 then
					-- the screen-space cap: h x f studs at depth sp.Z is h x f x pxPerStudAt1 / sp.Z pixels
					local px = e.h * pxPerStudAt1 / sp.Z
					if px * f > cap then
						f = cap / px
					end
					if f < WorldLabel.NEAR_MIN then
						wantOut, atLens = true, true
					elseif onScreen or (sp.X > -vp.X and sp.X < 2 * vp.X) then
						local hh, hw = e.h * f * pxPerStudAt1 / sp.Z / 2, e.w * f * pxPerStudAt1 / sp.Z / 2
						rect = { sp.X - hw, sp.Y - hh, sp.X + hw, sp.Y + hh }
						occ = occ or WorldLabel.occluders()
						if overlaps(occ, rect[1], rect[2], rect[3], rect[4], if e.out then -WorldLabel.CLEAR_PAD_PX else WorldLabel.OCCLUDE_PAD_PX) then
							wantOut = true
						end
					end
				else
					wantOut, atLens = true, true -- behind the camera's plane
				end
				e.out = wantOut
				e.rect = rect
				local step01 = dt / WorldLabel.OUT_S
				-- at the lens it goes at once (the cap cannot hold there, so a shrink would draw it huge for a few frames); a HUD
				-- overlap shrinks out over OUT_S from a size that is already under the cap
				e.k = if atLens then 0 elseif wantOut then math.max(0, e.k - step01) else math.min(1, e.k + step01)
				local fk = f * e.k
				e.fs = f
				if math.abs(fk - e.f) > 1e-4 then
					e.f = fk
					gui.Size = UDim2.new(e.w * fk, 0, e.h * fk, 0)
				end
			end
		end
	end
end

-- opts: adornee (BasePart, required), parent (default adornee), studsW, studsH (required, studs), offset (Vector3 studs),
-- name, maxDistance (<= 150), enabled (default true), nearStuds (default 1.5 x studsW, min 8)
function WorldLabel.new(opts)
	assert(opts.adornee and opts.studsW and opts.studsH, "WorldLabel.new needs adornee, studsW, studsH")
	local gui = Instance.new("BillboardGui")
	gui.Name = opts.name or "WorldLabel"
	gui.Size = UDim2.new(opts.studsW, 0, opts.studsH, 0) -- Scale = studs, Offset stays 0
	gui.StudsOffset = opts.offset or Vector3.zero
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = math.min(opts.maxDistance or WorldLabel.MAX_DISTANCE, WorldLabel.MAX_DISTANCE)
	gui.ResetOnSpawn = false
	gui.Adornee = opts.adornee
	gui.Enabled = opts.enabled ~= false
	gui.Parent = opts.parent or opts.adornee
	entries[gui] = { w = opts.studsW, h = opts.studsH, near = opts.nearStuds or math.max(opts.studsW * 1.5, 8), f = 1, k = 1, out = false }
	if not linked then
		linked = true
		-- W1-FIX: after every camera writer of the frame (the camera scripts, the fight camera and its shake), right before the
		-- frame is drawn, so the cap is measured against THIS frame's camera (a plain RenderStepped could run first: one frame
		-- of a 616 px tag after a camera jump, measured)
		RunService:BindToRenderStep("HFB_WorldLabel", Enum.RenderPriority.Last.Value - 1, step)
	end
	return gui
end

-- M6 UI-1 (N5, "in the kit's look"): a clean text well behind a label's lines: a rounded plate with an ink outline that fills the whole
-- billboard (so it is sized in studs with it, shrinks with distance and never holds screen size), no studs (a stud field under small text
-- is noise: the style guide's clean text well). fill = a Color3 (default the skin's panel grey), tint 0..1 = how opaque. Returns the plate;
-- the caller's TextLabels sit above it (ZIndex 2). Skin colours come from the caller, never a literal here.
function WorldLabel.plate(gui: BillboardGui, fill: Color3, tint: number?, ink: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = "Plate"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = fill
	f.BackgroundTransparency = 1 - (tint or 0.85)
	f.BorderSizePixel = 0
	f.ZIndex = 1
	f:SetAttribute("TextWell", true)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.22, 0)
	c.Parent = f
	if ink then
		local st = Instance.new("UIStroke")
		st.Color = ink
		st.Thickness = 2
		st.Transparency = 0.2
		st.Parent = f
	end
	f.Parent = gui
	for _, ch in ipairs(gui:GetChildren()) do
		if ch:IsA("GuiObject") and ch ~= f then
			ch.ZIndex = math.max(ch.ZIndex, 2)
		end
	end
	return f
end

-- For callers and checks: the label's drawn size factor (stud size x this), whether it is shrinking out (HUD overlap, at the
-- lens), and its last screen rect { x0, y0, x1, y1 } in viewport pixels (nil off screen).
function WorldLabel.state(gui: BillboardGui)
	local e = entries[gui]
	if not e then
		return nil
	end
	return { f = e.f, fs = e.fs, out = e.out, k = e.k, rect = e.rect, studsH = e.h, studsW = e.w }
end

return WorldLabel
