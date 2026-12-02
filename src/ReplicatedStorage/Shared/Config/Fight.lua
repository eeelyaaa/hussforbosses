--!strict
-- Config.Fight: boss fights (brief system 4; m1-contract.md sections C, D, E).
local Fight = {}

Fight.HEARTS = 3
Fight.HEALTH_PER_POWER = 10 -- boss health = 10 x the boss's Power
Fight.KNOCKDOWN_S = 2 -- a lost fight: down for 2 s
Fight.PAD_COOLDOWN_S = 5 -- after a loss, that boss can't be challenged by that player for 5 s
Fight.RING_SLACK = 2 -- the loss knockback lands this far (+2) past the boss's fight range (Systems/Fight.finish)
Fight.RING_RETRY_S = 0.25 -- TEAM CALL M1-26b: a press while walking in can reach the server before the character
-- does (refused "ring"); the client asks once more after this long if it is still in the ring
-- NET-RATE-1: after any other refusal ('beaten', 'closed', 'knocked', 'running' ...: the taps that keep coming in the ring right after a
-- fight ends) the client sends no new Fight.Start for this long, so tapping never reaches Net's limit (Config.Punch.RATE "Fight.Start").
Fight.REFUSED_HOLD_S = 0.35
Fight.STALL_SLACK_S = 0.5 -- TEAM CALL M1-P4: no report by RING[level] + 0.5 s after a landing = one Miss (kept at M2)

-- The fight camera (TEAM CALL M1-26): the boss is the subject. The eye sits on the boss-to-player line turned
-- SIDE_DEG to one side and raised ELEV_DEG, then the distance is solved so the boss's whole bounding box (8 corners,
-- so any tier's size) fits the screen band below, whatever the viewport. Fractions of the viewport, 0 = top/left.
Fight.CAMERA = {
	SETTLE_S = 1.2, -- M4-INT-4: the camera follows the framing this long after the start while a roaming boss settles and turns
	SETTLE_LERP = 0.25, -- share of the way to the new framing each frame while settling
	SIDE_DEG = 60, -- turn from the player-boss line; positive puts the avatar at the lower left of the frame (Huss button is lower right)
	ELEV_DEG = 25, -- raise above the boss's centre height
	BAND_LEFT = 0.06,
	BAND_RIGHT = 0.76, -- left of the Huss button (measured u .78 to .93, M1-26b: a diagonal start put the box under it at 0.94)
	BAND_TOP = 0.28, -- below the fight overlay
	BAND_BOTTOM = 0.93,
	MIN_DIST_H = 1.5, -- never closer than this many boss heights (the camera stays clear of the pad's ring)
	FIT_ITERATIONS = 22, -- bisection steps on the distance
	PAN_ITERATIONS = 6, -- centring steps at each distance,
}

-- The fight spot (TEAM CALL M1-26b): at fight start the SERVER moves the player to a fixed spot on the line from the
-- boss's centre toward where the player stood, facing the boss, so the camera above always has the same picture.
-- Distance from the boss centre = the boss box's half-extent along that line + GAP_H x the boss's H (bigger tiers
-- stand further), clamped to stay on the pad (RingRadius - EDGE_MARGIN) and short of any wall (AVATAR_RADIUS).
Fight.SPOT = {
	GAP_H = 0.75, -- air between the boss box and the player's root, in boss heights (H 4: 3 studs)
	MIN_GAP = 1.5, -- if the ring leaves less than this between box and root on the player's side, use the boss's front
	EDGE_MARGIN = 0.5, -- the root stays this far inside RingRadius
	AVATAR_RADIUS = 1.5, -- kept clear of walls hit by the ray (HFB_Blocker excluded, decision M1-12-3)
}

-- Difficulty bands by r = boss Power / player Power, read at fight start (brief system 4 table), in order.
-- A fight uses the first band whose maxRatio >= r. Windows in ms either side of the landing.
-- M2 (the manager's P2; m2-punch-numbers.md section 1): every window wider, no Good window under 55 ms.
Fight.BANDS = {
	{ id = "easy", maxRatio = 0.5, goodMs = 150, perfectMs = 65 },
	{ id = "fair", maxRatio = 1.0, goodMs = 130, perfectMs = 55 },
	{ id = "hard", maxRatio = 1.5, goodMs = 100, perfectMs = 40 },
	{ id = "veryHard", maxRatio = 2.0, goodMs = 80, perfectMs = 30 },
	{ id = "brutal", maxRatio = 3.0, goodMs = 65, perfectMs = 24 },
	{ id = "impossible", maxRatio = math.huge, goodMs = 55, perfectMs = 20 },
}

-- PROVISIONAL (manager-todo Q1, TEAM CALL M2-03-6): an untimed tap in this band or any later one costs a heart (the
-- boss's attack plays after the punch); bands before it cost none. nil = never a heart; "easy" = always.
Fight.UNTIMED_HEART_FROM = "hard"

-- True when an untimed tap in this band costs a heart (UNTIMED_HEART_FROM and every band after it).
function Fight.untimedCostsHeart(bandId: string): boolean
	local from = Fight.UNTIMED_HEART_FROM
	if from == nil then
		return false
	end
	local iFrom, iBand
	for i, b in ipairs(Fight.BANDS) do
		if b.id == from then
			iFrom = i
		end
		if b.id == bandId then
			iBand = i
		end
	end
	return iFrom ~= nil and iBand ~= nil and iBand >= iFrom
end

-- The band for a ratio (both sides use this; the client colours pad numbers with it).
function Fight.band(ratio: number): { id: string, maxRatio: number, goodMs: number, perfectMs: number }
	for _, b in ipairs(Fight.BANDS) do
		if ratio <= b.maxRatio then
			return b
		end
	end
	return Fight.BANDS[#Fight.BANDS]
end

-- M3 (m3-contract.md section E; keys by M3-02, values from m3-release-huss-numbers.md section 5; M3-03 owns them
-- after). PROVISIONAL Q5 (TEAM CALL M3-P7): the M2 rhythm and hearts stay. After each busy time a slot opens; a
-- slot with no Punch.Press by busy end + BAR_END + STALL_SLACK_S (above, 0.5) is a Miss: a heart (why 'stall') and
-- the boss's attack, busy BURST_LEN, then the next slot. A held press is never a Miss (it auto-releases). A one-huss
-- release (tap, early, late, over) from ONE_HUSS_HEART_FROM up costs a heart after it lands (why 'tap'; Q1 restated).
-- Retire with M3-03: the bands' goodMs / perfectMs, UNTIMED_HEART_FROM (-> ONE_HUSS_HEART_FROM), untimedCostsHeart.
Fight.W3_FLOOR_MS = 25 -- the fight's perfect half-width floor (the bag's is Config.Punch.ZONE.W3_FLOOR_MS)
Fight.ONE_HUSS_HEART_FROM = "hard"
Fight.ZONE_MULT = { easy = 1.15, fair = 1.00, hard = 0.75, veryHard = 0.60, brutal = 0.48, impossible = 0.40 }
for _, b in ipairs(Fight.BANDS) do
	(b :: any).zoneMult = Fight.ZONE_MULT[b.id]
end

-- ================================================================================================================
-- M5 fights that fight back (P3; M5-C-1, m5-contract.md section 3; m5-design.md section 1.2 to 1.8 verbatim).
-- Read by Systems/Fight + Systems/Punch (M5-F-1, which owns this block from W1) and Controllers/Fight (M5-F-2). Live
-- from F-1: every fight has attacks; HFB_FightAttack = false (Studio only) plays the M3/M4 rules instead (no attacks,
-- the stall heart and the one-huss heart) so the old checks keep their numbers. ONE_HUSS_HEART_FROM and
-- oneHussCostsHeart below are read only on that legacy path now.
-- An attack slot: the wind-up starts at slot open + LEAD_S (the fight's first slot: OPEN_LEAD_S), the strike lands
-- WINDUP_S[band] x windupFactor(rebirths) later. An accepted release whose judged time tr is in
-- [windupAt - EARLY_GRACE_S, strikeAt + LATE_GRACE_S] counters (damage x COUNTER_MULT); none by then = a hit (one heart,
-- an open hold cancelled, busy HIT_BUSY_S). The server resolves at strikeAt + RESOLVE_S. After each attack come
-- GAP[band] free slots. A free slot with no press by slot open + barEnd + Fight.STALL_SLACK_S becomes an attack at once.
-- Taps never cost a heart; the clock (Fight.TIME below) bounds a fight.
-- ================================================================================================================
Fight.ATTACK = {
	MODE = "counter", -- "counter" | "dodge" (Ids.ATTACK_MODES; D 1.8 fallback: at strikeAt holding = hit, not holding = dodged)
	WINDUP_S = { easy = 1.40, fair = 1.20, hard = 1.00, veryHard = 0.85, brutal = 0.70, impossible = 0.60 },
	GAP = { easy = 2, fair = 1, hard = 1, veryHard = 1, brutal = 1, impossible = 1 }, -- free slots after an attack
	LEAD_S = 0.35, -- slot open -> wind-up start (Fight.Attack is sent at slot open, so the client is 0.35 s ahead)
	OPEN_LEAD_S = 1.0, -- the same on the fight's first slot (always an attack) while the camera settles
	EARLY_GRACE_S = 0.05, -- a release this much before the wind-up still counters
	LATE_GRACE_S = 0.10, -- ... and this much after the strike
	-- W1-FIX (TEAM CALL by the orchestrator, G1 Fairness proposal): 0.30 -> 0.45. A let-go at the red line on a phone at 15 fps
	-- with 300 ms on the release edge arrived 0.30-0.37 s after the strike and the hit stood (2/5 .. 0/5 in the harder bands).
	-- The cheat ceiling is LATE_GRACE_S (the stamp bound), unchanged; this is only the receipt bound and the resolve time.
	RESOLVE_S = 0.45, -- the server decides at strikeAt + this (a counter in flight arrives first); later = the hit stands
	COUNTER_MULT = 1.5, -- a counter's damage x this (x the brawler pet's 1.5 through Boosts damage)
	HIT_BUSY_S = 0.45, -- after a hit, then the next slot (counted toward the gap)
	WINDUP_REBIRTH = 0.02, -- wind-up x (1 + 0.02 x min(rebirths, WINDUP_REBIRTH_CAP)): +20% at 10 rebirths
	WINDUP_REBIRTH_CAP = 10,
	TUTORIAL_WINDUP_S = 2.0, -- tutorial step T6 only (Systems/Tutorial.windupOverride; D 8)
	SEND_AHEAD_S = 0.35, -- Fight.Attack goes out this long before windupAt (= LEAD_S; D 1.5)
	-- M5-F-1 (TEAM CALL M5-F1-2): D 1.2 "the boss always gets its swing". An attack moves at most MOVE_MAX times for a
	-- release before its wind-up; after that it is pinned (an early release is a normal release and the wind-up stays
	-- where it was, still counterable after the busy time). Without it a tap at every slot open dodges every attack.
	MOVE_MAX = 1,
	-- M5-F-1 (TEAM CALL M5-F1-3): a stall (a free slot with no press by slot open + barEnd + STALL_SLACK_S) opens an
	-- attack slot at once: wind-up at now + STALL_LEAD_S (= LEAD_S), so the 0.35 s send-ahead of D 1.5 holds for it too.
	STALL_LEAD_S = 0.35,
	WATCH_GAP_S = 0.3, -- Fight.Watch windup / countered / attack: at most one per this long per boss (D 1.7 watcher rule)
	WATCH_STUDS = 150, -- watchers within this of the boss (as Punch.Burst)
	HOOK_WINDUP_MIN_S = 0.2, -- HFB_FightWindup is clamped to this range (test-hooks.md)
	HOOK_WINDUP_MAX_S = 5,
	-- M5-GD-11 SF1 (requirements/m5-fight-rules-2.md; W5-FIX-A): the counter is judged on the up's RECEIPT time when the claimed lag
	-- (rx - tr) is more than allow = clamp(ping + PING_ADD_S, FLOOR_S, RESOLVE_S - LATE_GRACE_S), ping = the highest
	-- player:GetNetworkPing() sampled once a second over the last PING_WINDOW_S (Systems/Punch). The cap (0.35) is computed.
	LAG = { PING_ADD_S = 0.10, FLOOR_S = 0.20, PING_WINDOW_S = 5 },
	-- TEAM CALL (orchestrator, 2026-11-29, W5 fix list (2)): a profile's first non-tutorial fights get a longer wind-up so the
	-- step from the tutorial's 2.0 s is not a cliff. Fight n (1-based, counted per profile through saved flags NewcomerFight1..3,
	-- enrolled M5 profiles only) adds NEWCOMER_EXTRA_S[n] to the band's wind-up; from fight #NEWCOMER_EXTRA_S + 1 on, nothing.
	NEWCOMER_EXTRA_S = { 0.40, 0.27, 0.13 },
}

-- M5-GD-11 (requirements/m5-fight-rules-2.md): every fight has a clock; taps never cost a heart, the clock bounds a fight.
-- At endsAt (server clock) the boss wins: a loss with reason 'time' (same knockdown, knockback and pad cooldown as any loss).
-- LIMIT_S = Config.Zones.ROAM.FIGHT_EXTEND_MAX_S, so a fight started before its roamer's end never outlives its hardEnd.
-- WARN_S: the clock turns yellow and the "Hurry!" line may show; URGENT_S: red, pulsing, a tick each second (client).
-- TUTORIAL = false: no clock while Systems/Tutorial.fightClockOff answers true (T5 / T6). Edge rule: a release RECEIVED before
-- endsAt plays out (its beats may still win); no slot opens and no down or up is accepted after endsAt; a strike resolving
-- after endsAt is dropped. HFB_FightTimeS (Studio) replaces LIMIT_S, clamped HOOK_MIN_S .. HOOK_MAX_S.
Fight.TIME = {
	LIMIT_S = 30,
	WARN_S = 10,
	URGENT_S = 5,
	TUTORIAL = false,
	HOOK_MIN_S = 3,
	HOOK_MAX_S = 120,
}

-- REL-FIGHT-1 (TEAM CALL, 2026-11-30; the manager: "should definitely be harder..."; team/verification/release-fight-difficulty.md):
-- a boss above your Power takes less from every punch. damage x overPowerMult(r), r = boss Power / your Power at fight start:
-- 1 while r <= FROM_RATIO (every fight at or above the boss's Power is exactly as before), (FROM_RATIO / r) ^ EXP above it.
-- Health (10 x boss Power), hearts, bands, wind-ups and the clock are unchanged; only the damage of an under-powered fight drops,
-- so perfect timing alone runs out of clock from about r 2.5 (40% of the boss's Power) at Speed 1 and r 3 at Speed 10.
-- TUTORIAL = false: the tutorial's fight (Tutorial.fightClockOff) always deals full damage. Systems/Fight applies it per beat.
Fight.OVERPOWER = {
	FROM_RATIO = 1.0,
	EXP = 2.5,
	TUTORIAL = false,
}

-- The damage multiplier for a fight started at ratio r (pure; Systems/Fight and the checks use it). 1 for r <= FROM_RATIO or a bad r.
function Fight.overPowerMult(ratio: number?): number
	local O = Fight.OVERPOWER
	local r = tonumber(ratio)
	if r == nil or r ~= r or r <= O.FROM_RATIO then
		return 1
	end
	return (O.FROM_RATIO / r) ^ O.EXP
end

-- The wind-up length for a band and a rebirth count (both sides use this; the tutorial override is applied by the
-- caller: Tutorial.windupOverride(player) on the server, Fight.Attack's own windupAt/strikeAt on the client).
function Fight.windupS(bandId: string, rebirths: number?): number
	local A = Fight.ATTACK
	local base = A.WINDUP_S[bandId] or A.WINDUP_S.impossible
	local r = math.clamp(math.floor(tonumber(rebirths) or 0), 0, A.WINDUP_REBIRTH_CAP)
	return base * (1 + A.WINDUP_REBIRTH * r)
end

-- SF1: the claimed-lag allowance for a measured ping (seconds). Pure; both sides and the checks use it.
function Fight.lagAllow(ping: number?): number
	local A = Fight.ATTACK
	local p = tonumber(ping) or 0
	if p ~= p or p < 0 then
		p = 0
	end
	return math.clamp(p + A.LAG.PING_ADD_S, A.LAG.FLOOR_S, A.RESOLVE_S - A.LATE_GRACE_S)
end

-- Newcomer ramp: the extra wind-up for a profile's n-th non-tutorial fight (n from 1), 0 from the ramp's end on.
function Fight.newcomerExtra(n: number): number
	local list = Fight.ATTACK.NEWCOMER_EXTRA_S
	local i = math.floor(tonumber(n) or 0)
	return if i >= 1 and i <= #list then list[i] else 0
end

-- True when a one-huss release in this band costs a heart (ONE_HUSS_HEART_FROM and every band after it).
function Fight.oneHussCostsHeart(bandId: string): boolean
	local iFrom, iBand
	for i, b in ipairs(Fight.BANDS) do
		if b.id == Fight.ONE_HUSS_HEART_FROM then
			iFrom = i
		end
		if b.id == bandId then
			iBand = i
		end
	end
	return iFrom ~= nil and iBand ~= nil and iBand >= iFrom
end

return Fight
