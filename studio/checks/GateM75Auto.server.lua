if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- GateM75Auto (scripter-m75gate, 2026-12-03): GateAuto's idea for ANY list of TmpChecks calls, so a play batch's output does not come back
-- through the MCP (a batch prints 30-100 KB). Installed in EDIT mode (guard line stripped) as the Script ServerScriptService.HFB_GateM75Auto
-- by the caller's run_code; the caller removes it at the end (Gate "cleanup" does not know it). The batch is the Workspace attribute
-- GateM75Auto (JSON, cleared here):
--   { "key": "p3", "steps": [ { "m": "RedPanda", "a": { "phase": "a" } }, { "gate": { "ids": [ "Hazards/a" ], "budget": 40 } } ] }
-- Each step runs in order after the guard check (HFB_SaveOff true and HFB_AgentGuard in the future, else nothing runs) and StandIn.
-- Kept lines: GUARD, StandIn:, CHECK ... TOTAL / summary lines, FAIL lines, GATE row / next / done, ERR, script errors. Written to the Studio
-- DataStore HFB_Studio_GateLog under the key (rows, done, at) as they come (every 2 s) and at the end. Read it from edit mode with run_code.
local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
if not RunService:IsRunning() or not RunService:IsServer() then return end
local raw = workspace:GetAttribute("GateM75Auto")
workspace:SetAttribute("GateM75Auto", nil)
if type(raw) ~= "string" then return end
local ARGS = HttpService:JSONDecode(raw)
local key = ARGS.key or "m75gate"
local ds = DataStoreService:GetDataStore("HFB_Studio_GateLog")
local rows = {}
local done = false
local CAPTURE = ARGS.capture or {} -- extra substrings to keep (e.g. "measured")
local function keep(m)
	for _, c in ipairs(CAPTURE) do
		if m:find(c, 1, true) then return true end
	end
	return m:sub(1, 5) == "GATE " or m:sub(1, 8) == "StandIn:" or m:sub(1, 5) == "FAIL " or m:sub(1, 4) == "ERR "
		or m:sub(1, 6) == "GUARD " or m:sub(1, 5) == "STEP " or (m:sub(1, 6) == "CHECK " and m:find("TOTAL", 1, true))
		or m:find("summary:", 1, true) ~= nil or m:match("^[%w_%.]+: FAIL") ~= nil or m:find("passed, %d+ failed") ~= nil
end
local conn = LogService.MessageOut:Connect(function(m, kind)
	if keep(m) or kind == Enum.MessageType.MessageError then
		table.insert(rows, m:sub(1, 400))
	end
end)
local function flush()
	pcall(function() ds:SetAsync(key, { rows = rows, done = done, at = os.time() }) end)
end
flush()
task.spawn(function()
	while not done do
		task.wait(2)
		flush()
	end
end)
local so, ag = workspace:GetAttribute("HFB_SaveOff"), workspace:GetAttribute("HFB_AgentGuard")
print(("GUARD SaveOff=%s AgentGuard=%s left=%s ZONE7hook=%s"):format(tostring(so), tostring(ag), tostring(type(ag) == "number" and ag - os.time() or nil), tostring(workspace:GetAttribute("HFB_Flag_ZONE7"))))
if so ~= true or type(ag) ~= "number" or ag < os.time() then
	print("ERR GUARD MISSING: nothing run")
else
	local TMP = game:GetService("ServerStorage"):WaitForChild("TmpChecks", 10)
	local ok0, e0 = pcall(function() require(TMP.StandIn)() end)
	if not ok0 then print("ERR StandIn " .. tostring(e0)) end
	for i, st in ipairs(ARGS.steps or {}) do
		local t0 = os.clock()
		local ok, res = pcall(function()
			if st.gate then
				return require(TMP.GateRun)(st.gate)
			end
			return require(TMP[st.m])(st.a)
		end)
		if type(res) == "string" then -- REL75: a check that returns its lines as one string (FlagsOffM7)
			local t = {}
			for l in res:gmatch("[^\n]+") do table.insert(t, l) end
			res = t
		end
		if type(res) == "table" then
			for _, l in ipairs(res) do
				local s = tostring(l)
				if keep(s) then table.insert(rows, s:sub(1, 400)) end
			end
		end
		print(("STEP %d %s %s %.0fs%s"):format(i, st.m or "GateRun", st.a and HttpService:JSONEncode(st.a) or (st.gate and HttpService:JSONEncode(st.gate.ids or {}) or ""), os.clock() - t0, ok and "" or (" ERR " .. tostring(res):sub(1, 300))))
	end
end
-- a probe session: { "until": "BOARDPOWER-DONE", "wait": 90 } keeps reading (capture lines) until a line holds `until`
if type(ARGS["until"]) == "string" then
	local seen = false
	local c2 = LogService.MessageOut:Connect(function(m) if m:find(ARGS["until"], 1, true) then seen = true end end)
	local t0 = os.clock()
	while not seen and os.clock() - t0 < (ARGS.wait or 90) do task.wait(0.5) end
	c2:Disconnect()
	print(("STEP until %s seen=%s after %.0fs"):format(ARGS["until"], tostring(seen), os.clock() - t0))
end
task.wait(0.5)
conn:Disconnect()
done = true
flush()
