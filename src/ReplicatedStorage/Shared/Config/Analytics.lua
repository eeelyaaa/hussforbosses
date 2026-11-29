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
}
Analytics.SHOP_SOURCES = { "tile", "offer", "pointOfNeed" }

-- 9.3 Economy events (LogEconomyEvent). Currencies (plan for 5 at most; 2 used). flow: "Source" | "Sink"
-- (Enum.AnalyticsEconomyFlowType); type: an Enum.AnalyticsEconomyTransactionType name. 26 SKUs, 5 types.
Analytics.CURRENCIES = { "Cash", "SpinTickets" }
Analytics.ECONOMY = {
	pad_collect = { flow = "Source", type = "Gameplay", currency = "Cash" }, -- summed per player, one event a minute at most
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
	spin_use = { flow = "Sink", type = "Gameplay", currency = "SpinTickets" },
}
-- (D 9.3 says "26 SKUs"; written out, the names its table gives are 35 (daily_d1..d7 and the nine upg_* each count).
-- Still well under the 100-SKU limit; 5 transaction types of 20. TEAM CALL M5-C1-7: every name the design lists, no
-- name dropped to reach 26.)
Analytics.PAD_COLLECT_EVERY_S = 60

-- 9.4 Custom events (LogCustomEvent; 9 names of 100). fields: up to 3, in CustomField01..03 order; values are strings
-- from fixed lists (8,000 combinations, then "Other").
Analytics.CUSTOM = {
	FightEnd = { value = "seconds", fields = { "result", "band", "counterRate" } }, -- result win|loss|run; counterRate none|some|all
	BossCaptured = { value = "tier", fields = { "zoneFought", "homeZone", "kind" } }, -- kind anchor|roll|titan
	HazardHit = { value = "1", fields = { "zone", "carryingTier" } },
	EventJoined = { value = "1", fields = { "kind", "zone" } }, -- kind titan|rush
	TutorialSkipped = { value = "step", fields = {} },
	DailyClaimed = { value = "day", fields = { "weeksBucket" } }, -- 0 | 1 | 2-4 | 5+
	ReturnedNextDay = { value = "days", fields = { "rebirthBucket" } }, -- 1, 2, 3+ (capped 7)
	SessionEnd = { value = "minutes", fields = { "phase", "highestZone", "rebirthBucket" } }, -- phase: a tutorial step id or "loop"
	ReferralCredited = { value = "1", fields = { "where" } }, -- sameServer | inbox
}
Analytics.FIELD_KEYS = { "CustomField01", "CustomField02", "CustomField03" } -- Enum.AnalyticsCustomFieldKeys names

-- Rate (D 9.4): 120 + 20 x CCU calls a minute; a busy player about 16 a minute. The stub counts calls per minute.
Analytics.RATE = { BASE = 120, PER_CCU = 20 }

return Analytics
