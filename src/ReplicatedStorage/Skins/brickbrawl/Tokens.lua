--!strict
-- brickbrawl / Tokens: every colour, the font, corner radius, outline, lip and shadow sizes. Source: style-guide.md and the UI kit's foundations board
-- Filled at M1-02 (gui-designer) from style-guide.md sections 3 and 6, in the key shape of m1-contract.md section F.
-- Colours are hex in this file only (the skin rule); read them as Skin.Tokens.colors.<job>.
local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local colors = {
	-- UI (style guide 3, "UI")
	panelGrey = hex("#B4BBC6"), -- panel bodies
	plateBlue = hex("#1F6FD6"), -- header bars, titles, progress bars
	hussRed = hex("#E02A2A"), -- the punch: Huss button, Power plate, pips, hearts
	cashGreen = hex("#2FB341"), -- earned cash, ordinary yes
	shopGold = hex("#FFC21A"), -- Robux
	alarmOrange = hex("#FF6A00"), -- warning, can't be undone, hazards
	flashYellow = hex("#FFF36B"), -- hit feedback only
	white = hex("#FFFFFF"), -- text, wells, secondary buttons
	ink = hex("#101820"), -- outlines, hard shadows, dark text
	disabledGrey = hex("#8A919C"), -- a button that can't be used now
	disabledText = hex("#D5D9DF"), -- text on disabledGrey
	pipEmpty = hex("#3A4250"), -- empty combo pip, lost heart (style guide 6, pips and fight overlay)
	petCard = hex("#D8E9FF"), -- the smooth ground behind a pet portrait (Pets screen; m3-pets-look.md section 5, TEAM CALL M3-F9-1b)

	-- World: shared (style guide 3)
	laneGrey = hex("#9AA3B2"),
	kerbWhite = hex("#F2F4F7"),
	arrowYellow = hex("#FFD84A"),
	padStone = hex("#C9CED8"),
	dirt = hex("#7A4B33"),
	bagRed = hex("#E02A2A"), -- same as Huss red
	fencePost = hex("#8B5A36"), -- M3 world look (m3-world-look.md 6.2): wood fence posts
	fenceRail = hex("#DDA75E"), -- and rails

	rarity = { starter = hex("#7E8794"), special = hex("#12B5A0") }, -- M5-C-1 (D 3): the Starter chip, a grey below Common (tier[1]); M6-CT-1: the SPECIAL chip, "champion teal" (TEAM CALL M6-CA1-8, m6-creatures-a.md s11)
	-- Rarity tiers 1..6: Common, Uncommon, Rare, Epic, Legendary, Mythic
	tier = {
		hex("#A9B2BD"),
		hex("#5DBB2F"),
		hex("#2E8BFF"),
		hex("#9B4DFF"),
		hex("#FF9F1A"),
		hex("#FF3D7F"),
	},

	-- Fight difficulty (text colours only). Easy and Fair share a green; Brutal and Near impossible share a red.
	band = {
		easy = hex("#6BE04A"),
		fair = hex("#6BE04A"),
		hard = hex("#FFE14A"),
		veryHard = hex("#FF9A2E"),
		brutal = hex("#FF4B4B"),
		impossible = hex("#FF4B4B"),
	},

	-- World: zones (style guide 3, "World: zones"). Same six keys per zone; zones 5 and 6 carry one extra each.
	zone1 = { ground = hex("#A9D86B"), ground2 = hex("#8FD13B"), structure = hex("#B5563C"), foliage = hex("#3F8A3F"), dark = hex("#5C6BA8"), accent = hex("#FF7FB6"), floorA = hex("#6CCB3F"), floorB = hex("#4FAA2C"), wallA = hex("#B5563C"), wallB = hex("#D47A55"), wallTrim = hex("#8E3F2B"), capA = hex("#6CCB3F"), capB = hex("#4FAA2C") },
	zone2 = { ground = hex("#F0DFA0"), ground2 = hex("#D9B36A"), structure = hex("#C8643C"), foliage = hex("#4FA36A"), dark = hex("#9C7A4D"), accent = hex("#2FC4B8"), floorA = hex("#E8C47E"), floorB = hex("#D2A862"), wallA = hex("#C8643C"), wallB = hex("#E0845A"), wallTrim = hex("#9C4A2B"), capA = hex("#E8C47E"), capB = hex("#D2A862") },
	zone3 = { ground = hex("#F3E7B6"), ground2 = hex("#57BDE6"), structure = hex("#8A5A3C"), foliage = hex("#3E9A4A"), dark = hex("#2E7FC2"), accent = hex("#C8443A"), floorA = hex("#F6E8BC"), floorB = hex("#E0C684"), wallA = hex("#8A5A3C"), wallB = hex("#A87452"), wallTrim = hex("#6B4430"), capA = hex("#F6E8BC"), capB = hex("#E0C684") },
	zone4 = { ground = hex("#F1F6FB"), ground2 = hex("#9FD8F5"), structure = hex("#6F7FA3"), foliage = hex("#2F7F6E"), dark = hex("#5AA9E0"), accent = hex("#B58CFF"), floorA = hex("#F2F8FD"), floorB = hex("#C5DDF1"), wallA = hex("#6F7FA3"), wallB = hex("#8C9BC0"), wallTrim = hex("#56658A"), capA = hex("#F2F8FD"), capB = hex("#C5DDF1") },
	zone5 = { ground = hex("#8C7B80"), ground2 = hex("#5E5560"), structure = hex("#A2402E"), foliage = hex("#D9CFC2"), dark = hex("#3E3842"), accent = hex("#FF8A1F"), accentCore = hex("#FFC83D"), floorA = hex("#9A8586"), floorB = hex("#7F6E72"), wallA = hex("#3E3842"), wallB = hex("#5A5160"), wallTrim = hex("#2B262F"), capA = hex("#9A8586"), capB = hex("#7F6E72") }, -- accent is Neon lava
	zone6 = { ground = hex("#5566C4"), ground2 = hex("#7A63D6"), structure = hex("#B9C0D4"), foliage = hex("#F3F5FA"), dark = hex("#2C3A78"), accent = hex("#FFE36E"), accentCyan = hex("#4FE3E0"), floorA = hex("#5D6ED4"), floorB = hex("#4757BA"), wallA = hex("#2C3A78"), wallB = hex("#3F509A"), wallTrim = hex("#212C5C"), capA = hex("#B9C0D4"), capB = hex("#9FA8C0") }, -- accent is a Neon star
	-- M7.5 (M75-WORLD, 2026-12-02): zone 7 Dino Studs, theme A (requirements/m7-zone7-themes.md; PROVISIONAL: the theme is the manager's pick). Dry moss and fern grounds, bone structure, tar walls and pools, amber (Neon accent only).
	zone7 = { ground = hex("#CDBF7E"), ground2 = hex("#93AE5A"), structure = hex("#EFE6CF"), foliage = hex("#3E7D3A"), dark = hex("#4A3A3E"), accent = hex("#F2A93A"), floorA = hex("#CDBF7E"), floorB = hex("#93AE5A"), wallA = hex("#4A3A3E"), wallB = hex("#5E4D52"), wallTrim = hex("#332A2E"), capA = hex("#EFE6CF"), capB = hex("#D8CEB4") }, -- accent is Neon amber
}

return {
	colors = colors,

	-- One family (style guide 6, "Type"). The weight name is verified in M1-15; Kit.Font reads these two.
	font = { family = "Montserrat", weight = "Heavy" }, -- Montserrat Black: titles, labels, buttons, numbers
	-- TEAM CALL (M1-02): body text is Bold per the type table; contract F lists only `font`, so the body face is a sibling key.
	fontBody = { family = "Montserrat", weight = "Bold" },

	-- Type scale in design px (874 x 402 frame; desktop is the same scale through UIScale, "about 1.6x" is the 1080p result of it)
	type = { title = 22, huss = 20, button = 18, name = 16, small = 14, body = 14 },

	-- Style guide 6 and 6 "Scaling". Design px in the 874 x 402 frame.
	ui = {
		outlinePx = 3, -- panel and button outline
		radiusPx = 4, -- nothing in the UI is a pill
		lipPx = 5, -- the darker edge under a pressable thing
		shadowPx = 5, -- hard shadow offset, down
		shadowAlpha = 0.35, -- ink at 35%
		panelPad = 10,
		gap = 8,
		header = 44,
		buttonH = 48,
		touchMin = 44,
		designW = 874,
		designH = 402,
		mouseScale = 0.75, -- UIScale factor on mouse-and-keyboard
		studTilePx = 16,
		studTileMin = 14, -- UI look pass (2026-11-28): was 12; a 12 px tile draws the dark L as a half-pixel line
		studTileMax = 32,
		hussButtonPx = 120,
		hussButtonMinPx = 96,
		ringStartScale = 1.6,
		ringThickPx = 6,
		bandInner = 1.0,
		bandOuter = 1.15,
		bandThickPx = 10,
		-- TEAM CALL (gui-designer, M1-02): the scale at which the white ring's outer edge meets the hit band's centre.
		-- The kit draws the band at 1.0 to 1.15 and says nothing else, so its centre, (1.0 + 1.15) / 2.
		ringLandScale = 1.075,
		pipPx = 18,
		pipGap = 4,

		-- Sizes the style guide gives that M1-08 would otherwise have to hard-code
		wellOutlinePx = 2, -- wells, tier chip, bought tag
		hussOutlinePx = 4, -- the Huss button's outline
		hussLipPx = 6, -- the Huss button's lip
		ringLineOutlinePx = 2, -- ink line each side of the white ring
		pipOutlinePx = 2,
		pipPopScale = 1.25, -- a pip's pop; the third is pipBigPopScale
		pipBigPopScale = 1.4,
		-- M2-08: PERFECT floats above the Huss button; an untimed single is the small pop (manager P3)
		perfectRisePx = 44, -- how far PERFECT rises, design px
		spentFill = 0.6, -- the button's fill x this while the ring is spent
		spentTextAlpha = 0.35, -- its label's transparency then
		perfectDriftPx = 36, -- and how far it drifts right while rising
		perfectFloatS = 0.85, -- how long it floats, seconds
		perfectFadeFrom = 0.55, -- the fade starts at this share of the float
		perfectPopScale = 1.35, -- its pop on appearing
		onePopScale = 1.08, -- the button's squash on a single huss (M3-05; was untimedPopScale)
		oneStarScale = 0.75, -- the star behind it (three reach 1.15)
		twoPopScale = 1.14, -- the two-huss pop: the button's squash at each of the two beats
		twoStarScale = 0.95, -- and the star behind it
		-- M3-05: the hold bar beside the Huss button (Ui/HussBar). Design px. Length never under 180 (the perfect band stays 9 px at the floor).
		barLengthPx = 184, barWidthPx = 24, barGapPx = 14,
		barNearShade = 0.65, -- the near-miss zone: flash yellow x this
		barMarkS = 0.3, -- the release mark stays this long, then the fill drops back over barDropS
		barDropS = 0.15,
		holdGlyphPx = 30, -- the press-and-hold glyph on the button's face
		holdGlyphPulseS = 0.8, -- one breath of its pulse
		counterH = 32, -- counter plates
		counterIconPx = 36,
		counterIconOverlapPx = 8,
		healthBarH = 14,
		tierChipH = 22,
		textOutlinePx = 2, -- phone; textOutlineDesktopPx on desktop
		textOutlineDesktopPx = 3,
		textShadowPx = 2, -- hard ink shadow under outlined text
		lipFactor = 0.72, -- lip = fill x 0.72
		topLineLighten = 0.25, -- the 2 px line of lightened fill along a button's top
		hoverLighten = 0.08,
		pressedFill = 0.9, -- fill x 0.9
		pressedDropPx = 4,
		dimAlpha = 0.45, -- the ink dim behind an open panel
		glyphPx = 28, -- icon inside a button
		cardIconPx = 64, -- icon on a shop card

		-- M3-30 (gui-designer): the kit layer's sizes. Starting values, structure not look (the stub copies them).
		tagH = 26, -- the BOUGHT tag (a tier chip is tierChipH, 22)
		chipPadX = 8, -- left and right padding inside a chip or tag
		glyphPlatePx = 32, -- the ink plate that carries a key or button letter
		padRingPx = 4, -- REL-CONSOLE (2026-12-01): the gamepad selection ring (arrowYellow between two ink lines; Kit.selectionImage), screen px
		studTileTransparency = 0, -- the UI tile as drawn: dark L 30% (style guide 2)
		studTileQuietTransparency = 0, -- the quiet tile: one layer as drawn (dark L 33%, the level of the approved M1 proof); was 0.33 (20%: invisible)
		-- UI look pass (2026-11-28, TEAM CALL LP-1): stacked copies of the tile per surface. 2 = dark L 55% / light line 34% on every
		-- plate, button, header, counter, card, chip and timer; quiet = 1 (33%) only under ink body text on white wells.
		-- M5 P4 (the manager, 2026-11-28: "stud textures in UI seem to overlap especially where there is the text"): ONE grid per
		-- surface, aligned to that surface (TEAM CALL M5-P4-1); the stacked copies are gone. Text sits in clean text wells (Kit.textWell).
		studTileLayers = 1,
		studTileQuietLayers = 1,
		insetPx = 2, -- a text well's 1 px inner edge sits this far inside its outline
		insetShade = 0.82, -- the inner edge's colour: the well's fill x this
		headingOutlinePx = 3, -- the strong stroke on a heading that sits on studs (header titles)
		sectionH = 28, -- a section header strip in a list (the Upgrades screen)
		measureSlack = 0.06, -- Kit.measure narrows the wrap width by this so engine wrapping never runs a line past the box
		modalMarginPx = 6, -- design px kept between a modal and the safe area's top and bottom (6: the Pets list sizes itself to the same room)
		safeGapPx = 10, -- screen px kept between Roblox's top bar and the HUD
		jumpPx = 80, -- Roblox's jump button on a phone, screen px (the kit draws it 80 across)
		jumpMarginPx = 22, -- its distance from the right and bottom edges
		jumpGapPx = 12, -- the clear gap kept left of it
		thumbZonePx = 150, -- the movement thumbstick's zone, bottom left, screen px square (starting value, checked on a phone)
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

	-- The stud tile (style guide 2). Ids are 0 until uploaded (M1-12, section 13); the Kit draws a plain fill while uiTileId is 0.
	stud = {
		uiTileId = 70915382854444,
		worldColorMapId = 106741057264448,
		worldNormalMapId = 106077758301166,
		worldNormalMapFlippedId = 95643445290942, -- green inverted; the proof picks one (M1-12)
		worldRoughMapId = 106124900748892,
		worldColorBakedMapId = 134322499090979, -- M2-04 (decal 95970853589864, uploaded 2026-11-25): stud shading baked into the colour map; 0 until uploaded (assets-src/stud/stud-color-baked-256.png), SetupStud then uses it
		studsPerTile = 4,
		variantName = "Stud",
		normalFlip = true, -- the manager chose B (flipped) for walls and ground, 2026-11-25
	},
}
