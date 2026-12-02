--!strict
-- Config.Data: saving (brief system 14; m2-contract.md section D; build plan "Data schema outline and save rules").
-- Owned by M2-09 (data-engineer). Tests override at runtime (the Saving check points STORE_BASE at a check store
-- and shortens the timers); never edit this file for a test.
local Data = {}

-- Store name = "HFB_" .. Config.Env .. "_" .. STORE_BASE (Data/Store builds it), so a Studio session never reads
-- or writes the live store. Key = KEY_PREFIX .. UserId (the user id stays a plain substring: erasure requests match).
Data.STORE_BASE = "Players"
Data.KEY_PREFIX = "player_"

-- Timers (seconds).
Data.AUTOSAVE_S = 60 -- B9: every live profile is written this often (also renews the lock)
Data.LOCK_LEASE_S = 300 -- a lock whose stamp is older than this is stale and may be taken
Data.LOAD_TRIES = 4 -- the first load and 3 retries ...
Data.LOAD_GAP_S = 5 -- ... 5 s apart (15 s), then a temp profile (Profile.Notice notSaving)
Data.BG_RETRY_S = 15 -- M2-02 S2: a temp profile keeps trying in the background this often ...
Data.BG_RETRY_FOR_S = 330 -- ... for this long (the lease plus a margin), then swaps the real profile in
Data.WRITE_TRIES = 3 -- one UpdateAsync per write; a call that errors is tried again up to this many times
Data.WRITE_BACKOFF_S = { 1, 2, 4 }
Data.BUDGET_WAIT_S = 5 -- wait up to this long for DataStore request budget before a call
Data.SHUTDOWN_BUDGET_S = 25 -- BindToClose has 30 s (docs); everything is saved within 25
-- M6-SAVE-FIX (audit A1): a leaver frees the plot after its leaving hooks and BEFORE its final write (a leaver still
-- loading frees it at once), so no joiner waits on a DataStore write. The wait below is the safety net for anything
-- else (a joiner's PlayerAdded ahead of the leaver's PlayerRemoving, a stuck hook): a joiner who finds no free plot
-- looks again every PLOT_POLL_S for up to PLOT_WAIT_S, then is kicked with the skin's Names.ui.reasons.serverFull
-- line ("rejoin"), never left in the server without a plot.
Data.PLOT_WAIT_S = 40
Data.PLOT_POLL_S = 0.25

-- Studio only: a play session's join takes a lock an earlier Studio play session left (Studio's stop does not
-- always finish the release, and a 5-minute wait would break every other check). The Saving check sets it false
-- to test locks exactly as a live server does. Ignored outside Studio.
Data.STUDIO_TAKE_LOCK_ON_JOIN = true

-- Sizes.
Data.PURCHASES_KEPT = 200 -- B9: handled purchase ids kept (newest)
-- Record size (DataStore value limit 4 MB). v3 (M3-FC-2) adds upgrades (~90 bytes), petsShown (<= ~40) and an
-- optional variant per boss (~18). The Saving check (phase d) measures a worst-case record against this warning line
-- and fails above it; the estimate is in team/verification/m3-fc-saving.md.
Data.RECORD_WARN_BYTES = 1000000

-- Validation bounds for saved values (Session.mutate refuses a change that leaves the profile outside them).
-- Strength and Speed caps are Config.Bag.STRENGTH_MAX / SPEED_MAX (one source).
Data.LIMITS = {
	rebirthsMax = 10, -- brief system 13
	bossLevelMax = 20, -- brief system 8
	spots = 17, -- brief system 7 (base 8 + rebirth spots + Extra Spots)
	-- The zone count the SAVE accepts (zonesBeaten, zonesSeen, creature ids z<zone>_t<tier> in bosses, crate and book.seen).
	-- M7-R0 (save v6): every save validator reads it at call time, so zone 7 is this one number (M7 part two), not a schema edit.
	-- M7 ACCEPT-7 (scripter D, W2; requirements/m7-contract.md section 2, "accept before you emit"): 7 from the first M7 build, BEFORE
	-- the ZONE7 flag can write a zone 7 id, so every published server already reads such a record when ZONE7 goes on. Inert while
	-- ZONE7 is off: nothing creates a zone 7 id (no roamer, roll, spin or grant). The live zone count is Zones.count() (P2-W1), not this.
	zones = 7,
	-- v6 (M7-R0): bounds of the new keys (team/verification/m7-r0-save-v6.md)
	specialStars = 4, -- specials[id].stars 0..4 (m7-spec 1.3 / 2.1: four stars at most)
	eventKeys = 16, -- events: at most this many event ids
	offerKeys = 16, -- offers: at most this many offer keys
}

-- v6 (M7-R0): the silent history writer (Systems/History). Counters that change at every punch are batched in memory and
-- folded into the profile with one Session.mutate every FLUSH_S and on leave (before the final write); nothing here writes
-- to the DataStore itself. UNDERDOG_RATIO: a win counts in stats.underdogs at boss Power / player Power >= this at fight start
-- (m7-spec 6.4: 2.0; not the tutorial's fights, not the giant).
Data.HISTORY = {
	FLUSH_S = 15,
	UNDERDOG_RATIO = 2,
}

return Data
