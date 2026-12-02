--!strict
-- Config/Alerts: when a HUD slot shows its red "!" action badge (the manager's G9, 2026-11-28: "rebirth, shop, icons should all show
-- little exclamation mark if there is something that has need for action"). Ui/Alerts reads only this table, so a rule changes here,
-- never in UI code. Defaults by the gui-designer (M5); the game-designer's exact rules (team/requirements/m5-design.md section 6)
-- replace them here when written.
--
-- RULES[slot] = { condition = <a condition key>, clearOnOpen = <bool> }
--   condition    the badge shows while this condition is true (nil or absent: the slot never shows a badge)
--   clearOnOpen  true: opening the slot's screen hides the badge until the condition goes false and becomes true again
--                false: the badge shows for as long as the condition holds, opened or not
-- Condition keys (who sets them):
--   upgradeAffordable  any shown upgrade track's next level costs no more than the player's cash (Ui/Upgrades)
--   rebirthReady       Power has reached the next rebirth's requirement and rebirths are not used up (Ui/Rebirth)
--   shopUnseen         something in the shop is waiting: see SHOP below (Ui/Alerts, from Shop.State)
--   petUnviewed        a pet is owned that the player has not looked at in the Pets screen yet (Ui/Alerts, from Pets.State)
--   runSpeedAffordable the next Run Speed level is affordable and not maxed (Ui/Upgrades; REL-HUD-3)
--   rewardsReady       today's daily is unclaimed, or a playtime gift is ready (Ui/Alerts, from PlaytimeRewards.State), or (screen never opened this session) the group reward is unclaimed / an invite gift waits (Ui/Alerts, from Rewards.State)
local Alerts = {}

Alerts.RULES = {
	-- W5-FIX-A (friction #6, F7; m5-design section 6): opening Upgrades clears its "!" (the re-arm on a NEWLY affordable track or
	-- level is Ui/Alerts + Ui/Upgrades, the gui-designer's half)
	upgrades = { condition = "upgradeAffordable", clearOnOpen = true },
	rebirth = { condition = "rebirthReady", clearOnOpen = false },
	shop = { condition = "shopUnseen", clearOnOpen = true },
	pets = { condition = "petUnviewed", clearOnOpen = true },
	rewards = { condition = "rewardsReady", clearOnOpen = false },
	-- REL-HUD-3: the Run Speed shortcut chip: the badge shows while the next Run Speed level is affordable (Ui/Upgrades sets the condition)
	speed = { condition = "runSpeedAffordable", clearOnOpen = false },
	settings = { condition = nil, clearOnOpen = false },
}

-- What makes the shop's condition true (each one is a reason; any one is enough).
Alerts.SHOP = {
	-- W5-FIX-A (friction #6, F7; Q-M5-8's default "never to push an offer"): the unbought Starter Pack no longer lights the Shop "!"
	starterPackUnseen = false, -- (true: the Starter Pack, neither owned nor given, lit it until the shop was opened in a session)
}

-- Rewards (m5-design section 6): daily = the badge stays while today's card is unclaimed; groupUntilOpened = the unclaimed group reward lights it
-- until the screen is first opened; invite = an invitee's waiting gift does the same.
-- PTR-3: playtime = a playtime gift is unlocked and unclaimed (the server's PlaytimeRewards.State `claimable` > 0: flag on, tutorial done, a gift
-- reached and not taken). It never lights for a gift still counting down, stays lit while the screen is open (clearOnOpen is false for Rewards).
Alerts.REWARDS = { daily = true, groupUntilOpened = true, invite = true, playtime = true }

-- No badge shows during the tutorial (it points at things itself; m5-design section 6).
Alerts.QUIET_IN_TUTORIAL = true

-- Pets the player already owns when the session's first Pets.State arrives count as viewed (true), so the badge is for pets that
-- arrive during play. false: every owned pet is unviewed at each join until the Pets screen is opened. (Viewed is not saved yet:
-- a pet bought and never opened before leaving is not flagged on the next join.)
Alerts.PETS_OWNED_AT_JOIN_ARE_VIEWED = true

return Alerts
