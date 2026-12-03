--!strict
-- Config.Analytics: the event table (G14). M5-C-1 (m5-contract.md section 3; m5-design.md section 9 verbatim).
-- NAMES ARE FROZEN at launch (analytics-funnels-and-events.md: a rename breaks comparisons; change shape = a new name).
-- Server only, published games only: Systems/Analytics (stub now, filled by M5-AN-1 in W3) is the one caller of
-- AnalyticsService; in Studio it prints "[HFB-Analytics] ..." instead. One place in code per step.
-- No AnalyticsService names here beyond strings the docs define (flow / transaction type names).
local Analytics = {}

Analytics.PRINT_PREFIX = "[HFB-Analytics]"

-- 9.1 Onboarding funnel (LogOnboardingFunnelStepEvent), a straight line; index = step number. Each fires once (the
-- saved first-session flags: Funnel.mark). A skipped tutorial jumps ahead (later steps complete earlier ones).
Analytics.ONBOARDING = {
	"Joined", "OnBagPad", "FirstHuss", "FirstGoodRelease", "ReachedFirstBossPower", "EnteredZone1", "FirstFightStarted",
	"FirstCounter", "FirstBossBeaten", "CarriedHome", "FirstBossPlaced", "FirstCashCollected", "FirstBossUpgraded",
	"OpenedUpgrades", "TutorialComplete", "FirstDailyClaimed", "FirstTrackUpgradeBought", "Zone2BossPlaced",
	"Zone3BossPlaced",
}

-- 9.2 Recurring funnels (LogFunnelStepEvent; 7 of the 10 allowed with onboarding). session: how the session id is made
-- ("guid" = HttpService:GenerateGUID per run; a pattern = a deterministic key). Filters work on step 1 only.
Analytics.FUNNELS = {
	Trip = { session = "guid", steps = { "LeftBase", "EnteredZone", "FightStarted", "FightWon", "PastHazard", "BossPlaced" } },
	Shop = { session = "guid", steps = { "Opened", "ItemViewed", "PromptShown", "Purchased" }, step1Field = "source" }, -- source: tile | offer | pointOfNeed
	Upgrade = { session = "guid", steps = { "Opened", "Bought" } },
	Rewards = { session = "<userId>-<utcDay>", steps = { "Opened", "DailyClaimed" } },
	Group = { session = "<userId>-group", steps = { "CardShown", "PromptShown", "Joined", "Rewarded" } },
	Invite = { session = "guid", steps = { "Pressed", "PromptShown" } },
	Rebirth = { session = "<userId>-r<rebirths>", steps = { "Eligible", "Opened", "Rebirthed" } },
	-- PTR-2 (requirements/playtime-rewards.md 8; the 8th recurring funnel, 9 of 10 with onboarding): step i = gift i unlocked (seconds
	-- today reached Config.PlaytimeRewards.GIFTS[i].at), measured by the server; one session per player per UTC day.
	Playtime = { session = "<userId>-<utcDay>", steps = { "Reached2m", "Reached5m", "Reached10m", "Reached15m", "Reached20m", "Reached30m", "Reached45m", "Reached60m" } },
}
Analytics.SHOP_SOURCES = { "tile", "offer", "pointOfNeed" }

-- 9.3 Economy events (LogEconomyEvent). Currencies (plan for 5 at most; 2 used). flow: "Source" | "Sink"
-- (Enum.AnalyticsEconomyFlowType); type: an Enum.AnalyticsEconomyTransactionType name. 26 SKUs, 5 types.
Analytics.CURRENCIES = { "Cash", "SpinTickets" }
Analytics.ECONOMY = {
	pad_collect = { flow = "Source", type = "Gameplay", currency = "Cash" }, -- summed per player, one event a minute at most
	auto_collect = { flow = "Source", type = "Gameplay", currency = "Cash" }, -- the Auto Collect pass (requirements/auto-collect-pass.md): summed, one a minute at most
	sell_boss = { flow = "Source", type = "Gameplay", currency = "Cash" },
	group_reward = { flow = "Source", type = "Gameplay", currency = "Cash" },
	invite_inviter = { flow = "Source", type = "Gameplay", currency = "Cash" },
	invite_welcome = { flow = "Source", type = "Gameplay", currency = "Cash" },
	offline = { flow = "Source", type = "TimedReward", currency = "Cash" },
	daily_d1 = { flow = "Source", type = "TimedReward", currency = "Cash" },
	daily_d2 = { flow = "Source", type = "TimedReward", currency = "Cash" },
	daily_d3 = { flow = "Source", type = "TimedReward", currency = "Cash" },
	daily_d4 = { flow = "Source", type = "TimedReward", currency = "Cash" },
	daily_d5 = { flow = "Source", type = "TimedReward", currency = "Cash" },
	daily_d6 = { flow = "Source", type = "TimedReward", currency = "Cash" },
	daily_d7 = { flow = "Source", type = "TimedReward", currency = "Cash" },
	tutorial_reward = { flow = "Source", type = "Onboarding", currency = "Cash" },
	tutorial_pad_cash = { flow = "Source", type = "Onboarding", currency = "Cash" },
	cash_small = { flow = "Source", type = "IAP", currency = "Cash" },
	cash_medium = { flow = "Source", type = "IAP", currency = "Cash" },
	cash_large = { flow = "Source", type = "IAP", currency = "Cash" },
	cash_huge = { flow = "Source", type = "IAP", currency = "Cash" },
	starter_pack = { flow = "Source", type = "IAP", currency = "Cash" },
	spin_1 = { flow = "Source", type = "IAP", currency = "SpinTickets" },
	spin_3 = { flow = "Source", type = "IAP", currency = "SpinTickets" },
	spin_10 = { flow = "Source", type = "IAP", currency = "SpinTickets" },
	upg_strength = { flow = "Sink", type = "Shop", currency = "Cash" },
	upg_speed = { flow = "Sink", type = "Shop", currency = "Cash" },
	upg_walk = { flow = "Sink", type = "Shop", currency = "Cash" },
	upg_carry = { flow = "Sink", type = "Shop", currency = "Cash" },
	upg_focus = { flow = "Sink", type = "Shop", currency = "Cash" },
	upg_hearts = { flow = "Sink", type = "Shop", currency = "Cash" },
	upg_mult = { flow = "Sink", type = "Shop", currency = "Cash" },
	upg_cash = { flow = "Sink", type = "Shop", currency = "Cash" },
	upg_vault = { flow = "Sink", type = "Shop", currency = "Cash" },
	boss_upgrade = { flow = "Sink", type = "Shop", currency = "Cash" }, -- field: tier
	rebirth_reset = { flow = "Sink", type = "Gameplay", currency = "Cash" }, -- the cash removed
	-- PTR-2: the cash part of the playtime gifts (gifts 1, 3, 5, 7 and 8; a tap or the day change's carry-over)
	playtime_g1 = { flow = "Source", type = "TimedReward", currency = "Cash" },
	playtime_g3 = { flow = "Source", type = "TimedReward", currency = "Cash" },
	playtime_g5 = { flow = "Source", type = "TimedReward", currency = "Cash" },
	playtime_g7 = { flow = "Source", type = "TimedReward", currency = "Cash" },
	playtime_g8 = { flow = "Source", type = "TimedReward", currency = "Cash" },
	spin_use = { flow = "Sink", type = "Gameplay", currency = "SpinTickets" },
}
-- (D 9.3 says "26 SKUs"; written out, the names its table gives are 35 (daily_d1..d7 and the nine upg_* each count).
-- Still well under the 100-SKU limit; 5 transaction types of 20. TEAM CALL M5-C1-7: every name the design lists, no
-- name dropped to reach 26.)
Analytics.PAD_COLLECT_EVERY_S = 60
-- NET-RATE-1: SKUs that fire once per tap (a fast run of boss upgrades emptied the per-player bucket and lost economy events): the first is
-- sent at once, then the same (sku, fields) is summed for ECONOMY_COALESCE_S seconds into one event. An economy event the limiter refuses
-- is kept and sent by the tick (or at the leave), never dropped for rate.
Analytics.ECONOMY_COALESCE = {
	boss_upgrade = true, upg_strength = true, upg_speed = true, upg_walk = true, upg_carry = true, upg_focus = true, upg_hearts = true,
	upg_mult = true, upg_cash = true, upg_vault = true, spin_use = true,
}
Analytics.ECONOMY_COALESCE_S = 15

-- 9.4 Custom events (LogCustomEvent; 15 names of 100 at M5, 22 at M7 W2; REL-CARRY-2 added BossDropped, REL-AN-2 the last five). fields: up to 3, in CustomField01..03 order; values are strings
-- from fixed lists (8,000 combinations, then "Other").
Analytics.CUSTOM = {
	FightEnd = { value = "seconds", fields = { "result", "band", "counterRate" } }, -- result win|loss|run|time (W5-FIX-A); counterRate none|some|all
	BossCaptured = { value = "tier", fields = { "zoneFought", "homeZone", "kind" } }, -- kind anchor|roll|titan
	HazardHit = { value = "1", fields = { "zone", "carryingTier" } },
	EventJoined = { value = "1", fields = { "kind", "zone" } }, -- kind titan|rush|giant|titanHour|rushWeekend
	TutorialSkipped = { value = "step", fields = {} },
	DailyClaimed = { value = "day", fields = { "weeksBucket", "give" } }, -- 0 | 1 | 2-4 | 5+; give (M7 DAY7_ROTATION, day 7 only): new | star | back | full
	ReturnedNextDay = { value = "days", fields = { "rebirthBucket" } }, -- 1, 2, 3+ (capped 7)
	SessionEnd = { value = "minutes", fields = { "phase", "highestZone", "rebirthBucket" } }, -- phase: a tutorial step id or "loop"
	ReferralCredited = { value = "1", fields = { "where" } }, -- sameServer | inbox
	BossDropped = { value = "tier", fields = { "origin", "zone" } }, -- REL-CARRY-2 / 10: the DROP button (the boss goes on the ground for GRAB_S, or back to the crate / spot); origin fight|crate|spot
	-- REL-AN (scripter-funnel, 2026-11-30, before the ad test): five more names (15 of 100). Server values only.
	FirstTime = { value = "minutes", fields = { "what" } }, -- a first-ever action that is not an onboarding step (FIRST_TIME); enrolled players, once ever (Funnel's saved flag); value = minutes into that session
	ShopPrompt = { value = "1", fields = { "item", "kind", "source" } }, -- a Robux prompt really opened (Shop.prompt); item = the shop key, kind pass|product, source tile|offer|pointOfNeed
	ShopPurchase = { value = "1", fields = { "item", "kind" } }, -- a purchase confirmed (a product's receipt granted; a pass confirmed by Roblox, once per pass per server visit)
	SessionStart = { value = "days", fields = { "visit", "gap", "rebirthBucket" } }, -- each join; visit first|return; days (= gap) since the last leave: 0 | 1 | 2-6 | 7+
	ServerIssue = { value = "1", fields = { "kind", "where", "placeVersion" } }, -- once per player per server visit per (kind, where): saveFailed | stopsSaving | tempProfile | remoteRate | remoteShape; placeVersion = game.PlaceVersion (NET-RATE-2: split builds)
	-- PTR-2 (16 of 100): one per playtime gift granted; value = the gift index 1..8; how tap | carryOver
	PlaytimeClaimed = { value = "index", fields = { "how", "rebirthBucket" } },
	-- M7 (m7-spec 8; W1 merge, 18 of 100): the Boss Hour giant won (value = the win number, capped at 9; dayOfEvent 1..9 or "forced"),
	-- and the Server Huss Meter filled (value = seconds the fill took; players = how many were present, as a string)
	GiantWin = { value = "win", fields = { "rebirthBucket", "dayOfEvent" } },
	MeterFilled = { value = "seconds", fields = { "players" } },
	-- M7 W2 (m7-spec 8; scripter C, 21 of 100): an Underdog win (value = ratio x 10; band; homeZone = the boss's home zone), a ZONE n READY
	-- (value = the zone; minutesBucket = minutes into the session, Config.ZoneGoals.MINUTES_BUCKETS), and a pet tile (value 1; offer =
	-- fightLost | offlineCapped; result = shown | opened | bought, once each per tile)
	Underdog = { value = "ratioX10", fields = { "band", "homeZone" } },
	ZoneReady = { value = "zone", fields = { "minutesBucket" } },
	OfferShown = { value = "1", fields = { "offer", "result" } },
	-- M7 W2 (scripter E's carry stack, 22 of 100; the row added by Config/Analytics' W2 owner from E's call site in Systems/Carry): one per
	-- carry that held 2 or more; value = bosses placed from it; limit = the stack limit then, held = the most held, end = how it ended
	CarryStack = { value = "placed", fields = { "limit", "held", "end" } },
	-- TUT-BAG-1 (gui-look, 2026-12-02): once per visit, on the first answered Profile.Ready (the client finished loading and asked for its states).
	-- value = whole seconds since the join (capped 60); visit first|return (SessionStart's rule); wait = WAIT_BUCKETS. Joined minus ClientReady = left before they could play.
	ClientReady = { value = "seconds", fields = { "visit", "wait" } },
}
-- REL-AN: the first-ever marks that go to the FirstTime event (Funnel.mark; never onboarding steps, so the straight-line funnel is not
-- filled out of order). The first three are the brief's older marks (Ids.FUNNEL) that reached no dashboard before.
Analytics.FIRST_TIME = {
	"StarterPackShown", "FirstPerfectLanded", "FirstStrengthBought", "FirstFightLost", "EnteredZone2", "EnteredZone3", "EnteredZone4",
	"EnteredZone5", "EnteredZone6", "FirstRebirth", "FirstSpin", "FirstPurchase",
	"FirstPlaytimeClaimed", -- PTR-2: the first playtime gift claimed by a tap
	"EnteredZone7", -- M7.5 (M75-PANDA's small item; scripter A's find): zone 7's first entry (Systems/Zones sends EnteredZone..zone). Only reachable while ZONE7 is on
}
Analytics.ISSUE_KINDS = { "saveFailed", "stopsSaving", "tempProfile", "remoteRate", "remoteShape", "adminRefused" } -- adminRefused: ADMIN-GIFT, a non-creator called Profile.Gift
Analytics.WAIT_BUCKETS = { { 0, "0-4" }, { 5, "5-9" }, { 10, "10-14" }, { 15, "15-24" }, { 25, "25+" } } -- ClientReady wait: seconds from the join to the client being ready
Analytics.GAP_BUCKETS = { { 0, "0" }, { 1, "1" }, { 2, "2-6" }, { 7, "7+" } } -- SessionStart gap (days since the last leave)
Analytics.FIELD_KEYS = { "CustomField01", "CustomField02", "CustomField03" } -- Enum.AnalyticsCustomFieldKeys names

-- Rate (D 9.4): 120 + 20 x CCU calls a minute; a busy player about 16 a minute. The stub counts calls per minute.
Analytics.RATE = { BASE = 120, PER_CCU = 20 }

-- M5-AN-1 (W3): the sender's limits and the lists the call sites map through. Server only (Systems/Analytics).
-- Docs limits (analytics-funnels-and-events.md, re-checked 2026-11-29): 3 custom fields, string values; 120 + 20 x CCU calls a
-- minute; 10 funnels; 100 custom event names; 5 currencies; 20 transaction types and 100 SKUs before "Other".
Analytics.RATE_PLAYER = { BURST = 40, PER_MIN = 30 } -- a per-player token bucket (a busy player makes about 16 a minute); onboarding steps bypass it
Analytics.GLOBAL_SHARE = 0.9 -- the server keeps its calls under this share of 120 + 20 x CCU a minute
Analytics.DEDUPE_CAP = 200 -- remembered (funnel, session, step) keys and once-keys per player
Analytics.FIELD_MAX_LEN = 32 -- characters of one custom field value (letters, digits, - _ + . only)
Analytics.TICK_S = 0.5 -- the Trip LeftBase poll and the pad_collect flush check
Analytics.TRIP_MARGIN = 10 -- studs outside the own plot's edge that count as "left base"
Analytics.BUCKETS = { { 0, "0" }, { 1, "1" }, { 2, "2-4" }, { 5, "5+" } } -- weeks / rebirth buckets: the first row whose floor is <= n, from the last
-- Shop product key -> economy SKU (Receipts, Source / IAP). The starter pack's cash is logged by StarterPack (a pass).
Analytics.PRODUCT_SKU = {
	product_cash_small = "cash_small", product_cash_medium = "cash_medium", product_cash_large = "cash_large",
	product_cash_huge = "cash_huge", product_spin_1 = "spin_1", product_spin_3 = "spin_3", product_spin_10 = "spin_10",
}
-- Upgrade track -> sink SKU (every track of Config.Training.ORDER)
Analytics.TRACK_SKU = {
	strength = "upg_strength", speed = "upg_speed", walk = "upg_walk", carry = "upg_carry", focus = "upg_focus",
	hearts = "upg_hearts", mult = "upg_mult", cash = "upg_cash", vault = "upg_vault",
}
-- Fields in order for the events that carry them outside CUSTOM (CustomField01..): economy SKUs and funnel step 1
Analytics.ECONOMY_FIELDS = { boss_upgrade = { "tier" } }
Analytics.FUNNEL_FIELDS = { Shop = { "source" } }
-- Profile.ScreenOpened (c2s, patch for Net.lua): the screens the server accepts (the Upgrade and Rebirth funnels' "Opened")
Analytics.SCREENS = { "upgrades", "rebirth" }
Analytics.PLAYER_ENUM = { Sink = "Sink", Source = "Source" } -- Enum.AnalyticsEconomyFlowType item names

return Analytics
