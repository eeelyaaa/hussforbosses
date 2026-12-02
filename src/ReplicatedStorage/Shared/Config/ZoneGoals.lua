--!strict
-- Config.ZoneGoals: the next-zone chip, "ZONE n READY" and TOO STRONG (requirements/roadmap/m7-spec.md 6.1 to 6.3; contract
-- requirements/m7-contract.md section 3; numbers requirements/m7-numbers.md 1.5, which win). Thresholds are NOT copied here: zone n's
-- threshold is Config.Zones.POWER of its anchor (Ids.creature(n, 1)), or Config.Zones.Z7.POWER for the zone past the six; past the
-- last live zone the chip shows Config.Rebirth.REQUIRED[rebirths + 1]. No zone is locked: these are goals, not gates.
-- R0-2 stub (tech-lead); filled by scripter C, M7 W2 (2026-12-02). Flag ZONE_GOALS. Server: Systems/ZoneGoals. Client: Ui/ZoneGoal and
-- the ring label read the pure helpers below (the same answer on both sides).
local ZoneGoals = {}

ZoneGoals.FIRST_GOAL_ZONE = 2 -- zone 1 has no READY (the tutorial teaches it)
ZoneGoals.READY_FLAG = "ZoneReady" -- profile.flags["ZoneReady" .. n] = true, once per zone per player, ever
ZoneGoals.ARROW_S = 60 -- the guide arrow points at the gate until the player enters or this passes
ZoneGoals.WAIT_FOR = { "fight", "carry", "prompt" } -- READY waits for these to end; never in the tutorial
-- m7-numbers 1.5 (TEAM CALL M7-GD-3): TOO STRONG above 2.5x the player's Power (was the 'impossible' band, above 3x). Only the words
-- change; the ring's band colour is unchanged. The fight still starts if pressed, no confirm (spec 6.3).
ZoneGoals.TOO_STRONG_RATIO = 2.5
-- The away panel (Offline.Summary) counts as "another prompt" for this long after the join (it is pending until collected, which a
-- player may never do); READY waits for it only this long (TEAM CALL M7-W2C-3).
ZoneGoals.AWAY_PANEL_S = 20
-- How often the server looks again at a player whose READY is waiting (a fight, a carry, a prompt, the tutorial).
ZoneGoals.POLL_S = 1
-- Analytics ZoneReady minutesBucket (minutes into the session): the first row whose floor is <= n, from the last.
ZoneGoals.MINUTES_BUCKETS = { { 0, "0-4" }, { 5, "5-14" }, { 15, "15-29" }, { 30, "30-59" }, { 60, "60+" } }

-- Lazy: Config (this module's parent) and Ids are complete by the time anything calls these.
local function cfg(): any
	return require(script.Parent) :: any
end
local function ids(): any
	return require(script.Parent.Parent.Ids) :: any
end

-- Zone n's READY threshold (its Common's Power), or nil (zone 1, or a zone with no Power row). zoneCount: the live zone count
-- (server: 6, or 7 with ZONE7 on; client: the same from Features.client); a zone above it has no threshold.
function ZoneGoals.threshold(n: number, zoneCount: number?): number?
	if typeof(n) ~= "number" or n < ZoneGoals.FIRST_GOAL_ZONE or n % 1 ~= 0 then
		return nil
	end
	local C = cfg()
	if n > (zoneCount or #ids().ZONES) then
		return nil
	end
	local id = ids().creature(n, 1)
	local v = C.Zones.POWER[id]
	if v == nil and type(C.Zones.Z7) == "table" and type(C.Zones.Z7.POWER) == "table" then
		v = C.Zones.Z7.POWER[id]
	end
	return v
end

-- The chip's goal (spec 6.1): the next zone whose threshold the player's Power has not reached, else the next rebirth's requirement.
-- Returns { kind = 'zone', zone = n, target = threshold } | { kind = 'rebirth', rebirth = rebirths + 1, target = REQUIRED[..] } |
-- nil (past the last rebirth row). Pure.
function ZoneGoals.nextGoal(power: number, rebirths: number, zoneCount: number?): { [string]: any }?
	local C = cfg()
	local count = zoneCount or #ids().ZONES
	for n = ZoneGoals.FIRST_GOAL_ZONE, count do
		local t = ZoneGoals.threshold(n, count)
		if t and power < t then
			return { kind = "zone", zone = n, target = t }
		end
	end
	local req = C.Rebirth.REQUIRED[(rebirths or 0) + 1]
	if typeof(req) == "number" then
		return { kind = "rebirth", rebirth = (rebirths or 0) + 1, target = req }
	end
	return nil
end

-- TOO STRONG (spec 6.3, m7-numbers 1.5): boss Power more than TOO_STRONG_RATIO x the player's Power (0 Power: always). Pure.
function ZoneGoals.tooStrong(bossPower: number, playerPower: number): boolean
	if typeof(bossPower) ~= "number" or typeof(playerPower) ~= "number" then
		return false
	end
	if playerPower <= 0 then
		return bossPower > 0
	end
	return bossPower / playerPower > ZoneGoals.TOO_STRONG_RATIO
end

return ZoneGoals
