--!nonstrict
-- Ui/Upgrades: the Upgrades panel (F6/F7, D 3.2: the bag panel's list grows into it). M3-F6-2 (gui-designer).
-- Contract: team/requirements/m3-feedback-contract.md sections 1, 5, 6. Numbers: m3-feedback-design.md section 3.
--   Opens from the HUD slot "upgrades" (Hud.onOpen("upgrades", Upgrades.open)); Hud.open("upgrades") from code or gamepad.
--   One scrolling list, Config.Training.ORDER: Punch Strength and Punch Speed first (the M2 rows, bought with Bag.BuyStrength /
--   Bag.BuySpeed), then the seven new tracks (Upgrades.Buy { track, expect }). Each row: icon tile, name, "now -> next" in plain
--   words, a level bar, a price button (green with the cash; the grey look when it can't be paid; MAX when capped).
--   Reads: Upgrades.State { levels, next, hidden, affordable }, Upgrades.Result, Bag.State (strength and speed levels and
--   prices), Bag.Result (the toast is Toasts'), Profile.Changed (cash), Counters (cash at open). Nothing here decides: the
--   server's price, level and reason win; a missing State is drawn from Config.Training with every level 1.
--   The HUD slot shows a "!" badge while any shown track is affordable.
--   Upgrades.open()  close()  isOpen()  start(ctx)   test seams: onState, onResult, onBagState, onBagResult, onProfile,
--   build, parts, _sender (a function(family, name, payload) that replaces the remote), _noGamepad.
-- Started once by Main.client (start(ctx)). Motion is simple on purpose (press scale from the Kit, a pop on the bought row, a shake
-- on a refusal); M4 polishes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Counters = require(script.Parent.Counters)
local Toasts = require(script.Parent.Toasts)
local Alerts = require(script.Parent.Alerts)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local Upgrades = { AUTO_START = false }

-- Skin.Icons key per track (UI look pass: the M3-36 keys focus, vault, mult; carry reuses fastCarry). A key whose id is still 0
-- falls back to the board-04 icon it replaced (FALLBACK) so a row never shows an empty square before the upload.
local ICON = {
	strength = "punchStrength", speed = "punchSpeed", walk = "run", carry = "fastCarry", focus = "focus",
	hearts = "heart", mult = "mult", cash = "cash", vault = "vault",
}
local FALLBACK = { focus = "timer", mult = "power", vault = "offlineEarnings" }
local function iconKey(track: string): string
	local k = ICON[track]
	if (Skin.Icons[k] or 0) == 0 and FALLBACK[track] then
		return FALLBACK[track]
	end
	return k
end
local ROW_GAP = 8
-- M5 P5 (the manager: "we have both on upgrades tab and bag one only bag one"): this screen is the ONE place cash is spent on
-- upgrades. The rows are grouped under small section headers, in Config.Training.ORDER: the bag's two (bought on the bag before M5),
-- then training, then the base. A track missing from every group falls into the last one, so a new track always shows.
local SECTIONS = {
	{ key = "bag", tracks = { strength = true, speed = true } },
	{ key = "training", tracks = { walk = true, carry = true, focus = true, hearts = true, mult = true } },
	{ key = "base", tracks = { cash = true, vault = true } },
}
local function sectionOf(track: string): string
	for _, sec in ipairs(SECTIONS) do
		if sec.tracks[track] then
			return sec.key
		end
	end
	return SECTIONS[#SECTIONS].key
end
Upgrades.SECTIONS = SECTIONS
local PRESS_LOCK_S = 0.6 -- one press = one remote; a second press on the same track waits for the Result or this long

local modal = nil
local S = {
	levels = {}, next = {}, hidden = {}, -- Upgrades.State
	strengthLevel = 1, speedLevel = 1, nextStrengthCost = nil, nextSpeedCost = nil, bagState = false, -- Bag.State
	cash = 0,
	rows = {}, -- track -> { ... } while the panel is open
	pending = {}, flash = {}, scrollY = 0, hudBadge = nil,
}

-- ---------------------------------------------------------------- data

local function order(): { string }
	return Config.Training.ORDER
end

local function level(track: string): number
	if track == "strength" then
		return S.strengthLevel
	elseif track == "speed" then
		return S.speedLevel
	end
	local v = S.levels[track]
	return if typeof(v) == "number" then v else 1
end

local function cap(track: string): number
	if track == "strength" then
		return Config.Bag.STRENGTH_MAX
	elseif track == "speed" then
		return Config.Bag.SPEED_MAX
	end
	return Config.Training.TRACKS[track].max
end

-- The server's price of the next purchase; nil at the cap. Falls back to the config until the first State arrives.
local function cost(track: string): number?
	local l = level(track)
	if l >= cap(track) then
		return nil
	end
	if track == "strength" then
		return S.nextStrengthCost or Config.Bag.nextStrengthCost(l)
	elseif track == "speed" then
		return S.nextSpeedCost or Config.Bag.nextSpeedCost(l)
	end
	local v = S.next[track]
	return if typeof(v) == "number" then v else Config.Training.cost(track, l)
end

local function shown(track: string): boolean
	return not S.hidden[track]
end

local function tidy(v: number): string
	local s = string.format("%.2f", v)
	s = string.gsub(s, "%.?0+$", "")
	return s
end

local function mult(v: number): string
	return if v < 10 then string.format("%.2f", v) elseif v < 100 then string.format("%.1f", v) else Counters.short(v)
end

-- The track's own effect at a level, as the text shows it. All numbers from Config (never typed here).
local function effectAt(track: string, l: number): string
	if track == "strength" then
		return mult(Config.Bag.STRENGTH_VALUE(l))
	elseif track == "speed" then
		local t = Config.Punch.HOLD_T
		return string.format("%.2f", t[math.clamp(l, 1, #t)])
	end
	local spec = Config.Training.TRACKS[track]
	local key = Config.Boosts.KEYS[spec.boostKey]
	local v = key.base(Config) + Config.Training.boostAdd(track, l)
	if track == "carry" then
		return tostring(math.floor(v * 100 + 0.5))
	elseif track == "focus" then
		return tostring(math.floor((v - 1) * 100 + 0.5))
	elseif track == "vault" then
		return tidy(v / 3600)
	end
	return tidy(v)
end

local function effectLine(track: string, l: number): string
	local words = N.ui.upgrades
	if l >= cap(track) then
		return Hud.fill(words.effectsMax[track], { a = effectAt(track, l) })
	end
	return Hud.fill(words.effects[track], { a = effectAt(track, l), b = effectAt(track, l + 1) })
end

local function affordableAny(): boolean
	for _, track in ipairs(order()) do
		local c = cost(track)
		if shown(track) and c ~= nil and S.cash >= c then
			return true
		end
	end
	return false
end

local function send(family: string, name: string, payload)
	if Upgrades._sender then
		Upgrades._sender(family, name, payload)
		return
	end
	task.spawn(function()
		local ok, r = pcall(Net.get, family, name)
		if ok then
			r:FireServer(payload or {})
		end
	end)
end

-- ---------------------------------------------------------------- rows

-- No flat surface (the manager, 2026-11-26; TEAM CALL M3-33-1): Kit.Well and Kit.Row draw smooth, so the quiet stud tile goes on
-- under their content (ZIndex 0: children draw above it).
local function studs(frame: GuiObject)
	if Kit.isTextWell(frame) then
		return -- M5 P4: rows, notes and bars are clean text wells (text never sits on studs); the panel around them carries the studs
	end
	if frame:FindFirstChild("Studs") then
		return -- the Kit already put the tile on (wells, rows and bars carry it since W3 / the UI look pass): never a second copy
	end
	local t = Kit.StudTile(frame, nil, nil, true)
	if t then
		t.ZIndex = 0
	end
end

local function thH(): number
	return math.max(U.buttonH, Kit.minDesign(U.touchMin))
end

local function rowHeight(): number
	return math.max(80, thH() + 22)
end

local function updateRow(r)
	local track = r.track
	local l = level(track)
	local c = cost(track)
	local capped = l >= cap(track)
	r.title.Text = N.upgrades[track] or track
	r.effect.Text = effectLine(track, l)
	local top = cap(track)
	r.bar.set(if top > 1 then (l - 1) / (top - 1) else 1, Hud.fill(N.ui.upgrades.level, { n = l, max = top }))
	if capped then
		r.price.setText(N.ui.upgrades.maxed)
		r.price.setEnabled(true)
		r.price.setSpent(true)
	else
		r.price.setSpent(false)
		r.price.setText(N.ui.cashPrefix .. (c and Counters.short(c) or "..."))
		r.price.setEnabled(c ~= nil and S.cash >= c)
	end
end

local function updateAll()
	for _, r in pairs(S.rows) do
		if r.row.Parent then
			updateRow(r)
		end
	end
	local any = affordableAny()
	S.hudBadge = any
	-- every update (Hud.badge is idempotent): a cached "already shown" went stale when the HUD was rebuilt (W3 gate, ScreensUp)
	-- M5 G9: the badge goes through Ui/Alerts (Config.Alerts.RULES.upgrades says when); this screen reports the condition
	Alerts.set("upgradeAffordable", any)
end

local function press(track: string)
	if S.pending[track] then
		return
	end
	local l = level(track)
	if l >= cap(track) then
		return
	end
	S.pending[track] = true
	task.delay(PRESS_LOCK_S, function()
		S.pending[track] = nil
	end)
	if track == "strength" then
		send("Bag", "BuyStrength", {})
	elseif track == "speed" then
		send("Bag", "BuySpeed", {})
	else
		send("Upgrades", "Buy", { track = track, expect = l })
	end
end

-- the list's inner width in design px (the modal's width less its padding and the scroll bar's gap)
local function listW(): number
	local w = (modal and modal.params.width) or 600
	return w - 2 * U.panelPad - 12
end

local function buildRow(list: Instance, track: string, index: number)
	-- M5 P4: the effect line wraps instead of being cut; the row grows to the measured text (at the phone's floored size). The
	-- measure adds two characters of slack so the next level's longer number still fits without a rebuild.
	local base = rowHeight()
	local textX = base - 8 -- icon tile, then text
	local textWpx = listW() - (textX + 140)
	local subH = Kit.measure(effectLine(track, level(track)) .. "00", TY.small, textWpx, true).Y
	local titleH = math.max(22, Kit.measure(N.upgrades[track] or track, TY.name, 100000).Y)
	local barH = math.max(U.progressH, Kit.textSize(TY.small) + 2) -- M5 P4: the bar holds its LEVEL text at the floored size
	local h = math.max(base, 6 + titleH + 2 + subH + 4 + barH + 8)
	local row, parts = Kit.Row(list, { name = "Row_" .. track, height = h })
	row.LayoutOrder = index * 2 + 1
	studs(row)
	local tile = Kit.Plate(row, { name = "IconTile", fill = C.plateBlue, size = UDim2.fromOffset(h - 20, h - 20), position = UDim2.fromOffset(8, 10) })
	tile.ZIndex = 2
	local icon = Kit.Icon(tile, iconKey(track), { size = h - 36, position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), standIn = C.white })
	icon.ZIndex = 3
	for _, d in ipairs(icon:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = 3
		end
	end
	parts.title.Position = UDim2.fromOffset(textX, 6)
	parts.title.Size = UDim2.new(1, -(textX + 140), 0, titleH)
	parts.sub.Position = UDim2.fromOffset(textX, 6 + titleH + 2)
	parts.sub.Size = UDim2.new(1, -(textX + 140), 0, subH)
	parts.sub.TextWrapped = true
	parts.sub.TextTruncate = Enum.TextTruncate.None
	parts.sub.TextYAlignment = Enum.TextYAlignment.Top
	local bar = Kit.ProgressBar(row, { name = "Progress", size = UDim2.new(1, -(textX + 140), 0, barH), position = UDim2.fromOffset(textX, h - barH - 8), value = 0 })
	bar.frame.ZIndex = 2
	studs(bar.frame)
	bar.bar.ZIndex = 2
	bar.label.ZIndex = 4
	-- price button on the right, centred in the row
	local th = thH()
	parts.right.Size = UDim2.fromOffset(124, h - 8)
	parts.right.Position = UDim2.new(1, -6, 0.5, 0)
	local price = Kit.Price(parts.right, { name = "Buy", kind = "cash", text = "", size = UDim2.fromOffset(124, th), position = UDim2.new(0, 0, 0.5, -th / 2 - 2) })
	price.hit.Selectable = false
	price.face.SelectionOrder = index
	price.onActivated(function()
		press(track)
	end)
	local r = { track = track, row = row, title = parts.title, effect = parts.sub, bar = bar, price = price }
	S.rows[track] = r
	updateRow(r)
	return r, h
end

-- a one-line note well; M5 P4: it wraps and grows to its measured height (never truncated). Returns the well and its height.
local function note(list: Instance, name: string, text: string, order: number)
	local th = Kit.measure(text, TY.small, listW() - 20, true).Y
	local h = math.max(30, th + 8)
	local w = Kit.Well(list, { name = name, size = UDim2.new(1, 0, 0, h) })
	w.LayoutOrder = order
	local t = Kit.Text(w, { name = "Label", text = text, size = TY.small, color = C.ink, plain = true, body = true, position = UDim2.fromOffset(10, 0), sizeU = UDim2.new(1, -20, 1, 0), align = Enum.TextXAlignment.Left })
	t.TextWrapped = true
	return w, h
end

local function designSize(): (number, number)
	local root = Hud.root()
	if root then
		return root.Size.X.Offset, root.Size.Y.Offset
	end
	return U.designW, U.designH
end

local function headerH(): number
	return math.max(U.header, Kit.minDesign(U.touchMin) + 8)
end

local function build(body: Frame, m)
	S.rows = {}
	local list = Kit.ScrollList(body, { name = "List", gap = ROW_GAP })
	list.ZIndex = 3
	list.ScrollBarThickness = 8
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 12) -- the scroll bar never sits over a price button
	pad.Parent = list
	local _, hintH = note(list, "WellHint", N.ui.upgrades.hint, 0)
	local total = hintH + ROW_GAP
	local firstFace = nil
	local n = 0
	local headed = {}
	for _, track in ipairs(order()) do
		if shown(track) then
			n += 1
			local sec = sectionOf(track)
			if not headed[sec] then
				headed[sec] = true
				local words = N.ui.upgrades.sections or {}
				local strip = Kit.SectionHeader(list, { name = "Section_" .. sec, text = words[sec] or sec, layoutOrder = n * 2 })
				strip.ZIndex = 3
				total += (U.sectionH or 28) + ROW_GAP
			end
			local r, h = buildRow(list, track, n)
			total += h + ROW_GAP
			firstFace = firstFace or r.price.face
			if S.flash[track] then
				S.flash[track] = nil
				task.defer(function()
					if r.row.Parent then
						Kit.popScale(r.row, 1.04, 0.08, 0.12)
						Kit.popScale(r.effect, 1.12, 0.08, 0.14)
					end
				end)
			end
		end
	end
	local _, resetH = note(list, "WellReset", N.ui.upgrades.resetNote, 1000)
	total += resetH
	S.firstFace = firstFace
	local avail = Hud.modalRoom() -- M5 P4: the same room the modal uses, so the list scrolls and the panel itself never does
	local viewH = math.max(math.min(total, avail), 120)
	list.Size = UDim2.new(1, 0, 0, viewH)
	task.defer(function()
		if list.Parent then
			list.CanvasPosition = Vector2.new(0, S.scrollY) -- after the canvas has measured itself
		end
	end)
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		S.scrollY = list.CanvasPosition.Y
	end)
	S.list = list
	return viewH
end

-- ---------------------------------------------------------------- open, close

function Upgrades.open()
	if not modal then
		return
	end
	if Hud.fightShowing() then
		return -- the slots are hidden in a fight; a stray call stays shut
	end
	local parts = Counters.parts()
	if parts and typeof(parts.cash) == "number" then
		S.cash = parts.cash
	end
	local dw = designSize()
	modal.params.width = math.min(600, dw - 24)
	S.scrollY = 0
	modal.open(function(body, m)
		return build(body, m)
	end)
	updateAll()
	local gamepadOnly = UserInputService.GamepadEnabled and not UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	if S.firstFace and gamepadOnly and not Upgrades._noGamepad then
		GuiService.SelectedObject = S.firstFace
	end
end

function Upgrades.close()
	if modal then
		modal.close()
	end
end

function Upgrades.isOpen(): boolean
	return modal ~= nil and modal.isOpen()
end

function Upgrades.parts()
	return { modal = modal, rows = S.rows, list = S.list, state = S }
end

-- ---------------------------------------------------------------- handlers (the server's words; nothing is decided here)

-- Upgrades.State { levels, next, hidden, affordable }
function Upgrades.onState(p)
	if typeof(p) ~= "table" then
		return
	end
	local hiddenChanged = false
	local newHidden = {}
	if typeof(p.hidden) == "table" then
		for k, v in pairs(p.hidden) do
			if v == true then
				newHidden[k] = true
			end
		end
	end
	for _, track in ipairs(order()) do
		if (newHidden[track] == true) ~= (S.hidden[track] == true) then
			hiddenChanged = true
		end
	end
	if typeof(p.levels) == "table" then
		S.levels = p.levels
	end
	S.next = if typeof(p.next) == "table" then p.next else {}
	S.hidden = newHidden
	S.pending = {}
	if hiddenChanged and modal and modal.isOpen() then
		modal.refresh() -- the set of rows changed
	else
		updateAll()
	end
end

-- Upgrades.Result { track, ok, reason?, level? }
function Upgrades.onResult(p)
	if typeof(p) ~= "table" or typeof(p.track) ~= "string" then
		return
	end
	S.pending[p.track] = nil
	local r = S.rows[p.track]
	if p.ok then
		if typeof(p.level) == "number" and p.track ~= "strength" and p.track ~= "speed" then
			S.levels[p.track] = p.level
		end
		S.flash[p.track] = true
		if r and r.row.Parent then
			updateAll()
			Kit.popScale(r.row, 1.04, 0.08, 0.12)
			Kit.popScale(r.effect, 1.12, 0.08, 0.14)
			S.flash[p.track] = nil
		end
	else
		Toasts.reason(p.reason)
		if r and r.row.Parent then
			Kit.shake(r.price.face, 6, 2)
		end
	end
end

-- Bag.State: Punch Strength and Punch Speed levels and prices (the server's; nil price = the cap)
function Upgrades.onBagState(p)
	if typeof(p) ~= "table" then
		return
	end
	if typeof(p.strengthLevel) == "number" then
		S.strengthLevel = p.strengthLevel
	end
	if typeof(p.speedLevel) == "number" then
		S.speedLevel = p.speedLevel
	end
	S.nextStrengthCost, S.nextSpeedCost = p.nextStrengthCost, p.nextSpeedCost
	S.bagState = true
	S.pending.strength, S.pending.speed = nil, nil
	updateAll()
end

-- Bag.Result { action, ok, reason? }: the toast for a refusal is Toasts' (it already listens); here the row answers
function Upgrades.onBagResult(p)
	if typeof(p) ~= "table" then
		return
	end
	local track = if p.action == "buyStrength" then "strength" elseif p.action == "buySpeed" then "speed" else nil
	if not track then
		return
	end
	S.pending[track] = nil
	local r = S.rows[track]
	if p.ok then
		S.flash[track] = true
		if r and r.row.Parent then
			Kit.popScale(r.row, 1.04, 0.08, 0.12)
			Kit.popScale(r.effect, 1.12, 0.08, 0.14)
			S.flash[track] = nil
		end
	elseif r and r.row.Parent then
		Kit.shake(r.price.face, 6, 2)
	end
end

function Upgrades.onProfile(p)
	if typeof(p) == "table" and typeof(p.cash) == "number" then
		S.cash = p.cash
		updateAll()
	end
end

-- ---------------------------------------------------------------- start

function Upgrades.build()
	modal = Hud.modal("Upgrades", { title = N.ui.upgrades.title, width = 600 })
	modal.onClose(function()
		S.rows = {}
		S.list = nil
	end)
end

function Upgrades.start(_ctx)
	if not Hud.root() then
		return
	end
	Upgrades.build()
	Hud.onOpen("upgrades", Upgrades.open)
	local parts = Counters.parts()
	if parts and typeof(parts.cash) == "number" then
		S.cash = parts.cash
	end
	for _, e in ipairs({
		{ "Upgrades", "State", Upgrades.onState },
		{ "Upgrades", "Result", Upgrades.onResult },
		{ "Bag", "State", Upgrades.onBagState },
		{ "Bag", "Result", Upgrades.onBagResult },
		{ "Profile", "Changed", Upgrades.onProfile },
	}) do
		task.spawn(function()
			local ok, r = pcall(Net.get, e[1], e[2])
			if ok and r then
				r.OnClientEvent:Connect(e[3])
			end
		end)
	end
	updateAll()
end

return Upgrades
