--!nonstrict
-- Controllers/Clock: the server's hazard and pad clock on the client (m1-contract.md section C, Zones.Clock).
-- now() = Workspace:GetServerTimeNow() + offset, where offset = Zones.Clock.offset (the server's ClockOffset hook, 0 live).
-- TEAM CALL M75-CLK-1 (replaces M1-14a): the offset is sent, never derived from arrival time (a late join-time message was
-- read as a -0.35 s offset and every hazard drew late for up to 30 s).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

local Clock = {}
local offset = 0
local started = false

function Clock.now(): number
	return workspace:GetServerTimeNow() + offset
end

function Clock.offset(): number
	return offset
end

function Clock.init()
	if started then
		return
	end
	started = true
	Net.get("Zones", "Clock").OnClientEvent:Connect(function(p)
		if typeof(p) ~= "table" then
			return
		end
		local o = p.offset
		offset = if typeof(o) == "number" and o == o and math.abs(o) < 1e7 then o else 0
	end)
end

return Clock
