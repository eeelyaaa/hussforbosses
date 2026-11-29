if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 W1-FIX (scripter-w1fix, 2026-11-29): the play-session probe for the orchestrator's look (verification/m5-w1-look). Source of the
-- LocalScript HFB_W1Probe that studio/checks/W1Probe.lua installs (first line stripped). Lines go to the server (RemoteEvent W1Probe).
-- It plays like the look did: the avatar stands on the Chomp Frog's path in zone 1, then walks up to it as a player would.
--   A  every drawn roamer's model, ground ring and tag against the server leg (Shared/Roam.at), sampled where a CHECK reads
--      (Heartbeat) and where the FRAME is drawn (BindToRenderStep Last): <= 1 stud each (look item 2; G1 RoamClient 10-20 studs)
--   B  the frog NOTICES the player on its path (a notice leg: stands, faces them) before reaching them; walking up, FIGHT stays up
--      >= HOLD_S - 1 s in one go; no notice longer than HOLD_S + 0.3; the frog never comes closer than its ground half-extent
--      (never walks through the player) over the whole run (look item 1)
--   C  no walking roamer tilted > 20 degrees (look item 6)
--   D  in range, the start prompt's word equals the Huss button's (FIGHT) (look item 5)
--   E  every tag's on-screen height <= WorldLabel.capPx(viewport) + 1 px, also with the camera put 3-8 studs beside a boss looking
--      past it (look item 3); a tag whose rect overlaps a HUD button has shrunk out within 0.4 s (look item 4)
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ev = RS:WaitForChild("W1Probe", 20)
local lp = Players.LocalPlayer
local fails = 0
local function say(line) print("W1PROBE " .. line) if ev then ev:FireServer(line) end end
local function check(label, ok, extra)
	if not ok then fails += 1 end
	say((ok and "PASS " or "FAIL ") .. label .. (extra ~= nil and (" (" .. tostring(extra) .. ")") or ""))
end
local function info(l) say("INFO " .. l) end

local function main()
	local C = script.Parent:WaitForChild("Controllers")
	local UiF = script.Parent:WaitForChild("Ui")
	local V = require(C:WaitForChild("BossVisuals"))
	local Clock = require(C:WaitForChild("Clock"))
	local Roam = require(RS.Shared.Roam)
	local Config = require(RS.Shared.Config)
	local WorldLabel = require(UiF:WaitForChild("WorldLabel"))
	local HussButton = require(UiF:WaitForChild("HussButton"))
	local Prompts = require(UiF:WaitForChild("Prompts"))
	local N = Config.Zones.ROAM.NOTICE
	local ch = lp.Character or lp.CharacterAdded:Wait()
	local root = ch:WaitForChild("HumanoidRootPart", 15)
	local hum = ch:WaitForChild("Humanoid", 15)
	task.wait(2)
	local t0 = os.clock()
	while not V.roamState("z1_anchor") and os.clock() - t0 < 15 do task.wait(0.25) end
	local cam = workspace.CurrentCamera
	info(("viewport %dx%d cap %.0f px"):format(cam.ViewportSize.X, cam.ViewportSize.Y, WorldLabel.capPx(cam.ViewportSize.Y)))

	-- A, C and E sampling for the whole run
	local worst = { hbModel = 0, hbTag = 0, rsModel = 0, rsTag = 0, rsRing = 0, tagPx = 0, tagOver = 0, overWhere = "" }
	local phase = "walk"
	local tilt, tiltId = 0, ""
	local occSince = {} -- gui -> os.clock() its rect first overlapped a HUD button
	local occLate = 0
	local function tagOf(st)
		local b = st.boss.PrimaryPart
		return b and b:FindFirstChild("RoamTag")
	end
	local function sample(kind)
		local nowc = Clock.now()
		local vpY = cam.ViewportSize.Y
		local cap = WorldLabel.capPx(vpY)
		local pxPerStudAt1 = vpY / (2 * math.tan(math.rad(cam.FieldOfView) / 2))
		for _, id in ipairs(V.roamIds()) do
			local st = V.roamState(id)
			if st and st.drawn and not st.dying and not st.frozen and not st.popping and st.boss and st.boss.Parent then
				local want = Roam.at(st.leg, nowc)
				local piv = st.boss:GetPivot().Position
				local e = Vector2.new(piv.X - want.X, piv.Z - want.Z).Magnitude
				local tag = tagOf(st)
				local te = 0
				if tag and tag.Adornee then te = Vector2.new(tag.Adornee.Position.X - want.X, tag.Adornee.Position.Z - want.Z).Magnitude end
				if kind == "hb" then
					worst.hbModel = math.max(worst.hbModel, e); worst.hbTag = math.max(worst.hbTag, te)
				else
					worst.rsModel = math.max(worst.rsModel, e); worst.rsTag = math.max(worst.rsTag, te)
					if st.ring then
						local rp = st.ring.Position
						worst.rsRing = math.max(worst.rsRing, Vector2.new(rp.X - want.X, rp.Z - want.Z).Magnitude)
					end
					if st.walking and st.boss.PrimaryPart then
						local up = st.boss.PrimaryPart.CFrame.UpVector
						local d = math.deg(math.acos(math.clamp(up.Y, -1, 1)))
						if d > tilt then tilt, tiltId = d, id end
					end
					if tag and tag.Enabled and tag.Adornee then
						local wp = tag.Adornee.Position + tag.StudsOffset
						local sp = cam:WorldToViewportPoint(wp)
						if sp.Z > 0.05 then
							local px = tag.Size.Y.Scale * pxPerStudAt1 / sp.Z
							if px > worst.tagPx then worst.tagPx = px end
							if px > cap + 1 then worst.tagOver += 1; worst.overWhere = phase .. " " .. id .. (" %.0f"):format(px) end
						end
						local ws = WorldLabel.state(tag)
						if ws and ws.out and ws.rect then
							occSince[tag] = occSince[tag] or os.clock()
							if os.clock() - occSince[tag] > 0.4 and ws.k > 0.01 then occLate += 1 end
						else
							occSince[tag] = nil
						end
					end
				end
			end
		end
	end
	local hb = RunService.Heartbeat:Connect(function() sample("hb") end)
	RunService:BindToRenderStep("HFB_W1Probe", Enum.RenderPriority.Last.Value, function() sample("rs") end)

	-- B: stand on the frog's path, 18 studs ahead of it, facing it
	local s = V.roamState("z1_anchor")
	local p = Roam.at(s.leg, Clock.now())
	local h = Roam.heading(s.leg) or Vector3.zAxis
	local stand = p + h * 18
	root.CFrame = CFrame.lookAt(stand + Vector3.new(0, 3, 0), Vector3.new(p.X, stand.Y + 3, p.Z))
	local half = (s.range or 10) - Config.Zones.ROAM.FIGHT_RANGE_PAD
	local minGap = math.huge
	local function gapNow()
		local st = V.roamState("z1_anchor")
		if not st then return math.huge end
		local q = Roam.at(st.leg, Clock.now())
		return Vector2.new(root.Position.X - q.X, root.Position.Z - q.Z).Magnitude
	end
	-- wait for the notice (n leg) while standing still
	local noticedAt, noticeGap = nil, nil
	local t1 = os.clock()
	while os.clock() - t1 < 8 do
		minGap = math.min(minGap, gapNow())
		local st = V.roamState("z1_anchor")
		if st and st.leg.n then noticedAt, noticeGap = os.clock(), gapNow() break end
		task.wait(0.05)
	end
	check("B the frog notices the still player on its path and stops (a notice leg)", noticedAt ~= nil, noticeGap and ("at %.1f studs; range %.1f"):format(noticeGap, s.range or -1) or "never")
	-- walk up to it like a player (MoveTo), stop when FIGHT shows
	local st0 = V.roamState("z1_anchor")
	if st0 then
		local q = Roam.at(st0.leg, Clock.now())
		hum:MoveTo(Vector3.new(q.X, root.Position.Y, q.Z))
	end
	local t2 = os.clock()
	while not V.inRange(root.Position) and os.clock() - t2 < 3 do task.wait(0.03) end
	hum:MoveTo(root.Position)
	local inSince, longest, faced = nil, 0, false
	local promptWord, buttonWord = nil, nil
	local legNStart, legNLongest = nil, 0
	local t3 = os.clock()
	while os.clock() - t3 < 14 do
		minGap = math.min(minGap, gapNow())
		local id = V.inRange(root.Position)
		local st = V.roamState("z1_anchor")
		if st and st.leg.n then
			legNStart = legNStart or os.clock()
			legNLongest = math.max(legNLongest, os.clock() - legNStart)
		else
			legNStart = nil
		end
		if id == "z1_anchor" then
			inSince = inSince or os.clock()
			longest = math.max(longest, os.clock() - inSince)
			local hd = st and Roam.heading(st.leg)
			if hd and st.pos and not st.walking then
				local to = Vector3.new(root.Position.X - st.pos.X, 0, root.Position.Z - st.pos.Z)
				if to.Magnitude > 0.1 and hd:Dot(to.Unit) > 0.85 then faced = true end
			end
			local parts = HussButton.parts and HussButton.parts()
			buttonWord = parts and parts.label and parts.label.Text
			local pp = Prompts.parts()
			local k = pp and pp.kinds and pp.kinds.start
			if k and k.button.root.Visible then promptWord = k.button.label.Text end
		else
			inSince = nil
		end
		task.wait(0.05)
	end
	check(("B walking up, FIGHT stays up >= %.1f s in one go"):format(N.HOLD_S - 1), longest >= N.HOLD_S - 1, ("%.1f s"):format(longest))
	check("B the frog stands and faces the player while FIGHT is up", faced)
	check(("B no notice lasts longer than HOLD_S + 0.3 (%.1f s): the player cannot freeze it"):format(N.HOLD_S), legNLongest <= N.HOLD_S + 0.3, ("%.1f s"):format(legNLongest))
	check("B the frog never comes closer than its ground half-extent (never walks through the player)", minGap >= half - 0.5, ("closest %.1f, half %.1f"):format(minGap, half))
	check("D in range, the start prompt's word equals the Huss button's", promptWord ~= nil and promptWord == buttonWord, ("prompt %s button %s"):format(tostring(promptWord), tostring(buttonWord)))

	-- F (G1 FightCamera FAIL, routed): Fight.frameBoss at four aspects, the fighter 6.4 studs from the frog on 8 sides: every
	-- corner of the boss box is on screen (u, v in [0, 1], in front) at 2208x487, 1367x478, 874x402, 640x300
	do
		local Fight = require(C:WaitForChild("Fight"))
		local st = V.roamState("z1_anchor")
		local boss = st and st.boss
		local worstF, where = math.huge, ""
		if boss then
			local bbCf, bbSize = boss:GetBoundingBox()
			for _, vp in ipairs({ Vector2.new(2208, 487), Vector2.new(1367, 478), Vector2.new(874, 402), Vector2.new(640, 300) }) do
				local fake = { ViewportSize = vp, FieldOfView = cam.FieldOfView }
				local tanV = math.tan(math.rad(fake.FieldOfView) / 2)
				local tanH = tanV * vp.X / vp.Y
				for k = 0, 7 do
					local a = k * math.pi / 4
					local pp = bbCf.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * 6.4
					local cf = Fight.frameBoss(boss, Vector3.new(pp.X, bbCf.Position.Y, pp.Z), fake)
					for _, sx in { -0.5, 0.5 } do
						for _, sy in { -0.5, 0.5 } do
							for _, sz in { -0.5, 0.5 } do
								local l = cf:PointToObjectSpace((bbCf * CFrame.new(bbSize.X * sx, bbSize.Y * sy, bbSize.Z * sz)).Position)
								local depth = -l.Z
								local u = 0.5 + l.X / (math.max(depth, 0.01) * tanH) / 2
								local v = 0.5 - l.Y / (math.max(depth, 0.01) * tanV) / 2
								local m = math.min(u, 1 - u, v, 1 - v, depth)
								if m < worstF then worstF, where = m, ("%dx%d side %d"):format(vp.X, vp.Y, k) end
							end
						end
					end
				end
			end
		end
		check("F the fight camera keeps the whole boss box on screen at 2208x487, 1367x478, 874x402, 640x300 (8 sides each)", boss ~= nil and worstF >= 0, ("worst margin %.3f at %s"):format(worstF, where))
	end

	-- E: the camera beside a boss looking past it (the huge-tag case), 4 spots
	local okCam = pcall(function()
		local saved = cam.CameraType
		cam.CameraType = Enum.CameraType.Scriptable
		phase = "sweep"
		for _, side in ipairs({ { 3, 0.2 }, { 5, -0.3 }, { 8, 0.5 }, { 4, 1.2 } }) do
			local st = V.roamState("z1_anchor")
			if st and st.boss then
				local bp = st.boss:GetPivot().Position + Vector3.new(0, 3, 0)
				local eye = bp + Vector3.new(side[1], 1, 0)
				local look = Vector3.new(math.sin(side[2]), 0, math.cos(side[2]))
				cam.CFrame = CFrame.lookAt(eye, eye + look * 10)
				task.wait(0.35)
			end
		end
		cam.CameraType = saved
	end)
	hb:Disconnect()
	RunService:UnbindFromRenderStep("HFB_W1Probe")
	check("A model vs server leg at Heartbeat (where checks read) <= 1 stud", worst.hbModel <= 1, ("%.2f"):format(worst.hbModel))
	check("A model vs server leg at render <= 1 stud", worst.rsModel <= 1, ("%.2f"):format(worst.rsModel))
	check(("A tag adornee vs server leg (Heartbeat %.2f) and at render <= 1 stud"):format(worst.hbTag), worst.rsTag <= 1 and worst.hbTag <= 1, ("%.2f"):format(worst.rsTag))
	check("A ground ring vs server leg <= 1 stud", worst.rsRing <= 1, ("%.2f"):format(worst.rsRing))
	check("C no walking roamer tilted > 20 degrees", tilt <= 20, ("%.1f deg %s"):format(tilt, tiltId))
	check(("E every tag's on-screen height <= the cap %.0f px (camera beside a boss included)"):format(WorldLabel.capPx(cam.ViewportSize.Y)), okCam and worst.tagOver == 0, ("max %.0f px, %d frames over, last %s"):format(worst.tagPx, worst.tagOver, worst.overWhere))
	check("E a tag over a HUD button shrinks out within 0.4 s", occLate == 0, occLate .. " late frames")
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	fails += 1
	say("FAIL probe error " .. tostring(err):sub(1, 300))
end
say("DONE fails=" .. fails)
