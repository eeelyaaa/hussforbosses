--!strict
-- Shared/Roam: leg math for roaming bosses, the same on server and client (F5; M3-FC-1 contract section 1; filled by
-- M3-F1-1+F5-1). It replaced Shared/Patrol (the M2 ping-pong), deleted with the pads at the M3 W3 integration. Pure: no services, no yields (Random and CFrame only).
--
-- A leg is the Zones.Roam payload entry: { id, a: Vector3 from, b: Vector3 to, t: walk start (server time, after the
-- turn), s: speed studs/s (0 = standing at a), p: pause end at b, e?: life end, f?: held by a fight, x?: gone }.
-- A held leg (f = true) has s = 0 and stands at a; b - a (0.05 stud) points at the roamer's most recent fighter, so
-- Roam.heading(leg) is the way it faces. M5 W1-FIX: a NOTICE leg (n = true) is the same shape (s = 0, standing at a, b - a
-- 0.05 stud toward the player it noticed; Systems/Roam, Config.Zones.ROAM.NOTICE), ending at p. Position at server time T is Roam.at(leg, T): the server's Fight.Start range
-- test and the client's drawing read the same function, so nothing is replicated per frame.
--
-- A rect is one zone's roam area: { cf: CFrame (centre on the ground, Y up), halfX: number (across), halfZ: number
-- (along) } (Systems/Roam builds it from the zone's HFB_RoamArea box, or from Config.Zones.REGION + ROAM.FALLBACK).
-- A block is a keep-out box: { cf: CFrame, halfX: number, halfZ: number } (HFB_RoamBlock parts, footprint + pad).
local Roam = {}

-- Server time the walk reaches b.
function Roam.legEnd(leg: any): number
	if leg.s <= 0 then
		return leg.t
	end
	return leg.t + (leg.b - leg.a).Magnitude / leg.s
end

-- Position at server time `now`: a before t (and while standing), the lerp while walking, b after.
function Roam.at(leg: any, now: number): Vector3
	if leg.s <= 0 or now <= leg.t then
		return leg.a
	end
	local tEnd = Roam.legEnd(leg)
	if now >= tEnd then
		return leg.b
	end
	return leg.a:Lerp(leg.b, (now - leg.t) / (tEnd - leg.t))
end

-- Unit flat heading of a leg (for BossMoves.walk); nil when a and b coincide.
function Roam.heading(leg: any): Vector3?
	local d = Vector3.new(leg.b.X - leg.a.X, 0, leg.b.Z - leg.a.Z)
	if d.Magnitude < 1e-3 then
		return nil
	end
	return d.Unit
end

-- Is it walking at `now` (between t and the leg's end, speed > 0)?
function Roam.walking(leg: any, now: number): boolean
	return leg.s > 0 and now > leg.t and now < Roam.legEnd(leg) and not leg.f
end

-- ---------------------------------------------------------------- fight range (server and client agree)
-- The boss's ground half-extent: half the larger flat side of its box (a roamer turns, so the larger side counts).
function Roam.groundHalf(sizeX: number, sizeZ: number, scale: number?): number
	return math.max(sizeX, sizeZ) / 2 * (scale or 1)
end

-- FIGHT_RANGE (D 2.4): ground half-extent + ROAM.FIGHT_RANGE_PAD. The client shows FIGHT and the ring inside it; the
-- server allows ROAM.SLACK more (Systems/Fight start entry).
function Roam.range(groundHalf: number, rangePad: number): number
	return groundHalf + rangePad
end

-- ---------------------------------------------------------------- the roam area
-- djb2 over the bytes, kept below 2^24 so it is exact in a double on both sides (a roamer's seed).
function Roam.hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 16777216
	end
	return h
end

-- A point of the rect from u, v in [-1, 1] (u across, v along), on the ground.
function Roam.point(rect: any, u: number, v: number): Vector3
	return (rect.cf :: CFrame):PointToWorldSpace(Vector3.new(u * rect.halfX, 0, v * rect.halfZ))
end

-- Is p (flat) inside the rect grown by `grow` studs (negative shrinks)?
function Roam.inRect(rect: any, p: Vector3, grow: number?): boolean
	local g = grow or 0
	local l = (rect.cf :: CFrame):PointToObjectSpace(p)
	return math.abs(l.X) <= rect.halfX + g + 1e-6 and math.abs(l.Z) <= rect.halfZ + g + 1e-6
end

-- Does the flat segment p -> q touch the block (Liang-Barsky in the block's frame)?
function Roam.segmentHits(block: any, p: Vector3, q: Vector3): boolean
	local cf = block.cf :: CFrame
	local a = cf:PointToObjectSpace(p)
	local b = cf:PointToObjectSpace(q)
	local t0, t1 = 0, 1
	local dx, dz = b.X - a.X, b.Z - a.Z
	local function clip(pp: number, qq: number): boolean
		if math.abs(pp) < 1e-9 then
			return qq >= 0
		end
		local r = qq / pp
		if pp < 0 then
			if r > t1 then
				return false
			end
			if r > t0 then
				t0 = r
			end
		else
			if r < t0 then
				return false
			end
			if r < t1 then
				t1 = r
			end
		end
		return true
	end
	return clip(-dx, a.X + block.halfX) and clip(dx, block.halfX - a.X) and clip(-dz, a.Z + block.halfZ) and clip(dz, block.halfZ - a.Z)
end

function Roam.pointBlocked(blocks: { any }, p: Vector3): boolean
	for _, bl in ipairs(blocks) do
		if Roam.inRect(bl, p) then
			return true
		end
	end
	return false
end

-- Flat distance from point x to the segment p -> q (M5 W1-FIX: a leg never passes through a player).
function Roam.segDist(p: Vector3, q: Vector3, x: Vector3): number
	local dx, dz = q.X - p.X, q.Z - p.Z
	local len2 = dx * dx + dz * dz
	local k = if len2 > 1e-9 then math.clamp(((x.X - p.X) * dx + (x.Z - p.Z) * dz) / len2, 0, 1) else 0
	local cx, cz = p.X + dx * k - x.X, p.Z + dz * k - x.Z
	return math.sqrt(cx * cx + cz * cz)
end

-- Does the leg p -> q pass within `clear` studs of any of `avoid` (player roots)? (M5 W1-FIX)
function Roam.legNearAny(p: Vector3, q: Vector3, avoid: { Vector3 }?, clear: number?): boolean
	if not avoid or not clear or clear <= 0 then
		return false
	end
	for _, x in ipairs(avoid) do
		if Roam.segDist(p, q, x) < clear then
			return true
		end
	end
	return false
end

-- The next target (D 2.1): a random point of the rect at least P.MIN_LEG from `from`, at least P.TARGET_SPACING from
-- every other roamer's current target in the zone, outside every keep-out and with a straight leg that crosses none.
-- M5 W1-FIX: and (when `avoid` is given) a leg that passes no player root closer than `clear` studs: the waypoint is
-- steered away from players, so a path never goes through one.
-- P.TRIES draws; nil when none fits (the caller pauses again). rng: a Random.
function Roam.pickTarget(rng: Random, rect: any, from: Vector3, others: { Vector3 }, blocks: { any }, P: any, avoid: { Vector3 }?, clear: number?): Vector3?
	for _ = 1, P.TRIES do
		local q = Roam.point(rect, rng:NextNumber(-1, 1), rng:NextNumber(-1, 1))
		local ok = Vector3.new(q.X - from.X, 0, q.Z - from.Z).Magnitude >= P.MIN_LEG
		if ok then
			for _, o in ipairs(others) do
				if Vector3.new(q.X - o.X, 0, q.Z - o.Z).Magnitude < P.TARGET_SPACING then
					ok = false
					break
				end
			end
		end
		if ok then
			for _, bl in ipairs(blocks) do
				if Roam.segmentHits(bl, from, q) then
					ok = false
					break
				end
			end
		end
		if ok and Roam.legNearAny(from, q, avoid, clear) then
			ok = false
		end
		if ok then
			return q
		end
	end
	return nil
end

-- A spawn point (D 2.3): a random point of the rect at least P.SPAWN_AWAY from every player root in `players` and
-- outside every keep-out; P.TRIES draws, else the draw farthest from the nearest player.
function Roam.pickSpawn(rng: Random, rect: any, players: { Vector3 }, blocks: { any }, P: any): Vector3
	local best, bestD = nil :: Vector3?, -math.huge
	for _ = 1, P.TRIES do
		local q = Roam.point(rect, rng:NextNumber(-1, 1), rng:NextNumber(-1, 1))
		if not Roam.pointBlocked(blocks, q) then
			local near = math.huge
			for _, pp in ipairs(players) do
				near = math.min(near, Vector3.new(q.X - pp.X, 0, q.Z - pp.Z).Magnitude)
			end
			if near >= P.SPAWN_AWAY then
				return q
			end
			if near > bestD then
				best, bestD = q, near
			end
		end
	end
	return best or Roam.point(rect, 0, 0)
end

-- The pause at a target for a tier band (P.PAUSE[band] = { lo, hi }, uniform).
function Roam.pause(rng: Random, P: any, band: any): number
	local r = P.PAUSE[band] or P.PAUSE[1]
	return rng:NextNumber(r[1], r[2])
end

-- The next leg after `prev` (pure given rng): it stands at prev.b until prev.p, turns for P.TURN_S, walks to the target
-- at `speed`, pauses. nil target = it stays where it is for another pause. Times chain from prev.p (never from the
-- server's tick), so every leg is a pure function of the one before it, its random draws and the others' targets.
-- avoid / clear (M5 W1-FIX): player roots the leg keeps `clear` studs from (pickTarget).
function Roam.nextLeg(rng: Random, prev: any, rect: any, others: { Vector3 }, blocks: { any }, P: any, speed: number, band: any, avoid: { Vector3 }?, clear: number?): any
	local from = prev.b
	local target = Roam.pickTarget(rng, rect, from, others, blocks, P, avoid, clear)
	local t = prev.p + P.TURN_S
	if not target then
		return { id = prev.id, a = from, b = from, t = t, s = 0, p = t + Roam.pause(rng, P, band), e = prev.e }
	end
	local leg = { id = prev.id, a = from, b = target :: Vector3, t = t, s = speed, p = 0, e = prev.e }
	leg.p = Roam.legEnd(leg) + Roam.pause(rng, P, band)
	return leg
end

return Roam
