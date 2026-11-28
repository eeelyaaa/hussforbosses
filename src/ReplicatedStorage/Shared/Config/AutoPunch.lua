--!strict
-- Config.AutoPunch: Auto Punch and Perfect Auto Punch on the bag pad (brief system 2; contract C Bag, B20, B23).
-- Owned by M2-10 (team/requirements/m2-contract.md section A). Tests override at runtime; never edit this file for a test.
local AutoPunch = {}

-- The pass keys (Ids.PASSES; Roblox ids in Config.Shop.IDS).
AutoPunch.PASS = "pass_auto_punch"
AutoPunch.PERFECT_PASS = "pass_perfect_auto_punch"
-- The grade every auto tap lands as: Good with Auto Punch, Perfect with Perfect Auto Punch (brief system 2).
AutoPunch.GRADE = "good"
AutoPunch.PERFECT_GRADE = "perfect"
-- A pass bought in this session: PromptGamePassPurchaseFinished(true) is a hint; ownership counts only after
-- UserOwnsGamePassAsync says true (contract M4): tries, seconds apart.
AutoPunch.VERIFY_TRIES = 3
AutoPunch.VERIFY_GAP_S = 3.5

-- M3 (m3-contract.md section G; keys by M3-02, values from m3-release-huss-numbers.md section 6; M3-03 owns them
-- after). Q6's default (TEAM CALL M3-P7, kept by M3-01): while on, on the owner's bag pad, the bar runs by itself and
-- releases at T every CYCLE: Auto Punch = two hussies (4), Perfect Auto Punch = three (8): 2.41 / 4.82 Power a second
-- at Speed 1, Strength 1 (M2's measured values; the brief's 2.2 / 4.4 were on the M1 ring). Never in fights. A hand
-- press during an auto hold takes it over: the result is the better of the hand's and the auto's.
-- GRADE / PERFECT_GRADE above retire with Punch.Report (M3-03).
AutoPunch.RELEASE = "two"
AutoPunch.PERFECT_RELEASE = "three"
-- The server accepts at most one auto release per CYCLE_TOLERANCE x Config.Punch.CYCLE(speed) ('rate').
AutoPunch.CYCLE_TOLERANCE = 0.75
-- What Punch3 measures against (Power a second at Speed 1, Strength 1, no passes, no rebirths; within 1%).
AutoPunch.TARGET_POWER_PER_S = { two = 2.41, three = 4.82 }

return AutoPunch
