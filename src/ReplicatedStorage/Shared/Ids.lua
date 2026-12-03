--!strict
-- Ids: the content the rules refer to, by id only (build plan, "Architecture requirement: the skin is
-- separate from the rules"). Every name a player sees for these ids comes from Skins/<skinId>/Names.
-- Saves store these ids, never a name.
local Ids = {}

Ids.ZONES = { 1, 2, 3, 4, 5, 6 }
-- M7 ACCEPT-7 (requirements/m7-contract.md section 2; scripter D, W2): every zone an id may NAME (the parsers and the save accept
-- these), ahead of zone 7's content. Ids.ZONES above stays the LIVE six (every zone, spin, move and stand-in loop walks it) until
-- P2-W1's Zones.count() switch. ZONE_MAX = the highest zone the parsers accept (no literal 7 in rules: read this).
Ids.ZONES_ALL = { 1, 2, 3, 4, 5, 6, 7 }
Ids.ZONE_MAX = #Ids.ZONES_ALL
-- The tiers of a zone that have a SECOND creature "z<zone>_t<tier>b" (TEAM CALL M7-CT-2). Ids is a leaf (no require), so this mirrors
-- Config.Zones.Z7.SECOND_TIERS; studio/checks/Accept7.lua asserts they agree.
Ids.SECOND_TIERS = { [7] = { 1, 2, 3, 4 } } :: { [number]: { number } }
Ids.TIERS = { 1, 2, 3, 4, 5, 6 } -- Common .. Mythic (names in the skin)
Ids.HAZARDS = { 1, 2, 3, 4, 5, 6 } -- one per zone, at its entrance
Ids.BAGS = { 1, 2, 3, 4, 5, 6 } -- bag tiers: the look of Strength
Ids.BODY_TYPES = { 1, 2, 3, 4, 5, 6, 7 } -- structure, not skin (style guide section 9); which is which: Shared/Moves at M1

-- Creature ids: one per tier in every zone (brief, team call 1), "z<zone>_t<tier>", 36 in all.
-- z1_t1 is Chomp Frog in the brickbrawl skin. Body type per creature is content data, added with the
-- boss data at M1/M2.
-- M7 ACCEPT-7: k = 2 gives the zone's second creature of that tier ("z7_t2b"); k nil or 1 the first. No check that it exists
-- (Ids.tierCreatures / Ids.parseCreature say which do).
function Ids.creature(zone: number, tier: number, k: number?): string
	if k == 2 then
		return ("z%d_t%db"):format(zone, tier)
	end
	return ("z%d_t%d"):format(zone, tier)
end

Ids.CREATURES = {} :: { string }
for zone = 1, 6 do
	for tier = 1, 6 do
		table.insert(Ids.CREATURES, Ids.creature(zone, tier))
	end
end
-- M5-C-1 (m5-contract.md section 2; D 3, G8): the 36 a roll can give (ZONE_MIX x ROLL_ODDS, the spin, the zone card's
-- odds) are ROLLABLE; the 37th creature is the punching-bag boss "z1_t0", rarity Starter, tier 0: never rolled, zone 1's
-- second anchor only. It is appended LAST so every index of the 36 stays where it was.
Ids.ROLLABLE = table.clone(Ids.CREATURES)
Ids.STARTER_CREATURE = "z1_t0"
table.insert(Ids.CREATURES, Ids.STARTER_CREATURE)
-- M6-CT-1 (m6-contract.md section 2; m6-design.md s1, N7): the day-7 special. NOT in CREATURES (the 37 every zone, spin, move
-- and stand-in check walks) and NOT in ROLLABLE: never rolled, never fought, never in a zone pool, spin, Rare Rush, Titan or
-- the Starter Pack. ALL_CREATURES = every id a save may hold (the 37, then the specials). Its zone/tier answer and helpers
-- are in the M6 block at the end of this file.
Ids.SPECIAL = "sp_champ"
Ids.SPECIALS = { Ids.SPECIAL, "sp_giant" } -- M7 (W1 merge): the Boss Hour giant joins with its skin rows (contract 2; its Models row is a STAND-IN until the import)
-- M7.5 W2 (M75-PANDA; m7.5-contract.md section 5 "Ids"): the red panda joins Ids.SPECIALS IN THE SAME MERGE as its skin rows (Names
-- creatures.sp_scrap in both skins from M75-UI, Models.creatures.sp_scrap from M75-SETUP, Icons.portraitSpScrap). Until then it stays out
-- (the rotation then holds Champ Roo alone; the runner and the save do not need it here: Ids.isSpecial reads SAVE_SPECIALS). THE MERGE
-- UNCOMMENTS THIS ONE LINE:
table.insert(Ids.SPECIALS, "sp_scrap") -- M75-PANDA-JOIN (landed by M75-MERGE with SETUP's Models/Icons rows in both skins)
Ids.ALL_CREATURES = table.clone(Ids.CREATURES)
for _, sid in ipairs(Ids.SPECIALS) do
	table.insert(Ids.ALL_CREATURES, sid)
end

-- Product keys (brief, system 13; build plan, "During the build", step 1). The Roblox ids for these come
-- from the manager (team/manager-todo.md) and live in Config.Shop at M2; until then 0 = stand-in, no call.
Ids.PASSES = {
	"pass_auto_punch",
	"pass_perfect_auto_punch",
	"pass_auto_collect", -- requirements/auto-collect-pass.md (2026-12-01): Systems/AutoCollect, behind Config.Features AUTO_COLLECT
	"pass_2x_power",
	"pass_2x_cash",
	"pass_fast_carry",
	"pass_extra_spots",
	"pass_starter_pack",
	-- M3-F9 pets (W3 integration, the pets server's note): the four new pet passes, id 0 (stand-in, never prompted) in
	-- Config.ShopIds until the manager creates them (Q12). The shop screen's cards are its own list (Ui/Shop), not this.
	"pass_pet_brawler",
	"pass_pet_guard",
	"pass_pet_focus",
	"pass_pet_vault",
}
Ids.PRODUCTS = {
	"product_cash_small",
	"product_cash_medium",
	"product_cash_large",
	"product_cash_huge",
	"product_spin_1",
	"product_spin_3",
	"product_spin_10",
}

-- M1-01 (m1-contract.md sections C, D, G): ids the remotes and the skin key on.
Ids.BANDS = { "easy", "fair", "hard", "veryHard", "brutal", "impossible" } -- order of Config.Fight.BANDS
Ids.GRADES = { "perfect", "good", "miss" }
Ids.CONTEXTS = { "bag", "fight" }
Ids.GROUPS = { "Body", "Head", "FistL", "FistR", "Sig" } -- a boss's moving groups (MeshPart names), structure

-- M2-01 (m2-contract.md sections B, C, F, I). Keys stay the M1 snake_case ids above (the skin's Names and the
-- skin scan key on them); the contract's camelCase names are only labels for the same keys.

-- Punch.Report grades from M2 (contract B1, the manager's P3). Ids.GRADES above stays the burst grades M1 code
-- validates with; M2-06 switches Systems/Punch to REPORT_GRADES when it handles 'untimed'.
Ids.REPORT_GRADES = { "perfect", "good", "untimed", "miss" }

-- M3-02 (m3-contract.md section B; m3-release-huss-numbers.md sections 1 and 2). Release grades the SERVER judges,
-- by hussies: one (a tap, an early or late release, an over-held bar), two (the near band), three (the perfect zone,
-- PERFECT). RELEASE_HOW says which one-huss it was (picture and the funnel only; values follow the grade).
-- REPORT_GRADES and GRADES above retire with Punch.Report (M3-07 removes them once no check reads them).
Ids.RELEASE_GRADES = { "one", "two", "three" }
Ids.RELEASE_HOW = { "tap", "early", "late", "over", "zone" }
-- Why a fight heart was lost (Fight.Heart.why, M3): no press in the slot, or a one-huss release from Hard up.
Ids.HEART_WHY = { "stall", "one" }
-- M5 (D 1.2/1.7): 'hit' = an unanswered strike, the only heart loss once M5-F-1 lands; 'stall' and 'one' retire then
-- (F-1 removes them here through the gate once no check reads them).
table.insert(Ids.HEART_WHY, "hit")

-- The bought mark's source (brief systems 7, 12). Set only by Systems/BoughtMark (M2-14).
Ids.BOUGHT_SOURCES = { "spin", "pack" }

-- Pad kinds per zone (brief system 5): one fixed Common pad, three rolling pads.
Ids.PAD_KINDS = { "fixed", "roll" }

-- The 12 funnel events, in the brief's order ("The first session"; contract F). Names are fixed by the brief.
Ids.FUNNEL = {
	"Joined",
	"FirstBagPunch",
	"FirstPerfectLanded",
	"ReachedFirstBossPower",
	"FirstFightStarted",
	"FirstBossBeaten",
	"FirstBossPlaced",
	"FirstCashCollected",
	"FirstBossUpgraded",
	"StarterPackShown",
	"FirstStrengthBought",
	"Zone2BossPlaced",
}

-- Profile.Notice kinds (toasts the server decides; text in Skins/<id>/Names, added by the screens' tasks).
Ids.NOTICES = {
	"notSaving", -- the profile failed to load: a temp profile, nothing is saved (M2-09)
	"saveFailed", -- a save failed and will retry (M2-09)
	"spotsFull", -- carrying into a full base (M2-11)
	"spotsFullOffer", -- crate take-out with every spot full, no alert, pass not owned: the gold Extra Spots line (M2-11)
	"crateDelivered", -- a boss went to the crate (M2-14, M2-18)
	"rebirthNotReady", -- (M2-14)
	"quoteStale", -- cash pack prices refreshed (M2-18)
	"promptBusy", -- no purchase prompt right now (fight, carry, another prompt) (M2-18)
}

-- All 14 shop keys; groups the shop rules refer to.
Ids.SHOP_KEYS = {} :: { string }
for _, k in ipairs(Ids.PASSES) do
	table.insert(Ids.SHOP_KEYS, k)
end
for _, k in ipairs(Ids.PRODUCTS) do
	table.insert(Ids.SHOP_KEYS, k)
end
Ids.CASH_PACKS = { "product_cash_small", "product_cash_medium", "product_cash_large", "product_cash_huge" }
Ids.SPIN_PRODUCTS = { "product_spin_1", "product_spin_3", "product_spin_10" }

function Ids.isPass(key: any): boolean
	return typeof(key) == "string" and table.find(Ids.PASSES, key) ~= nil
end
function Ids.isProduct(key: any): boolean
	return typeof(key) == "string" and table.find(Ids.PRODUCTS, key) ~= nil
end

-- M3-FC-1 (requirements/m3-feedback-contract.md section 2; numbers m3-feedback-design.md, "D"). Ids only; every name
-- a player sees is in Skins/<id>/Names (upgrades, pets, events, rarity words).

-- Rarity (F1, D 1.4): a creature's rarity IS its tier (Ids.TIERS); these keys name the six for rules and the skin
-- (Names.tiers keeps the words by tier number). RARITY[t] is tier t's key.
Ids.RARITY = { "common", "uncommon", "rare", "epic", "legendary", "mythic" }

-- Cash upgrade tracks (F6/F7, D 3.1), in the Upgrades panel's order. strength and speed are the M2 tracks (saved as
-- strengthLevel / speedLevel, bought through Bag.BuyStrength / Bag.BuySpeed, unchanged); the seven new tracks are
-- saved in profile.upgrades and bought through Upgrades.Buy (Systems/Training).
Ids.UPGRADE_TRACKS = { "strength", "speed", "walk", "carry", "focus", "hearts", "mult", "cash", "vault" }
Ids.UPGRADE_TRACKS_NEW = { "walk", "carry", "focus", "hearts", "mult", "cash", "vault" }

-- Pets (F9, D 5.2): every pet is a game pass (Config.Pets.PASS[petId]); three are the M2 passes renamed in the game.
Ids.PETS = { "pet_power", "pet_cash", "pet_zoom", "pet_brawler", "pet_guard", "pet_focus", "pet_vault" }
-- The four new pet passes (stand-in id 0 in Config.ShopIds until the manager creates them, Q12); also in Ids.PASSES.
Ids.PET_PASSES_NEW = { "pass_pet_brawler", "pass_pet_guard", "pass_pet_focus", "pass_pet_vault" }

-- Events (F10, D 6): kinds, and the announcement keys (text in Names.events, slots filled by the client).
Ids.EVENTS = { "titan", "rush" }
Ids.EVENT_ANNOUNCES = {
	"titanSoon", "titanHere", "titanBeaten", "titanMore", "titanLeaving", "titanGone", "rushStart", "rushEnd",
	"titanBeatenGlobal", -- M5 (cross-server); declared so the skin row and the banner exist once
}
-- A boss variant (saved on the boss as `variant`; nil = an ordinary boss). M3-R4: an event variant of a modelled boss.
Ids.VARIANTS = { "titan" }

-- Roamers (F5, D 2.3): per zone one anchor + Config.Zones.ROAM.ROLLING rolling roamers, "z<zone>_anchor",
-- "z<zone>_roam<k>"; a Titan is "z<zone>_titan". These replace the pad ids "z<zone>_fixed" / "z<zone>_roll<k>".
function Ids.roamer(zone: number, kind: string, k: number?): string
	if kind == "anchor" then
		if k and k >= 2 and k <= 9 then
			-- M5: k 2 = the second anchor (zone 1's bag boss); REL-BOSS-1: k 3..9 = a tutorial spare (Systems/Roam.spawnSpare)
			return ("z%d_anchor%d"):format(zone, k)
		end
		return ("z%d_anchor"):format(zone)
	elseif kind == "titan" then
		return ("z%d_titan"):format(zone)
	elseif kind == "giant" then
		return ("z%d_giant"):format(zone) -- M7 (contract 2): only z1_giant parses
	end
	return ("z%d_roam%d"):format(zone, k or 1)
end
-- "z2_roam3" -> 2, "roam", 3; "z1_anchor" -> 1, "anchor", nil; nil for anything else (validates a client roamerId).
-- M7 ACCEPT-7: zones 1..Ids.ZONE_MAX (7). Accepting the FORM is harmless: a client's id still has to be a live roamer (Roam.get), and no
-- zone 7 roamer exists while ZONE7 is off, so "z7_roam1" is refused exactly as "z1_roam9" is ('bad').
function Ids.parseRoamer(id: any): (number?, string?, number?)
	if typeof(id) ~= "string" or #id > 10 then
		return nil, nil, nil
	end
	local z = tonumber(string.match(id, "^z(%d)_anchor$") or "")
	if z and z >= 1 and z <= Ids.ZONE_MAX then
		return z, "anchor", nil
	end
	-- M5 (D 2.3): a zone's second anchor "z<z>_anchor2" (zone 1: the punching-bag boss, Config.Zones.M5.ANCHORS)
	-- REL-BOSS-1: "z<z>_anchor3".."z<z>_anchor9" = a tutorial spare of that zone's bag boss (Systems/Roam.spawnSpare)
	local za, ka = string.match(id, "^z(%d)_anchor(%d)$")
	z = tonumber(za)
	local kk = tonumber(ka)
	if z and kk and z >= 1 and z <= Ids.ZONE_MAX and kk >= 2 and kk <= 9 then
		return z, "anchor", kk
	end
	z = tonumber(string.match(id, "^z(%d)_titan$") or "")
	if z and z >= 1 and z <= Ids.ZONE_MAX then
		return z, "titan", nil
	end
	-- M7 (contract 2, scripter A W1): the giant of the Boss Hours roams zone 1 only; any other z<n>_giant is nil
	if id == "z1_giant" then
		return 1, "giant", nil
	end
	local zs, ks = string.match(id, "^z(%d)_roam(%d)$")
	local zn, kn = tonumber(zs), tonumber(ks)
	if zn and kn and zn >= 1 and zn <= Ids.ZONE_MAX and kn >= 1 and kn <= 9 then
		return zn, "roam", kn
	end
	return nil, nil, nil
end

-- Boosts keys (Systems/Boosts; Config.Boosts.KEYS has each one's base, bounds and the one place that reads it).
Ids.BOOST_KEYS = { "power", "damage", "zone", "hearts", "income", "walk", "carryShare", "padCap" }

-- "z3_t5" -> 3, 5; nil, nil for anything else (validates a creature id from any source).
-- M7 ACCEPT-7: zones 1..Ids.ZONE_MAX (7), and a second creature "z7_t2b" -> 7, 2, 2 (the third value only for a second creature;
-- callers that take two values are unchanged). Nothing can CREATE a zone 7 id while ZONE7 is off (no roamer, roll, spin or grant).
-- M5: "z1_t0" (the punching-bag boss) -> 1, 0. Tier 0 exists for zone 1 only; a caller that indexes a 1..6 tier table
-- (tier colours, speeds, sounds) must handle it (m5-contract.md section 2 lists the call sites for M5-B-2).
function Ids.parseCreature(id: any): (number?, number?, number?)
	if typeof(id) ~= "string" or #id > 8 then
		return nil, nil
	end
	if id == Ids.STARTER_CREATURE then
		return 1, 0
	end
	-- M6-CT-1 (audit A4): the special answers zone 1, tier SPECIAL_TIER (4, Epic) so every table indexed by zone/tier or
	-- by "z<z>_t<t>" (income, Power, upgrade cost, sounds, tier colours) has a row and nothing indexes nil. Its RARITY is
	-- "special" (rarityOf), never "epic"; its income follows the owner's best zone (Income, D7-1), not zone 1.
	-- M7 (contract 2): every special a save may hold answers zone 1 and the tier it earns like (Ids.SPECIAL_TIERS, declared in the M7
	-- block below; Champ Roo stays 1, 4).
	local spTier = Ids.SPECIAL_TIERS and Ids.SPECIAL_TIERS[id]
	if spTier and Ids.SAVE_SPECIALS and table.find(Ids.SAVE_SPECIALS, id) then
		return 1, spTier
	end
	if id == Ids.SPECIAL then
		return 1, 4
	end
	local z, t = string.match(id, "^z(%d)_t(%d)$")
	local zone, tier = tonumber(z), tonumber(t)
	if zone and tier and zone >= 1 and zone <= Ids.ZONE_MAX and tier >= 1 and tier <= #Ids.TIERS then
		return zone, tier
	end
	local zb, tb = string.match(id, "^z(%d)_t(%d)b$")
	local zone2, tier2 = tonumber(zb), tonumber(tb)
	if zone2 and tier2 and Ids.isSecondTier(zone2, tier2) then
		return zone2, tier2, 2
	end
	return nil, nil
end

-- M7 ACCEPT-7: does zone z's tier t have a second creature ("z<z>_t<t>b")? Only zones and tiers in Ids.SECOND_TIERS (zone 7, tiers 1..4).
function Ids.isSecondTier(zone: any, tier: any): boolean
	local list = if typeof(zone) == "number" then Ids.SECOND_TIERS[zone] else nil
	return list ~= nil and zone >= 1 and zone <= Ids.ZONE_MAX and table.find(list, tier) ~= nil
end

-- M7 ACCEPT-7: the creature ids of a zone's tier: { first } or { first, second }.
function Ids.tierCreatures(zone: number, tier: number): { string }
	local out = { Ids.creature(zone, tier) }
	if Ids.isSecondTier(zone, tier) then
		table.insert(out, Ids.creature(zone, tier, 2))
	end
	return out
end

-- A creature's home zone (F1, D 1.3: zonesBeaten records it, never the zone it was fought in). nil for a bad id.
function Ids.homeZone(creatureId: any): number?
	local z = Ids.parseCreature(creatureId)
	return z
end

-- M5 (D 3): the starter creature is not rollable; its rarity key is "starter" (below common).
function Ids.isStarter(id: any): boolean
	return id == Ids.STARTER_CREATURE
end
function Ids.isRollable(id: any): boolean
	return typeof(id) == "string" and table.find(Ids.ROLLABLE, id) ~= nil
end
Ids.RARITY_STARTER = "starter"
-- The rarity key of a creature: "starter" for z1_t0, Ids.RARITY[tier] for the 36, nil for a bad id.
function Ids.rarityOf(id: any): string?
	if id == Ids.SPECIAL or (typeof(id) == "string" and Ids.SAVE_SPECIALS and table.find(Ids.SAVE_SPECIALS, id) ~= nil) then
		return "special" -- M6-CT-1: Ids.RARITY_SPECIAL (declared in the M6 block below)
	end
	local _, tier = Ids.parseCreature(id)
	if tier == 0 then
		return Ids.RARITY_STARTER
	end
	return if tier then Ids.RARITY[tier] else nil
end

-- ================================================================================================================
-- M5-C-1 (requirements/m5-contract.md section 2; numbers m5-design.md "D"). Ids only; words are in Names.
-- ================================================================================================================

-- Fight-back (D 1.2, 1.7): Fight.Attack states, and the mode switch (Config.Fight.ATTACK.MODE; D 1.8).
Ids.ATTACK_STATES = { "windup", "countered", "hit", "moved" }
Ids.ATTACK_MODES = { "counter", "dodge" }

-- Timed boosts (D 4.1, 5.2, 5.3, 8): keys of profile.boosts and Config.Boosts.TIMED.
Ids.TIMED_BOOSTS = { "power2x", "income2x" }

-- Rewards (D 4, 5). Daily card kinds (Config.Rewards.DAILY[i].kind); the reward sources (Rewards.Result.action and
-- the Rewards funnel / economy names map to these).
Ids.DAILY_KINDS = { "cash", "boost", "boss", "special" } -- M6-CT-1: 'special' = Ids.SPECIAL to the crate + cash (Config.Rewards.DAY7)
Ids.REWARD_ACTIONS = { "daily", "group", "inviteWelcome", "inviteCredit", "tutorial" }
-- What the client reports about Roblox's own prompts (analytics only; never grants anything).
Ids.GROUP_PROMPT_STAGES = { "cardShown", "promptShown", "result" }
Ids.GROUP_PROMPT_STATUS = { "Joined", "AlreadyMember", "JoinRequestPending", "None", "error" }
Ids.INVITE_STAGES = { "pressed", "promptShown", "unavailable", "closed", "error" }

-- Tutorial (D 8): the 14 steps in order (T1..T14); Config.Tutorial.STEPS[i].id is TUTORIAL_STEPS[i].
Ids.TUTORIAL_STEPS = {
	"walkToBag", "firstHuss", "holdRelease", "powerGoal", "goToBoss", "counter", "win",
	"carryHome", "place", "collect", "bossUpgrade", "upgradesScreen", "petsRebirth", "done",
}

-- Alerts (D 6, G9): the HUD tiles that can carry the "!" and why (Config/Alerts rules key on these; Settings never).
Ids.ALERT_SLOTS = { "shop", "upgrades", "pets", "rebirth", "rewards", "settings" }
Ids.ALERT_REASONS = {
	shop = { "spinTicket", "newItem" },
	upgrades = { "newAffordable" },
	pets = { "newPet", "neverChosen" },
	rebirth = { "eligible" },
	rewards = { "dailyReady", "groupUnclaimed" },
	settings = {},
}

function Ids.isPet(key: any): boolean
	return typeof(key) == "string" and table.find(Ids.PETS, key) ~= nil
end

-- ================================================================================================================
-- M6-CT-1 (requirements/m6-contract.md section 2; numbers m6-design.md, GD-1). Ids only; words are in Names.
-- ================================================================================================================

-- The day-7 special (Ids.SPECIAL above). Rarity key 'special' (chip word Names.rarity.special, colour Tokens.colors.rarity.special).
Ids.RARITY_SPECIAL = "special"
Ids.SPECIAL_TIER = 4 -- the tier parseCreature answers: its tables read the Epic row (D: "earns like an Epic of your best zone")
-- M7 (TEAM CALL M7-A-1, scripter A W1): any special a SAVE may hold (Ids.SAVE_SPECIALS, declared below) is a special to every rule
-- (income like its tier of the best zone, kept through rebirth, the precious sale, the level cap), so a giant granted while its skin
-- rows are still on the way is never treated as a plain creature. Ids.SPECIALS (what skins and creature loops walk) is unchanged
-- until the id's skin rows land (contract 2).
function Ids.isSpecial(id: any): boolean
	return typeof(id) == "string" and (table.find(Ids.SPECIALS, id) ~= nil or (Ids.SAVE_SPECIALS ~= nil and table.find(Ids.SAVE_SPECIALS, id) ~= nil))
end
-- Any id a save may hold (the 37 and the specials). Schema.validate keeps using parseCreature, which answers for all of them.
function Ids.isOwnable(id: any): boolean
	return typeof(id) == "string" and table.find(Ids.ALL_CREATURES, id) ~= nil
end

-- The Skin.Icons key of a creature's portrait. "portraitZ<z>T<t>" for the 37 (as Ui/BossPanel, Ui/Rewards and Ui/ScreenFun build
-- it today); the special has its own key (its parse answer z1/t4 would show Headbutt Ram's). nil for a bad id. UI-1 moves the
-- callers onto this (m6-contract.md section 6); an id 0 under the key = no picture yet = the reveal fallback (never an empty frame).
Ids.PORTRAIT_SPECIAL = { sp_champ = "portraitSpChamp", sp_giant = "portraitSpGiant", sp_scrap = "portraitSpScrap" } :: { [string]: string } -- M7: sp_giant (contract 2); M7.5: sp_scrap (m7.5-contract 5; its Icons row is M75-SETUP's: a missing or 0 id = the real-model / fallback picture)
function Ids.portraitKey(id: any): string?
	if typeof(id) == "string" and Ids.PORTRAIT_SPECIAL[id] then
		return Ids.PORTRAIT_SPECIAL[id]
	end
	local z, t, k = Ids.parseCreature(id)
	if not z then
		return nil
	end
	if k == 2 then
		return ("portraitZ%dT%db"):format(z :: number, t :: number) -- M7 ACCEPT-7: a second creature has its own portrait, never the first's
	end
	return ("portraitZ%dT%d"):format(z :: number, t :: number)
end

-- M7-R0 (save v6, team/verification/m7-r0-save-v6.md; TEAM CALL M7-R0-2): every special id a SAVE may hold, declared ahead of its
-- content so the save layer (Data/Schema) accepts it from release day: Champ Roo, the giant (M7 part one) and the red panda (M7 part
-- two; the string is the roadmap's placeholder, renamable until part two ships because nothing can hold it before then). This list
-- is the save layer's only: Ids.SPECIALS above stays the specials that exist in the game (rolls, skins, Income and Rebirth read
-- that one), and M7 adds each id there when its creature ships. An id in neither list is refused by the save.
Ids.SAVE_SPECIALS = { "sp_champ", "sp_giant", "sp_scrap" }

-- Hit weight (m6-design.md s2): 1 (light) .. 4 (a Mythic or a Titan). Shared/Weights computes it; Config.Feel.HIT_WEIGHT.ROWS[w].
Ids.HIT_WEIGHTS = { 1, 2, 3, 4 }
-- Music areas (m6-sound-map.md s5, Config.Audio.AREA): the hub (zone 0) and the lane (any zone >= 1).
Ids.MUSIC_AREAS = { "hub", "lane" }

-- Creature batch A (m6-creatures-a.md s0.5, s0.8; TEAM CALLs M6-CA1-3/4): the moving groups the 30 add beyond Ids.GROUPS (the six's
-- five; CheckSkin's stub boss keeps exactly those). LegL/LegR: bipeds and chargers (hips; a charger's front legs are FistL/FistR);
-- WingL/WingR: the flyer (Bumble Brute). Shared/Moves.GROUPS already lists LegL/LegR; MO-1 adds the wings there. Structure, not skin.
-- M6-G2 (m6-creatures-b.md s0.9 / s12): Legs (the floater's tentacle skirt), FistL2 / FistR2 (Tidal Kraken's lower arms), as Moves.GROUPS.
Ids.GROUPS_M6 = { "LegL", "LegR", "WingL", "WingR", "Legs", "FistL2", "FistR2" }
-- Batch A ids (zones 1 and 2 minus the two built bosses), in m6-creatures-a.md s0.10's build order; CR-S1 turns each Models row real.
Ids.BATCH_A = { "z1_t6", "z1_t4", "z2_t3", "z1_t2", "z2_t1", "z1_t3", "z1_t5", "z2_t4", "z2_t5", "z2_t6" }

-- ================================================================================================================
-- M7 (requirements/m7-contract.md section 2; scripter A, W1). Ids only; words are in Names.
-- ================================================================================================================
-- The tier each special earns like, and what parseCreature answers (zone 1, that tier). Champ Roo 4 (Epic), the giant 4 (Epic,
-- Q-M7-GD-1 default), the red panda 3 (Rare, part two).
Ids.SPECIAL_TIERS = { sp_champ = 4, sp_giant = 4, sp_scrap = 3 } :: { [string]: number }
Ids.GIANT = "sp_giant" -- the giant of the Boss Hours (Config.Giant.CREATURE)
Ids.GIANT_ROAMER = "z1_giant" -- its roamer (Config.Giant.ROAMER)
-- Event kinds (analytics EventJoined kind) and the announcement keys of M7 part one.
table.insert(Ids.EVENTS, "giant")
table.insert(Ids.EVENTS, "titanHour")
table.insert(Ids.EVENTS, "rushWeekend")
for _, k in ipairs({ "giantSoon", "giantHere", "giantLeaving", "giantGone", "titanHourStart", "rushWeekendStart", "meterFull" }) do
	table.insert(Ids.EVENT_ANNOUNCES, k)
end
-- Fight.Start refusals the giant adds (Fight.State refused reason), in the order the server checks them, before every other one.
Ids.GIANT_REFUSALS = { "tutorial", "closed", "wonThisHour" }
-- What a giant win gave (Fight.State giant reveal; Systems/Giant): first = it went to the crate; star = one more star; back = a sold
-- giant came back with its stars; boost = 2x Power for 10 minutes.
Ids.GIANT_REWARDS = { "first", "star", "back", "boost" }
-- M7 W2 (scripter D; m7-spec 2.1, flag DAY7_ROTATION): what a day-7 claim gives (Rewards.Quote cards[7].give, Rewards.Result.give):
-- new = this week's special to the crate; star = one more star on it (owned, on the plot or in the crate); back = a sold one back to
-- the crate with its stars; full = it has four stars: an Epic of the best zone to the crate (card kind 'boss').
Ids.DAY7_GIVES = { "new", "star", "back", "full" }
-- M7 W2 (contract section 2, the W2 owner of Ids): the UNDERDOG callout (Systems/Underdog, scripter C; flag UNDERDOG) and the
-- "ZONE n READY" notice (Systems/ZoneGoals, scripter C; flag ZONE_GOALS). Words in Names.events.underdog / Names.ui.notices.zoneReady.
table.insert(Ids.EVENT_ANNOUNCES, "underdog")
table.insert(Ids.NOTICES, "zoneReady")

-- ================================================================================================================
-- M7 ACCEPT-7 (requirements/m7-contract.md section 2; scripter D, W2). The lists of zone 7. INERT while ZONE7 is off: Ids.ZONES,
-- Ids.CREATURES and Ids.ROLLABLE above are unchanged (every zone, spin, move and stand-in loop walks them); these are read only by
-- the save checks today and by P2-W1's Zones.count() switch.
-- ================================================================================================================
-- Zone 7's ten creatures: z7_t1 .. z7_t6 (z7_t1 is its anchor), then the four second creatures z7_t1b .. z7_t4b.
Ids.CREATURES_Z7 = {} :: { string }
for tier = 1, #Ids.TIERS do
	table.insert(Ids.CREATURES_Z7, Ids.creature(7, tier))
end
for _, tier in ipairs(Ids.SECOND_TIERS[7]) do
	table.insert(Ids.CREATURES_Z7, Ids.creature(7, tier, 2))
end
-- The ids a roll can give with zoneCount live zones: ROLLABLE (the 36) for 6 or fewer; + the ten of zone 7 at 7.
-- M7.5 (M75-CT): callers pass Config.Zones.count() (the switch, m7.5-contract.md section 1); Ids stays a leaf and never reads the flag.
function Ids.rollable(zoneCount: number?): { string }
	if typeof(zoneCount) == "number" and zoneCount >= Ids.ZONE_MAX then
		local out = table.clone(Ids.ROLLABLE)
		for _, id in ipairs(Ids.CREATURES_Z7) do
			table.insert(out, id)
		end
		return out
	end
	return Ids.ROLLABLE
end

return Ids
