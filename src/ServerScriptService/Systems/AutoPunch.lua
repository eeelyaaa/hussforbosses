--!strict
-- Systems/AutoPunch: Auto Punch and Perfect Auto Punch (brief system 2; m3-contract.md section G, M3-03; B20, B23).
--
-- B23 stands: the owner's client runs the auto bar (Controllers/AutoHold, M3-04) through the real hold path: a
-- Punch.Huss 'down' with auto = true the moment each busy time ends on the own bag pad, and an 'up' at the centre.
-- The server (Systems/Punch) asks AutoPunch.refuse at the DOWN:
--   * bag only ('place': an auto down with context 'fight', or anywhere but the own bag pad, via Punch's place rule);
--   * the pass and the toggle ('pass'): Auto Punch (or Perfect Auto Punch) owned and on;
--   * one auto down per CYCLE_TOLERANCE x CYCLE(speed) since the last accepted auto down ('rate').
-- An auto hold's result is EXACTLY AutoPunch.release(player) at the down: RELEASE ('two') or, with Perfect Auto Punch
-- owned and on, PERFECT_RELEASE ('three'), whatever the judged hold. A hand release of an open auto hold (takeover)
-- gets the better of the hand's judged grade and the auto grade (Systems/Punch). Never in fights; never offline.
-- Toggles: Bag.AutoToggle / Bag.PerfectToggle { on } (contract C): per session, off on join, never saved. Turning one
-- on needs its pass (cached ownership, never a yield in the handler: M2-02 S5); turning off always works.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Bag = require(script.Parent.Bag)
local Session = require(script.Parent.Parent.Data.Session)

local AutoPunch = {}

AutoPunch.stats = { accepted = 0, downs = 0, fight = 0, tutorial = 0, refused = {} :: { [string]: number } } -- fight: auto downs refused in a fight (M5-F-1); tutorial: refused while the tutorial runs (M5-T-1)

-- M5-T-1 (D 8 "During the tutorial: Auto Punch is off (owners keep the toggle after T14)"): Systems/Tutorial.holdsBack
-- 'autoPunch'. Lazy (Systems/Tutorial requires Punch, which requires this module).
local tutorialMod: any = nil
local function tutorialHolds(player: Player): boolean
	if tutorialMod == nil then
		local m = script.Parent:FindFirstChild("Tutorial")
		local ok, t = pcall(require, m :: any)
		tutorialMod = if ok and type(t) == "table" then t else false
	end
	if not tutorialMod or type(tutorialMod.holdsBack) ~= "function" then
		return false
	end
	local ok, held = pcall(tutorialMod.holdsBack, player, "autoPunch")
	return ok and held == true
end

local lastAutoDown: { [Player]: number } = {}

-- The release grade the owner's auto runs at now ('three' Perfect Auto Punch, 'two' Auto Punch), or nil when off.
function AutoPunch.release(player: Player): string?
	if tutorialHolds(player) then
		return nil -- M5-T-1: no auto grade (nor a takeover's better grade) while the tutorial runs
	end
	local t = Bag.toggles(player)
	if t.perfect and Bag.perfectOwned(player) then
		return Config.AutoPunch.PERFECT_RELEASE
	end
	if t.auto and Bag.autoOwned(player) then
		return Config.AutoPunch.RELEASE
	end
	return nil
end

-- At an auto DOWN: nil when it may open a hold (Systems/Punch's own place/state/holding rules still apply), else the
-- refusal reason ('place' | 'tutorial' | 'pass' | 'rate'). now = the down's receipt time (server time).
function AutoPunch.refuse(player: Player, context: string, now: number): string?
	if context ~= "bag" then
		return "place"
	end
	-- M5-F-1 (the manager: auto "only works at the bag"; m5-design.md 1.4): never while a fight runs, whatever the
	-- payload says (Systems/Punch's place rule refuses a 'bag' down in a fight first; this is the second lock).
	-- Lazy require: Systems/Fight does not require this module, but keep the load order free.
	local Fight = require(script.Parent.Fight) :: any
	if Fight.get(player) then
		AutoPunch.stats.fight += 1
		return "place"
	end
	if tutorialHolds(player) then
		AutoPunch.stats.tutorial += 1
		return "tutorial" -- M5-T-1: Punch.Hold reason 'tutorial' (the toggle stays; it works again after T14)
	end
	if not AutoPunch.release(player) then
		return "pass"
	end
	local last = lastAutoDown[player]
	if last then
		local p = Session.get(player)
		local speed = if p then p.speedLevel else Config.Bag.DEFAULT_SPEED
		if now - last < Config.AutoPunch.CYCLE_TOLERANCE * Config.Punch.CYCLE(speed) then
			return "rate"
		end
	end
	return nil
end

-- Systems/Punch calls this when an auto down is accepted (the rate's clock).
function AutoPunch.noteDown(player: Player, now: number)
	lastAutoDown[player] = now
	AutoPunch.stats.downs += 1
end

-- RETIRING (M3-07): the M2 name; the M2 grade the old client's auto ring would report.
function AutoPunch.grade(player: Player): string?
	local r = AutoPunch.release(player)
	if r == "three" then
		return Config.AutoPunch.PERFECT_GRADE
	elseif r == "two" then
		return Config.AutoPunch.GRADE
	end
	return nil
end

local function toggle(player: Player, p: any, which: string)
	local action = which
	if typeof(p.on) ~= "boolean" then
		return -- malformed: dropped (contract C)
	end
	local t = Bag.toggles(player)
	if p.on then
		local owned = if which == "perfect" then Bag.perfectOwned(player) else Bag.autoOwned(player)
		if not owned then
			AutoPunch.stats.refused.pass = (AutoPunch.stats.refused.pass or 0) + 1
			return Bag.result(player, action, false, "pass")
		end
	end
	if which == "perfect" then
		t.perfect = p.on
	else
		t.auto = p.on
	end
	Bag.result(player, action, true, nil)
	Bag.sendState(player)
end

-- Check seams (the handlers after Net's limiter).
function AutoPunch.autoToggle(player: Player, p: any)
	toggle(player, p, "auto")
end
function AutoPunch.perfectToggle(player: Player, p: any)
	toggle(player, p, "perfect")
end

function AutoPunch.start()
	Net.onServerEvent("Bag", "AutoToggle", AutoPunch.autoToggle)
	Net.onServerEvent("Bag", "PerfectToggle", AutoPunch.perfectToggle)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		lastAutoDown[p] = nil
	end)
end

return AutoPunch
