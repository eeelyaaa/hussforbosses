if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-20 lighting: applies Skins/brickbrawl/Lighting.lua to the place's Lighting service: the base table, zone 1's shift
-- (the ground state; Controllers/ZoneLighting eases the rest per player), Atmosphere, Bloom, DepthOfField,
-- ColorCorrection, SunRays. Idempotent: one object of each class, extras destroyed. Edit mode, after the DevSync sync:
--   require(game.ServerStorage.DevSync:Clone()).run("SetupLighting.lua")
-- Prints a property-existence report (does LightingStyle / PrioritizeLightingQuality exist on this Studio) and reads
-- every value back against the skin table (PASS/FAIL). Set PHONE = true to preview the phone fallback in the place.
-- Sky/Clouds are M3-17's; this script does not touch them.
local PHONE = false
-- ZONE preview (M6-LT-1): 1..6 applies that zone's row to the place, as the controller does there; 1 = the ground state. Set back to 1.
local ZONE = 1

local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local skins = RS:FindFirstChild("Skins")
local mod = skins and skins:FindFirstChild("brickbrawl") and skins.brickbrawl:FindFirstChild("Lighting")
if not mod then error("SetupLighting: ReplicatedStorage.Skins.brickbrawl.Lighting missing; run the DevSync sync first", 0) end
local L = require(mod)
-- REL-LIGHT-1: the skin returns one named set (classic / lt1 / warm); the switch is ACTIVE in Skins/brickbrawl/Lighting.lua.
print(("SetupLighting: applying lighting set '%s'"):format(tostring(L.setName)))
local passed, failed = 0, 0
local function result(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("SetupLighting: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail and (" (" .. detail .. ")") or ""))
end

-- property existence on this Studio
local L_any = Lighting :: any
local function has(inst: Instance, prop: string): boolean
	return (pcall(function() return (inst :: any)[prop] end))
end
for _, p in ipairs({ "LightingStyle", "PrioritizeLightingQuality", "Technology", "ShadowSoftness", "ExposureCompensation", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "ColorShift_Bottom", "GeographicLatitude" }) do
	print(("SetupLighting: property Lighting.%s exists = %s"):format(p, tostring(has(Lighting, p))))
end

local function set(inst: Instance, prop: string, v: any): boolean
	local ok, err = pcall(function() (inst :: any)[prop] = v end)
	if not ok then print(("SetupLighting: could not set %s.%s: %s"):format(inst.ClassName, prop, tostring(err))) end
	return ok
end
local function single(class: string, name: string): Instance
	local found = {}
	for _, c in ipairs(Lighting:GetChildren()) do
		if c.ClassName == class then table.insert(found, c) end
	end
	local keep = found[1] or Instance.new(class)
	for i = 2, #found do found[i]:Destroy() end
	keep.Name = name
	keep.Parent = Lighting
	return keep
end
local function near(a: number, b: number): boolean return math.abs(a - b) < 1e-3 end
local function sameColor(a: Color3, b: Color3): boolean return a:ToHex() == b:ToHex() end

-- base
local B, Z1 = L.base, L.zones[ZONE]
if has(Lighting, "LightingStyle") and has(Lighting, "PrioritizeLightingQuality") then
	set(Lighting, "LightingStyle", Enum.LightingStyle[B.lightingStyle])
	set(Lighting, "PrioritizeLightingQuality", B.prioritizeLightingQuality)
else
	set(Lighting, "Technology", Enum.Technology[B.technology])
end
local props = {
	ClockTime = B.clockTime, GeographicLatitude = B.geographicLatitude, Brightness = B.brightness,
	ExposureCompensation = B.exposureCompensation, Ambient = B.ambient, OutdoorAmbient = Z1.outdoorAmbient,
	ColorShift_Top = B.colorShiftTop, ColorShift_Bottom = B.colorShiftBottom, GlobalShadows = B.globalShadows,
	EnvironmentDiffuseScale = B.environmentDiffuseScale, EnvironmentSpecularScale = B.environmentSpecularScale,
}
for k, v in pairs(props) do set(Lighting, k, v) end

-- objects
local atm = single("Atmosphere", "Atmosphere")
local A = L.atmosphere
local atmProps = { Density = Z1.atmosphereDensity, Offset = A.offset, Color = Z1.atmosphereColor, Decay = A.decay, Glare = A.glare, Haze = A.haze }
for k, v in pairs(atmProps) do set(atm, k, v) end
local bloom = single("BloomEffect", "Bloom")
local bloomProps = { Intensity = PHONE and L.phone.bloomIntensity or L.bloom.intensity, Size = L.bloom.size, Threshold = L.bloom.threshold, Enabled = true }
for k, v in pairs(bloomProps) do set(bloom, k, v) end
local dof = single("DepthOfFieldEffect", "DepthOfField")
local dofProps = { FocusDistance = L.depthOfField.focusDistance, InFocusRadius = L.depthOfField.inFocusRadius, FarIntensity = L.depthOfField.farIntensity, NearIntensity = L.depthOfField.nearIntensity, Enabled = not PHONE and true or L.phone.depthOfFieldEnabled }
for k, v in pairs(dofProps) do set(dof, k, v) end
local cc = single("ColorCorrectionEffect", "ColorCorrection")
local C = L.colorCorrection
local ccProps = { Brightness = C.brightness, Contrast = C.contrast, Saturation = C.saturation, TintColor = Z1.tint, Enabled = true }
for k, v in pairs(ccProps) do set(cc, k, v) end
local rays = single("SunRaysEffect", "SunRays")
local rayProps = { Intensity = L.sunRays.intensity, Spread = L.sunRays.spread, Enabled = L.sunRays.enabled and not (PHONE and not L.phone.sunRaysEnabled) }
for k, v in pairs(rayProps) do set(rays, k, v) end

-- read back
local function check(inst: Instance, table_: { [string]: any })
	for k, want in pairs(table_) do
		local ok, got = pcall(function() return (inst :: any)[k] end)
		local good
		if not ok then good = false
		elseif typeof(want) == "Color3" then good = sameColor(got, want)
		elseif type(want) == "number" then good = near(got, want)
		else good = got == want end
		local gs = ok and (typeof(got) == "Color3" and "#" .. got:ToHex() or tostring(got)) or "unreadable"
		local ws = typeof(want) == "Color3" and "#" .. want:ToHex() or tostring(want)
		result(good, ("%s.%s"):format(inst.ClassName, k), good and gs or ("wants " .. ws .. ", has " .. gs))
	end
end
check(Lighting, props)
check(atm, atmProps)
check(bloom, bloomProps)
check(dof, dofProps)
check(cc, ccProps)
check(rays, rayProps)
if has(Lighting, "LightingStyle") then
	result(tostring(L_any.LightingStyle) == "Enum.LightingStyle." .. B.lightingStyle, "Lighting.LightingStyle", tostring(L_any.LightingStyle))
	result(L_any.PrioritizeLightingQuality == B.prioritizeLightingQuality, "Lighting.PrioritizeLightingQuality", tostring(L_any.PrioritizeLightingQuality))
end
for z = 1, 6 do
	local r = L.zones[z]
	result(r ~= nil and r.atmosphereColor ~= nil and r.tint ~= nil and r.outdoorAmbient ~= nil and r.atmosphereDensity ~= nil, "zone row " .. z)
end
local n = 0
for _, c in ipairs(Lighting:GetChildren()) do if c:IsA("PostEffect") or c:IsA("Atmosphere") then n += 1 end end
result(n == 5, "exactly 5 effect objects in Lighting (Atmosphere, Bloom, DepthOfField, ColorCorrection, SunRays)", tostring(n))
print(("SetupLighting: %d passed, %d failed (set = %s, phone preview = %s)"):format(passed, failed, tostring(L.setName), tostring(PHONE)))
