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
	-- M7 (R0-2 contract, requirements/m7-contract.md section 3; m7-spec 4.1): Titan Hours daily at 01:00, 11:00 and 19:00 UTC for
	-- LEN_S (the times are a proposal; the manager's audience decides). WINDOWS_UTC = seconds after UTC midnight. Inert until W1
	-- (scripter A, Systems/Events titanRule) and only while the flag CALENDAR is on. Despite the GLOBAL key, nothing is cross-server:
	-- every server computes the same window from os.time().
	TITAN_HOUR = { ROLL_CHANCE = 1 / 5, MIN_GAP_S = 5 * 60, WINDOWS_UTC = { 3600, 39600, 68400 } :: { any }, LEN_S = 3600 },
}

-- ================================================================================================================
-- M7 (R0-2 contract, requirements/m7-contract.md section 3; m7-spec 1.1 and 4.1). Inert until W1 (scripter A owns the readers).
-- ================================================================================================================

-- Boss Hours (flags BOSS_HOURS + GIANT). Hour index h = floor((now - START_UNIX) / EVERY_S); live while
-- (now - START_UNIX) % EVERY_S < LIVE_S and START_UNIX <= now < END_UNIX (END_UNIX is math.huge since M7R2-C: no end). now = the server's os.time() (+ the CalendarOffset hook).
-- M7R2-C (the manager, 2026-12-02: "boss hours should be once every 4 hours. starting at midnight tonight/tomorrow (so midnight on the
-- 3rd). and go once every four hours from there. i guess if its ready it can start at 8pm tonight the 2nd. just that's the interval i want
-- it to be."; and "M7 can just be a part of tonights update"): every 4 hours on the grid 00:00, 04:00, 08:00 ... Pacific (UTC-8), the
-- first at 20:00 Pacific on 2 Dec. No longer a dated event: there is NO end (TEAM CALL M7R2-1: END_UNIX = math.huge, so every
-- "at or after END_UNIX" test is simply never true and no end date is shown anywhere). Was START 1796479200 (2026-12-05 14:00 UTC),
-- END 1797249600 (2026-12-14 12:00 UTC), EVERY 3600 (214 hours, "ends Sunday 13 December").
Events.BOSS_HOURS = {
	START_UNIX = 1796270400, -- 2026-12-03 04:00:00 UTC = 2026-12-02 20:00 Pacific (PST); the grid hits 00:00 Pacific = 08:00 UTC
	END_UNIX = math.huge, -- open: no last Boss Hour (TEAM CALL M7R2-1)
	EVERY_S = 4 * 3600,
	LIVE_S = 600,
	LATE_START_MIN_S = 30, -- a server that starts mid-hour shows the giant only with more than this left
	SOON_S = 60, -- giantSoon banner ("THE GIANT WAKES IN 1:00")
	LEAVING_S = 60, -- giantLeaving banner ("THE GIANT LEAVES IN 1:00")
}

-- Rush Weekend (flag CALENDAR): Saturday 00:00 to Monday 06:00 UTC, a Rare Rush every EVERY_S +/- JITTER_S instead of
-- RUSH.EVERY_S +/- RUSH.JITTER_S. START_WDAY = os.date("!*t").wday (Sunday 1 .. Saturday 7).
Events.RUSH_WEEKEND = {
	START_WDAY = 7,
	START_S = 0, -- seconds after that day's UTC midnight
	LEN_S = 54 * 3600, -- to Monday 06:00
	EVERY_S = 10 * 60,
	JITTER_S = 2 * 60,
}

return Events
