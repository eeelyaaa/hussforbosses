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
-- The daily reward slot comes later (G10); it gets its own rule here.
local Alerts = {}

Alerts.RULES = {
	upgrades = { condition = "upgradeAffordable", clearOnOpen = false },
	rebirth = { condition = "rebirthReady", clearOnOpen = false },
	shop = { condition = "shopUnseen", clearOnOpen = true },
	pets = { condition = "petUnviewed", clearOnOpen = true },
	settings = { condition = nil, clearOnOpen = false },
}

-- What makes the shop's condition true (each one is a reason; any one is enough).
Alerts.SHOP = {
	starterPackUnseen = true, -- the Starter Pack is neither owned nor given: true until the shop is opened in this session
}

-- Pets the player already owns when the session's first Pets.State arrives count as viewed (true), so the badge is for pets that
-- arrive during play. false: every owned pet is unviewed at each join until the Pets screen is opened. (Viewed is not saved yet:
-- a pet bought and never opened before leaving is not flagged on the next join.)
Alerts.PETS_OWNED_AT_JOIN_ARE_VIEWED = true

return Alerts
