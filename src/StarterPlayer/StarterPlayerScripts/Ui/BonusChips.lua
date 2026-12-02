--!nonstrict
-- Ui/BonusChips: "see what you paid for" (M7 W2, m7-spec 7.3; contract section 4, flag PET_PROMPTS). One small part used everywhere a paid pet's
-- bonus applies: the pet's face and the number it adds, in a gold plate (gold means Robux in this UI). Owners only, display only (the server
-- already applies every bonus). Large the first time in a session (Config.PetPrompts.CHIP_BIG_FIRST), small after.
--   BonusChips.on()                     the flag (client copy; the check seam BonusChips._on overrides)
--   BonusChips.owns(petId)              the pet's pass is owned (Ui/Pets.owned; the seam BonusChips._owned = { [petId] = true } overrides)
--   BonusChips.active(petId)            on() and owns(petId): the one test every spot asks
--   BonusChips.size(key)                "big" the first time `key` is asked in a session, "small" after (peek: BonusChips.peek)
--   BonusChips.word(key, vals?)         Names.ui.bonusChips[key] with {n} {cash} filled ("" when the skin has no such key: nothing is drawn)
--   BonusChips.make(parent, petId, key, vals?, size?)   a chip Frame (face + word), nil when not active or no word
--   BonusChips.benefit(petId, field, kind)  Config.Pets.BENEFITS number (pet_guard hearts add = 2, pet_focus zone mult = 1.25)
-- The spots in this wave's files: the extra hearts on the fight plate (Ui/FightOverlay), the Perfect zone's tick on the hold bar (Ui/HussBar),
-- the Vault Hamster line on "While you were away" (Ui/Offline). The spots owned elsewhere call BonusChips.make / BonusChips.word:
-- Muscle Mole "x2" (the floating Power number), Penny Pig "x2" (the pad cash pop), Rocket Duck "FULL SPEED" (pickup), Brawl Badger "x1.5"
-- (the first damage number of a fight), Extra Spots gold edge (pads 16 and 17); the keys mole, pig, duck, badger exist in Names.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local BonusChips = {}
BonusChips._on = nil -- check seam: boolean overrides the flag
BonusChips._owned = nil -- check seam: { [petId] = boolean } overrides Pets.owned
BonusChips._big = nil -- check seam: boolean forces big (true) / small (false) for every key
local seen: { [string]: boolean } = {}

function BonusChips.on(): boolean
	if BonusChips._on ~= nil then
		return BonusChips._on == true
	end
	local ok, r = pcall(function()
		return Config.Features.client("PET_PROMPTS")
	end)
	return ok and r == true
end

function BonusChips.owns(petId: string): boolean
	if BonusChips._owned ~= nil then
		return BonusChips._owned[petId] == true
	end
	local ok, r = pcall(function()
		return require(script.Parent.Pets).owned(petId)
	end)
	return ok and r == true
end

function BonusChips.active(petId: string): boolean
	return BonusChips.on() and BonusChips.owns(petId)
end

function BonusChips.peek(key: string): string
	if BonusChips._big ~= nil then
		return if BonusChips._big then "big" else "small"
	end
	if Config.PetPrompts.CHIP_BIG_FIRST == true and not seen[key] then
		return "big"
	end
	return "small"
end

function BonusChips.size(key: string): string
	local s = BonusChips.peek(key)
	seen[key] = true
	return s
end

function BonusChips.reset()
	seen = {}
end

function BonusChips.word(key: string, vals: { [string]: any }?): string
	local t = N.ui and N.ui.bonusChips and N.ui.bonusChips[key]
	if typeof(t) ~= "string" then
		return ""
	end
	return (string.gsub(t, "{(%w+)}", function(k)
		local v = vals and vals[k]
		return if v == nil then "" else tostring(v)
	end))
end

function BonusChips.benefit(petId: string, field: string, kind: string): number?
	local b = Config.Pets.BENEFITS[petId]
	local f = b and b[field]
	local v = f and f[kind]
	return if typeof(v) == "number" then v else nil
end

-- A chip: the pet's face (when its portrait is uploaded) and the word, ink on gold. Big = the button text size and a 28 px face, small = the
-- small text size (14) and a 20 px face. The parent places it (Position / AnchorPoint / a layout).
function BonusChips.make(parent: Instance?, petId: string, key: string, vals: { [string]: any }?, size: string?): Frame?
	if not BonusChips.active(petId) then
		return nil
	end
	local word = BonusChips.word(key, vals)
	if word == "" then
		return nil
	end
	size = size or BonusChips.size(key)
	local big = size == "big"
	local textSize = if big then TY.button else TY.small
	local facePx = if big then 28 else 20
	local textW = math.ceil(Kit.measure(word, textSize, 400).X) + 4
	local hasFace = (Skin.Icons[petId] or 0) ~= 0
	local pad = 6
	local w = pad * 2 + textW + (if hasFace then facePx + 4 else 0)
	local h = math.max(facePx + 4, Kit.textSize(textSize) + 6)
	local plate = Kit.Plate(parent, { name = "BonusChip", fill = C.shopGold, size = UDim2.fromOffset(w, h), outline = U.wellOutlinePx })
	plate:SetAttribute("Pet", petId)
	plate:SetAttribute("BonusSize", size)
	local x = pad
	if hasFace then
		local icon = Kit.Icon(plate, petId, { name = "Face", size = facePx, position = UDim2.fromOffset(pad, (h - facePx) / 2) })
		icon.ZIndex = 4
		x = pad + facePx + 4
	end
	local label = Kit.Text(plate, { name = "Word", text = word, size = textSize, plain = true, color = C.ink, position = UDim2.fromOffset(x, 0), sizeU = UDim2.new(1, -(x + pad), 1, 0) })
	label.ZIndex = 4
	return plate
end

return BonusChips
