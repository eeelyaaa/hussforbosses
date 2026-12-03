--!nonstrict
-- Ui/Rebirth: the rebirth screen and its second confirm (brief system 12; ui-kit/phone-rebirth.png and phone-rebirth-confirm.png), plain
-- function version (M2-13). The tile "REBIRTH" (N, D-pad right) opens the screen: a Power bar toward the next requirement, three columns
-- (REBIRTH RESETS / YOU KEEP / YOU GET) with the player's own numbers, and the REBIRTH button. That button opens the confirm
-- ("REBIRTH NOW?", the brief's text with the same numbers, CANCEL / REBIRTH); only the second REBIRTH sends Rebirth.Request { confirmed = true }.
--   Rebirth.open() / close() / isOpen()     Rebirth.onResult(p)     Rebirth.numbers() -> the numbers the texts print
-- Numbers: Power, rebirths, spin tickets, bought cash from Profile.Changed; the count of bought bosses is the bosses with a
-- bought mark on the player's own spots (Base.State) and crate (Base.Crate), only those whose uid carries the player's own id (N6).
-- The table (Power needed per rebirth, 2M, 20M, 100M, ... since M75-REBIRTH-2M (1M at PACE-2); the brief's was 10M, 16M, ...); Config.Rebirth.REQUIRED overrides it once M2-14 fills it (TEAM CALL M2-13-4).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Counters = require(script.Parent.Counters)
local Alerts = require(script.Parent.Alerts)
local ScreenFun = require(script.Parent.ScreenFun)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names
local SC = Config.UiScreens
local FUN = Config.UiFun

local Rebirth = { AUTO_START = true }
local modal, confirm, tile = nil, nil, nil
local FALLBACK_REQUIRED = { 2e6, 20e6, 100e6, 350e6, 900e6, 2e9, 4e9, 7.5e9, 13e9, 22e9 } -- M75-REBIRTH-2M: matches Config.Rebirth.REQUIRED
local S = { power = 0, rebirths = 0, spinTickets = 0, boughtCash = 0, placedBought = 0, crateBought = 0 }
local requested = false
Rebirth.moments = 0 -- the REBIRTH cards shown (the check reads it)

local function required(): { number }
	local r = Config.Rebirth and Config.Rebirth.REQUIRED
	return if type(r) == "table" and #r > 0 then r else FALLBACK_REQUIRED
end

local function myId(): number
	return Rebirth._testUserId or (Players.LocalPlayer and Players.LocalPlayer.UserId) or -1
end

-- N6: only a boss the player bought and still holds is kept. A boss's uid is "<userId>-<n>" with the userId of the player it was first
-- granted to, and a bought boss is granted to its buyer, so a uid with the player's own prefix is theirs.
local function isOwnBought(entry): boolean
	if type(entry) ~= "table" or not entry.bought then
		return false
	end
	return type(entry.uid) == "string" and string.sub(entry.uid, 1, #tostring(myId()) + 1) == tostring(myId()) .. "-"
end

local function cfgNum(key: string, default: number): number
	local v = Config.Rebirth and Config.Rebirth[key]
	return if type(v) == "number" then v else default
end

-- the numbers every text prints
function Rebirth.numbers()
	local req = required()
	local cp = Counters.parts()
	local powerNow = (cp and cp.power) or S.power
	local n = S.rebirths + 1
	local maxed = S.rebirths >= #req
	local baseSpots = (Config.Base and (Config.Base.SPOTS_BASE or Config.Base.SPOTS_AT_START)) or 10
	if type(baseSpots) ~= "number" then
		baseSpots = 10
	end
	local fmt = function(v: number): string
		return if v % 1 == 0 then string.format("%d", v) else string.format("%.1f", v)
	end
	return {
		n = n,
		maxed = maxed,
		need = req[math.min(n, #req)],
		power = powerNow,
		spin = Kit.commas(S.spinTickets),
		bought = Kit.commas(S.placedBought + S.crateBought),
		cash = Counters.short(S.boughtCash),
		bagMult = fmt(1 + n * cfgNum("BAG_MULT_STEP", 1)),
		incomeMult = fmt(1 + n * cfgNum("INCOME_STEP", 0.5)),
		spotsLine = if n <= 5 then baseSpots + n else nil,
	}
end

-- M7 W2 (CARRY_STACK; the manager 2026-12-01: carry 2 bosses at once from rebirth 1, 3 from rebirth 2): the carry limit the NEXT rebirth gives, when it
-- is higher than the one the player has now. nil otherwise (no line), and always nil while the flag is off (the screen is exactly M6's).
-- The numbers are Config.CarryStack.LIMIT_FROM (index = rebirths, 0-based); display only: the server owns the limit.
function Rebirth.carryGain(n: number): number?
	if not Config.Features.client("CARRY_STACK") then
		return nil
	end
	local from = Config.CarryStack.LIMIT_FROM
	local after, now = from[n], from[n - 1]
	if typeof(after) == "number" and typeof(now) == "number" and after > now then
		return after
	end
	return nil
end

-- M7.5 (spec 3.6, m7-numbers 2.2; TEAM CALL M75-UI-1): while ZONE7 is on, the YOU KEEP well ends with one line about the last zone, because a beaten
-- zone is kept through every rebirth: "Zone 7 beaten: your specials can reach level 20", or (friction F2, only once zone 6 is beaten)
-- "Beat Zone 7 once: specials go to level 20"; otherwise no line. The level is
-- Config.Upgrades.specialLevelCap, the zone is Config.Zones.count(); the beaten list is the client's copy of the save (Controllers/Shop.zonesBeaten,
-- display only, the server owns the cap). Off: nil (the screen is exactly today's). Rebirth._zonesBeaten overrides it for the checks.
function Rebirth.zoneLine(): string?
	if not Config.Zones.zone7On() then
		return nil
	end
	local T = N.ui.rebirth
	if not (T.zoneBeaten and T.zoneNotBeaten) then
		return nil
	end
	local zone = Config.Zones.count()
	local beaten = Rebirth._zonesBeaten
	if beaten == nil then
		local ok, Shop = pcall(function()
			return require(script.Parent.Parent.Controllers.Shop)
		end)
		beaten = if ok and type(Shop) == "table" and type(Shop.zonesBeaten) == "function" then Shop.zonesBeaten() else {}
	end
	local cap = Config.Upgrades.specialLevelCap({ zone }, zone)
	if table.find(beaten, zone) then
		return Hud.fill(T.zoneBeaten, { zone = zone, n = cap })
	end
	-- M7.5 friction F2 (requirements/m75-friction-pass.md): "Beat Zone {zone} once: specials go to level {n}", and only once the zone before it
	-- (count() - 1, zone 6) is beaten; before that there is no line (a run-1 player at 2M has never reached zone 6)
	if not table.find(beaten, zone - 1) then
		return nil
	end
	return Hud.fill(T.zoneNotBeaten, { zone = zone, n = cap })
end

local function texts()
	local x = Rebirth.numbers()
	local T = N.ui.rebirth
	local spotsCol = x.spotsLine and Hud.fill(T.spotsLine, { n = x.spotsLine }) or ""
	local spotsIn = x.spotsLine and Hud.fill(T.spotsInline, { n = x.spotsLine }) or ""
	local carryN = Rebirth.carryGain(x.n)
	local zoneLine = Rebirth.zoneLine()
	local v = { spin = x.spin, bought = x.bought, cash = x.cash, power = x.bagMult, income = x.incomeMult }
	local colV = table.clone(v)
	colV.spots = spotsCol
	colV.carry = if carryN then Hud.fill(T.carryLine, { n = carryN }) else ""
	local conV = table.clone(v)
	conV.spots = spotsIn
	conV.carry = if carryN then Hud.fill(T.carryInline, { n = carryN }) else ""
	return {
		resets = T.resetsBody,
		keep = Hud.fill(T.keepBody, v) .. (if zoneLine then "\n" .. zoneLine else ""),
		get = Hud.fill(T.getBody, colV),
		confirm = Hud.fill(T.confirmText, conV),
		x = x,
	}
end

local function sendRequest()
	if requested then
		return
	end
	requested = true
	task.spawn(function()
		local ok, r = pcall(Net.get, "Rebirth", "Request")
		if ok then
			r:FireServer({ confirmed = true })
		end
	end)
	task.delay(5, function()
		requested = false
	end)
end

local function openConfirm()
	local t = texts()
	confirm.open(function(body)
		local th = math.max(U.buttonH, Kit.minDesign(U.touchMin))
		-- M5 P4: the box is as tall as its measured text (no hidden inner scroll); the modal body scrolls on a short screen
		local boxH = Kit.measure(t.confirm, TY.small, 600 - 2 * U.panelPad - 28, false).Y + 14
		local box = Hud.textBox(body, { name = "ConfirmText", size = UDim2.new(1, 0, 0, boxH), text = t.confirm, textSize = TY.small })
		local by = boxH + 12
		local cancel = Kit.Button(body, { name = "Cancel", text = N.ui.rebirth.cancel, fill = C.white, ink = true, textSize = TY.button, size = UDim2.new(0.5, -6, 0, th), position = UDim2.fromOffset(0, by) })
		cancel.root.ZIndex = 3
		cancel.onActivated(function()
			confirm.close()
		end)
		local go = Kit.Button(body, { name = "Confirm", text = N.ui.rebirth.button, fill = C.alarmOrange, textSize = TY.button, size = UDim2.new(0.5, -6, 0, th), position = UDim2.new(0.5, 6, 0, by) })
		go.root.ZIndex = 3
		go.onActivated(sendRequest)
		return by + th + U.lipPx, cancel.face
	end)
end

Rebirth.openConfirm = openConfirm -- the check opens the second screen without a click

local heroHold = nil -- the REBIRTH button's hold of the modal's one pulse (priority 60), only while the button is enabled
local function releaseHero()
	if heroHold then
		heroHold()
		heroHold = nil
	end
end
Rebirth._fresh = false

local function build(body: Frame)
	local t = texts()
	local x = t.x
	local th = math.max(U.buttonH, Kit.minDesign(U.touchMin))
	local R = SC.REBIRTH
	-- REL-UI-SMALL-1: the card's width stays inside the safe area too (a notch or rounded corners take 44 to 62 px at each side of a landscape phone)
	if modal then
		local hr = Hud.root()
		local ins = Kit.safeInsets()
		local rootW = if hr and hr.AbsoluteSize.X > 0 then hr.AbsoluteSize.X / Kit.scale() else U.designW
		modal.params.width = math.clamp(rootW - 2 * (math.max(ins.left, ins.right) + (U.modalMarginPx or 8) + R.CORNER_OVER), 480, 820)
	end
	local W = (modal and modal.params.width or 820) - 2 * U.panelPad
	releaseHero()
	if modal then
		ScreenFun.corner(modal, "rebirth", R.CORNER) -- the arrows hang off the header's left end (A-2 3.5)
	end
	-- REL-UI-SMALL-1 (the manager, 2026-12-01: "fix the three small things"; the phone card ran to the bottom edge and its last line sat below the
	-- fold): the screen is sized against Hud.modalRoom() (the height under the safe insets). When the natural card is taller, it goes compact: a
	-- shorter headline band, tighter gaps, the button at the touch minimum; if that still does not fit, ONLY the three columns scroll (inside the
	-- card) while the headline, the power bar and the bottom line / REBIRTH button stay pinned and visible. Roomy screens are laid out as before.
	local ready = not x.maxed and x.power >= x.need
	local gap = 8
	local heads = { N.ui.rebirth.resets, N.ui.rebirth.keep, N.ui.rebirth.get }
	local icons = { "swap", "locked", "upgrade" }
	local bodies = { t.resets, t.keep, t.get }
	local iconX = R.WELL_ICON + 6
	local headH = math.max(R.WELL_ICON, Kit.measure(heads[2], TY.button, 100000).Y)
	local function measureCols(totalW: number): (number, number)
		local cw = (totalW - 2 * gap) / 3
		local tH = 0
		for i = 1, 3 do
			tH = math.max(tH, Kit.measure(bodies[i], TY.small, cw - 20, true).Y)
		end
		return tH, math.max(120, 4 + headH + 8 + tH + 10)
	end
	local textH, colH = measureCols(W)
	local barH = math.max(R.BAR_H, Kit.textSize(TY.button) + 2)
	local nh = math.max(R.NOTREADY_H, Kit.textSize(TY.small) + 14)
	local bottomH = (if ready then math.max(R.BTN_H, th) else nh) + 4
	local room = Hud.modalRoom()
	local compact = R.HEAD_H + 8 + barH + 8 + colH + 10 + bottomH > room + 0.5
	local gp = if compact then 6 else 8
	local headBand = R.HEAD_H
	local scrolls, view, colW = false, colH, W
	if compact then
		headBand = math.min(R.HEAD_H, math.max(44, Kit.textSize(FUN.TYPE.hero) + 10))
		bottomH = (if ready then th else nh) + 4
		local avail = room - (headBand + gp + barH + gp) - gp - bottomH
		if avail < colH then
			colW = W - 12 -- room for the scroll bar beside the wells
			textH, colH = measureCols(colW)
			scrolls = colH > avail + 0.5
			view = if scrolls then math.max(60, avail) else colH
		end
	end
	modal.params.rebirthCompact = compact
	-- the headline: the YOU GET facts as numbers, in the biggest type of the screen (the words stay in the YOU GET well)
	local head = Kit.Plate(body, { name = "Headline", fill = C.plateBlue, size = UDim2.new(1, 0, 0, headBand) })
	head.ZIndex = 3
	local function headText(name, text, size, xScale, anchorX, wScale)
		local l = Kit.Text(head, { name = name, text = text, size = size, align = if anchorX == 0 then Enum.TextXAlignment.Left elseif anchorX == 1 then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center, position = UDim2.new(xScale, if anchorX == 0 then 14 elseif anchorX == 1 then -14 else 0, 0, 0), anchor = Vector2.new(anchorX, 0), sizeU = UDim2.new(wScale, -16, 1, 0) })
		l.ZIndex = 5
		return l
	end
	headText("Power", ScreenFun.word("rebirthPower", { n = x.bagMult }), FUN.TYPE.hero, 0, 0, 0.36)
	if x.spotsLine then
		headText("Spot", ScreenFun.word("rebirthSpot"), TY.button, 0.5, 0.5, 0.26)
	end
	headText("Cash", ScreenFun.word("rebirthCash", { n = x.incomeMult }), FUN.TYPE.hero, 1, 1, 0.38)
	local y = headBand + gp
	local frac = if x.maxed then 1 else math.clamp(x.power / x.need, 0, 1)
	local barText = if x.maxed then N.ui.rebirth.barMax else Hud.fill(N.ui.rebirth.bar, { p = Counters.short(x.power), r = Counters.short(x.need) })
	local progress = Kit.ProgressBar(body, { name = "PowerBar", size = UDim2.new(1, 0, 0, barH), position = UDim2.fromOffset(0, y), value = 0, text = barText, textSize = TY.button })
	progress.frame.ZIndex = 3
	progress.bar.ZIndex = 4
	progress.label.ZIndex = 5
	if Rebirth._fresh then
		Rebirth._fresh = false
		task.defer(function()
			if progress.frame.Parent then
				progress.set(frac, barText, true) -- fill + shine on open
			end
		end)
	else
		progress.set(frac, barText, false)
	end
	y += barH + gp
	-- M5 P4 (the 2026-11-28 playtest: "$0 bought cash (bought cash" ran out of its column): the three columns are clean text wells as
	-- tall as the longest one's measured text, with no inner scroll. REL-UI-SMALL-1: on a short screen they scroll as a group in ColumnScroll.
	local colParent, colY = body, y
	if scrolls then
		local edge = math.max(4, Kit.edgePad()) -- room for the outlines and lips a scrolling frame clips
		local sf = Instance.new("ScrollingFrame")
		sf.Name = "ColumnScroll"
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.ScrollBarThickness = 8
		sf.ScrollBarImageColor3 = C.ink
		sf.ScrollingDirection = Enum.ScrollingDirection.Y
		sf.ZIndex = 3
		sf.Position = UDim2.fromOffset(-edge, y - edge)
		sf.Size = UDim2.fromOffset(W + 2 * edge, view + 2 * edge)
		sf.CanvasSize = UDim2.fromOffset(0, colH + 2 * edge + U.lipPx)
		sf.Parent = body
		local holder = Instance.new("Frame")
		holder.Name = "Columns"
		holder.BackgroundTransparency = 1
		holder.Position = UDim2.fromOffset(edge, edge)
		holder.Size = UDim2.fromOffset(colW, colH)
		holder.ZIndex = 3
		holder.Parent = sf
		colParent, colY = holder, 0
	end
	for i = 1, 3 do
		local col = Kit.Well(colParent, { name = "Column" .. i, size = UDim2.new(1 / 3, -gap * 2 / 3, 0, colH), position = UDim2.new((i - 1) / 3, (i - 1) * gap / 3, 0, colY) })
		col.ZIndex = 3
		local ic = Kit.Icon(col, icons[i], { name = "HeadIcon", size = R.WELL_ICON, position = UDim2.fromOffset(8, 4) })
		ic.ZIndex = 4
		local h = Kit.Text(col, { name = "Head", text = heads[i], size = TY.button, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(8 + iconX, 4), sizeU = UDim2.new(1, -(16 + iconX), 0, headH) })
		h.TextWrapped = true
		h.ZIndex = 4
		local line = Instance.new("Frame")
		line.Name = "Rule"
		line.BackgroundColor3 = C.ink
		line.BorderSizePixel = 0
		line.Position = UDim2.fromOffset(10, 4 + headH + 2)
		line.Size = UDim2.new(1, -20, 0, 2)
		line.ZIndex = 4
		line.Parent = col
		local tx = Kit.Text(col, { name = "Body", text = bodies[i], size = TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(10, 4 + headH + 8), sizeU = UDim2.new(1, -20, 0, textH) })
		tx.TextWrapped = true
		tx.TextYAlignment = Enum.TextYAlignment.Top
		tx.ZIndex = 4
	end
	y += (if scrolls then view else colH) + (if compact then gp else 10)
	local first = nil
	if ready then
		-- ready: REBIRTH, white, the arrows on it; it holds the modal's one pulse. Its press opens the "REBIRTH NOW?" panel as built
		local bh = if compact then th else math.max(R.BTN_H, th)
		local btn = Kit.Button(body, { name = "Rebirth", text = N.ui.rebirth.button, fill = C.white, ink = true, textSize = TY.button, size = UDim2.fromOffset(R.BTN_W, bh), position = UDim2.new(0.5, -R.BTN_W / 2, 0, y) })
		btn.root.ZIndex = 3
		local ri = Kit.Icon(btn.face, "rebirth", { name = "RebirthIcon", size = 32, position = UDim2.new(0, 10, 0.5, 0), anchor = Vector2.new(0, 0.5) })
		ri.ZIndex = 6
		btn.label.Position = UDim2.fromOffset(40, 0)
		btn.label.Size = UDim2.new(1, -40, 1, 0)
		btn.setEnabled(true)
		btn.onActivated(openConfirm)
		heroHold = Kit.attention(btn.root, 60)
		first = btn.face
		y += bh + 4
	else
		-- not ready: no grey slab; one line in a white well says what is missing (the guide's "locked by progress" as a line)
		local line = if x.maxed then N.ui.rebirth.barMax else ScreenFun.word("rebirthNeed", { n = Counters.short(x.need) })
		local well = Kit.Well(body, { name = "NotReady", size = UDim2.fromOffset(R.NOTREADY_W, nh), position = UDim2.new(0.5, -R.NOTREADY_W / 2, 0, y) })
		well.ZIndex = 3
		local lk = Kit.Icon(well, "locked", { name = "LockedIcon", size = 28, position = UDim2.new(0, 8, 0.5, 0), anchor = Vector2.new(0, 0.5) })
		lk.ZIndex = 4
		local lt = Kit.Text(well, { name = "Text", text = line, size = TY.small, body = true, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(44, 0), sizeU = UDim2.new(1, -52, 1, 0) })
		lt.TextWrapped = true
		lt.ZIndex = 4
		y += nh + 4
	end
	return y, first
end

function Rebirth.open()
	if not modal then
		return
	end
	modal.params.titleText = Hud.fill(N.ui.rebirth.title, { n = math.min(S.rebirths + 1, #required()) })
	Rebirth._fresh = not modal.isOpen()
	local fresh = Rebirth._fresh -- M5 G5: build() clears _fresh inside modal.open, so the Rebirth funnel's Opened never fired
	modal.open(function(body)
		return (build(body))
	end)
	if fresh then
		-- AN-1 (applied at M5 G3): the Rebirth funnel's "Opened" (on open only)
		task.spawn(pcall, function() Net.get("Profile", "ScreenOpened"):FireServer({ screen = "rebirth" }) end) -- never holds the open
	end
end

function Rebirth.close()
	releaseHero()
	if confirm then
		confirm.close()
	end
	if modal then
		modal.close()
	end
end

function Rebirth.toggle()
	if modal and modal.isOpen() then
		Rebirth.close()
	else
		Rebirth.open()
	end
end

function Rebirth.isOpen()
	return modal ~= nil and modal.isOpen()
end

local function updateTile()
	if tile then
		local x = Rebirth.numbers()
		tile.setProgress(if x.maxed then 1 else x.power / x.need)
	end
	local x = Rebirth.numbers()
	Alerts.set("rebirthReady", not x.maxed and x.power >= x.need) -- M5 G9: Config.Alerts.RULES.rebirth says when the badge shows
end

local function changed()
	updateTile()
	if modal and modal.isOpen() then
		modal.params.titleText = Hud.fill(N.ui.rebirth.title, { n = math.min(S.rebirths + 1, #required()) })
		modal.refresh()
	end
	if confirm and confirm.isOpen() then
		confirm.refresh()
	end
end

function Rebirth.onProfile(p)
	if typeof(p) ~= "table" then
		return
	end
	for _, k in ipairs({ "power", "rebirths", "spinTickets", "boughtCash" }) do
		if typeof(p[k]) == "number" then
			S[k] = p[k]
		end
	end
	changed()
end

function Rebirth.onBaseState(p)
	if typeof(p) == "table" and p.ownerUserId == myId() and typeof(p.spots) == "table" then
		local n = 0
		for _, s in pairs(p.spots) do
			if isOwnBought(s) then -- an empty spot arrives as false
				n += 1
			end
		end
		S.placedBought = n
		changed()
	end
end

function Rebirth.onCrate(p)
	if typeof(p) == "table" and typeof(p.items) == "table" then
		local n = 0
		for _, it in ipairs(p.items) do
			if isOwnBought(it) then
				n += 1
			end
		end
		S.crateBought = n
		changed()
	end
end

function Rebirth.onResult(p)
	requested = false
	if typeof(p) == "table" and p.ok then
		Rebirth.close() -- the modal goes first, then the moment: the star card, the multiplier counting up (A-2 3.5)
		local n = if typeof(p.rebirths) == "number" then p.rebirths else S.rebirths + 1
		local step = cfgNum("BAG_MULT_STEP", 1)
		Rebirth.moments += 1
		ScreenFun.rebirthMoment(n, 1 + (n - 1) * step, 1 + n * step)
	elseif confirm and confirm.isOpen() then
		confirm.close()
	end
end

function Rebirth.build()
	modal = Hud.modal("Rebirth", { title = "", width = 820 })
	confirm = Hud.modal("RebirthConfirm", { title = N.ui.rebirth.confirmTitle, width = 600, stack = true })
	tile = Hud.tile("rebirth", N.ui.tiles.rebirth, 2, Rebirth.toggle)
	updateTile()
end

function Rebirth.start()
	if not Hud.root() then
		return
	end
	Rebirth.build()
	UserInputService.InputBegan:Connect(function(io, processed)
		if not processed and (io.KeyCode == Enum.KeyCode.N or (io.KeyCode == Enum.KeyCode.DPadRight and game:GetService("GuiService").SelectedObject == nil)) then -- REL-CONSOLE: the D-pad walks a menu while one holds the selection
			Rebirth.toggle()
		end
	end)
	task.spawn(function()
		for _, e in ipairs({ { "Profile", "Changed", Rebirth.onProfile }, { "Base", "State", Rebirth.onBaseState }, { "Base", "Crate", Rebirth.onCrate }, { "Rebirth", "Result", Rebirth.onResult } }) do
			local ok, r = pcall(Net.get, e[1], e[2])
			if ok then
				r.OnClientEvent:Connect(e[3])
			end
		end
	end)
end

return Rebirth
