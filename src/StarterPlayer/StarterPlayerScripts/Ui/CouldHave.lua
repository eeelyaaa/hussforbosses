--!nonstrict
-- Ui/CouldHave: the "you could have had" line (the manager, 2026-12-02: "we should add #1 behind the same m7 flag"; flag PET_PROMPTS;
-- requirements/m7-could-have.md). After a pad collect or a bag burst that a paid pet the player does NOT own would have doubled, one small gold
-- line shows what the pet would have given, from the real amount and the pet's real multiplier (Config.Pets.BENEFITS):
--     "With Penny Pig: $24,800 instead of $12,400"      (a pad collect, Counters.popCash)
--     "With Muscle Mole: +2.4K Power instead of +1.2K"  (a bag burst, Counters.popPower)
-- Tapping it opens that pet's card in the Pets screen with the real Robux price (Pets.open { pet, offer = "couldHave" }) and reports
-- Shop.OfferSeen { key = the pet's pass key, offer = "couldHave" }. Nothing prompts until BUY on the card. No countdown, no "only", no "last chance":
-- ignoring the line costs nothing, and it leaves by itself after LIFE_S.
-- WHO DECIDES: the server (Systems/Offers.askCouldHave): flag, owners never, tutorial, first 5 minutes, a fight, an open prompt or tile, the pet /
-- gap / session caps. The client asks (Shop.CouldHave { pet }) only when it passes its own cheap filter (flag, pet not owned, no fight / modal /
-- tutorial on screen), draws the line only on { ok = true }, and backs off after a refusal. Drawn at the HUD root (never a world label), centred
-- at a third of the screen's height, clear of the thumbstick on a short touch screen; 14 px text; at most one line at a time.
--   CouldHave.consider(petId, amount)   a collect / burst just popped: ask the server, draw on the answer (Counters calls it)
--   CouldHave.text(petId, amount)       the line's words (nil when the pet has no clean multiplier, the skin has no words, or amount < MIN_GAIN)
--   CouldHave.show(petId, amount)       draw it now (the answer's path; check seam) -> the plate, or nil
--   CouldHave.press(plate)              what a tap on the line does (check seam: a script cannot press a button)
--   CouldHave.clear()                   remove the line
--   seams: CouldHave._on (boolean), CouldHave._owned ({ [petId] = true }), CouldHave._sendFn(kind, payload), CouldHave._now (fn -> seconds), CouldHave._blocked (fn -> bool)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local BonusChips = require(script.Parent.BonusChips)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local CouldHave = { AUTO_START = true }
CouldHave._on = nil
CouldHave._owned = nil
CouldHave._sendFn = nil
CouldHave._now = nil
CouldHave._blocked = nil
CouldHave.asked = 0 -- asks sent (checks read it)
CouldHave.shown = 0
CouldHave.opened = 0

local CH = Config.PetPrompts.COULD_HAVE
local BACKOFF_S = 30 -- after a refusal no ask for this long (the server holds the real caps; this only keeps the client from asking at every collect)
local ANSWER_S = 5 -- an answer later than this is dropped (the pop it was for is long gone)

local waiting = nil -- { pet, amount, at }: the ask in flight (one at a time)
local line = nil -- { plate, pet, gone }: the line on screen
local quietUntil = 0 -- no ask before this (os.clock)
local quietPet: { [string]: number } = {} -- per pet: no ask before this
local stopped = false -- the server said 'off' or the session cap is used: no more asks
local owned: { [string]: boolean } = {} -- pets the server's answer said are owned (never asked again)

local function now(): number
	return if CouldHave._now then CouldHave._now() else os.clock()
end

function CouldHave.on(): boolean
	if CouldHave._on ~= nil then
		return CouldHave._on == true
	end
	return BonusChips.on()
end

function CouldHave.owns(petId: string): boolean
	if CouldHave._owned ~= nil then
		return CouldHave._owned[petId] == true
	end
	return owned[petId] == true or BonusChips.owns(petId)
end

-- the pet's real multiplier of the gain it is listed for (Config.Pets.BENEFITS), nil when it is not a clean multiplier
function CouldHave.mult(petId: string): number?
	local spec = CH.PETS[petId]
	local b = spec and Config.Pets.BENEFITS[petId]
	local f = b and b[spec.field]
	if f and typeof(f.mult) == "number" and f.mult > 1 and f.add == nil then
		return f.mult
	end
	return nil
end

-- full numbers with separators ("$24,800"), as the manager wrote the example and as the pet tile's prices; shortened only from 1e9 (Counters' rule)
local function short(n: number): string
	if n < 1e9 then
		return Kit.commas(math.floor(n + 0.5))
	end
	local ok, Counters = pcall(function()
		return require(script.Parent.Counters)
	end)
	if ok and type(Counters) == "table" and type(Counters.short) == "function" then
		return Counters.short(n)
	end
	return Kit.commas(math.floor(n + 0.5))
end

local function petName(petId: string): string
	return (N.pets and N.pets[petId]) or petId
end

-- The line's words: the real amount and the amount the pet would have made of it (floor, as the server rounds a boosted gain).
function CouldHave.text(petId: string, amount: number): string?
	local spec, mult = CH.PETS[petId], CouldHave.mult(petId)
	local T = N.ui and N.ui.couldHave and spec and N.ui.couldHave[spec.gain]
	if not spec or not mult or typeof(T) ~= "string" or typeof(amount) ~= "number" or amount ~= amount or amount < CH.MIN_GAIN then
		return nil
	end
	local with = math.floor(amount * mult + 0.5)
	local prefix = if spec.gain == "cash" then (N.ui.cashPrefix or "") else ""
	return (string.gsub(T, "{(%w+)}", function(k)
		if k == "pet" then
			return petName(petId)
		elseif k == "with" then
			return prefix .. short(with)
		elseif k == "now" then
			return prefix .. short(amount)
		end
		return ""
	end))
end

local function hud()
	local ok, Hud = pcall(function()
		return require(script.Parent.Hud)
	end)
	return if ok and type(Hud) == "table" then Hud else nil
end

-- something is on screen that the line must not sit over: a fight, an open screen, the tutorial
local function blocked(): boolean
	if CouldHave._blocked then
		return CouldHave._blocked() == true
	end
	local Hud = hud()
	if not Hud then
		return false
	end
	local function t(fn)
		local ok, r = pcall(fn)
		return ok and r == true
	end
	return t(Hud.fightShowing) or t(Hud.modalShowing) or t(Hud.tutorialHolds)
end

function CouldHave.clear()
	if line then
		line.gone = true
		if line.plate and line.plate.Parent then
			line.plate:Destroy()
		end
		line = nil
	end
end

local function send(kind: string, payload)
	if CouldHave._sendFn then
		CouldHave._sendFn(kind, payload)
		return
	end
	task.spawn(function()
		local ok, r = pcall(Net.get, "Shop", if kind == "ask" then "CouldHave" else "OfferSeen")
		if ok and r then
			r:FireServer(payload)
		end
	end)
end

function CouldHave.press(plate: Instance?): boolean
	if not line or (plate ~= nil and line.plate ~= plate) then
		return false
	end
	local petId = line.pet
	CouldHave.opened += 1
	send("opened", { key = Config.Pets.PASS[petId], offer = CH.KEY })
	CouldHave.clear()
	local ok, Pets = pcall(function()
		return require(script.Parent.Pets)
	end)
	if ok and type(Pets.open) == "function" then
		Pets.open({ pet = petId, offer = CH.KEY })
	end
	return true
end

-- Draws the line (one at a time, a new one replaces the old). Nil when it cannot be drawn.
function CouldHave.show(petId: string, amount: number): Frame?
	local Hud = hud()
	local root = Hud and Hud.root and Hud.root()
	local say = CouldHave.text(petId, amount)
	if not root or not say or CouldHave.owns(petId) or not CouldHave.on() then
		return nil
	end
	CouldHave.clear()
	local sc = math.max(Kit.scale(), 0.01)
	local rootW = root.AbsoluteSize.X / sc
	local size = TY.small
	local btnPad, facePx = 10, 28
	local hasFace = (Skin.Icons[petId] or 0) ~= 0
	local extra = 2 * btnPad + (if hasFace then facePx + 6 else 0)
	-- clear of the thumbstick (bottom left, up to ~205 design px) and the Huss / jump buttons on a short touch screen
	local maxW = if rootW < 1100 then math.clamp(rootW - 2 * 213, 190, 420) else 420
	local natural = math.ceil(Kit.measure(say, size, 10000, true).X) + 6
	local w = math.min(maxW, natural + extra)
	local textW = w - extra
	local textH = math.ceil(Kit.measure(say, size, textW, true).Y) + 4
	local h = math.max(U.buttonH, Kit.minDesign(U.touchMin), textH + 14)
	local btn = Kit.Button(root, { name = "CouldHaveLine", text = say, fill = C.shopGold, ink = true, textSize = size, size = UDim2.fromOffset(w, h), position = UDim2.new(0.5, 0, 0.34, 0), anchor = Vector2.new(0.5, 0.5) })
	btn.root.ZIndex = 40
	btn.root:SetAttribute("Pet", petId)
	btn.root:SetAttribute("Offer", CH.KEY)
	btn.label.TextWrapped = true
	btn.label.TextXAlignment = Enum.TextXAlignment.Left
	local tx = btnPad
	if hasFace then
		local icon = Kit.Icon(btn.face, petId, { name = "Face", size = facePx, position = UDim2.new(0, btnPad, 0.5, 0), anchor = Vector2.new(0, 0.5) })
		icon.ZIndex = 5
		tx = btnPad + facePx + 6
	end
	btn.label.Position = UDim2.fromOffset(tx, 0)
	btn.label.Size = UDim2.new(1, -(tx + btnPad), 1, 0)
	for _, d in ipairs(btn.root:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex += 37 -- above the HUD's own layers, below the toasts (60) and the modals
		end
	end
	local mine = { plate = btn.root, pet = petId, gone = false, press = btn }
	line = mine
	btn.onActivated(function()
		CouldHave.press(btn.root)
	end)
	CouldHave.shown += 1
	-- leaves by itself; leaves at once when a fight starts, a screen opens or the tutorial takes over
	task.spawn(function()
		local t0 = now()
		while not mine.gone and now() - t0 < CH.LIFE_S do
			task.wait(0.5)
			if not mine.gone and blocked() then
				break
			end
		end
		if line == mine then
			CouldHave.clear()
		end
	end)
	return btn.root
end

-- A collect / burst just popped. amount = the real amount (what the player got).
function CouldHave.consider(petId: string, amount: number)
	if stopped or not CouldHave.on() or CH.PETS[petId] == nil or CouldHave.owns(petId) then
		return
	end
	if waiting and now() - waiting.at < ANSWER_S then
		return
	end
	if line or CouldHave.text(petId, amount) == nil or blocked() then
		return
	end
	local t = now()
	if t < quietUntil or t < (quietPet[petId] or 0) then
		return
	end
	waiting = { pet = petId, amount = amount, at = t }
	CouldHave.asked += 1
	send("ask", { pet = petId })
end

-- Shop.CouldHave s2c { pet, ok, reason? }
function CouldHave.onAnswer(p)
	if typeof(p) ~= "table" or typeof(p.pet) ~= "string" then
		return
	end
	local w = waiting
	if not w or w.pet ~= p.pet then
		return
	end
	waiting = nil
	if p.ok == true then
		if now() - w.at <= ANSWER_S and not blocked() then
			CouldHave.show(w.pet, w.amount)
		end
		return
	end
	local why = p.reason
	if why == "off" or why == "session" then
		stopped = true
	elseif why == "owned" then
		owned[w.pet] = true
	elseif why == "pet" then
		quietPet[w.pet] = now() + (CH.PER_PET_S or 900)
	end
	quietUntil = now() + BACKOFF_S
end

function CouldHave.reset()
	CouldHave.clear()
	waiting, quietUntil, quietPet, stopped, owned = nil, 0, {}, false, {}
	CouldHave.asked, CouldHave.shown, CouldHave.opened = 0, 0, 0
end

function CouldHave.start()
	task.spawn(function()
		local ok, r = pcall(Net.get, "Shop", "CouldHave")
		if ok and r then
			r.OnClientEvent:Connect(CouldHave.onAnswer)
		end
	end)
end

return CouldHave
