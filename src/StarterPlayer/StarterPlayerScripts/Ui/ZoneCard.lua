--!strict
-- Ui/ZoneCard: the zone entry pop-up (G5): the first-time card (4 s: NEW ZONE! ribbon, name, "Bosses from", your Power in
-- the difficulty colour, the hazard, six odds chips, visitors share, RARE RUSH / TITAN chips) and the repeat banner (2 s).
-- STUB by M5-C-1 (m5-contract.md section 7); filled by M5-ZC-1 (W2). It shows Zones.Entered (server-decided: first vs
-- repeat and the live odds; nothing c2s) in the event banner's slot (Hud.eventSlot), a zone card first and the event
-- banner's queue waiting for it (ZC-1 owns Ui/EventBanner in W2). Timings: Config.Zones.M5.CARD_*.
--   ZoneCard.start(ctx)   ZoneCard.show(entered)  (entered = the Zones.Entered payload)   ZoneCard.busy() -> boolean
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ZoneCard = {}
ZoneCard.AUTO_START = false
ZoneCard.STUB = true

function ZoneCard.show(_entered: any) end
function ZoneCard.busy(): boolean
	return false
end
function ZoneCard.start(_ctx: any)
	local Net = require(ReplicatedStorage.Shared.Net)
	Net.get("Zones", "Entered").OnClientEvent:Connect(function(e)
		if typeof(e) == "table" then
			ZoneCard.show(e)
		end
	end)
end

return ZoneCard
