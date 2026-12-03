--!strict
-- Config/UiScreens (M5 UF-1 / UF-2, A-2 `requirements/m5-fun-ui.md` section 3): the numbers of the fun pass over the screens (Upgrades, Pets,
-- Shop, Rebirth, Bag panel, Boss panel, Offline, Settings, the Huss button's ring, the boost chip, the reward moments). Read as
-- Config.UiScreens. Design px in the 874 x 402 frame, seconds. Colours are Tokens NAMES (the skin resolves them), never a value.
-- The Kit's own motion numbers stay in Config.UiFun (frozen with the Kit).
return {
	-- 3.2 Upgrades: the four groups of m5-design section 10, one accent each (a Tokens colour name), rows in Config.Training.ORDER inside a group
	GROUPS = {
		{ key = "punch", accent = "hussRed", tracks = { "strength", "speed", "focus", "mult" } },
		{ key = "move", accent = "plateBlue", tracks = { "walk", "carry" } },
		{ key = "fight", accent = "hussRed", tracks = { "hearts" } },
		{ key = "cash", accent = "cashGreen", tracks = { "cash", "vault" } },
	},
	UPG = {
		WIDTH = 640, ROW_H = 76, BLOCK = 64, BLOCK_ICON = 56, ICON_OVER = 6, ICON_DEG = -6, PAD = 8,
		TAG_H = 22, BUY_W = 132, BUY_H = 52, MAX_W = 132, MAX_H = 40, MAX_DEG = -4, CROWN = 32, CROWN_DEG = -12,
		PIP_MAX = 10, BAR_H = 14,
		DRAIN_COUNT = 5, BURST_AT = 0.25, NOWNEXT_AT = 0.30, FX_TOTAL = 0.6, -- the buy, in seconds (3.2)
	},
	-- 3.3 Pets
	PETS = {
		CARD_W_MIN = 300, PIC = 128, PIC_ICON = 120, PIC_OVER = 10, SHELF_W = 100, SHELF_H = 10, SHELF_LIP = 3,
		STICKER_H = 30, STICKER_OVER = 8, STICKER_DEG = -6, TILT = 1.5, BTN_H = 44, EQUIP_BURST = 14,
		-- the benefit's job colour: a Tokens name per Config.Pets benefit kind (the id's own key decides, nothing is read from the skin)
		BENEFIT = { pet_power = "hussRed", pet_brawler = "hussRed", pet_cash = "cashGreen", pet_vault = "cashGreen", pet_zoom = "plateBlue", pet_focus = "plateBlue", pet_guard = "plateBlue" },
	},
	-- 3.4 Shop
	SHOP = { BANNER_H = 96, BANNER_ICON = 88, ICON = 80, ICON_OVER = 8, STICKER_H = 22, STICKER_DEG = -6, RIBBON_DEG = -6, OWNED_DEG = -4, PRICE_W = 140, PRICE_H = 52, GRANT_BURST = 24 },
	-- 3.5 Rebirth
	REBIRTH = { CORNER = 72, CORNER_OVER = 16, CORNER_DEG = -8, HEAD_H = 64, BAR_H = 24, WELL_ICON = 28, NOTREADY_W = 300, NOTREADY_H = 44, BTN_W = 220, BTN_H = 56, CARD_HOLD = 3.0, COUNT_DUR = 0.8, DRAIN_T = 0.4 },
	-- 3.6 Bag panel, Boss panel, Offline, Settings
	BAG = { CORNER = 72, HERO_H = 64, BAR_H = 22, UPG_H = 48, SWITCH_T = 0.10, SWITCH_POP = 1.15 },
	BOSS = { SLAM_AT = 0.05, BTN_BURST = "buy" },
	OFFLINE = { COUNT_DUR = 0.8, FLY_COUNT = 8 },
	SETTINGS = { HANDLE_POP = 1.15 },
	-- 3.1 the Huss button's breathing ring (P2): scale 1.00 <-> 1.10, 1.2 s Sine InOut; a hard white ring with an ink ring outside it
	RING = { PEAK = 1.10, T = 1.2, PRIORITY = 20, WHITE_PX = 4, INK_PX = 2, GAP_PX = 6 },
	-- 3.1 the boost chip (RU-1 left it unbuilt): a 22 px tag hung under the plate of the stat it boosts; the last minute is an orange tag
	CHIP = { H = 22, ICON = 20, DROP = 10, X = 34, WARN_S = 60, DEG = -4 },
	-- 3.9 the rarity reveal: the first boss of a tier at or above MIN_TIER per session, shown AFTER_S after the defeat (Feel's card is first)
	REVEAL = { MIN_TIER = 3, AFTER_S = 1.4, HOLD = 2.6, SPIN_HOLD = 2.6, PITCH_STEP = 1 },
	-- 3.9 group / invite claim card
	GROUP_CARD = { HOLD = 2.4 },
	-- Rewards (RU-1's screen): group / invite card heights back to the spec's 92 where the text allows
	CARDS = { SPEC_H = 92 },
	-- the buy card for a Shop.Grant (3.4)
	GRANT = { HOLD = 2.2 },
	-- M6-CT-1 (m6-contract.md section 3; requirements/m6-hud.md, N4): the HUD's two vertical columns. These are the values Ui/Hud
	-- uses TODAY as file locals (UI-0 built them: SIDE, RIGHT_ORDER, COL_PAD, RIGHT_PAD, LEFT_THUMB_KEEP, the Sell column's 6 px gap and
	-- the 4 px clear of the jump button). M6-UI-1 points Ui/Hud at this table (one source); until then Hud does not read it, so
	-- nothing moves. side: L = the left column (under the counters), R = the right column (above the jump button), S = the Sell
	-- slot's one-cell column left of R (only while carrying). RIGHT_ORDER: top to bottom on the right.
	HUD_COLUMNS = {
		SIDE = { shop = "L", upgrades = "L", pets = "L", bag = "L", rewards = "R", rebirth = "R", settings = "R", sell = "S", drop = "S", speed = "C" } :: { [string]: string }, -- REL-CARRY-2: DROP shares the Sell row (beside SELL, or in its place)
		RIGHT_ORDER = { settings = 1, rewards = 2, rebirth = 3 } :: { [string]: number }, -- HUD-SWAP (the manager, 2026-12-02): SETTINGS above REWARDS, REBIRTH last
		COL_PAD = 2, -- design px between two cells of a column
		RIGHT_PAD = 16, -- design px from the right edge (plus a notch / rounded corner)
		LEFT_THUMB_KEEP = 0.5, -- the left column stops this share of the thumb zone above the bottom edge
		SELL_GAP = 6, -- design px between the Sell column and the right column
		JUMP_CLEAR = 4, -- design px the right column keeps above the jump button's keep-out rectangle
		QUIET = true, -- the slots use the quiet stud tile (TEAM CALL UI0-2; A-2 / N16)
	},
	-- M6-UI-1 (save-fix A2 part 2): the "NOT SAVING" chip under the counters while Profile.Changed says saving = false; the left column steps down past it
	SAVE_CHIP = { H = 24, GAP = 4, PAD_X = 8 },
	-- M6-UI-1 (day-7 card): the "<name> in N days" line under the Rewards track
	DAY7 = { DAYS_H = 22 },
	-- PTR-3 (requirements/playtime-rewards.md section 6; Ui/Rewards PLAYTIME tab, Ui/Hud countdown chip): design px in the 874 x 402 frame.
	-- The gift grid is COLS x 2 tiles of TILE_W x TILE_H with GAP between; ready tiles stand RAISE px higher (the daily's today tile); the top
	-- line is LINE_H tall over a TRACK_H progress track. CHIP_GAP: the chip's right edge to the Rewards slot's face. TICK_S: the countdown's step.
	PLAYTIME = { COLS = 4, TILE_W = 132, TILE_H = 92, GAP = 8, ROW_GAP = 6, RAISE = 8, LINE_H = 26, TRACK_H = 6, ICON = 44, SMALL_ICON = 20, TAB_ICON = 28, CHIP_GAP = 4, TICK_S = 1, PENDING_S = 6, STALE_ASK_S = 6, SECONDS_PER_BAR = 3600 },
}
