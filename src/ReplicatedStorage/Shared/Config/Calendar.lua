--!strict
-- Config.Calendar: the HUD chip and the hours list (requirements/roadmap/m7-spec.md section 4.2, 4.3; contract
-- requirements/m7-contract.md section 3). Display rules only: WHEN things run is Config.Events (BOSS_HOURS, GLOBAL.TITAN_HOUR,
-- RUSH_WEEKEND), computed by Shared/Calendar (pure). R0-2 stub (tech-lead, 2026-12-02). Flag CALENDAR (the chip and the list;
-- Titan Hours and Rush Weekend too). M7 HUD (2026-12-02, the manager): the HUD chip is gone; CHIP / COLOUR / ICON.* below are kept for the list rows
-- (the tick, the NOW chip) and for checks; the list is the EVENTS tab of the Rewards screen. Read by Ui/EventChip.
local Calendar = {}

Calendar.PRIORITY = { "giant", "titanHour", "rushWeekend" } -- when two apply, the first wins
Calendar.PULSE_EVERY_S = 4 -- "something is running": one pulse every 4 s
Calendar.HOURS_FORMAT_FROM_S = 3600 -- under an hour mm:ss, from an hour h:mm
Calendar.LIST_MAX_ROWS = 7
Calendar.LIST_BOSS_HOURS = 3 -- the next three Boss Hours (with "Wins n / 5"; no end date since M7R2-C: Boss Hours are open)
Calendar.LIST_TITAN_DAYS = 2 -- today's and tomorrow's Titan Hours
Calendar.SEEN_FLAG = "CalendarSeen" -- profile.flags key (true-only); the chip shows "!" until the list is first opened
Calendar.SEEN_REPORT = "calendar" -- the key of Profile.Seen { key = 'calendar' } (contract M7-CT-4; no new remote): Ui/EventChip sends it, Systems/Calendar accepts only it

-- M7 W1 (gui-designer, 2026-12-02): display numbers of Ui/EventChip. Design px in the 874 x 402 frame.
Calendar.RUNNING_ORDER = { "giant", "titan", "rush", "titanHour", "rushWeekend" } -- the chip's pick while something runs: the giant, then the live Titan / Rare Rush (their own timers, as before), then the windows
Calendar.COLOUR = { idle = "plateBlue", giant = "hussRed", titan = "alarmOrange", rush = "cashGreen", titanHour = "alarmOrange", rushWeekend = "cashGreen" } -- Tokens colour NAMES
Calendar.ICON = { giant = "titan", titan = "titan", rush = "rareRush", titanHour = "titan", rushWeekend = "rareRush", list = "event", won = "done" } -- Skin.Icons KEYS per kind (never ids)
Calendar.CHIP = { MAX_W = 220, H = 32, ICON = 22, ICON_ONLY_W = 36, BIAS = 96, WARN_S = 60, TICK_S = 0.5, BADGE_PX = 20, WON_PX = 16 } -- the chip; ICON_ONLY_W: in a fight; BIAS: how far right of centre it prefers (as EventBanner's chip)
Calendar.LIST = { WIDTH = 380, ROW_H = 52, GAP = 6, HINT_H = 22, ICON = 36, MAX_TITAN_ROWS = 2 }
Calendar.OVERDUE_S = 3 -- a state whose end passed this long ago is not shown even if the server has not cleared it
Calendar.WINS_MAX_FROM = "STAR_WINS" -- "Wins n / max": max = the last entry of Config.Giant.STAR_WINS
Calendar.UPCOMING_STEPS = 8 -- most windows walked when the list chains Shared/Calendar's next-start answers (a Titan Hour day has 3)

return Calendar
