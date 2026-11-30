--!strict
-- brickbrawl / Lighting: the base lighting table, the six zone shifts and the phone fallback (M3-20).
-- Source: team/pack/style-guide.md "Lighting and atmosphere: base look", "How each zone shifts it", "Phone-safe fallback";
-- numbers settled in team/verification/m3-20-lighting.md. Applied by studio/SetupLighting.lua (re-runnable, base + zone 1);
-- eased per player by Controllers/ZoneLighting.lua (M3-21), which reads ONLY these keys. The stub skin carries the same keys.
-- Key contract for M3-21:
--   enabled                      false = the controller does nothing (stub skin)
--   tweenS                       seconds to ease between two zone shifts
--   zones[z]                     one row per zone 1..6 (the lane's zone; bases use zones[1]); only these four values change
--       atmosphereColor, atmosphereDensity   -> Lighting.Atmosphere.Color / .Density
--       tint                                 -> Lighting.ColorCorrection.TintColor
--       outdoorAmbient                       -> Lighting.OutdoorAmbient
--   phone                        applied on a touch-only device by the controller (and by SetupLighting's `phone` preview):
--       depthOfFieldEnabled, bloomIntensity, sunRaysEnabled
--   base / atmosphere / bloom / depthOfField / colorCorrection / sunRays   the place's static look (SetupLighting only)
local function hex(s: string): Color3
	return Color3.fromHex(s)
end

return {
	enabled = true,
	tweenS = 1.0,

	base = {
		-- ShadowMap is the old name for Soft + PrioritizeLightingQuality (docs digest). The script sets the two new
		-- properties where they exist and falls back to Technology = ShadowMap where they do not.
		lightingStyle = "Soft",
		prioritizeLightingQuality = true,
		technology = "ShadowMap",
		-- TEAM CALL M3-20: 13.0, not the guide's 14.5. The sun path runs east-west, so near noon the sun stands over the
		-- lane's long walls and their shadows fall short and straight down; at 14.5 the tall zone walls throw a long
		-- shadow across the lane. The guide's "clear early afternoon" look is kept (high warm sun, blue shade).
		clockTime = 12.5, -- M3-20b: spec m3-world-look section 7 (40-stud hub walls, 32 zone walls)
		geographicLatitude = 20,
		brightness = 2.25,
		exposureCompensation = -0.15,
		-- Ambient lifted a step over the guide's #7F8699 so shade inside walled zones stays a readable blue, never black.
		ambient = hex("#8A91A6"),
		outdoorAmbient = hex("#A3B0CC"), -- zone 1's value; the controller eases it per zone
		colorShiftTop = hex("#FFF8EC"), -- M6-LT-1: a faint warm sun (mockup A); the full #FFE8B8 of the spec yellowed the grass in M3-20b, so a third of the way. Back to #FFFFFF if floor hue leaves 85-130
		colorShiftBottom = hex("#C9D6F0"), -- faint cool fill on the undersides, so the stud edges away from the sun do not go black
		globalShadows = true,
		environmentDiffuseScale = 0.5,
		environmentSpecularScale = 0.2, -- low specular keeps blocks matte
	},

	atmosphere = { density = 0.22, offset = 0.1, color = hex("#C9E4FF"), decay = hex("#9DBBE0"), glare = 0, haze = 0.7 },
	bloom = { intensity = 0.2, size = 24, threshold = 1.4 },
	depthOfField = { focusDistance = 80, inFocusRadius = 150, farIntensity = 0.08, nearIntensity = 0 },
	colorCorrection = { brightness = 0, contrast = 0.12, saturation = 0.25, tintColor = hex("#FFFBF2") },
	sunRays = { enabled = true, intensity = 0.1, spread = 0.8 },

	-- The six zone shifts (style guide table). Zone 1 equals the base. No zone is dark.
	zones = {
		{ atmosphereColor = hex("#C9E4FF"), atmosphereDensity = 0.22, tint = hex("#FFFBF2"), outdoorAmbient = hex("#A3B0CC") }, -- 1 Brick Meadow
		{ atmosphereColor = hex("#FFE9C2"), atmosphereDensity = 0.26, tint = hex("#FFF3DC"), outdoorAmbient = hex("#C4B49A") }, -- 2 Sand Blocks
		{ atmosphereColor = hex("#BFEFFF"), atmosphereDensity = 0.20, tint = hex("#F2FCFF"), outdoorAmbient = hex("#9FC2D6") }, -- 3 Pirate Plates
		{ atmosphereColor = hex("#E3F1FF"), atmosphereDensity = 0.28, tint = hex("#EEF6FF"), outdoorAmbient = hex("#B4C4E0") }, -- 4 Ice Blocks
		{ atmosphereColor = hex("#FFB894"), atmosphereDensity = 0.30, tint = hex("#FFE0CC"), outdoorAmbient = hex("#C09A90") }, -- 5 Lava Bricks
		{ atmosphereColor = hex("#B7A8FF"), atmosphereDensity = 0.26, tint = hex("#EDE6FF"), outdoorAmbient = hex("#A9A3E0") }, -- 6 Space Baseplate (daytime: ClockTime 20 not used, see verification)
	},

	-- Phone fallback (style guide): fewer effects, the same colour. Atmosphere, ColorCorrection and the zone tweens stay.
	phone = { depthOfFieldEnabled = false, bloomIntensity = 0.1, sunRaysEnabled = false },
}
