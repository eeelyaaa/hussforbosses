if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F5-3 client probe (source of the LocalScript HFB_RoamProbe that studio/checks/RoamClient.lua puts in StarterPlayerScripts; the installer
-- strips this first line because a real client runs before the workspace attribute has replicated, M2-32 lesson). Lines go to the server
-- (RemoteEvent RoamProbe) and print as "ROAMPROBE ...".
--   1 the full set arrived (30 roamers)   2 each of the six zones draws its roamers, client position within 1 stud of Shared/Roam.at
--   3 no pad square or pad boss is visible   4 FIGHT in range: the button word, the start by keyboard / gamepad / touch / prompt
--   5 a fight starts and ends on a roamer (the roamer is held for others)   6 instance counts stable over a 16 s window
--   7 far from every room nothing is drawn and the HFB_ClientFx folder is nearly empty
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
	local HussButton = require(script.Parent:WaitForChild("Ui"):WaitForChild("HussButton"))
	local ch = lp.Character or lp.CharacterAdded:Wait()
	local root = ch:WaitForChild("HumanoidRootPart", 15)
	task.wait(2)
	local home = root.CFrame

	-- 1
	local t0 = os.clock()
	while #V.roamIds() < 30 and os.clock() - t0 < 20 do task.wait(0.25) end
	local ids = V.roamIds()
	check("the full set arrives: 30 roamers (a Titan adds one)", #ids >= 30 and #ids <= 31, #ids)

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
		check(("zone %d draws its roamers (anchor + rolling), each with a tag and a ring, position within 1 stud"):format(z), drawn >= 4 and tags == drawn and rings == drawn and errMax <= 1, ("drawn %d tags %d rings %d animated %d maxErr %.2f"):format(drawn, tags, rings, anim, errMax))
	end
	info(("walking roamers seen across the zones: %d; max client-vs-server error %.2f studs"):format(walkers, maxErr))
	local st = V.roamStats()
	check("at most 12 walkers animated", st.animated <= 12, st.animated)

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
