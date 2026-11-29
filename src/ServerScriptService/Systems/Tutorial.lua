--!strict
-- Systems/Tutorial: the first-join tutorial (G15), server side. STUB by M5-C-1 (m5-contract.md sections 1, 6); filled by
-- M5-T-1 (W2) to m5-design.md section 8 and Config.Tutorial. Remotes: Net family Tutorial. Saves (claim "Tutorial"):
-- tutorialStep, tutorialDone, welcomePadCash. A fresh profile starts at step 0; T-1 puts it at step 1 on its first join
-- (a v3 save that had FirstBossPlaced was migrated to done, m5-contract.md section 0).
--
-- The API other systems call (every function is safe on the stub: it answers "no tutorial running"):
--   Tutorial.VALIDATE[name](payload) -> (ok, reason?)   pure shape checks for Tutorial.Advance / Tutorial.Skip
--   Tutorial.isActive(player) -> boolean              a tutorial is running for this player (step 1..14, not done)
--   Tutorial.step(player) -> number                   0 = none / not started, 1..14
--   Tutorial.stepId(player) -> string?                Ids.TUTORIAL_STEPS[step]
--   Tutorial.windupOverride(player) -> number?        M5-F-1 reads it at every attack slot: seconds for THIS wind-up
--                                                     (Config.Fight.ATTACK.TUTORIAL_WINDUP_S during step T6), else nil
--   Tutorial.holdsBack(player, what) -> boolean       what = 'autoPunch' | 'badges' | 'starterOffer' | 'dailyPopup'
--                                                     (Config.Tutorial.HOLD_BACK): true while the tutorial runs.
--                                                     AutoPunch (T-1), Shop's offer, Rewards' auto-open, Alerts read it
--   Tutorial.onStep(fn(player, step, done))           after every change (Analytics, Rewards' welcome gift at the end)
--   Tutorial.start()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ids = require(Shared.Ids)
local Net = require(Shared.Net)

local Tutorial = {}
Tutorial.STUB = true -- T-1 sets false

Tutorial.VALIDATE = {
	Advance = function(p: any): (boolean, string?)
		if not Net.isInt(p.step, 1, #Config.Tutorial.STEPS) then
			return false, "bad"
		end
		return true
	end,
	Skip = function(p: any): (boolean, string?)
		if p.confirmed ~= true then
			return false, "bad"
		end
		return true
	end,
}

local sessionMod: any = nil
local function profileOf(player: Player): any?
	if sessionMod == nil then
		sessionMod = require(ServerScriptService.Data.Session)
	end
	return sessionMod.get(player)
end

function Tutorial.step(player: Player): number
	local p = profileOf(player)
	if not p or p.tutorialDone == true then
		return 0
	end
	return tonumber(p.tutorialStep) or 0
end

function Tutorial.isActive(player: Player): boolean
	local s = Tutorial.step(player)
	return s >= 1 and s <= #Config.Tutorial.STEPS
end

function Tutorial.stepId(player: Player): string?
	local s = Tutorial.step(player)
	return if s >= 1 then Ids.TUTORIAL_STEPS[s] else nil
end

-- The T6 wind-up length. The stub never overrides (no tutorial runs until T-1).
function Tutorial.windupOverride(player: Player): number?
	if Tutorial.STUB then
		return nil
	end
	if Tutorial.stepId(player) == "counter" then
		return Config.Fight.ATTACK.TUTORIAL_WINDUP_S
	end
	return nil
end

function Tutorial.holdsBack(player: Player, what: string): boolean
	return Config.Tutorial.HOLD_BACK[what] == true and Tutorial.isActive(player)
end

local stepListeners: { (Player, number, boolean) -> () } = {}
function Tutorial.onStep(fn: (Player, number, boolean) -> ())
	table.insert(stepListeners, fn)
end
Tutorial._stepListeners = stepListeners -- T-1 fires them after each change

function Tutorial.start()
	-- T-1: put a fresh profile at step 1 on its first join; watch each step's condition on server state; hook
	-- Tutorial.Advance / Tutorial.Skip (payloads through Tutorial.VALIDATE first); send Tutorial.State; the
	-- TutorialStep / TutorialReset hooks (TutorialReset: a fresh in-memory profile, never saved).
end

return Tutorial
