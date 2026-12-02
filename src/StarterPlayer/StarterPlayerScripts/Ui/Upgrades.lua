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
-- Started once by Main.client (start(ctx)).
-- M5 UF-2 (A-2 3.2): four groups with an accent each, a 64 px accent block with the tilted icon, "LV n" tag, NOW -> NEXT in the big size, level
-- pips (or a bar above 10), a green buy button (grey with a saving strip when it cannot be paid), a MAX tag with the crown at the cap; the buy is
-- a 0.6 s moment (coin drain, burst, pip pop, number swap). The first affordable button holds the modal's one pulse.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Counters = require(script.Parent.Counters)
local Toasts = require(script.Parent.Toasts)
local Alerts = require(script.Parent.Alerts)
local ScreenFun = require(script.Parent.ScreenFun)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names
local SC = Config.UiScreens
local SCR = SC.UPG
local FUN = Config.UiFun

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
-- M5 UF-2 (A-2 3.2, m5-design section 10): four groups, one accent each (Config.UiScreens.GROUPS). The screen is the ONE place cash is spent
-- on upgrades (P5). Rows run in the group's track order; a track in no group falls into the last one, so a new track always shows.
local SECTIONS = {}
for _, g in ipairs(SC.GROUPS) do
	local set = {}
	for _, t in ipairs(g.tracks) do
		set[t] = true
	end
	table.insert(SECTIONS, { key = g.key, accent = g.accent, tracks = set, order = table.clone(g.tracks) })
end
local function sectionOf(track: string)
	for _, sec in ipairs(SECTIONS) do
		if sec.tracks[track] then
			return sec
		end
	end
	return SECTIONS[#SECTIONS]
end
do -- a track in no group is drawn at the end of the last one
	local placed = {}
	for _, sec in ipairs(SECTIONS) do
		for t in pairs(sec.tracks) do
			placed[t] = true
		end
	end
	for _, t in ipairs(Config.Training.ORDER) do
		if not placed[t] then
			SECTIONS[#SECTIONS].tracks[t] = true
			table.insert(SECTIONS[#SECTIONS].order, t)
		end
	end
end
Upgrades.SECTIONS = SECTIONS

local focusRow -- (defined above build)
local PRESS_LOCK_S = 0.6 -- one press = one remote; a second press on the same track waits for the Result or this long

local modal = nil
local S = {
	levels = {}, next = {}, hidden = {}, -- Upgrades.State
	strengthLevel = 1, speedLevel = 1, nextStrengthCost = nil, nextSpeedCost = nil, bagState = false, -- Bag.State
	cash = 0,
	rows = {}, -- track -> { ... } while the panel is open
	pending = {}, flash = {}, scrollY = 0, hudBadge = nil,
	fx = {}, animNext = {}, hero = nil, -- fx[track] = how many buy celebrations ran (the check reads it); hero = { r, release } holds the modal pulse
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

-- REL-UPG-2 (the manager, 2026-12-01: "carry speed should always be there"): a track the server marks `hidden` (Carry Speed for a
-- Rocket Duck owner, who already carries at full run speed) is no longer left out of the list. Its row stays, in the MAX look with
-- nothing to buy (`atTop`). `shown` still means "something the player can buy here": the badges, the hero button and the chip use it.
local function shown(track: string): boolean
	return not S.hidden[track]
end
local function atTop(track: string, l: number): boolean
	return l >= (if track == "strength" then Config.Bag.STRENGTH_MAX elseif track == "speed" then Config.Bag.SPEED_MAX else Config.Training.TRACKS[track].max)
		or S.hidden[track] == true
end

local function tidy(v: number): string
	local s = string.format("%.2f", v)
	s = string.gsub(s, "%.?0+$", "")
	return s
end

local function mult(v: number): string
	return if v < 10 then string.format("%.2f", v) elseif v < 100 then string.format("%.1f", v) else Counters.short(v)
end

-- M6-PET-2 (the manager, 2026-11-30: "I don't think heart hedgehog works, and zen panda doesn't look to work either"): the
-- rows showed the track alone ("3 hearts in a fight -> 4") while an owned pet's bonus was always on, so the panel contradicted
-- the fight's 5 hearts. Now a track whose Boosts key a pet also gives (Config.Pets.BENEFITS) shows the total the server uses,
-- (base + track + pet add) x pet mult, clamped like Config.Boosts.KEYS, and its label names the pet. Ownership is the Pets
-- screen's (Ui/Pets.owned: Pets.State, else the shop's pass answers). Display only: the server judges with Systems/Boosts.
local petOwnedFn: ((string) -> boolean)? = nil -- test seam (Upgrades._setPetOwnedFn)
local function petOwned(petId: string): boolean
	if petOwnedFn then
		return petOwnedFn(petId) == true
	end
	local ok, PetsUi = pcall(require, script.Parent.Pets)
	if not ok or type(PetsUi) ~= "table" or type(PetsUi.owned) ~= "function" then
		return false
	end
	local good, r = pcall(PetsUi.owned, petId)
	return good and r == true
end

-- The pet that gives this track's Boosts key (nil for strength, speed and a key no pet gives).
local function petFor(track: string): string?
	local spec = Config.Training.TRACKS[track]
	local key = spec and spec.boostKey
	if not key or spec.m2 then
		return nil
	end
	for _, petId in ipairs(Config.Pets.ORDER) do
		local b = Config.Pets.BENEFITS[petId]
		if b and b[key] then
			return petId
		end
	end
	return nil
end

local function ownedPetFor(track: string): string?
	local petId = petFor(track)
	return if petId and petOwned(petId) then petId else nil
end

-- The track's own effect at a level, as the text shows it (with an owned pet's part, M6-PET-2). All numbers from Config.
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
	local pet = ownedPetFor(track)
	if pet then
		local part = Config.Pets.BENEFITS[pet][spec.boostKey]
		v = (v + (part.add or 0)) * (part.mult or 1)
		if key.min then
			v = math.max(key.min, v)
		end
		if key.max then
			v = math.min(key.max, v)
		end
		if key.int then
			v = math.floor(v + 0.5)
		end
	end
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
	if atTop(track, l) then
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

-- M5 W5 (friction F7): the affordable tracks as "track:level" keys. A new key (a track newly within reach, or the next level of a track just
-- bought) lights the HUD "!" again after it was cleared by opening the screen.
local function affordableKeys(): { string }
	local out = {}
	for _, track in ipairs(order()) do
		local c = cost(track)
		if shown(track) and c ~= nil and S.cash >= c then
			table.insert(out, track .. ":" .. tostring(level(track)))
		end
	end
	return out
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

-- The NOW -> NEXT texts of a track at a level: { label (the words under the numbers), now, next }. Names.ui.upgrades.nn[track] = { label, now, next }
-- (the G3 patch); without it the whole effect line is the label and the numbers stand alone.
-- M6-PET-2: the label with the pet's name when an owned pet's part is in the numbers (pet = force a pet id, for measuring).
local function withPet(label: string, petId: string?): string
	local words = N.ui.upgrades
	if petId and words.withPet and N.pets and N.pets[petId] then
		return Hud.fill(words.withPet, { label = label, pet = N.pets[petId] })
	end
	return label
end

local function nnTexts(track: string, l: number)
	local words = N.ui.upgrades
	local capped = atTop(track, l)
	local spec = words.nn and words.nn[track]
	local a = effectAt(track, l)
	local b = if capped then "" else effectAt(track, l + 1)
	local pet = ownedPetFor(track)
	if spec then
		return withPet(Hud.fill(spec.label, { a = a, b = b }), pet), Hud.fill(spec.now, { a = a, b = b }), if capped then "" else Hud.fill(spec.next, { a = a, b = b })
	end
	return withPet(effectLine(track, l), pet), a, b
end

-- The longest label a row can get (the pet's name included when a pet gives the track's key), so the row is tall enough
-- if the pet's answer arrives while the panel is open.
local function longestLabel(track: string, l: number): string
	local label = nnTexts(track, l)
	local petId = petFor(track)
	if petId and not ownedPetFor(track) then
		label = withPet(label, petId)
	end
	return label
end

local function levelWord(l: number): string
	return ScreenFun.word("lv", { n = l })
end

local function isOpen(): boolean
	return modal ~= nil and modal.isOpen()
end

-- the one hero button: the first affordable row's price button holds the modal's pulse (priority 60, A-2 2.5); nothing else on the screen pulses
local function refreshHero()
	local want = nil
	for _, sec in ipairs(SECTIONS) do
		for _, track in ipairs(sec.order) do
			local r = S.rows[track]
			if not want and r and r.row.Parent and shown(track) and r.affordable and not r.capped then
				want = r
			end
		end
	end
	local cur = S.hero
	if cur and want and cur.r == want then
		return
	end
	if cur then
		cur.release()
		S.hero = nil
	end
	if want and isOpen() then
		S.hero = { r = want, release = Kit.attention(want.price.root, 60) }
	end
end

-- 3.2 the buy, on the row: the coin drain, the burst and slam on the left block, the pip / NOW -> NEXT swap (those run from updateRow with
-- animate), the level tag slam, MAX at the cap. Fires once per Result (S.fx counts them for the check).
local function maxMoment(r)
	local root = Hud.root()
	Kit.emitSound("stamp", r.maxTag)
	Kit.slam(r.maxTag)
	if root then
		Kit.burst(root, Kit.toDesign(root, r.maxTag), { count = "big", colors = { C.plateBlue, C.white }, spread = 90 })
	end
end

local function buyFx(r)
	S.fx[r.track] = (S.fx[r.track] or 0) + 1
	local root = Hud.root()
	if not root or not r.row.Parent then
		return
	end
	local parts = Counters.parts()
	if parts and parts.cashPlate then
		Kit.fly(root, { icon = "cash", from = Kit.toDesign(root, parts.cashPlate), to = r.price.face, count = SCR.DRAIN_COUNT, noBump = true })
	end
	task.delay(SCR.BURST_AT, function()
		if r.row.Parent then
			Kit.burst(root, Kit.toDesign(root, r.block), { count = "buy", colors = { r.accent, C.white }, spread = 70 })
			Kit.slam(r.block)
		end
	end)
end

-- REL-HUD-3 (the manager: players "aren't finding the walk speed upgrade"; then "make it say 'carry speed' when the person is carrying"):
-- the speed chip on the HUD (Hud slot "speed", beside SHOP since SPEED-ROW 2026-12-02). Not carrying it is the Run Speed button (SPEED, the shoe, opens the screen at
-- the Run Speed row). While a boss is carried (Controllers/Carry.state() == "carrying", the state Base's Sell/DROP row reads) it is CARRY SPEED
-- (the fast-carry icon, the Carry Speed row). If the track it would point at has nothing to buy (maxed, or hidden by the server: the Fast
-- Carry pass owner's Carry Speed) it points at the other one; it hides only when neither has anything left, and while the tutorial holds the
-- HUD. Its "!" (Alerts rule `speed`, condition runSpeedAffordable) follows whether the next level of ITS track is affordable. Same for everyone.
local chipTrack: string? = nil -- "walk" | "carry" | nil (hidden)
Upgrades._carryingFn = nil -- test seam: function() -> boolean replacing the Carry controller's state
local function carrying(): boolean
	if Upgrades._carryingFn then
		return Upgrades._carryingFn() == true
	end
	local ok, Carry = pcall(function()
		return require(script.Parent.Parent.Controllers.Carry)
	end)
	if ok and type(Carry) == "table" and type(Carry.state) == "function" then
		local good, st = pcall(Carry.state)
		return good and st == "carrying"
	end
	return false
end
local function buyable(track: string): boolean
	return shown(track) and cost(track) ~= nil
end
function Upgrades.chipTrack(): string?
	return chipTrack
end
local function syncSpeedChip(force: boolean?)
	local want: string? = nil
	if not Hud.tutorialHolds() then
		-- REL-HUD-4 (the manager, 2026-12-01: "don't switch the button just keep it speed on when carrying"): always the Run Speed
		-- button, carrying or not; it hides when Run Speed has nothing left to buy. The "carry" branch below is no longer reached.
		want = if buyable("walk") then "walk" else nil
	end
	if force or want ~= chipTrack then
		chipTrack = want
		if want == "carry" then
			Hud.setSlotFace("speed", N.ui.tiles.carry or "CARRY SPEED", "fastCarry")
		elseif want == "walk" then
			Hud.setSlotFace("speed", N.ui.tiles.speed or "SPEED", "run")
		end
		Hud.slotVisible("speed", want ~= nil)
	end
	local c = want and cost(want) or nil
	Alerts.set("runSpeedAffordable", want ~= nil and c ~= nil and S.cash >= c)
end
Upgrades.syncSpeedChip = syncSpeedChip

local function refreshTail()
	syncSpeedChip()
	refreshHero()
	local any = affordableAny()
	S.hudBadge = any
	Alerts.members("upgradeAffordable", affordableKeys()) -- M5 G9: Config.Alerts.RULES.upgrades says when the badge shows; W5: the keys re-arm it
end

local function updateRow(r, animate: boolean?)
	local track = r.track
	local l = level(track)
	local anim = animate == true
	if not anim and S.animNext[track] and r.level ~= nil and r.level ~= l then
		anim = true -- the level moved after this track's buy Result (Bag.State carries it): the swap and the pip pop play now
	end
	if anim then
		S.animNext[track] = nil
	end
	local c = cost(track)
	local capped = atTop(track, l)
	r.title.Text = string.upper(N.upgrades[track] or track)
	local label, now, nxt = nnTexts(track, l)
	r.effect.Text = label
	local sig = now .. "|" .. nxt
	if r.sig ~= sig then
		r.nn.arrow.Visible = not capped
		r.nn.nextLabel.Visible = not capped
		r.nn.set(now, nxt, anim and r.sig ~= nil)
		r.sig = sig
	end
	r.tag.Text = levelWord(l)
	if anim and r.level ~= nil and r.level ~= l then
		Kit.slam(r.tagFrame)
	end
	local top = cap(track)
	if r.pips then
		r.pips.set(l - 1, anim)
	else
		r.bar.set(if top > 1 then (l - 1) / (top - 1) else 1, Hud.fill(N.ui.upgrades.level, { n = l, max = top }), anim)
	end
	local becameMax = capped and r.capped == false
	r.level = l
	r.capped = capped
	r.price.root.Visible = not capped
	r.maxTag.Visible = capped
	if becameMax and isOpen() then
		maxMoment(r)
	end
	if capped then
		r.affordable = false
	else
		r.price.setText(N.ui.cashPrefix .. (c and Counters.short(c) or "..."))
		local can = c ~= nil and S.cash >= c
		r.price.setEnabled(can)
		r.save.set(if c and c > 0 then math.clamp(S.cash / c, 0, 1) else 1)
		if can and r.affordable == false and isOpen() and not anim then
			r.save.reached() -- the saving strip is full: the button turns green with a pop
		end
		r.affordable = can
	end
end

local function updateAll()
	for _, r in pairs(S.rows) do
		if r.row.Parent then
			updateRow(r)
		end
	end
	refreshTail()
end

local function press(track: string)
	if S.pending[track] then
		return
	end
	local l = level(track)
	if atTop(track, l) then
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
	return w - 2 * U.panelPad - 12 - 2 * Kit.edgePad() -- REL-UI-3: less the scroll list's edge on both sides
end

local function buildRow(list: Instance, track: string, index: number, accentName: string)
	local accent = ScreenFun.color(accentName)
	local th = thH()
	local pad = SCR.PAD
	local textX = pad + SCR.BLOCK + 12
	local btnW = SCR.BUY_W
	local textW = listW() - textX - (btnW + 2 * pad)
	local l0 = level(track)
	local label0, now0, nxt0 = nnTexts(track, l0)
	-- the title and the level tag share the first line; the title wraps (and the row grows) before the tag could be cut
	local title = string.upper(N.upgrades[track] or track)
	local tagW = math.ceil(Kit.measure(levelWord(99), TY.small, 400).X) + 24
	local titleBox = textW - tagW - 8
	local titleDims = Kit.measure(title, TY.name, titleBox)
	local titleH = math.max(22, titleDims.Y)
	local titleUsed = math.min(titleBox, math.ceil(Kit.measure(title, TY.name, 100000).X) + 6)
	local nnH = Kit.textSize(FUN.TYPE.big) + 8
	local subH = Kit.measure(longestLabel(track, l0) .. "00", TY.small, textW, true).Y -- M6-PET-2: room for the pet's name
	local usePips = (cap(track) - 1) <= SCR.PIP_MAX
	local barH = if usePips then 12 else math.max(SCR.BAR_H, Kit.textSize(TY.small) + 2)
	local h = math.max(SCR.ROW_H, 6 + titleH + nnH + subH + 4 + barH + 8, math.max(SCR.BUY_H, th) + 16)
	local row = Kit.Well(list, { name = "Row_" .. track, size = UDim2.new(1, 0, 0, h) })
	row.LayoutOrder = index * 2 + 1
	row.ZIndex = 2
	-- left block: the group's accent with studs, the icon straight on it, tilted, hanging 6 px over its top
	local block = Kit.Plate(row, { name = "Block", fill = accent, size = UDim2.fromOffset(SCR.BLOCK, SCR.BLOCK), position = UDim2.fromOffset(pad, (h - SCR.BLOCK) / 2) })
	block.ZIndex = 3
	local icon = Kit.Icon(block, iconKey(track), { name = "TrackIcon", size = SCR.BLOCK_ICON, position = UDim2.fromOffset((SCR.BLOCK - SCR.BLOCK_ICON) / 2, -SCR.ICON_OVER), standIn = C.white })
	icon.ZIndex = 5
	Kit.tilt(icon, SCR.ICON_DEG)
	local titleL = Kit.Text(row, { name = "Title", text = title, size = TY.name, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(textX, 6), sizeU = UDim2.fromOffset(titleBox, titleH) })
	titleL.TextWrapped = true
	titleL.ZIndex = 4
	local tagFrame, tagLabel = Kit.Tag(row, { name = "LevelTag", text = levelWord(l0), fill = accent, textColor = C.white, size = TY.small, height = SCR.TAG_H, position = UDim2.fromOffset(textX + titleUsed + 8, 6 + math.max(0, (math.min(titleH, 24) - SCR.TAG_H) / 2)) })
	Kit.outlineLabel(tagLabel)
	tagFrame.ZIndex = 4
	tagLabel.ZIndex = 5
	local nn = Kit.nowNext(row, { name = "NowNext", now = now0, next = nxt0, color = accent, position = UDim2.fromOffset(textX, 6 + titleH) })
	nn.frame.ZIndex = 4
	for _, d in ipairs(nn.frame:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = 4
		end
	end
	local sub = Kit.Text(row, { name = "Effect", text = label0, size = TY.small, body = true, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(textX, 6 + titleH + nnH), sizeU = UDim2.fromOffset(textW, subH) })
	sub.TextWrapped = true
	sub.TextTruncate = Enum.TextTruncate.None
	sub.TextYAlignment = Enum.TextYAlignment.Top
	sub.ZIndex = 4
	local py = h - barH - 8
	local pips, bar = nil, nil
	if usePips then
		pips = Kit.Pips(row, { name = "Pips", max = cap(track) - 1, value = l0 - 1, color = accent, position = UDim2.fromOffset(textX, py) })
		pips.frame.ZIndex = 4
		for _, d in ipairs(pips.frame:GetDescendants()) do
			if d:IsA("GuiObject") then
				d.ZIndex = 4
			end
		end
	else
		bar = Kit.ProgressBar(row, { name = "Progress", size = UDim2.fromOffset(textW, barH), position = UDim2.fromOffset(textX, py), fill = accent, value = 0 })
		bar.frame.ZIndex = 3
		bar.bar.ZIndex = 3
		bar.label.ZIndex = 5
	end
	-- the buy button on the right: price in green when it can be paid, grey with the saving strip when not
	local bh = math.max(SCR.BUY_H, th)
	local price = Kit.Price(row, { name = "Buy", kind = "cash", text = "", size = UDim2.fromOffset(btnW, bh), position = UDim2.new(1, -(pad + btnW), 0.5, -bh / 2 - 2) })
	price.root.ZIndex = 4
	price.hit.Selectable = false
	price.face.SelectionOrder = index
	price.onActivated(function()
		press(track)
	end)
	local coin = Kit.Icon(price.face, "cash", { name = "CashIcon", size = 28, position = UDim2.new(0, 8, 0.5, 0), anchor = Vector2.new(0, 0.5), standIn = C.white })
	coin.ZIndex = 5
	price.label.Position = UDim2.fromOffset(36, 0)
	price.label.Size = UDim2.new(1, -36, 1, 0)
	local save = Kit.SaveBar(price, {})
	-- MAX: the blue tag with the crown replaces the button at the cap (never a grey slab)
	local maxTag, maxLabel = Kit.Tag(row, { name = "MaxTag", text = N.ui.upgrades.maxed, fill = C.plateBlue, textColor = C.white, size = TY.button, height = SCR.MAX_H, position = UDim2.new(1, -(pad + btnW), 0.5, -SCR.MAX_H / 2 - 2) })
	Kit.outlineLabel(maxLabel)
	maxTag.AutomaticSize = Enum.AutomaticSize.None
	maxTag.Size = UDim2.fromOffset(SCR.MAX_W, SCR.MAX_H)
	maxLabel.AutomaticSize = Enum.AutomaticSize.None
	maxLabel.Size = UDim2.fromScale(1, 1)
	maxTag.ZIndex = 4
	maxLabel.ZIndex = 5
	Kit.tilt(maxTag, SCR.MAX_DEG)
	local crown = Kit.Icon(maxTag, "crown", { name = "Crown", size = SCR.CROWN, position = UDim2.fromOffset(-10, -SCR.CROWN / 2 - 2) })
	crown.ZIndex = 6
	Kit.tilt(crown, SCR.CROWN_DEG)
	maxTag.Visible = false
	local r = { track = track, row = row, title = titleL, effect = sub, bar = bar, pips = pips, price = price, save = save, nn = nn, tag = tagLabel, tagFrame = tagFrame, block = block, maxTag = maxTag, accent = accent }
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
	return Hud.headerH() -- REL-UI-5: the modal header's own height (taller on touch)
end

-- REL-HUD-3: the Run Speed chip's cue: one short attention hop on the row's block (Kit.attention above the hero pulse, FOCUS_CUE_S), once per
-- open from the chip. The scroll itself is set in build (the row's design-px offset is known there; reading it back from the screen mid-open
-- measured the rows while they were still arriving). The cue waits for the open and the row stagger to settle.
local FOCUS_CUE_S = 1.6
local FOCUS_CUE_AT = 0.45
function focusRow(list: ScrollingFrame, track: string)
	task.wait(FOCUS_CUE_AT)
	local r = S.rows[track]
	if not list.Parent or not r or not r.row.Parent then
		return
	end
	S.focused = track
	if r.block and r.block.Parent then
		local release = Kit.attention(r.block, 80, { mode = "hop", px = 6, period = 0.8 })
		task.delay(FOCUS_CUE_S, release)
	end
	if not Upgrades._noGamepad and r.price and r.price.face then
		Kit.padSelect(r.price.face) -- a gamepad lands on the row's own buy button
	end
end

local function build(body: Frame, m)
	S.rows = {}
	local list = Kit.ScrollList(body, { name = "List", gap = ROW_GAP })
	list.ZIndex = 3
	list.ScrollBarThickness = 8
	local pad = list:FindFirstChild("EdgePad") -- REL-UI-3: Kit.ScrollList's edge padding (the outline's room); the right side also keeps the bar's 12
	pad.PaddingRight = UDim.new(0, 12 + Kit.edgePad()) -- the scroll bar never sits over a price button
	local _, hintH = note(list, "WellHint", N.ui.upgrades.hint, 0)
	local total = hintH + ROW_GAP + 2 * Kit.edgePad() + U.lipPx -- REL-UI-3: the list's edge padding (top, bottom + lip) is part of its height
	local firstFace = nil
	local n = 0
	local staggered = {}
	local y = Kit.edgePad() + hintH + ROW_GAP -- REL-HUD-3: the design-px offset of each strip and row in the list (the chip's scroll target)
	local rowY, rowH, stripY = {}, {}, {}
	for _, sec in ipairs(SECTIONS) do
		local headed = false
		for _, track in ipairs(sec.order) do
			if sectionOf(track) == sec then -- REL-UPG-2: every track has its row (a `hidden` one in the MAX look)
				n += 1
				if not headed then
					headed = true
					local words = N.ui.upgrades.sections or {}
					local strip, stripLabel = Kit.SectionHeader(list, { name = "Section_" .. sec.key, text = words[sec.key] or string.upper(sec.key), layoutOrder = n * 2 })
					strip.ZIndex = 3
					stripLabel.ZIndex = 5
					local accent = ScreenFun.color(sec.accent)
					strip.BackgroundColor3 = accent -- the group's accent colours its strip, its blocks and its NEXT numbers (never the buy button)
					local inset = strip:FindFirstChild("Inset")
					local edge = inset and inset:FindFirstChild("Edge")
					if edge then
						edge.Color = Kit.shade(accent, U.insetShade or 0.82)
					end
					table.insert(staggered, strip)
					total += (U.sectionH or 28) + ROW_GAP
					stripY[sec.key] = y
					y += (U.sectionH or 28) + ROW_GAP
				end
				local r, h = buildRow(list, track, n, sec.accent)
				table.insert(staggered, r.row)
				total += h + ROW_GAP
				rowY[track], rowH[track] = y, h
				y += h + ROW_GAP
				firstFace = firstFace or r.price.face
				if S.flash[track] then
					S.flash[track] = nil
				end
			end
		end
	end
	if S.fresh then
		S.fresh = false
		Kit.stagger(staggered, FUN.TILE.STAGGER_STEP, nil, FUN.OPEN.ICON_AT) -- the rows arrive one after another once per open (never on a refresh)
	end
	local _, resetH = note(list, "WellReset", N.ui.upgrades.resetNote, 1000)
	total += resetH
	S.firstFace = firstFace
	refreshHero()
	local avail = Hud.modalRoom() -- M5 P4: the same room the modal uses, so the list scrolls and the panel itself never does
	local viewH = math.max(math.min(total, avail), 120)
	list.Size = UDim2.new(1, 0, 0, viewH)
	local focus = S.focus
	S.focus = nil
	if focus and rowY[focus] then
		-- the row (with its group strip above it when both fit in the view) goes to the top of the list, a few px of air above
		local want = rowY[focus] - 8
		local sk = sectionOf(focus).key
		if stripY[sk] and rowY[focus] + rowH[focus] - stripY[sk] <= viewH - 8 then
			want = stripY[sk] - 6
		end
		S.scrollY = math.max(0, want) * Kit.scale() -- CanvasPosition is in screen px (the offsets here are design px)
	end
	task.defer(function()
		if list.Parent then
			list.CanvasPosition = Vector2.new(0, S.scrollY) -- after the canvas has measured itself
			if focus then
				task.spawn(focusRow, list, focus)
				-- the canvas is not measured yet in this deferred step (the clamp keeps the position at 0): set it again each frame until it holds
				local target = S.scrollY
				task.spawn(function()
					for _ = 1, 30 do
						if not list.Parent or math.abs(list.CanvasPosition.Y - target) < 1 then
							break
						end
						list.CanvasPosition = Vector2.new(0, target)
						task.wait() -- a bounded retry (30 frames), not a polling loop
					end
				end)
			end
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
	Upgrades.askState() -- REL-UPG-3: opened with no State yet (a missed join message): ask the server for one
	local dw = designSize()
	modal.params.width = math.min(SCR.WIDTH, dw - 24)
	S.scrollY = 0
	S.fresh = not modal.isOpen()
	-- M5 G5: build() (run inside modal.open) clears S.fresh after the row stagger, so the open was never reported: the Upgrade funnel's
	-- Opened never fired and the tutorial's T12 (which needs the server to hear this open, SF3) could never complete. Read it first.
	local fresh = S.fresh
	Upgrades.opens = (Upgrades.opens or 0) + 1 -- a seam for the live tutorial probe
	Upgrades.lastFresh = fresh
	modal.open(function(body, m)
		return build(body, m)
	end)
	if fresh then
		-- AN-1 (applied at M5 G3): the Upgrade funnel's "Opened" (on open only, never on a refresh)
		task.spawn(pcall, function() Net.get("Profile", "ScreenOpened"):FireServer({ screen = "upgrades" }) end) -- never holds the open
	end
	updateAll()
	-- REL-CONSOLE: the first row's button whenever a gamepad is the input in use (was: only a gamepad-only device); Hud.modal keeps it
	if S.firstFace and not Upgrades._noGamepad then
		Kit.padSelect(S.firstFace)
	end
end

-- REL-UPG-3: Upgrades.State c2s {} when the panel has no State (or no Bag.State) yet; the server answers with both, forced. At most one
-- ask per ASK_GAP_S here (the server has its own cooldown). Returns true when it asked.
local ASK_GAP_S = 3
local lastAsk = -math.huge
function Upgrades.askState(): boolean
	if S.haveState and S.bagState then
		return false
	end
	if os.clock() - lastAsk < ASK_GAP_S then
		return false
	end
	lastAsk = os.clock()
	Upgrades.asks = (Upgrades.asks or 0) + 1
	send("Upgrades", "State", {})
	return true
end
function Upgrades._resetAsk() -- test seam: forget the last ask and the State (as a client that missed the join's State)
	lastAsk = -math.huge
	S.haveState = false
	S.bagState = false
	S.levels = {}
	S.next = {}
end

-- REL-HUD-3: open the screen already scrolled to a track's row (the Run Speed chip: Upgrades.openAt("walk")); the UPGRADES tile keeps open()
function Upgrades.openAt(track: string)
	if not modal or not S.rows or Config.Training.TRACKS[track] == nil and track ~= "strength" and track ~= "speed" then
		return
	end
	S.focus = track
	Upgrades.open()
	S.focus = nil -- a refused open (a fight) never leaves it for the next one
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
	S.haveState = true -- REL-UPG-3: the panel knows the server's levels (until now it draws every level as 1)
	S.next = if typeof(p.next) == "table" then p.next else {}
	S.hidden = newHidden
	S.pending = {}
	if hiddenChanged and modal and modal.isOpen() then
		modal.refresh() -- the set of rows changed
	else
		updateAll()
	end
end

-- A buy answered ok: the buy moment runs once on the row (coin drain, burst, slam); the numbers swap and the pip pops as the new level
-- shows (here for the tracks whose Result carries it, on Bag.State for Strength and Speed). A refusal never comes here.
local function afterBuy(track: string)
	local r = S.rows[track]
	S.animNext[track] = true
	task.delay(1.5, function()
		S.animNext[track] = nil -- no level change came: nothing to animate
	end)
	if r and r.row.Parent then
		for _, rr in pairs(S.rows) do
			if rr.row.Parent then
				updateRow(rr)
			end
		end
		buyFx(r)
		refreshTail()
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
	-- REL-UPG-3 (live v841: "when my wife clicks upgrade it just says 'cash pack prices have been updated'"): the server's level is the truth,
	-- also on a refusal. A 'stale' or 'cap' answer carries it: keep it, so the next tap buys from the right level and a full row shows MAX
	-- (the server also sends a whole State after both). Strength and Speed come from Bag.State, never from here.
	local healed = false
	if typeof(p.level) == "number" and p.level >= 1 and p.level % 1 == 0 and Config.Training.TRACKS[p.track] ~= nil
		and p.track ~= "strength" and p.track ~= "speed" then
		healed = S.levels[p.track] ~= p.level
		S.levels[p.track] = p.level
		if not p.ok then
			S.next[p.track] = Config.Training.cost(p.track, p.level) -- until the State's own price lands
		end
	end
	if p.ok then
		afterBuy(p.track)
	else
		-- 'stale' is the upgrades' own line ("Updated. Tap again."), not the shop's "Cash pack prices were refreshed."
		Toasts.reason(if p.reason == "stale" then "upgradeStale" else p.reason)
		if healed then
			updateAll() -- the row shows the real level (MAX at the cap) before the shake
		end
		if r and r.row.Parent and not (r.capped == true) then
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
		afterBuy(track)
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

-- M6-PET-2 test seam: fn(petId) -> owned, replacing Ui/Pets.owned for the panel's numbers (nil restores it). The texts a
-- row shows: Upgrades._texts(track, level) -> label, now, next.
function Upgrades._setPetOwnedFn(fn: ((string) -> boolean)?)
	petOwnedFn = fn
end
function Upgrades._texts(track: string, l: number): (string, string, string)
	return nnTexts(track, l)
end

function Upgrades.build()
	modal = Hud.modal("Upgrades", { title = N.ui.upgrades.title, width = SCR.WIDTH, cash = true }) -- REL-UI-4: the cash plate left of the X
	modal.onClose(function()
		if S.hero then
			S.hero.release() -- the modal's pulse goes with it (the Huss button's ring takes over)
			S.hero = nil
		end
		S.rows = {}
		S.list = nil
	end)
end

function Upgrades.start(_ctx)
	if not Hud.root() then
		return
	end
	Upgrades.build()
	ScreenFun.start() -- the rarity reveal listens for boss wins from here (idempotent)
	Hud.onOpen("upgrades", Upgrades.open)
	Hud.onOpen("speed", function()
		Upgrades.openAt(chipTrack or "walk")
	end)
	Hud.setChipWords({ N.ui.tiles.speed or "SPEED" }) -- REL-HUD-4: the one word it shows
	Hud.onTileAdded(function(name: string)
		if name == "speed" then
			chipTrack = nil
			syncSpeedChip(true) -- the chip is built hidden: show it (and its badge) as the state says, also after a HUD rebuild
		end
	end)
	-- the tutorial hides the chip until it is over; a State from the server says when (the controller's own copy updates first: deferred)
	task.spawn(function()
		local ok, r = pcall(Net.get, "Tutorial", "State")
		if ok and r then
			r.OnClientEvent:Connect(function()
				task.defer(syncSpeedChip)
			end)
		end
	end)
	-- the label switches the moment a carry starts or ends (the Carry controller's own handler runs first: deferred)
	task.spawn(function()
		local ok, r = pcall(Net.get, "Carry", "State")
		if ok and r then
			r.OnClientEvent:Connect(function()
				task.defer(syncSpeedChip)
			end)
		end
	end)
	task.delay(26, function()
		syncSpeedChip() -- the "tutorial unknown" hold (Tutorial.UNKNOWN_HOLD_S) ends on its own
	end)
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
		-- M6-PET-2: an owned pet changes the numbers (after Ui/Pets has read the same event: deferred)
		{ "Pets", "State", function() task.defer(updateAll) end },
		{ "Shop", "State", function() task.defer(updateAll) end },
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
