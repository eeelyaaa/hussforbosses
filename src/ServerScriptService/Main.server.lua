-- Server entry point. Starts the systems in order; each system is a ModuleScript in ServerScriptService.Systems
-- (and Data/) with a start() function. Nothing here holds game rules.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local TestHooks = require(Shared.TestHooks)
local Skin = require(Shared.Skin)

TestHooks.warnIfSetLive()
Net.serverInit()
TestHooks.listenReports(Net) -- Profile.TestReport (Studio only)
-- PTR-0 / W0-FLAGS: the feature flags' read-only copy for clients (ReplicatedStorage.FeatureFlags). Systems read Features.on.
Config.Features.publish()

local Systems = ServerScriptService:WaitForChild("Systems")
local Data = ServerScriptService:WaitForChild("Data")

-- Dependency order: Data first, then the M1 systems. Any other module in Systems with a start() (M1-11's Carry,
-- Hazards, Base, Income, and later milestones') starts after these, in the order of ORDER_AFTER then by name, so
-- adding a system needs no edit here unless its order matters.
-- FlagWorld first (pre-save 2026-12-03): an off flag's world pieces and special templates (Boss_sp_giant) leave Workspace before any
-- start() can yield, so no joining client ever receives them (Systems/FlagWorld, "the specials' world templates").
local ORDER = { Systems.FlagWorld, Data.Session, Systems.Zones, Systems.Bag, Systems.Fight, Systems.Punch }
-- M3-FC-1 (m3-feedback-contract.md section 6): Boosts first (its pets provider and the Passes hook), then the feedback
-- systems (stubs until W3/M4 fill them; each has a safe start()). Roam after Zones, Events after Roam.
-- M5-C-1 (m5-contract.md section 6): Analytics first (a stub that only prints; everything may call it), then the M3 order,
-- then Rewards and Tutorial (stubs until M5-R-1 / M5-T-1 fill them; both read Boosts, Session and the systems above).
local ORDER_AFTER = { "Analytics", "Boosts", "Hazards", "Carry", "Base", "Income", "Roam", "Training", "Pets", "Events", "Rewards", "Tutorial", "PlaytimeRewards", "AutoCollect", "Leaderboards" }
-- Leaderboards (team/verification/leaderboards.md): Leaderboards.start() connects its listeners and the State request always (an off
-- flag answers nothing) and runs its loop, reads and writes ONLY while Config.Features.on("LEADERBOARDS") (Studio: on; Live: off until
-- its release).
-- Auto Collect pass (requirements/auto-collect-pass.md): AutoCollect.start() connects its pass and leave listeners always and runs
-- its one server loop ONLY while Config.Features.on("AUTO_COLLECT") (Studio: on; Live: off until its release). No c2s remote.
-- PTR-2: PlaytimeRewards.start() connects its remotes always (an off flag answers 'off') and runs its clock loop ONLY while
-- Config.Features.on("PLAYTIME_REWARDS") (Studio: on; Live: off until its release). Nothing else of it runs while off.

local started: { [Instance]: boolean } = {}
local function startOne(m: Instance)
	if started[m] or not m:IsA("ModuleScript") then
		return
	end
	started[m] = true
	local ok, err = pcall(function()
		local sys = require(m) :: any
		if type(sys) == "table" and type(sys.start) == "function" then
			sys.start()
		end
	end)
	if not ok then
		warn(("[HFB] system %s failed to start: %s"):format(m:GetFullName(), tostring(err)))
	end
end

for _, m in ipairs(ORDER) do
	startOne(m)
end
for _, name in ipairs(ORDER_AFTER) do
	local m = Systems:FindFirstChild(name)
	if m then
		startOne(m)
	end
end
local rest = Systems:GetChildren()
table.sort(rest, function(a, b)
	return a.Name < b.Name
end)
for _, m in ipairs(rest) do
	startOne(m)
end

print(("[HFB] server up: env=%s skin=%s place=%d"):format(Config.Env, tostring(Skin.Id), game.PlaceId))
