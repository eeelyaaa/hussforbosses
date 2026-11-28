if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3 W3 integration (scripter-integ, 2026-11-28): the play-start client log probe. Client warnings and errors do not reach the
-- Studio MCP, so this LocalScript (installed by hand into ReplicatedFirst as HFB_ClientLogProbe, guard line stripped; removed after)
-- records every client warning and error and every "[HFB]" line from the first frame, and 14 s after start sends them to the
-- server as Profile.TestReport "clog<n>" chunks (each under 1 KB), which the server warns as "[HFB] TestReport clog<n> ...".
-- It also sends "clogsum" with the counts. It reads no hook and changes nothing.
local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local lines = {}
local nWarn, nErr = 0, 0
local function add(msg, kind)
	if kind == Enum.MessageType.MessageWarning then
		nWarn += 1
		table.insert(lines, "W " .. msg)
	elseif kind == Enum.MessageType.MessageError then
		nErr += 1
		table.insert(lines, "E " .. msg)
	elseif msg:find("[HFB]", 1, true) then
		table.insert(lines, "O " .. msg)
	end
end
LogService.MessageOut:Connect(add)

task.delay(14, function()
	local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
	local ev = Net.get("Profile", "TestReport")
	local chunk, n = {}, 0
	local function flush()
		if #chunk == 0 then return end
		n += 1
		ev:FireServer({ name = "clog" .. n, json = HttpService:JSONEncode(chunk) })
		chunk = {}
		task.wait(0.25)
	end
	local size = 0
	for _, l in ipairs(lines) do
		l = l:sub(1, 300)
		if size + #l > 800 then flush(); size = 0 end
		table.insert(chunk, l)
		size += #l + 4
		if n >= 8 then break end
	end
	flush()
	ev:FireServer({ name = "clogsum", json = HttpService:JSONEncode({ warn = nWarn, err = nErr, lines = #lines }) })
end)
