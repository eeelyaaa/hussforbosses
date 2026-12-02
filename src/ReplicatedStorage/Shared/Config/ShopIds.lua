--!strict
-- Config.ShopIds: the Roblox ids of the 7 passes and 7 developer products, by Ids.PASSES / Ids.PRODUCTS key.
-- The real ids from the Creator Dashboard (M2-00, 2026-11-25; source: team/assets.md "Passes and developer
-- products", same keys). 0 would mean stand-in (no MarketplaceService call; checks use TestHooks FakeReceipt).
-- Exposed as Config.Shop.IDS by Config/init. Owned by the main session and M2-01; nobody else edits this file
-- (TEAM CALL M2-01-5). A changed id is changed here and in team/assets.md together.
local ShopIds = {
	-- passes
	pass_auto_punch = 2099520308,
	pass_perfect_auto_punch = 2099490208,
	pass_2x_power = 2100054256,
	pass_2x_cash = 2099214230,
	pass_fast_carry = 2099688287,
	pass_extra_spots = 2098776390,
	pass_starter_pack = 2099874270,
	-- the four new pet passes (M6 dashboard, 2026-11-29; team/verification/m6-dashboard.md)
	pass_pet_brawler = 2100302392,
	pass_pet_guard = 2100320261,
	pass_pet_focus = 2099132306,
	pass_pet_vault = 2098658341,
	-- Auto Collect (requirements/auto-collect-pass.md; created 2026-12-01 by the main session, group-owned, OFF SALE until the
	-- release puts it on sale at 99; team/assets.md). Behind Config.Features AUTO_COLLECT: Shop.Buy refuses it while the flag is off.
	pass_auto_collect = 2105488880,
	-- developer products
	product_cash_small = 3736423996,
	product_cash_medium = 3736424184,
	product_cash_large = 3736424519,
	product_cash_huge = 3736424302,
	product_spin_1 = 3736424361,
	product_spin_3 = 3736424608,
	product_spin_10 = 3736424705,
}

return ShopIds
