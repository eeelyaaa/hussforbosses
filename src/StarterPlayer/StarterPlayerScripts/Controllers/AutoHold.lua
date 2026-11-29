--!nonstrict
-- Controllers/AutoHold: the client half of Auto Punch and Perfect Auto Punch under the release huss (M3-04; m3-contract.md
-- section G; brief system 2; B23). While Bag.State autoOn or perfectOn and the player stands on the own bag pad (never in a
-- fight), this opens a hold through the real Hold path (a Punch.Huss down with auto = true) the moment each busy time ends and
-- lets go at the bar's centre: Auto Punch = two hussies, Perfect Auto Punch = three, whatever the judged hold (Hold forces
-- Config.AutoPunch.RELEASE / PERFECT_RELEASE for an auto release). The SERVER decides everything (the pass, the toggle, one
-- auto down per CYCLE_TOLERANCE x CYCLE); a refusal backs this off for a moment instead of asking every frame.
-- A hand press during an auto hold takes it (Hold.press: no new down; the hand's release sends takeover = true).
--   AutoHold.stats -> { holds, refusals, lastGrade }
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

local AutoHold = { AUTO_START = true }
AutoHold.stats = { holds = 0, refusals = 0, lastGrade = nil }

local BACKOFF_S = 1.5
local autoOn, perfectOn = false, false
local backoffUntil = 0
local Hold = nil

local tutorialMod: any = nil
local function tutorialActive(): boolean
	if tutorialMod == nil then
		local m = script.Parent:FindFirstChild("Tutorial")
		local ok, t = pcall(require, m :: any)
		tutorialMod = if ok and type(t) == "table" then t else false
	end
	if not tutorialMod or type(tutorialMod.active) ~= "function" then
		return false
	end
	local ok, on = pcall(tutorialMod.active)
	return ok and on == true
end

local function step()
	local now = os.clock()
	local cur = Hold.current()
	if not (autoOn or perfectOn) then
		return
	end
	if cur.phase == "holding" then
		-- let go at the centre of the bar (the hand may have taken the hold: Hold.autoUp then does nothing)
		if cur.auto and not cur.handTaken and now >= cur.startLocal + cur.zone.centre then
			Hold.autoUp(now)
			AutoHold.stats.lastGrade = if perfectOn then "three" else "two"
		end
		return
	end
	if now < backoffUntil or cur.fight or cur.context ~= "bag" then
		return
	end
	-- M5 G2 (M5-T-2 patch): no auto downs while the tutorial runs (the server answers them 'tutorial'; one refusal a cycle)
	if tutorialActive() then
		return
	end
	if now >= cur.busyUntil then
		if Hold.autoDown(now, perfectOn) then
			AutoHold.stats.holds += 1
		end
	end
end

function AutoHold.start(ctx)
	Hold = ctx.Hold
	if not Hold then
		return
	end
	Hold.onEvent(function(kind, data)
		if kind == "refused" and data.auto and data.phase == "down" then
			AutoHold.stats.refusals += 1
			backoffUntil = os.clock() + BACKOFF_S
		end
	end)
	Net.get("Bag", "State").OnClientEvent:Connect(function(p)
		if typeof(p) ~= "table" then
			return
		end
		autoOn = p.autoOn == true
		perfectOn = p.perfectOn == true
	end)
	RunService.Heartbeat:Connect(step)
end

return AutoHold
