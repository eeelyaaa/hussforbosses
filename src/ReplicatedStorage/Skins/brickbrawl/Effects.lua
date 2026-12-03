--!strict
-- brickbrawl / Effects: effect shapes, textures and colours (style guide section 7; requirements/m3-boss-motion-and-auras.md section 7).
-- Contract F: `stars` and `cubeBurst` are declared (filled by their owners). M3-F4-1 (animator-vfx) adds the boss aura and
-- attack-effect rows below. Same key shape as the stub's Effects (studio/CheckSkin.lua fails on any difference).
-- Colours come from Tokens, never a literal here; textures are asset strings ("" = ParticleEmitter draws no texture,
-- the empty-texture test HFB_FxTexture decides whether a white square must be uploaded: team/manager-todo.md).
local Tokens = require(script.Parent.Tokens)
local C = Tokens.colors
local WHITE = C.white

local tierFx = {}
for t = 1, 6 do
	local main = C.tier[t]
	tierFx[t] = { main = main, accent = main:Lerp(WHITE, if t == 6 then 0.65 else 0.45) }
end
-- M5-B-2: the Starter (z1_t0, tier 0) has no aura or attack burst of its own; a row so a caller that indexes tierFx by tier (Feel's damage numbers and confetti,
-- BossFx's strike cubes) never meets nil: the Starter chip's grey (Tokens rarity.starter).
tierFx[0] = { main = C.rarity.starter, accent = C.rarity.starter:Lerp(WHITE, 0.45) }

return {
	stars = {},
	cubeBurst = {},
	-- hard-edged white square and 8-point star textures; "" until the manager OKs the upload (requirement section 6)
	square = "",
	star = "",
	-- per rarity tier: main is the tier colour, accent a lighter one (tier 6 near white-pink)
	tierFx = tierFx,
	-- per creature override (the Star Golem's gold aura)
	creatureFx = {
		z6_t6 = { main = C.shopGold, accent = C.flashYellow },
		-- M6-G1 (MO-1's patch): the day-7 special's aura, champion teal with the huss red accent (not the Epic tier colour)
		sp_champ = { main = C.rarity.special, accent = C.hussRed },
		-- M75-LOOK F10: the red panda special gets the same special aura as the champion (not its tier colour)
		sp_scrap = { main = C.rarity.special, accent = C.hussRed },
		-- M6-CR-S2 (m6-creatures-b.md): batch B's own effect colours. `puff` = the cubes BossFx bursts at the striking part on a signature's impact (its colours,
		-- in turn); `aurora` = Aurora Owl's wing-tip colour step (green, pink, violet: the zone 4 aurora hexes of the sheet, s10; Tokens has no aurora row). A row
		-- with an aura keeps the tier's colours in main / accent (BossFx reads them for the aura). Exact sheet hexes are written here, in the skin.
		z3_t5 = { main = tierFx[5].main, accent = tierFx[5].accent, puff = { Color3.fromHex("#F2F5F8"), Color3.fromHex("#B8BEC8") }, puffN = 8 }, -- cannon smoke
		z4_t3 = { main = tierFx[3].main, accent = tierFx[3].accent, puff = { C.zone4.ground, C.zone4.ground2 }, puffN = 6 }, -- the fox's snow (snow, ice)
		z4_t5 = { main = tierFx[5].main, accent = tierFx[5].accent, puff = { C.zone4.ground2, C.zone4.dark }, puffN = 4 }, -- the mammoth's ice cubes
		z4_t6 = {
			main = tierFx[6].main, accent = tierFx[6].accent, puff = { C.zone4.ground, C.zone4.ground2 }, puffN = 8, -- the owl's gust of snow
			aurora = { Color3.fromHex("#2EE88A"), Color3.fromHex("#FF4FC8"), C.zone4.accent }, -- green, pink, violet (#B58CFF, the zone accent)
		},
		-- M6-CR-S3 (m6-creatures-c.md): batch C's effect colours, the sheet's hexes. `fuse` = Cinder Newt's ember row { lit, dim } (BossFx steps its five untextured
		-- pieces, Config.BossFx.FUSE_RUN); `snort` / `smoke` = a loop puff from the head (the boar's snort from the snout, the gorilla's crest smoke: Config.BossFx.LOOP_PUFF);
		-- `erupt` = the gorilla's crater eruption (Config.BossFx.ERUPT). `puff` as batch B's (the signature's impact).
		z5_t1 = { puff = { Color3.fromHex("#FFC21A"), Color3.fromHex("#FF8A1F") }, puffN = 6, fuse = { Color3.fromHex("#FFC21A"), Color3.fromHex("#8A2E1A") } },
		z5_t3 = { snort = { Color3.fromHex("#8C7B80"), Color3.fromHex("#B8AEB2") }, snortN = 3 },
		z5_t4 = {
			puff = { Color3.fromHex("#FF8A1F"), Color3.fromHex("#8C7B80") }, puffN = 10, -- the slam: 6 lava and 4 ash cubes on the pad
			smoke = { Color3.fromHex("#8C7B80"), Color3.fromHex("#9C8C91") }, smokeN = 1, -- one ash cube from the crater every 2 s
			erupt = { Color3.fromHex("#FFC21A"), Color3.fromHex("#FF8A1F") }, eruptN = 4, -- the crater erupts: 4 ember cubes up
		},
		z6_t3 = { puff = { Color3.fromHex("#FFE36E"), Color3.fromHex("#F3F5FA") }, puffN = 4 }, -- the pounce's star cubes
		-- M75-MOVES (zone 7, the creatures' sheet hexes): `puff` = the cubes BossFx bursts at the striking part on a signature's impact (in turn). Nip Raptor: mustard and belly bone
		-- (the snap); Munch Fern: trap berry and fern green (leaf bits at the CHOMP); Bonk Dome: star yellow and white (the STARS it sees after its own headbutt); Swoop Ptero: sky
		-- blue and membrane (the dive's feathers); Club Tail: charcoal and dry moss (the club's thump); Sail Back: sail amber and orange (sparks); Triple Horn: rose and bone (the ram);
		-- Spike Stego: forest green and amber (the whip); Tower Neck: teal and dry moss (the hammer's dust); Rumble Rex: burnt orange and glove red (the headbutt's bricks).
		z7_t1 = { puff = { Color3.fromHex("#E0AE3E"), Color3.fromHex("#EFE6CF") }, puffN = 4 },
		z7_t1b = { puff = { Color3.fromHex("#C23B5A"), Color3.fromHex("#3E8E4A") }, puffN = 6 },
		z7_t2 = { puff = { Color3.fromHex("#F1D417"), Color3.fromHex("#F2F5F8") }, puffN = 5 },
		z7_t2b = { puff = { Color3.fromHex("#5E9AD6"), Color3.fromHex("#CFE6F5") }, puffN = 4 },
		z7_t3 = { puff = { Color3.fromHex("#5A4A4E"), Color3.fromHex("#CDBF7E") }, puffN = 6 },
		z7_t3b = { puff = { Color3.fromHex("#F2A93A"), Color3.fromHex("#E8833A") }, puffN = 6 },
		z7_t4 = { puff = { Color3.fromHex("#C46F8F"), Color3.fromHex("#EFE6CF") }, puffN = 6 },
		z7_t4b = { puff = { Color3.fromHex("#3F7F4E"), Color3.fromHex("#F7B548") }, puffN = 6 },
		z7_t5 = { puff = { Color3.fromHex("#2E8C8A"), Color3.fromHex("#CDBF7E") }, puffN = 8 },
		z7_t6 = { puff = { Color3.fromHex("#D2692E"), Color3.fromHex("#E02A2A") }, puffN = 8 },
		-- M7 (W3, m7-giant-look.md): the giant's lit eyes #FFF0A6. `eye` = the colour of its UNTEXTURED Body_Neon (studio/SetupBosses), which Controllers/Giant takes
		-- dark (Effects.feel.ink) and lights again. No main / accent: no tier aura (BossFx falls back to the tier's colours and the giant has none drawn).
		sp_giant = { eye = Color3.fromHex("#FFF0A6") },
	},
	-- M4-F10-3 the Titan: gold-white (own colours, not a tier colour); tint is what the model's parts move toward
	titan = { main = C.arrowYellow, accent = C.white, tint = C.arrowYellow },
	dust = C.padStone:Lerp(C.ink, 0.35),
	cash = C.cashGreen,
	enrage = { main = C.alarmOrange, accent = C.alarmOrange:Lerp(WHITE, 0.6) },
	-- 2026-12-01 boss outline experiment: the Highlight on a boss model (Controllers/BossVisuals.outline): pure black line, no fill
	bossOutline = { color = Color3.fromHex("#000000"), outlineAlpha = 0, fillAlpha = 1 },
	-- M3 Feel layer (animator-vfx, requirements/m3-feel.md): screen-edge colours, number pops, shards, confetti.
	feel = {
		hit = C.hussRed, -- the player is hit: the red edge pulse, the last-heart heartbeat
		warn = C.alarmOrange, -- a boss wind-up: the edge warning
		perfect = C.flashYellow, -- the hold bar's outline flash on a three, a perfect damage number
		ink = C.ink, -- number outlines
		white = WHITE,
		damage = WHITE, -- an ordinary damage number
		shard = C.hussRed, -- the broken heart's shards
		dust = C.padStone:Lerp(C.ink, 0.35), -- bag hit and thud dust
		coin = C.cashGreen, -- place / collect / upgrade confetti
		pet = C.petCard,
	},
}
