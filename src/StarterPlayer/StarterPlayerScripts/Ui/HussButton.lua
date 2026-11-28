--!nonstrict
-- Ui/HussButton: the round Huss button, the hold bar beside it (Ui/HussBar), the impact star, the PERFECT float and the three pips.
-- A view: plain values in, nothing read from the network (m1-contract.md section I; m3-contract.md section I).
--   setMode("bag"|"fight"|"start"|"hidden")   landed("one"|"two"|"three")   missed()   pressed(bool)   setSpent(bool)
--   holdStart(startAt, zone)  holdEnd(grade, how)  setZone(zone)  cancelHold()   the bar (HussBar): fills once, linearly, to zone.barEnd
--   setHoldHint(bool)   the press-and-hold glyph (an icon, no words) pulsing on the face until the first two- or three-huss release
--   landed("three") floats PERFECT up above the button (M2-08, manager P3); landed("two") is a two-hit pop (the star twice, at the burst's
--   first two beats); landed("one") is the small pop of a single huss: a short star and a squash, no word. The M2 names still work:
--   "perfect" = three, "good" = two, "untimed" = one. setRing is retired (M3-05): a no-op until the old controller is gone.
--   pips(n)   clearPips()   onTap(fn)
-- The button is 120 design px, never under 96 px on screen (the diameter grows when the scale is small). All sizes come from Tokens.ui.
-- The ring and the yellow hit band are gone: the bar is the timing UI. The button does not move (Hud places it with the band's radius).
-- Taps fire on the touch or click going DOWN: TEAM CALL.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local HussBar = require(script.Parent.HussBar)
local Skin = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Skin"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local C, U, N, TY = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Names, Skin.Tokens.type

local HussButton = {}
local S = nil -- the one built instance

local ZERO = Vector2.new(0.5, 0.5)

local function round(parent: Instance, name: string, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = ZERO
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.BorderSizePixel = 0
	f.ZIndex = z
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	f.Parent = parent
	return f
end

local function hussPx(): number
	return Kit.hussDiameter()
end

local function paintFace()
	local base = S.flash and C.flashYellow or C.hussRed
	if S.pressed then
		base = Kit.shade(base, U.pressedFill)
	end
	if S.spent then
		base = Kit.shade(base, U.spentFill)
	end
	S.label.TextTransparency = S.spent and U.spentTextAlpha or 0
	S.face.BackgroundColor3 = base
	S.lip.BackgroundColor3 = Kit.shade(base, U.lipFactor)
	S.face.Position = UDim2.new(0.5, 0, 0.5, S.pressed and U.pressedDropPx or 0)
end

local function layout()
	local H = hussPx()
	S.H = H
	local D = math.ceil(H * U.ringStartScale) + 24
	S.holder.Size = UDim2.fromOffset(D, D)
	local faceD = H - 2 * U.hussOutlinePx
	S.face.Size = UDim2.fromOffset(faceD, faceD)
	S.lip.Size = UDim2.fromOffset(faceD, faceD)
	S.lip.Position = UDim2.new(0.5, 0, 0.5, U.hussLipPx)
	S.hit.Size = UDim2.fromOffset(H, H)
	local a = H
	S.starHolder.Size = UDim2.fromOffset(a, a)
	for _, f in ipairs({ S.starInkA, S.starInkB }) do
		f.Size = UDim2.fromOffset(a + 8, a + 8)
	end
	for _, f in ipairs({ S.starA, S.starB }) do
		f.Size = UDim2.fromOffset(a, a)
	end
	local bandTop = math.floor(H * U.bandOuter / 2) + 9
	S.pipFrame.Position = UDim2.new(0.5, 0, 0.5, -bandTop)
	S.floatBase = bandTop + U.pipPx + 4 -- where a floating grade word starts (just above the pips)
	S.popLabel.Position = UDim2.new(0.5, 0, 0.5, -S.floatBase)
	HussBar.layout(H)
	S.glyph.Size = UDim2.fromOffset(U.holdGlyphPx, U.holdGlyphPx)
	S.glyph.Position = UDim2.new(0.5, 0, 0.5, math.floor(H * 0.27))
	paintFace()
end

local function paintPips(n: number)
	for i, cell in ipairs(S.pipCells) do
		local on = i <= n
		cell.frame.BackgroundColor3 = on and C.hussRed or C.pipEmpty
		cell.line.Visible = on
	end
end

local function applyMode()
	local mode = S.mode
	S.holder.Visible = mode ~= "hidden"
	local live = mode == "bag" or mode == "fight"
	S.pipFrame.Visible = live
	HussBar.setLive(live)
	S.glyph.Visible = live and S.hint == true
end

function HussButton.build(parent: Instance, position: UDim2?)
	HussButton.destroy()
	S = {
		mode = "bag",
		progress = nil,
		lastP = nil,
		hint = false,
		pressed = false,
		flash = false,
		pipN = 0,
		pipGen = 0,
		flashGen = 0,
		popGen = 0,
		taps = {},
		conns = {},
		H = U.hussButtonPx,
	}

	local holder = Instance.new("Frame")
	holder.Name = "HussButton"
	holder.AnchorPoint = ZERO
	holder.Position = position or UDim2.new(1, -184, 1, -142)
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	S.holder = holder

	-- impact star (behind everything): two ink squares and two flash-yellow squares, one turned 45 degrees = 8 points
	local starHolder = round(holder, "Star", 1)
	starHolder.BackgroundTransparency = 1
	starHolder.Visible = false
	starHolder:FindFirstChildOfClass("UICorner"):Destroy()
	local function square(name: string, color: Color3, rot: number, z: number)
		local f = Instance.new("Frame")
		f.Name = name
		f.AnchorPoint = ZERO
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.Rotation = rot
		f.ZIndex = z
		f.Parent = starHolder
		return f
	end
	S.starHolder = starHolder
	S.starInkA = square("InkA", C.ink, 0, 1)
	S.starInkB = square("InkB", C.ink, 45, 1)
	S.starA = square("YellowA", C.flashYellow, 0, 2)
	S.starB = square("YellowB", C.flashYellow, 45, 2)

	-- the hold bar, beside the button
	HussBar.build(holder)

	-- button: lip, face, label
	local lip = round(holder, "Lip", 4)
	lip.BackgroundColor3 = Kit.shade(C.hussRed, U.lipFactor)
	local ls = Instance.new("UIStroke")
	ls.Color = C.ink
	ls.Thickness = U.hussOutlinePx
	ls.Parent = lip
	S.lip = lip

	local face = round(holder, "Face", 5)
	face.BackgroundColor3 = C.hussRed
	local fs = Instance.new("UIStroke")
	fs.Color = C.ink
	fs.Thickness = U.hussOutlinePx
	fs.Parent = face
	S.face = face
	Kit.StudTile(face, 0.5)

	S.label = Kit.Text(face, { name = "Label", text = N.hudWords.huss, size = TY.huss })
	S.label.ZIndex = 6

	-- press-and-hold glyph (an icon, no words; TEAM CALL M3-05-3): a ring around a solid dot on the face under the label.
	-- Drawn from frames, so it is sharp at every scale and carries no asset id. It sits on the face and takes no input.
	local glyph = round(face, "HoldGlyph", 6)
	glyph.AnchorPoint = ZERO
	glyph.BackgroundColor3 = C.white
	glyph.Visible = false
	local gs = Instance.new("UIStroke")
	gs.Color = C.ink
	gs.Thickness = U.wellOutlinePx
	gs.Parent = glyph
	Kit.StudTile(glyph, 0.5) -- UI look pass: the hold glyph's disc carries the tile (round clip)
	local dot = round(glyph, "Dot", 7)
	dot.BackgroundColor3 = C.ink
	dot.Size = UDim2.fromScale(0.34, 0.34)
	S.glyph = glyph

	-- hit area (a plain TextButton; the press is read from the input going down)
	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.AnchorPoint = ZERO
	hit.Position = UDim2.fromScale(0.5, 0.5)
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.AutoButtonColor = false
	hit.ZIndex = 7
	hit.Parent = holder
	S.hit = hit
	table.insert(S.conns, hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			HussButton.pressed(true)
			for _, fn in ipairs(S.taps) do
				task.spawn(fn)
			end
		end
	end))
	table.insert(S.conns, hit.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			HussButton.pressed(false)
		end
	end))

	-- pips, centred above the band
	local pipFrame = Instance.new("Frame")
	pipFrame.Name = "Pips"
	pipFrame.AnchorPoint = Vector2.new(0.5, 1)
	pipFrame.BackgroundTransparency = 1
	pipFrame.Size = UDim2.fromOffset(3 * U.pipPx + 2 * U.pipGap, U.pipPx)
	pipFrame.ZIndex = 8
	pipFrame.Parent = holder
	S.pipFrame = pipFrame
	S.pipCells = {}
	for i = 1, 3 do
		local cell = Instance.new("Frame")
		cell.Name = "Pip" .. i
		cell.BorderSizePixel = 0
		cell.BackgroundColor3 = C.pipEmpty
		cell.Size = UDim2.fromOffset(U.pipPx, U.pipPx)
		cell.Position = UDim2.fromOffset((i - 1) * (U.pipPx + U.pipGap), 0)
		cell.ZIndex = 8
		local st = Instance.new("UIStroke")
		st.Color = C.ink
		st.Thickness = U.pipOutlinePx
		st.Parent = cell
		Kit.StudTile(cell) -- UI look pass: combo pips are surfaces too
		local line = Instance.new("Frame")
		line.Name = "TopLine"
		line.BorderSizePixel = 0
		line.BackgroundColor3 = Kit.lighten(C.hussRed, U.topLineLighten)
		line.Size = UDim2.new(1, 0, 0, 2)
		line.ZIndex = 9
		line.Visible = false
		line.Parent = cell
		cell.Parent = pipFrame
		S.pipCells[i] = { frame = cell, line = line }
	end

	-- GOOD / PERFECT pop (above the pips)
	local pop = Kit.Text(holder, { name = "GradePop", text = "", size = TY.huss, sizeU = UDim2.fromOffset(160, 26), anchor = Vector2.new(0.5, 1) })
	pop.ZIndex = 9
	pop.Visible = false
	S.popLabel = pop

	S.scaleConn = Kit.onScale(function()
		if S then
			layout()
		end
	end)
	layout()
	applyMode()
	return holder
end

function HussButton.destroy()
	if not S then
		return
	end
	for _, c in ipairs(S.conns) do
		c:Disconnect()
	end
	if S.scaleConn then
		S.scaleConn.Disconnect()
	end
	HussBar.destroy()
	S.holder:Destroy()
	S = nil
end

function HussButton.instance()
	return S and S.holder
end

-- The button's diameter in design px right now (120, or more when the scale is small).
function HussButton.diameter(): number?
	return S and S.H
end

function HussButton.parts()
	return S
end

function HussButton.setMode(mode: string)
	if not S then
		return
	end
	assert(mode == "bag" or mode == "fight" or mode == "start" or mode == "hidden", "HussButton.setMode: " .. tostring(mode))
	S.mode = mode
	applyMode()
end

-- Retired (M3-05): the ring is gone. Kept as a no-op so the M2 controller (Ring.lua) does not error until M3-04 replaces it.
function HussButton.setRing(_progress: number?) end

-- The bar (HussBar): see its header. holdStart takes (startAt, zone) or (zone, startAt).
function HussButton.holdStart(a, b)
	if S then
		HussBar.holdStart(a, b)
	end
end

function HussButton.holdEnd(grade: string?, how: string?)
	if S then
		HussBar.holdEnd(grade, how, S.hint == true)
	end
end

function HussButton.setZone(zone)
	if S then
		HussBar.setZone(zone)
	end
end

function HussButton.cancelHold()
	if S then
		HussBar.cancel()
	end
end

-- The press-and-hold glyph: on until the first two- or three-huss release (the controller turns it off). It pulses (a scale breathing
-- on the glyph, never the button, so the tap area stays put).
function HussButton.setHoldHint(on: boolean)
	if not S then
		return
	end
	S.hint = on == true
	S.pulseGen = (S.pulseGen or 0) + 1
	local gen = S.pulseGen
	local live = S.mode == "bag" or S.mode == "fight"
	S.glyph.Visible = S.hint and live
	local sc = S.glyph:FindFirstChild("Pulse")
	if not sc then
		sc = Instance.new("UIScale")
		sc.Name = "Pulse"
		sc.Parent = S.glyph
	end
	sc.Scale = 1
	if S.hint then
		task.spawn(function()
			while S and S.pulseGen == gen and sc.Parent do
				Kit.tween(sc, { Scale = 1.25 }, U.holdGlyphPulseS / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(U.holdGlyphPulseS / 2)
				if not (S and S.pulseGen == gen and sc.Parent) then
					break
				end
				Kit.tween(sc, { Scale = 1 }, U.holdGlyphPulseS / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(U.holdGlyphPulseS / 2)
			end
		end)
	end
end

-- Dim the button while it is spent (the one-huss busy time after a release). Taps still fire.
function HussButton.setSpent(on: boolean)
	if not S then
		return
	end
	S.spent = on == true
	paintFace()
end

function HussButton.pressed(down: boolean)
	if not S then
		return
	end
	S.pressed = down
	paintFace()
end

-- PERFECT floats up above the button: pops in at 1.35x, rises U.perfectRisePx design px (drifting U.perfectDriftPx to the right, clear of the fight plate on a small phone) over U.perfectFloatS, and fades out over the
-- last part. Each one is its own label, so a second Perfect inside the first one's float does not cut it short.
local function floatPerfect()
	local lbl = Kit.Text(S.holder, {
		name = "PerfectFloat",
		text = N.grades.perfect,
		size = TY.title,
		color = C.flashYellow,
		sizeU = UDim2.fromOffset(220, 30),
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 0.5, -S.floatBase),
	})
	lbl.ZIndex = 10
	local outline = lbl:FindFirstChild("Outline")
	Kit.popScale(lbl, U.perfectPopScale, 0.08, 0.1)
	local T = U.perfectFloatS
	Kit.tween(lbl, { Position = UDim2.new(0.5, U.perfectDriftPx, 0.5, -(S.floatBase + U.perfectRisePx)) }, T, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.delay(T * U.perfectFadeFrom, function()
		if lbl.Parent then
			local fade = T * (1 - U.perfectFadeFrom)
			Kit.tween(lbl, { TextTransparency = 1 }, fade, Enum.EasingStyle.Linear)
			if outline then
				Kit.tween(outline, { Transparency = 1 }, fade, Enum.EasingStyle.Linear)
			end
		end
	end)
	task.delay(T + 0.05, function()
		if lbl.Parent then
			lbl:Destroy()
		end
	end)
	return lbl
end

local ALIAS = { perfect = "three", good = "two", untimed = "one" } -- the M2 names, until the old controller is gone

-- One star pop behind the button: from `from` to `to` in `t` seconds, hidden again after `hide` seconds unless another pop came.
local function starPop(from: number, to: number, t: number, hide: number)
	local sc = S.starHolder:FindFirstChild("Pop")
	if not sc then
		sc = Instance.new("UIScale")
		sc.Name = "Pop"
		sc.Parent = S.starHolder
	end
	S.starHolder.Visible = true
	sc.Scale = from
	Kit.tween(sc, { Scale = to }, t)
	S.popGen += 1
	local pg = S.popGen
	task.delay(hide, function()
		if S and S.popGen == pg then
			S.starHolder.Visible = false
		end
	end)
end

-- 'one' | 'two' | 'three': how many hussies the release gave (the controller calls this at the release, the same frame the burst starts).
-- three: the flash, the big star, PERFECT floats. two: two small hits at the burst's first two beats, no word. one: the small pop, no word.
function HussButton.landed(grade: string)
	if not S then
		return
	end
	grade = ALIAS[grade] or grade
	S.landGen = (S.landGen or 0) + 1
	local lg = S.landGen
	S.popLabel.Visible = false
	if grade == "three" then
		S.flashGen += 1
		local gen = S.flashGen
		S.flash = true
		paintFace()
		task.delay(0.08, function()
			if S and S.flashGen == gen then
				S.flash = false
				paintFace()
			end
		end)
		-- bigger on the third punch: the pips decide (the controller passes the grade only)
		starPop(0.5, S.pipN >= 3 and 1.5 or 1.15, 0.12, 0.3)
		floatPerfect()
	elseif grade == "two" then
		local second = (Config.Punch.BEAT[2] or 0.213)
		starPop(0.45, U.twoStarScale, 0.08, 0.14)
		Kit.popScale(S.face, U.twoPopScale, 0.05, 0.08)
		task.delay(second, function()
			if S and S.landGen == lg then
				starPop(0.45, U.twoStarScale, 0.08, 0.14)
				Kit.popScale(S.face, U.twoPopScale, 0.05, 0.08)
			end
		end)
	else
		starPop(0.4, U.oneStarScale, 0.1, 0.2)
		Kit.popScale(S.face, U.onePopScale, 0.05, 0.08)
	end
end

function HussButton.missed()
	if not S then
		return
	end
	Kit.shake(S.face, 6, 2)
end

-- Fix 4 (M4-Q1): a press the post-punch dim swallowed answers with a small shake (3 px once; a Miss is 6 px twice).
HussButton.refusedCount = 0
function HussButton.refused()
	if not S then
		return
	end
	HussButton.refusedCount += 1
	Kit.shake(S.face, 3, 1)
end

function HussButton.pips(n: number)
	if not S then
		return
	end
	n = math.clamp(math.floor(n or 0), 0, 3)
	S.pipGen += 1 -- a new fill cancels a pending clear
	paintPips(n)
	for i = S.pipN + 1, n do
		Kit.popScale(S.pipCells[i].frame, i == 3 and U.pipBigPopScale or U.pipPopScale, 0.08, 0.1)
	end
	S.pipN = n
end

-- All three flash flash-yellow, then clear 0.15 s later (the controller calls this after the third punch).
function HussButton.clearPips()
	if not S or S.pipN == 0 then
		return
	end
	S.pipGen += 1
	local gen = S.pipGen
	for _, cell in ipairs(S.pipCells) do
		cell.frame.BackgroundColor3 = C.flashYellow
		cell.line.Visible = false
	end
	task.delay(0.15, function()
		if S and S.pipGen == gen then
			S.pipN = 0
			paintPips(0)
		end
	end)
end

function HussButton.onTap(fn)
	if S then
		table.insert(S.taps, fn)
	end
end

return HussButton
