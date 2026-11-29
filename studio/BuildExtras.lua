if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-17 (builder-closeA, 2026-11-28): stud water and the Clouds sky. Edit mode, after BuildZones.lua and the skin sync (Dressing.water, Dressing.sky):
--   require(game.ServerStorage.DevSync:Clone()).run("BuildExtras.lua")      Idempotent (BuiltBy = "BuildExtras").
-- Water (style guide "Water"; cut 3 of m3-close-plan: flat planes only, no deep plane, at most 10 parts): Dressing.water.spots lists where. The one spot
-- is the harbour: the whole floor of zone 3's landmark bay (the ship's), a stud-tiled plane #57BDE6 at Transparency 0.25 (0.4 thick, resting 0.2 above the
-- floor so no face is coplanar with the floor or the keel) and a kerb-white 1-stud foam line where it meets the room floor. Never Terrain water. The bay is
-- closed (the mouth guard is 40 tall): nobody walks in it, so the plane has no collision, query or touch.
-- Sky: the `Clouds` object under Terrain (Cover 0.55, Density 0.35, white), the default Sky with no moon and no stars (the sun stays). A skybox asset
-- would need the manager's yes: none is used. Lighting values are SetupLighting's and are not touched here.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Dressing")) then error("BuildExtras: Skins.brickbrawl.Dressing missing; run the DevSync sync first", 0) end
local Dr, Tokens = require(brick.Dressing), require(brick.Tokens)
if not (Dr.water and Dr.sky) then error("BuildExtras: the synced Dressing has no water / sky rows; run the DevSync sync first", 0) end
local ZC = require(RS.Shared.Config.Zones)
local function loadLib(name)
	local m = Instance.new("ModuleScript"); m.Name = name
	m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/" .. name .. ".lua", true)
	return require(m)
end
local StudLook, WK = loadLib("StudLook"), loadLib("WallKit")
local fails = 0
local function check(label, ok, detail)
	if not ok then fails += 1 end
	print(("%s BuildExtras %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
end
for _, d in ipairs(workspace:GetDescendants()) do if d:GetAttribute("BuiltBy") == "BuildExtras" then d:Destroy() end end

-- ---------------------------------------------------------------- water
local REG, FA = ZC.M5.REGION, ZC.M5.FALLBACK_AREA -- M5-Z-1: Config.Zones.M5 read directly
local CX = ZC.LANE.origin.X
local XL, XR = CX - REG.ROOM_WIDTH / 2, CX + REG.ROOM_WIDTH / 2
local BAY_MID = (REG.ROOM_START + REG.ROOM_END) / 2
local BAY_Z0, BAY_Z1, BAY_X = BAY_MID - 12, BAY_MID + 12, 16 -- BuildZones' bay (u along the zone, depth)
local W = Dr.water
local nWater = 0
for i, spot in ipairs(W.spots) do
	local zone = workspace.Zones:FindFirstChild("Z" .. spot.zone)
	if spot.where == "bay" and zone then
		local g = FA.GATE_FIRST + FA.GATE_STEP * (spot.zone - 1)
		local left = spot.zone % 2 == 1
		local x0, x1 = if left then XL - BAY_X else XR, if left then XL else XR + BAY_X
		local m = Instance.new("Model"); m.Name = "Water_Z" .. spot.zone; m:SetAttribute("BuiltBy", "BuildExtras"); m:SetAttribute("Kind", "harbour")
		local function plane(name, ax0, az0, ax1, az1, y0, y1, col, tr)
			local p = Instance.new("Part")
			p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
			p.Size = Vector3.new(ax1 - ax0, y1 - y0, az1 - az0)
			p.Position = Vector3.new((ax0 + ax1) / 2, (y0 + y1) / 2, (az0 + az1) / 2)
			p.Color = col; p.Transparency = tr
			StudLook.apply(p)
			p.Parent = m
			return p
		end
		-- one stud in from the bay walls and the side walls, and 0.5 under the foam (no face shared with a wall or the foam)
		local wx0, wx1 = if left then x0 + 1 else x0 + 0.5, if left then x1 - 0.5 else x1 - 1
		plane("Water", wx0, g + BAY_Z0 + 1, wx1, g + BAY_Z1 - 1, 0.2, 0.6, W.color, W.transparency)
		-- foam: a 1-stud kerb-white line on the water's edge where it meets the room floor (the bay's open side)
		local fx0 = if left then x1 - 1 else x0
		plane("Foam", fx0, g + BAY_Z0, fx0 + 1, g + BAY_Z1, 0, 1, W.foam, 0)
		nWater += 2
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		m.Parent = zone
	end
end
check(("stud water built: %d spots, %d parts (cap 10), flat planes, no deep plane"):format(#W.spots, nWater), nWater >= 1 and nWater <= 10)

-- ---------------------------------------------------------------- Clouds and Sky
local S = Dr.sky
local terrain = workspace.Terrain
local clouds = terrain:FindFirstChildOfClass("Clouds")
if not clouds then clouds = Instance.new("Clouds"); clouds.Parent = terrain end
clouds.Cover, clouds.Density, clouds.Color, clouds.Enabled = S.cover, S.density, S.color, true
local sky = Lighting:FindFirstChildOfClass("Sky")
if not sky then sky = Instance.new("Sky"); sky.Name = "Sky"; sky.Parent = Lighting end
sky.MoonAngularSize = S.moon
sky.StarCount = S.stars
sky.CelestialBodiesShown = true
check(("Clouds under Terrain: Cover %.2f, Density %.2f, white, enabled"):format(clouds.Cover, clouds.Density), math.abs(clouds.Cover - 0.55) < 1e-6 and math.abs(clouds.Density - 0.35) < 1e-6 and clouds.Color == Color3.new(1, 1, 1) and clouds.Enabled)
check(("Sky in Lighting: sun shown (angular size %g), moon %g, stars %d, no skybox asset of ours"):format(sky.SunAngularSize, sky.MoonAngularSize, sky.StarCount), sky.CelestialBodiesShown and sky.MoonAngularSize == 0 and sky.StarCount == 0 and sky.SunAngularSize > 0)

-- ---------------------------------------------------------------- Terrain has no water, the stud audit, z-fighting
do
	local ext = terrain.MaxExtents
	local size = (ext.Max - ext.Min)
	local water = 0
	local ok, err = pcall(function()
		if size.X * size.Y * size.Z > 0 and size.X * size.Y * size.Z < 4000000 then
			local region = Region3.new(Vector3.new(ext.Min.X, ext.Min.Y, ext.Min.Z) * 4, Vector3.new(ext.Max.X, ext.Max.Y, ext.Max.Z) * 4)
			local mats = terrain:ReadVoxels(region, 4)
			for x = 1, mats.Size.X do for y = 1, mats.Size.Y do for z = 1, mats.Size.Z do if mats[x][y][z] == Enum.Material.Water then water += 1 end end end end
		end
	end)
	check(("Terrain has no water (non-empty extent %d x %d x %d cells, %d water voxels)%s"):format(size.X, size.Y, size.Z, water, ok and "" or (" read error " .. tostring(err))), ok and water == 0)
end
do
	local a = StudLook.audit(workspace.Zones.Z3.Water_Z3)
	check(("stud look audit of the water (%d studded, %d bad; %d fractional: the plane is 14.5 wide so it shares no face with the foam or the walls)"):format(a.studded, #a.bad, #a.fractional), #a.bad == 0)
	local zf, nboxes, nskip = WK.zfight(0.1)
	for i, pr in ipairs(zf) do if i <= 20 then print(("BuildExtras: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
	check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs"):format(nboxes, nskip, #zf), #zf == 0)
end
print(("BuildExtras: %s, %d failed"):format(fails == 0 and "PASS" or "FAIL", fails))
