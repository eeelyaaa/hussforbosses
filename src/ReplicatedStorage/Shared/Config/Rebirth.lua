--!strict
-- Config.Rebirth: the rebirth table and the reset / kept lists (brief system 12; m2-contract.md C "Rebirth.*", D
-- "[M2-02 M2] Rebirth, every key"). Owned by M2-14. Tests override at runtime; never edit this file for a test.
local Rebirth = {}

-- Power needed for rebirth n (index n = the rebirth about to be taken). 10 rebirths in version 1 (TEAM CALL).
-- PACE-2 (the manager, 2026-12-01, final: "ok, let's change it to 1 million for first rebirth. then make it progressively harder
-- with further rebirts."): was 10M, 16M, 25M, 40M, 65M, 100M, 160M, 250M, 400M, 650M. Each step is set so the paper model's
-- played time per rebirth rises; REQUIRED[4..10] raised with the new upgrade levels (more-levels-and-walk-speed.md B.4): 46, 53,
-- 56, 60, 67, 73, 84, 94, 114, 144 min (decisions.md PACE-2). Read live by rebirth count; never stored in the save.
-- History of REQUIRED[1]: 10M (brief) -> 1M (PACE-2, 2026-12-01) -> 2M (the manager, 2026-12-02: "let's change it back to make it 2
-- million for rebirth 1, and progressively harder after that"; M75-REBIRTH-2M, rebirths 2 to 10 unchanged, TEAM CALL M75-RB-1).
-- Paper model (M75-ECON bot, 21 seeds): first rebirth about 42 min (was 35-36 at 1M); each later step still longer (49-57, 63-69 min).
Rebirth.REQUIRED = { 2e6, 20e6, 100e6, 350e6, 900e6, 2e9, 4e9, 7.5e9, 13e9, 22e9 }
Rebirth.MAX = 10

-- Reward per rebirth: bag Power x(1 + rebirths), boss income x(1 + 0.5 x rebirths) (brief 12). The screens read the
-- steps; Systems/Bag and Systems/Income read the functions.
Rebirth.BAG_MULT_STEP = 1
Rebirth.INCOME_STEP = 0.5
function Rebirth.POWER_MULT(rebirths: number): number
	return 1 + Rebirth.BAG_MULT_STEP * rebirths
end
function Rebirth.INCOME_MULT(rebirths: number): number
	return 1 + Rebirth.INCOME_STEP * rebirths
end

-- Rebirth.Request: at most one accepted rebirth per player per this many seconds (contract C).
Rebirth.COOLDOWN_S = 5

-- Every key of the saved record, once, as reset or kept ([M2-02 M2]; studio/checks/Rebirth.lua asserts that the two
-- lists together name every schema key exactly once).
--   power 0; cash = min(cash, boughtCash); strengthLevel 1; speedLevel 1; bosses and crate: only the player's own
--   bought bosses stay (bought.buyer == userId), re-placed lowest spot first at their level with padCash 0 and
--   padStamp now, the rest of them to the crate.
-- v3 (M3-FC-2): "upgrades" resets to all 1 (Schema.REBIRTH_RESET, applied by Systems/Training with its claim);
-- "petsShown" is kept (pets are passes), and "petsChosen" with it (M5 P1).
Rebirth.RESET = { "power", "cash", "strengthLevel", "speedLevel", "bosses", "crate", "upgrades" }
-- rebirths goes up by one; nextUid is never reset (uids stay unique for ever); purchases and starterPackGiven are
-- kept so nothing is granted twice.
Rebirth.KEPT = {
	"version", "rebirths", "boughtCash", "zonesBeaten", "spinTickets", "starterPackGiven",
	"purchases", "nextUid", "leftAt", "flags", "settings", "lock", "petsShown", "petsChosen",
	-- v4 (M5-C-1, m5-contract.md section 0): every M5 key is kept (D 4.2: daily and boosts kept through rebirth; the
	-- once-flags and the tutorial must never come back; zonesSeen like zonesBeaten)
	"daily", "boosts", "groupRewarded", "referredBy", "referralWelcomed", "referralDone", "invites",
	"tutorialStep", "tutorialDone", "welcomePadCash", "zonesSeen",
	-- v6 (M7-R0, roadmap section 4: every new field is kept): what the player owns of specials and events, the offer caps,
	-- and the silent history (powerBest is the highest Power EVER, so a rebirth's reset of power never lowers it)
	"specials", "events", "offers", "powerBest", "book", "stats",
	-- v7 (PTR-1): a rebirth never resets today's playtime clock or the gifts claimed today
	"playtime",
}

return Rebirth
