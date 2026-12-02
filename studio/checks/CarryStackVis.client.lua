if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- CarryStackVis client probe (scripter E, M7 W2; team/verification/m7-carry-stack.md): the pile drawn by Controllers/Carry (own stack, from
-- Carry.State.stack) and by Controllers/CarryOthers (another player's, from CarryCount / CarryStack on a stand-in rig, as CarryVisible does).
-- Installed by checks/CarryStackVis.lua (edit mode); the server half sets Workspace.CarryStackVisStep and reads the lines this probe sends
-- through ReplicatedStorage.CarryStackVisProbe. Steps: "own3" (the server put 3 on the head), "ownDrop" (the server dropped them),
-- "others" (this probe drives a rig), "done".
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Ctl = LP:WaitForChild("PlayerScripts"):WaitForChild("Controllers")
local Carry = require(Ctl:WaitForChild("Carry"))
local Others = require(Ctl:WaitForChild("CarryOthers"))
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local ev = game:GetService("ReplicatedStorage"):WaitForChild("CarryStackVisProbe")
local fails = 0
local function check(label, ok, detail)
	if not ok then fails += 1 end
	ev:FireServer(("STACKVIS CLI %s %s%s"):format(ok and "PASS" or "FAIL", label, detail ~= nil and (" | " .. tostring(detail)) or ""))
end
local function waitFor(fn, t)
	local t0 = os.clock()
	while os.clock() - t0 < t do
		local v = fn()
		if v then return v end
		task.wait(0.05)
	end
	return nil
end
local CS = Config.CarryStack
local maxH = CS.MAX_STACK_HEIGHT

local function own3()
	local s = waitFor(function() local x = Carry.snapshot(); return x.count == 3 and x.drawn == 3 and x end, 4)
	local x = s or Carry.snapshot()
	check("own pile: the server's 3 are drawn on the head (top + 2 under it)", s ~= nil, ("count %s drawn %s"):format(tostring(x.count), tostring(x.drawn)))
	task.wait(0.3)
	x = Carry.snapshot()
	check("own pile: height <= MAX_STACK_HEIGHT (13) and over 2 bosses' worth", typeof(x.pileH) == "number" and x.pileH <= maxH + 0.05 and x.pileH > CS.heightFor(3) * 2, x.pileH)
	check("own pile: the top's feet on the pile (head target within 0.6 stud)", typeof(x.headDist) == "number" and x.headDist < 0.6, x.headDist)
	check("own pile: Carry.full() at the limit 3, Carry.count() 3", Carry.full() == true and Carry.count() == 3)
	local okL, xline = pcall(function() return require(game:GetService("ReplicatedStorage").Shared.Skin).get("Names.ui.carry.stackCount") end)
	check("own pile: one label over the top (LEVEL ..., x3 when the skin has stackCount)", typeof(x.lvl) == "string" and (not (okL and type(xline) == "string") or x.lvl:find("3", 1, true) ~= nil), x.lvl)
end

local function ownDrop()
	local s = waitFor(function() local x = Carry.snapshot(); return x.dropped and x.droppedN == 3 and x end, 4)
	local x = s or Carry.snapshot()
	check("own drop: nothing on the head, the 3 lie on the ground with one plate", s ~= nil and x.drawn == 0, ("droppedN %s drawn %s plate %s"):format(tostring(x.droppedN), tostring(x.drawn), tostring(x.plate)))
end

local function others()
	local ID = -78
	local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
	local base = (root and root.Position or Vector3.new(0, 5, 0)) + Vector3.new(14, 0, 0)
	local rig = Instance.new("Model")
	rig.Name = "HFB_CarryStackStandIn"
	local hrp = Instance.new("Part") hrp.Name = "HumanoidRootPart" hrp.Size = Vector3.new(2, 2, 1) hrp.Anchored = true hrp.CanCollide = false
	hrp.CFrame = CFrame.new(base) hrp.Parent = rig
	local head = Instance.new("Part") head.Name = "Head" head.Size = Vector3.new(2, 1, 1) head.Anchored = true head.CanCollide = false
	head.CFrame = CFrame.new(base + Vector3.new(0, 2.5, 0)) head.Parent = rig
	rig.PrimaryPart = hrp
	rig:SetAttribute("StandInUserId", ID)
	rig.Parent = workspace
	Others._addStandIn(rig)
	rig:SetAttribute("CarryCreature", "z1_t3")
	rig:SetAttribute("CarryUid", "stack-3")
	rig:SetAttribute("CarryLevel", 2)
	rig:SetAttribute("CarrySpeed", Config.Carry.WALK)
	rig:SetAttribute("CarryCount", 3)
	rig:SetAttribute("CarryStack", "z1_t1:1:;z1_t2:1:titan;z1_t3:2:")
	rig:SetAttribute("CarryState", "carrying")
	local snap = waitFor(function() local s = Others.snapshot()[ID]; return s and s.carried and s.drawn == 3 and s end, 4)
	local s = Others.snapshot()[ID] or {}
	check("other player's pile: 3 drawn on their head (CarryStack)", snap ~= nil, ("drawn %s"):format(tostring(s.drawn)))
	task.wait(0.3)
	s = Others.snapshot()[ID] or {}
	check("other player's pile: the top's feet on the pile (within 0.6 stud)", typeof(s.headDist) == "number" and s.headDist < 0.6, s.headDist)
	local top = s.model
	local topY = top and top:GetPivot().Position.Y or 0
	check("other player's pile: the top stands above the head by the two under it (> 2 x 4 studs)", top ~= nil and topY - head.Position.Y > CS.heightFor(3) * 2, topY - head.Position.Y)
	-- one boss off the top: 2 left
	rig:SetAttribute("CarryCreature", "z1_t2")
	rig:SetAttribute("CarryUid", "stack-2")
	rig:SetAttribute("CarryCount", 2)
	rig:SetAttribute("CarryStack", "z1_t1:1:;z1_t2:1:titan")
	local two = waitFor(function() local x = Others.snapshot()[ID]; return x and x.carried and x.drawn == 2 and x end, 3)
	check("other player's pile: after a place, 2 drawn", two ~= nil)
	-- dropped pile: one plate
	rig:SetAttribute("CarryDropPos", base - Vector3.new(0, 3, 0))
	rig:SetAttribute("CarryGraceEnds", workspace:GetServerTimeNow() + 8)
	rig:SetAttribute("CarryState", "dropped")
	local d = waitFor(function() local x = Others.snapshot()[ID]; return x and x.dropped and x.droppedN == 2 and x end, 3)
	check("other player's dropped pile: 2 lying, one plate, nothing on the head", d ~= nil and d.drawn == 0, d and d.plate)
	-- single carry (no CarryStack): exactly the old drawing
	for _, k in ipairs({ "CarryDropPos", "CarryGraceEnds", "CarryCount", "CarryStack" }) do rig:SetAttribute(k, nil) end
	rig:SetAttribute("CarryState", "carrying")
	local one = waitFor(function() local x = Others.snapshot()[ID]; return x and x.carried and x.drawn == 1 and x end, 3)
	check("other player's single carry (no CarryStack attribute): one boss, as before", one ~= nil)
	rig:Destroy()
	task.wait(0.3)
	check("stand-in gone: nothing left", Others.snapshot()[ID] == nil or not Others.snapshot()[ID].carried)
	Others._removeStandIn(rig)
end

local done = {}
local function onStep()
	local st = workspace:GetAttribute("CarryStackVisStep")
	if type(st) ~= "string" or done[st] then return end
	done[st] = true
	if st == "own3" then own3()
	elseif st == "ownDrop" then ownDrop()
	elseif st == "others" then others()
	elseif st == "done" then ev:FireServer(("STACKVIS-CLIENT-DONE fails=%d"):format(fails)) return end
	ev:FireServer("STACKVIS-STEP " .. st)
end
workspace:GetAttributeChangedSignal("CarryStackVisStep"):Connect(onStep)
onStep()
