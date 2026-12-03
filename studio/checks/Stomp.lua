if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Stomp (M75-HZ, scripter B, 2026-12-02; m7.5-contract.md 3.1; evidence team/verification/m75-hazard-stampede.md). EDIT MODE, headless:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/Stomp.lua")
-- The pure half of Big Stomp (hazard 7) on the contract's track (home = world (206, lane top, 1451) from Config.Zones, never typed):
--   T  timing: print k's windows (shadow [0, 0.9), foot down [0.9, 1.4), lifted to 3.6), gate side first, 1.2 s apart, 3.6 s cycle
--   V  volumes(7): only down prints, each the print's box 12 x 8 x foot_h 6 up from the lane, at the contract's world centres
--   B  hit box: the print's centre is a hit only while down; above foot_h, beside the print, in the shadow: never; the tolerance rule
--      (toleranceFor(Carry.speed)) as every hazard, with the effective hit area at 27 / 45 / 56.25 / 80 studs/s printed as INFO
--   W  the clear lane: every 0.05 s over two cycles, every 0.5 stud along the reach: at most one print per slice, a clear stretch of
--      at least MIN_WAY everywhere, 24 of 36 studs clear at every slice (summed), and clearWidth >= 24 at the side prints' slices
--   R  reach / strip: reach(7) = 14 (inside the 30-stud throat), inStripId covers the prints, IDS stays the six, STOMP_ID = 7
--   C  the client half: Controllers/Hazards poses id 7 from Shared/Hazards.stompState and Clock (source scan); stompFootLift lands at warn_s
--   M  the real Hazard_7 model (builder, M75-WORLD), wherever it is: HazardId 7, TrackHome = (206, y, 1451), LaneWidth 36, Print_k pads at
--      the contract's centres within 0.05, Shadow_k, Foot_k (each with Shin, Knee, Thigh; no static Leg since 2026-12-03), nothing collides, parked under ServerStorage.FlagWorld.ZONE7 (FAIL until built)
local RS = game:GetService("ReplicatedStorage")
local CS = game:GetService("CollectionService")
local SH = require(RS.Shared.Hazards)
local Config = require(RS.Shared.Config)
local H = Config.Hazards
local S = H.STOMP
local passes, fails = 0, 0
local function check(label, ok, detail)
	ok = ok == true
	if ok then passes += 1 else fails += 1 end
	print(("%s Stomp %s%s"):format(ok and "PASS" or "FAIL", label, detail ~= nil and (" | " .. tostring(detail)) or ""))
end
local function info(s) print("INFO Stomp " .. s) end
local function near(a, b, t) return math.abs(a - b) <= (t or 1e-6) end

local Z = Config.Zones
local Z7 = #Z.Z7.ZONE_MIX
local HOME = Vector3.new(Z.LANE.origin.X, 0.2, Z.gateZ(Z7) + SH.THROAT_LEN / 2)
local track = SH.makeTrack(CFrame.new(HOME), nil, SH.LANE_WIDTH)
local ID = SH.STOMP_ID

-- ---------------------------------------------------------------- T timing
do
	local expect = {
		{ k = 1, t = 0.0, st = "warn" }, { k = 1, t = 0.89, st = "warn" }, { k = 1, t = 0.91, st = "down" }, { k = 1, t = 1.39, st = "down" },
		{ k = 1, t = 1.41, st = "up" }, { k = 1, t = 3.59, st = "up" }, { k = 1, t = 3.61, st = "warn" },
		{ k = 2, t = 1.19, st = "up" }, { k = 2, t = 1.21, st = "warn" }, { k = 2, t = 2.11, st = "down" }, { k = 2, t = 2.61, st = "up" },
		{ k = 3, t = 2.41, st = "warn" }, { k = 3, t = 3.31, st = "down" }, { k = 3, t = 3.81, st = "up" }, { k = 3, t = 0.1, st = "down" },
	}
	local bad = {}
	for _, e in ipairs(expect) do
		local st = SH.stompState(e.k, e.t)
		if st ~= e.st then table.insert(bad, ("k%d t%.2f %s~=%s"):format(e.k, e.t, st, e.st)) end
	end
	check("T1 windows: print 1 shadow 0-0.9, down 0.9-1.4, up to 3.6; print 2 from 1.2, print 3 from 2.4 (gate side first); cycle 3.6", #bad == 0 and near(SH.stompCycle(), 3.6), #bad > 0 and table.concat(bad, ", ") or nil)
	-- duty: over a cycle each print is down exactly down_s and warns exactly warn_s, and the down windows never overlap in time by more than one print
	local down, warn, maxDown = { 0, 0, 0 }, { 0, 0, 0 }, 0
	local dt = 0.001
	for i = 0, 3599 do
		local t = i * dt + 0.0005
		local n = 0
		for k = 1, 3 do
			local st = SH.stompState(k, t)
			if st == "down" then down[k] += dt; n += 1 elseif st == "warn" then warn[k] += dt end
		end
		maxDown = math.max(maxDown, n)
	end
	local ok = true
	for k = 1, 3 do if not (near(down[k], S.down_s, 0.003) and near(warn[k], S.warn_s, 0.003)) then ok = false end end
	check("T2 each print warns 0.9 s then is down 0.5 s once per 3.6 s; at most one foot down at a time", ok and maxDown == 1, ("down %.3f/%.3f/%.3f, max at once %d"):format(down[1], down[2], down[3], maxDown))
	-- every down window is preceded by its own shadow (the shadow teaches it)
	local preceded = true
	for k = 1, 3 do
		local start = (k - 1) * S.step_s + S.warn_s
		if SH.stompState(k, start - 0.01) ~= "warn" or SH.stompState(k, start + 0.01) ~= "down" then preceded = false end
	end
	check("T3 every foot-down starts the instant its shadow ends (warn -> down at warn_s, no gap, no hit while warning)", preceded)
end

-- ---------------------------------------------------------------- V volumes
do
	local WANT = { { 218, 1441 }, { 206, 1451 }, { 194, 1461 } }
	local ok, det = true, {}
	for k = 1, 3 do
		local t = (k - 1) * S.step_s + S.warn_s + 0.25
		local vols = SH.volumes(ID, track, t)
		local v = vols[1]
		local w = v and SH.toWorld(track, v).Position
		local good = #vols == 1 and v.tile == k and v.shape == "box" and near(v.ha, 6) and near(v.hl, 4) and near(v.hy, 3) and near(v.y, 3)
			and near(w.X, WANT[k][1], 0.05) and near(w.Z, WANT[k][2], 0.05)
		if not good then ok = false end
		table.insert(det, ("k%d %s"):format(k, w and ("(%.2f, %.2f)"):format(w.X, w.Z) or "none"))
	end
	check("V1 a down print is ONE box 12 across x 8 along x 6 up from the lane at world (218,1441) / (206,1451) / (194,1461)", ok, table.concat(det, " "))
	local empty = #SH.volumes(ID, track, 0.3) == 0 or (#SH.volumes(ID, track, 0.3) == 1 and SH.volumes(ID, track, 0.3)[1].tile == 3)
	local warnOnly = true
	for i = 0, 359 do
		local t = i * 0.01
		for _, v in ipairs(SH.volumes(ID, track, t)) do
			if SH.stompState(v.tile, t) ~= "down" then warnOnly = false end
		end
	end
	check("V2 a print in its shadow or lifted has no volume (only down prints are solid)", empty and warnOnly)
	check("V3 home is Config.Zones.gateZ(7) + THROAT_LEN / 2 = 1451 on the lane centre X 206 (no typed coordinate)", near(HOME.Z, 1451) and near(HOME.X, 206), ("%.1f, %.1f"):format(HOME.X, HOME.Z))
end

-- ---------------------------------------------------------------- B hit box
do
	local function root(a, l, up) return HOME + track.across * a + track.along * l + Vector3.yAxis * (SH.ROOT_TO_FEET + (up or 0)) end
	local tDown = S.step_s + S.warn_s + 0.2 -- print 2 down
	local tWarn = S.step_s + 0.3 -- print 2 in its shadow
	local tUp = S.step_s + S.warn_s + S.down_s + 0.3
	check("B1 standing on print 2's centre: a hit while down (tolerance 0 and the base carry's 2.25)", SH.hitsId(ID, track, root(0, 0), tDown, 0) and SH.hitsId(ID, track, root(0, 0), tDown, H.toleranceFor(27)))
	check("B2 standing on print 2's centre: never a hit in its shadow or lifted", not SH.hitsId(ID, track, root(0, 0), tWarn, 0) and not SH.hitsId(ID, track, root(0, 0), tUp, 0))
	-- the shared body test is a capsule (BODY_RADIUS round the segment, up and down too): with no tolerance the box reaches foot_h + 1.25
	check("B3 the box is foot_h (6) tall: feet 6.1 up is no hit at the base carry's tolerance, feet foot_h + BODY_RADIUS + 0.1 up no hit even at tolerance 0, feet 5 up a hit",
		not SH.hitsId(ID, track, root(0, 0, S.foot_h + 0.1), tDown, H.toleranceFor(27)) and not SH.hitsId(ID, track, root(0, 0, S.foot_h + SH.BODY_RADIUS + 0.1), tDown, 0)
			and SH.hitsId(ID, track, root(0, 0, S.foot_h - 1), tDown, 0))
	check("B4 beside the print by more than the body radius: not a hit", not SH.hitsId(ID, track, root(6 + SH.BODY_RADIUS + 0.05, 0), tDown, 0) and not SH.hitsId(ID, track, root(0, 4 + SH.BODY_RADIUS + 0.05), tDown, 0))
	-- the shared rule: hit when the body is more than toleranceFor(speed) inside; the tolerance edge as Hazards a
	local tol = H.toleranceFor(27)
	local edge = 6 + SH.BODY_RADIUS - tol
	check(("B5 tolerance edge at 27 studs/s (%.2f): 0.1 shallower than the tolerance is not a hit, 0.1 deeper is"):format(tol), not SH.hitsId(ID, track, root(edge + 0.1, 0), tDown, tol) and SH.hitsId(ID, track, root(edge - 0.1, 0), tDown, tol))
	-- M75-SEC L2 (TEAM CALL M75-HZ-5): Systems/Hazards caps hazard 7's slack at STOMP.tol_max, so a pack carrier at the 80 clamp is still hit
	local cap = math.min(H.toleranceFor(80), S.tol_max or math.huge)
	local n80 = 0
	for a = -8, 8, 0.25 do for l = -6, 6, 0.25 do if SH.hitsId(ID, track, root(a, l), tDown, cap) then n80 += 1 end end end
	check(("B6 a carrier at 80 studs/s inside the print at foot-down is HIT: hazard 7's tolerance min(toleranceFor(80) %.2f, tol_max %s) = %.2f; hit area %.1f sq studs (> 0)"):format(H.toleranceFor(80), tostring(S.tol_max), cap, n80 * 0.0625),
		S.tol_max == 3 and cap == 3 and SH.hitsId(ID, track, root(0, 0), tDown, cap) and n80 > 0)
	-- INFO: how big the effective hit area is at each carry speed (the shared rule, unchanged for this hazard)
	for _, sp in ipairs({ 27, 45, 56.25, 80 }) do
		local tl = H.toleranceFor(sp)
		local n, tot = 0, 0
		for a = -8, 8, 0.25 do
			for l = -6, 6, 0.25 do
				tot += 1
				if SH.hitsId(ID, track, root(a, l), tDown, tl) then n += 1 end
			end
		end
		info(("hit area at %.2f studs/s (tolerance %.2f): %.1f sq studs of the 96 of a print"):format(sp, tl, n * 0.0625))
	end
end

-- ---------------------------------------------------------------- W the clear lane
do
	local R = SH.reach(ID) + SH.BODY_RADIUS
	local minW, at = math.huge, ""
	local minSum, atSum = math.huge, ""
	local maxPerSlice, sideMin = 0, math.huge
	local t = 0
	while t < 2 * SH.stompCycle() do
		local vols = SH.volumes(ID, track, t)
		local l = -R
		while l <= R do
			local w = SH.clearWidth(ID, track, t, l, 0.25)
			if w < minW then minW, at = w, ("t=%.2f l=%.1f"):format(t, l) end
			-- prints whose along range holds this slice
			local n, covered = 0, 0
			for _, v in ipairs(vols) do
				if math.abs(l - v.l) < v.hl then n += 1; covered += 2 * v.ha end
			end
			maxPerSlice = math.max(maxPerSlice, n)
			if SH.LANE_WIDTH - covered < minSum then minSum, atSum = SH.LANE_WIDTH - covered, ("t=%.2f l=%.1f"):format(t, l) end
			for _, v in ipairs(vols) do
				if v.tile ~= 2 and math.abs(l - v.l) < v.hl - 0.5 then sideMin = math.min(sideMin, w) end
			end
			l += 0.5
		end
		t += 0.05
	end
	check(("W1 always a way through: the narrowest clear stretch over two cycles >= MIN_WAY %d"):format(H.MIN_WAY), minW >= H.MIN_WAY, ("%.2f studs at %s"):format(minW, at))
	check("W2 never two prints on one along slice; 24 of the 36 studs clear at every slice and moment", maxPerSlice <= 1 and minSum >= 24, ("max per slice %d, least clear %.1f at %s"):format(maxPerSlice, minSum, atSum))
	check("W3 at a side print's slice the open side is one clear stretch of about 24 (clearWidth, body-wide steps)", sideMin >= 23.5 and sideMin < math.huge, ("%.2f"):format(sideMin))
end

-- ---------------------------------------------------------------- R reach, strip, ids
do
	check("R1 reach(7) = 14 (prints span along -14..14 inside the 30-stud throat)", near(SH.reach(ID), 14) and SH.reach(ID) < SH.THROAT_LEN / 2)
	local inS = SH.inStripId(ID, track, HOME + Vector3.new(0, SH.ROOT_TO_FEET, 0)) and SH.inStripId(ID, track, HOME + track.along * 13 + Vector3.new(12, SH.ROOT_TO_FEET, 0))
	local outS = not SH.inStripId(ID, track, HOME + track.along * 17 + Vector3.new(0, SH.ROOT_TO_FEET, 0))
	check("R2 inStripId(7) covers every print and nothing 17 studs along (the room or zone 6 past the wall)", inS and outS)
	check("R3 Hazards.IDS stays the six; STOMP_ID = 7 (contract 1.1)", #SH.IDS == 6 and SH.IDS[6] == 6 and ID == 7)
	check("R4 Config.Hazards.toleranceFor caps at 80 (the Stampede's clamp): toleranceFor(93.75) = toleranceFor(80)", H.toleranceFor(93.75) == H.toleranceFor(80))
end

-- ---------------------------------------------------------------- C the client half (source)
do
	local SPS = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
	local c = SPS and SPS:FindFirstChild("Controllers") and SPS.Controllers:FindFirstChild("Hazards")
	local src = (c and c:IsA("ModuleScript")) and c.Source or ""
	check("C1 Controllers/Hazards poses id 7 (STOMP_ID) from Shared/Hazards.stompState and the shared Clock (Clock.now)",
		src:find("STOMP_ID", 1, true) ~= nil and src:find("stompState", 1, true) ~= nil and src:find("Clock.now()", 1, true) ~= nil and src:find("Foot_", 1, true) ~= nil and src:find("Shadow_", 1, true) ~= nil)
	-- the foot's motion (the function the client poses with) lands exactly at warn_s and is up before the next shadow
	local f = SH.stompFootLift
	local ok = src:find("stompFootLift", 1, true) ~= nil and near(f(0), S.up_y) and f(S.warn_s - 0.3) == S.up_y and f(S.warn_s - 0.01) > 0 and f(S.warn_s) == 0
		and f(S.warn_s + S.down_s - 0.01) == 0 and f(S.warn_s + S.down_s + 0.1) > 0 and near(f(S.warn_s + S.down_s + S.rise_s + 0.01), S.up_y)
	check("C2 the foot is lifted (up_y) in the early shadow, touches the print at warn_s exactly, stays down_s, is up again before the next shadow", ok)
end

-- ---------------------------------------------------------------- M the real model
do
	local model
	for _, m in ipairs(CS:GetTagged("HFB_Hazard")) do
		if m:GetAttribute("HazardId") == 7 and m.Name ~= "_HZ7Stand" then model = m end
	end
	check("M1 Hazard_7 exists (tag HFB_Hazard, HazardId 7; builder M75-WORLD)", model ~= nil, model and model:GetFullName() or "not built yet")
	if model then
		-- REL75-WORLD-1 (2026-12-03): the place is saved with every Live flag's world shown (studio/LiveWorld.lua), so with ZONE7 Live the
		-- model stands in Workspace.FlagWorld.ZONE7; with ZONE7 not Live it is parked in ServerStorage.FlagWorld.ZONE7 (never anywhere else)
		local fw = game:GetService("ServerStorage"):FindFirstChild("FlagWorld")
		local parked = fw and fw:FindFirstChild("ZONE7") and model:IsDescendantOf(fw.ZONE7)
		local wsFw = workspace:FindFirstChild("FlagWorld")
		local shown = wsFw and wsFw:FindFirstChild("ZONE7") and model:IsDescendantOf(wsFw.ZONE7)
		local liveZ7 = (require(game:GetService("ReplicatedStorage").Shared.Config) :: any).Features.configured("ZONE7", "Live")
		check("M2 in edit mode under FlagWorld.ZONE7: Workspace while ZONE7 is Live (the saved place, REL75-WORLD-1), else ServerStorage",
			(liveZ7 and shown == true) or (not liveZ7 and parked == true and not model:IsDescendantOf(workspace)), model:GetFullName())
		local th = model:GetAttribute("TrackHome")
		check("M3 TrackHome = CFrame at (206, lane top, 1451) within 0.05; LaneWidth 36", typeof(th) == "CFrame" and near(th.Position.X, 206, 0.05) and near(th.Position.Z, 1451, 0.05) and model:GetAttribute("LaneWidth") == 36, tostring(th))
		local tr = typeof(th) == "CFrame" and SH.trackOf(model) or track
		local padsOk, det = true, {}
		for k = 1, 3 do
			local pad = model:FindFirstChild("Print_" .. k, true)
			local foot = model:FindFirstChild("Foot_" .. k, true)
			local sh = model:FindFirstChild("Shadow_" .. k, true)
			local want = tr.home.Position + tr.across * S.ACROSS[k] + tr.along * S.ALONG[k]
			local cf, size
			if pad and pad:IsA("BasePart") then cf, size = pad.CFrame, pad.Size elseif pad and pad:IsA("Model") then cf, size = pad:GetBoundingBox() end
			local good = cf ~= nil and near(cf.Position.X, want.X, 0.05) and near(cf.Position.Z, want.Z, 0.05)
				and near(math.max(size.X, size.Z), math.max(S.print_across, S.print_along), 0.05) and near(math.min(size.X, size.Z), math.min(S.print_across, S.print_along), 0.05)
				and pad:GetAttribute("Print") == k and foot ~= nil and sh ~= nil
			if not good then padsOk = false end
			table.insert(det, ("k%d %s"):format(k, cf and ("(%.2f, %.2f) %.1fx%.1f"):format(cf.Position.X, cf.Position.Z, size.X, size.Z) or "missing"))
		end
		check("M4 Print_1..3 pads at the contract's centres within 0.05, 12 x 8, attribute Print = k; Foot_k and Shadow_k present", padsOk, table.concat(det, " "))
		local collide = {}
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d.CanCollide then table.insert(collide, d.Name) end
		end
		local legsOk, legWhy = true, {}
		for k = 1, 3 do
			local foot = model:FindFirstChild("Foot_" .. k)
			for _, nm in ipairs({ "Shin", "Knee", "Thigh" }) do
				if not (foot and foot:FindFirstChild(nm) and foot[nm]:IsA("BasePart")) then legsOk = false; table.insert(legWhy, ("Foot_%d.%s missing"):format(k, nm)) end
			end
		end
		local oldLeg = {}
		for _, d in ipairs(model:GetDescendants()) do if d.Name == "Leg" or d.Name == "LegBand" then table.insert(oldLeg, d:GetFullName()) end end
		check("M5 each Foot_k carries its own leg (Shin, Knee, Thigh), no part named Leg in Hazard_7 (changed 2026-12-03); nothing of Hazard_7 collides", legsOk and #oldLeg == 0 and #collide == 0, (#collide > 0 and table.concat(collide, ",")) or (#oldLeg > 0 and table.concat(oldLeg, ",")) or table.concat(legWhy, ","))
	end
end

print(("Stomp: %s, %d passed, %d failed"):format(fails == 0 and "PASS" or "FAIL", passes, fails))
