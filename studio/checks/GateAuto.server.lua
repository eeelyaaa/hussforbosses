if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 G0 (scripter-g0, 2026-11-28): runs GateRun at play start WITHOUT the MCP's ~60 s call limit and without sending
-- every check line back through the MCP (a GateRun call's output is 10-100 KB). Installed in EDIT mode as the Script
-- ServerScriptService.HFB_GateAuto (source fetched from the sync server; the Gate cleanup or the installer removes it):
--   workspace:SetAttribute("HFB_SaveOff", true)                       -- the stand-in profile (checks/StandIn.lua)
--   workspace:SetAttribute("HFB_GateAuto", '{"start":5,"budget":45,"key":"g0-5"}')   -- GateRun's ARGS as JSON (+ key)
--   then start play (start_stop_play), wait, and read the rows from EDIT mode while play runs or after it stops:
--   DataStore HFB_Studio_GateLog, key <key>: { rows = { "GATE row ...", "StandIn: ...", ... }, done = true, at }
-- Only the GATE and StandIn lines and script errors are kept. Stop play after `done`.
local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local DataStoreService = game:GetService("DataStoreService")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
if not RunService:IsRunning() then return end
local raw = workspace:GetAttribute("HFB_GateAuto")
workspace:SetAttribute("HFB_GateAuto", nil)
if type(raw) ~= "string" then return end
local ARGS = HttpService:JSONDecode(raw)
local key = ARGS.key or "g0"
ARGS.key = nil
-- Probe sessions (no GateRun): { probe = true, capture = { "ROAMPROBE-SRV" }, done = "PROBE-DONE", wait = 90 } keeps the
-- lines starting with a capture prefix and stops waiting at the first line containing `done`.
-- { probe = true, run = "HFB_BugRun" } also requires ServerStorage[run] and calls it (after StandIn), printing what it returns.
local probe, capture, doneMark, waitS, runName = ARGS.probe, ARGS.capture or {}, ARGS.done, ARGS.wait or 90, ARGS.run
ARGS.probe, ARGS.capture, ARGS.done, ARGS.wait, ARGS.run = nil, nil, nil, nil, nil
local ds = DataStoreService:GetDataStore("HFB_Studio_GateLog")
local rows = {}
local finished = false
local conn = LogService.MessageOut:Connect(function(m, kind)
	local keep = m:sub(1, 5) == "GATE " or m:sub(1, 8) == "StandIn:" or kind == Enum.MessageType.MessageError
	for _, c in ipairs(capture) do
		if m:sub(1, #c) == c then keep = true end
	end
	if keep then table.insert(rows, m:sub(1, 700)) end
	if doneMark and m:find(doneMark, 1, true) then finished = true end
end)
pcall(function() ds:SetAsync(key, { rows = {}, done = false, at = os.time() }) end)
local t0 = os.clock()
local ok, err = pcall(function()
	if probe then
		require(ServerStorage:WaitForChild("TmpChecks", 10):WaitForChild("StandIn"))()
		if runName then
			local res = require(ServerStorage:WaitForChild(runName, 10))()
			local text = tostring(res)
			local np, nf, firstF = 0, 0, nil
			for line in text:gmatch("[^\n]+") do
				if line:find("PASS ", 1, true) then np += 1 end
				if line:find("FAIL ", 1, true) then nf += 1 firstF = firstF or line end
				if #rows < 60 and (line:find("INFO", 1, true) or line:find("FAIL ", 1, true)) then table.insert(rows, line:sub(1, 300)) end
			end
			table.insert(rows, ("GATE run %s|%d|%d|%s"):format(runName, np, nf, (firstF or ""):sub(1, 400)))
			finished = true
		end
		while not finished and os.clock() - t0 < waitS do task.wait(0.5) end
		if not finished then table.insert(rows, "GATE probe did not finish in " .. waitS .. " s") end
	else
		require(ServerStorage:WaitForChild("TmpChecks", 10):WaitForChild("GateRun"))(ARGS)
	end
end)
task.wait(0.3)
conn:Disconnect()
if not ok then table.insert(rows, "GATE error " .. tostring(err):sub(1, 300)) end
table.insert(rows, ("GATE auto %.0f s"):format(os.clock() - t0))
local okS, e = pcall(function() ds:SetAsync(key, { rows = rows, done = true, at = os.time() }) end)
if not okS then warn("GateAuto: could not write the rows: " .. tostring(e)) end
