if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- BoardPower server probe (M75-BOARD-PWR). Sets the real player's Player attribute Stat_power (what Data/Session mirrors on every Power change),
-- changes the own board's name, and adds a stand-in owner through the Plots seam; tells the client probe each step through
-- Workspace.BoardPowerStep = "<n>|<plotId>|<expected name>|<Power value or ''>|<label>". Workspace.BoardPowerOther = the stand-in's Power (the client
-- seam NameBoards._powerFor answers it for the stand-in's id, which is not a real Player).
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local Plots = require(SSS.Systems.Plots)
local fails = 0
game:GetService("ReplicatedStorage"):WaitForChild("BoardPowerProbe").OnServerEvent:Connect(function(_, line) print(tostring(line)) end)
local function check(label, ok, detail)
	if not ok then fails += 1 end
	print(("BOARDPOWER SRV %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
end
local player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
local mine
for _ = 1, 300 do mine = Plots.of(player) if mine then break end task.wait(0.1) end
if not mine then print("BOARDPOWER SRV FAIL no plot for the player") print("BOARDPOWER-DONE fails=99") return end
task.wait(2)
local n = 0
local function step(label, plot, name, power)
	n += 1
	workspace:SetAttribute("BoardPowerStep", ("%d|%d|%s|%s|%s"):format(n, plot:GetAttribute("PlotId"), name, power == nil and "" or tostring(power), label))
	task.wait(3.5)
end
local board = mine.NameBoard
local realName = player.DisplayName
local realPower = player:GetAttribute("Stat_power")
check("own board has an owner name", board:GetAttribute("OwnerName") == realName, board:GetAttribute("OwnerName"))
-- own plot: the value as the server last mirrored it, then changes
step("own plot, the mirrored Power", mine, realName, realPower)
for _, v in ipairs({ 12700, 1234567, 950, 0, 2.5e12 }) do
	player:SetAttribute("Stat_power", v)
	step("own plot, Power changes to " .. v, mine, realName, v)
end
-- a 20 wide character name with a Power row (the worst case for the name's fit)
board:SetAttribute("OwnerName", "WWWWWWWWWWWWWWWWWWWW")
player:SetAttribute("Stat_power", 12700)
step("own plot, 20 wide characters + Power", mine, "WWWWWWWWWWWWWWWWWWWW", 12700)
board:SetAttribute("OwnerName", "Mmmm_Hhhh_0000_Qqqq")
step("own plot, 20 mixed characters + Power", mine, "Mmmm_Hhhh_0000_Qqqq", 12700)
board:SetAttribute("OwnerName", realName)
-- an empty plot shows no Power
local spare
for _, p in ipairs(Plots.all()) do if p ~= mine and (p:GetAttribute("OwnerUserId") or 0) == 0 then spare = p break end end
check("a spare plot exists", spare ~= nil)
step("empty plot: no name, no Power", spare, "", nil)
-- another owner (a stand-in through the seam): the Power is read for THEIR id
workspace:SetAttribute("BoardPowerOther", 4200000) -- before the assignment, so the board's first draw already has it
local fake = Plots.seam.addPlayer(-5)
task.wait(0.2)
local fp = Plots.of(fake)
check("stand-in got a plot", fp ~= nil)
if fp then
	step("another player's plot: their Power", fp, fake.Name, 4200000)
	workspace:SetAttribute("BoardPowerOther", 999999999)
	fp.NameBoard:SetAttribute("OwnerName", fake.Name .. "!") -- re-apply
	fp.NameBoard:SetAttribute("OwnerName", fake.Name)
	step("another player's plot: their Power changed", fp, fake.Name, 999999999)
	Plots.seam.removePlayer(fake)
	task.wait(0.2)
	check("released: board blank", fp.NameBoard:GetAttribute("OwnerName") == "", fp.NameBoard:GetAttribute("OwnerName"))
	step("another player's plot released: blank, no Power", fp, "", nil)
end
workspace:SetAttribute("BoardPowerOther", nil)
player:SetAttribute("Stat_power", realPower)
check("own board name restored", board:GetAttribute("OwnerName") == realName)
workspace:SetAttribute("BoardPowerStep", "done")
task.wait(2)
print(("BOARDPOWER-DONE fails=%d"):format(fails))
