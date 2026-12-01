if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- CarryVisible server probe: the carry's Player attributes through begin / drop / lose / take / respawn (REL-CARRY-12), WalkSpeed the
-- same before and during a carry (REL-CARRY-13), and the name board strings for the client (REL-NB-3). Steps go to the client probe
-- through Workspace.CarryVisStep.
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Carry = require(SSS.Systems.Carry)
local Session = require(SSS.Data.Session)
local Plots = require(SSS.Systems.Plots)
local Boosts = require(SSS.Systems.Boosts)
local fails = 0
game:GetService("ReplicatedStorage"):WaitForChild("CarryVisibleProbe").OnServerEvent:Connect(function(_, line) print(tostring(line)) end)
local function check(label, ok, detail)
	if not ok then fails += 1 end
	print(("CARRYVIS SRV %s %s%s"):format(ok and "PASS" or "FAIL", label, detail ~= nil and (" | " .. tostring(detail)) or ""))
end
local function step(name, wait)
	workspace:SetAttribute("CarryVisStep", name)
	task.wait(wait or 2)
end
local KEYS = { "CarryState", "CarryCreature", "CarryUid", "CarryLevel", "CarryVariant", "CarrySpeed", "CarryDropPos", "CarryGraceEnds" }
local function noAttrs(p)
	for _, k in ipairs(KEYS) do
		if p:GetAttribute(k) ~= nil then return false, k end
	end
	return true
end

local p = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
for _ = 1, 300 do if Session.get(p) and p.Character and p.Character:FindFirstChildOfClass("Humanoid") then break end task.wait(0.1) end
task.wait(2)
check("Config.Carry.SLOWDOWN is true (REL-CARRY-14: the no-slowdown change was withdrawn)", Config.Carry.SLOWDOWN == true, Config.Carry.SLOWDOWN)
check("no carry attributes at rest", noAttrs(p))
local hum = p.Character:FindFirstChildOfClass("Humanoid")
local w0 = hum.WalkSpeed

-- carrying
local c = Carry.begin(p, "z1_t1", { level = 3 })
task.wait(0.3)
check("begin: CarryState carrying, creature, uid, level 3, speed", c ~= nil and p:GetAttribute("CarryState") == "carrying" and p:GetAttribute("CarryCreature") == "z1_t1"
	and p:GetAttribute("CarryUid") == c.uid and p:GetAttribute("CarryLevel") == 3 and typeof(p:GetAttribute("CarrySpeed")) == "number",
	("%s %s %s"):format(tostring(p:GetAttribute("CarryState")), tostring(p:GetAttribute("CarryCreature")), tostring(p:GetAttribute("CarryLevel"))))
check("begin: no drop attributes while carrying", p:GetAttribute("CarryDropPos") == nil and p:GetAttribute("CarryGraceEnds") == nil)
local wCarry = w0 * Boosts.get(p, "carryShare") -- REL-CARRY-14: SLOWDOWN is on again, the carrier runs at walk x carryShare (75% base; Fast Carry / the Carry Speed track raise it)
check(("REL-CARRY-14: WalkSpeed during a carry == walk x carryShare (%s -> %s)"):format(tostring(w0), tostring(wCarry)), math.abs(hum.WalkSpeed - wCarry) < 0.01 and (Boosts.get(p, "carryShare") >= 1 or hum.WalkSpeed < w0), ("%s share %s"):format(tostring(hum.WalkSpeed), tostring(Boosts.get(p, "carryShare"))))
check("REL-CARRY-14: Carry.speed == the slowed speed", math.abs(Carry.speed(p) - wCarry) < 0.01 and math.abs(p:GetAttribute("CarrySpeed") - wCarry) < 0.01, Carry.speed(p))
step("localCarry", 2.5)

-- dropped (the hazard / DROP path)
local feet = Carry.feet(p)
Carry.drop(p, feet, "check")
task.wait(0.3)
check("drop: CarryState dropped, DropPos, GraceEnds", p:GetAttribute("CarryState") == "dropped" and typeof(p:GetAttribute("CarryDropPos")) == "Vector3"
	and typeof(p:GetAttribute("CarryGraceEnds")) == "number", tostring(p:GetAttribute("CarryState")))
check("REL-CARRY-13: WalkSpeed after the drop == before", hum.WalkSpeed == w0, hum.WalkSpeed)
step("localDropped", 1.5)
Carry.lose(p, "check")
task.wait(0.3)
check("lose: every carry attribute cleared", noAttrs(p))

-- placed
Carry.begin(p, "z1_t1")
task.wait(0.2)
Carry.take(p)
task.wait(0.3)
check("take (placed): every carry attribute cleared", noAttrs(p))
if Session.get(p) then Session.set(p, "carry", nil) end

-- respawn while carrying
Carry.begin(p, "z1_t2")
task.wait(0.3)
check("begin again (z1_t2)", p:GetAttribute("CarryCreature") == "z1_t2")
p:LoadCharacter()
task.wait(1.5)
check("respawn: every carry attribute cleared", noAttrs(p))
local hum2 = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
step("afterRespawn", 1)

-- the observer path on the client (a stand-in rig as the other player)
step("standIn", 11)

-- name boards: the spare plot's board with the manager's long name, a 20 x W name, a short name
local spare
for _, pl in ipairs(Plots.all()) do if pl ~= Plots.of(p) and (pl:GetAttribute("OwnerUserId") or 0) == 0 then spare = pl break end end
check("a spare plot exists", spare ~= nil)
if spare then
	for _, t in ipairs({ "classictestsaccount", "WWWWWWWWWWWWWWWWWWWW", "Mmmm_Hhhh_0000_Qqqq_", "eeelya" }) do
		spare.NameBoard:SetAttribute("OwnerName", t)
		step("board|" .. spare:GetAttribute("PlotId") .. "|" .. t, 2.5)
	end
	spare.NameBoard:SetAttribute("OwnerName", "")
end
check("own carry state none at the end", Carry.get(p) == nil and noAttrs(p))
check("a new character keeps walking at the walk boost", hum2 == nil or hum2.WalkSpeed == w0, hum2 and hum2.WalkSpeed)
workspace:SetAttribute("CarryVisStep", "done")
task.wait(2)
workspace:SetAttribute("CarryVisStep", nil)
print(("CARRYVIS-DONE server fails=%d"):format(fails))
