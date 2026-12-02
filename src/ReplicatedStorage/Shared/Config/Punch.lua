--!strict
-- Config.Punch: the burst timing contract (build plan, "The burst timing contract"; brief systems 1 and 2;
-- m1-contract.md sections C, D, E). Every number is the brief's or the contract's; tests override at runtime.
local Punch = {}

-- Seconds after the tap at which punches 1, 2, 3 land (brief system 1; B21 may reset from the F probe at M1).
Punch.BEAT = { 0, 0.213, 0.401 }
-- The burst's length: the next ring starts this long after a landed tap (brief system 1).
Punch.BURST_LEN = 0.61
-- Ring close time by Punch Speed level 1..10 (M2, the manager's P2 "a little quicker"; m2-punch-numbers.md section 1;
-- M1 was 1.20 .. 0.50). Cycle spread Speed 1 / Speed 10 = 1.66 / 1.02.
Punch.RING = { 1.05, 0.98, 0.91, 0.84, 0.77, 0.70, 0.63, 0.56, 0.48, 0.41, 0.37, 0.34 } -- 11, 12: LVL-1
-- After a Miss the ring restarts after the same 0.61 s (brief system 1, "Miss"); after an untimed tap the next ring
-- opens at that ring's scheduled landing + MISS_RESTART (m2-punch-numbers.md section 2).
Punch.MISS_RESTART = 0.61
-- Server rate rules (m2-punch-numbers.md section 2, replacing contract B4; all on receipt time):
-- a timed report (good/perfect) needs CYCLE x RATE_TOLERANCE since the last accepted TIMED report, and
-- UNTIMED_MIN_GAP_S since the last accepted report of any grade; an untimed report needs UNTIMED_MIN_GAP_S since
-- the last accepted report of any grade (plus the context's Good window after an untimed one: TEAM CALL M2-06-1,
-- "one report per ring"), else 'untimedBusy'.
Punch.RATE_TOLERANCE = 0.75
Punch.UNTIMED_MIN_GAP_S = 0.66
-- In a fight an untimed report must arrive inside the server's current ring (M2-02 S6, TEAM CALL M2-06-5): no earlier
-- than ring open + RING_GRACE_S - UNTIMED_EARLY_SLACK_S, no later than its landing + UNTIMED_LATE_SLACK_S (a tap
-- before the Good edge plus up to two one-way latencies at the fight's first ring).
Punch.UNTIMED_EARLY_SLACK_S = 0.10
Punch.UNTIMED_LATE_SLACK_S = 0.25
-- Client: taps in the first RING_GRACE_S of a ring are ignored (a stray tap just after a burst never spends a ring).
Punch.RING_GRACE_S = 0.15
-- Punch value per grade; the third punch of a burst counts BIG_MULT times (1 + 1 + 2 = 4 Good, 8 Perfect).
-- untimed = one punch at value 1, applied once at accept time (no burst, no BIG_MULT; the manager's P3).
Punch.GRADE_VALUE = { perfect = 2, good = 1, untimed = 1, miss = 0 }
Punch.BIG_MULT = 2
-- Bag windows in ms either side of the landing (M2, P2 "a little easier"). Fight windows: Config.Fight.BANDS.
Punch.BAG_WINDOWS = { perfectMs = 55, goodMs = 130 }
-- EARLY_TAP_S (M1: a tap earlier than landing - 0.35 s ignored) is no longer used for grading (contract B1, P3:
-- clicking works anywhere in the ring after RING_GRACE_S); removed at M2-06.
-- Server sanity bounds on tapServerTime against the receipt time.
Punch.TAP_TIME_FUTURE_S = 0.25
Punch.TAP_TIME_PAST_S = 1.0

-- Rate limits per player per remote, calls per second (contract C). Over the limit: dropped silently, counted
-- in TestHooks.reports._dropped. Net.onServerEvent requires an entry for every c2s remote.
Punch.MAX_REPORTS_PER_SEC = 4
Punch.RATE = {
	["Punch.Report"] = 4,
	["Fight.Start"] = 5, -- NET-RATE-1: 2 -> 5 (taps in the ring right after a fight ends; the client also waits Fight.REFUSED_HOLD_S after a refusal)
	["Fight.Run"] = 2, -- TEAM CALL (M1-01): the contract gives none; same as Fight.Start
	["Carry.Grab"] = 4,
	["Base.Place"] = 4,
	["Profile.TestReport"] = 10,
}
-- NET-RATE-1: client pacing for a button a player may mash (seconds between two sends of that remote). A tap inside the gap is queued
-- (at most CLIENT_QUEUE_MAX waiting), never dropped, so the server's limit (Boss.Upgrade 12 a second) is never what refuses a real tap.
Punch.CLIENT_GAP_S = { ["Boss.Upgrade"] = 0.12 }
Punch.CLIENT_QUEUE_MAX = 4

-- ======================================================================================== M3: the release huss
-- Keys by M3-02 (team/requirements/m3-contract.md section D), values from M3-01's
-- team/requirements/m3-release-huss-numbers.md (sections 1 to 7; tables recomputed by tools/release_numbers.py).
-- M3-03 owns the values after this. Nothing reads these keys before M3-03 / M3-04 land. Times in seconds unless the
-- key ends in _MS. A HOLD h = release time - hold start, where hold start = max(press time, the end of the last
-- huss's busy time) (numbers section 1: a press during a burst is kept and the bar starts when the burst ends).
Punch.HOLD_STATUS = "m3-release-huss-numbers.md" -- where the values below come from (Punch3 reads it)

-- The hold target T by Punch Speed level 1..10 (= M2's RING, so CYCLE = T + BURST_LEN and Speed costs are unchanged).
Punch.HOLD_T = { 1.05, 0.98, 0.91, 0.84, 0.77, 0.70, 0.63, 0.56, 0.48, 0.41, 0.37, 0.34 } -- 11, 12: LVL-1 (= RING)
-- h < TAP_MAX_S = a tap: one huss (bag +1 x Strength x rebirth x pass; fight Power x 1, the manager's P3).
Punch.TAP_MAX_S = 0.18
-- The client draws the bar's fill from this far into a hold (a tap never flashes a bar). Picture only.
Punch.BAR_SHOW_S = 0.10
-- The bar fills once, linearly, and auto-releases at BAR_END = max(BAR_END_MULT x T, T + w2 + BAR_LATE_MIN_MS).
Punch.BAR_END_MULT = 1.30
Punch.BAR_LATE_MIN_MS = 60
-- Zone half-widths (numbers section 3). d = log10(max(Power, POWER_BASE) / POWER_BASE);
-- bag w3 = max(W3_FLOOR_MS, W3_MAX_MS x NARROW^d); fight w3 = max(Config.Fight.W3_FLOOR_MS, bag w3 x band zoneMult);
-- then w3 x (1 + REBIRTH_EASE x min(rebirths, REBIRTH_CAP)) (floors take the bonus too);
-- w2 = max(W2_MULT x w3, w3 + W2_GAP_MS); fit: w2 <= T - TAP_MAX - EARLY_BAND_MIN_MS and w3 <= w2 - NEST_MS.
Punch.ZONE = {
	POWER_BASE = 25,
	W3_MAX_MS = 80,
	W3_FLOOR_MS = 35,
	NARROW = 0.85,
	W2_MULT = 2.5,
	W2_GAP_MS = 50,
	EARLY_BAND_MIN_MS = 50,
	NEST_MS = 25,
	REBIRTH_EASE = 0.05,
	REBIRTH_CAP = 10,
}
-- Moves the judged centre to T + RELEASE_BIAS_MS (numbers section 8: set from the playtest's median offMs; 0 now).
Punch.RELEASE_BIAS_MS = 0
-- Hussies per release grade (Ids.RELEASE_GRADES) and the value of each huss: bag x STRENGTH_VALUE x Bag.mult, fight x
-- Power. BIG_MULT (above, 2) applies to the third beat only: one 1; two 2 + 2 = 4; three 2 + 2 + 4 = 8.
Punch.HUSSIES = { one = 1, two = 2, three = 3 }
Punch.HUSS_VALUE = { one = 1, two = 2, three = 2 }
-- Busy after an accepted release (presses are kept, the next hold starts at its end): one huss = ONE_BUSY_FRAC x
-- CYCLE(speed) (0.83 s at Speed 1), two or three = BURST_LEN (0.61). A fight Miss is busy BURST_LEN too.
Punch.ONE_BUSY_FRAC = 0.5
-- The server believes the client's hold (from its GetServerTimeNow stamps, sanity-bounded by TAP_TIME_FUTURE_S /
-- TAP_TIME_PAST_S above) unless it differs from the receipt-time hold by more than HOLD_SLACK_S: then it judges its
-- own receipt-time hold and counts holdMismatch (never a refusal).
Punch.HOLD_SLACK_S = 0.15
-- A hold with no release by BAR_END + OVERHOLD_SLACK_S is resolved by the server as one huss (how = 'over').
Punch.OVERHOLD_SLACK_S = 0.25
-- Gap rule (numbers section 6.3): a release is accepted only when its receipt is at least RATE_TOLERANCE (above, 0.75)
-- x (busy of the previous accepted release + the shortest hold its own grade allows: three T - w3, two T - w2, one 0)
-- after the previous accepted release's receipt; else refused 'rate'.
Punch.RATE["Punch.Huss"] = 20 -- NET-RATE-1 (was 8 = 4 pairs a second, refused real mashing): 10 pairs a second; the Net entry carries the same rate (Net's wins)

local function lv(level: number): number
	return math.clamp(math.floor(level), 1, #Punch.HOLD_T)
end

-- The hold target T (s) at a Speed level.
function Punch.T(level: number): number
	return Punch.HOLD_T[lv(level)]
end

-- Busy (s) after a release of this grade at a Speed level.
function Punch.busyAfter(grade: string, level: number): number
	if grade == "one" then
		return Punch.ONE_BUSY_FRAC * (Punch.T(level) + Punch.BURST_LEN)
	end
	return Punch.BURST_LEN
end

export type Zone = { T: number, w3: number, w2: number, barEnd: number, centre: number }

-- The zone for a hold, in seconds. BOTH sides call this (the client to draw, the server to judge); the server's
-- Punch.Hold answer is the truth. zoneMult = the fight band's zoneMult (nil on the bag); fightFloorMs = Config.Fight.W3_FLOOR_MS.
-- boost (M3-FC-1) = Boosts 'zone' (focus track x pet_focus), applied after the rebirth factor; 1 when nil.
function Punch.zone(power: number, rebirths: number, speedLevel: number, zoneMult: number?, fightFloorMs: number?, boost: number?): Zone
	local Z = Punch.ZONE
	local T = Punch.T(speedLevel)
	local d = math.log10(math.max(power, Z.POWER_BASE) / Z.POWER_BASE)
	local w3 = math.max(Z.W3_FLOOR_MS, Z.W3_MAX_MS * Z.NARROW ^ d)
	if zoneMult then
		w3 = math.max(fightFloorMs or Z.W3_FLOOR_MS, w3 * zoneMult)
	end
	w3 *= 1 + Z.REBIRTH_EASE * math.min(math.max(rebirths, 0), Z.REBIRTH_CAP)
	w3 *= boost or 1
	local w2 = math.max(Z.W2_MULT * w3, w3 + Z.W2_GAP_MS)
	-- fit (matters only at Speed 9-10): a one-huss early band always exists
	w2 = math.min(w2, (T - Punch.TAP_MAX_S) * 1000 - Z.EARLY_BAND_MIN_MS)
	w3 = math.min(w3, w2 - Z.NEST_MS)
	local barEnd = math.max(Punch.BAR_END_MULT * T, T + (w2 + Punch.BAR_LATE_MIN_MS) / 1000)
	return { T = T, w3 = w3 / 1000, w2 = w2 / 1000, barEnd = barEnd, centre = T + Punch.RELEASE_BIAS_MS / 1000 }
end

-- The release grade and how for a judged hold h (s): grade 'one'|'two'|'three'; how 'tap'|'early'|'late'|'over'|'zone'.
function Punch.judge(h: number, z: Zone): (string, string)
	if h < Punch.TAP_MAX_S then
		return "one", "tap"
	end
	if h >= z.barEnd then
		return "one", "over"
	end
	local off = math.abs(h - z.centre)
	if off <= z.w3 then
		return "three", "zone"
	end
	if off <= z.w2 then
		return "two", "zone"
	end
	return "one", if h < z.centre then "early" else "late"
end

-- The shortest hold a grade allows (the gap rule's second term).
function Punch.minHold(grade: string, z: Zone): number
	if grade == "three" then
		return z.centre - z.w3
	elseif grade == "two" then
		return z.centre - z.w2
	end
	return 0
end

-- Cycle at a Speed level: the hold target T + the burst (1.66 s at Speed 1; M3-03 reads HOLD_T, which equals M2's RING,
-- so the value is unchanged). Auto Punch's rate and the one-huss busy (ONE_BUSY_FRAC x CYCLE) use it.
function Punch.CYCLE(level: number): number
	return Punch.T(level) + Punch.BURST_LEN
end

return Punch
