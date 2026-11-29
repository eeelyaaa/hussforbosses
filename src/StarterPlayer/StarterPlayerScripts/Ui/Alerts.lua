--!nonstrict
-- Ui/Alerts (M5 G9, gui-designer): the red "!" action badge on the HUD slots, one mechanism for every slot. WHEN is Config.Alerts (the
-- rules table); this module only keeps the conditions, remembers which slot was opened, and draws through Hud.badge.
--   Alerts.set(condition, on)    a screen reports a condition (Ui/Upgrades: upgradeAffordable; Ui/Rebirth: rebirthReady)
--   Alerts.active(slot) -> bool  whether the slot's badge shows now
--   Alerts.apply()               redraws every slot's badge (also on a new slot and after a HUD rebuild)
--   Alerts.reset()               test seam: clears conditions, the opened marks and the pet baseline
--   Alerts.onShopState(p) / onPetsState(p)   the two conditions it works out itself (from Shop.State and Pets.State)
-- A slot's screen counts as opened when its modal opens (Hud.onModalOpened), however it was opened (slot, key, gamepad, shop card).
-- M5-U-1 (A-2 2.5): Hud.badge pops the badge in on an off -> on change and hops it on the shared 3.0 s beat; Rebirth's badge hops until the
-- Rebirth screen has been opened once this session, then stays lit and still (Alerts.apply passes `still`).
-- The badge is Huss red with Names.ui.alerts.badge, and is never on Settings (no rule).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hud = require(script.Parent.Hud)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local C, N = Skin.Tokens.colors, Skin.Names

local Alerts = { AUTO_START = true }

-- the modal each slot's screen opens (Hud.modal names); a slot opened = its modal opened
local SCREEN = { shop = "Shop", pets = "Pets", rebirth = "Rebirth", upgrades = "Upgrades", settings = "Settings" }

local cond: { [string]: boolean } = {}
local acked: { [string]: boolean } = {}
local openedOnce: { [string]: boolean } = {} -- slots whose screen opened this session (Rebirth's badge stops hopping)
local pets = { baseline = false, owned = {}, viewed = {} }
local shop = { starterUnseen = false, seen = false }
local started = false

local function rules()
	return (Config.Alerts and Config.Alerts.RULES) or {}
end

function Alerts.active(slot: string): boolean
	local r = rules()[slot]
	if not r or not r.condition then
		return false
	end
	if not cond[r.condition] then
		return false
	end
	return not (r.clearOnOpen and acked[slot])
end

function Alerts.apply()
	for slot in pairs(rules()) do
		pcall(Hud.badge, slot, if Alerts.active(slot) then N.ui.alerts.badge else nil, C.hussRed, slot == "rebirth" and openedOnce.rebirth == true)
	end
end

function Alerts.set(key: string, on: boolean)
	on = on == true
	local was = cond[key] == true
	cond[key] = on
	if not on then
		-- the condition ended: a later "true" is new, so a clear-on-open slot shows again
		for slot, r in pairs(rules()) do
			if r.condition == key then
				acked[slot] = nil
			end
		end
	end
	if was ~= on or on then
		Alerts.apply() -- on a change, and while on (a HUD rebuild may have dropped the badge; Hud.badge is idempotent)
	end
end

-- ---------------------------------------------------------------- the conditions worked out here

local function petsCondition()
	local any = false
	for id in pairs(pets.owned) do
		if not pets.viewed[id] then
			any = true
			break
		end
	end
	Alerts.set("petUnviewed", any)
end

function Alerts.onPetsState(p)
	if typeof(p) ~= "table" or typeof(p.owned) ~= "table" then
		return
	end
	local owned = {}
	for _, id in ipairs(p.owned) do
		if typeof(id) == "string" then
			owned[id] = true
		end
	end
	if not pets.baseline then
		pets.baseline = true
		if Config.Alerts.PETS_OWNED_AT_JOIN_ARE_VIEWED then
			for id in pairs(owned) do
				pets.viewed[id] = true
			end
		end
	end
	pets.owned = owned
	petsCondition()
end

local function shopCondition()
	local rule = Config.Alerts.SHOP or {}
	Alerts.set("shopUnseen", (rule.starterPackUnseen and shop.starterUnseen and not shop.seen) == true)
end

function Alerts.onShopState(p)
	if typeof(p) ~= "table" then
		return
	end
	local passes = typeof(p.passes) == "table" and p.passes or {}
	shop.starterUnseen = not (passes.pass_starter_pack == true or p.starterPackGiven == true)
	shopCondition()
end

-- a slot's screen opened
function Alerts.opened(slot: string)
	openedOnce[slot] = true
	local r = rules()[slot]
	if slot == "pets" then
		for id in pairs(pets.owned) do
			pets.viewed[id] = true
		end
		petsCondition()
	elseif slot == "shop" then
		shop.seen = true
		shopCondition()
	end
	if r and r.clearOnOpen and r.condition and cond[r.condition] then
		acked[slot] = true
	end
	Alerts.apply()
end

function Alerts.reset()
	cond, acked, openedOnce = {}, {}, {}
	pets = { baseline = false, owned = {}, viewed = {} }
	shop = { starterUnseen = false, seen = false }
	Alerts.apply()
end

function Alerts.state()
	return { cond = table.clone(cond), acked = table.clone(acked) }
end

-- the Hud listeners only (no remote): start() calls it; a check calls it in edit mode. Wired once per module instance.
local hooked = false
function Alerts.hook()
	if hooked then
		return
	end
	hooked = true
	local bySlot = {}
	for slot, modalName in pairs(SCREEN) do
		bySlot[modalName] = slot
	end
	Hud.onModalOpened(function(name: string)
		local slot = bySlot[name]
		if slot then
			Alerts.opened(slot)
		end
	end)
	Hud.onTileAdded(function()
		Alerts.apply()
	end)
end

function Alerts.start()
	if started then
		return
	end
	started = true
	Alerts.hook()
	for _, e in ipairs({ { "Shop", "State", Alerts.onShopState }, { "Pets", "State", Alerts.onPetsState } }) do
		task.spawn(function()
			local ok, r = pcall(Net.get, e[1], e[2])
			if ok and r then
				r.OnClientEvent:Connect(e[3])
			end
		end)
	end
	Alerts.apply()
end

return Alerts
