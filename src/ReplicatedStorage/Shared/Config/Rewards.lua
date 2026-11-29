--!strict
-- Config.Rewards: daily rewards (G10), the group join reward (G11), the invite-a-friend reward (G12).
-- M5-C-1 (m5-contract.md section 3; m5-design.md sections 4 and 5 verbatim). Owner from W2: M5-R-1 (Systems/Rewards).
-- Policy: vault/roblox-docs/social-rewards-policy.md (2026-11-28): the group reward is common practice, not confirmed by
-- an official page; the invite reward follows the referral-system page (both sides, one per invitee, a cooldown).
-- "Income" below = the cash packs' measure: the player's current total boss income a second (Shop.PACKS rule).
-- Tests override at runtime; never edit this file for a test.
local Rewards = {}

-- ---------------------------------------------------------------- daily (D 4)
-- The track: 7 cards, then day 1 of the next week. kind (Ids.DAILY_KINDS): cash = `minutes` of income, at least `min`;
-- boost = Config.Boosts.TIMED[boost] for `seconds`; boss = an Epic (tier `tier`) of the highest home zone beaten (zone 1
-- if none), level 1, to the delivery crate, earned (no BOUGHT mark), PLUS cash `minutes` / `min`.
Rewards.DAILY = {
	{ kind = "cash", minutes = 5, min = 100 },
	{ kind = "cash", minutes = 10, min = 250 },
	{ kind = "boost", boost = "power2x", seconds = 15 * 60 },
	{ kind = "cash", minutes = 20, min = 750 },
	{ kind = "boost", boost = "income2x", seconds = 15 * 60 },
	{ kind = "cash", minutes = 30, min = 2000 },
	{ kind = "boss", tier = 4, level = 1, minutes = 30, min = 5000 },
}
Rewards.DAY_S = 86400 -- the day = floor(os.time() / DAY_S): UTC midnight, the server clock (Q-M5-4 default)
Rewards.MISSED_DAY = "pause" -- a missed day pauses the track (Q-M5-3 default "pause"; TEAM CALL M5-GD-5)
Rewards.QUOTE_S = 300 -- a claim within this of its quote grants the quoted amounts, else re-quote (shown = granted)
Rewards.AUTO_OPEN_DELAY_S = 5 -- the screen opens by itself once a UTC day, this long after the player is on their plot
-- and the prompt guard is clear (no fight, carry or other prompt); never before the tutorial is done
Rewards.CLAIM_RATE = 2 -- Rewards.Claim per second (Net rate)
Rewards.DAILY_ENABLED = true -- the daily track (no official rule for or against; the analytics enum treats it as normal)
-- M5-R-1: Rewards.State is re-sent at most once per STATE_DEBOUNCE_S after a change it shows (income, flags), and every
-- STATE_TICK_S the server checks each player's UTC day (midnight makes today's card claimable without a rejoin).
Rewards.STATE_DEBOUNCE_S = 1
Rewards.STATE_TICK_S = 30

-- ---------------------------------------------------------------- group (D 5.2)
-- The group is Config.GroupId (432262304, the game's owner). Once per account: cash `minutes` of income (at least `min`)
-- + the boost. The server calls IsInGroupAsync only at a claim; a "no" = "try again", never a grant.
Rewards.GROUP = {
	minutes = 15,
	min = 1000,
	boost = "power2x",
	seconds = 30 * 60,
	CLAIM_GAP_S = 10, -- at most one GroupClaim per player per 10 s (the handler's rule; Net rate 1/s on top)
	-- M5-R-1 (TEAM CALL M5-R1-1): the docs neither allow nor forbid a group-join reward (social-rewards-policy.md: "common
	-- practice, not confirmed"; the Community Standards page was not reached). Built as the manager asked (G11), ON in
	-- Studio so it can be tested and seen, OFF on a live server until the manager answers Q-M5-R1 in manager-todo.md (the
	-- safe side). Off: the card is hidden (Rewards.State group.enabled false) and a GroupClaim answers 'state'.
	ENABLED = { Studio = true, Live = false } :: { [string]: boolean },
}

-- ---------------------------------------------------------------- invite (D 5.3)
Rewards.INVITE = {
	-- the invitee (a first ever join with ReferredByPlayerId non-zero and not their own id): at the end of the tutorial
	-- (or at once if they skip)
	INVITEE_CASH = 500,
	INVITEE_BOOST = "power2x",
	INVITEE_SECONDS = 15 * 60,
	-- the inviter, per qualifying invitee (a brand-new player whose first session reaches FirstBossPlaced)
	INVITER_MINUTES = 10,
	INVITER_MIN = 1000,
	INVITER_BOOST = "income2x",
	INVITER_SECONDS = 15 * 60,
	DAILY_CAP = 5, -- credited invitees per inviter per UTC day; extra credits wait in the inbox for the next day
	GAP_S = 60, -- between two credits to one inviter (the docs' cooldown)
	-- delivery to an inviter in another server or offline: one UpdateAsync on the store "HFB_<Env>_Referrals" keyed by the
	-- inviter's user id: a list of { invitee, at }, deduped by invitee, at most INBOX_MAX pending
	STORE_BASE = "Referrals",
	KEY_PREFIX = "inviter_",
	INBOX_MAX = 50,
	INBOX_POLL_S = 120, -- the inviter's server reads and clears it at join and every 120 s while they are online
	JOINDATA_TRIES = 10, -- GetJoinData().ReferredByPlayerId read up to 10 times ...
	JOINDATA_GAP_S = 1, -- ... 1 s apart
	-- M5-R-1. The referral system page documents and advises this reward (both sides, one per invitee, a cooldown).
	ENABLED = { Studio = true, Live = true } :: { [string]: boolean },
	-- D 5.3 "a brand-new player whose FIRST SESSION reaches FirstBossPlaced": true = a first boss placed in a later
	-- session credits nothing (the safe side against made-up accounts that leave and come back)
	FIRST_SESSION_ONLY = true,
	-- the inbox record also keeps the last SEEN_MAX invitee ids it ever credited, so one invitee counts once per inviter
	-- even if the invitee's own save rolls back (the invitee's referralDone flag is the first guard)
	SEEN_MAX = 500,
	PUSH_TRIES = 3, -- the invitee's server writes the credit up to 3 times ...
	PUSH_RETRY_S = 30, -- ... 30 s apart; then it gives up (never a grant without the write)
	JOIN_POLL_DELAY_S = 5, -- the inviter's first inbox read, this long after their profile loads
	REPORTS_PER_SESSION = 40, -- Rewards.InviteReport / GroupPromptReport accepted per player per session (analytics only)
}

-- The Rewards screen's quote and the client's prompt reports are rate-limited in Net (Rewards family).
return Rewards
