--!strict
-- stub / Icons: the keys of brickbrawl's Icons.lua (53 of ui-kit board 04, plus the portraits), every id 0 (the Kit draws stand-ins).
local KEYS = [[power cash punchStrength punchSpeed spinTicket heart heartLost rebirthStar
hussGlove shop rebirth upgrade pickUp place grab sell swap run done settings music effects bagPanel luckySpin
firstArrow pointerArrow bossBeaten locked timer hazard
nearImpossible offlineEarnings deliveryCrate zone1 zone2 zone3 zone4 zone5 zone6 autoPunch perfectAutoPunch autoCollect power2x
cash2x fastCarry extraSpots starterPack cashPackSmall cashPackMedium cashPackLarge
cashPackHuge spin1 spin3 spin10
portraitZ1T1 portraitZ2T2 portraitZ3T3 portraitZ4T4 portraitZ5T5 portraitZ6T6 portraitZ1T0 portraitSpChamp portraitSpGiant
pet_power pet_cash pet_zoom pet_brawler pet_guard pet_focus pet_vault
pets focus vault mult event titan rareRush
crown chestClosed chestOpen rewards group invite counter bossBag]]

local icons = {}
for key in string.gmatch(KEYS, "%S+") do
	icons[key] = 0
end
icons.autoCollectSticker = false -- the flag that draws the "AUTO" sticker on a stand-in icon (brickbrawl sets it true)
return icons
