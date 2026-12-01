if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- CarryVisible client probe: the local carry is unchanged and never drawn twice; a stand-in rig plays "the other player" for
-- Controllers/CarryOthers (carrying, following the head, dropped with its plate, cleared, removed with the rig); the name board fits.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local LP = Players.LocalPlayer
local Ctl = LP:WaitForChild("PlayerScripts"):WaitForChild("Controllers")
local Carry = require(Ctl:WaitForChild("Carry"))
local Others = require(Ctl:WaitForChild("CarryOthers"))
local BossVisuals = require(Ctl:WaitForChild("BossVisuals"))
local Clock = require(Ctl:WaitForChild("Clock"))
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local ev = game:GetService("ReplicatedStorage"):WaitForChild("CarryVisibleProbe")
local fails = 0
local function check(label, ok, detail)
	if not ok then fails += 1 end
	ev:FireServer(("CARRYVIS CLI %s %s%s"):format(ok and "PASS" or "FAIL", label, detail ~= nil and (" | " .. tostring(detail)) or ""))
end
local function waitFor(fn, t)
	local t0 = os.clock()
	while os.clock() - t0 < (t or 2) do
		local v = fn()
		if v then return v end
		task.wait(0.05)
	end
	return fn()
end
local function fxCount(attr, id)
	local n = 0
	local fx = workspace:FindFirstChild("HFB_ClientFx")
	if fx then
		for _, d in ipairs(fx:GetDescendants()) do
			if d:IsA("Model") and d:GetAttribute(attr) == id then n += 1 end
		end
	end
	return n
end

local function standIn()
	local ID = -77
	local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
	local base = (root and root.Position or Vector3.new(0, 5, 0)) + Vector3.new(12, 0, 0)
	local rig = Instance.new("Model")
	rig.Name = "HFB_CarryStandIn"
	local hrp = Instance.new("Part") hrp.Name = "HumanoidRootPart" hrp.Size = Vector3.new(2, 2, 1) hrp.Anchored = true hrp.CanCollide = false
	hrp.CFrame = CFrame.new(base) hrp.Parent = rig
	local head = Instance.new("Part") head.Name = "Head" head.Size = Vector3.new(2, 1, 1) head.Anchored = true head.CanCollide = false
	head.CFrame = CFrame.new(base + Vector3.new(0, 2.5, 0)) head.Parent = rig
	rig.PrimaryPart = hrp
	rig:SetAttribute("StandInUserId", ID)
	rig.Parent = workspace
	Others._addStandIn(rig)
	local before = BossVisuals.outlineState().candidates
	rig:SetAttribute("CarryCreature", "z1_t1")
	rig:SetAttribute("CarryUid", "standin-1")
	rig:SetAttribute("CarryLevel", 3)
	rig:SetAttribute("CarrySpeed", Config.Carry.WALK)
	rig:SetAttribute("CarryState", "carrying")
	local snap = waitFor(function() local s = Others.snapshot()[ID]; return s and s.carried and s end, 3)
	check("other carrier: the boss is drawn on the head", snap ~= nil and snap.carried == true)
	local m = snap and snap.model
	if m then
		local h = m:GetAttribute("H")
		check(("other carrier: same size as the local carry (H <= MAX_HEIGHT %s)"):format(tostring(Config.Carry.MAX_HEIGHT)), typeof(h) == "number" and h <= Config.Carry.MAX_HEIGHT + 1e-3, h)
		check("other carrier: the same creature", m:GetAttribute("CreatureId") == "z1_t1", m:GetAttribute("CreatureId"))
		check("other carrier: LEVEL label reads level 3", snap.lvl ~= nil and string.find(snap.lvl, "3") ~= nil, snap.lvl)
		check("other carrier: outline candidate registered", BossVisuals.outlineState().candidates >= before + 1, ("%d -> %d"):format(before, BossVisuals.outlineState().candidates))
		task.wait(0.3)
		local s1 = Others.snapshot()[ID]
		check("other carrier: feet within 0.3 stud of the head target", s1.headDist ~= nil and s1.headDist < 0.3, s1.headDist)
		rig:PivotTo(rig:GetPivot() + Vector3.new(0, 0, 8))
		task.wait(0.3)
		local s2 = Others.snapshot()[ID]
		local headTop = rig.Head.Position.Y + 0.5
		local at = s2.at or m:GetPivot().Position -- where the re-base put it this frame (BossMoves' Heartbeat rewrites the raw pose after)
		check("other carrier: follows the head when the carrier moves", s2.headDist ~= nil and s2.headDist < 0.3 and (Vector3.new(at.X, 0, at.Z) - Vector3.new(rig.Head.Position.X, 0, rig.Head.Position.Z)).Magnitude < 1.5 and at.Y > headTop - 0.5, ("dist %s at %s head %s"):format(tostring(s2.headDist), tostring(at), tostring(rig.Head.Position)))
		check("other carrier: not marked as the LOCAL carry (no CarryUid on the model)", m:GetAttribute("CarryUid") == nil)
	end
	-- dropped
	rig:SetAttribute("CarryDropPos", rig.HumanoidRootPart.Position - Vector3.new(0, 3, 0))
	rig:SetAttribute("CarryGraceEnds", Clock.now() + Config.Carry.GRAB_S)
	rig:SetAttribute("CarryState", "dropped")
	local d = waitFor(function() local s = Others.snapshot()[ID]; return s and s.dropped and s end, 2)
	check("other drop: the lying boss and its timer plate are drawn", d ~= nil and d.dropped and not d.carried, d and d.plate)
	check("other drop: plate counts down from GRAB_S", d ~= nil and tonumber(d.plate) ~= nil and tonumber(d.plate) <= Config.Carry.GRAB_S and tonumber(d.plate) >= Config.Carry.GRAB_S - 1, d and d.plate)
	check("other drop: the head copy is gone", fxCount("CarriedBy", ID) == 0, fxCount("CarriedBy", ID))
	task.wait(1.2)
	local d2 = Others.snapshot()[ID]
	check("other drop: the plate ticks", d2 and tonumber(d2.plate) ~= nil and tonumber(d2.plate) < tonumber(d.plate or 99), d2 and d2.plate)
	-- cleared (grace over / grabbed by the server's word)
	for _, k in ipairs({ "CarryState", "CarryCreature", "CarryUid", "CarryLevel", "CarrySpeed", "CarryDropPos", "CarryGraceEnds" }) do rig:SetAttribute(k, nil) end
	task.wait(0.2)
	check("cleared: nothing drawn, both models destroyed", Others.snapshot()[ID] == nil and fxCount("CarriedBy", ID) == 0 and fxCount("DroppedBy", ID) == 0)
	-- carrying again, then the character goes away (streamed out / left)
	rig:SetAttribute("CarryCreature", "z1_t2") rig:SetAttribute("CarryUid", "standin-2") rig:SetAttribute("CarryState", "carrying")
	local again = waitFor(function() local s = Others.snapshot()[ID]; return s and s.carried end, 3)
	check("carrying again: drawn (z1_t2)", again == true)
	rig.Parent = nil
	task.wait(0.3)
	check("character removed: the drawing is removed", fxCount("CarriedBy", ID) == 0, fxCount("CarriedBy", ID))
	rig.Parent = workspace
	local back = waitFor(function() local s = Others.snapshot()[ID]; return s and s.carried end, 2)
	check("character back (streamed in again): drawn again", back == true)
	rig:Destroy()
	task.wait(0.4)
	check("rig destroyed: nothing left", fxCount("CarriedBy", ID) == 0 and Others.snapshot()[ID] == nil)
	Others._removeStandIn(rig)
end

local function board(raw)
	local id, name = raw:match("^board|(%d+)|(.*)$")
	id = tonumber(id)
	local b
	for _, x in ipairs(CollectionService:GetTagged("HFB_NameBoard")) do
		if x.Parent and x.Parent:GetAttribute("PlotId") == id then b = x end
	end
	if not b then check("board " .. tostring(id) .. " streamed in", false) return end
	task.wait(1)
	local NameBoards = require(Ctl:WaitForChild("NameBoards"))
	local labels = NameBoards.labels(b)
	local dims = { b.Size.X, b.Size.Y, b.Size.Z } table.sort(dims)
	for _, l in ipairs(labels) do
		local g = l.Parent
		local p = Instance.new("GetTextBoundsParams")
		p.Text = l.Text p.Font = l.FontFace p.Size = l.TextSize p.Width = 100000
		local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, p)
		local inkW = ok and bounds.X + 8 or math.huge -- the stroke, 4 px each side
		local clearW = (dims[3] - 2 * 1.0) * g.PixelsPerStud -- the face between the two 1-stud entrance posts
		check(("board %q face %s: text + stroke inside the label"):format(name, g.Face.Name), inkW <= l.AbsoluteSize.X + 0.5, ("ink %.0f label %.0f size %d"):format(inkW, l.AbsoluteSize.X, l.TextSize))
		check(("board %q face %s: clear of the posts with margin (ink <= %.0f - 2 x 20 px)"):format(name, g.Face.Name, clearW), inkW <= clearW - 40, ("ink %.0f"):format(inkW))
		if name == "eeelya" then
			check("board short name keeps the old size (100 px: the engine cap, what 110 always drew)", l.TextSize == 100, l.TextSize)
		end
		ev:FireServer(("CARRYVIS CLI info board %q %s textSize=%d ink=%.0f label=%.0f"):format(name, g.Face.Name, l.TextSize, inkW, l.AbsoluteSize.X))
	end
end

local last
local function onStep()
	local v = workspace:GetAttribute("CarryVisStep")
	if v == last then return end
	last = v
	if v == "localCarry" then
		local s = Carry.snapshot()
		check("local carry: own view unchanged (drawn on the own head, Carry.State)", s.st == "carrying" and s.carried == true, ("%s %s"):format(tostring(s.st), tostring(s.carried)))
		check("local carry: CarryOthers never draws the local player", Others.snapshot()[LP.UserId] == nil and fxCount("CarriedBy", LP.UserId) == 0)
		check("local carry: speed in Carry.State == the walk speed (REL-CARRY-13)", Carry.info().speed == LP.Character.Humanoid.WalkSpeed, Carry.info().speed)
	elseif v == "localDropped" then
		local s = Carry.snapshot()
		check("local drop: own dropped boss drawn, not duplicated", s.dropped == true and fxCount("DroppedBy", LP.UserId) == 0)
	elseif v == "afterRespawn" then
		local s = Carry.snapshot()
		check("respawn: own carry cleared", s.carried == false and s.dropped == false)
	elseif v == "standIn" then
		task.spawn(standIn)
	elseif type(v) == "string" and v:sub(1, 6) == "board|" then
		task.spawn(board, v)
	elseif v == "done" then
		ev:FireServer(("CARRYVIS-CLIENT-DONE fails=%d"):format(fails))
	end
end
workspace:GetAttributeChangedSignal("CarryVisStep"):Connect(onStep)
onStep()
