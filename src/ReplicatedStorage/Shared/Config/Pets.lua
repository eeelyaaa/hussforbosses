--!strict
-- Config.Pets: pets as game passes (F9; requirements/m3-feedback-design.md section 5, numbers verbatim; TEAM CALL
-- M3-FB-4). Contract: m3-feedback-contract.md (M3-FC-1). Values owned by M3-F9-4 (Systems/Pets) from W3.
--
-- Every owned pet's benefit is always on, equipped or not (D 5.3). Ownership = the pass (Systems/Passes.owns).
-- Benefits are applied by Systems/Boosts (provider "pets", reading this table), never by the system that uses them, so
-- the three M2 passes (2x Power, 2x Cash, Fast Carry) count once: Bag, Income and Carry no longer check those passes.
local Pets = {}

Pets.ORDER = { "pet_power", "pet_cash", "pet_zoom", "pet_brawler", "pet_guard", "pet_focus", "pet_vault" } -- = Ids.PETS

-- The pass that owns each pet (Ids.PASSES / Ids.PET_PASSES_NEW keys; ids in Config.ShopIds, 0 = stand-in).
Pets.PASS = {
	pet_power = "pass_2x_power", -- existing id
	pet_cash = "pass_2x_cash", -- existing id
	pet_zoom = "pass_fast_carry", -- existing id
	pet_brawler = "pass_pet_brawler", -- new, real id in Config.ShopIds since M6 (2026-11-29)
	pet_guard = "pass_pet_guard",
	pet_focus = "pass_pet_focus",
	pet_vault = "pass_pet_vault",
}

-- Benefits by Boosts key: mult (multiplied) and/or add (summed); Config.Boosts.KEYS clamps the result.
--   pet_power   2x Power from every bag huss
--   pet_cash    2x income from every boss
--   pet_zoom    run and carry 1.25x, and carry at full run speed (today's Fast Carry): carryShare +0.25 -> clamped 1.0
--   pet_brawler 1.5x fight damage (band and zones unchanged)
--   pet_guard   +2 hearts in every fight
--   pet_focus   perfect zone 1.25x wider, bag and fights
--   pet_vault   +4 h pad cap (14,400 s)
Pets.BENEFITS = {
	pet_power = { power = { mult = 2 } },
	pet_cash = { income = { mult = 2 } },
	pet_zoom = { walk = { mult = 1.25 }, carryShare = { add = 0.25 } },
	pet_brawler = { damage = { mult = 1.5 } },
	pet_guard = { hearts = { add = 2 } },
	pet_focus = { zone = { mult = 1.25 } },
	pet_vault = { padCap = { add = 14400 } },
} :: { [string]: { [string]: { mult: number?, add: number? } } }

-- Kind (shop band grouping, D 5.2) and the proposed prices (the manager sets prices, Q12; display only, never charged
-- from here: Roblox charges the pass's own price).
Pets.KIND = {
	pet_power = "speed", pet_cash = "speed", pet_zoom = "speed",
	pet_brawler = "power", pet_guard = "power", pet_focus = "power",
	pet_vault = "convenience",
}
Pets.PROPOSED_ROBUX = {
	pet_power = 349, pet_cash = 349, pet_zoom = 199, pet_brawler = 299, pet_guard = 249, pet_focus = 199, pet_vault = 149,
}

-- Following (D 5.3): up to 3 pets follow (profile.petsShown; default the three most recently bought), the rest stand
-- on the owner's plot beside the bag. Behind and to the side, 2 to 3 studs tall.
Pets.FOLLOW_MAX = 3
-- Seconds after the profile is live at which the server sends Pets.State + Pets.Followers again (M4-GATE-1: a first
-- send that reaches a client before its handler is connected is lost; the resend makes the follow state arrive anyway).
Pets.RESEND_S = { 4, 10 }
-- Look pass 2026-11-28: followers sat on the camera-to-avatar line and covered the lower-centre view. Now wide to each side
-- and level with the avatar (slots 1, 2), the third further out on the right (Config.PetsLook.THIRD_SIDE), so none is ever
-- between a camera behind the player and the avatar; they are drawn at Config.PetsLook.FOLLOW_SCALE.
Pets.FOLLOW_BEHIND = 1.0 -- studs behind the owner (slots 1 and 2)
Pets.FOLLOW_SIDE = 3.5 -- studs to the side (alternating per follower)
Pets.SIZE_MIN = 2
Pets.SIZE_MAX = 3

-- Pets.Show c2s: at most this many changes per second (also the remote's rate).
Pets.SHOW_RATE = 2

-- Offered at the point of need (D 5.5): which toast / panel shows which pet beside the free upgrade.
Pets.OFFER = { fightLost = "pet_guard", offlineCapped = "pet_vault" }

return Pets
