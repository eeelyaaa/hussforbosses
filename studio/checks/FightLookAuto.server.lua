if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Script HFB_FightLookServer (ServerScriptService), installed by studio/checks/FightLook.lua (the installer drops line 1). STUDIO ONLY: on a live
-- server it deletes itself first. Reads the hook HFB_FightLook = '<creatureId>[,titan]'; unset = does nothing.
-- About 10 s after the character and plot exist it makes the profile a test one (tutorial done, enough zones beaten), puts that boss on the
-- zone's first rolling roamer (or the Titan), stands the player in its ring and starts the fight with the game's own Fight.begin; it then
-- keeps one running (the client counters every attack, Power 1/20 of the boss's so it never wins, 120 s clock; a new one starts when it ends). Prints "FightLook: ..." lines.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then script:Destroy() return end
if not RunService:IsRunning() then return end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TestHooks = require(RS:WaitForChild("Shared"):WaitForChild("TestHooks"))
local spec = TestHooks.get("FightLook")
if typeof(spec) ~= "string" or spec == "" then return end
local function say(s: string) print("FightLook: " .. s) end
if workspace:GetAttribute("HFB_SaveOff") ~= true then
	warn("FightLook: REFUSED. Workspace HFB_SaveOff must be true before Play (the manager's profile is never loaded). Run checks/FightLook.lua in edit mode.")
	return
end
local Session = require(SSS:WaitForChild("Data"):WaitForChild("Session"))
local Systems = SSS:WaitForChild("Systems")
local Roam = require(Systems:WaitForChild("Roam"))
local Fight = require(Systems:WaitForChild("Fight"))
local Carry = require(Systems:WaitForChild("Carry"))

local creature, titan = spec:match("^([%w_]+)"), spec:find(",titan", 1, true) ~= nil
local zone = tonumber(creature:match("^z(%d+)_")) or 1
local id = if titan then ("z%d_titan"):format(zone) else ("z%d_roam1"):format(zone)

local function state(name: string, v: any): boolean
	workspace:SetAttribute("HFB_" .. name, v)
	local t = os.clock()
	while workspace:GetAttribute("HFB_" .. name) ~= nil and os.clock() - t < 8 do task.wait(0.05) end
	local ok = workspace:GetAttribute("HFB_" .. name) == nil
	if not ok then warn("FightLook: state hook " .. name .. " was not consumed in 8 s") workspace:SetAttribute("HFB_" .. name, nil) end
	task.wait(0.3)
	return ok
end
local function plotOf(p: Player): Model?
	local root = workspace:FindFirstChild("Plots")
	if not root then return nil end
	for _, m in ipairs(root:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("OwnerUserId") == p.UserId then return m end
	end
	return nil
end
local function ready(p: Player, secs: number): (Model?, BasePart?)
	local t = os.clock()
	while os.clock() - t < secs do
		local c = p.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if c and hrp and hum and hum.Health > 0 and plotOf(p) and c:IsDescendantOf(workspace) then return c, hrp :: BasePart end
		task.wait(0.2)
	end
	return nil, nil
end

local p = Players:GetPlayers()[1]
local t0 = os.clock()
while not p and os.clock() - t0 < 30 do task.wait(0.2) p = Players:GetPlayers()[1] end
if not p then warn("FightLook: no player") return end
t0 = os.clock()
while (Session.state(p) == nil or Session.state(p) == "loading") and os.clock() - t0 < 30 do task.wait(0.2) end
local char, hrp = ready(p, 40)
if not (char and hrp) then warn("FightLook: the character or the plot did not appear in 40 s") return end
say("player ready; the fight starts in about 10 s (boss " .. spec .. ", roamer " .. id .. ")")
task.wait(10)

local zones = {}
for z = 1, math.max(zone - 1, 0) do table.insert(zones, tostring(z)) end
state("SetZonesBeaten", table.concat(zones, ","))
state("TutorialStep", 14)
if titan then
	state("EventStop", "all")
	state("EventStart", ("titan,zone=%d,creature=%s,now=1"):format(zone, creature))
else
	state("ForceRoam", ("%s=%s"):format(id, creature))
end
local function waitRoamer(secs: number): boolean
	local t = os.clock()
	while os.clock() - t < secs do
		local g = Roam.get(id)
		if g and g.creatureId == creature then return true end
		task.wait(0.2)
	end
	return false
end
if not waitRoamer(20) then warn("FightLook: " .. id .. " did not become " .. creature) return end
state("SetPower", math.max(1, math.floor(Roam.get(id).power / 20))) -- r 20: the boss cannot be beaten in the clock (FightClock check a)

local lastNote = 0
local announced = false
local startedAt = 0
while p.Parent do
	if not Fight.get(p) then
		if startedAt > 0 then say(("the fight ended after %.1f s"):format(os.clock() - startedAt)) startedAt = 0 end
		announced = false
		char, hrp = ready(p, 20)
		local g = Roam.get(id)
		if char and hrp and g and g.creatureId == creature then
			pcall(Carry.take, p) -- a boss on the head blocks a fight
			local pos = Roam.positionAt(id, require(Systems:WaitForChild("Zones")).now())
			if pos then
				local hum = char:FindFirstChildOfClass("Humanoid")
				local rh = (hum and hum.HipHeight or 2) + hrp.Size.Y / 2
				local at = pos + Vector3.new(0, rh, -(Roam.extent(id).half + 2.5))
				char:PivotTo(CFrame.lookAt(at, Vector3.new(pos.X, at.Y, pos.Z)))
				hrp.AssemblyLinearVelocity = Vector3.zero
				task.wait(0.5)
				local why = Fight.canStartRoamer(p, id)
				if why == nil then
					local f = Fight.begin(p, id)
					if f then startedAt = os.clock() end
					say(f and "fight started" or "Fight.begin returned nothing")
				elseif os.clock() - lastNote > 5 then
					lastNote = os.clock()
					say("cannot start yet: " .. tostring(why))
				end
			end
		elseif os.clock() - lastNote > 5 then
			lastNote = os.clock()
			say("waiting for " .. id .. " to be " .. creature)
		end
		task.wait(1)
	else
		if not announced then
			task.wait(2.5) -- the camera's first framing and its 1.2 s settle
			if Fight.get(p) then
				announced = true
				say(("fight running (boss %s, roamer %s); runs up to 120 s, then the next one starts"):format(creature, id))
			end
		end
		task.wait(0.5)
		if startedAt > 0 and os.clock() - lastNote > 15 then
			lastNote = os.clock()
			say(("fight alive at %.0f s"):format(os.clock() - startedAt))
		end
	end
end
