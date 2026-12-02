--!nonstrict
-- Ui/FightOverlay: the plate across the top of a fight (style guide 6, screen 2; ui-kit/phone-hud-fight.png) and the Run button.
--   show(info)   setHealth(h, max)   setHearts(n)   layoutHearts(total)   setBand(band)   hide()   onRun(fn)
-- M5-F-3 (P3, the boss fights back; m5-fun-ui 3.7, m5-design 1.7): build() also listens to Controllers/FightEvents (the hub; this module
-- never touches Controllers/Fight) and drives the telegraph: windup -> HussButton.windupStart (red rim, closing ring, LET GO! tag, the hold
-- bar's strike line) + the hearts plate pulses once; countered -> COUNTER! (DODGE!) pop; hit -> a red edge flash 0.25 s; moved / ended ->
-- clear. Hearts are 28 px wide (cell 4; 7 to 9 hearts use cell 3), the last one beats (lub-dub every Feel's lastHeart period, 0.85 s).
-- Reduced motion (Controllers/Feel option, or FightOverlay._reduced in checks): no ring motion, no plate drop, no pop, no beat; the red
-- edge flash is a plain fade at low strength. The plate drop-in and shake run only in a running game (or with FightOverlay._motion).
-- info = the Fight.State payload (creatureId, band, health, maxHealth, hearts ...) plus bossName, tierWord (and tier, 1..6, optional:
-- when absent it is read from the creature id "z<zone>_t<tier>"). Names, tier words and band words come from Skin.Names.
-- M5 W5 (m5-fight-rules-2.md: every fight has a 30 s clock; the tutorial's fights have none): a CLOCK PLATE hangs under the fight plate, centred
-- (Fight.State's endsAt, on the server clock; no endsAt = no clock). Calm above Config.Fight.TIME.WARN_S (plate blue, white seconds), warning at
-- WARN_S (alarm orange, a pop, the "Hurry!" toast once a session when the server marks the profile's first clocked fight), urgent at URGENT_S (Huss
-- red, a pop and a tick every second; reduced motion: no pop, a white ring on the plate instead), and "TIME!" when it runs out: a red stamp under the
-- plate that outlives the plate (a time loss hides the overlay at once) and the loss toast. It sits in the strip between the plate's bottom and the
-- toasts (Toasts.place drops below it), clear of the Huss button, the hold bar and the Run button at every size.
-- The plate: boss name, tier chip, band word in its difficulty colour; the health bar (14 px, the boss's tier colour on an ink
-- track); three to nine square-built hearts, as many as the fight started with (a lost heart is pipEmpty) and "150 / 250" beside them. Run is a white button top left,
-- never under 44 px on screen. Nothing here sits over the Huss button (plate bottom y = 128 design px, ring top is below it).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Kit = require(script.Parent.Kit)
local HussButton = require(script.Parent.HussButton)
local BonusChips = require(script.Parent.BonusChips) -- M7 W2 (PET_PROMPTS): the Heart Hedgehog's "+2"
local Skin = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Skin"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local C, U, N, TY = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Names, Skin.Tokens.type

local FightOverlay = {}
local S = nil
FightOverlay._reduced = nil -- check seam: boolean overrides the Feel option
FightOverlay._motion = nil -- check seam: true runs the plate's drop-in in edit mode

local function fightEvents()
	local ok, m = pcall(function()
		return require(script.Parent.Parent.Controllers.FightEvents)
	end)
	return ok and m or nil
end

local function reduced(): boolean
	if FightOverlay._reduced ~= nil then
		return FightOverlay._reduced == true
	end
	local ok, r = pcall(function()
		return require(script.Parent.Parent.Controllers.Feel).options().reducedMotion
	end)
	return ok and r == true
end

local function beatPeriod(): number
	local ok, p = pcall(function()
		return require(ReplicatedStorage.Shared.Config).Feel.EVENTS.lastHeart.pulse.period
	end)
	return (ok and type(p) == "number" and p > 0.4) and p or 0.85
end

local PLATE_W, PLATE_H = 385, 82
local PLATE_TOP = 46 -- below the counter row
local RUN_POS = Vector2.new(12, 59)
local RUN_W, RUN_H = 108, 50
-- FIX-RUN (the manager, 2026-12-01 evening: on PC the Run button shows over the chat; "more in the middle of the left side ... a little lower"):
-- Roblox's chat window sits top left under the top bar: 0.25 of the screen tall (the default window; 0.3 to 0.4 wide) plus its input bar.
-- With a mouse the Run button sits on the left edge at the screen's middle height and never above the chat's bottom + a gap. The left slots
-- are hidden during a fight, so the middle of the left edge is free. Touch keeps the kit's place (the thumb zone; the chat is collapsed there).
local CHAT_H_FRAC, CHAT_BAR_PX, CHAT_GAP_PX = 0.25, 44, 8
local HEART_CELL = 4 -- 28 px wide hearts (m5-fun-ui 3.7: the stakes are bigger than the boss name)
local HEART_Y, HEART_ROW_H = 52, 24
local EDGE_PX = 18 -- the red edge flash's band, design px
local CLOCK_W, CLOCK_H, CLOCK_GAP = 124, 32, 4 -- the clock plate under the fight plate (design px)
FightOverlay.CLOCK_H, FightOverlay.CLOCK_GAP = CLOCK_H, CLOCK_GAP
-- F11 fix (M7 W2): the TIME! stamp is CLOCK_W + 40 wide, but on a narrow screen (640 x 300: 15 px over the hold bar beside the Huss button) it is
-- the clock plate's own width. The word needs about 80 px at 22; 124 holds it with the outline.
local STAMP_W, STAMP_W_NARROW, STAMP_NARROW_BELOW = CLOCK_W + 40, CLOCK_W, 720
FightOverlay._now = nil -- check seam: function() -> server time, replaces workspace:GetServerTimeNow
local hurryShown = false -- the "Hurry!" toast is once a session

local function tierOf(info): number?
	if info.tier then
		return info.tier
	end
	local id = info.creatureId
	if type(id) == "string" then
		local t = string.match(id, "_t(%d+)$")
		return t and tonumber(t) or nil
	end
	return nil
end

-- Draw n hearts in the plate's row 3 (M3-F6-2). They share the width left of the health number (HEART_ROOM design px): the
-- gap shrinks first (8 px down to 2), then the cell (3 px down to 2), so 9 hearts fit at cell 3 without moving the plate
-- (9 x 21 + 8 x 2 = 205; LVL-1: hearts 5 + Heart Hedgehog = 9, Config.Boosts.KEYS.hearts.max).
local HEART_ROOM = 205
function FightOverlay.layoutHearts(n: number)
	if not S or not S.plateRef then
		return
	end
	n = math.clamp(math.floor(n), 1, 9) -- LVL-1: 8 -> 9
	FightOverlay.stopBeat()
	S.beatAt = nil
	for _, h in ipairs(S.hearts) do
		h.holder:Destroy()
	end
	S.hearts = {}
	S.heartMax = n
	local cell = HEART_CELL
	while cell > 2 and n * cell * 7 + (n - 1) * 2 > HEART_ROOM do
		cell -= 1
	end
	local gap = 8
	if n > 1 then
		gap = math.clamp(math.floor((HEART_ROOM - n * cell * 7) / (n - 1)), 2, 8)
	end
	for i = 1, n do
		local h = Kit.PixelHeart(S.plateRef, C.hussRed, cell)
		h.holder.Name = "Heart" .. i
		h.holder.Position = UDim2.fromOffset(U.panelPad + (i - 1) * (cell * 7 + gap), HEART_Y + math.floor((HEART_ROW_H - cell * 6) / 2))
		h.holder.ZIndex = 3
		for _, c in ipairs(h.holder:GetChildren()) do
			c.ZIndex = 3
		end
		S.hearts[i] = h
	end
	if S.heartN then
		FightOverlay.setHearts(S.heartN)
	end
end

-- The last heart beats: a lub-dub, Pulse 1.0 -> 1.18 (0.08 s) -> 1.0 (0.10) -> 1.12 (0.08) -> 1.0, one cycle per period (0.85 s, in step with
-- Feel's heartbeat edge pulse). Reduced: still, with a white mark around the heart instead. The scale lives on a UIScale named "Beat" on the heart.
function FightOverlay.stopBeat()
	if not S then
		return
	end
	S.beatGen = (S.beatGen or 0) + 1
	if S.beatTw then
		S.beatTw:Cancel() -- a swell in flight must not land after the stop
		S.beatTw = nil
	end
	for _, h in ipairs(S.hearts or {}) do
		local sc = h.holder:FindFirstChild("Beat")
		if sc then
			sc.Scale = 1
		end
		local mark = h.holder:FindFirstChild("LastMark")
		if mark then
			mark:Destroy()
		end
	end
end

function FightOverlay.startBeat(i: number)
	if not S then
		return
	end
	local h = S.hearts[i]
	if not h then
		return
	end
	FightOverlay.stopBeat()
	if reduced() then
		local mark = Instance.new("ImageLabel") -- an ImageLabel: studAudit counts a stroked Frame as a surface
		mark.Name = "LastMark"
		mark.BackgroundTransparency = 1
		mark.Size = UDim2.fromScale(1, 1)
		mark.ZIndex = 4
		local ms = Instance.new("UIStroke")
		ms.Color = C.white
		ms.Thickness = 2
		ms.Parent = mark
		mark.Parent = h.holder
		return
	end
	local sc = h.holder:FindFirstChild("Beat")
	if not sc then
		sc = Instance.new("UIScale")
		sc.Name = "Beat"
		sc.Parent = h.holder
	end
	local gen = S.beatGen
	local period = beatPeriod()
	task.spawn(function()
		while S and S.beatGen == gen and sc.Parent do
			local rest = period - 0.34
			for _, st in ipairs({ { 1.18, 0.08 }, { 1.0, 0.10 }, { 1.12, 0.08 }, { 1.0, 0.08 } }) do
				if not (S and S.beatGen == gen and sc.Parent) then
					return
				end
				S.beatTw = Kit.tween(sc, { Scale = st[1] }, st[2])
				task.wait(st[2])
			end
			task.wait(math.max(0.05, rest))
		end
	end)
end

local POWER_ICON_PX = 22

-- the shortest form of a number for the header: the one rule every screen uses (Counters.short: 99.9K, 15M); the commas below 10,000
local function shortNum(n: number): string
	local ok, Counters = pcall(function()
		return require(script.Parent.Counters)
	end)
	if ok and type(Counters) == "table" and type(Counters.short) == "function" then
		return Counters.short(n)
	end
	return Kit.commas(n)
end

-- REL-FIGHT-HDR: lay the header's words out. Row 1 (name, the boss's Power, rarity chip, difficulty word): the name and the difficulty word shrink
-- 18 -> 16 -> 14 (the kit's size ladder; the 14 px on-screen floor still applies), then the Power drops to its short form (1.5M), then the gaps close.
-- Row 3: "HP 99,995 / 100,000" right-aligned in what the hearts leave; the full commas first, the short form (99.9K / 100K) only when they do not fit.
-- Nothing is cut: a label is never truncated here.
function FightOverlay.fit()
	-- integration gate 2026-12-02 (TutorialFixes: FightOverlay:258 index nil with 'Padding'): a plate whose HUD was destroyed without
	-- FightOverlay.destroy() (a HUD rebuild) has lost its children; fitting it is a no-op until build() makes a new one
	if not S or not S.row or not S.row.Parent or not S.row:FindFirstChildOfClass("UIListLayout") then
		return
	end
	-- row 1
	local pFull = if S.bossPower then Kit.commas(S.bossPower) else ""
	local pShort = if S.bossPower then shortNum(S.bossPower) else ""
	local chipW = Kit.measure(S.chipText.Text, TY.small, 100000).X + 16
	local nameT, bandT = S.name.Text, S.bandWord.Text
	local function total(d: number, ptext: string, gap: number)
		local w = Kit.measure(nameT, d, 100000).X + chipW + 3 * gap
		if bandT ~= "" then
			w += Kit.measure(bandT, d, 100000).X
		end
		if ptext ~= "" then
			w += POWER_ICON_PX + 3 + Kit.measure(ptext, TY.small, 100000).X
		end
		return w
	end
	local pickD, pickP, pickGap = TY.small, pShort, 4
	local found = false
	local pickW = PLATE_W
	-- the plate keeps its width (385) unless the words cannot fit even at the ladder's end; then it widens in steps (never taller)
	-- the full number ("1,500,000", the one the world label shows) is tried at every width before the short form ("1.5M") is
	for _, ptext in ipairs({ pFull, pShort }) do
		for _, W in ipairs({ PLATE_W, 430, 480, 540, 600 }) do
			local inner = W - 2 * U.panelPad
			for _, gap in ipairs({ U.gap, 4 }) do
				for _, d in ipairs({ TY.button, 16, TY.small }) do
					if not found and total(d, ptext, gap) <= inner then
						pickD, pickP, pickGap, pickW, found = d, ptext, gap, W, true
					end
				end
			end
		end
	end
	if not found then
		pickW = 600
	end
	local inner = pickW - 2 * U.panelPad
	if S.plateW ~= pickW then
		S.plateW = pickW
		S.plate.Size = UDim2.fromOffset(pickW, PLATE_H)
		if S.placeArgs then
			FightOverlay.place(table.unpack(S.placeArgs, 1, 5)) -- the plate is centred: a new width needs the push-right rule again
		end
	end
	S.name.TextSize = Kit.textSize(pickD)
	S.bandWord.TextSize = Kit.textSize(pickD)
	S.powerText.Text = pickP
	S.powerTag.Visible = pickP ~= ""
	S.row:FindFirstChildOfClass("UIListLayout").Padding = UDim.new(0, pickGap)
	S.rowFit = { plateW = pickW, size = pickD, power = pickP, gap = pickGap, fits = found, width = total(pickD, pickP, pickGap), inner = inner }
	-- row 3
	local right = U.panelPad
	for _, h in ipairs(S.hearts) do
		right = math.max(right, h.holder.Position.X.Offset + h.holder.Size.X.Offset)
	end
	local avail = inner + U.panelPad - right - 8
	local hp = (N.hudWords and N.hudWords.hp) or "HP"
	local h, m = math.max(0, S.health or 0), S.max or 1
	local full = hp .. " " .. Kit.commas(h) .. " / " .. Kit.commas(m)
	local short = hp .. " " .. shortNum(h) .. " / " .. shortNum(m)
	local text = full
	if Kit.measure(full, TY.small, 100000).X > avail then
		text = short
	end
	S.healthText.Text = text
	S.healthText.Size = UDim2.fromOffset(math.max(40, avail), math.max(20, Kit.textSize(TY.small) + 4))
	S.healthFit = { text = text, avail = avail, short = text == short and text ~= full }
end

function FightOverlay.build(parent: Instance)
	FightOverlay.destroy()
	S = { runCallbacks = {}, hearts = 3, health = 0, max = 1, conns = {}, beatGen = 0, edgeGen = 0 }

	local group = Instance.new("Folder")
	group.Name = "FightOverlay"
	group.Parent = parent
	S.group = group

	local plate = Kit.Panel(group, {
		name = "Plate",
		fill = C.panelGrey,
		size = UDim2.fromOffset(PLATE_W, PLATE_H),
		position = UDim2.new(0.5, 0, 0, PLATE_TOP),
		anchor = Vector2.new(0.5, 0),
	})
	plate.Visible = false
	S.plate = plate

	-- row 1: name, tier chip, band word (centred, laid out by a UIListLayout)
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -2 * U.panelPad, 0, 28)
	row.Position = UDim2.fromOffset(U.panelPad, 3)
	row.ZIndex = 3
	row.Parent = plate
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, U.gap)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row

	S.name = Kit.Text(row, { name = "BossName", text = "", size = TY.button, sizeU = UDim2.fromOffset(0, 28) })
	S.name.AutomaticSize = Enum.AutomaticSize.X
	S.name.LayoutOrder = 1

	-- REL-FIGHT-HDR (the manager, 2026-12-01: "some bosses show different amounts than what they actually are"): the world label is the boss's POWER, the
	-- health number is 10 x it. The header names both: the boss's Power (the fist, the same number the world label shows) after the name, "HP" before the health.
	local powerTag = Instance.new("Frame")
	powerTag.Name = "PowerTag"
	powerTag.BackgroundTransparency = 1
	powerTag.Size = UDim2.fromOffset(0, 28)
	powerTag.AutomaticSize = Enum.AutomaticSize.X
	powerTag.LayoutOrder = 2
	powerTag.ZIndex = 3
	powerTag.Parent = row
	local pl = Instance.new("UIListLayout")
	pl.FillDirection = Enum.FillDirection.Horizontal
	pl.VerticalAlignment = Enum.VerticalAlignment.Center
	pl.Padding = UDim.new(0, 3)
	pl.SortOrder = Enum.SortOrder.LayoutOrder
	pl.Parent = powerTag
	local fist = Kit.Icon(powerTag, "power", { name = "Fist", size = POWER_ICON_PX, standIn = C.flashYellow })
	fist.LayoutOrder = 1
	fist.ZIndex = 4
	S.powerTag, S.powerIcon = powerTag, fist
	S.powerText = Kit.Text(powerTag, { name = "PowerNumber", text = "", size = TY.small, sizeU = UDim2.fromOffset(0, 28) })
	S.powerText.AutomaticSize = Enum.AutomaticSize.X
	S.powerText.LayoutOrder = 2
	S.powerText.ZIndex = 4
	S.row = row

	local chip = Kit.Plate(row, { name = "TierChip", fill = C.tier[1], size = UDim2.fromOffset(0, U.tierChipH), outline = U.wellOutlinePx })
	chip.AutomaticSize = Enum.AutomaticSize.X
	chip.LayoutOrder = 3
	S.chip = chip
	S.chipText = Kit.Text(chip, { name = "Word", text = "", size = TY.small, sizeU = UDim2.fromOffset(0, U.tierChipH) })
	S.chipText.AutomaticSize = Enum.AutomaticSize.X
	local chipPad = Instance.new("UIPadding") -- UI look pass: on the word, so the chip's stud tile reaches its edges
	chipPad.PaddingLeft = UDim.new(0, 8)
	chipPad.PaddingRight = UDim.new(0, 8)
	chipPad.Parent = S.chipText

	S.bandWord = Kit.Text(row, { name = "BandWord", text = "", size = TY.button, sizeU = UDim2.fromOffset(0, 28) })
	S.bandWord.AutomaticSize = Enum.AutomaticSize.X
	S.bandWord.LayoutOrder = 4

	-- row 2: health bar on an ink track
	local track = Instance.new("Frame")
	track.Name = "HealthTrack"
	track.BackgroundColor3 = C.ink
	track.BorderSizePixel = 0
	track.Size = UDim2.new(1, -2 * U.panelPad, 0, U.healthBarH)
	track.Position = UDim2.fromOffset(U.panelPad, 33)
	track.ZIndex = 3
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0, U.radiusPx)
	tc.Parent = track
	local ts = Instance.new("UIStroke")
	ts.Color = C.ink
	ts.Thickness = U.wellOutlinePx
	ts.Parent = track
	Kit.StudTile(track) -- UI look pass: the health track is a surface too
	track.Parent = plate
	local fill = Instance.new("Frame")
	fill.Name = "HealthFill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = C.tier[1]
	fill.Size = UDim2.fromScale(1, 1)
	fill.ZIndex = 4
	local fcorner = Instance.new("UICorner")
	fcorner.CornerRadius = UDim.new(0, U.radiusPx)
	fcorner.Parent = fill
	fill.Parent = track
	S.track, S.fill = track, fill

	-- row 3: hearts (3 to 9, LVL-1; M3-F6-2: drawn from the fight's own count) and the health number
	S.hearts = {}
	S.plateRef = plate
	S.heartMax = 3
	FightOverlay.layoutHearts(3)
	S.healthText = Kit.Text(plate, {
		name = "HealthNumber",
		text = "",
		size = TY.small,
		align = Enum.TextXAlignment.Right,
		anchor = Vector2.new(1, 0),
		position = UDim2.new(1, -U.panelPad, 0, HEART_Y + 2),
		sizeU = UDim2.fromOffset(150, 20),
	})
	S.healthText.ZIndex = 3
	S.scaleFitConn = Kit.onScale(function()
		if S then
			FightOverlay.fit()
		end
	end)

	-- Run (white), top left, touch target never under 44 px on screen
	local run = Kit.Button(group, {
		name = "Run",
		text = N.hudWords.run,
		fill = C.white,
		ink = true,
		textSize = TY.button,
		size = UDim2.fromOffset(RUN_W, RUN_H),
		position = UDim2.fromOffset(RUN_POS.X, RUN_POS.Y),
	})
	run.root.Visible = false
	run.onActivated(function()
		for _, fn in ipairs(S.runCallbacks) do
			task.spawn(fn)
		end
	end)
	S.run = run

	S.scaleConn = Kit.onScale(function()
		if S then
			local h = math.max(RUN_H, Kit.minDesign(U.touchMin))
			run.root.Size = UDim2.fromOffset(math.max(RUN_W, Kit.minDesign(U.touchMin)), h)
			if S.placeArgs then
				run.root.Position = UDim2.fromOffset(S.placeArgs[1], FightOverlay.runTop(S.placeArgs[2])) -- a new size or input mode moves the mouse place
			end
		end
	end)
	run.root.Size = UDim2.fromOffset(math.max(RUN_W, Kit.minDesign(U.touchMin)), math.max(RUN_H, Kit.minDesign(U.touchMin)))

	-- the clock plate (a child of the fight plate: it shows, hides and pops with it) and the TIME! stamp (a child of the group: it outlives the plate)
	local clock = Kit.Plate(plate, { name = "ClockPlate", fill = C.plateBlue, size = UDim2.fromOffset(CLOCK_W, CLOCK_H), position = UDim2.new(0.5, 0, 1, CLOCK_GAP), anchor = Vector2.new(0.5, 0) })
	clock.ZIndex = 3
	clock.Visible = false
	local clockText = Kit.Text(clock, { name = "Seconds", text = "", size = TY.button })
	clockText.ZIndex = 5
	S.clock = { plate = clock, text = clockText, state = "off", secs = nil, gen = 0 }
	local stamp = Kit.Plate(group, { name = "TimeUp", fill = C.hussRed, size = UDim2.fromOffset(STAMP_W, 46), position = UDim2.new(0.5, 0, 0, PLATE_TOP + PLATE_H + CLOCK_GAP), anchor = Vector2.new(0.5, 0) })
	stamp.ZIndex = 20
	stamp.Visible = false
	local stampText = Kit.Text(stamp, { name = "Word", text = (N.ui.fightClock and N.ui.fightClock.timeUp) or "", size = TY.title })
	stampText.ZIndex = 22
	S.timeUp = { plate = stamp, text = stampText, gen = 0 }
	S.rbx = {}
	-- Fight.State is read here only to show the clock: started carries endsAt, a loss with reason 'time' is the stamp, any end stops the clock
	task.spawn(function()
		local okN, Net = pcall(function()
			return require(ReplicatedStorage.Shared.Net)
		end)
		if not okN then
			return
		end
		local okR, remote = pcall(function()
			return Net.get("Fight", "State")
		end)
		if okR and remote and S and S.clock then
			table.insert(S.rbx, remote.OnClientEvent:Connect(function(p)
				if typeof(p) ~= "table" or not S then
					return
				end
				if p.state == "loss" and p.reason == "time" then
					FightOverlay.timeUp()
				elseif p.state == "win" or p.state == "loss" or p.state == "run" then
					FightOverlay.clearClock()
				end
			end))
		end
	end)

	-- M7 W2: the giant's "BEATEN. Next in ..." on the Huss button (a look twice a second; nothing runs while the giant flags are off)
	local token = {}
	S.beatenToken = token
	task.spawn(function()
		while S and S.beatenToken == token do
			local on = FightOverlay._giantOn
			if on == nil then
				on = Config.Features.client("GIANT") and Config.Features.client("BOSS_HOURS")
			end
			if on or FightOverlay.beatenShown then
				pcall(FightOverlay.syncBeaten)
			end
			task.wait(0.5)
		end
	end)

	-- M5-F-3: the red edge flash (a hit): four bands round the screen edge, under every HUD piece, taking no input
	local edge = Instance.new("Frame")
	edge.Name = "EdgeFlash"
	edge.BackgroundTransparency = 1
	edge.Size = UDim2.fromScale(1, 1)
	edge.ZIndex = 1
	edge.Visible = false
	edge.Parent = group
	S.edgeBands = {}
	for _, d in ipairs({
		{ "Top", UDim2.new(1, 0, 0, EDGE_PX), UDim2.new() },
		{ "Bottom", UDim2.new(1, 0, 0, EDGE_PX), UDim2.new(0, 0, 1, -EDGE_PX) },
		{ "Left", UDim2.new(0, EDGE_PX, 1, 0), UDim2.new() },
		{ "Right", UDim2.new(0, EDGE_PX, 1, 0), UDim2.new(1, -EDGE_PX, 0, 0) },
	}) do
		local b = Instance.new("Frame")
		b.Name = d[1]
		b.BorderSizePixel = 0
		b.BackgroundColor3 = C.band.brutal
		b.BackgroundTransparency = 1
		b.Size, b.Position = d[2], d[3]
		b.ZIndex = 1
		b.Parent = edge
		table.insert(S.edgeBands, b)
	end
	S.edge = edge

	-- the hub's events (Controllers/FightEvents: fired by Controllers/Fight, F-2). No hub, no telegraph, no error.
	local FE = fightEvents()
	if FE then
		table.insert(S.conns, FE.on("windup", FightOverlay.onWindup))
		table.insert(S.conns, FE.on("countered", FightOverlay.onCountered))
		table.insert(S.conns, FE.on("hit", FightOverlay.onHit))
		table.insert(S.conns, FE.on("moved", FightOverlay.clearTelegraph))
		table.insert(S.conns, FE.on("ended", FightOverlay.clearTelegraph))
	end
	return group
end

-- ------------------------------------------------------------------------------------------------ M5-F-3: the telegraph

-- A wind-up starts: rim, ring, tag and the bar's strike line (HussButton), and the hearts plate pops once. One onset per wind-up.
function FightOverlay.onWindup(info)
	if not S then
		return
	end
	HussButton.windupStart(info, reduced())
	if S.plate.Visible and not reduced() then
		Kit.popScale(S.plate, 1.08, 0.06, 0.10)
	end
end

function FightOverlay.onCountered(info)
	if not S then
		return
	end
	HussButton.windupEnd()
	HussButton.counterPop(type(info) == "table" and info.mode or nil, reduced())
end

-- The strike landed: the telegraph clears and the screen edge flashes red for 0.25 s.
function FightOverlay.onHit(_info)
	if not S then
		return
	end
	HussButton.windupEnd()
	FightOverlay.edgeFlash()
end

function FightOverlay.clearTelegraph(_info)
	HussButton.windupEnd()
end

function FightOverlay.edgeFlash()
	if not S or not S.edge then
		return
	end
	S.edgeGen += 1
	local gen = S.edgeGen
	local calm = reduced() -- a plain fade at low strength, no flash
	local from = calm and 0.75 or 0.3
	S.edge.Visible = true
	for _, b in ipairs(S.edgeBands) do
		b.BackgroundTransparency = from
		Kit.tween(b, { BackgroundTransparency = 1 }, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end
	task.delay(0.28, function()
		if S and S.edgeGen == gen then
			S.edge.Visible = false
		end
	end)
end

function FightOverlay.destroy()
	if S then
		for _, c in ipairs(S.conns or {}) do
			c()
		end
		FightOverlay.stopBeat()
		HussButton.windupEnd()
		if S.scaleConn then
			S.scaleConn.Disconnect()
		end
		if S.scaleFitConn then
			S.scaleFitConn.Disconnect()
		end
		if S.clock then
			S.clock.gen += 1
		end
		for _, c in ipairs(S.rbx or {}) do
			c:Disconnect()
		end
		S.group:Destroy()
		S = nil
	end
end

function FightOverlay.instance()
	return S and S.group
end

function FightOverlay.parts()
	return S
end

function FightOverlay.setHealth(h: number, max: number)
	if not S then
		return
	end
	S.health, S.max = h, max
	local frac = max > 0 and math.clamp(h / max, 0, 1) or 0
	local before = S.fill.Size.X.Scale
	Kit.tween(S.fill, { Size = UDim2.fromScale(frac, 1) }, 0.12)
	if before - frac >= 0.10 and not reduced() then
		Kit.popScale(S.track, 1.06, 0.04, 0.08) -- a hit of 10 percent or more: the bar bumps
	end
	FightOverlay.fit()
end

-- n = hearts left. The row holds as many hearts as the fight started with (show's info.hearts, 3..9); a count above that
-- (setHearts called before show) widens the row.
function FightOverlay.setHearts(n: number)
	if not S then
		return
	end
	n = math.clamp(math.floor(n), 0, 8)
	if n > #S.hearts then
		S.heartN = n
		FightOverlay.layoutHearts(n)
	end
	local was = S.heartN
	S.heartN = n
	for i, h in ipairs(S.hearts) do
		h.setColor(i <= n and C.hussRed or C.pipEmpty)
	end
	-- a lost heart (Feel's playerHit pops it and throws the shards: not doubled): the hearts that remain shake 3 px once
	if was ~= nil and n < was and not reduced() then
		for i = 1, math.min(n, #S.hearts) do
			Kit.shake(S.hearts[i].holder, 3, 1)
		end
	end
	if n == 1 then
		if S.beatAt ~= 1 then
			S.beatAt = 1
			FightOverlay.startBeat(1)
		end
	elseif S.beatAt then
		S.beatAt = nil
		FightOverlay.stopBeat()
	end
end

-- ------------------------------------------------------------------------------------------------ M7 W2: what the pets add (flag PET_PROMPTS)

-- Heart Hedgehog (m7-spec 7.3): the two extra hearts carry their own outline (gold: Robux) and pop in a beat after the others with "+2".
-- Owners only; the hearts' count is the server's (info.hearts already holds the pet's two). The outline stays all fight; the "+2" chip is a
-- moment (BONUS_CHIP_S), large the first time in a session. Reduced motion: no pop, the chip just appears.
FightOverlay.BONUS_POP_DELAY_S, FightOverlay.BONUS_CHIP_S = 0.25, 1.6
function FightOverlay.paintBonusHearts()
	if not S or not S.hearts then
		return
	end
	for _, h in ipairs(S.hearts) do
		local m = h.holder:FindFirstChild("BonusMark")
		if m then
			m:Destroy()
		end
		local ps = h.holder:FindFirstChild("BonusPop")
		if ps then
			ps:Destroy()
		end
	end
	if S.bonusChip then
		S.bonusChip:Destroy()
		S.bonusChip = nil
	end
	S.bonusGen = (S.bonusGen or 0) + 1
	local gen = S.bonusGen
	local extra = BonusChips.benefit("pet_guard", "hearts", "add")
	local total = #S.hearts
	if not extra or extra < 1 or total < 3 + extra or not BonusChips.active("pet_guard") then
		return
	end
	local first = total - extra + 1
	local animate = not reduced() and (RunService:IsRunning() or FightOverlay._motion == true)
	for i = first, total do
		local holder = S.hearts[i].holder
		local mark = Instance.new("ImageLabel") -- an ImageLabel: studAudit counts a stroked Frame as a surface
		mark.Name = "BonusMark"
		mark.BackgroundTransparency = 1
		mark.Size = UDim2.new(1, 4, 1, 4)
		mark.Position = UDim2.fromOffset(-2, -2)
		mark.ZIndex = 4
		local ms = Instance.new("UIStroke")
		ms.Color = C.shopGold
		ms.Thickness = 2
		ms.Parent = mark
		mark.Parent = holder
		if animate then
			local ps = Instance.new("UIScale")
			ps.Name = "BonusPop"
			ps.Scale = 0
			ps.Parent = holder
			task.delay(FightOverlay.BONUS_POP_DELAY_S, function()
				if S and S.bonusGen == gen and ps.Parent then
					Kit.tween(ps, { Scale = 1 }, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				end
			end)
		end
	end
	local chip = BonusChips.make(S.plateRef, "pet_guard", "hearts", { n = extra })
	if chip then
		local a, b = S.hearts[first].holder, S.hearts[total].holder
		local x0 = a.Position.X.Offset
		local x1 = b.Position.X.Offset + b.Size.X.Offset
		chip.AnchorPoint = Vector2.new(0.5, 1)
		chip.Position = UDim2.fromOffset((x0 + x1) / 2, HEART_Y - 2)
		chip.ZIndex = 6
		for _, d in ipairs(chip:GetDescendants()) do
			if d:IsA("GuiObject") then
				d.ZIndex += 3
			end
		end
		S.bonusChip = chip
		task.delay(FightOverlay.BONUS_POP_DELAY_S + FightOverlay.BONUS_CHIP_S, function()
			if S and S.bonusGen == gen and S.bonusChip == chip then
				chip:Destroy()
				S.bonusChip = nil
			end
		end)
	end
end

-- "BEATEN. Next in 51:20" (m7-spec 1.6 item 7): on the Huss button's FIGHT face when the roamer in range is the giant and this player already won
-- this Boss Hour. The time is the chip's (EventChip.giantNow, the server's next start). Flags GIANT and BOSS_HOURS off: nil, the button is today's.
FightOverlay._giantOn = nil -- check seam: boolean overrides both flags
FightOverlay._giantRange = nil -- check seam: boolean overrides "the giant is the roamer in range"
function FightOverlay.beatenText(): string?
	local line = N.ui.giantBeaten
	if typeof(line) ~= "string" then
		return nil
	end
	local on = FightOverlay._giantOn
	if on == nil then
		on = Config.Features.client("GIANT") and Config.Features.client("BOSS_HOURS")
	end
	if not on then
		return nil
	end
	local okE, EC = pcall(function()
		return require(script.Parent.EventChip)
	end)
	if not (okE and type(EC) == "table" and type(EC.view) == "function" and type(EC.giantNow) == "function") then
		return nil
	end
	local v = EC.view()
	if not (v and v.kind == "giant" and v.running and v.won) then
		return nil
	end
	local _, nextText = EC.giantNow()
	if not nextText then
		return nil
	end
	local t = string.gsub(line, "{time}", nextText)
	return (string.gsub(t, "%. ", ".\n", 1)) -- two lines on the round face: "BEATEN." / "Next in 51:20"
end

local function giantInRange(): boolean
	if FightOverlay._giantRange ~= nil then
		return FightOverlay._giantRange == true
	end
	local lp = Players.LocalPlayer
	local root = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	local ok, id = pcall(function()
		return require(script.Parent.Parent.Controllers.BossVisuals).inRange(root.Position)
	end)
	return ok and id ~= nil and id == Config.Giant.ROAMER
end

-- One look: the caption over the button's own word while it applies, the word back when it does not. Called by the 0.5 s loop in build().
FightOverlay.beatenShown = false
function FightOverlay.syncBeaten()
	local parts = HussButton.parts()
	local face, label = parts and parts.face, parts and parts.label
	if not (face and label and face.Parent) then
		FightOverlay.beatenShown = false
		return
	end
	local text = if giantInRange() then FightOverlay.beatenText() else nil
	local cap = face:FindFirstChild("BeatenCaption")
	if not text then
		if cap then
			cap:Destroy()
			label.Visible = true
		end
		FightOverlay.beatenShown = false
		return
	end
	if not cap then
		cap = Kit.Text(face, { name = "BeatenCaption", text = text, size = TY.small, sizeU = UDim2.fromScale(0.86, 0.7), position = UDim2.fromScale(0.07, 0.15) })
		cap.TextWrapped = true
		cap.ZIndex = 7
	end
	cap.Text = text
	label.Visible = false
	FightOverlay.beatenShown = true
end

function FightOverlay.setBand(band: string)
	if not S then
		return
	end
	S.band = band
	S.bandWord.Text = string.upper(N.bands[band] or band)
	S.bandWord.TextColor3 = C.band[band] or C.white
	FightOverlay.fit()
end

function FightOverlay.show(info)
	if not S then
		return
	end
	local tier = tierOf(info)
	local name = info.bossName or (N.creatures and N.creatures[info.creatureId]) or ""
	local word = info.tierWord or (tier == 0 and N.rarity.starter) or (tier and N.tiers[tier]) or ""
	S.name.Text = string.upper(name)
	S.chipText.Text = string.upper(word)
	local tc = (tier == 0 and C.rarity.starter) or (tier and C.tier[tier]) or C.tier[1]
	S.chip.BackgroundColor3 = tc
	S.fill.BackgroundColor3 = tc
	if info.band then
		FightOverlay.setBand(info.band)
	end
	if info.health and info.maxHealth then
		S.fill.Size = UDim2.fromScale(math.clamp(info.health / math.max(info.maxHealth, 1), 0, 1), 1)
		S.health, S.max = info.health, info.maxHealth
	end
	-- the boss's Power: the server's bossPower when the payload has it, else health / HEALTH_PER_POWER (health is exactly that x Power)
	local hpp = (Config.Fight and Config.Fight.HEALTH_PER_POWER) or 10
	S.bossPower = if type(info.bossPower) == "number" and info.bossPower > 0 then info.bossPower elseif info.maxHealth then info.maxHealth / hpp else nil
	local total = math.clamp(math.floor(info.hearts or 3), 3, 9) -- LVL-1: 8 -> 9; never fewer than the base three slots
	if total ~= #S.hearts then
		S.heartN = nil
		FightOverlay.layoutHearts(total)
	end
	S.heartN = nil -- a fresh fight: no lost-heart shake for the first count
	S.beatAt = nil
	FightOverlay.setHearts(info.hearts or 3)
	FightOverlay.paintBonusHearts()
	FightOverlay.fit()
	local wasHidden = not S.plate.Visible
	S.plate.Visible = true
	S.run.root.Visible = true
	if type(info.endsAt) == "number" then
		FightOverlay.setClock(info.endsAt, info.timeLimitS, info.clockHint == true)
	else
		FightOverlay.clearClock() -- no clock: the tutorial's fights, an older server
	end
	-- the plate drops in (0.15 s Quad Out, then a 4 px shake: the guide's banner rule). Only in a running game: edit-mode checks measure rects.
	if wasHidden and not reduced() and (RunService:IsRunning() or FightOverlay._motion == true) then
		S.dropGen = (S.dropGen or 0) + 1
		local gen = S.dropGen
		local rest = S.plateTarget or S.plate.Position
		S.plate.Position = rest - UDim2.fromOffset(0, 60)
		Kit.tween(S.plate, { Position = rest }, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.16, function()
			if S and S.dropGen == gen then
				S.plate.Position = S.plateTarget or rest
				Kit.shake(S.plate, 4, 1)
			end
		end)
	end
end

-- Run's top (design px). Touch: the place Hud passes (under the counters). Mouse: the left edge's middle, never above that place nor above the
-- chat window's bottom (screen px: top bar + 0.25 of the screen + the input bar + a gap).
function FightOverlay.runTop(hudY: number): number
	if not (Kit.isMouse() and S and S.group and S.group.Parent and S.group.Parent:IsA("GuiObject")) then
		return hudY
	end
	local s = Kit.scale()
	local rootH = S.group.Parent.AbsoluteSize.Y / s
	if rootH <= 0 then
		return hudY
	end
	local h = S.run.root.Size.Y.Offset
	local chatBottom = (GuiService.TopbarInset.Max.Y + CHAT_H_FRAC * rootH * s + CHAT_BAR_PX + CHAT_GAP_PX) / s
	return math.max(hudY, rootH / 2 - h / 2, chatBottom)
end

-- Hud places the overlay under the real top bar: Run sits under the Power/cash plates (kit: top left, below the counter row),
-- the plate's top is never above plateTop (design px). Called by Hud.place on every scale or TopbarInset change.
function FightOverlay.place(runX: number, runY: number, plateTop: number?, plateMinLeft: number?, rootW: number?)
	if not S then
		return
	end
	S.placeArgs = { runX, runY, plateTop, plateMinLeft, rootW }
	S.run.root.Position = UDim2.fromOffset(runX, FightOverlay.runTop(runY))
	-- the plate stays centred, but is pushed right when the counter row (plateMinLeft, design px) would reach it
	local dx = 0
	if plateMinLeft and rootW then
		dx = math.max(0, plateMinLeft - (rootW / 2 - (S.plateW or PLATE_W) / 2))
	end
	S.plateTarget = UDim2.new(0.5, dx, 0, math.max(PLATE_TOP, plateTop or 0))
	S.plate.Position = S.plateTarget
	if S.timeUp then
		local sw = if rootW and rootW < STAMP_NARROW_BELOW then STAMP_W_NARROW else STAMP_W
		S.timeUp.plate.Size = UDim2.fromOffset(sw, S.timeUp.plate.Size.Y.Offset)
		S.timeUp.plate.Position = UDim2.new(0.5, dx, 0, math.max(PLATE_TOP, plateTop or 0) + PLATE_H + CLOCK_GAP) -- the TIME! stamp follows the plate
	end
end

function FightOverlay.hide()
	if not S then
		return
	end
	S.plate.Visible = false
	S.run.root.Visible = false
	FightOverlay.clearClock()
	S.dropGen = (S.dropGen or 0) + 1
	FightOverlay.stopBeat()
	S.beatAt = nil
	HussButton.windupEnd()
end

-- ------------------------------------------------------------------------------------------------ M5 W5: the fight clock

local function serverNow(): number
	if FightOverlay._now then
		return FightOverlay._now()
	end
	return workspace:GetServerTimeNow()
end

local function clockWords(secs: number): string
	local t = N.ui.fightClock and N.ui.fightClock.secs or "{s}"
	return (string.gsub(t, "{s}", tostring(secs)))
end

function FightOverlay.clockShowing(): boolean
	return S ~= nil and S.clock ~= nil and S.clock.plate.Visible and S.plate.Visible
end

-- { state = "off" | "calm" | "warn" | "urgent" | "time", secs, endsAt, text, ring }
function FightOverlay.clockState()
	local k = S and S.clock
	if not k then
		return { state = "off" }
	end
	return { state = k.state, secs = k.secs, endsAt = k.endsAt, text = k.text.Text, ring = k.plate:FindFirstChild("UrgentMark") ~= nil }
end

local function paintClock(k, state: string, secs: number)
	local plate = k.plate
	local fill = if state == "urgent" or state == "time" then C.hussRed elseif state == "warn" then C.alarmOrange else C.plateBlue
	plate.BackgroundColor3 = fill
	k.text.Text = if state == "time" then ((N.ui.fightClock and N.ui.fightClock.timeUp) or "") else clockWords(secs)
	local mark = plate:FindFirstChild("UrgentMark")
	if state == "urgent" and reduced() then
		-- reduced motion: no pulse; a white ring says "now" (an ImageLabel, so the stud audit does not count it as a surface)
		if not mark then
			mark = Instance.new("ImageLabel")
			mark.Name = "UrgentMark"
			mark.BackgroundTransparency = 1
			mark.Size = UDim2.fromScale(1, 1)
			mark.ZIndex = 6
			local ms = Instance.new("UIStroke")
			ms.Color = C.white
			ms.Thickness = 2
			ms.Parent = mark
			local mc = Instance.new("UICorner")
			mc.CornerRadius = UDim.new(0, U.radiusPx)
			mc.Parent = mark
			mark.Parent = plate
		end
	elseif mark then
		mark:Destroy()
	end
end

-- Repaint for `now` (server time; default the live clock). Draws only on a change of state or of the whole second.
function FightOverlay.clockUpdate(now: number?)
	local k = S and S.clock
	if not k or not k.endsAt then
		return
	end
	local TIME = Config.Fight.TIME
	local left = k.endsAt - (now or serverNow())
	local state = if left <= 0 then "time" elseif left <= TIME.URGENT_S then "urgent" elseif left <= TIME.WARN_S then "warn" else "calm"
	local secs = math.max(0, math.ceil(left - 1e-6))
	local stateChanged = state ~= k.state
	local secChanged = secs ~= k.secs
	if not stateChanged and not secChanged then
		return
	end
	local prev = k.state
	k.state, k.secs = state, secs
	paintClock(k, state, secs)
	if stateChanged and prev ~= "off" and state == "warn" then
		Kit.emitSound("pop", k.plate)
		if not reduced() then
			Kit.popScale(k.plate, 1.15, 0.06, 0.10)
		end
		if k.hint and not hurryShown then
			hurryShown = true
			local okT, T = pcall(function()
				return require(script.Parent.Toasts)
			end)
			if okT and T and type(T.show) == "function" and N.ui.toasts and N.ui.toasts.clockHurry then
				T.show(N.ui.toasts.clockHurry, "warn")
			end
		end
	end
	if state == "urgent" and secChanged then
		Kit.emitSound("tick", { kind = "clock" }) -- the kit's count tick, once a second (Controllers/Audio rate-limits it)
		if not reduced() then
			Kit.popScale(k.plate, 1.12, 0.06, 0.10)
		end
	end
end

-- Start (or restart) the clock for a fight: endsAt on the server clock; hint = the "Hurry!" toast may show (the profile's first clocked fight).
function FightOverlay.setClock(endsAt: number?, limitS: number?, hint: boolean?)
	local k = S and S.clock
	if not k then
		return
	end
	k.gen += 1
	if type(endsAt) ~= "number" then
		FightOverlay.clearClock()
		return
	end
	k.endsAt, k.limit, k.hint = endsAt, limitS, hint == true
	k.state, k.secs = "off", nil
	k.plate.Visible = true
	FightOverlay.clockUpdate()
	if RunService:IsRunning() or FightOverlay._motion == true then
		local gen = k.gen
		task.spawn(function()
			while S and S.clock == k and k.gen == gen and k.endsAt do
				FightOverlay.clockUpdate()
				task.wait(0.1)
			end
		end)
	end
end

function FightOverlay.clearClock()
	local k = S and S.clock
	if not k then
		return
	end
	k.gen += 1
	k.endsAt, k.state, k.secs = nil, "off", nil
	k.plate.Visible = false
	local mark = k.plate:FindFirstChild("UrgentMark")
	if mark then
		mark:Destroy()
	end
end

-- "TIME!": the red stamp under the plate for 1.6 s (it outlives the plate). Slams in with the stamp sound; reduced: appears at once.
function FightOverlay.timeUp()
	if not S or not S.timeUp then
		return
	end
	FightOverlay.clearClock()
	local t = S.timeUp
	t.gen += 1
	local gen = t.gen
	t.plate.Visible = true
	Kit.emitSound("stamp", t.plate)
	if not reduced() then
		Kit.slam(t.plate)
	end
	task.delay(1.6, function()
		if S and S.timeUp == t and t.gen == gen then
			t.plate.Visible = false
		end
	end)
end

function FightOverlay.timeUpShowing(): boolean
	return S ~= nil and S.timeUp ~= nil and S.timeUp.plate.Visible
end

function FightOverlay.onRun(fn)
	if S then
		table.insert(S.runCallbacks, fn)
	end
end

return FightOverlay
