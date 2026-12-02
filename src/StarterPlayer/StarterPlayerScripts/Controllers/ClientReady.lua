--!nonstrict
-- Controllers/ClientReady: the client's half of the "client ready, resend" step (REL-UPG-3, scripter-upgstale, 2026-12-01; server:
-- Systems/ClientReady, contract: Shared/Net.lua Profile.Ready).
-- Started LAST by Main.client (after every controller and screen has connected its listeners), it sends Profile.Ready {} once; the server
-- answers 'begin', re-sends every join-time owner state, then 'done'. A join message that only reached the first module to connect (the
-- engine hands a queued event to the first handler) reaches every module this way.
-- For the loading screen (gui-designer; the orchestrator's contract): client-local attributes on Players.LocalPlayer
--   HFB_ClientReadyProgress  0..1 as the states come in (distinct join states seen / the server's list; held below 1 until 'done')
--   HFB_ClientReady          true once, on the first 'done' (every state is in: reliable events arrive in order). Never set back.
-- No 'done' after Config.Ready.CLIENT_RETRY_S: asks again, at most Config.Ready.CLIENT_TRIES times (the loading screen has its own timeout).
-- Not AUTO_START (Main.client starts it by hand, at the end). API: start(), isReady(), progress(), _test.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)

local ClientReady = {}
ClientReady.AUTO_START = false

-- the server's built-in list (Systems/ClientReady), for the progress before the 'begin' arrives; 'begin' replaces it
local KNOWN = {
	"Profile.Changed", "Bag.State", "Upgrades.State", "Punch.Schedule", "Boosts.State", "Pets.State", "Shop.State", "Shop.Prices",
	"Tutorial.State", "Events.State", "Rewards.State", "PlaytimeRewards.State", "Leaderboards.State", "Base.State", "Base.Crate",
}

local T = { asks = 0, begins = 0, dones = 0, seen = {} :: { [string]: boolean }, expect = KNOWN, readyAt = nil :: number?, seenBeforeBegin = nil :: number?, startedAt = nil :: number? }
ClientReady._test = T

local started = false
local ready = false
local lp = Players.LocalPlayer

local function CFG(): any
	return (Config :: any).Ready or {}
end

local function setAttr(name: string, v: any)
	if lp then
		pcall(function()
			lp:SetAttribute(name, v)
		end)
	end
end

function ClientReady.progress(): number
	if ready then
		return 1
	end
	local got, n = 0, 0
	for _, k in ipairs(T.expect) do
		n += 1
		if T.seen[k] then
			got += 1
		end
	end
	return if n > 0 then math.min(0.95, got / n) else 0
end

function ClientReady.isReady(): boolean
	return ready
end

local function publish()
	setAttr("HFB_ClientReadyProgress", ClientReady.progress())
end

local function markReady()
	if ready then
		return
	end
	ready = true
	T.readyAt = os.clock()
	setAttr("HFB_ClientReadyProgress", 1)
	setAttr("HFB_ClientReady", true)
	print(("[HFB] client ready: %.1f s after start, %d ask(s), %d/%d join states had come before the resend"):format(
		os.clock() - (T.startedAt or os.clock()), T.asks, T.seenBeforeBegin or -1, #T.expect))
end

-- The Profile.Ready answer (also the checks' seam).
function ClientReady.onReady(p)
	if typeof(p) ~= "table" then
		return
	end
	if p.phase == "begin" then
		T.begins += 1
		if T.seenBeforeBegin == nil then
			local n = 0
			for _ in pairs(T.seen) do
				n += 1
			end
			T.seenBeforeBegin = n
		end
		if typeof(p.expect) == "table" and #p.expect > 0 then
			local list = {}
			for _, k in ipairs(p.expect) do
				if typeof(k) == "string" and #k <= 64 then
					table.insert(list, k)
				end
			end
			T.expect = list
		end
		publish()
	elseif p.phase == "done" then
		T.dones += 1
		markReady()
		-- Studio only (Profile.TestReport exists only there): what the loading screen reads, for checks/UpgradesStale
		if RunService:IsStudio() then
			task.spawn(function()
				local ok, r = pcall(Net.get, "Profile", "TestReport")
				if ok and r and lp then
					local js = HttpService:JSONEncode({ ready = lp:GetAttribute("HFB_ClientReady"), progress = lp:GetAttribute("HFB_ClientReadyProgress"),
						asks = T.asks, begins = T.begins, dones = T.dones, before = T.seenBeforeBegin, expect = #T.expect })
					r:FireServer({ name = "clientReady", json = js })
				end
			end)
		end
	end
end

local function ask()
	T.asks += 1
	task.spawn(function()
		local ok, r = pcall(Net.get, "Profile", "Ready")
		if ok and r then
			r:FireServer({})
		end
	end)
end

function ClientReady.start()
	if started then
		return
	end
	started = true
	T.startedAt = os.clock()
	publish()
	-- count the join states as they come (any module already listens to each, so connecting here takes no queued event from anyone)
	for _, key in ipairs(KNOWN) do
		local fam, name = string.match(key, "^(%w+)%.(%w+)$")
		task.spawn(function()
			local ok, r = pcall(Net.get, fam, name)
			if ok and r then
				r.OnClientEvent:Connect(function()
					if not T.seen[key] then
						T.seen[key] = true
						if not ready then
							publish()
						end
					end
				end)
			end
		end)
	end
	task.spawn(function()
		local ok, r = pcall(Net.get, "Profile", "Ready")
		if not ok or not r then
			warn("[HFB] client: Profile.Ready is missing; the loading screen falls back to its timeout")
			return
		end
		r.OnClientEvent:Connect(ClientReady.onReady)
		task.wait(CFG().CLIENT_DELAY_S or 0.25) -- deferred connects of the modules started just before land first
		local tries = CFG().CLIENT_TRIES or 4
		for _ = 1, tries do
			if ready then
				return
			end
			ask()
			local t0 = os.clock()
			while not ready and os.clock() - t0 < (CFG().CLIENT_RETRY_S or 8) do
				task.wait(0.25)
			end
		end
	end)
end

return ClientReady
