--!strict
-- Config.Base: the base plot, spots and cash pads (brief systems 7 and 8; m1-contract.md C, E; m2-contract.md C).
local Base = {}

Base.SPOTS_AT_START = 10
Base.REBIRTH_SPOTS = 5 -- +1 per rebirth, up to +5 (spots 11..15)
Base.EXTRA_SPOTS = { 16, 17 } -- the Extra Spots pass's two back corners
Base.EXTRA_PASS = "pass_extra_spots"
Base.MAX_SPOTS = 17
Base.PLACE_RANGE = 14 -- Place, Pick Up, Swap, Upgrade: within 14 studs of the spot
Base.PLACE_HEIGHT = 10 -- and at most this far above or below it
Base.COLLECT_RANGE = 4 -- the owner's character within 4 studs of the cash pad collects it
-- TEAM CALL REL75-OFF-1 (the manager, 2026-12-04: "make offline earnings much smaller. like only 30 minutes"): was 7200 (2 h). One value for
-- what a pad holds online AND what offline pays (Income.capSeconds = this + Pad Vault track + Vault Hamster's +4 h, Config/Boosts padCap).
Base.PAD_CAP_S = 1800 -- a pad holds at most 30 minutes of its boss's income
Base.SELL_MULT = 20 -- sell value = 20 x the boss's current income per second (brief system 7)
-- M6 N12 (selling a PLACED boss from its panel; the confirm rule is the game designer's, requirements/m6-design.md section 4)
-- REL-SELL-1 / REL-SELL-2 (the manager, 2026-12-01): every sale, any boss, carried or placed, is a HOLD on the confirm card's button.
-- The old two-tap SELL_CONFIRM_S (3 s) is gone; the card has no timer, it stays until the player closes it.
Base.SELL_HOLD_S = 0.8 -- every boss: the confirm card's hold-to-sell fill (also the DROP card's hold)
Base.SELL_PRECIOUS_LEVEL = 5 -- the SERVER still wants sure = true for: bought, Titan, the special (Ids.SPECIAL), this level or more, the top earner, or the last boss (the client always sends it from the hold)

-- The plot's size in its own frame (base-layout: 50 across, 92 deep from the front fence line).
Base.PLOT_W = 50
Base.PLOT_D = 92

-- M6-CASH (m6-kit-e.md "Cash pile in the game"): the cash pile model on a pad. The client shows CashPile_S for 1..S_MAX stacks of
-- the old slabs, CashPile_M up to M_MAX, CashPile_B above (the pad's fill is 1..6 stacks). A new size, and a collect, pop: the model
-- starts (or, on a collect, ends) at SCALE x its size and settles over T seconds. Same numbers as the existing pops: SCALE =
-- Feel.GLOVE.POP.two and UiFun.COUNT.POP (1.12), T = Feel.GLOVE.POP_S (0.09) and the number pop's settle (0.08), rounded up to 0.1.
Base.PILE = { S_MAX = 2, M_MAX = 4, POP_SCALE = 1.12, POP_T = 0.1 }

-- Plot fill order (base-layout.md: nearest the gate first, then alternating sides). Systems/Plots.pick reads it.
Base.PLOT_FILL_ORDER = { 1, 8, 4, 5, 2, 7, 3, 6 }

return Base
