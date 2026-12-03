--!strict
-- stub / Tokens: brickbrawl's key shape, all greys. Sizes are structure, so they match brickbrawl's.
local function g(v: number): Color3
	return Color3.new(v, v, v)
end
local function zone(extra: string?): { [string]: Color3 }
	local z = { ground = g(0.6), ground2 = g(0.55), structure = g(0.45), foliage = g(0.4), dark = g(0.3), accent = g(0.7),
		floorA = g(0.62), floorB = g(0.5), wallA = g(0.42), wallB = g(0.52), wallTrim = g(0.32), capA = g(0.62), capB = g(0.5) } -- M3 world look keys (same as brickbrawl)
	if extra then
		z[extra] = g(0.75)
	end
	return z
end

return {
	colors = {
		panelGrey = g(0.7), plateBlue = g(0.4), hussRed = g(0.35), cashGreen = g(0.5), shopGold = g(0.8),
		alarmOrange = g(0.45), flashYellow = g(0.9), white = g(1), ink = g(0.08),
		disabledGrey = g(0.55), disabledText = g(0.85), pipEmpty = g(0.25), petCard = g(0.92),
		laneGrey = g(0.6), kerbWhite = g(0.95), arrowYellow = g(0.85), padStone = g(0.78), dirt = g(0.3), bagRed = g(0.35), fencePost = g(0.36), fenceRail = g(0.66),
		tier = { g(0.6), g(0.55), g(0.5), g(0.45), g(0.4), g(0.35) },
		rarity = { starter = g(0.65), special = g(0.72) }, -- M5-C-1 (brickbrawl's key shape); M6-CT-1 special
		band = { easy = g(0.8), fair = g(0.8), hard = g(0.7), veryHard = g(0.6), brutal = g(0.5), impossible = g(0.5) },
		zone1 = zone(), zone2 = zone(), zone3 = zone(), zone4 = zone(), zone5 = zone("accentCore"), zone6 = zone("accentCyan"), zone7 = zone(),
	},
	font = { family = "Montserrat", weight = "Heavy" },
	fontBody = { family = "Montserrat", weight = "Bold" },
	type = { title = 22, huss = 20, button = 18, name = 16, small = 14, body = 14 },
	ui = {
		outlinePx = 3, radiusPx = 4, lipPx = 5, shadowPx = 5, shadowAlpha = 0.35, panelPad = 10, gap = 8, header = 44,
		buttonH = 48, touchMin = 44, designW = 874, designH = 402, mouseScale = 0.75, studTilePx = 16, studTileMin = 14,
		studTileMax = 32, hussButtonPx = 120, hussButtonMinPx = 96, ringStartScale = 1.6, ringThickPx = 6, bandInner = 1.0,
		bandOuter = 1.15, bandThickPx = 10, ringLandScale = 1.075, pipPx = 18, pipGap = 4,
		wellOutlinePx = 2, hussOutlinePx = 4, hussLipPx = 6, ringLineOutlinePx = 2, pipOutlinePx = 2, pipPopScale = 1.25,
		pipBigPopScale = 1.4, perfectRisePx = 44, spentFill = 0.6, spentTextAlpha = 0.35, perfectDriftPx = 36, perfectFloatS = 0.85, perfectFadeFrom = 0.55, perfectPopScale = 1.35,
		onePopScale = 1.08, oneStarScale = 0.75, twoPopScale = 1.14, twoStarScale = 0.95, barLengthPx = 184, barWidthPx = 24, barGapPx = 14,
		barNearShade = 0.65, barMarkS = 0.3, barDropS = 0.15, holdGlyphPx = 30, holdGlyphPulseS = 0.8, counterH = 32, counterIconPx = 36, counterIconOverlapPx = 8, healthBarH = 14, tierChipH = 22,
		textOutlinePx = 2, textOutlineDesktopPx = 3, textShadowPx = 2, lipFactor = 0.72, topLineLighten = 0.25,
		hoverLighten = 0.08, pressedFill = 0.9, pressedDropPx = 4, dimAlpha = 0.45, glyphPx = 28, cardIconPx = 64,
		tagH = 26, chipPadX = 8, glyphPlatePx = 32, padRingPx = 4, studTileTransparency = 0, studTileQuietTransparency = 0, studTileLayers = 1, studTileQuietLayers = 1, insetPx = 2, insetShade = 0.82, headingOutlinePx = 3, sectionH = 28, measureSlack = 0.06, modalMarginPx = 6, safeGapPx = 10,
		jumpPx = 80, jumpMarginPx = 22, jumpGapPx = 12, thumbZonePx = 150,
		-- M3-31 (gui-designer): the HUD slots and the components later screens use. Same keys in the stub.
		iconBtnPx = 52, -- HUD slot button face (a Kit.Button; its Hit area grows it to 44 on screen)
		iconBtnCellW = 84, -- a slot's cell: wide enough for the 14 px label UPGRADES
		iconBtnLabelH = 16, iconBtnIconPx = 40,
		hudSlotCols = 3, -- slots per row in the left stack
		rowH = 56, cardW = 132, cardH = 176, cardPortraitH = 96,
		progressH = 16, tabH = 40, badgeMinPx = 20, closePx = 36,
		eventBannerW = 340, eventBannerH = 40, -- the reserved top-centre slot (M4 event banner)
		toastW = 260,
	},
	stud = {
		uiTileId = 0, worldColorMapId = 0, worldColorBakedMapId = 0, worldNormalMapId = 0, worldNormalMapFlippedId = 0, worldRoughMapId = 0,
		studsPerTile = 4, variantName = "Stud", normalFlip = false,
	},
}
