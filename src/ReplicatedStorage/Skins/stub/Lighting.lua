--!strict
-- stub / Lighting: same keys as brickbrawl/Lighting.lua, neutral greys, and `enabled = false` so the zone controller
-- does nothing under this skin (M3-20; keep the key shape equal: studio/CheckSkin.lua diffs it).
local g = Color3.fromRGB(160, 160, 160)
local zone = { atmosphereColor = g, atmosphereDensity = 0.3, tint = Color3.fromRGB(255, 255, 255), outdoorAmbient = g }
return {
	enabled = false,
	setName = "stub", -- brickbrawl names its active lighting set here (REL-LIGHT-1)
	tweenS = 1.0,
	base = {
		lightingStyle = "Soft",
		prioritizeLightingQuality = true,
		technology = "ShadowMap",
		clockTime = 13.0,
		geographicLatitude = 35,
		brightness = 3,
		exposureCompensation = 0,
		ambient = g,
		outdoorAmbient = g,
		colorShiftTop = Color3.fromRGB(255, 255, 255),
		colorShiftBottom = g,
		globalShadows = true,
		environmentDiffuseScale = 1,
		environmentSpecularScale = 0.2,
	},
	atmosphere = { density = 0.3, offset = 0.1, color = g, decay = g, glare = 0, haze = 1 },
	bloom = { intensity = 0.3, size = 24, threshold = 0.95 },
	depthOfField = { focusDistance = 60, inFocusRadius = 90, farIntensity = 0.18, nearIntensity = 0 },
	colorCorrection = { brightness = 0, contrast = 0, saturation = 0, tintColor = Color3.fromRGB(255, 255, 255) },
	sunRays = { enabled = false, intensity = 0.25, spread = 1 },
	zones = { zone, zone, zone, zone, zone, zone, zone },
	phone = { depthOfFieldEnabled = false, bloomIntensity = 0.15, sunRaysEnabled = false },
}
