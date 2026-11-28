--!nonstrict
-- Controllers/Pads: the roam client (M3-F5-3; the file keeps its M1 name because Main.client and TestClient know it). It reads
-- Zones.Roam (server-owned legs, only changes are sent) and Zones.RoamBeaten (this player's beaten copies) and hands them to
-- Controllers/BossVisuals, which draws every roaming boss in range from the leg and the server clock (Shared/Roam.at): the walk
-- cycle, the ground ring in this player's difficulty colour, the tag over its head. The spawn squares of the old pads are not drawn
-- (BossVisuals.hidePads); Zones.Pads / PadBeaten are no longer read.
-- Display only: nothing here decides a result. A fight starts from Controllers/Fight (the Huss button reads FIGHT in range).
--   Pads.init()   Pads.refresh()   Pads.entry(id)   Pads.snapshot()   Pads.power()
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local BossVisuals = require(script.Parent.BossVisuals)

local Pads = {}
local started = false
local myPower = 1

function Pads.power(): number
	return myPower
end

function Pads.refresh()
	BossVisuals.setPower(myPower)
end

-- The leg a roamer is on (for checks).
function Pads.entry(id: string)
	local s = BossVisuals.roamState(id)
	return s and s.leg or nil
end

-- Test probe (TestClient "pads" report): what each drawn roamer shows now.
function Pads.snapshot()
	local out = {}
	for _, id in ipairs(BossVisuals.roamIds()) do
		local s = BossVisuals.roamState(id)
		if s and s.drawn then
			out[id] = {
				text = s.power, color = s.power_color, band = s.band, shown = s.tag, beaten = s.beaten, held = s.held,
				creature = s.creatureId, variant = s.variant, walking = s.walking, anim = s.anim, ring = s.ringShown,
				err = s.err, mine = myPower,
			}
		end
	end
	return out
end

local function onRoam(p)
	if typeof(p) ~= "table" or typeof(p.legs) ~= "table" then
		return
	end
	local full = p.full == true
	local seen = {}
	for _, leg in ipairs(p.legs) do
		if typeof(leg) == "table" and typeof(leg.id) == "string" then
			seen[leg.id] = true
			BossVisuals.roamLeg(leg, full)
		end
	end
	if full then
		BossVisuals.roamPrune(seen)
	end
end

function Pads.init()
	if started then
		return
	end
	started = true
	BossVisuals.init()
	BossVisuals.hidePads()
	Net.get("Zones", "Roam").OnClientEvent:Connect(onRoam)
	Net.get("Zones", "RoamBeaten").OnClientEvent:Connect(function(p)
		BossVisuals.roamBeaten(p)
	end)
	Net.get("Profile", "Changed").OnClientEvent:Connect(function(p)
		if typeof(p) == "table" and typeof(p.power) == "number" and p.power ~= myPower then
			myPower = p.power
			Pads.refresh()
		end
	end)
end

Pads._onRoam = onRoam -- for the probe (a fake Zones.Roam)

return Pads
