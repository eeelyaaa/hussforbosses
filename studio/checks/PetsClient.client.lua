if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F9-5 client probe (source of the LocalScript HFB_PetsProbe that studio/checks/PetsClient.lua puts in StarterPlayerScripts; the installer strips
-- this first line because a real client runs before the workspace attribute has replicated, M2-32 lesson). Lines go to the server (RemoteEvent
-- PetsProbe) and print as "PETSPROBE ...". Uses Controllers/Pets.seam; the local player's pets come from the PetForce hook.
--   1 follow offsets (slots, height, facing) of three forced pets   2 teleport snaps   3 walking: hop / lean / rest after stopping
--   4 camera on the line to the avatar fades the middle pet          5 budget: 24 cap, own kept, farthest dropped, far owner not drawn, phone 12
--   6 cleanup: rows gone -> no models; an owner removed -> its pets gone   7 every tell moves its part (9.5 s)   8 step cost with 24 pets
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ev = RS:WaitForChild("PetsProbe", 20)
local lp = Players.LocalPlayer
local fails = 0
local function say(line) print("PETSPROBE " .. line) if ev then ev:FireServer(line) end end
local function check(label, ok, extra)
	if not ok then fails += 1 end
	say((ok and "PASS " or "FAIL ") .. label .. (extra ~= nil and (" (" .. tostring(extra) .. ")") or ""))
end
local function info(l) say("INFO " .. l) end

local function main()
	local Pets = require(script.Parent:WaitForChild("Controllers"):WaitForChild("Pets"))
	local seam = Pets.seam
	local Config = require(RS.Shared.Config)
	local L, PC = Config.PetsLook, Config.Pets
	local ch = lp.Character or lp.CharacterAdded:Wait()
	local root = ch:WaitForChild("HumanoidRootPart", 15)
	local hum = ch:WaitForChild("Humanoid", 15)
	task.wait(2) -- the character settles on the floor
	local cam = workspace.CurrentCamera
	local camType = cam.CameraType
	local function feetY() return root.Position.Y - root.Size.Y / 2 - hum.HipHeight end
	local function yawOf(cf) local lk = cf.LookVector return math.atan2(-lk.X, -lk.Z) end
	local function recs(filter)
		local out = {}
		for _, r in pairs(seam.records()) do if filter(r) then table.insert(out, r) end end
		table.sort(out, function(a, b) return a.key < b.key end)
		return out
	end
	local function mine(kind) return recs(function(r) return r.owner == lp.UserId and r.kind == kind end) end
	local function run(n, dt) for _ = 1, n do seam.step(dt) end end
	local folder = function() return workspace:FindFirstChild("HFB_ClientPets") end
	local function modelCount() local f = folder() return f and #f:GetChildren() or 0 end
	local fakes = {}
	local function fake(uid, pos)
		local p = fakes[uid]
		if not p then
			p = Instance.new("Part") p.Name = "PetsProbeFake" .. uid p.Size = Vector3.new(2, 2, 1) p.Anchored = true p.CanCollide = false p.CanQuery = false p.Transparency = 1
			p.Parent = workspace
			fakes[uid] = p
			seam.registerRoot(uid, p)
		end
		p.CFrame = CFrame.new(pos)
		return p
	end

	-- 1 ----------------------------------------------------------------------------------------------------------------
	seam.manual(true) -- the controller's own RenderStepped stands still; this probe steps it
	seam.clear()
	local ALL = "pet_power,pet_cash,pet_zoom,pet_brawler,pet_guard,pet_focus,pet_vault"
	workspace:SetAttribute("HFB_PetForce", ALL)
	root.Anchored = true
	task.wait(0.2)
	seam.pick()
	run(120, 1 / 60)
	local f = mine("follow")
	check("1 three followers for the local player (hook, first 3 of 7)", #f == 3, #f)
	local p = mine("plot")
	info("1 plot pets standing: " .. #p .. " of 4 (0 means this client has no plot Bag streamed in; see 'no Bag' warning)")
	local want = { pet_power = true, pet_cash = true, pet_zoom = true }
	local slotsSeen = {}
	local worst, worstFace, worstY = 0, 1, true
	for _, r in ipairs(f) do
		want[r.id] = nil
		slotsSeen[r.slot] = true
		local piv = r.model:GetPivot()
		local rel = CFrame.Angles(0, yawOf(root.CFrame), 0):VectorToObjectSpace(piv.Position - root.Position)
		local sx, sz
		if r.slot == 1 then sx, sz = -PC.FOLLOW_SIDE, PC.FOLLOW_BEHIND elseif r.slot == 2 then sx, sz = PC.FOLLOW_SIDE, PC.FOLLOW_BEHIND else sx, sz = L.THIRD_SIDE, PC.FOLLOW_BEHIND + L.THIRD_EXTRA_BEHIND end
		worst = math.max(worst, math.abs(rel.X - sx), math.abs(rel.Z - sz))
		local lk = Vector3.new(piv.LookVector.X, 0, piv.LookVector.Z).Unit
		local ol = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
		worstFace = math.min(worstFace, lk:Dot(ol))
		local lift = piv.Position.Y - feetY()
		if r.look.mode == "hover" then
			if math.abs(lift - L.HOVER_LIFT) > L.BOB_AMP + 0.1 then worstY = false end
		elseif lift < -0.1 or lift > (r.look.hopH or 0.5) + 0.1 then worstY = false end
		info(("1 %s slot %d offset (%.2f, %.2f) lift %.2f"):format(r.id, r.slot, rel.X, rel.Z, lift))
	end
	check("1 the three are pet_power, pet_cash, pet_zoom in slots 1 to 3", next(want) == nil and slotsSeen[1] and slotsSeen[2] and slotsSeen[3])
	check("1 follow offset within 0.5 stud of the spec (Config.Pets side/behind, third out left)", worst < 0.5, ("%.2f"):format(worst))
	check("1 pets face the owner's heading (dot > 0.95)", worstFace > 0.95, ("%.3f"):format(worstFace))
	check("1 height: hop pets within their hop, hover pets 1 stud up", worstY)
	check("1 every pet part is CanQuery false, CanCollide false", (function()
		for _, r in ipairs(f) do for _, q in ipairs(r.parts) do if q.CanQuery or q.CanCollide or q.CanTouch then return false end end end
		return true
	end)())

	-- 2 ----------------------------------------------------------------------------------------------------------------
	local before = root.Position
	root.CFrame = root.CFrame + Vector3.new(0, 0, 80)
	run(3, 1 / 60)
	local snapOk = true
	for _, r in ipairs(f) do
		local piv = r.model:GetPivot().Position
		if (Vector3.new(piv.X, 0, piv.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude > 9 then snapOk = false end
	end
	check("2 a teleport of 80 studs: the pets are beside the owner within 3 frames (snap)", snapOk)
	root.CFrame = root.CFrame - Vector3.new(0, 0, 80)
	run(3, 1 / 60)
	local gotBack = (mine("follow")[1].model:GetPivot().Position - root.Position).Magnitude < 12
	check("2 and back again", gotBack, ("%.1f"):format((mine("follow")[1].model:GetPivot().Position - root.Position).Magnitude))

	-- 3 ----------------------------------------------------------------------------------------------------------------
	local maxHop, leanCash, sawMoving = 0, 0, false
	for i = 1, 90 do
		root.CFrame = root.CFrame + root.CFrame.LookVector * (10 / 60)
		seam.step(1 / 60)
		for _, r in ipairs(f) do
			if r.moving then sawMoving = true end
			if r.id == "pet_power" then maxHop = math.max(maxHop, r.model:GetPivot().Position.Y - feetY()) end
			if r.id == "pet_cash" then leanCash = math.max(leanCash, r.lean) end
		end
	end
	check("3 walking: the pets are moving, the mole hops (> 0.25 up), the pig leans", sawMoving and maxHop > 0.25 and leanCash > 0.05, ("hop %.2f lean %.2f"):format(maxHop, leanCash))
	local duck = nil
	for _, r in ipairs(f) do if r.id == "pet_zoom" then duck = r end end
	run(120, 1 / 60)
	local still = true
	for _, r in ipairs(f) do if r.moving then still = false end end
	for _, r in ipairs(f) do if r.hopPhase ~= 0 then still = false end end
	check("3 stopped: moving false, hop finished", still)
	local pig
	for _, r in ipairs(f) do if r.id == "pet_cash" then pig = r end end
	check("3 the duck leans while standing, the pig does not", duck ~= nil and pig ~= nil and duck.lean > 0.1 and pig.lean < 0.01, duck and pig and ("duck %.2f pig %.2f"):format(duck.lean, pig.lean))

	-- 4 ----------------------------------------------------------------------------------------------------------------
	cam.CameraType = Enum.CameraType.Scriptable
	local yaw = yawOf(root.CFrame)
	local back = CFrame.Angles(0, yaw, 0) * Vector3.new(0, 0, 12)
	cam.CFrame = CFrame.lookAt(root.Position + back + Vector3.new(0, 0.5, 0), root.Position)
	run(90, 1 / 60)
	local mid = nil
	local clear = true
	for _, r in ipairs(mine("follow")) do
		mid = r
		local rel = CFrame.Angles(0, yaw, 0):VectorToObjectSpace(r.model:GetPivot().Position - root.Position)
		if math.abs(rel.X) <= L.CAM_LINE + 1 or r.fadeTo > 0.5 then clear = false end
	end
	check("4 the camera behind the avatar: no follower on the camera-to-avatar line (all wider than CAM_LINE + 1, none faded)", mid ~= nil and clear)
	cam.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, 40, 0.1), root.Position) -- from above: nobody on the line
	run(90, 1 / 60)
	check("4 from above the fade stays clear", mid ~= nil and mid.fade < 0.05, mid and ("%.2f"):format(mid.fade))
	cam.CameraType = camType
	workspace:SetAttribute("HFB_PetForce", nil)
	root.Anchored = false

	-- 5 ----------------------------------------------------------------------------------------------------------------
	seam.clear()
	local camPos = cam.CFrame.Position
	local base = root.Position
	local rowsT = { [lp.UserId] = { shown = { "pet_power", "pet_cash", "pet_zoom" }, owned = { "pet_power", "pet_cash", "pet_zoom" } } }
	for i = 1, 9 do
		local uid = -100 - i
		fake(uid, base + Vector3.new(8 * i, 0, 10 + 3 * i)) -- 9 fakes at increasing distance
		rowsT[uid] = { shown = { "pet_brawler", "pet_guard", "pet_focus" }, owned = { "pet_brawler", "pet_guard", "pet_focus" } }
	end
	fake(-200, base + Vector3.new(0, 0, 400)) -- beyond FOLLOW_DIST
	rowsT[-200] = { shown = { "pet_vault" }, owned = { "pet_vault" } }
	seam.setRows(rowsT)
	for uid in pairs(rowsT) do if uid ~= lp.UserId then seam.registerRoot(uid, fakes[uid]) end end
	seam.pick()
	run(5, 1 / 60)
	local all = recs(function(r) return r.kind == "follow" end)
	local myN = 0
	local maxKept, minDropped = 0, math.huge
	local keptOwners = {}
	for _, r in ipairs(all) do
		if r.owner == lp.UserId then myN += 1 end
		keptOwners[r.owner] = (keptOwners[r.owner] or 0) + 1
	end
	local function ownerDist(uid) local rt = (uid == lp.UserId) and root or fakes[uid] return (rt.Position - cam.CFrame.Position).Magnitude end
	for uid, row in pairs(rowsT) do
		local n = keptOwners[uid] or 0
		if uid ~= lp.UserId and uid ~= -200 then
			if n > 0 then maxKept = math.max(maxKept, ownerDist(uid)) end
			if n < #row.shown then minDropped = math.min(minDropped, ownerDist(uid)) end
		end
	end
	check("5 budget: 10 owners x 3 = 30 wanted, " .. L.BUDGET_FOLLOW .. " drawn", #all == L.BUDGET_FOLLOW, #all)
	check("5 own pets always drawn (3)", myN == 3, myN)
	check("5 the far owner (400 studs, beyond FOLLOW_DIST) is not drawn", (keptOwners[-200] or 0) == 0)
	check("5 distance cut first: every owner kept is nearer than every dropped one", maxKept <= minDropped, ("kept <= %.0f, dropped >= %.0f"):format(maxKept, minDropped))
	local parts, inst = 0, 0
	local fol = folder()
	if fol then for _, d in ipairs(fol:GetDescendants()) do inst += 1 if d:IsA("BasePart") then parts += 1 end end end
	info(("5 with 24 followers: %d models, %d parts, %d instances under HFB_ClientPets"):format(modelCount(), parts, inst))
	seam.setPhone(true)
	seam.pick()
	local ph = recs(function(r) return r.kind == "follow" end)
	local phMine = 0
	for _, r in ipairs(ph) do if r.owner == lp.UserId then phMine += 1 end end
	check("5 phone: " .. L.BUDGET_FOLLOW_PHONE .. " followers, own 3 kept", #ph == L.BUDGET_FOLLOW_PHONE and phMine == 3, #ph .. " / own " .. phMine)
	seam.setPhone(nil)

	-- 8 (the 24 are up on a phone-off count again) --------------------------------------------------------------------
	seam.pick()
	local t0 = os.clock()
	local N = 300
	for _ = 1, N do seam.step(1 / 60) end
	local ms = (os.clock() - t0) / N * 1000
	check("8 step cost with 24 followers under 1.5 ms (Studio, desktop CPU)", ms < 1.5, ("%.3f ms/step"):format(ms))

	-- 6 ----------------------------------------------------------------------------------------------------------------
	seam.removeOwner(-101)
	local gone = true
	for _, r in pairs(seam.records()) do if r.owner == -101 then gone = false end end
	check("6 an owner who leaves: its pets are destroyed", gone)
	seam.setRows({})
	seam.pick()
	check("6 empty rows: no pet records, no models left under HFB_ClientPets", next(seam.records()) == nil and modelCount() == 0, modelCount())
	for uid, p in pairs(fakes) do seam.unregisterRoot(uid) p:Destroy() end
	fakes = {}

	-- 7 (tells) ---------------------------------------------------------------------------------------------------------
	seam.clear()
	local ids = { "pet_power", "pet_cash", "pet_zoom", "pet_brawler", "pet_guard", "pet_focus", "pet_vault" }
	local rowsT7 = {}
	for i, id in ipairs(ids) do
		local uid = -300 - i
		local ang = (i / #ids) * math.pi * 2
		fake(uid, root.Position + Vector3.new(math.cos(ang) * 14, 0, math.sin(ang) * 14))
		rowsT7[uid] = { shown = { id }, owned = { id } }
	end
	seam.setRows(rowsT7)
	for uid in pairs(rowsT7) do seam.registerRoot(uid, fakes[uid]) end
	seam.pick()
	local maxDev, maxScale = {}, {}
	local t1 = os.clock()
	while os.clock() - t1 < 9.5 do
		seam.step(0.05)
		-- M5 G0: only the probe's fake owners' pets (the account's own real passes give the local player default pets
		-- the server sends, which are not part of this step; M4 gate F9 errored on them at the hop loop below)
		for _, r in pairs(seam.records()) do
			if not fakes[r.owner] then continue end
			local d = maxDev[r.id] or 0
			for name, jr in pairs(r.joints) do
				if name ~= "Head" then
					local tr = jr.j.Transform
					local _, ang = tr:ToAxisAngle()
					d = math.max(d, tr.Position.Magnitude, math.abs(ang))
					if jr.scale ~= 1 then maxScale[r.id] = math.max(maxScale[r.id] or 1, jr.scale) end
				end
			end
			maxDev[r.id] = d
		end
		task.wait(0.05)
	end
	for _, id in ipairs(ids) do
		check("7 tell of " .. id .. " moves its part", (maxDev[id] or 0) > 0.01, ("dev %.3f%s"):format(maxDev[id] or 0, maxScale[id] and (" scale " .. ("%.2f"):format(maxScale[id])) or ""))
	end
	-- hop and lean while the fake owners walk
	local peak, lean = {}, {}
	for i = 1, 100 do
		for uid, p in pairs(fakes) do p.CFrame = p.CFrame + Vector3.new(0, 0, -9 / 60) end
		seam.step(1 / 60)
		for _, r in pairs(seam.records()) do
			local fk = fakes[r.owner]
			if not fk then continue end -- M5 G0: skip the local player's own pets (not a fake owner)
			local piv = r.model:GetPivot().Position
			local base0 = fk.Position.Y - fk.Size.Y / 2
			peak[r.id] = math.max(peak[r.id] or 0, piv.Y - base0)
			lean[r.id] = math.max(lean[r.id] or 0, r.lean)
		end
		task.wait()
	end
	for _, id in ipairs(ids) do
		local lk = L.PETS[id]
		if lk.mode == "hop" then
			check("7 " .. id .. " hops while its owner walks (peak lift > 0.15)", (peak[id] or 0) > 0.15, ("%.2f"):format(peak[id] or 0))
		else
			check("7 " .. id .. " floats about 1 stud up" .. ((lk.leanMove or lk.leanAlways) and " and leans" or " and does not lean"), math.abs((peak[id] or 0) - L.HOVER_LIFT) < 0.5 and (((lk.leanMove or lk.leanAlways) and (lean[id] or 0) > 0.05) or (not (lk.leanMove or lk.leanAlways) and (lean[id] or 0) < 0.01)), ("peak %.2f lean %.2f"):format(peak[id] or 0, lean[id] or 0))
		end
	end

	-- done --------------------------------------------------------------------------------------------------------------
	seam.clear()
	seam.manual(false)
	for _, p in pairs(fakes) do p:Destroy() end
	check("end: nothing left under HFB_ClientPets", modelCount() == 0)
end

local ok, err = pcall(main)
if not ok then check("probe ran without error", false, tostring(err)) end
workspace:SetAttribute("HFB_PetForce", nil)
pcall(function() workspace.CurrentCamera.CameraType = Enum.CameraType.Custom end)
pcall(function() require(lp.PlayerScripts:WaitForChild("Controllers"):WaitForChild("Pets")).seam.manual(false) end)
local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
if hrp then hrp.Anchored = false end
say("PETSPROBE-DONE fails=" .. fails)
