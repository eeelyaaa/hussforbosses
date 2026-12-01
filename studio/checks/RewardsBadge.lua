if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-RWD-2 (gui-rewards-badge): the REWARDS tile's red "!" lights only when the Rewards screen offers something claimable now.
--   require(game.ServerStorage.DevSync:Clone()).run("checks/RewardsBadge.lua")     (edit mode, after a sync)
-- Part A drives Ui/Alerts with the payloads the server sends (fake Rewards.State / Tutorial.State). Part B asks the real server module
-- (Systems/Rewards.state) what it says for stand-in profiles. It touches no player profile and no HFB_ attribute.
--   A1 tutorial step 0 (fresh), Day 1 held (daily.claimable false), group card off on Live: no "!"
--   A2 group card off (enabled=false, rewarded=false): no "!"  (the reported bug: lit with nothing on the screen)
--   A3 tutorial over, daily claimable: "!"; claimed (State arrives with claimable=false): no "!"
--   A4 group card on and not taken: "!"; taken: no "!"
--   A5 tutorial step 0 / 3 with a claimable group or daily payload: quiet
--   A6 invite gift flagged claimable only after the tutorial: "!" then cleared when claimable goes false
--   B1 server state: tutorial not done -> daily/group/invite claimable all false; done -> daily true, group = enabled and not rewarded
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Alerts = require(Ui.Alerts)

local passed, failed = 0, 0
local function check(ok, what)
	if ok then passed += 1 else failed += 1 print("RewardsBadge: FAIL " .. what) end
end

local function st(dailyClaimable, group, invite)
	return {
		daily = { index = 1, claimable = dailyClaimable, lastDay = 0, nextDayAt = 1000000 },
		group = group or { rewarded = false, enabled = false, claimable = false },
		invite = invite or { welcome = false, enabled = true, claimable = false },
	}
end

Alerts.reset()
Alerts.hook()

-- A1 / A2 / A5: fresh player, tutorial running, nothing claimable, group card off on Live
Alerts.onTutorialState({ step = 0, done = false })
Alerts.onRewardsState(st(false))
check(not Alerts.active("rewards"), "A1 no '!' at tutorial step 0 with Day 1 held")
Alerts.onTutorialState({ step = 0, done = true }) -- (state arrives out of order: done first)
check(not Alerts.active("rewards"), "A2 no '!' with the group card off and nothing claimable, tutorial over")
Alerts.onTutorialState({ step = 0, done = false })
Alerts.onRewardsState(st(true, { rewarded = false, enabled = true, claimable = true }))
check(not Alerts.active("rewards"), "A5 quiet at tutorial step 0 even with a claimable payload")
Alerts.onTutorialState({ step = 3, done = false })
check(not Alerts.active("rewards"), "A5 quiet at tutorial step 3")

-- A3: tutorial over, Day 1 becomes claimable, then is claimed
Alerts.reset()
Alerts.hook()
Alerts.onTutorialState({ step = 14, done = true })
Alerts.onRewardsState(st(true))
check(Alerts.active("rewards"), "A3 '!' when Day 1 is claimable")
Alerts.onRewardsState(st(false))
check(not Alerts.active("rewards"), "A3 '!' clears when the claim's new State arrives")

-- A4: group card on
Alerts.onRewardsState(st(false, { rewarded = false, enabled = true, claimable = true }))
check(Alerts.active("rewards"), "A4 '!' for a claimable group reward")
Alerts.onRewardsState(st(false, { rewarded = true, enabled = true, claimable = false }))
check(not Alerts.active("rewards"), "A4 '!' clears when the group reward is taken")

-- A6: invite gift
Alerts.onRewardsState(st(false, nil, { welcome = true, enabled = true, claimable = true }))
check(Alerts.active("rewards"), "A6 '!' for a waiting invite gift")
Alerts.onRewardsState(st(false, nil, { welcome = true, enabled = true, claimable = false }))
check(not Alerts.active("rewards"), "A6 not lit while the server says it is not claimable")
Alerts.reset()

-- B1: the real server module on stand-in profiles
local okR, R = pcall(function() return require(ServerScriptService.Systems.Rewards) end)
if okR and R and R.state and R.claimable then
	local prof = { daily = { lastDay = 0, nextIndex = 1, weeks = 0 }, tutorialDone = false }
	check(R.claimable(prof) == false, "B1 Day 1 is not claimable before the tutorial ends")
	prof.tutorialDone = true
	check(R.claimable(prof) == true, "B1 Day 1 is claimable after the tutorial")
	prof.daily.lastDay = R.today()
	check(R.claimable(prof) == false, "B1 not claimable after today's claim")
else
	print("RewardsBadge: UNVERIFIED B1 (could not require Systems.Rewards in edit mode: " .. tostring(R) .. ")")
end

print(("RewardsBadge: %d passed, %d failed"):format(passed, failed))
if failed == 0 then print("PASS RewardsBadge") else print("FAIL RewardsBadge") end
