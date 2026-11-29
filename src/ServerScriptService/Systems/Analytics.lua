--!strict
-- Systems/Analytics: the ONE caller of AnalyticsService (G14). STUB by M5-C-1 (m5-contract.md section 6); filled by
-- M5-AN-1 (W3) with AnalyticsService calls, published games only. Until then every call validates its name against
-- Config.Analytics (names are frozen: an unknown name warns and is dropped) and, in Studio, prints one line
-- "[HFB-Analytics] <kind> <name> ..." (the debug path; analytics-funnels-and-events.md: Studio records nothing).
-- Server only. Never yields. Callers (one place in code per step): Rewards and Tutorial from W2, Funnel.mark for the
-- onboarding steps, the older systems' one-line call sites from AN-1.
--
--   Analytics.onboarding(player, step)                          step = number (1..19) or a Config.Analytics.ONBOARDING name
--   Analytics.funnel(player, funnelName, sessionId, step, fields?)   step = number or that funnel's step name
--   Analytics.economy(player, sku, amount, endingBalance, fields?)   sku in Config.Analytics.ECONOMY (flow, type, currency there)
--   Analytics.custom(player, eventName, value?, fields?)          eventName in Config.Analytics.CUSTOM
--   fields = { [string]: string } or an array of up to 3 strings (CustomField01..03 in the event's own field order)
--   Analytics.log                                               the last 200 calls (checks read it): { kind, name, step?, userId, t }
--   Analytics.counts                                            calls this minute (the rate estimate, D 9.4)
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local Analytics = {}
Analytics.STUB = true -- AN-1 sets false when the AnalyticsService calls are in
Analytics.log = {} :: { any }
Analytics.counts = { minute = 0, calls = 0, dropped = 0 }

local A = Config.Analytics
local isStudio = RunService:IsStudio()

local function record(kind: string, name: string, player: Player?, extra: string?)
	local minute = math.floor(os.clock() / 60)
	if Analytics.counts.minute ~= minute then
		Analytics.counts.minute = minute
		Analytics.counts.calls = 0
	end
	Analytics.counts.calls += 1
	table.insert(Analytics.log, { kind = kind, name = name, userId = player and player.UserId or 0, extra = extra, t = os.clock() })
	if #Analytics.log > 200 then
		table.remove(Analytics.log, 1)
	end
	if isStudio then
		print(("%s %s %s user=%s %s"):format(A.PRINT_PREFIX, kind, name, tostring(player and player.UserId), extra or ""))
	end
end

local function drop(why: string)
	Analytics.counts.dropped += 1
	warn(A.PRINT_PREFIX .. " dropped: " .. why)
end

local function playerOk(player: any): boolean
	return typeof(player) == "Instance" and player:IsA("Player")
end

function Analytics.onboarding(player: Player, step: any)
	if not playerOk(player) then
		return drop("onboarding: no player")
	end
	local n = if typeof(step) == "number" then step else table.find(A.ONBOARDING, step)
	if typeof(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > #A.ONBOARDING then
		return drop("onboarding step " .. tostring(step))
	end
	record("onboarding", A.ONBOARDING[n], player, "step=" .. n)
end

function Analytics.funnel(player: Player, funnelName: string, sessionId: string?, step: any, _fields: any?)
	local f = A.FUNNELS[funnelName]
	if not playerOk(player) or not f then
		return drop("funnel " .. tostring(funnelName))
	end
	local n = if typeof(step) == "number" then step else table.find(f.steps, step)
	if typeof(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > #f.steps then
		return drop(("funnel %s step %s"):format(funnelName, tostring(step)))
	end
	record("funnel", funnelName, player, ("step=%d %s session=%s"):format(n, f.steps[n], tostring(sessionId)))
end

function Analytics.economy(player: Player, sku: string, amount: number, endingBalance: number, _fields: any?)
	local e = A.ECONOMY[sku]
	if not playerOk(player) or not e then
		return drop("economy sku " .. tostring(sku))
	end
	if typeof(amount) ~= "number" or amount ~= amount or amount <= 0 or typeof(endingBalance) ~= "number" or endingBalance < 0 then
		return drop("economy amounts for " .. sku)
	end
	record("economy", sku, player, ("%s %s %s amount=%s end=%s"):format(e.flow, e.type, e.currency, tostring(amount), tostring(endingBalance)))
end

function Analytics.custom(player: Player, eventName: string, value: number?, _fields: any?)
	if not playerOk(player) or not A.CUSTOM[eventName] then
		return drop("custom " .. tostring(eventName))
	end
	record("custom", eventName, player, "value=" .. tostring(value or 1))
end

function Analytics.start()
	-- AN-1: nothing to start in the stub (no loop, no listener). The SessionEnd / ReturnedNextDay hooks go here.
end

return Analytics
