if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- StompProbe (M75-HZ): the client half of StompPlay b. Installed by checks/StompInstall.lua as StarterPlayerScripts.HFB_StompProbe; every
-- 0.25 s for 90 s, while Controllers/Hazards draws a stomp model, sends { t = Clock.now(), snap = Hazards.stompSnapshot() } on
-- ReplicatedStorage.StompProbe. Read the drawn state in a task.defer queued from RenderStepped (after the frame's pose writes).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer
local Ctl = LP:WaitForChild("PlayerScripts"):WaitForChild("Controllers")
local Hz = require(Ctl:WaitForChild("Hazards"))
local Clock = require(Ctl:WaitForChild("Clock"))
local ev = game:GetService("ReplicatedStorage"):WaitForChild("StompProbe", 30)
if not ev then return end
-- the round trip for the clock row: the server sends its Zones.now(); the client answers at once with it and its own Clock.now()
ev.OnClientEvent:Connect(function(serverT)
	ev:FireServer({ echo = serverT, now = Clock.now(), raw = workspace:GetServerTimeNow(), offset = Clock.offset() })
end)
local t0 = os.clock()
local nextAt = 0
local conn
conn = RunService.RenderStepped:Connect(function()
	if os.clock() - t0 > 90 then conn:Disconnect() return end
	if os.clock() < nextAt then return end
	nextAt = os.clock() + 0.25
	task.defer(function()
		if not Hz.stompSnapshot then return end
		local snap, posedAt = Hz.stompSnapshot()
		if snap and posedAt then
			ev:FireServer({ t = posedAt, now = Clock.now(), snap = snap })
		end
	end)
end)
