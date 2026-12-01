if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Client probe of the parked pets on the plot fence (source of LocalScript HFB_PetFenceProbe; PetFence.lua strips this first line). Lines go to the
-- server (RemoteEvent PetFenceProbe) and print as "PETFENCE ...". Uses Controllers/Pets.seam with a fake owner per plot (the plot's OwnerUserId is
-- set on this client only and put back). Per plot (1 left, 3 back, 7 right: three orientations) and with 1, 2 and 4 parked pets:
--   base on the top rail (within 0.2 of its top, hover pets + PLOT_HOVER_FLOAT), centre over that rail of the OWNER's Fence, no overlap between pets,
--   clear of posts / name board / its posts / entrance, inside the plot's fence line, looking OUT (dot with the outward normal > 0.9), order kept when
--   one starts following, and the fallback row beside the bag with the Fence hidden (and back on the fence when it returns).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ev = RS:WaitForChild("PetFenceProbe", 20)
local lp = Players.LocalPlayer
local fails, passes = 0, 0
local function say(line) print("PETFENCE " .. line) if ev then ev:FireServer(line) end end
local function check(label, ok, extra)
	if ok then passes += 1 else fails += 1 end
	say((ok and "PASS " or "FAIL ") .. label .. (extra ~= nil and (" (" .. tostring(extra) .. ")") or ""))
end
local function info(l) say("INFO " .. l) end

local PLOTS = { { id = 1, at = Vector3.new(50, 4, 197) }, { id = 3, at = Vector3.new(125, 4, 68) }, { id = 7, at = Vector3.new(362, 4, 143) } }
local ORDER = { "pet_power", "pet_cash", "pet_zoom", "pet_brawler" } -- widest first: the mole is 4.5 wide

local function aabb(model)
	local cf, size = model:GetBoundingBox()
	local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
		local c = (cf * CFrame.new(size.X / 2 * sx, size.Y / 2 * sy, size.Z / 2 * sz)).Position
		lo = Vector3.new(math.min(lo.X, c.X), math.min(lo.Y, c.Y), math.min(lo.Z, c.Z))
		hi = Vector3.new(math.max(hi.X, c.X), math.max(hi.Y, c.Y), math.max(hi.Z, c.Z))
	end end end
	return lo, hi
end
local function partBox(p) return p.Position - p.Size / 2, p.Position + p.Size / 2 end
local function overlap3(alo, ahi, blo, bhi, tol)
	return ahi.X - blo.X > tol and bhi.X - alo.X > tol and ahi.Y - blo.Y > tol and bhi.Y - alo.Y > tol and ahi.Z - blo.Z > tol and bhi.Z - alo.Z > tol
end

local function main()
	local Pets = require(script.Parent:WaitForChild("Controllers"):WaitForChild("Pets"))
	local seam = Pets.seam
	local Config = require(RS.Shared.Config)
	local L = Config.PetsLook
	lp.Character = lp.Character or lp.CharacterAdded:Wait()
	task.wait(2)
	local cam = workspace.CurrentCamera
	local camType = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	seam.manual(true)
	seam.clear()
	seam.setPhone(false)
	local fake = Instance.new("Part") fake.Anchored = true fake.CanCollide = false fake.CanQuery = false fake.Transparency = 1 fake.Size = Vector3.new(2, 2, 1) fake.Parent = workspace

	local only = workspace:GetAttribute("HFB_PetFencePlots") -- optional studio-script switch: "7" or "1,7" runs just those plots (a full run takes about 45 s)
	for _, def in ipairs(PLOTS) do
		if only and not table.find(string.split(tostring(only), ","), tostring(def.id)) then continue end
		local tag = "plot " .. def.id
		pcall(function() lp:RequestStreamAroundAsync(def.at, 10) end)
		local plot = workspace:WaitForChild("Plots"):WaitForChild("Plot" .. def.id)
		local t0 = os.clock()
		while os.clock() - t0 < 15 and not (plot:FindFirstChild("Bag") and plot:FindFirstChild("Fence") and #plot.Fence:GetChildren() >= 60 and plot:FindFirstChild("NameBoard")) do task.wait(0.25) end
		local fence, bag = plot:FindFirstChild("Fence"), plot:FindFirstChild("Bag")
		if not (fence and bag) then check(tag .. ": plot streamed in (Fence, Bag)", false) continue end
		local uid = -9100 - def.id
		local origOwner = plot:GetAttribute("OwnerUserId")
		plot:SetAttribute("OwnerUserId", uid)
		cam.CFrame = CFrame.lookAt(def.at + Vector3.new(0, 25, 0) + Vector3.new(0, 0, 30), def.at)
		fake.CFrame = CFrame.new(def.at + Vector3.new(0, 3, 0))
		seam.registerRoot(uid, fake)

		-- the plot's own parts
		local rails, posts, minX, maxX, minZ, maxZ, topY = {}, {}, math.huge, -math.huge, math.huge, -math.huge, -math.huge
		for _, d in ipairs(fence:GetChildren()) do
			if d:IsA("BasePart") then
				if d.Name == "Rail" then table.insert(rails, d) topY = math.max(topY, d.Position.Y + d.Size.Y / 2) end
				if d.Name == "Post" or d.Name == "Corner" then table.insert(posts, d) end
				minX, maxX = math.min(minX, d.Position.X - d.Size.X / 2), math.max(maxX, d.Position.X + d.Size.X / 2)
				minZ, maxZ = math.min(minZ, d.Position.Z - d.Size.Z / 2), math.max(maxZ, d.Position.Z + d.Size.Z / 2)
			end
		end
		local centre = Vector3.new((minX + maxX) / 2, 0, (minZ + maxZ) / 2)
		local topRails = {}
		for _, r in ipairs(rails) do if r.Position.Y + r.Size.Y / 2 >= topY - 0.05 then table.insert(topRails, r) end end
		local others = {}
		for _, n in ipairs({ "NameBoard", "NameBoardPostA", "NameBoardPostB", "Entrance" }) do local o = plot:FindFirstChild(n) if o then table.insert(others, o) end end
		info(("%s: %d rails (%d top), %d posts, %d other pieces, fence box X %.0f..%.0f Z %.0f..%.0f"):format(tag, #rails, #topRails, #posts, #others, minX, maxX, minZ, maxZ))

		local function parked(n, shown)
			local owned = {}
			for i = 1, n do owned[i] = ORDER[i] end
			seam.setRows({ [uid] = { shown = shown or {}, owned = owned } })
			seam.pick()
			for _ = 1, 6 do seam.step(1 / 30) end
			local out = {}
			for _, r in pairs(seam.records()) do if r.owner == uid and r.kind == "plot" then table.insert(out, r) end end
			table.sort(out, function(a, b) return a.slot < b.slot end)
			return out
		end

		for _, n in ipairs({ 1, 2, 4 }) do
			local list = parked(n)
			local t = ("%s, %d parked"):format(tag, n)
			check(t .. ": every pet has a fence seat", #list == n and (function() for _, r in ipairs(list) do if not r.seat then return false end end return true end)(), #list)
			local boxes, baseOk, centreOk, faceOk, lineOk, postOk, otherOk = {}, true, true, true, true, true, true
			local worst = 0
			local frontOk = true
			for _, r in ipairs(list) do
				local lo, hi = aabb(r.model)
				local cf, size = r.model:GetBoundingBox()
				local float = if r.look.mode == "hover" then L.PLOT_HOVER_FLOAT else 0
				boxes[r] = { lo, hi }
				local base = lo.Y
				local c = cf.Position
				-- the rail under the centre: top-rail parts of THIS plot's Fence only
				local under
				for _, rl in ipairs(topRails) do
					local rlo, rhi = partBox(rl)
					if c.X >= rlo.X - 0.05 and c.X <= rhi.X + 0.05 and c.Z >= rlo.Z - 0.05 and c.Z <= rhi.Z + 0.05 then under = rl end
				end
				if under then
					local ent = plot:FindFirstChild("Entrance")
					local eAlongX = ent.Size.X >= ent.Size.Z
					local rAlongX = under.Size.X >= under.Size.Z
					if not (eAlongX == rAlongX and math.abs((if eAlongX then ent.Position.Z else ent.Position.X) - (if rAlongX then under.Position.Z else under.Position.X)) <= 3) then frontOk = false end
				end
				if not under then centreOk = false else
					local err = math.abs(base - (under.Position.Y + under.Size.Y / 2 + float))
					worst = math.max(worst, err)
					if err > 0.2 then baseOk = false end
					if under.Parent ~= fence then centreOk = false end
				end
				if c.X < minX - 0.6 or c.X > maxX + 0.6 or c.Z < minZ - 0.6 or c.Z > maxZ + 0.6 then lineOk = false end
				for _, po in ipairs(posts) do local plo, phi = partBox(po) if overlap3(lo, hi, plo, phi, 0.02) then postOk = false end end
				for _, o in ipairs(others) do local olo, ohi = partBox(o) if overlap3(lo, hi, olo, ohi, 0.02) then otherOk = false end end
				-- facing out: the outward normal of the pet's fence section = the rail's side of the plot centre
				local nrm
				if under then
					if under.Size.X >= under.Size.Z then nrm = Vector3.new(0, 0, if under.Position.Z >= centre.Z then 1 else -1) else nrm = Vector3.new(if under.Position.X >= centre.X then 1 else -1, 0, 0) end
				end
				local look = r.model:GetPivot().LookVector
				if not nrm or look:Dot(nrm) <= 0.9 then faceOk = false end
				local away = (Vector3.new(c.X, 0, c.Z) - centre).Unit
				if look:Dot(away) <= 0 then faceOk = false end
			end
			local overlapOk = true
			for i = 1, #list do for j = i + 1, #list do
				local a, b = boxes[list[i]], boxes[list[j]]
				if overlap3(a[1], a[2], b[1], b[2], 0.02) then overlapOk = false end
			end end
			check(t .. ": base on the top rail's top (within 0.2; hover pets + float)", baseOk, ("worst %.3f"):format(worst))
			check(t .. ": centre over a top rail of the owner's Fence", centreOk)
			check(t .. ": no two pets overlap", overlapOk)
			check(t .. ": clear of every post (no sinking)", postOk)
			check(t .. ": clear of the name board, its posts and the entrance", otherOk)
			check(t .. ": inside the plot's own fence line", lineOk)
			check(t .. ": on the front fence (the entrance's line) while it has room", frontOk)
			check(t .. ": looking OUT (dot with the section's outward normal > 0.9, away from the plot centre)", faceOk)
			if n == 4 then
				for _, r in ipairs(list) do info(("%s: %s sec %d at (%.1f, %.1f, %.1f) look (%.0f, %.0f)"):format(t, r.id, r.seat and r.seat.sec or -1, r.seat and r.seat.pos.X or 0, r.seat and r.seat.pos.Y or 0, r.seat and r.seat.pos.Z or 0, r.model:GetPivot().LookVector.X, r.model:GetPivot().LookVector.Z)) end
			end
		end

		-- order kept: the second pet starts following; the rest keep the owner's order and none moves to a farther section
		local before = parked(4)
		local secBefore, ids = {}, {}
		for _, r in ipairs(before) do secBefore[r.id] = r.seat and r.seat.sec or 99 table.insert(ids, r.id) end
		local after = parked(4, { "pet_cash" })
		local seq, okOrder = {}, true
		for _, r in ipairs(after) do
			table.insert(seq, r.id)
			if not r.seat or r.seat.sec > secBefore[r.id] then okOrder = false end
		end
		okOrder = okOrder and table.concat(seq, ",") == "pet_power,pet_zoom,pet_brawler"
		check(plot.Name .. ": order stable when a pet starts following (owner's order kept, no pet moves to a farther section)", okOrder, table.concat(seq, ","))
		info(plot.Name .. ": before " .. table.concat(ids, ","))

		-- fallback: Fence hidden
		fence.Parent = nil
		local fb = parked(4)
		local bagCf = bag:GetBoundingBox()
		local fbOk = #fb == 4
		for _, r in ipairs(fb) do if r.seat ~= nil or (r.model:GetPivot().Position - bagCf.Position).Magnitude > 30 then fbOk = false end end
		check(plot.Name .. ": Fence hidden: the row beside the bag, no seat (and a warn once)", fbOk, #fb)
		fence.Parent = plot
		local back = parked(4)
		local backOk = #back == 4
		for _, r in ipairs(back) do if not r.seat then backOk = false end end
		check(plot.Name .. ": Fence back (streamed in): the pets go back on it", backOk)

		seam.setRows({})
		seam.pick()
		seam.unregisterRoot(uid)
		plot:SetAttribute("OwnerUserId", origOwner)
	end
	seam.clear()
	seam.manual(false)
	fake:Destroy()
	cam.CameraType = camType
end

local ok, err = pcall(main)
if not ok then check("probe ran without error", false, tostring(err)) end
pcall(function() workspace.CurrentCamera.CameraType = Enum.CameraType.Custom end)
pcall(function() require(lp.PlayerScripts:WaitForChild("Controllers"):WaitForChild("Pets")).seam.manual(false) end)
say(("PETFENCE-DONE passes=%d fails=%d"):format(passes, fails))
