if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M2-09: a normal Play stop saves the player (the build plan's "a simulated shutdown saves" in the real path:
-- PlayerRemoving and BindToClose both run on a Studio stop, in no documented order). Two steps, holding the lock:
--   1. EDIT MODE: require(game.ServerStorage.DevSync:Clone()).run("checks/PlayStop.lua")
--      installs ServerStorage.TmpChecksData.PlayStop and sets the Studio-script switch HFB_PlayStopValue (a fresh
--      random Power) on Workspace, which the play copy reads.
--   2. PLAY: run_script_in_play_mode (start_play): require(game.ServerStorage.TmpChecksData.PlayStop)()
--      waits for the live profile, sets Power to the value and returns WITHOUT saving; the MCP then stops play
--      (the real stop path).
--   3. EDIT MODE again: the same run as step 1 reads HFB_Studio_Players/player_<id> (UseCache = false) and prints
--      PASS when the record holds the value and the lock is released; then it clears the switch and the folder.
-- GATE-REBASE (2026-12-02): the record is NOT the manager's Studio profile any more. The play step moves the test player to its own check
-- store first (STORE_BASE "PlayStopCheck" -> DataStore HFB_Studio_PlayStopCheck, key player_<id>), the way checks/StandIn.lua moves to
-- "GateStandIn": it needs HFB_SaveOff (or the AgentGuard) set in edit mode before Play, so the join at play start is a temp profile that
-- never reads or writes HFB_Studio_Players; it refuses to run if the real profile is live. The Play stop then saves into the check store,
-- step 3 reads that store, and removes the record and the folder.
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local SWITCH = "HFB_PlayStopValue"
local BASE = "PlayStopCheck" -- Config.Data.STORE_BASE of the play step; the DataStore is "HFB_Studio_" .. BASE

if RunService:IsRunning() then
	local Players = game:GetService("Players")
	local Session = require(game:GetService("ServerScriptService").Data.Session)
	local v = workspace:GetAttribute(SWITCH)
	local P = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
	local t0 = os.clock()
	while (Session.state(P) == nil or Session.state(P) == "loading") and os.clock() - t0 < 30 do -- "temp" (SaveOff) is the state wanted here
		task.wait(0.1)
	end
	-- move off the manager's store BEFORE anything is set (the join at play start must have been a temp profile)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Config = require(ReplicatedStorage.Shared.Config)
	local T = Session._test
	local guarded = Session.agentGuarded and Session.agentGuarded()
	local st0 = Session.state(P)
	if workspace:GetAttribute("HFB_SaveOff") ~= true and not guarded then
		error("PROFILE-GUARD: HFB_SaveOff and HFB_AgentGuard were both off at play start; refusing to run (PlayStop)", 0)
	end
	if st0 == "live" and T.store.storeName() == ("HFB_%s_Players"):format(Config.Env) then
		error("PROFILE-GUARD: the REAL profile is live in this play session; refusing to run (PlayStop)", 0)
	end
	local left = T.leave(P, "playstop")
	workspace:SetAttribute("HFB_SaveOff", nil)
	Config.Data.STORE_BASE = BASE
	Config.Data.STUDIO_TAKE_LOCK_ON_JOIN = true
	T.join(P)
	t0 = os.clock()
	while Session.state(P) ~= "live" and os.clock() - t0 < 30 do
		task.wait(0.1)
	end
	print(("PlayStop: moved to %s/%s (first session %s, leave %s), state %s"):format(T.store.storeName(), T.store.key(P.UserId), tostring(st0), tostring(left), tostring(Session.state(P))))
	print(("PlayStop: state %s, setting power %s; stopping without a save"):format(tostring(Session.state(P)), tostring(v)))
	if typeof(v) == "number" then
		Session.set(P, "power", v)
	end
else
	local HttpService = game:GetService("HttpService")
	local DataStoreService = game:GetService("DataStoreService")
	local Players = game:GetService("Players")
	local v = workspace:GetAttribute(SWITCH)
	if typeof(v) == "number" then
		-- step 3: read back
		local userId = (Players.LocalPlayer and Players.LocalPlayer.UserId) or game:GetService("StudioService"):GetUserId()
		local opts = Instance.new("DataStoreGetOptions")
		opts.UseCache = false
		local ok, rec = pcall(function()
			return DataStoreService:GetDataStore("HFB_Studio_" .. BASE):GetAsync("player_" .. userId, opts)
		end)
		local saved = ok and type(rec) == "table" and rec.power == v
		local released = ok and type(rec) == "table" and rec.lock == nil
		print(("PlayStop: %s the Play stop saved the last change (power %s, want %s)"):format(saved and "PASS" or "FAIL", ok and type(rec) == "table" and tostring(rec.power) or tostring(rec), tostring(v)))
		print(("PlayStop: %s the Play stop released the lock (%s)"):format(released and "PASS" or "FAIL", ok and type(rec) == "table" and HttpService:JSONEncode(rec.lock) or "-"))
		pcall(function() DataStoreService:GetDataStore("HFB_Studio_" .. BASE):RemoveAsync("player_" .. userId) end) -- the check store's record goes
		workspace:SetAttribute(SWITCH, nil)
		local f = ServerStorage:FindFirstChild("TmpChecksData")
		if f then
			f:Destroy()
		end
	else
		-- step 1: install and arm
		local src = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/PlayStop.lua", true)
		local folder = ServerStorage:FindFirstChild("TmpChecksData") or Instance.new("Folder")
		folder.Name = "TmpChecksData"
		local old = folder:FindFirstChild("PlayStop")
		if old then
			old:Destroy()
		end
		local m = Instance.new("ModuleScript")
		m.Name = "PlayStop"
		m.Source = "return function(...)\n" .. src .. "\nend\n"
		m.Parent = folder
		folder.Parent = ServerStorage
		local value = math.random(100000, 999999) + 0.25
		workspace:SetAttribute(SWITCH, value)
		print("PlayStop: installed; armed power " .. tostring(value) .. "; now the play call, then run this again")
	end
end
