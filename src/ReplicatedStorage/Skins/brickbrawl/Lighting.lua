--!strict
-- brickbrawl / Lighting: the base lighting table, the six zone shifts and the phone fallback (M3-20).
-- Source: team/pack/style-guide.md "Lighting and atmosphere: base look", "How each zone shifts it", "Phone-safe fallback";
-- numbers settled in team/verification/m3-20-lighting.md. Applied by studio/SetupLighting.lua (re-runnable, base + zone 1);
-- eased per player by Controllers/ZoneLighting.lua (M3-21), which reads ONLY these keys. The stub skin carries the same keys.
--
-- REL-LIGHT-1 (2026-12-01): named lighting SETS, one line picks the one in use (ACTIVE, below the sets).
--   classic  what the place showed on 2026-12-01 (the live look): the revert target
--   lt1      M6-LT-1's values (warm ColorShift_Top, haze 0.7, desktop sun rays), written 2026-11-29 but never applied to the
--            place; kept so nothing is lost. Not in use.
--   warm     REL-LIGHT-1's variant: lower sun along the lane, warmer key light, bluer shade, less distance wash, a touch
--            more contrast. Same effects as classic (nothing added), so the same phone cost.
-- To switch: change ACTIVE, sync, run studio/SetupLighting.lua in edit mode, save the place. The returned table has the
-- same keys whatever the set, so the key contract, the stub skin and studio/CheckSkin.lua are unaffected.
-- Key contract for M3-21:
--   enabled                      false = the controller does nothing (stub skin)
--   setName                      the name of the set in use (printed by SetupLighting; the stub says "stub")
--   tweenS                       seconds to ease between two zone shifts
--   zones[z]                     one row per zone 1..7 (7 added by M75-WORLD; the controller reads rows up to Config.Zones.count()) (the lane's zone; bases use zones[1]); only these four values change
--       atmosphereColor, atmosphereDensity   -> Lighting.Atmosphere.Color / .Density
--       tint                                 -> Lighting.ColorCorrection.TintColor
--       outdoorAmbient                       -> Lighting.OutdoorAmbient
--   phone                        applied on a touch-only device by the controller (and by SetupLighting's `phone` preview):
--       depthOfFieldEnabled, bloomIntensity, sunRaysEnabled
--   base / atmosphere / bloom / depthOfField / colorCorrection / sunRays   the place's static look (SetupLighting only)
local function hex(s: string): Color3
	return Color3.fromHex(s)
end

-- A copy of `t` with `over` written on top, key by key (tables merge, arrays merge by index).
local function with(t: any, over: any): any
	local out = table.clone(t)
	for k, v in pairs(over) do
		if type(v) == "table" and type(out[k]) == "table" then
			out[k] = with(out[k], v)
		else
			out[k] = v
		end
	end
	return out
end

local CLASSIC = {
	enabled = true,
	setName = "classic",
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
		colorShiftTop = hex("#FFFFFF"), -- what the place shows (M3-WL-7); M6-LT-1's #FFF8EC is in the lt1 set
		colorShiftBottom = hex("#C9D6F0"), -- faint cool fill on the undersides, so the stud edges away from the sun do not go black
		globalShadows = true,
		environmentDiffuseScale = 0.5,
		environmentSpecularScale = 0.2, -- low specular keeps blocks matte
	},

	atmosphere = { density = 0.22, offset = 0.1, color = hex("#C9E4FF"), decay = hex("#9DBBE0"), glare = 0, haze = 0.4 },
	bloom = { intensity = 0.2, size = 24, threshold = 1.4 },
	depthOfField = { focusDistance = 80, inFocusRadius = 150, farIntensity = 0.08, nearIntensity = 0 },
	colorCorrection = { brightness = 0, contrast = 0.12, saturation = 0.25, tintColor = hex("#FFFBF2") },
	sunRays = { enabled = false, intensity = 0.25, spread = 1 },

	-- The six zone shifts (style guide table). Zone 1 equals the base. No zone is dark.
	zones = {
		{ atmosphereColor = hex("#C9E4FF"), atmosphereDensity = 0.22, tint = hex("#FFFBF2"), outdoorAmbient = hex("#A3B0CC") }, -- 1 Brick Meadow
		{ atmosphereColor = hex("#FFE9C2"), atmosphereDensity = 0.26, tint = hex("#FFF3DC"), outdoorAmbient = hex("#C4B49A") }, -- 2 Sand Blocks
		{ atmosphereColor = hex("#BFEFFF"), atmosphereDensity = 0.20, tint = hex("#F2FCFF"), outdoorAmbient = hex("#9FC2D6") }, -- 3 Pirate Plates
		{ atmosphereColor = hex("#E3F1FF"), atmosphereDensity = 0.28, tint = hex("#EEF6FF"), outdoorAmbient = hex("#B4C4E0") }, -- 4 Ice Blocks
		{ atmosphereColor = hex("#FFB894"), atmosphereDensity = 0.30, tint = hex("#FFE0CC"), outdoorAmbient = hex("#C09A90") }, -- 5 Lava Bricks
		{ atmosphereColor = hex("#B7A8FF"), atmosphereDensity = 0.26, tint = hex("#EDE6FF"), outdoorAmbient = hex("#A9A3E0") }, -- 6 Space Baseplate (daytime: ClockTime 20 not used, see verification)
		{ atmosphereColor = hex("#F3E6B8"), atmosphereDensity = 0.27, tint = hex("#FFF4DA"), outdoorAmbient = hex("#B9AE96") }, -- 7 Dino Studs (M75-WORLD: a warm dry valley, daytime; PROVISIONAL with the theme)
	},

	-- Phone fallback (style guide): fewer effects, the same colour. Atmosphere, ColorCorrection and the zone tweens stay.
	phone = { depthOfFieldEnabled = false, bloomIntensity = 0.1, sunRaysEnabled = false },
}

local SETS = {
	classic = CLASSIC,

	-- M6-LT-1 (verification/m6-lt1-lighting.md): written, never applied to the place.
	lt1 = with(CLASSIC, {
		setName = "lt1",
		base = { colorShiftTop = hex("#FFF8EC") },
		atmosphere = { haze = 0.7 },
		sunRays = { enabled = true, intensity = 0.1, spread = 0.8 },
	}),

	-- REL-LIGHT-1 (TEAM CALL, values): the manager asked for "some changes" to the lighting, to judge by eye.
	warm = with(CLASSIC, {
		setName = "warm",
		base = {
			-- The sun comes down to about 49 degrees (82 in classic) and stands behind a player walking into the lane
			-- (measured: GetSunDirection = (-0.20, 0.76, -0.62)). The lane runs along +Z, so shadows fall down the lane,
			-- parallel to the long zone walls: bosses and players get a readable shadow, the walls shade only about
			-- 8 studs of the lane's width, and boss fronts facing the player are lit. Latitude does the lowering, not the
			-- clock, because the clock swings the sun across the lane (the M3-20 wall-shadow problem).
			clockTime = 13.0,
			geographicLatitude = -15,
			brightness = 2.6, -- the lower sun lights flat ground less (sin 49 vs sin 82); this brings the grass back
			ambient = hex("#8590B0"), -- a little darker and bluer: shade reads blue, not grey, and gives more depth
			outdoorAmbient = hex("#9AAAD2"),
			colorShiftTop = hex("#FFF3E0"), -- a warm sun; #FFE8B8 yellowed the grass in M3-20b, this is under half of that
			colorShiftBottom = hex("#BCCBF0"), -- a cooler fill under the studs: warm light, cool shade
		},
		-- Less white wash in the distance (screenshots of 2026-12-01): lower density and haze, the same blue.
		atmosphere = { density = 0.18, haze = 0.3 },
		colorCorrection = { contrast = 0.18, saturation = 0.28, tintColor = hex("#FFF7EA") },
		zones = {
			{ atmosphereDensity = 0.18, tint = hex("#FFF7EA"), outdoorAmbient = hex("#9AAAD2") }, -- 1 = the base
			{ atmosphereDensity = 0.22 }, -- 2 to 6: the same 0.04 less wash; colours kept
			{ atmosphereDensity = 0.16 },
			{ atmosphereDensity = 0.24 },
			{ atmosphereDensity = 0.26 },
			{ atmosphereDensity = 0.22 },
			{ atmosphereDensity = 0.23 }, -- 7 Dino Studs
		},
	}),
}

-- THE SWITCH (REL-LIGHT-1): "warm" = the variant, "classic" = the look before 2026-12-01.
local ACTIVE = "classic"

return SETS[ACTIVE]
