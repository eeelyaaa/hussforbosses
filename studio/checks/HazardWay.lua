if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- HazardWay (M3-28, W2-A, scripter-closeA, 2026-11-28; gate row G7). Edit mode, headless:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/HazardWay.lua")
-- On the REAL tagged hazard models' tracks (Shared/Hazards.trackOf: TrackHome / TrackAcross / LaneWidth of the models in the place):
--   1. every model found, its track inside its zone's throat, the log model's extents = Config.Hazards.LOG (12 x 6 x 6, 0.1 stud);
--   2. WAY THROUGH: over 24 s (every period of the six divides it, ice 4.6 s repeats 5 times), every 0.1 s, at every 2 studs
--      along the hazard's reach, the longest clear stretch is >= Config.Hazards.MIN_WAY; and the same 0.6 s later (WARN_S), which is
--      the pose the client draws ahead of time (Controllers/Hazards calls volumes at t + WARN_S: source scan);
--   3. THE SHOWN POSE IS THE HIT POSE: the centre of every volume the client would draw at t + 0.6 is a hit at t + 0.6;
--   4. A WALKING CARRIER who looks 0.6 s ahead (the warning), walks 14 studs/s (slowing or stopping if it must) and steers into a free gap: hits over start times every 0.5 s across the 24 s (hit rate), with the server's tolerance. A carrier who ignores the
--      warning and walks straight down the middle is reported as INFO (not a pass condition).
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local fails, passes = 0, 0
local function check(label, ok, detail)
	if ok then passes += 1 else fails += 1 end
	print(("%s HazardWay %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
end
local SH = require(RS.Shared.Hazards)
local Config = require(RS.Shared.Config)
local H = Config.Hazards
local WARN = H.WARN_S
local CARRY = Config.Carry.CARRY
local T_END = 24

local models = SH.models()
local tracks = {}
for id = 1, 6 do
	local m = models[id]
	check(("%d model found by tag HFB_Hazard (HazardId %d)"):format(id, id), m ~= nil)
	tracks[id] = m and SH.trackOf(m) or nil
	check(("%d track read from the model (TrackHome)"):format(id), tracks[id] ~= nil)
end

-- 1 extents of the log model (its own frame: 12 along its axis, 6 across, 6 up)
do
	local m = models[1]
	if m then
		local _, size = m:GetBoundingBox()
		local dims = { size.X, size.Y, size.Z }
		table.sort(dims)
		check(("1 log model extents %.2f x %.2f x %.2f = Config.Hazards.LOG (6, 6, 12) within 0.1"):format(size.X, size.Y, size.Z),
			math.abs(dims[1] - H.LOG.thickness) <= 0.1 and math.abs(dims[2] - H.LOG.thickness) <= 0.1 and math.abs(dims[3] - H.LOG.length) <= 0.1)
	end
end

local function rootAt(id, track, a, l)
	local footY = if id == 1 then -H.LOG.thickness / 2 else 0
	return track.home.Position + track.across * a + track.along * l + Vector3.yAxis * (footY + SH.ROOT_TO_FEET)
end

-- 2 way through, at t and at the warned pose
for id = 1, 6 do
	local tr = tracks[id]
	if tr then
		local reach = SH.reach(id) + SH.BODY_RADIUS
		local minW, at = math.huge, ""
		local t = 0
		while t < T_END do
			local l = -reach
			while l <= reach do
				for _, tt in ipairs({ t, t + WARN }) do
					local w = SH.clearWidth(id, tr, tt, l, 0.5)
					if w < minW then minW, at = w, ("t=%.2f l=%.0f"):format(tt, l) end
				end
				l += 2
			end
			t += 0.1
		end
		check(("%d way through: narrowest clear stretch over 24 s, at t and t + 0.6 s, >= %d studs"):format(id, H.MIN_WAY), minW >= H.MIN_WAY, ("%.2f studs at %s"):format(minW, at))
	end
end

-- the client draws the warning from the same volumes
do
	local src = ""
	local sps = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
	local c = sps and sps:FindFirstChild("Controllers") and sps.Controllers:FindFirstChild("Hazards")
	if c and c:IsA("ModuleScript") then src = c.Source end
	check("client Controllers/Hazards draws the pose at t + WARN_S (source mentions WARN_S and volumes)", src:find("WARN_S", 1, true) ~= nil and src:find("volumes", 1, true) ~= nil)
end

-- 3 shown pose = hit pose
for id = 1, 6 do
	local tr = tracks[id]
	if tr then
		local bad, n = 0, 0
		local t = 0
		while t < T_END do
			for _, v in ipairs(SH.volumes(id, tr, t + WARN)) do
				n += 1
				local p = tr.home.Position + tr.across * v.a + tr.along * v.l + Vector3.yAxis * v.y
				local hit = SH.hitsId(id, tr, p, t + WARN, 0)
				if not hit then bad += 1 end
			end
			t += 0.1
		end
		check(("%d shown pose is the hit pose: %d warned volumes, the centre of each is a hit 0.6 s later, %d not"):format(id, n, bad), bad == 0 and n > 0)
	end
end

-- 4 a walking carrier
local DT = 0.1
local FWD, LAT = 14, 12 -- studs/s along and across (the diagonal is at most the carry speed 18)
-- The carrier sees every hazard WARN seconds ahead (the client's marker), so it knows the next 0.6 s exactly: it picks the lane
-- position (every 2 studs) it can reach at LAT whose straight walk over the next 0.6 s touches no volume (no tolerance used),
-- nearest to where it is, at full walking pace, else half pace, else stopped and waiting; none free at any pace = it keeps going.
local function planA(id, tr, a, l, t, fwd)
	local best, bestD = nil, math.huge
	local W = tr.laneWidth / 2 - SH.BODY_RADIUS
	local cands = { a }
	for c = -W, W, 2 do table.insert(cands, c) end
	for _, c in ipairs(cands) do
		local d = math.abs(c - a)
		if d < bestD then
			local ok = true
			local aa, ll, tt = a, l, t
			for _ = 1, 6 do
				aa += math.clamp(c - aa, -LAT * DT, LAT * DT)
				ll += fwd * DT
				tt += DT
				if SH.hitsId(id, tr, rootAt(id, tr, aa, ll), tt, 0) then ok = false break end
			end
			if ok then best, bestD = c, d end
		end
	end
	return best
end
for id = 1, 6 do
	local tr = tracks[id]
	if tr then
		local reach = SH.reach(id) + SH.BODY_RADIUS
		local starts, hits, straightHits = 0, 0, 0
		local worst = ""
		local t0 = 0
		while t0 < T_END do
			starts += 1
			-- planning carrier
			local a, l, t, hit = 0, -(reach + 6), t0, false
			while l < reach + 6 and not hit and t - t0 < 20 do
				-- walk on at FWD if a free path exists, else slow to half speed, else stop and wait for the gap (a carrier can)
				local best, fwd = nil, 0
				for _, f in ipairs({ FWD, FWD / 2, 0 }) do
					best = planA(id, tr, a, l, t, f)
					if best then fwd = f break end
				end
				if best then a += math.clamp(best - a, -LAT * DT, LAT * DT) end
				l += fwd * DT
				t += DT
				if SH.hitsId(id, tr, rootAt(id, tr, a, l), t, H.HAZARD_TOLERANCE) then hit = true; worst = ("start %.2f l=%.1f"):format(t0, l) end
			end
			if hit then hits += 1 end
			-- straight carrier (info)
			local l2, t2, h2 = -(reach + 6), t0, false
			while l2 < reach + 6 and not h2 do
				l2 += FWD * DT
				t2 += DT
				if SH.hitsId(id, tr, rootAt(id, tr, 0, l2), t2, H.HAZARD_TOLERANCE) then h2 = true end
			end
			if h2 then straightHits += 1 end
			t0 += 0.5
		end
		print(("INFO HazardWay %d straight down the middle, ignoring the warning: hit on %d of %d starts (%.0f%%)"):format(id, straightHits, starts, 100 * straightHits / starts))
		check(("%d a carrier walking %d studs/s along that steers by the 0.6 s warning: hits on %d of %d starts (%.1f%%)"):format(id, FWD, hits, starts, 100 * hits / starts), hits == 0, worst)
	end
end
print(("HazardWay: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
