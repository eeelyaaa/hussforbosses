--!strict
-- Config.Boosts: the keys Systems/Boosts aggregates (M3-FC-1; requirements/m3-feedback-contract.md section 4).
-- value(key) = clamp((base + sum of every provider's add) x product of every provider's mult, min, max).
-- base(C) reads the system's own Config at call time (C = the whole Config), so a test override of that value counts.
-- `reader` is the one place in the server that applies the key (the touch line); nothing else applies it.
local Boosts = {}

export type Key = { base: (any) -> number, min: number?, max: number?, int: boolean?, reader: string }

Boosts.KEYS = {
	-- multiplier on every bag huss (on top of Strength value and the rebirth multiplier). mult track, pet_power.
	power = { base = function(_) return 1 end, min = 1, reader = "Systems/Bag Bag.mult" },
	-- multiplier on fight damage per huss (Power itself unchanged). pet_brawler.
	damage = { base = function(_) return 1 end, min = 1, reader = "Systems/Fight Fight.applyBeat" },
	-- multiplier on the perfect (and through the fit rule the two-huss) half-width, after the rebirth factor, bag and
	-- fights. focus track, pet_focus.
	zone = { base = function(_) return 1 end, min = 1, reader = "Systems/Punch Punch.zoneFor (client: Controllers/Hold zoneFor)" },
	-- hearts at fight start: 3 + (hearts - 1) + 2 with pet_guard, at most 8 (the overlay draws up to 8).
	hearts = { base = function(C) return C.Fight.HEARTS end, min = 1, max = 8, int = true, reader = "Systems/Fight start" },
	-- multiplier on every boss's income (on top of level and rebirth). cash track, pet_cash.
	income = { base = function(_) return 1 end, min = 1, reader = "Systems/Income Income.mult" },
	-- run speed, studs/s: 24 + 1.5 x (walk - 1), x1.25 with pet_zoom. Highest 36 x 1.25 = 45.
	walk = { base = function(C) return C.Carry.WALK end, min = 1, max = 60, reader = "Systems/Carry (spawn, after a carry)" },
	-- carry speed as a share of run speed: 0.75 + 0.05 x (carry - 1); 1.0 with pet_zoom (add 0.25, clamped).
	carryShare = { base = function(C) return C.Carry.CARRY / C.Carry.WALK end, min = 0.1, max = 1, reader = "Systems/Carry Carry.speed" },
	-- pad cap seconds: 3600 x (2 + (vault - 1)) + 14400 with pet_vault: 2 h .. 10 h.
	padCap = { base = function(C) return C.Base.PAD_CAP_S end, min = 60, max = 36000, int = true,
		reader = "Systems/Income Income.capSeconds (settleOp / secondsOn / onPad, so Offline; Base.State capSeconds); M3-F6-1" },
} :: { [string]: Key }

-- The server may cache a player's values this long. 0 = no cache (TEAM CALL M3-FC-1-4): every read recomputes, so a
-- pass hook, an upgrade or a rebirth counts on the very next read even inside a check that never yields. A compute is a
-- few table reads per provider; M3-41 may raise this if it measures a cost (Boosts.refresh clears the cache at once).
Boosts.CACHE_S = 0
-- Every player's summary is recomputed and re-published this often anyway (a safety net, not the update path).
Boosts.REPUBLISH_S = 3
-- The replicated summary: one attribute per key on the Player, "Boost_<key>" = the value (read by Shared/BoostRead).
Boosts.ATTR_PREFIX = "Boost_"

return Boosts
