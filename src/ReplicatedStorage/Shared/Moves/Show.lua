--!nonstrict
-- Moves/Show: Studio-only demos of the walk and the pad extras for the on-screen looks (M3-F2-1 + F3-1; team/test-hooks.md, FxShow).
-- Set Workspace attribute HFB_FxShow = "<creatureId>:<what>" on the client, standing on the review line (the nearest
-- model of that creature at rest is cloned; nothing real is touched):
--   walk    the boss walks a straight line past a row of ground markers at the roam speed (Show.SPEED), stops, turns round, walks back
--   turn    three short legs with a stop and a 150 degree turn between them (the step-in-place and the roll into the turn)
--   pad1..pad4  the pad extra three times on a placed boss (halfIdle underneath), 0.8 s apart
--   notice  the head turns to the camera from a boss standing 60 degrees away; cheer: the cheer move
-- The demo ground and the clone are removed by the next run, or when it ends. Never used on a live server (BossMoves only loads it in Studio).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Skin = require(ReplicatedStorage.Shared.Skin)

local Show = {}
Show.SPEED = 4 -- studs a second: the roam speed the spec's stride table is written for

local current -- { token, folder, model, BM }

local function clear()
	if current then
		current.dead = true
		if current.model then
			pcall(current.BM.stop, current.model)
		end
		if current.folder then
			current.folder:Destroy()
		end
		current = nil
	end
end

local function isOurs(d)
	return d:FindFirstAncestor("HFB_MovesShow") ~= nil
end

local function candidates(id)
	local list = {}
	local line = workspace:FindFirstChild("ReviewLine") -- stream-ok: Studio demo, a missing line falls back to the whole Workspace
	for _, root in ipairs({ line, workspace }) do
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("Model") and not isOurs(d) and d:FindFirstChild("Body") and (d:GetAttribute("CreatureId") == id or d.Name == "Boss_" .. id) then
					table.insert(list, d)
				end
			end
			if #list > 0 then
				break
			end
		end
	end
	return list
end

-- A boss that no BossMoves state is posing right now (the review line's driver cycles the real ones through their moves).
local function pickSource(BM, id)
	local deadline = os.clock() + 3
	repeat
		local list = candidates(id)
		for _, m in ipairs(list) do
			if BM.restPivot(m) == nil then
				return m
			end
		end
		if #list == 0 then
			return nil
		end
		task.wait(0.1)
	until os.clock() > deadline
	return candidates(id)[1]
end

local function flat(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
end

local function rotate(v, deg)
	return CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(v)
end

function Show.run(BM, spec)
	clear()
	local id, what = spec:match("^([%w_]+):(%w+)$")
	if not id then
		return
	end
	local src = pickSource(BM, id)
	if not src then
		warn("Moves.Show: no model for " .. id)
		return
	end
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or src:GetPivot().Position
	local look = flat(cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1))
	local right = look:Cross(Vector3.yAxis)
	local groundY = src:GetPivot().Position.Y
	local center = Vector3.new(camPos.X, groundY, camPos.Z) + look * 45

	local token = {}
	local folder = Instance.new("Folder")
	folder.Name = "HFB_MovesShow"
	folder.Parent = workspace
	current = { token = token, folder = folder, BM = BM }

	local slab = Instance.new("Part")
	slab.Name = "Ground"
	slab.Anchored, slab.CanCollide, slab.CanQuery, slab.CanTouch = true, false, false, false
	slab.Size = Vector3.new(50, 1, 80) -- its local Z runs along the walking line
	slab.CFrame = CFrame.lookAt(center - Vector3.new(0, 0.5 - 0.05, 0), center - Vector3.new(0, 0.5 - 0.05, 0) + right)
	slab.Color = Skin.get("Tokens.colors.padStone")
	slab.Parent = folder
	-- ground markers every 3 studs along the walking line (a foot that slides drifts against them)
	for i = -13, 13 do
		local peg = Instance.new("Part")
		peg.Name = "Marker"
		peg.Anchored, peg.CanCollide, peg.CanQuery, peg.CanTouch = true, false, false, false
		peg.Size = Vector3.new(0.5, 0.15, 3)
		peg.CFrame = CFrame.lookAt(center + right * (i * 3) + Vector3.new(0, 0.1, 0), center + right * (i * 3) + look + Vector3.new(0, 0.1, 0))
		peg.Color = Skin.get("Tokens.colors.ink")
		peg.Parent = folder
	end

	local model = src:Clone()
	model.Name = "HFB_MovesShowBoss"
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") then
			d.Transform = CFrame.identity
		end
	end
	model:SetAttribute("PadBoss", nil)
	model.Parent = folder
	current.model = model
	local function alive()
		return current and current.token == token and model.Parent ~= nil
	end

	if what == "walk" or what == "turn" then
		local pos = center - right * (what == "walk" and 24 or 12)
		local heading = right
		model:PivotTo(CFrame.lookAt(pos, pos + heading))
		BM.walk(model, Show.SPEED, heading) -- creates the state at this pose
		local legs = {}
		if what == "walk" then
			legs = { { dist = 48, turn = 180 }, { dist = 48, turn = 0 } }
		else
			legs = { { dist = 14, turn = 150 }, { dist = 14, turn = 150 }, { dist = 14, turn = 0 } }
		end
		task.spawn(function()
			local tick = 0
			local function frame(speed) -- one rendered frame: the boss moves by speed x dt; returns dt, or nil when the demo is over
				local dt = RunService.RenderStepped:Wait()
				if not alive() then
					return nil
				end
				pos += heading * speed * dt
				BM.place(model, CFrame.lookAt(pos, pos + heading))
				tick += dt
				if tick >= 1 / 15 then
					tick = 0
					BM.walk(model, speed, heading)
				end
				return dt
			end
			for _, leg in ipairs(legs) do
				local walked = 0
				while walked < leg.dist do
					local dt = frame(Show.SPEED)
					if not dt then
						return
					end
					walked += Show.SPEED * dt
				end
				if leg.turn ~= 0 then
					heading = rotate(heading, leg.turn) -- the clock's heading snaps; the drawn boss turns
					local t0 = os.clock()
					while os.clock() - t0 < 1.6 do
						if not frame(0) then
							return
						end
					end
				end
			end
			clear()
		end)
		return
	end

	-- the pad demos: a placed boss on the half idle, facing the camera
	local standAt = center
	local facing = what == "notice" and rotate(-look, 60) or -look
	model:PivotTo(CFrame.lookAt(standAt, standAt + facing))
	BM.loop(model, "halfIdle", { pad = false }) -- the demo plays the extras itself
	task.spawn(function()
		task.wait(0.6)
		for _ = 1, 3 do
			if not alive() then
				return
			end
			local opts
			if what == "notice" then
				local rel = (BM.restPivot(model) or model:GetPivot()):PointToObjectSpace(camPos)
				local yaw = math.clamp(math.deg(math.atan2(-rel.X, -rel.Z)), -70, 70)
				opts = { ryScale = yaw / 70 }
			end
			BM.play(model, what, opts)
			local t0 = os.clock()
			repeat
				task.wait(0.1)
			until not alive() or not BM.isPlaying(model, what) or os.clock() - t0 > 6
			task.wait(0.8)
		end
		clear()
	end)
end

Show.clear = clear
return Show
