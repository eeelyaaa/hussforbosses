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
