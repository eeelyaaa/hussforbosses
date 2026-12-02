--!strict
-- Config.PetPrompts: the two point-of-need pet tiles (requirements/roadmap/m7-spec.md 7.2; contract requirements/m7-contract.md
-- section 3; numbers requirements/m7-numbers.md 1.6: all OK). Which pet each key offers stays Config.Pets.OFFER (one source; the
-- PetPrompts check asserts KEYS[k].pet == Pets.OFFER[k]). The SERVER decides whether a tile may show and records it in profile.offers
-- (claim "Offers"); the client only draws it. Nothing new is sold: the tile opens the pet's card in the Pets screen, and only BUY there
-- opens Roblox's prompt. The free route (freeTrack: its real next price is Upgrades.State.next[freeTrack]) is listed first by the UI.
-- R0-2 stub (tech-lead); filled by scripter C, M7 W2 (2026-12-02). Flag PET_PROMPTS. Server: Systems/Offers.
local PetPrompts = {}

PetPrompts.KEYS = {
	-- the loss toast: out of hearts (a loss with no reason: not the clock, not a run, not a leave), boss under BOSS_HEALTH_UNDER of its
	-- health, band in BANDS, at least MIN_LOSSES such losses this session; the free route is the Extra Hearts track ('hearts')
	fightLost = { pet = "pet_guard", freeTrack = "hearts", BOSS_HEALTH_UNDER = 0.4, BANDS = { "fair", "hard", "veryHard" }, MIN_LOSSES = 2 },
	-- "While you were away": the pads were full for at least OVER_CAP_S (away longer than the pad cap by 30 minutes or more); the free
	-- route is the Pad Vault track ('vault'). ATJOIN: it is shown on the join's away panel, so MIN_SESSION_S does not apply to it
	-- (TEAM CALL M7-W2C-1: the 5-minute rule would otherwise make this tile impossible; every other cap holds).
	offlineCapped = { pet = "pet_vault", freeTrack = "vault", OVER_CAP_S = 1800, ATJOIN = true },
}
PetPrompts.ORDER = { "fightLost", "offlineCapped" }
PetPrompts.PER_SESSION = 1 -- tiles in total (a session = this server visit)
PetPrompts.PER_UTC_DAY = 1 -- tiles in total (day = floor(os.time() / Config.Rewards.DAY_S), Rewards.today)
PetPrompts.SAME_TILE_DAYS = 3 -- the same key not again for 3 UTC days (profile.offers[key] = the day it was shown)
PetPrompts.NOT_FIRST_SESSION = true -- a first session = the profile had never left (leftAt 0) when this visit began
PetPrompts.NEEDS_TUTORIAL_DONE = true
PetPrompts.MIN_SESSION_S = 300 -- never in the first 5 minutes of a session (keys without ATJOIN)
PetPrompts.OPEN_WINDOW_S = 120 -- a tile's "opened" / "bought" report is accepted this long after the server offered it

-- Bonus chips (spec 7.3): display only, owners only; large the first time in a session, small after.
PetPrompts.CHIP_BIG_FIRST = true

return PetPrompts
