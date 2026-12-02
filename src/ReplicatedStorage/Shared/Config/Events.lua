--!strict
-- Config.Events: one-server events (F10; requirements/m3-feedback-design.md section 6, numbers verbatim). Contract:
-- m3-feedback-contract.md (M3-FC-1). Values owned by M4-F10-1 (Systems/Events). Tests override at runtime.
local Events = {}

-- 6.1 Titan (the ultra-rare boss; M3-R4: an event variant of a modelled boss, variant = "titan").
Events.TITAN = {
	ROLL_EVERY_S = 60, -- the server rolls once a minute ...
	ROLL_CHANCE = 1 / 15, -- ... 1 in 15 ...
	MIN_GAP_S = 15 * 60, -- ... once 15 minutes have passed since the last Titan (or the server start)
	SURE_AT_S = 40 * 60, -- at 40 minutes it spawns for sure
	MAX_AT_ONCE = 1,
	-- zone Z = the highest home zone in any present player's zonesBeaten (1 if none); creature z<Z>_t4/_t5/_t6:
	TIER_ODDS = { [4] = 60, [5] = 30, [6] = 10 }, -- percent
	LIFE_S = 5 * 60, -- roams Z's room as a sixth roamer for 5 minutes
	POWER_MULT = 2, -- health = Config.Fight.HEALTH_PER_POWER x (creature Power x 2); band and zones from r as usual
	INCOME_MULT = 5, -- when placed (saved on the boss as variant = "titan")
	SCALE = 1.3, -- 1.3x the creature's size
	SOON_S = 30, -- titanSoon 30 s before it spawns
	LEAVING_S = 30, -- titanLeaving 30 s before it leaves
	NAMED_WINS = 3, -- the first three wins are named (titanBeaten), then titanMore {count}
	MORE_BATCH_S = 8, -- TEAM CALL M4-F10-1-3: wins after the named three are gathered for 8 s (two banners) into one titanMore
	-- the schedule clock starts at the first player's arrival (TEAM CALL M4-F10-1-1); at endsAt new fights are refused
	-- 'closed', running ones finish (Systems/Events header)
	-- walk and pause (D 2.1): Config.Zones.ROAM.SPEED.titan / PAUSE.titan
}

-- 6.2 Rare Rush.
Events.RUSH = {
	-- TEAM CALL (orchestrator, 2026-11-29, W5 list (1); Q-M5-10, friction F11): a server's FIRST Rare Rush starts this long after
	-- the first player's arrival (no jitter), so a 15-20 minute first session sees one; then EVERY_S +/- JITTER_S start to start
	FIRST_S = 5 * 60,
	EVERY_S = 20 * 60, -- every 20 minutes ...
	JITTER_S = 5 * 60, -- ... +/- 5, random
	LIFE_S = 3 * 60, -- for 3 minutes, in one random zone at least one present player has beaten a boss in
	HIGHER_MIX_MULT = 5, -- that zone's higher-zone ZONE_MIX weights x5 (own zone pays for it)
	TOP_TIER_MULT = 3, -- its ROLL_ODDS Legendary and Mythic x3 (Common pays)
	TOP_TIERS = { 5, 6 },
	-- M5 (m5-design 2.3, m5-economy.md section 9): the rushed zone runs ROLLING rolling roamers while the rush lasts (two
	-- extra spawn at its start; at its end the extras finish their life and are not replaced), turning over every
	-- STAGGER_S (M4's rate: about 16 rolls in the 3 minutes). Systems/Roam (M5-Z-2) reads both.
	ROLLING = 4,
	STAGGER_S = 15,
}

-- The announcement banner (D 6): one at a time, queued, 4 s each, top centre, never over the fight health bar.
Events.BANNER_S = 4
Events.BANNER_QUEUE_MAX = 6
-- EVT-UI-1 (the manager, 2026-12-01): an event's own arrival is a BRIEF compact banner (NOTIFY_S), then a small timer chip at the side for the
-- rest of the event; the chip turns to the warning colour and pulses for its last CHIP_WARN_S seconds. A tap on the chip shows the banner again.
-- Notices (soon, leaving, over, beaten) keep BANNER_S. Display only: no event rule reads these.
Events.NOTIFY_S = 3
Events.CHIP_WARN_S = 10

-- 6.3 Cross-server (M5, MessagingService): declared, not built.
Events.GLOBAL = {
	BEATEN_MIN_ZONE = 5, -- a zone 5 or 6 Mythic Titan beaten anywhere
	BEATEN_TIER = 6,
	SHOW_EVERY_S = 120, -- at most one shown per server per 2 minutes
	TITAN_HOUR = { ROLL_CHANCE = 1 / 5, MIN_GAP_S = 5 * 60, WINDOWS_UTC = {} :: { any } }, -- times: the manager's
}

return Events
