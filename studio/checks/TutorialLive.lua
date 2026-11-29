if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 TUT-FIX installer for the play-session tutorial probe (checks/TutorialLive.client.lua). Edit mode, holding the studio lock, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/TutorialLive.lua")          installs (arms HFB_AgentGuard like every checks/ run)
--   set Workspace attribute HFB_TutorialLiveRemove = true first, then run it again      removes (probe, RemoteEvent, listener)
-- The probe is a LocalScript in ReplicatedFirst (it hears the client's log from the first frame). Its lines go to the server
-- (RemoteEvent ReplicatedStorage.TutorialLive), printed as "TUTLIVE <line>" and kept in ServerStorage.TutorialLiveLog (StringValues)
-- so a play call that times out can be read again by the next call. Never leave it in the place.
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local RF = game:GetService("ReplicatedFirst")
local SSS = game:GetService("ServerScriptService")
local function clear()
	local a = RF:FindFirstChild("HFB_TutorialLive") if a then a:Destroy() end
	local b = SSS:FindFirstChild("HFB_TutorialLiveSrv") if b then b:Destroy() end
	local c = RS:FindFirstChild("TutorialLive") if c then c:Destroy() end
end
clear()
if workspace:GetAttribute("HFB_TutorialLiveRemove") == true then
	workspace:SetAttribute("HFB_TutorialLiveRemove", nil)
	print("TutorialLive: PASS removed (probe, RemoteEvent, listener)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "TutorialLive" ev.Parent = RS
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/TutorialLive.client.lua", true)
	local nl = text:find("\n", 1, true)
	local ls = Instance.new("LocalScript") ls.Name = "HFB_TutorialLive" ls.Source = text:sub(nl + 1) ls.Parent = RF
	local srv = Instance.new("Script") srv.Name = "HFB_TutorialLiveSrv"
	-- The listener: prints each line, keeps it, and (for a session longer than one play call) writes the whole log to the Studio
	-- DataStore HFB_Studio_TutorialLive key "log" every 2 s; edit mode reads it back with GetAsync and removes the key after.
	-- "CMD <hook>=<value>" lines set ONE of the allowed state hooks on the server (the scripted player's server-side steps).
	srv.Source = [[
if not game:GetService("RunService"):IsStudio() then return end
local log = Instance.new("Folder") log.Name = "TutorialLiveLog" log.Parent = game.ServerStorage
local lines, n, dirty = {}, 0, false
local ALLOW = { SetCash = "number", SetPower = "number", TutorialStep = "number", LogForce = "string" }
game.ReplicatedStorage:WaitForChild("TutorialLive").OnServerEvent:Connect(function(_, line)
	line = string.sub(tostring(line), 1, 1000)
	n += 1
	print("TUTLIVE " .. line)
	table.insert(lines, line)
	dirty = true
	local v = Instance.new("StringValue") v.Name = string.format("%05d", n) v.Value = line v.Parent = log
	local hook, val = string.match(line, "^CMD (%w+)=(.+)$")
	if hook and ALLOW[hook] == "number" and tonumber(val) then
		workspace:SetAttribute("HFB_" .. hook, tonumber(val))
	elseif hook and ALLOW[hook] == "string" then
		workspace:SetAttribute("HFB_" .. hook, if val == "nil" then nil else val)
	end
end)
local ds = game:GetService("DataStoreService"):GetDataStore("HFB_Studio_TutorialLive")
task.spawn(function()
	while true do
		task.wait(2)
		if dirty then
			dirty = false
			pcall(function() ds:SetAsync("log", table.concat(lines, "\n")) end)
		end
	end
end)]]
	srv.Parent = SSS
	print("TutorialLive: PASS installed (client probe in ReplicatedFirst, RemoteEvent, server listener)")
end
