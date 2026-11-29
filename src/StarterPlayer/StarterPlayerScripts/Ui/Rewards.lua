--!strict
-- Ui/Rewards: the Rewards screen (G10-G12): the 7-day strip (today raised with CLAIM, future cards at today's values, day 7
-- large with the boss portrait, the countdown in local time), the group card (emblem, JOIN / CLAIM / TRY AGAIN) and the
-- invite card (counts, neutral after-prompt text). STUB by M5-C-1 (m5-contract.md section 7); filled by M5-RU-1 (W2).
-- The HUD slot: 'rewards' takes the BAG tile's place (D 10; RU-1 owns Ui/Hud in W2: Hud.SLOTS.rewards, its tile, icon
-- Skin.Icons.rewards). This module registers on it with Hud.onOpen('rewards', open), so the tile works the moment it
-- exists. The client calls Roblox's own prompts (GroupService:PromptJoinAsync, SocialService:CanSendGameInviteAsync /
-- PromptGameInvite, all in pcall) and reports them with Rewards.GroupPromptReport / InviteReport; it never grants.
--   Rewards.start(ctx)  Rewards.open()  Rewards.close()  Rewards.isOpen() -> boolean
local Rewards = {}
Rewards.AUTO_START = false
Rewards.STUB = true

local openNow = false
function Rewards.open()
	openNow = false -- the stub has no screen
end
function Rewards.close()
	openNow = false
end
function Rewards.isOpen(): boolean
	return openNow
end
function Rewards.start(ctx: any)
	local Hud = ctx and ctx.Hud
	if Hud and type(rawget(Hud, "onOpen")) == "function" then
		Hud.onOpen("rewards", Rewards.open)
	end
end

return Rewards
