--!strict
-- Config.ZoneGoals: the next-zone chip and "ZONE n READY" (requirements/roadmap/m7-spec.md 6.1 and 6.2; no strength warning, the manager 2026-12-02; contract
-- requirements/m7-contract.md section 3; numbers requirements/m7-numbers.md 1.5, which win). Thresholds are NOT copied here: zone n's
-- threshold is Config.Zones.POWER of its anchor (Ids.creature(n, 1)), or Config.Zones.Z7.POWER for the zone past the six; past the
-- last live zone the chip shows Config.Rebirth.REQUIRED[rebirths + 1]. No zone is locked: these are goals, not gates.
-- R0-2 stub (tech-lead); filled by scripter C, M7 W2 (2026-12-02). Flag ZONE_GOALS. Server: Systems/ZoneGoals. Client: Ui/ZoneGoal
-- reads the pure helpers below (the same answer on both sides).
local ZoneGoals = {}

ZoneGoals.FIRST_GOAL_ZONE = 2 -- zone 1 has no READY (the tutorial teaches it)
ZoneGoals.READY_FLAG = "ZoneReady" -- profile.flags["ZoneReady" .. n] = true, once per zone per player, ever
ZoneGoals.ARROW_S = 60 -- the guide arrow points at the gate until the player enters or this passes
ZoneGoals.WAIT_FOR = { "fight", "carry", "prompt" } -- READY waits for these to end; never in the tutorial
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
	if n > (zoneCount or C.Zones.count()) then -- M7.5: default the switch (6; 7 while ZONE7 is on)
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
	local count = zoneCount or C.Zones.count() -- M7.5: default the switch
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

return ZoneGoals
