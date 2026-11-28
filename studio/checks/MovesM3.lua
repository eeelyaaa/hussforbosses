if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F2-1 + M3-F3-1 play-mode check: walk, turn, pad extras, fight moves and the update/cull/cap rules of BossMoves, on CLONES of the
-- real Boss_<id> models (SetupBosses must have been run; the clones stand 800 studs up and are destroyed at the end). Not a loader-run
-- script (it needs Heartbeat): run it with the Studio MCP's run_script_in_play_mode (start_play) after a DevSync of src/.
-- The MCP call times out near 60 s, so the work is split (each call prints PASS/FAIL/INFO lines and returns them):
--   _G.M3_ONLY = { "z1_t1", "z2_t2", "z3_t3" }                       -- call 1: bosses 1 to 3 (about 30 s)
--   _G.M3_ONLY = { "z4_t4", "z5_t5", "z6_t6" }                       -- call 2: bosses 4 to 6
--   _G.M3_ONLY = {}; _G.M3_GLOBAL = true                             -- call 3: update rates, cull, caps, pad bag (about 15 s); _G.M3_CROWD = "z1_t1" is the model it clones
-- (set the _G values on the first line of the pasted script, then paste this file).
-- What it proves: every move resolves and passes Moves.check; walk, turn, the seven pad moves, guard, hits, signature, defeat and carry rock
-- play with no error and fire the onMove signal in order; the walk loop runs at the stride-matched rate (no sliding: |speed x T - stride| within the
-- spec's tolerance unless T is clamped); the turn follows the heading at no more than the turn rate and ends in idle; pad moves end in rest; idle
-- updates about 15 times a second at a random phase; nothing animates beyond the cutoff; the walker and pad caps hold.
local RS = game:GetService("RunService")
local RepS = game:GetService("ReplicatedStorage")
local Moves = require(RepS.Shared.Moves)
local Settings = require(RepS.Shared.Moves.Settings)
local BM = require(game.StarterPlayer.StarterPlayerScripts.Controllers.BossMoves)

local PAD_Y = 800
local ALL = { "z1_t1", "z2_t2", "z3_t3", "z4_t4", "z5_t5", "z6_t6" }
local BODY = { z1_t1 = 2, z2_t2 = 3, z3_t3 = 5, z4_t4 = 1, z5_t5 = 3, z6_t6 = 1 }
local ORDER = _G.M3_ONLY or ALL
local fails, LOG = 0, {}
local function P(k, s)
	local l = k .. " " .. s
	print(l)
	table.insert(LOG, l)
end
local function check(c, s)
	if not c then
		fails += 1
	end
	P(c and "PASS" or "FAIL", s)
end

local folder = Instance.new("Folder")
folder.Name = "M3Check"
folder.Parent = workspace

local function findSource(id)
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d.Name == "Boss_" .. id and d:FindFirstChild("Body") and not d:FindFirstAncestor("M3Check") then
			return d
		end
	end
end

local function spawnBoss(id, x, z)
	local src = findSource(id)
	if not src then
		return nil
	end
	local m = src:Clone()
	m.Name = "M3_" .. id
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Motor6D") then
			d.Transform = CFrame.identity
		end
	end
	m:PivotTo(CFrame.new(x, PAD_Y, z or 0))
	m.Parent = folder
	return m
end

local function lowest(m) -- the lowest corner of any part, from the pad
	local lo = 1e9
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local cf, h = p.CFrame, p.Size / 2
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						local y = cf:PointToWorldSpace(Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)).Y
						if y < lo then
							lo = y
						end
					end
				end
			end
		end
	end
	return lo - PAD_Y
end

local function yawOf(m)
	local lv = m.Body.CFrame.LookVector
	return math.deg(math.atan2(-lv.X, -lv.Z))
end
local function wrap(a)
	return (a + 180) % 360 - 180
end
local function rotate(v, deg)
	return CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(v)
end

local function isRest(pose)
	local function nearly(a, b)
		return math.abs(a - b) < 1e-4
	end
	for i = 1, 3 do
		if pose.p and not nearly(pose.p[i], 0) then
			return false
		end
		if pose.r and not nearly(wrap(pose.r[i]), 0) then
			return false
		end
	end
	local s = pose.s
	if type(s) == "number" then
		return nearly(s, 1)
	elseif type(s) == "table" then
		return nearly(s[1], 1) and nearly(s[2], 1) and nearly(s[3], 1)
	end
	return true
end

-- every group's last key (the largest t) is the rest pose: the move ends in rest
local function endsInRest(mv)
	local last = {}
	for _, k in ipairs(mv.keys) do
		for g, pose in pairs(k.pose) do
			if not last[g] or k.t >= last[g].t then
				last[g] = { t = k.t, pose = pose }
			end
		end
	end
	for g, e in pairs(last) do
		if not isRest(e.pose) then
			return false, g
		end
	end
	return true
end

local function inOrder(seq, want)
	local at = 1
	for _, s in ipairs(seq) do
		if s == want[at] then
			at += 1
			if at > #want then
				return true
			end
		end
	end
	return false
end

local function waitFor(f, timeout)
	local t = os.clock()
	while not f() and os.clock() - t < timeout do
		task.wait()
	end
	return f()
end

-- 2026-11-28: wait for the play session to settle first. The gate run started while the server was still starting up (long
-- frames), so the first boss of each call saw few updates in its 1.2 s window and the idle rate was measured on hitching frames.
do
	local good, t0, last = 0, os.clock(), os.clock()
	while good < 30 and os.clock() - t0 < 12 do
		RS.Heartbeat:Wait()
		local c = os.clock()
		good = (c - last < 0.025) and good + 1 or 0
		last = c
	end
	P("INFO", ("settled after %.1f s (%d frames in a row under 25 ms)"):format(os.clock() - t0, good))
end

local x = -120
-- ===== per boss ====================================================================================================
for _, id in ipairs(ORDER) do
	x += 30
	local bt = BODY[id]
	P("INFO", "---- " .. id .. " (body type " .. tostring(bt) .. ")")
	BM.setFocus(Vector3.new(x, PAD_Y, 0))
	BM.setQuality(3)

	-- 0. schema, names, rest endings
	local set = Moves.get(bt, id)
	local probs = Moves.check(set, id .. " set")
	local sig = Moves.sig(id)
	for _, pr in ipairs(Moves.check(sig or {}, id .. " signature", true)) do
		table.insert(probs, pr)
	end
	check(#probs == 0, id .. " schema (Moves.check): " .. (#probs == 0 and "0 problems" or table.concat(probs, "; ")))
	local missing = {}
	for _, n in ipairs(Moves.NAMES) do
		if not Moves.resolve(bt, id, n) then
			table.insert(missing, n)
		end
	end
	check(#missing == 0, id .. " resolves all " .. #Moves.NAMES .. " moves " .. table.concat(missing, ","))
	local badEnd = {}
	for _, n in ipairs({ "pad1", "pad2", "pad3", "pad4", "notice", "cheer", "enrageRoar" }) do
		local mv = Moves.resolve(bt, id, n)
		if mv then
			local okEnd, g = endsInRest(mv)
			if not okEnd then
				table.insert(badEnd, n .. "/" .. tostring(g))
			end
		end
	end
	check(#badEnd == 0, id .. " every pad, notice, cheer and roar move ends in rest: " .. table.concat(badEnd, ","))
	local walk = Moves.resolve(bt, id, "walk")
	check(walk and walk.loop and walk.length == 1.0 and walk.blendIn == 0.2, id .. " walk is a 1.0 s loop with blendIn 0.2")

	local m = spawnBoss(id, x)
	if not m then
		check(false, id .. ": Boss_" .. id .. " not found in the place (run studio/SetupBosses.lua)")
		continue
	end
	local H = m:GetAttribute("H") or 4
	for _, n in ipairs({ "attack", "lastHeart" }) do
		local g = BM.strikeGroup(m, n)
		check(m:FindFirstChild(g, true) ~= nil, ("%s %s strike group %s exists on the model"):format(id, n, g))
	end

	-- 1. stride: the cycle covers STRIDE_H x H studs, so the foot does not slide (speed 3, 4, 5; the clamps are listed)
	for _, sp in ipairs({ 3, 4, 5 }) do
		local T, clamped, stride = Settings.cycleLength(bt, H, sp)
		local err = math.abs(sp * T - stride) / stride
		if clamped then
			P("INFO", ("%s speed %d: T %.2f clamped (stride %.2f studs, the cycle covers %.2f)"):format(id, sp, T, stride, sp * T))
		else
			check(err <= Settings.STRIDE_TOLERANCE, ("%s speed %d: T %.2f covers %.2f studs, stride %.2f (off by %.0f percent, limit %.0f)"):format(id, sp, T, sp * T, stride, err * 100, Settings.STRIDE_TOLERANCE * 100))
		end
	end

	-- 2. walk, live
	local seq = {}
	local conn = BM.onMove:Connect(function(b, name, phase)
		if b == m then
			table.insert(seq, name .. ":" .. phase)
		end
	end)
	local heading = Vector3.new(1, 0, 0)
	local pos = m:GetPivot().Position
	local minY, minPhase, bodyLow = 1e9, nil, 1e9
	local sampling = true
	local frames = 0
	local hb = RS.Heartbeat:Connect(function()
		frames += 1
		if not sampling then
			return
		end
		local lo = lowest(m)
		if lo < minY then
			minY = lo
		end
		local _, _, _, _, ph = BM.baseInfo(m)
		local bl = m.Body.Position.Y - m.Body.Size.Y / 2 - PAD_Y
		if ph and bl < bodyLow then
			bodyLow, minPhase = bl, ph
		end
	end)
	local okWalk, errWalk = pcall(BM.walk, m, 4, heading)
	check(okWalk, id .. " BossMoves.walk runs: " .. tostring(errWalk))
	local nm, rate = BM.baseInfo(m)
	local T = Settings.cycleLength(bt, H, 4)
	check(nm == "walk" and rate and math.abs(rate - 1 / T) < 1e-6, ("%s walk loop plays at 1/T = %.3f (T %.2f at speed 4), got %s %s"):format(id, 1 / T, T, tostring(nm), tostring(rate)))
	local f0, c0, u0w = frames, os.clock(), select(4, BM.baseInfo(m)) or 0
	task.wait(1.2)
	P("INFO", ("%s walk window: %d Heartbeats in %.2f s, %d BossMoves updates of this boss, cull %s"):format(id, frames - f0, os.clock() - c0, (select(4, BM.baseInfo(m)) or 0) - u0w, tostring(select(3, BM.baseInfo(m)))))
	local steps = 0
	for _, s in ipairs(seq) do
		if s == "walk:step" then
			steps += 1
		end
	end
	check(steps >= math.floor(1.2 * (rate or 1) * 2) - 1 and steps >= 1, ("%s walk fired %d step events in 1.2 s (about %.1f expected)"):format(id, steps, 1.2 * (rate or 1) * 2))
	check(minY > -0.12 * H, ("%s walking: nothing under the pad (lowest corner %.2f studs, limit %.2f)"):format(id, minY, -0.12 * H))
	P("INFO", ("%s the Body's lowest point is at loop phase %.2f (contact is 0 or 0.5; the waddle shifts it; judge on screen)"):format(id, (minPhase or 0) / 1.0))
	-- speed change keeps the same loop (no restart, no pop)
	BM.walk(m, 5, heading)
	local nm2, rate2 = BM.baseInfo(m)
	check(nm2 == "walk" and math.abs(rate2 - 1 / Settings.cycleLength(bt, H, 5)) < 1e-6, id .. " a new speed retunes the same loop")

	-- 3. turn on the spot: the roam client stands the model at the heading each frame; BossMoves lags the drawn yaw
	local pivot = m:GetPivot()
	local yaw0 = yawOf(m)
	local heading2 = rotate(heading, 150)
	local target0 = math.deg(math.atan2(-heading.X, -heading.Z))
	local target1 = math.deg(math.atan2(-heading2.X, -heading2.Z))
	local ys, ts = {}, {}
	local turning = true
	local placeConn = RS.Heartbeat:Connect(function()
		if turning then
			BM.place(m, CFrame.lookAt(pos, pos + heading2))
			table.insert(ys, yawOf(m))
			table.insert(ts, os.clock())
		end
	end)
	BM.walk(m, 0, heading2)
	local startedStepping = BM.isPlaying(m, "walk")
	task.wait(1.6)
	turning = false
	placeConn:Disconnect()
	-- the turn rate over a 0.25 s window (2026-11-28 fix of the check): the drawn yaw changes only on the boss's own updates (30 Hz near,
	-- 15 far) while this samples every Heartbeat, so a frame-to-frame rate counted a whole update's turn over one short frame gap
	-- (2x at a steady 60 fps, far more when the server's frames bunch up: the 3894 deg/s of the first run). A 0.1 s window still
	-- read 25 to 35 percent high: it holds 3 or 4 of the 30 Hz steps depending on where its edges fall; 0.25 s holds 7 or 8
	local worst, worstRaw = 0, 0
	local j = 1
	for i = 2, #ys do
		local dyRaw = math.abs(wrap(ys[i] - ys[i - 1])) / math.max(ts[i] - ts[i - 1], 1e-3)
		worstRaw = math.max(worstRaw, dyRaw)
		while j < i and ts[i] - ts[j + 1] >= 0.25 do
			j += 1
		end
		if ts[i] - ts[j] >= 0.25 and ts[i] - ts[j] < 0.4 then
			local turned = 0
			for k = j + 1, i do
				turned += wrap(ys[k] - ys[k - 1])
			end
			worst = math.max(worst, math.abs(turned) / (ts[i] - ts[j]))
		end
	end
	P("INFO", ("%s turn: %d samples over %.2f s; frame-to-frame peak %.0f deg/s (not the turn rate)"):format(id, #ys, #ts > 1 and ts[#ts] - ts[1] or 0, worstRaw))
	local rateLimit = (H <= Settings.TURN_BIG_H) and Settings.TURN_RATE.small or Settings.TURN_RATE.big
	check(startedStepping, id .. " stopped with 150 degrees to turn: the walk loop keeps stepping in place")
	check(#ys > 5 and math.abs(wrap(ys[#ys] - target1)) < 4, ("%s the turn ends facing the heading (off by %.1f degrees)"):format(id, #ys > 0 and wrap(ys[#ys] - target1) or 999))
	check(worst <= rateLimit + 60, ("%s the drawn yaw never turns faster than %d degrees a second (+60 for the sway): worst %.0f"):format(id, rateLimit, worst))
	check(select(1, BM.current(m)) == "idle", id .. " after the turn the walk eased to idle: " .. tostring(select(1, BM.current(m))))
	BM.stop(m)
	m:PivotTo(pivot)

	-- 4. the pad extras, notice, cheer and the roar on the half idle
	BM.loop(m, "halfIdle", { pad = false })
	task.wait(0.2)
	for _, n in ipairs({ "pad1", "pad2", "pad3", "pad4", "notice", "cheer", "enrageRoar" }) do
		table.clear(seq)
		sampling, minY = true, 1e9
		local done = false
		local ok, err = pcall(BM.play, m, n, { onDone = function() done = true end, speed = 4, ryScale = n == "notice" and 0.6 or nil })
		waitFor(function() return done end, 2)
		local mv = Moves.resolve(bt, id, n)
		local beats = 0
		for _, s in ipairs(seq) do
			if s == n .. ":beat" then
				beats += 1
			end
		end
		local wantBeats = mv.beatsAt and #mv.beatsAt or 0
		check(ok and done and inOrder(seq, { n .. ":start", n .. ":end" }), ("%s %s plays and ends (start, end signalled; %s)"):format(id, n, tostring(err)))
		check(beats == wantBeats, ("%s %s fires %d beat events (move lists %d)"):format(id, n, beats, wantBeats))
		check(minY > -0.12 * H, ("%s %s keeps everything above the pad (lowest %.2f studs)"):format(id, n, minY))
		task.wait(0.05)
	end

	-- 5. the fight set over the guard: hits, signature, gloat, defeat, carry rock; the signal's order
	BM.stop(m)
	BM.loop(m, "guard")
	task.wait(0.2)
	for _, n in ipairs({ "hitGood", "hitPerfect", "hitBig", "attack", "lastHeart", "gloat" }) do
		table.clear(seq)
		local done, impact = false, false
		local wind = false
		local ok, err = pcall(BM.play, m, n, {
			onDone = function() done = true end, onImpact = function() impact = true end, onWindup = function() wind = true end,
			perfect = n == "hitPerfect",
		})
		waitFor(function() return done end, 2.5)
		local mv = Moves.resolve(bt, id, n)
		local want = { n .. ":start" }
		if n == "attack" or n == "lastHeart" then
			table.insert(want, n .. ":windup")
		end
		if mv.impactAt then
			table.insert(want, n .. ":impact")
		end
		if mv.impact2At then
			table.insert(want, n .. ":impact2")
		end
		table.insert(want, n .. ":end")
		check(ok and done and inOrder(seq, want), ("%s %s plays; signal order %s; got %s (%s)"):format(id, n, table.concat(want, ","), table.concat(seq, ","), tostring(err)))
		check(not mv.impactAt or impact, id .. " " .. n .. " onImpact fired")
		check((n ~= "attack" and n ~= "lastHeart") or wind, id .. " " .. n .. " onWindup fired")
		task.wait(0.05)
	end
	do
		table.clear(seq)
		local done = false
		local ok, err = pcall(BM.play, m, "defeat", { onDone = function() done = true end, hopTo = Vector3.new(x, PAD_Y + 6, -10) })
		waitFor(function() return done end, 2)
		check(ok and done, id .. " defeat plays: " .. tostring(err))
		BM.stop(m)
		BM.loop(m, "carryRock", { phase = 0 })
		task.wait(0.3)
		check(BM.isPlaying(m, "carryRock"), id .. " carry rock loops")
		BM.stop(m)
		task.wait(0.1)
		local ident = true
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("Motor6D") and d.Transform ~= CFrame.identity then
				ident = false
			end
		end
		check(ident and not BM.isPlaying(m), id .. " after stop: every Transform identity, nothing running")
	end
	sampling = false
	hb:Disconnect()
	conn:Disconnect()
end

-- ===== global rules ================================================================================================
if _G.M3_GLOBAL then
	P("INFO", "---- global: update rates, cull, caps, pad bag")
	local crowdId = _G.M3_CROWD or "z1_t1"
	local crowd = {}
	local function clearCrowd()
		for _, c in ipairs(crowd) do
			pcall(BM.stop, c)
			c:Destroy()
		end
		table.clear(crowd)
	end
	local function make(n, spread, zOff)
		for i = 1, n do
			local c = spawnBoss(crowdId, -90 + (i % 8) * 8 + (spread and 0 or 0), (zOff or 0) + math.floor(i / 8) * 8)
			if not c then
				check(false, "crowd model Boss_" .. crowdId .. " not found")
				return false
			end
			table.insert(crowd, c)
		end
		return true
	end
	local near = Vector3.new(-60, PAD_Y, 0)

	-- idle: about 15 updates a second, random phase
	if make(4) then
		BM.setFocus(near)
		BM.setQuality(3)
		for _, c in ipairs(crowd) do
			BM.loop(c, "idle")
		end
		task.wait(0.4)
		local u0, t0, ph = {}, os.clock(), {}
		for i, c in ipairs(crowd) do
			local _, _, _, u, p = BM.baseInfo(c)
			u0[i], ph[i] = u, p
		end
		local hbN = 0
		local hbC = RS.Heartbeat:Connect(function() hbN += 1 end)
		task.wait(2.0)
		hbC:Disconnect()
		local dt = os.clock() - t0
		P("INFO", ("idle window: %d Heartbeats in %.2f s (%.0f fps)"):format(hbN, dt, hbN / dt))
		local lo, hi = 1e9, 0
		for i, c in ipairs(crowd) do
			local _, _, _, u = BM.baseInfo(c)
			local r = (u - u0[i]) / dt
			lo, hi = math.min(lo, r), math.max(hi, r)
		end
		check(lo >= 11 and hi <= 19, ("idle updates %.1f to %.1f a second (target about %d)"):format(lo, hi, Settings.IDLE_HZ))
		local pmin, pmax = 1e9, 0
		for _, p in ipairs(ph) do
			pmin, pmax = math.min(pmin, p), math.max(pmax, p)
		end
		check(pmax - pmin > 0.2, ("four idles started at random phases: spread %.2f s"):format(pmax - pmin))

		-- cull: far from the focus nothing animates and the pose is rest; back in range it resumes
		BM.setFocus(Vector3.new(-60, PAD_Y, 600))
		task.wait(0.6)
		local allCulled, uA = true, {}
		for i, c in ipairs(crowd) do
			local _, _, cull, u = BM.baseInfo(c)
			allCulled = allCulled and cull
			uA[i] = u
		end
		task.wait(0.5)
		local frozen, rest = true, true
		for i, c in ipairs(crowd) do
			local _, _, _, u = BM.baseInfo(c)
			frozen = frozen and (u == uA[i])
			for _, d in ipairs(c:GetDescendants()) do
				if d:IsA("Motor6D") and d.Transform ~= CFrame.identity then
					rest = false
				end
			end
		end
		check(allCulled and frozen and rest, ("beyond %d studs: culled=%s, no updates in 0.5 s=%s, rest pose=%s"):format(Settings.IDLE_RANGE, tostring(allCulled), tostring(frozen), tostring(rest)))
		BM.setFocus(near)
		task.wait(0.6)
		local back = true
		for i, c in ipairs(crowd) do
			local _, _, cull, u = BM.baseInfo(c)
			back = back and (not cull) and u > uA[i]
		end
		check(back, "back in range the idles animate again")
	end
	clearCrowd()

	-- walkers: the cap and the range per quality; near 30 Hz, far 15 Hz
	if make(14) then
		for q, want in pairs({ [1] = 12, [3] = 14 }) do
			BM.setQuality(q)
			BM.setFocus(Vector3.new(-60, PAD_Y, 0))
			for _, c in ipairs(crowd) do
				BM.walk(c, 4, Vector3.new(1, 0, 0))
			end
			task.wait(0.8)
			local r = BM.report()
			check(r.walkers == math.min(want, Settings.WALK_MAX[q]), ("quality %d: %d of 14 walkers animate (cap %d, range %d studs)"):format(q, r.walkers, Settings.WALK_MAX[q], Settings.WALK_RANGE[q]))
		end
		-- a walker past the range stands in the rest pose
		BM.setQuality(1)
		local far = spawnBoss(crowdId, -60, Settings.WALK_RANGE[1] + 40)
		table.insert(crowd, far)
		BM.walk(far, 4, Vector3.new(1, 0, 0))
		task.wait(0.8)
		local _, _, cull = BM.baseInfo(far)
		check(cull == true, ("quality 1: a walker %d studs out (range %d) is culled"):format(Settings.WALK_RANGE[1] + 40, Settings.WALK_RANGE[1]))
		-- rates: near within 60 studs and far beyond, both animated at quality 3
		BM.setQuality(3)
		local nearC, farC = crowd[1], far
		BM.setFocus(Vector3.new(-90, PAD_Y, 0))
		BM.walk(nearC, 4, Vector3.new(1, 0, 0))
		BM.walk(farC, 4, Vector3.new(1, 0, 0))
		task.wait(0.6)
		local _, _, _, nu0 = BM.baseInfo(nearC)
		local _, _, _, fu0 = BM.baseInfo(farC)
		local t0 = os.clock()
		task.wait(1.5)
		local dt = os.clock() - t0
		local _, _, _, nu1 = BM.baseInfo(nearC)
		local _, _, _, fu1 = BM.baseInfo(farC)
		local nr, fr = (nu1 - nu0) / dt, (fu1 - fu0) / dt
		P("INFO", ("walker update rates: near %.1f a second (target %d), far %.1f (target %d)"):format(nr, Settings.NEAR_HZ, fr, Settings.FAR_HZ))
		check(nr >= 22 and nr <= 38 and fr >= 11 and fr <= 19, "a near walker updates about 30 times a second and a far one about 15")
	end
	clearCrowd()

	-- pad extras: cap per quality, range, and the bag
	if make(16) then
		for q = 1, 3 do
			BM.setQuality(q)
			BM.setFocus(Vector3.new(-60, PAD_Y, 0))
			for _, c in ipairs(crowd) do
				BM.stop(c)
				BM.loop(c, "halfIdle")
			end
			task.wait(0.3)
			BM._padDue()
			task.wait(0.5)
			local r = BM.report()
			check(r.padExtras >= 1 and r.padExtras <= Settings.PAD_MAX[q], ("quality %d: %d pad extras at once (cap %d)"):format(q, r.padExtras, Settings.PAD_MAX[q]))
		end
	end
	clearCrowd()
	do
		local pd = { bag = {}, last = 0 }
		local prev, again, counts = 0, false, { 0, 0, 0, 0 }
		for _ = 1, 400 do
			local k = BM._nextPad(pd)
			if k == prev then
				again = true
			end
			prev = k
			counts[k] += 1
		end
		check(not again and counts[1] == 100 and counts[2] == 100 and counts[3] == 100 and counts[4] == 100, ("pad loop bag: never the same twice in a row, all four equally (%s)"):format(table.concat(counts, ",")))
	end
	P("INFO", "UNVERIFIED here: notice (needs the local player within 14 studs; a server script has none) and cheer through the income collect; see the on-screen list")
end

folder:Destroy()
BM.setFocus(nil)
BM.setQuality(nil)
P(fails == 0 and "PASS" or "FAIL", "MovesM3: " .. fails .. " failures")
return table.concat(LOG, string.char(10))
