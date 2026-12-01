--!nonstrict
-- Ui/Alerts (M5 G9, gui-designer): the red "!" action badge on the HUD slots, one mechanism for every slot. WHEN is Config.Alerts (the
-- rules table); this module only keeps the conditions, remembers which slot was opened, and draws through Hud.badge.
--   Alerts.set(condition, on)    a screen reports a condition (Ui/Upgrades: upgradeAffordable; Ui/Rebirth: rebirthReady)
--   Alerts.members(condition, list)  like set, but the screen says WHAT is true (Ui/Upgrades: the affordable "track:level" keys): a clear-on-open
--                                badge that was cleared by opening lights again when a member appears that was not true at the last open
--                                (friction F7: the "!" means "something new to buy", not "anything affordable" for the whole session)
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
local SCREEN = { shop = "Shop", pets = "Pets", rebirth = "Rebirth", upgrades = "Upgrades", settings = "Settings", rewards = "Rewards" }

local cond: { [string]: boolean } = {}
local acked: { [string]: boolean } = {}
local members: { [string]: { [string]: boolean } } = {} -- M5 W5 (friction F7): condition -> what makes it true now (Alerts.members)
local ackSets: { [string]: { [string]: boolean } } = {} -- slot -> what was true, and seen, when its screen last opened
local openedOnce: { [string]: boolean } = {} -- slots whose screen opened this session (Rebirth's badge stops hopping)
local pets = { baseline = false, owned = {}, viewed = {} }
local shop = { starterUnseen = false, seen = false }
local rw = { daily = false, group = false, welcome = false, playtime = false, opened = false }
local tutorialActive = false
local started = false

local function rules()
	return (Config.Alerts and Config.Alerts.RULES) or {}
end

function Alerts.active(slot: string): boolean
	if tutorialActive and Config.Alerts.QUIET_IN_TUTORIAL then
		return false -- the tutorial points at things itself
	end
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

local function slotOpen(slot: string): boolean
	local layer = Hud.layer()
	local f = layer and layer:FindFirstChild("Modal_" .. (SCREEN[slot] or ""))
	return f ~= nil and f:IsA("GuiObject") and f.Visible
end

function Alerts.members(key: string, list: { string })
	local set = {}
	for _, m in ipairs(list) do
		set[m] = true
	end
	members[key] = set
	for slot, r in pairs(rules()) do
		if r.condition == key and r.clearOnOpen then
			if slotOpen(slot) then
				ackSets[slot] = table.clone(set) -- everything in the open screen is being seen
			elseif acked[slot] then
				local ack = ackSets[slot] or {}
				for m in pairs(set) do
					if not ack[m] then
						acked[slot] = nil -- something new is affordable: the badge lights again
						break
					end
				end
			end
		end
	end
	Alerts.set(key, next(set) ~= nil)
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

-- M5 G9 / G10-G12: today's daily is unclaimed (stays until claimed), or the group reward is unclaimed / the invitee gift waits and the
-- Rewards screen was never opened this session
local function rewardsCondition()
	local rule = Config.Alerts.REWARDS or {}
	local on = (rule.daily and rw.daily) or (rule.playtime and rw.playtime) or ((rule.groupUntilOpened and rw.group or rule.invite and rw.welcome) and not rw.opened)
	Alerts.set("rewardsReady", on == true)
end

function Alerts.onRewardsState(p)
	if typeof(p) ~= "table" then
		return
	end
	rw.daily = typeof(p.daily) == "table" and p.daily.claimable == true
	-- REL-RWD-2: only what the screen lets the player claim now (the server's `claimable`: card on for this environment, not taken, tutorial
	-- over). It read `rewarded ~= true` before, so a card that is switched off (the group card on Live) or held back (tutorial) lit the badge.
	rw.group = typeof(p.group) == "table" and p.group.claimable == true
	rw.welcome = typeof(p.invite) == "table" and p.invite.claimable == true
	rewardsCondition()
end

-- PTR-3 (requirements/playtime-rewards.md 2.4): the playtime gifts. Lit only on the server's word: the feature on for this player, tutorial over
-- (`held` false) and `claimable` > 0 (a gift unlocked and unclaimed). A State that is not a table, says off, or never arrives leaves it dark.
function Alerts.onPlaytimeState(p)
	if typeof(p) ~= "table" then
		return
	end
	rw.playtime = p.enabled == true and p.held ~= true and (tonumber(p.claimable) or 0) > 0
	rewardsCondition()
end

function Alerts.onTutorialState(p)
	if typeof(p) ~= "table" then
		return
	end
	tutorialActive = p.done ~= true -- REL-RWD-2: step 0 (a fresh player before the first step) is still the tutorial; it was `step > 0`
	Alerts.apply()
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
	elseif slot == "rewards" then
		rw.opened = true
		rewardsCondition()
	end
	if r and r.clearOnOpen and r.condition and cond[r.condition] then
		acked[slot] = true
		ackSets[slot] = table.clone(members[r.condition] or {})
	end
	Alerts.apply()
end

function Alerts.reset()
	cond, acked, openedOnce, members, ackSets = {}, {}, {}, {}, {}
	pets = { baseline = false, owned = {}, viewed = {} }
	shop = { starterUnseen = false, seen = false }
	rw = { daily = false, group = false, welcome = false, playtime = false, opened = false }
	tutorialActive = false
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
	for _, e in ipairs({ { "Shop", "State", Alerts.onShopState }, { "Pets", "State", Alerts.onPetsState }, { "Rewards", "State", Alerts.onRewardsState }, { "PlaytimeRewards", "State", Alerts.onPlaytimeState }, { "Tutorial", "State", Alerts.onTutorialState } }) do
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
