if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- NameBoard server probe: sets the spare plot's board by hand for several lengths, adds/removes a stand-in, tells the client probe each step
-- through Workspace.NameBoardStep = "<n>|<plotId>|<expected text>|<label>".
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local Plots = require(SSS.Systems.Plots)
local fails = 0
game:GetService("ReplicatedStorage"):WaitForChild("NameBoardProbe").OnServerEvent:Connect(function(_, line) print(tostring(line)) end)
local function check(label, ok, detail)
	if not ok then fails += 1 end
	print(("NAMEBOARD SRV %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
end
local player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
local mine
for _ = 1, 300 do mine = Plots.of(player) if mine then break end task.wait(0.1) end
if not mine then print("NAMEBOARD SRV FAIL no plot for the player") print("NAMEBOARD-DONE fails=99") return end
task.wait(2)
local n = 0
local function step(label, plot, expected)
	n += 1
	workspace:SetAttribute("NameBoardStep", ("%d|%d|%s|%s"):format(n, plot:GetAttribute("PlotId"), expected, label))
	task.wait(3.5)
end
local board = mine.NameBoard
check("own board OwnerName is the DisplayName", board:GetAttribute("OwnerName") == player.DisplayName, board:GetAttribute("OwnerName") .. " / " .. player.DisplayName)
step("own plot", mine, player.DisplayName)
local spare
for _, p in ipairs(Plots.all()) do if p ~= mine and (p:GetAttribute("OwnerUserId") or 0) == 0 then spare = p break end end
check("a spare plot exists", spare ~= nil)
check("spare board is blank (no owner)", spare.NameBoard:GetAttribute("OwnerName") == "", spare.NameBoard:GetAttribute("OwnerName"))
step("unassigned plot is blank", spare, "")
for _, t in ipairs({ { "3 characters", "Abc" }, { "20 wide characters", "WWWWWWWWWWWWWWWWWWWW" }, { "20 mixed characters", "Mmmm_Hhhh_0000_Qqqq" }, { "blanked again", "" } }) do
	spare.NameBoard:SetAttribute("OwnerName", t[2])
	step(t[1], spare, t[2])
end
-- the plot lifecycle through the stand-in seam (assign, then release)
local fake = Plots.seam.addPlayer(-5)
task.wait(0.2)
local fp = Plots.of(fake)
check("stand-in got a plot", fp ~= nil)
if fp then
	check("assigned: board shows the stand-in's name", fp.NameBoard:GetAttribute("OwnerName") == fake.Name, fp.NameBoard:GetAttribute("OwnerName"))
	step("stand-in assigned", fp, fake.Name)
	Plots.seam.removePlayer(fake)
	task.wait(0.2)
	check("released: board blank", fp.NameBoard:GetAttribute("OwnerName") == "", fp.NameBoard:GetAttribute("OwnerName"))
	step("stand-in released", fp, "")
end
check("own board unchanged at the end", board:GetAttribute("OwnerName") == player.DisplayName)
workspace:SetAttribute("NameBoardStep", "done")
task.wait(2)
print(("NAMEBOARD-DONE fails=%d"):format(fails))
