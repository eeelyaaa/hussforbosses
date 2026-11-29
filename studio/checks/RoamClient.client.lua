if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F5-3 client probe (source of the LocalScript HFB_RoamProbe that studio/checks/RoamClient.lua puts in StarterPlayerScripts; the installer
-- strips this first line because a real client runs before the workspace attribute has replicated, M2-32 lesson). Lines go to the server
-- (RemoteEvent RoamProbe) and print as "ROAMPROBE ...".
--   1 the full set arrived (30 roamers)   2 each of the six zones draws its roamers, client position within 1 stud of Shared/Roam.at
--   3 no pad square or pad boss is visible   4 FIGHT in range: the button word, the start by keyboard / gamepad / touch / prompt
--   5 a fight starts and ends on a roamer (the roamer is held for others)   6 instance counts stable over a 16 s window
--   7 far from every room nothing is drawn and the HFB_ClientFx folder is nearly empty
--   M5-Z-3 rows (8..10): roamers stay inside Config.Zones.REGION on the live layout, a captured roamer's respawn arrives with the pop
--   (a fake id fed through BossVisuals.roamLeg), an anchor beaten by this player is gone and comes back with the pop, a stand-in
--   z1_t0 is drawn when the layout is M5. The counts follow Config (no 30 / 4 / 90 literals): see expectedPerZone.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ev = RS:WaitForChild("RoamProbe", 20)
local lp = Players.LocalPlayer
local fails = 0
local function say(line) print("ROAMPROBE " .. line) if ev then ev:FireServer(line) end end
local function check(label, ok, extra)
	if not ok then fails += 1 end
	say((ok and "PASS " or "FAIL ") .. label .. (extra ~= nil and (" (" .. tostring(extra) .. ")") or ""))
end
local function info(l) say("INFO " .. l) end

local function main()
	local C = script.Parent:WaitForChild("Controllers")
	local V = require(C:WaitForChild("BossVisuals"))
	local Fight = require(C:WaitForChild("Fight"))
	local Input = require(C:WaitForChild("Input"))
	local Clock = require(C:WaitForChild("Clock"))
	local Roam = require(RS.Shared.Roam)
	local Ids = require(RS.Shared.Ids)
	local Config = require(RS.Shared.Config)
	local ZC = Config.Zones
	-- M5-Z-3: roamers per zone from Config (anchors + rolling); the M5 layout adds zone 1's second anchor
	local function expectedPerZone(z)
		local anchors = 1
		if ZC.m5Live and ZC.m5Live() and z == 1 then
			anchors = #ZC.M5.ANCHORS[1]
		end
		return anchors + ZC.ROAM.ROLLING
	end
	local expectedAll = 0
	for z = 1, 6 do expectedAll += expectedPerZone(z) end
	local HussButton = require(script.Parent:WaitForChild("Ui"):WaitForChild("HussButton"))
	local ch = lp.Character or lp.CharacterAdded:Wait()
	local root = ch:WaitForChild("HumanoidRootPart", 15)
	task.wait(2)
	local home = root.CFrame

	-- 1
	local t0 = os.clock()
	while #V.roamIds() < expectedAll and os.clock() - t0 < 20 do task.wait(0.25) end
	local ids = V.roamIds()
	-- (a Titan or a Rare Rush adds roamers; a respawn gap or a leave can take one away for a moment)
	check(("the full set arrives: %d roamers from Config (anchors + ROLLING per zone)"):format(expectedAll), #ids >= expectedAll - 1 and #ids <= expectedAll + 3, #ids)

	local function wanted(id)
		local s = V.roamState(id)
		return s and Roam.at(s.leg, Clock.now()) or nil
	end
	local function standNear(id, dx, dz)
		local p = wanted(id)
		if p then root.CFrame = CFrame.new(p.X + dx, p.Y + 4, p.Z + dz) end
		return p
	end

	-- 2
	local walkers, maxErr, drawnTotal = 0, 0, 0
	for z = 1, 6 do
		standNear("z" .. z .. "_anchor", 0, 14)
		task.wait(2.2)
		local drawn, errMax, tags, rings, anim = 0, 0, 0, 0, 0
		for _, id in ipairs(V.roamIds()) do
			if Ids.parseRoamer(id) == z then
				local s = V.roamState(id)
				if s.drawn and not s.dying then
					drawn += 1
					errMax = math.max(errMax, s.err or 0)
					if s.tag then tags += 1 end
					if s.ring then rings += 1 end
					if s.anim then anim += 1 end
					if s.walking then walkers += 1 end
				end
			end
		end
		drawnTotal += drawn
		maxErr = math.max(maxErr, errMax)
		check(("zone %d draws its roamers (anchor + rolling), each with a tag and a ring, position within 1 stud"):format(z), drawn >= expectedPerZone(z) - 1 and tags == drawn and rings == drawn and errMax <= 1, ("drawn %d tags %d rings %d animated %d maxErr %.2f"):format(drawn, tags, rings, anim, errMax))
	end
	info(("walking roamers seen across the zones: %d; max client-vs-server error %.2f studs"):format(walkers, maxErr))
	local st = V.roamStats()
	check("at most 12 walkers animated", st.animated <= 12, st.animated)

	-- 2b (M5-Z-3): every roamer's server position (Shared/Roam.at, which the client draws from) is inside the live region of ITS zone
	do
		local F, R, L = ZC.ROAM.FALLBACK_AREA, ZC.REGION, ZC.LANE
		local across = L.axis:Cross(Vector3.yAxis)
		local outside, checked, worst = 0, 0, 0
		for _, rid in ipairs(V.roamIds()) do
			local s = V.roamState(rid)
			local z = Ids.parseRoamer(rid)
			if s and z and not s.dying then
				local p = Roam.at(s.leg, Clock.now())
				local along = (p - L.origin):Dot(L.axis) - (F.GATE_FIRST + F.GATE_STEP * (z - 1))
				local acr = math.abs((p - L.origin):Dot(across))
				checked += 1
				local over = math.max(R.ROAM_ALONG_MIN - along, along - R.ROAM_ALONG_MAX, acr - R.ROAM_HALF_WIDTH, 0)
				worst = math.max(worst, over)
				if over > 1 then outside += 1 end
			end
		end
		check("every roamer stands inside its zone's roam area from Config.Zones.REGION (within 1 stud)", checked > 0 and outside == 0, ("checked %d outside %d worst %.2f"):format(checked, outside, worst))
	end

	-- 3
	local CS = game:GetService("CollectionService")
	local visible, pads = 0, 0
	for _, pad in ipairs(CS:GetTagged("HFB_BossPad")) do
		pads += 1
		for _, d in ipairs(pad:GetDescendants()) do
			if d:IsA("BasePart") and d.LocalTransparencyModifier < 1 and d.Transparency < 1 then
				local cid
				local m = d:FindFirstAncestorOfClass("Model")
				while m and m ~= pad do cid = m:GetAttribute("CreatureId") or cid m = m:FindFirstAncestorOfClass("Model") end
				if cid == nil then visible += 1 end
			end
		end
	end
	check("no pad square is drawn (the pads are still in the world: " .. pads .. ")", visible == 0, visible .. " visible parts")

	-- 4 and 5
	local id = "z1_anchor"
	local tries = 0
	repeat standNear(id, 2, 2) task.wait(0.5) tries += 1 until Fight.inStartRing() == id or tries >= 6
	check("in range the Huss button reads FIGHT (the range test and the label)", Fight.inStartRing() == id and HussButton.parts() and HussButton.parts().label.Text == "FIGHT", HussButton.parts() and HussButton.parts().label.Text)
	local function requests() local n = 0 for _, e in ipairs(Fight.log) do if e.kind == "request" then n += 1 end end return n end
	local function waitActive(on, secs)
		local t = os.clock()
		while (Fight.active() ~= nil) ~= on and os.clock() - t < secs do task.wait(0.1) end
		return (Fight.active() ~= nil) == on
	end
	workspace:SetAttribute("HFB_ForceInput", "keyboard")
	Input.fire("punch", "keyboard", os.clock(), nil)
	local started = waitActive(true, 3)
	local a = Fight.active()
	check("keyboard: a punch starts a fight on the roamer (Fight.State padId = roamer id)", started and a and a.padId == id, a and a.padId)
	if started then
		task.wait(0.6)
		local s = V.roamState(id)
		check("the fought roamer stands and faces the fighter (held by the fight)", s and (s.frozen or s.held) and not s.walking, s and ("frozen %s held %s"):format(tostring(s.frozen), tostring(s.held)))
		Input.fire("run", "keyboard", os.clock(), nil)
		check("the fight ends on a run", waitActive(false, 3))
	end
	for _, kind in ipairs({ "gamepad", "touch" }) do
		task.wait(2.2)
		workspace:SetAttribute("HFB_ForceInput", kind)
		standNear(id, 2, 2) task.wait(0.4)
		local before = requests()
		Input.fire("punch", kind, os.clock(), nil)
		task.wait(0.4)
		local reason
		for i = #Fight.log, 1, -1 do local e = Fight.log[i] if e.kind == "state" and e.data.reason then reason = e.data.reason break end end
		check(kind .. ": a punch in range sends Fight.Start { roamerId } (the press is logged)", requests() == before + 1 and (Fight.inStartRing() == id or Fight.active() ~= nil), "refusal/last reason: " .. tostring(reason))
		if Fight.active() then Input.fire("run", kind, os.clock(), nil) waitActive(false, 3) end
	end
	task.wait(2.2)
	standNear(id, 2, 2) task.wait(0.4)
	local before = requests()
	Fight.requestStart()
	task.wait(0.4)
	check("the prompt button (Fight.requestStart) sends the same request", requests() == before + 1)
	if Fight.active() then Input.fire("run", "keyboard", os.clock(), nil) waitActive(false, 3) end
	workspace:SetAttribute("HFB_ForceInput", nil)

	-- 6
	local zone3 = wanted("z3_anchor")
	if zone3 then root.CFrame = CFrame.new(zone3.X, zone3.Y + 4, zone3.Z + 14) end
	task.wait(1.5)
	local lo, hi, n0 = math.huge, 0, nil
	for i = 1, 8 do
		local n = #workspace:GetDescendants()
		n0 = n0 or n
		lo, hi = math.min(lo, n), math.max(hi, n)
		task.wait(2)
	end
	check("instance counts are stable over 16 s (workspace descendants)", (hi - lo) <= math.max(80, hi * 0.05), ("min %d max %d"):format(lo, hi))
	st = V.roamStats()
	check("no orphan drawn bosses (created - destroyed = drawn)", st.created - st.destroyed == st.drawn, ("created %d destroyed %d drawn %d fxChildren %d"):format(st.created, st.destroyed, st.drawn, st.fxChildren))

	-- 8 (M5-Z-3): a respawn arrives with the pop. A fake rolling id the server never has stands in for a captured roamer: it leaves
	-- (the leave path), a new roll appears under the same id (spawn burst + pop, not a blink), then it is dropped.
	do
		local fid = "z1_roam9"
		local base = wanted("z1_anchor") or root.Position
		root.CFrame = CFrame.new(base.X, base.Y + 4, base.Z + 14)
		task.wait(1.5)
		local at = Vector3.new(base.X + 6, base.Y, base.Z + 24)
		local function leg(c, x)
			return { id = fid, c = c, a = at, b = at, t = Clock.now(), s = 0, p = Clock.now() + 30, x = x }
		end
		local b0 = V.roamStats().bursts
		V.roamLeg(leg("z1_t2"), false)
		local t1 = os.clock()
		while not (V.roamState(fid) and V.roamState(fid).drawn) and os.clock() - t1 < 3 do task.wait(0.05) end
		local s1 = V.roamState(fid)
		check("a new roll under a fresh id is drawn with the pop (arrival burst, rising in)", s1 and s1.drawn and s1.popping and V.roamStats().bursts > b0, s1 and ("popping %s bursts +%d"):format(tostring(s1.popping), V.roamStats().bursts - b0))
		task.wait(0.9)
		local s1b = V.roamState(fid)
		check("the pop ends within a second (no half-faded boss left)", s1b and s1b.drawn and not s1b.popping)
		local b1 = V.roamStats().bursts
		V.roamLeg({ id = fid, a = at, b = at, t = Clock.now(), s = 0, p = 0, x = true }, false)
		task.wait(0.15)
		check("a captured roamer leaves with a burst for everyone", V.roamStats().bursts > b1, V.roamStats().bursts - b1)
		task.wait(0.8)
		check("... and is gone after the leave", V.roamState(fid) == nil)
		local b2 = V.roamStats().bursts
		V.roamLeg(leg("z1_t3"), false) -- the respawn: a new roll, same id, 6 s later on the server
		task.wait(0.25)
		local s2 = V.roamState(fid)
		check("the respawn is drawn at once and pops in (arrival burst)", s2 and s2.drawn and s2.popping and V.roamStats().bursts > b2, s2 and tostring(s2.popping))
		-- the fake is not a real roamer: a full set without it drops it (every real id is kept)
		local keep = {}
		for _, rid in ipairs(V.roamIds()) do
			if rid ~= fid then keep[rid] = true end
		end
		V.roamPrune(keep)
		task.wait(0.2)
		check("the fake roamer is dropped by a full set without it", V.roamState(fid) == nil)
	end

	-- 9 (M5-Z-3): an anchor this player beat is gone for them (leave burst), back at backAt with the spawn burst and the pop
	do
		local aid = "z1_anchor"
		standNear(aid, 0, 14)
		task.wait(2)
		local s0 = V.roamState(aid)
		if s0 and s0.drawn then
			local b0 = V.roamStats().bursts
			V.roamBeaten({ beaten = { { id = aid, backAt = Clock.now() + 3 } } })
			task.wait(0.5)
			local s1 = V.roamState(aid)
			check("a beaten anchor vanishes for this player (not drawn, a leave burst)", s1 and s1.gone and not s1.drawn and V.roamStats().bursts > b0, s1 and ("gone %s drawn %s"):format(tostring(s1.gone), tostring(s1.drawn)))
			local b1 = V.roamStats().bursts
			local t2 = os.clock()
			while not (V.roamState(aid) and V.roamState(aid).drawn) and os.clock() - t2 < 6 do task.wait(0.1) end
			local s2 = V.roamState(aid)
			check("... and comes back at its back time with the spawn burst and the pop", s2 and s2.drawn and not s2.gone and V.roamStats().bursts > b1, s2 and ("drawn %s popping %s"):format(tostring(s2.drawn), tostring(s2.popping)))
			V.roamBeaten({ cleared = { aid } })
		else
			check("the zone 1 anchor is drawn for the beaten-anchor row", false, "not drawn")
		end
	end

	-- 7
	root.CFrame = home
	task.wait(2.5)
	st = V.roamStats()
	-- the hub's front wall has a gate opening: zone 1's roamers seen through it may be drawn, nothing else (visibility budget)
	local camPos = workspace.CurrentCamera.CFrame.Position
	local bad, seenThrough, shouldSee = 0, 0, 0
	for _, id in ipairs(V.roamIds()) do
		local s = V.roamState(id)
		local vis = V.visibleFrom(camPos, Roam.at(s.leg, Clock.now()))
		if vis and not s.dying then shouldSee += 1 end
		if s.drawn and not s.dying then
			if vis and Ids.parseRoamer(id) == 1 then seenThrough += 1 else bad += 1 end
		end
	end
	check("back in the hub only roamers seen through the gate opening are drawn (zone 1; none of zones 2..6), the fx folder is small", bad == 0 and st.drawn == seenThrough and st.fxChildren <= 6 + seenThrough * 3, ("drawn %d, through the gate %d (of %d in sight), hidden-but-drawn %d, fxChildren %d"):format(st.drawn, seenThrough, shouldSee, bad, st.fxChildren))
end

local ok, err = pcall(main)
if not ok then check("probe ran to the end", false, err) end
say(("DONE fails=%d"):format(fails))
print(("ROAMPROBE-DONE fails=%d"):format(fails))
