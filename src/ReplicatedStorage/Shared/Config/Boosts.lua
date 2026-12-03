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
	-- hearts at fight start: 3 + (hearts - 1) + 2 with pet_guard, at most 9 (LVL-1: hearts 5 + pet = 9; the overlay fits 9).
	hearts = { base = function(C) return C.Fight.HEARTS end, min = 1, max = 9, int = true, reader = "Systems/Fight start" },
	-- multiplier on every boss's income (on top of level and rebirth). cash track, pet_cash.
	income = { base = function(_) return 1 end, min = 1, reader = "Systems/Income Income.mult" },
	-- run speed, studs/s (LVL-1): 36 + run add (Training.boostAdd: 54 at level 9, 60 at level 13), x1.25 with pet_zoom: highest 75.
	walk = { base = function(C) return C.Carry.WALK end, min = 1, max = 80, reader = "Systems/Carry (spawn, after a carry)" },
	-- carry speed as a share of run speed: 0.75 + 0.05 x (carry - 1); 1.0 with pet_zoom (add 0.25, clamped).
	carryShare = { base = function(C) return C.Carry.CARRY / C.Carry.WALK end, min = 0.1, max = 1, reader = "Systems/Carry Carry.speed" },
	-- pad cap seconds: 3600 x (2 + (vault - 1)) + 14400 with pet_vault: 2 h .. 12 h (LVL-1: vault 7 = 8 h, + 4 h).
	padCap = { base = function(C) return C.Base.PAD_CAP_S end, min = 60, max = 43200, int = true,
		reader = "Systems/Income Income.capSeconds (settleOp / secondsOn / onPad, so Offline; Base.State capSeconds); M3-F6-1" },
} :: { [string]: Key }

-- M5 timed boosts (D 4.1; M5-C-1, m5-contract.md section 4). A new built-in provider "timed" in Systems/Boosts reads
-- profile.boosts = { [timedKey] = unix expiry } and gives { [key] = { mult = mult } } while os.time() < expiry. The same
-- boost twice adds its time (capped at TIMED_CAP_S from now); different boosts and pets multiply (2x Power boost x 2x
-- Power pet = 4x). Offline earnings ignore timed boosts (TIMED_OFFLINE false: Systems/Offline must not read them).
-- Granted only through Boosts.addTimed(player, timedKey, seconds) (claim "Boosts"): daily day 3 / day 5, the group
-- reward, the invite gifts, the tutorial reward (seconds in Config.Rewards / Config.Tutorial).
Boosts.TIMED = {
	power2x = { key = "power", mult = 2 }, -- bag hussies (D 4.1 day 3; group 30 min; invitee 15 min; tutorial 10 min)
	income2x = { key = "income", mult = 2 }, -- online boss income (D 4.1 day 5; inviter 15 min)
}
-- M7.5 the Stampede (M75-HZ; m7.5-contract.md 3.2; m7-numbers 2.2, TEAM CALL M75-3): provider "stampede", registered by Systems/Carry,
-- answers these parts only while the player's carry has the pack (Carry.stampede) and ZONE7 is on. Base carrier 27 -> 45; Rocket Duck
-- 45 -> 56.25; the highest (walk 75 x 1.25 = 93.75) is cut to walk.max 80 by KEYS above. carryShare is clamped to its max 1.
-- REL75 (TEAM CALL REL75-STAMP-1; the manager, 2026-12-03: "maybe it should allow for faster move speed even till maximum, at least until
-- the user passes back through the first gate and then it goes to what it was before"): zoneWalkMax = true -> while the pack is on AND the
-- carrier has not yet crossed GATE 1 into the hub (server root Z >= Zones.gateZ(1); REL75-STAMP-2, the manager 2026-12-03: "the stampede
-- should only drop the walkspeed back to what it was before after crossing gate 1. like back to the lobby area." STAMP-1 said gate 7), walk
-- is pushed to KEYS.walk.max (80; carryShare 1.0, so the carry is 80 for everyone). The first crossing (Z < gateZ(1)) spends it for that
-- carry: the rest of the Stampede is the parts
-- above (45 for a base carrier). false = today's Stampede everywhere. Decided by Systems/Carry from the server's root position only.
-- REL75-STAMP-4 (the manager, 2026-12-03: "make the stampede walkspeed 100. until gate 1."): the fast phase is zoneWalk studs a second for
-- every carrier, an override of the FINAL carry speed in Systems/Carry (Carry.speed), so KEYS.walk.max stays 80 for everything else.
-- zoneWalkMax keeps its meaning: the on / off switch of the fast phase (false = the M7.5 Stampede speed from the start).
-- REL75-STAMP-3 (the manager: "it doesn't go away after going through gate 1"): endsAtGate1 = true ends the whole Stampede at gate 1, as a
-- finished pack ends (not lost); the carrier is back to plain carry speed (walk x carryShare without the pack). false = STAMP-2 (only the
-- fast phase ends at gate 1; the pack's parts below until the stack is placed).
Boosts.STAMPEDE = { carryShare = { add = 0.25 }, walk = { mult = 1.25 }, zoneWalkMax = true, zoneWalk = 110, endsAtGate1 = true } -- REL75-STAMP-5 (the manager, 2026-12-03: "make the stampede walkspeed 110."): 100 -> 110
Boosts.TIMED_CAP_S = 7200 -- 2 hours of one boost at most
-- false = offline earnings ignore timed boosts. M5-R-1 builds it in Systems/Boosts (the income gate: pads settled at
-- 2x at the leave, the timed income part shut at the join until a 1x settle) and Boosts.get(p, key, { without = "timed" }).
Boosts.TIMED_OFFLINE = false
Boosts.END_SLACK_S = 0.1 -- a boost's end is re-checked this long after its expiry (the 3 s loop is the safety net)
Boosts.SWEEP_AFTER_LEAVE_S = 30 -- per-player boost state is dropped this long after PlayerRemoving (after the leave save)

-- The server may cache a player's values this long. 0 = no cache (TEAM CALL M3-FC-1-4): every read recomputes, so a
-- pass hook, an upgrade or a rebirth counts on the very next read even inside a check that never yields. A compute is a
-- few table reads per provider; M3-41 may raise this if it measures a cost (Boosts.refresh clears the cache at once).
Boosts.CACHE_S = 0
-- Every player's summary is recomputed and re-published this often anyway (a safety net, not the update path).
Boosts.REPUBLISH_S = 3
-- The replicated summary: one attribute per key on the Player, "Boost_<key>" = the value (read by Shared/BoostRead).
Boosts.ATTR_PREFIX = "Boost_"

return Boosts
