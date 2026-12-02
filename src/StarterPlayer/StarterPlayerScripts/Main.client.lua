-- Client entry point. Starts the controllers (StarterPlayerScripts.Controllers) and the UI views (Ui/).
-- The client shows what the server decided; it never decides a result (build plan, "Client and server boundaries").
-- M1-07: wires Input -> Hold -> BurstClock (M3: the release huss replaced the ring), the Fight controller, the views
-- (contract I), and the seams other tasks plug into: Controllers/Audio (M1-13), Controllers/Avatar (M1-10), Controllers/BossMoves (M1-09).
-- A module that is not there yet is replaced by a no-op and named once in the output.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)

local here = script.Parent
local Controllers = here:WaitForChild("Controllers")
local UiFolder = here:FindFirstChild("Ui")

local Input = require(Controllers:WaitForChild("Input"))
local BurstClock = require(Controllers:WaitForChild("BurstClock"))
local Hold = require(Controllers:WaitForChild("Hold"))
local Ring = require(Controllers:WaitForChild("Ring")) -- shim for Ui/BagPanel until M3-31 (m3-contract.md A)
local Fight = require(Controllers:WaitForChild("Fight"))
local TestClient = require(Controllers:WaitForChild("TestClient"))
local Clock = require(Controllers:WaitForChild("Clock"))
local CarryCtl = require(Controllers:WaitForChild("Carry"))
local HazardsCtl = require(Controllers:WaitForChild("Hazards"))
local BaseCtl = require(Controllers:WaitForChild("Base"))
local PadsCtl = require(Controllers:WaitForChild("Pads"))

local missing = {}

-- A view or controller owned by another task: the module, or a no-op that accepts every call.
local function nullModule(name: string)
	table.insert(missing, name)
	return setmetatable({ _null = true }, {
		__index = function()
			return function() end
		end,
	})
end

local function optional(folder: Instance?, name: string)
	local m = folder and folder:FindFirstChild(name)
	if not (m and m:IsA("ModuleScript")) then
		return nullModule(name)
	end
	local ok, mod = pcall(require, m)
	if not ok then
		warn(("[HFB] client: %s failed to load: %s"):format(name, tostring(mod)))
		return nullModule(name)
	end
	return mod
end

-- The views (contract I) are built by Ui/Hud (M1-08) into one ScreenGui; Hud.start() is called once here.
local Hud = optional(UiFolder, "Hud")
if not rawget(Hud, "_null") then
	local ok, err = pcall(Hud.start)
	if not ok then
		warn("[HFB] client: Hud.start failed: " .. tostring(err))
	end
end
local function view(field: string, name: string)
	local v = rawget(Hud, field)
	if type(v) == "table" then
		return v
	end
	return nullModule(name)
end
local views = {
	HussButton = view("huss", "HussButton"),
	Counters = view("counters", "Counters"),
	FightOverlay = view("fight", "FightOverlay"),
	Prompts = view("prompts", "Prompts"),
}
local Audio = optional(Controllers, "Audio")
local Avatar = optional(Controllers, "Avatar")
local BossMoves = optional(Controllers, "BossMoves")
local BossFx = optional(Controllers, "BossFx") -- M3-F4-1; started right after BossMoves (it hooks BossMoves.onMove)

-- Controllers with their own start call it here (Avatar hooks every character's gloves; Audio, BossMoves if they
-- have one): init or start, whichever they have.
for _, mod in ipairs({ Audio, Avatar, BossMoves }) do
	if not rawget(mod, "_null") then
		local f = rawget(mod, "init") or rawget(mod, "start")
		if type(f) == "function" then
			local ok, err = pcall(f)
			if not ok then
				warn("[HFB] client: init failed: " .. tostring(err))
			end
		end
	end
end
-- M3-FC-1: BossFx after BossMoves (m3-boss-motion-and-auras.md "Interface (agreed)").
if not rawget(BossFx, "_null") and type(rawget(BossFx, "start")) == "function" then
	local ok, err = pcall(BossFx.start)
	if not ok then
		warn("[HFB] client: BossFx.start failed: " .. tostring(err))
	end
end

-- Seams.
if not rawget(Audio, "_null") and type(Audio.playBurst) == "function" then
	BurstClock.setAudio(Audio)
end
if not rawget(Avatar, "_null") then
	BurstClock.setAvatar(Avatar)
end

Input.start()
BurstClock.init()
Hold.init(views.HussButton)
Fight.init(views, { BossMoves = BossMoves, BossFx = if rawget(BossFx, "_null") then nil else BossFx })
TestClient.init()

-- M1-14: the carried, dropped and placed boss, the Rolling Log from the server clock, the base. Each is a client
-- visual of server state; Clock first (the log, the drop timer and the pad cash read it). pcall: a visual failing must
-- not take the punch with it.
local carryDeps = { views = views, Avatar = Avatar, BossMoves = BossMoves, Carry = CarryCtl }
for _, step in ipairs({
	{ "Clock", function() Clock.init() end },
	{ "Carry", function() CarryCtl.init(carryDeps) end },
	{ "Hazards", function() HazardsCtl.init() end },
	{ "Base", function() BaseCtl.init(carryDeps) end },
	{ "Pads", function() PadsCtl.init() end }, -- M1-24: the boss Power number over each pad
}) do
	local ok, err = pcall(step[2])
	if not ok then
		warn(("[HFB] client: %s controller failed: %s"):format(step[1], tostring(err)))
	end
end
TestClient.setProbes(CarryCtl, BaseCtl, HazardsCtl, PadsCtl)

-- The Huss action: in a boss ring with no fight it starts the fight; otherwise (the own bag pad, a running fight) the press opens a hold and its RELEASE is
-- the punch (M3, Controllers/Hold). The release edge goes to Hold on the press's own rawId.
Input.onPunch(function(source: string, t: number, rawId: string?)
	if not Fight.active() and Fight.inStartRing() then
		Fight.requestStart()
	else
		Hold.press(source, t, rawId)
	end
end)
Input.onPunchRelease(function(source: string, t: number, rawId: string?)
	Hold.release(source, t, rawId)
end)
Input.onPressed(function(down: boolean)
	views.HussButton.pressed(down)
end)
-- The button's down edge goes through Input.buttonDown, which claims that touch (or click): the hold ends on its own
-- TouchEnded / InputEnded wherever the finger went. A view that passes the InputObject (onPress) is used when it has it.
if type(rawget(views.HussButton, "onPress")) == "function" then
	views.HussButton.onPress(function(io)
		Input.buttonDown(io)
	end)
else
	views.HussButton.onTap(function()
		Input.buttonDown(nil)
	end)
end

-- The Huss button's job follows where the player stands (docs/controls.md).
local mode = nil
RunService.Heartbeat:Connect(function()
	local m = if Fight.active() then "fight" elseif Fight.inStartRing() then "start" elseif Hold.onBagPad() then "bag" else "hidden"
	if m ~= mode then
		mode = m
		views.HussButton.setMode(m)
	end
end)

-- Pips and the Power pop hang off the beats. The pop on the bag is display only: the counter itself is set
-- from Profile.Changed, the server's number.
local strengthLevel = Config.Bag.DEFAULT_STRENGTH
local rebirthsNow = 0 -- M4-Q1 fix 7: the pop counts the 2x Power boost and the rebirth multiplier (display only)
local BoostRead = require(ReplicatedStorage.Shared.BoostRead)
BurstClock.onBeat(function(ev)
	if ev.noContact then
		return
	end
	local hussies = Config.Punch.HUSSIES[ev.grade] or 3
	if hussies >= 2 then
		views.HussButton.pips(ev.n)
		if ev.n == hussies then
			task.delay(0.15, function()
				views.HussButton.clearPips()
			end)
		end
	end
	if ev.context == "bag" then
		local P = Config.Punch
		local amount = Config.Bag.STRENGTH_VALUE(strengthLevel) * (P.HUSS_VALUE[ev.grade] or 0) * (if ev.big then P.BIG_MULT else 1)
		amount *= BoostRead.get("power") * Config.Rebirth.POWER_MULT(rebirthsNow)
		views.Counters.popPower(amount, ev.big, nil, { pet = "pet_power", key = "mole" }) -- M7 PET_PROMPTS: Muscle Mole chip (owners, flag on)
	end
end)

local function applyProfile(p)
	if typeof(p) ~= "table" then
		return
	end
	if typeof(p.power) == "number" then
		views.Counters.setPower(p.power)
	end
	if typeof(p.cash) == "number" then
		views.Counters.setCash(p.cash)
	end
	if typeof(p.strengthLevel) == "number" then
		strengthLevel = p.strengthLevel
	end
	if typeof(p.rebirths) == "number" then
		rebirthsNow = p.rebirths
	end
end
Net.get("Profile", "Changed").OnClientEvent:Connect(applyProfile)
-- REL-HUD-2: the server's join snapshot (a returning player's saved Power and cash) may have been fired before the line above connected (a slow client)
-- and is not sent again; the server mirrors the HUD numbers to Player attributes "Stat_<key>" before each send, which a late client reads here.
do
	local lp = Players.LocalPlayer
	views.Counters.seedFrom(lp)
	local v = lp:GetAttribute("Stat_strengthLevel")
	local r = lp:GetAttribute("Stat_rebirths")
	applyProfile({ strengthLevel = if typeof(v) == "number" then v else nil, rebirths = if typeof(r) == "number" then r else nil })
end

-- M2-01 seam (m2-contract.md section A): a module ADDED at M2 or later in Controllers/ or Ui/ that sets
-- AUTO_START = true gets start(ctx) once, in name order, after everything above, so a new screen or controller needs
-- no edit here. The M1 modules below are never auto-started (they are wired above by hand).
local M1_MODULES = {
	Audio = true, Avatar = true, Base = true, BossMoves = true, BossVisuals = true, BurstClock = true, Carry = true,
	Clock = true, Fight = true, Hazards = true, Hold = true, Input = true, Pads = true, Ring = true, TestClient = true,
	Counters = true, FightOverlay = true, Hud = true, HussButton = true, Kit = true, Prompts = true, WorldLabel = true,
}
local ctx = { views = views, Hud = Hud, Input = Input, Ring = Ring, Hold = Hold, Fight = Fight, BurstClock = BurstClock,
	Avatar = Avatar, BossMoves = BossMoves, Audio = Audio, Carry = CarryCtl, Base = BaseCtl, Pads = PadsCtl, Clock = Clock,
	BossFx = BossFx }
-- M5-C-1 (m5-contract.md section 7): the fight-back event hub (emitted by Controllers/Fight, M5-F-2; heard by the overlay,
-- BossMoves/BossFx, Feel and Audio) and the tutorial brain, for the screens that register spotlight targets.
ctx.FightEvents = optional(Controllers, "FightEvents")
local autoList = {}
for _, folder in ipairs({ Controllers, UiFolder }) do
	if folder then
		for _, m in ipairs(folder:GetChildren()) do
			if m:IsA("ModuleScript") and not M1_MODULES[m.Name] then
				table.insert(autoList, m)
			end
		end
	end
end
table.sort(autoList, function(a, b)
	return a.Name < b.Name
end)
for _, m in ipairs(autoList) do
	local ok, err = pcall(function()
		local mod = require(m) :: any
		if type(mod) == "table" and mod.AUTO_START == true and type(mod.start) == "function" then
			mod.start(ctx)
		end
	end)
	if not ok then
		warn(("[HFB] client: %s failed to start: %s"):format(m.Name, tostring(err)))
	end
end

-- M3-FC-1 (m3-feedback-contract.md section 6): the feedback modules, by name and in this order, start(ctx) once each.
-- Stubs until their tasks fill them (AUTO_START = false, so the loop above never starts them twice).
for _, entry in ipairs({
	{ Controllers, "Pets" }, -- M3-F9-5
	{ UiFolder, "Upgrades" }, -- M3-F6-2
	{ UiFolder, "Pets" }, -- M3-F9-6
	{ UiFolder, "EventBanner" }, -- M4-F10-2
	-- M5-C-1 (m5-contract.md section 7): stubs until their W2 tasks fill them. The zone card after the event banner (it
	-- shares its slot and goes first in its queue); Ui/Tutorial before Controllers/Tutorial (the brain drives the overlay).
	{ UiFolder, "Rewards" }, -- M5-RU-1
	{ UiFolder, "ZoneCard" }, -- M5-ZC-1
	{ UiFolder, "Tutorial" }, -- M5-T-2 (the overlay and the spotlight API)
	{ Controllers, "Tutorial" }, -- M5-T-2 (reads Tutorial.State, drives Ui/Tutorial)
}) do
	local mod = optional(entry[1], entry[2])
	if not rawget(mod, "_null") and rawget(mod, "AUTO_START") ~= true and type(rawget(mod, "start")) == "function" then
		local ok, err = pcall(mod.start, ctx)
		if not ok then
			warn(("[HFB] client: %s failed to start: %s"):format(entry[2], tostring(err)))
		end
	end
end

-- REL-UPG-3: LAST, once every module above has connected its listeners: "client ready, resend" (Controllers/ClientReady). The server
-- re-sends every join-time state a module that connected late may have missed, then the client sets HFB_ClientReady (the loading screen).
do
	local CR = optional(Controllers, "ClientReady")
	if not rawget(CR, "_null") and type(rawget(CR, "start")) == "function" then
		local ok, err = pcall(CR.start)
		if not ok then
			warn("[HFB] client: ClientReady.start failed: " .. tostring(err))
		end
	end
end

if #missing > 0 then
	print("[HFB] client: not there yet, running as no-ops: " .. table.concat(missing, ", "))
end
print(("[HFB] client up: skin=%s"):format(Skin.Id or Config.SkinId))
