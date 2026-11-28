if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-05 on-screen sheet for the hold bar (for the main session's look). Edit mode, studio lock held, after a sync:
--   workspace:SetAttribute("HoldBarShow", "phone")   -- phone | small | tablet | desktop | desktop2 (the size the HUD is laid out for)
--   require(game.ServerStorage.DevSync:Clone()).run("checks/HoldBarShow.lua")
-- It leaves StarterGui.HussHud (fight mode, the press-and-hold glyph on) and loops a demo with the real clock: perfect release (three, PERFECT floats),
-- near miss (two), early (one), a hold left to the end (overheld), a tap. Power cycles 1, 25, 1e6, 1e6 with 10 rebirths (the zone narrows, then widens).
-- Stop it: set HoldBarShow to "" and run the script again (removes the HUD). Never leave it in the place.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local HussBar = require(Ui.HussBar)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local VIEW = {
	phone = { Vector2.new(874, 402), false }, small = { Vector2.new(640, 300), false }, tablet = { Vector2.new(1024, 768), false },
	desktop = { Vector2.new(1280, 720), true }, desktop2 = { Vector2.new(1920, 1080), true },
}
workspace:SetAttribute("HoldBarShowRun", (workspace:GetAttribute("HoldBarShowRun") or 0) + 1)
local run = workspace:GetAttribute("HoldBarShowRun")
local which = workspace:GetAttribute("HoldBarShow")
pcall(function() Hud.destroy() end)
for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" then g:Destroy() end end
if not which or which == "" or not VIEW[which] then print("HoldBarShow: removed") return end

Hud.build(StarterGui, { viewport = VIEW[which][1], mouse = VIEW[which][2] })
local huss = Hud.huss
huss.setMode("fight")
Hud.fight.show({ creatureId = "z1_t1", band = "hard", health = 150, maxHealth = 250, hearts = 2 })
huss.setHoldHint(true)
HussBar.setClock(function() return os.clock() end)
local STEPS = { { 1, 0 }, { 25, 0 }, { 1e6, 0 }, { 1e6, 10 } }
task.spawn(function()
	local i = 0
	while workspace:GetAttribute("HoldBarShowRun") == run and Hud.root() do
		i += 1
		local st = STEPS[(i - 1) % #STEPS + 1]
		local zone = Config.Punch.zone(st[1], st[2], 1)
		huss.setZone(zone)
		task.wait(1.5)
		for _, plan in ipairs({ { "three", 0 }, { "two", -(zone.w3 + (zone.w2 - zone.w3) / 2) }, { "one", -0.5 }, { "one", 9 }, { "one", "tap" } }) do
			if workspace:GetAttribute("HoldBarShowRun") ~= run then return end
			local t0 = os.clock()
			huss.holdStart(t0, zone)
			if plan[2] == "tap" then
				task.wait(0.08)
				huss.holdEnd("one", "tap")
				huss.landed("one")
			elseif plan[2] == 9 then
				task.wait(zone.barEnd + 0.05)
				huss.holdEnd("one", "over")
				huss.landed("one")
			else
				task.wait(math.max(0.2, zone.centre + plan[2]))
				huss.holdEnd(plan[1], "zone")
				huss.landed(plan[1])
			end
			task.wait(2)
		end
	end
end)
print("HoldBarShow: running at " .. which)
