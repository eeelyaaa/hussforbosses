--!strict
-- Config.PetPrompts: the two point-of-need pet tiles (requirements/roadmap/m7-spec.md 7.2; contract requirements/m7-contract.md
-- section 3). Which pet each key offers stays Config.Pets.OFFER (one source; a check asserts KEYS[k].pet == Pets.OFFER[k]).
-- The SERVER decides whether a tile may show and records it in profile.offers (claim "Offers"); the client only draws it.
-- Nothing new is sold. R0-2 stub (tech-lead, 2026-12-02). Flag PET_PROMPTS. Nothing reads this module until W2.
local PetPrompts = {}

PetPrompts.KEYS = {
	-- the loss toast: out of hearts, boss under BOSS_HEALTH_UNDER of its health, band in BANDS, at least MIN_LOSSES such losses
	-- this session; the free route is the Extra Hearts track (Upgrades 'hearts'), listed first
	fightLost = { pet = "pet_guard", freeTrack = "hearts", BOSS_HEALTH_UNDER = 0.4, BANDS = { "fair", "hard", "veryHard" }, MIN_LOSSES = 2 },
	-- "While you were away": away longer than the pad cap by at least OVER_CAP_S; the free route is the Pad Vault track ('vault')
	offlineCapped = { pet = "pet_vault", freeTrack = "vault", OVER_CAP_S = 1800 },
}
PetPrompts.ORDER = { "fightLost", "offlineCapped" }
PetPrompts.PER_SESSION = 1 -- tiles in total
PetPrompts.PER_UTC_DAY = 1 -- tiles in total (day = floor(os.time() / Config.Rewards.DAY_S))
PetPrompts.SAME_TILE_DAYS = 3 -- the same key not again for 3 UTC days (profile.offers[key] = the day it was shown)
PetPrompts.NOT_FIRST_SESSION = true
PetPrompts.NEEDS_TUTORIAL_DONE = true
PetPrompts.MIN_SESSION_S = 300 -- never in the first 5 minutes of a session
PetPrompts.OPEN_WINDOW_S = 120 -- a tile's "opened" / "bought" report is accepted this long after the server offered it

-- Bonus chips (spec 7.3): display only, owners only; large the first time in a session, small after.
PetPrompts.CHIP_BIG_FIRST = true

return PetPrompts
