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
	creatureFx = { z6_t6 = { main = grey, accent = light }, sp_champ = { main = grey, accent = light } },
	titan = { main = grey, accent = light, tint = grey },
	dust = grey,
	cash = grey,
	enrage = { main = grey, accent = light },
	feel = { hit = grey, warn = grey, perfect = light, ink = grey, white = light, damage = light, shard = grey, dust = grey, coin = grey, pet = light },
}
