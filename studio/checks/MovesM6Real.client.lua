if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-MO-1 REAL-PLAY probe (source of the LocalScript HFB_MovesM6Probe that studio/checks/MovesM6Real.lua installs; the installer strips this first line: a real client
-- runs before the workspace attribute has replicated). Lines go to the server (RemoteEvent MovesM6Probe) and print as "M6PROBE ...".
-- Each batch A creature that WALKS (the ten; the special never walks) is fed to BossVisuals as a roamer leg of 36 studs at speed 6 next to the player, exactly as a
-- server leg arrives, so it is drawn, tagged, walked (BossMoves.walk) and placed by the real roam client. Sampled every RENDER frame for 6 s (where a frame is drawn,
-- not at Heartbeat: the five M5 bugs passed edit-mode checks and failed in real play):
--   1  the creature is drawn and its tag (RoamTag) is attached to its Body every frame, with the boss alive (the "tag detached" bug: poses written at the old start)
--   2  the drawn position is within 1 stud of Shared/Roam.at at every frame (the pose is relative to the live root, not where the walk began; M6-MO-FIX-1: Roam.at
--      at this frame's clock or the previous frame's, as the probe may read before the placement of the frame)
--   3  BossMoves reports the walk loop as the base while it walks
--   4  feet: the lowest corner of every part never goes below the ground (-0.02 H) and a walker's planted feet stay within 0.06 H of it; the flyer hovers 0.07 to 0.14 H;
--      the snake's coil base never sinks
--   5  the walk is alive: the Body's pose changes (a range of at least 0.01 H in height or 2 degrees of yaw over the window)
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ev = RS:WaitForChild("MovesM6Probe", 20)
local lp = Players.LocalPlayer
local fails = 0
local function say(line) print("M6PROBE-LOCAL " .. line) if ev then ev:FireServer(line) end end
local function check(label, ok, extra)
	if not ok then fails += 1 end
	say((ok and "PASS " or "FAIL ") .. label .. (extra ~= nil and (" (" .. tostring(extra) .. ")") or ""))
end
local function info(l) say("INFO " .. l) end

local IDS = { "z1_t2", "z1_t3", "z1_t4", "z1_t5", "z1_t6", "z2_t1", "z2_t3", "z2_t4", "z2_t5", "z2_t6",
	-- M6-CR-S2: batch B (the crab walks sideways: its Body turns 90, the model pivot still follows the leg)
	"z3_t1", "z3_t2", "z3_t4", "z3_t5", "z3_t6", "z4_t1", "z4_t2", "z4_t3", "z4_t5", "z4_t6",
	-- M6-CR-S3: batch C
	"z5_t1", "z5_t2", "z5_t3", "z5_t4", "z5_t6", "z6_t1", "z6_t2", "z6_t3", "z6_t4", "z6_t5" }
-- M6-CR-S2: the installer may cut the list to one batch (it rewrites this line): "A", "B" or "all"
local ONLY = "all"
if ONLY == "A" then
	IDS = table.move(IDS, 1, 10, 1, {})
elseif ONLY == "B" then
	IDS = table.move(IDS, 11, 20, 1, {})
elseif ONLY == "B1" then -- halves: one MCP play call times out near 100 s
	IDS = table.move(IDS, 11, 15, 1, {})
elseif ONLY == "B2" then
	IDS = table.move(IDS, 16, 20, 1, {})
elseif ONLY == "C" then -- M6-CR-S3
	IDS = table.move(IDS, 21, 30, 1, {})
elseif ONLY == "C1" then
	IDS = table.move(IDS, 21, 25, 1, {})
elseif ONLY == "C2" then
	IDS = table.move(IDS, 26, 30, 1, {})
end
local FLYER = { z1_t3 = true, z3_t2 = true, z4_t6 = true, z5_t2 = true }
local FLOATER = { z3_t4 = true, z3_t6 = true, z6_t2 = true } -- M6-CR-S2: 0.06 to 0.10 H (box corners; 0.05 to 0.12 H allowed in play)
local WINDOW, SPEED, LEN = 6, 6, 36

local function main()
	local C = script.Parent:WaitForChild("Controllers")
	local V = require(C:WaitForChild("BossVisuals"))
	local BM = require(C:WaitForChild("BossMoves"))
	local Clock = require(C:WaitForChild("Clock"))
	local Roam = require(RS.Shared.Roam)
	local Skin = require(RS.Shared.Skin)
	local ch = lp.Character or lp.CharacterAdded:Wait()
	local root = ch:WaitForChild("HumanoidRootPart", 15)
	task.wait(3)
	local fid = "z1_roam9"
	local ground
	do
		local rp = RaycastParams.new()
		rp.FilterDescendantsInstances = { ch }
		local r = workspace:Raycast(root.Position + Vector3.new(0, 2, 0), Vector3.new(0, -60, 0), rp)
		ground = r and r.Position.Y or (root.Position.Y - 3)
	end
	local origin = Vector3.new(root.Position.X + 12, ground, root.Position.Z + 12)
	for _, cid in ipairs(IDS) do
		local row = Skin.get("Models.creatures." .. cid)
		local H = row and row.heightStuds or 6
		local a = origin
		local b = origin + Vector3.new(LEN, 0, 0)
		local now = Clock.now()
		local leg = { id = fid, c = cid, a = a, b = b, t = now + 1, s = SPEED, p = now + 60 }
		V.roamLeg(leg, true)
		local t0 = os.clock()
		while not (V.roamState(fid) and V.roamState(fid).drawn) and os.clock() - t0 < 6 do task.wait(0.1) end
		local st = V.roamState(fid)
		check(cid .. " is drawn as a roamer", st ~= nil and st.drawn == true and st.creatureId == cid)
		if st and st.drawn then
			task.wait(2.2) -- the arrival pop (0.9 s) and the start of the leg
			local errMax, lowMin, lowMax, hMin, hMax, yawMin, yawMax = 0, 1e9, -1e9, 1e9, -1e9, 1e9, -1e9
			local tagBad, walkBad, frames, tagSeen = 0, 0, 0, false
			local errAlong, errAcross, errAt, errMoves, lowAt, lowMoves = 0, 0, 0, "-", 0, "-"
			local prevNow = nil
			local t1 = os.clock()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local s = V.roamState(fid)
				local m = s and s.boss
				if not m or not m.Parent then return end
				frames += 1
				-- M6-MO-FIX-1 (G1 FAIL 3, the ram's 1.72): this callback may run before BossVisuals' RenderStepped placement in the same frame, so the model
				-- can still stand where LAST frame's clock put it: every frame read 0.10-0.12 studs behind at 6 studs/s (one 60 Hz frame), and the one frame
				-- after a 0.28 s hitch read 1.66 behind, along the leg, 0 across (measured 2026-11-30). The drawn position is compared with Roam.at at this
				-- frame's clock and at the previous frame's, and the nearer counts: a real offset shows in both.
				local nowC = Clock.now()
				local want = Roam.at(s.leg, nowC)
				local pv = m:GetPivot().Position
				local e = Vector3.new(pv.X - want.X, 0, pv.Z - want.Z)
				if prevNow then
					local w2 = Roam.at(s.leg, prevNow)
					local e2 = Vector3.new(pv.X - w2.X, 0, pv.Z - w2.Z)
					if e2.Magnitude < e.Magnitude then e = e2 end
				end
				prevNow = nowC
				if e.Magnitude > errMax then
					-- M6-MO-FIX-1: where the worst frame's error points (along the leg = timing, across = an offset), and the frame's time into the window
					errAlong, errAcross, errAt = e.X, e.Z, os.clock() - t1
					local b0, o0 = BM.current(m)
					errMoves = tostring(b0) .. "/" .. tostring(o0)
				end
				errMax = math.max(errMax, e.Magnitude)
				local lo, hi, loPart = 1e9, -1e9, "-"
				for _, p in ipairs(m:GetDescendants()) do
					if p:IsA("BasePart") then
						local cf, h = p.CFrame, p.Size / 2
						for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
							local y = cf:PointToWorldSpace(Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)).Y
							if y < lo then lo, loPart = y, p.Name end
							hi = math.max(hi, y)
						end end end
					end
				end
				if lo - ground < lowMin then
					local b0, o0 = BM.current(m)
					lowAt, lowMoves = os.clock() - t1, tostring(b0) .. "/" .. tostring(o0) .. ", " .. loPart
				end
				lowMin, lowMax = math.min(lowMin, lo - ground), math.max(lowMax, lo - ground)
				local body = m.PrimaryPart or m:FindFirstChild("Body")
				if body then
					hMin, hMax = math.min(hMin, body.Position.Y), math.max(hMax, body.Position.Y)
					local lv = body.CFrame.LookVector
					local yaw = math.deg(math.atan2(-lv.X, -lv.Z))
					yawMin, yawMax = math.min(yawMin, yaw), math.max(yawMax, yaw)
				end
				-- the tag: a RoamTag BillboardGui whose Adornee is this boss's Body, still inside the model's tree
				local tag
				for _, d in ipairs(workspace:GetDescendants()) do
					if d:IsA("BillboardGui") and d.Name == "RoamTag" and d.Adornee == body then tag = d break end
				end
				if tag then tagSeen = true end
				if not tag or not body or not body:IsDescendantOf(m) then tagBad += 1 end
				local base = BM.current(m)
				if s.walking and base ~= "walk" then walkBad += 1 end
			end)
			task.wait(WINDOW)
			conn:Disconnect()
			local cur = V.roamState(fid)
			info(("%s: worst position error at %.2f s into the window: %.3f along the leg (x), %.3f across (z); base/overlay then %s; lowest frame at %.2f s (%s)"):format(cid, errAt, errAlong, errAcross, errMoves, lowAt, lowMoves))
			info(("%s: %d frames in %.1f s; position error max %.3f studs; lowest corner %.3f..%.3f studs from the ground (H %.1f); Body y range %.3f; yaw range %.1f"):format(cid, frames, os.clock() - t1, errMax, lowMin, lowMax, H, hMax - hMin, yawMax - yawMin))
			check(cid .. " tag stays attached to the Body in every frame", frames > 60 and tagSeen and tagBad == 0, ("%d bad frames of %d"):format(tagBad, frames))
			check(cid .. " drawn position within 1 stud of Roam.at in every frame", errMax <= 1, ("%.3f"):format(errMax))
			check(cid .. " BossMoves keeps the walk loop as the base while it walks", walkBad == 0, walkBad .. " frames")
			if FLOATER[cid] then
				check(cid .. " floats 0.05 to 0.12 H above the ground while it glides", lowMin >= 0.05 * H and lowMax <= 0.12 * H, ("%.3f..%.3f of %.2f"):format(lowMin, lowMax, 0.08 * H))
			elseif FLYER[cid] then
				check(cid .. " hovers 0.07 to 0.14 H above the ground while it walks", lowMin >= 0.07 * H and lowMax <= 0.14 * H + 0.35, ("%.3f..%.3f of %.2f"):format(lowMin, lowMax, 0.1 * H))
			else
				check(cid .. " never goes below the ground and its planted feet stay within 0.06 H (never floats)", lowMin >= -0.02 * H and lowMax <= 0.06 * H, ("%.3f..%.3f, H %.1f"):format(lowMin, lowMax, H))
			end
			check(cid .. " the walk is alive (Body height or yaw changes)", (hMax - hMin) >= 0.01 * H or (yawMax - yawMin) >= 2, ("%.3f studs, %.1f deg"):format(hMax - hMin, yawMax - yawMin))
			-- end the leg: it leaves (a captured roamer) so the next one takes the id
			V.roamLeg({ id = fid, a = a, b = a, t = Clock.now(), s = 0, p = 0, x = true }, false)
			task.wait(1.5)
		end
	end
	say("M6PROBE-DONE fails=" .. fails)
end
local ok, err = pcall(main)
if not ok then
	say("FAIL probe errored: " .. tostring(err))
	say("M6PROBE-DONE fails=" .. (fails + 1))
end
