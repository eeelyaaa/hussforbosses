if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M4-F10-1: the events probe, a CLIENT script for studio/checks/Events.lua. Installed in EDIT mode as the LocalScript
-- StarterPlayer.StarterPlayerScripts.HFB_EventsProbe (Events.lua's header has the line) and removed after the run:
-- it must never ship. Studio only. It records what THIS client receives on Events.State and Events.Announce and sends
-- it as Profile.TestReport "evp" (<= 1 KB, at most every 0.5 s, only after a change):
--   { n = announcements, k = { [key] = count }, last = last key, ls = { z, c, u, n, s, m } of the last one,
--     st = states received, t = titan roamerId or "", te = titan endsAt, so = soonAt or 0, r = rush zone or 0 }
-- Workspace attribute EventsProbe = "fuzz" (a plain Studio-script switch, not an HFB_ hook; the check clears it): fires
-- malformed and forged payloads at both Events remotes (they are s2c only; the server must ignore every one), then
-- reports "evfuzz" { sent = n }. Changes nothing else.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

local rec = { n = 0, k = {}, last = "", ls = {}, st = 0, t = "", te = 0, so = 0, r = 0 }
local dirty = false

local function report(name, data)
	local ok, json = pcall(HttpService.JSONEncode, HttpService, data)
	if ok then
		if #json > 1000 then json = json:sub(1, 1000) end
		Net.get("Profile", "TestReport"):FireServer({ name = name, json = json })
	end
end

Net.get("Events", "Announce").OnClientEvent:Connect(function(a)
	if type(a) ~= "table" then return end
	rec.n += 1
	local key = tostring(a.key)
	rec.k[key] = (rec.k[key] or 0) + 1
	rec.last = key
	rec.ls = { z = a.zone, c = a.creatureId, u = a.userId, n = a.count, s = a.seconds, m = a.minutes }
	dirty = true
end)

Net.get("Events", "State").OnClientEvent:Connect(function(s)
	if type(s) ~= "table" then return end
	rec.st += 1
	rec.t = type(s.titan) == "table" and tostring(s.titan.roamerId) or ""
	rec.te = type(s.titan) == "table" and tonumber(s.titan.endsAt) or 0
	rec.so = tonumber(s.soonAt) or 0
	rec.r = type(s.rush) == "table" and tonumber(s.rush.zone) or 0
	dirty = true
end)

local NAN, INF = 0 / 0, math.huge
local FORGED = {
	{ key = "titanHere", zone = 3, creatureId = "z3_t6" },
	{ key = "rushStart", zone = 6, minutes = 999 },
	{ titan = { zone = 6, creatureId = "z6_t6", roamerId = "z6_titan", endsAt = 1e12 } },
	{ rush = { zone = 6, endsAt = 1e12 } },
	{ start = "titan" }, { stop = "all" }, { endsAt = INF }, { zone = NAN }, { key = string.rep("x", 5000) },
	{ nested = { deep = { deeper = {} } } }, {},
}
local JUNK = { 5, "titan", true, NAN, INF }

local function fuzz()
	local sent = 0
	for _, name in ipairs({ "State", "Announce" }) do
		local r = Net.get("Events", name)
		r:FireServer()
		sent += 1
		for _, j in ipairs(JUNK) do r:FireServer(j); sent += 1 end
		for _, f in ipairs(FORGED) do r:FireServer(f); sent += 1 end
		for _ = 1, 30 do r:FireServer({ key = "titanHere" }); sent += 1 end -- a burst
	end
	report("evfuzz", { sent = sent })
end

workspace:GetAttributeChangedSignal("EventsProbe"):Connect(function()
	if workspace:GetAttribute("EventsProbe") == "fuzz" then fuzz() end
end)

while true do
	task.wait(0.5)
	if dirty then
		dirty = false
		report("evp", rec)
	end
end
