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
Base.PAD_CAP_S = 7200 -- a pad holds at most 2 hours of its boss's income
Base.SELL_MULT = 20 -- sell value = 20 x the boss's current income per second (brief system 7)
-- M6 N12 (selling a PLACED boss from its panel; the confirm rule is the game designer's, requirements/m6-design.md section 4)
Base.SELL_CONFIRM_S = 3 -- an ordinary boss: SELL turns into "SELL FOR $X?" for this long; a second tap sells
Base.SELL_HOLD_S = 0.8 -- a precious boss: the confirm card's hold-to-sell fill
Base.SELL_PRECIOUS_LEVEL = 5 -- precious: bought, Titan, the special (Ids.SPECIAL), this level or more, the top earner, or the last boss

-- The plot's size in its own frame (base-layout: 50 across, 92 deep from the front fence line).
Base.PLOT_W = 50
Base.PLOT_D = 92

-- Plot fill order (base-layout.md: nearest the gate first, then alternating sides). Systems/Plots.pick reads it.
Base.PLOT_FILL_ORDER = { 1, 8, 4, 5, 2, 7, 3, 6 }

return Base
