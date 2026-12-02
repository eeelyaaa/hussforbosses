--!strict
-- Config.Training: the cash upgrade tracks (F6/F7; requirements/m3-feedback-design.md section 3.1, numbers verbatim).
-- Contract: m3-feedback-contract.md (M3-FC-1). Values owned by M3-F6-1 (Systems/Training) from W3; tests override at
-- runtime, never by editing this file.
--
-- A track's level L starts at 1 (free); COST[i] is the price of purchase i (level i -> i + 1); max = #COST + 1.
-- strength and speed are the M2 tracks: their costs stay in Config.Bag (STRENGTH_COST / SPEED_COST) and their levels in
-- profile.strengthLevel / speedLevel; they are listed here only so the Upgrades panel reads one table (`m2 = true`).
-- The seven new tracks are saved in profile.upgrades[track] and reset at rebirth (D 3.3).
--
-- Each new track's effect goes through Systems/Boosts: BOOST names the Boosts key and per level what it adds
-- (`add`, summed) to that key (Config.Boosts.KEYS). Systems/Training registers the provider; nothing else reads levels.
local Training = {}

Training.ORDER = { "strength", "speed", "walk", "carry", "focus", "hearts", "mult", "cash", "vault" } -- = Ids.UPGRADE_TRACKS

export type Track = { max: number, COST: { number }?, m2: boolean?, boostKey: string?, perLevel: number? }

Training.TRACKS = {
	-- M2 tracks (unchanged; panel rows only).
	strength = { m2 = true, max = 30 }, -- Config.Bag.STRENGTH_MAX; Power per huss 1.35^(L-1) (Config.Bag.STRENGTH_VALUE)
	speed = { m2 = true, max = 10 }, -- Config.Bag.SPEED_MAX; HOLD_T[L] 1.05 .. 0.41 s (Config.Punch)

	-- walk: run speed 24 + 1.5 x (L-1) studs/s, 24 -> 36. 8 purchases, total 989K.
	walk = { max = 9, boostKey = "walk", perLevel = 1.5,
		COST = { 300, 900, 2700, 8100, 24000, 73000, 220000, 660000 } },
	-- carry: carry = run speed x (0.75 + 0.05 x (L-1)), 75% -> 100%. 5 purchases, total 172.5K.
	-- Hidden and not sold to a pet_zoom owner (D 5.4: "Included with [pet]").
	carry = { max = 6, boostKey = "carryShare", perLevel = 0.05,
		COST = { 500, 2000, 8000, 32000, 130000 } },
	-- focus: perfect half-width x (1 + 0.03 x (L-1)), +30%. 10 purchases, total 32.8M. Bag and fights.
	focus = { max = 11, boostKey = "zone", perLevel = 0.03,
		COST = { 2000, 5600, 16000, 44000, 120000, 340000, 960000, 2.7e6, 7.6e6, 21e6 } },
	-- hearts: 3 + (L-1) hearts in fights, 3 -> 6. 3 purchases, total 404M.
	hearts = { max = 4, boostKey = "hearts", perLevel = 1,
		COST = { 50000, 4e6, 400e6 } },
	-- mult: Strength Multiplier, Power gains x (1 + 0.05 x (L-1)), x1.00 -> x2.00. 20 purchases, total 503B.
	mult = { max = 21, boostKey = "power", perLevel = 0.05,
		COST = { 4000, 10000, 27000, 70000, 180000, 480000, 1.2e6, 3.2e6, 8.4e6, 22e6, 56e6, 150e6, 380e6, 990e6,
			2.6e9, 6.7e9, 17e9, 45e9, 120e9, 310e9 } },
	-- cash: Cash Boost, all boss income x (1 + 0.05 x (L-1)), x1.00 -> x1.50. 10 purchases, total 24.9B.
	cash = { max = 11, boostKey = "income", perLevel = 0.05,
		COST = { 10000, 50000, 250000, 1.2e6, 6.2e6, 31e6, 160e6, 780e6, 3.9e9, 20e9 } },
	-- vault: Pad Vault, pad cap 2 + (L-1) hours (online and offline), 2 h -> 6 h. 4 purchases, total 43.3M.
	vault = { max = 5, boostKey = "padCap", perLevel = 3600,
		COST = { 20000, 250000, 3e6, 40e6 } },
} :: { [string]: Track }

-- Price of the next purchase from `level` (nil at the cap or for an M2 track: those price through Config.Bag).
function Training.cost(track: string, level: number): number?
	local t = Training.TRACKS[track]
	if not t or t.m2 or not t.COST or level < 1 or level >= t.max then
		return nil
	end
	return t.COST[level]
end

-- What a new track at `level` adds to its Boosts key ((L-1) x perLevel). 0 for an M2 track or a bad level.
function Training.boostAdd(track: string, level: number): number
	local t = Training.TRACKS[track]
	if not t or t.m2 or not t.perLevel then
		return 0
	end
	return (math.max(1, level) - 1) * t.perLevel
end

-- Upgrades.Buy: at most this many accepted purchases per player per second (the remote's rate is the hard limit).
Training.BUY_RATE = 5
-- Where a purchase is accepted (TEAM CALL M3-FC-1-5): anywhere, as a HUD screen; never in a fight or while carrying
-- (the panel opens from the HUD tile and the bag sign, D 3.2).
Training.REFUSE_IN_FIGHT = true
Training.REFUSE_WHILE_CARRYING = true
-- REL-UPG-1 (the manager, 2026-12-01: "we should allow upgrading walk and carry speed while holding a boss"): these tracks are bought
-- while carrying too (the speed applies at once: Boosts.onChanged -> Carry.refreshSpeed). Every other track is still refused then.
Training.WHILE_CARRYING_OK = { walk = true, carry = true }

return Training
