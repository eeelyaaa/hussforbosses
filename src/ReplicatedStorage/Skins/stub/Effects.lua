--!strict
-- stub / Effects: same keys as brickbrawl's, greys and empty textures (the skin-check fixture; grey literals are allowed in Skins/).
local grey = Color3.fromRGB(128, 128, 128)
local light = Color3.fromRGB(200, 200, 200)
local tierFx = {}
for t = 0, 6 do
	tierFx[t] = { main = grey, accent = light }
end
return {
	stars = {},
	cubeBurst = {},
	square = "",
	star = "",
	tierFx = tierFx,
	creatureFx = {
		z6_t6 = { main = grey, accent = light }, sp_champ = { main = grey, accent = light }, sp_scrap = { main = grey, accent = light },
		-- M6-CR-S2: batch B's rows, same keys as brickbrawl's
		z3_t5 = { main = grey, accent = light, puff = { light, grey }, puffN = 8 },
		z4_t3 = { main = grey, accent = light, puff = { light, grey }, puffN = 6 },
		z4_t5 = { main = grey, accent = light, puff = { light, grey }, puffN = 4 },
		z4_t6 = { main = grey, accent = light, puff = { light, grey }, puffN = 8, aurora = { light, grey, light } },
		-- M6-CR-S3: batch C's rows, same keys as brickbrawl's
		z5_t1 = { puff = { light, grey }, puffN = 6, fuse = { light, grey } },
		z5_t3 = { snort = { light, grey }, snortN = 3 },
		z5_t4 = { puff = { light, grey }, puffN = 10, smoke = { light, grey }, smokeN = 1, erupt = { light, grey }, eruptN = 4 },
		z6_t3 = { puff = { light, grey }, puffN = 4 },
		-- M75-MOVES: zone 7's ten, same keys as brickbrawl's
		z7_t1 = { puff = { light, grey }, puffN = 4 }, z7_t1b = { puff = { light, grey }, puffN = 6 }, z7_t2 = { puff = { light, grey }, puffN = 5 },
		z7_t2b = { puff = { light, grey }, puffN = 4 }, z7_t3 = { puff = { light, grey }, puffN = 6 }, z7_t3b = { puff = { light, grey }, puffN = 6 },
		z7_t4 = { puff = { light, grey }, puffN = 6 }, z7_t4b = { puff = { light, grey }, puffN = 6 }, z7_t5 = { puff = { light, grey }, puffN = 8 },
		z7_t6 = { puff = { light, grey }, puffN = 8 },
		-- M7 (W3): same keys as brickbrawl's
		sp_giant = { eye = light },
	},
	bossOutline = { color = grey, outlineAlpha = 0, fillAlpha = 1 },
	titan = { main = grey, accent = light, tint = grey },
	dust = grey,
	cash = grey,
	enrage = { main = grey, accent = light },
	feel = { hit = grey, warn = grey, perfect = light, ink = grey, white = light, damage = light, shard = grey, dust = grey, coin = grey, pet = light },
}
