--!strict
-- Ids: the content the rules refer to, by id only (build plan, "Architecture requirement: the skin is
-- separate from the rules"). Every name a player sees for these ids comes from Skins/<skinId>/Names.
-- Saves store these ids, never a name.
local Ids = {}

Ids.ZONES = { 1, 2, 3, 4, 5, 6 }
Ids.TIERS = { 1, 2, 3, 4, 5, 6 } -- Common .. Mythic (names in the skin)
Ids.HAZARDS = { 1, 2, 3, 4, 5, 6 } -- one per zone, at its entrance
Ids.BAGS = { 1, 2, 3, 4, 5, 6 } -- bag tiers: the look of Strength
Ids.BODY_TYPES = { 1, 2, 3, 4, 5, 6, 7 } -- structure, not skin (style guide section 9); which is which: Shared/Moves at M1

-- Creature ids: one per tier in every zone (brief, team call 1), "z<zone>_t<tier>", 36 in all.
-- z1_t1 is Chomp Frog in the brickbrawl skin. Body type per creature is content data, added with the
-- boss data at M1/M2.
function Ids.creature(zone: number, tier: number): string
	return ("z%d_t%d"):format(zone, tier)
end

Ids.CREATURES = {} :: { string }
for zone = 1, 6 do
	for tier = 1, 6 do
		table.insert(Ids.CREATURES, Ids.creature(zone, tier))
	end
end

-- Product keys (brief, system 13; build plan, "During the build", step 1). The Roblox ids for these come
-- from the manager (team/manager-todo.md) and live in Config.Shop at M2; until then 0 = stand-in, no call.
Ids.PASSES = {
	"pass_auto_punch",
	"pass_perfect_auto_punch",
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
		return ("z%d_anchor"):format(zone)
	elseif kind == "titan" then
		return ("z%d_titan"):format(zone)
	end
	return ("z%d_roam%d"):format(zone, k or 1)
end
-- "z2_roam3" -> 2, "roam", 3; "z1_anchor" -> 1, "anchor", nil; nil for anything else (validates a client roamerId).
function Ids.parseRoamer(id: any): (number?, string?, number?)
	if typeof(id) ~= "string" or #id > 10 then
		return nil, nil, nil
	end
	local z = tonumber(string.match(id, "^z(%d)_anchor$") or "")
	if z and z >= 1 and z <= 6 then
		return z, "anchor", nil
	end
	z = tonumber(string.match(id, "^z(%d)_titan$") or "")
	if z and z >= 1 and z <= 6 then
		return z, "titan", nil
	end
	local zs, ks = string.match(id, "^z(%d)_roam(%d)$")
	local zn, kn = tonumber(zs), tonumber(ks)
	if zn and kn and zn >= 1 and zn <= 6 and kn >= 1 and kn <= 9 then
		return zn, "roam", kn
	end
	return nil, nil, nil
end

-- Boosts keys (Systems/Boosts; Config.Boosts.KEYS has each one's base, bounds and the one place that reads it).
Ids.BOOST_KEYS = { "power", "damage", "zone", "hearts", "income", "walk", "carryShare", "padCap" }

-- "z3_t5" -> 3, 5; nil, nil for anything else (validates a creature id from any source).
function Ids.parseCreature(id: any): (number?, number?)
	if typeof(id) ~= "string" or #id > 8 then
		return nil, nil
	end
	local z, t = string.match(id, "^z(%d)_t(%d)$")
	local zone, tier = tonumber(z), tonumber(t)
	if zone and tier and zone >= 1 and zone <= 6 and tier >= 1 and tier <= 6 then
		return zone, tier
	end
	return nil, nil
end

-- A creature's home zone (F1, D 1.3: zonesBeaten records it, never the zone it was fought in). nil for a bad id.
function Ids.homeZone(creatureId: any): number?
	local z = Ids.parseCreature(creatureId)
	return z
end

function Ids.isPet(key: any): boolean
	return typeof(key) == "string" and table.find(Ids.PETS, key) ~= nil
end

return Ids
