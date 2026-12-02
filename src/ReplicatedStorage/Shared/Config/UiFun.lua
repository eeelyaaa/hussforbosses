--!strict
-- Config/UiFun (M5-U-1, A-2 `requirements/m5-fun-ui.md`): every number of the fun layer (the motion kit, section 2; the HUD, 3.1; the
-- number sizes, 4.2). Read as Config.UiFun by Ui/Kit and the screens. Durations in seconds, sizes in design px (874 x 402 frame).
-- No colour and no asset id here (Skins/ own those); colours are Tokens names used in code.
return {
	-- 2.1 open and close (Hud.modal; the open plays only on closed -> open)
	OPEN = {
		SCALE0 = 0.85, DROP_PX = 12, T = 0.18, -- panel: Open UIScale 0.85 -> 1 and 12 px low -> rest, Back Out
		DIM_T = 0.12,
		ITEM_SCALE = 0.90, ITEM_DROP_PX = 8, ITEM_T = 0.12, STEP = 0.03, MAX = 8, -- Kit.stagger
		CLOSE_SCALE = 0.90, CLOSE_T = 0.12, -- Quad In
		ICON_AT = 0.10, ICON_T = 0.12, ICON_FROM = 1.25, -- the corner icon drops in last
	},
	-- 2.2 button press (inside Kit.Button, every button)
	PRESS = {
		SIZE = { 1.04, 0.94 }, POS = { -0.02, 0.06 }, T = 0.06, -- pressed: wider, shorter, 4 px down (U.pressedDropPx)
		REL1_SIZE = { 0.97, 1.06 }, REL1_POS = { 0.015, -0.06 }, REL1_T = 0.07,
		REL2_T = 0.12, -- Back Out to rest
		HOVER_T = 0.18, HOVER_LIFT_PX = -1, WOBBLE_DEG = 2, WOBBLE_T = 0.06,
		PAD_POP = 1.04,
	},
	-- 2.3 numbers
	COUNT = { T = 0.4, POP = 1.12, TICKS = 6 },
	BUMP = { SMALL = 1.1, BIG = 1.2, FLASH = 0.25, FLASH_T = 0.10, ICON_DEG = -12, ICON_T = 0.2, GAP_S = 0.10 },
	SLAM = { FROM = 1.6, T = 0.10, SHAKE_PX = 4 },
	NOWNEXT = { ARROW_PX = 20, SLIDE_T = 0.15, POP_T = 0.12 },
	-- 2.4 bars, tabs
	BAR = { T = 0.25, SHINE_W = 14, SHINE_PAD = 8, SHINE_DEG = 20, SHINE_T = 0.35, FULL_POP = 1.08 },
	TAB = { POP = 1.06, SLIDE_PX = 16, SLIDE_T = 0.12 },
	TILT = { STICKER_MAX = 8, CARD_MAX = 3 },
	-- 2.5 attention (one pulse) and the badge hop
	ATTENTION = { PEAK = 1.06, T = 0.8, MAX_PULSES = 1 },
	BADGE = { PX = 22, TEXT = 16, APPEAR_PEAK = 1.25, APPEAR_DEG = 12, BEAT = 3.0, HOP_PX = 4, HOP_T = 0.12, MAX_HOPS = 7, SOUND_GAP_S = 2.0, GOES_T = 0.08 },
	-- 2.6 burst, 2.7 fly
	BURST = { SMALL = 8, BUY = 14, BIG = 24, TOUCH = 0.5, POOL = 32, SIZE_MIN = 6, SIZE_MAX = 10, T = 0.45, FALL_PX = 20, ZINDEX = 90 },
	FLY = { POOL = 12, MAX = 8, ICON_PX = 20, JITTER_PX = 18, STEP = 0.04, T = 0.35, ZINDEX = 91 },
	-- 2.8 celebrate
	CELEBRATE = { W = 300, H = 210, AT_Y = 0.45, PIC = 112, PIC_OVER = 36, RIBBON_H = 26, HOLD = 2.2, TAP_AFTER = 0.6, WELL_W = 220, ZINDEX = 120 },
	-- 3.1 HUD: counter plates (the three numbers that undo the guide's 32 / 18 / 36), the number sizes of 4.2
	COUNTER = { H = 38, ICON = 44, OVERLAP = 10, FALL_T = 0.25, MIN_RISE = 0.01, SHAKE_PX = 3, FLY_COUNT = 6 },
	TYPE = { hero = 34, big = 26, counter = 24 },
	TILE = { TILT_DEG = -4, STAGGER_STEP = 0.04 },
	TOAST = { IN_PX = 16, IN_FROM = 0.9, IN_T = 0.15, OUT_T = 0.12, SHAKE_PX = 4 },
	REBIRTH = { STAR = true }, -- false: the celebration card shows the Rebirth arrows instead of the star (3.5)
	-- the icons the art director made that are not uploaded yet: fallback key while the skin id is 0 (4.3)
	ICON_FALLBACK = { crown = "bossBeaten", chestClosed = "rewards", chestOpen = "rewards" },
	-- the shared beat is read through os.clock() % BADGE.BEAT; nothing here runs per frame
}
