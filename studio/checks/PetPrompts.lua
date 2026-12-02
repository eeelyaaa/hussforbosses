if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- PetPrompts (scripter C, M7 W2, 2026-12-02): the two pet tiles on the server (Systems/Offers, Systems/Offline, the `offer` field of
-- Systems/Shop, Config.PetPrompts). Spec m7-spec 7.2-7.3, numbers m7-numbers 1.6, contract m7-contract.md; evidence
-- team/verification/m7-goals-underdog-prompts.md. Plan gate item 10.
-- PLAY MODE, installed by studio/checks/GoalsInstall.lua into ServerStorage.TmpChecks (after Gate "install"):
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.PetPrompts)({ phase = "a" })   (then "b")
--   a  config agrees with Pets.OFFER; every cap in its order (first session, tutorial, stand-in id, price, owned, busy, session, the first
--      5 minutes, the UTC day, the same tile for 3 days) and OfferForce lifting only the time caps; fightLost: only out-of-hearts losses
--      under 40% health in fair / hard / veryHard count, the tile on the second, offers.fightLost = today in one write; opened (once,
--      only the offered key and pass, only in the window); Shop.Buy's offer is attribution only (the price key and prompt unchanged), then
--      "bought" on the confirmed pass; analytics shown / opened / bought; the flag off: no tile, offer ignored
--   b  Offline: cappedS = the least time a pad was full (empty and half-full pads), vaultCash = the Vault Hamster's hours (owners only),
--      offlineCapped needs 30 minutes full and is not held back by the 5-minute rule; the real summary path through LeaveAt carries
--      cappedS / offer; the flag off: M6's payload
-- Nothing is bought: the prompt is the check's stub (CheckLib) and the pass answers are the PassOwned hook.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Session, Ids, Shop, Income = L.Config, L.Fight, L.Carry, L.Session, L.Ids, L.Shop, L.Income
local SSS = game:GetService("ServerScriptService")
local Offers = require(SSS.Systems.Offers)
local Offline = require(SSS.Systems.Offline)
local Passes = require(SSS.Systems.Passes)
local Analytics = require(SSS.Systems.Analytics)
local PP = Config.PetPrompts
local s = L.s

local ctx = L.begin("PetPrompts", ARGS)
local p = ctx.p
local function prof() return Session.get(p) :: any end
local GUARD, VAULT = "pass_pet_guard", "pass_pet_vault"
local p0 = prof()
local saved = { leftAt = p0.leftAt, tutorialDone = p0.tutorialDone, tutorialStep = p0.tutorialStep, offers = table.clone(p0.offers or {}) }
local ids0 = { guard = Config.Shop.IDS[GUARD], vault = Config.Shop.IDS[VAULT] }

local function stubPrices()
	Shop.setInfoFn(function(_kind, _id) return { PriceInRobux = 99 } end)
	for _, k in ipairs({ GUARD, VAULT }) do if Shop.cachedPrice(k) == nil then Shop.readPrice(k) end end
	Shop.setInfoFn(nil)
end
local function setLeftAt(t) Session.mutate(p, function(x: any) x.leftAt = t end) end
local function setTutorial(done)
	Session.mutate(p, function(x: any) x.tutorialDone = done; x.tutorialStep = if done then #Ids.TUTORIAL_STEPS else 1 end, Session.claim("Tutorial"))
end
local function setOffers(t) Session.mutate(p, function(x: any) x.offers = t end, Session.claim("Offers")) end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
-- a player who may see a tile: not a first session, tutorial done, 6 minutes in, nothing open, no offers saved, no pet owned
local function ready()
	clearCarry()
	L.passesOff(ctx)
	Offers.forceForTest(nil)
	Offers.resetForTest(p)
	Offers.setJoinAtForTest(p, os.clock() - 400)
	setLeftAt(os.time() - 3600)
	setTutorial(true)
	stubPrices()
	task.wait(0.1)
end
local function loss(extra)
	local f = { hearts = 0, health = 30, maxHealth = 100, band = "hard", creatureId = "z2_t1", endsAt = 1e12 }
	for k, v in pairs(extra or {}) do f[k] = v end
	local pl = {}
	Offers.decorateForTest(p, f, "loss", pl)
	return pl.offer
end
local function offerLog(n0, result)
	local n = 0
	for i = n0 + 1, #Analytics.log do
		local e = Analytics.log[i]
		if e.kind == "custom" and e.name == "OfferShown" and e.fields and e.fields.CustomField02 == result then n += 1 end
	end
	return n
end

if ctx.phase == "a" then
	-- 0. config
	local agree = true
	for _, k in ipairs(PP.ORDER) do agree = agree and PP.KEYS[k] ~= nil and PP.KEYS[k].pet == Config.Pets.OFFER[k] end
	for k in pairs(PP.KEYS) do agree = agree and table.find(PP.ORDER, k) ~= nil end
	L.check(ctx, "a1 Config.PetPrompts.KEYS[k].pet == Config.Pets.OFFER[k] for both keys; ORDER lists exactly the keys", agree)
	L.check(ctx, "a2 the free routes are real tracks (hearts, vault) and the pets' passes exist (pass_pet_guard, pass_pet_vault)",
		table.find(Ids.UPGRADE_TRACKS_NEW, PP.KEYS.fightLost.freeTrack) ~= nil and table.find(Ids.UPGRADE_TRACKS_NEW, PP.KEYS.offlineCapped.freeTrack) ~= nil
			and Offers.passKey("fightLost") == GUARD and Offers.passKey("offlineCapped") == VAULT)
	-- 1. caps, in order
	ready()
	L.check(ctx, "a3 ready: fightLost may show (canShow nil)", Offers.canShow(p, "fightLost") == nil, Offers.canShow(p, "fightLost"))
	setLeftAt(0)
	L.check(ctx, "a4 a first session (never left): 'firstSession'", Offers.canShow(p, "fightLost") == "firstSession")
	setLeftAt(os.time() - 3600)
	setTutorial(false)
	L.check(ctx, "a5 the tutorial not done: 'tutorial'", Offers.canShow(p, "fightLost") == "tutorial")
	setTutorial(true)
	Config.Shop.IDS[GUARD] = 0
	L.check(ctx, "a6 the pass id a stand-in (0): 'standIn'", Offers.canShow(p, "fightLost") == "standIn")
	Config.Shop.IDS[GUARD] = ids0.guard
	Shop._resetPrices()
	L.check(ctx, "a7 the price not loaded: 'price'", Offers.canShow(p, "fightLost") == "price")
	stubPrices()
	L.passesOff(ctx, { [GUARD] = "on" })
	L.check(ctx, "a8 the pet owned: 'owned'", Offers.canShow(p, "fightLost") == "owned")
	L.passesOff(ctx)
	local okP = Shop.prompt(p, VAULT)
	L.check(ctx, "a9 an open Robux prompt: 'busy'", okP and Offers.canShow(p, "fightLost") == "busy", s(okP))
	local pr = Shop.promptOpen(p); if pr then Shop.promptClosed(p, pr.id, false) end
	Offers.setJoinAtForTest(p, os.clock() - 100)
	L.check(ctx, "a10 the first 5 minutes of the session: 'early' for fightLost; offlineCapped (the away panel, ATJOIN) is not held back",
		Offers.canShow(p, "fightLost") == "early" and Offers.canShow(p, "offlineCapped") == nil, Offers.canShow(p, "offlineCapped"))
	Offers.setJoinAtForTest(p, os.clock() - 400)
	local today = Offers.today()
	setOffers({ offlineCapped = today })
	L.check(ctx, "a11 a tile already this UTC day (the other key): 'day'", Offers.canShow(p, "fightLost") == "day")
	setOffers({ fightLost = today - 2 })
	L.check(ctx, "a12 the same tile 2 days ago: 'sameTile'; 3 days ago: allowed", Offers.canShow(p, "fightLost") == "sameTile" and (function()
		setOffers({ fightLost = today - 3 }); return Offers.canShow(p, "fightLost") == nil end)())
	setOffers({ fightLost = today })
	Offers.forceForTest("fightLost")
	local forcedOk = Offers.canShow(p, "fightLost") == nil
	L.passesOff(ctx, { [GUARD] = "on" })
	local forcedOwned = Offers.canShow(p, "fightLost")
	L.passesOff(ctx); setLeftAt(0)
	local forcedFirst = Offers.canShow(p, "fightLost")
	setLeftAt(os.time() - 3600)
	L.check(ctx, "a13 OfferForce lifts the time caps only (day / same tile pass), never owned or first session",
		forcedOk and forcedOwned == "owned" and forcedFirst == "firstSession", s(forcedOwned) .. " " .. s(forcedFirst))
	Offers.forceForTest(nil)
	L.check(ctx, "a14 the OfferForce / OfferReset hooks are in TestHooks.HOOKS (scripter D's W2 lines)", L.TestHooks.HOOKS.OfferForce ~= nil and L.TestHooks.HOOKS.OfferReset ~= nil)

	-- 2. fightLost
	ready()
	local an0 = #Analytics.log
	L.check(ctx, "a15 losses that do not count: health 50%, band brutal, band easy, the clock ('time'), a heart left: no tile and no count",
		loss({ health = 50 }) == nil and loss({ band = "brutal" }) == nil and loss({ band = "easy" }) == nil and loss({ endReason = "time" }) == nil
			and loss({ hearts = 1 }) == nil and Offers.session(p).losses == 0, Offers.session(p).losses)
	L.check(ctx, "a16 the FIRST qualifying loss (hearts out, 30% health, hard): no tile yet (MIN_LOSSES 2)", loss() == nil and Offers.session(p).losses == 1)
	local o2 = loss({ band = "fair", health = 39 })
	L.check(ctx, "a17 the SECOND: Fight.State offer = 'fightLost', offers.fightLost = today (one write), one shown",
		o2 == "fightLost" and prof().offers.fightLost == today and Offers.session(p).shown == 1 and offerLog(an0, "shown") == 1, s(o2))
	L.check(ctx, "a18 a third qualifying loss: no second tile (the open tile, then the session cap)", loss({ band = "veryHard" }) == nil)
	-- reports
	L.check(ctx, "a19 opened: a wrong pass key, an offer not offered, a junk offer: refused",
		not Offers.opened(p, { key = VAULT, offer = "fightLost" }) and not Offers.opened(p, { key = VAULT, offer = "offlineCapped" }) and not Offers.opened(p, { key = GUARD, offer = 42 }))
	L.check(ctx, "a20 opened: { key pass_pet_guard, offer fightLost } accepted ONCE, analytics opened once",
		Offers.opened(p, { key = GUARD, offer = "fightLost" }) and not Offers.opened(p, { key = GUARD, offer = "fightLost" }) and offerLog(an0, "opened") == 1)
	-- Shop.Buy with offer: attribution only
	table.clear(ctx.prompts)
	local why = Shop.buy(p, { key = GUARD, offer = "fightLost" })
	local pd = Offers.pending(p)
	L.check(ctx, "a21 Shop.Buy { key, offer }: the usual prompt for pass_pet_guard (one, the pass's own id), the tile attributed",
		why == nil and #ctx.prompts == 1 and ctx.prompts[1].id == Shop.id(GUARD) and pd ~= nil and pd.buyKey == GUARD, s(why))
	pr = Shop.promptOpen(p); if pr then Shop.promptClosed(p, pr.id, true) end
	L.passesOff(ctx, { [GUARD] = "on" })
	Passes.hint(p, GUARD)
	L.waitFor(function() return offerLog(an0, "bought") >= 1 end, 3)
	L.check(ctx, "a22 the pass confirmed (hint + owned): analytics bought once", offerLog(an0, "bought") == 1 and Offers.stats.bought >= 1)
	L.passesOff(ctx)
	-- a Buy whose offer was never offered changes nothing but the attribution (none)
	ready()
	table.clear(ctx.prompts)
	local why2 = Shop.buy(p, { key = GUARD, offer = "fightLost" })
	L.check(ctx, "a23 Shop.Buy with an offer not offered: the prompt opens exactly as without it, nothing attributed", why2 == nil and #ctx.prompts == 1 and Offers.pending(p) == nil)
	pr = Shop.promptOpen(p); if pr then Shop.promptClosed(p, pr.id, false) end
	-- the window
	ready()
	loss(); loss()
	local pend = Offers.pending(p)
	Offers.closePendingForTest(p)
	L.check(ctx, "a24 after the window (OPEN_WINDOW_S) an opened report is refused", pend ~= nil and not Offers.opened(p, { key = GUARD, offer = "fightLost" }))
	-- the flag off
	ready()
	L.hook(ctx, "Flag_PET_PROMPTS", "off"); task.wait(0.3)
	loss()
	local offOffer = loss()
	table.clear(ctx.prompts)
	local nAttr = Offers.stats.bought
	local why3 = Shop.buy(p, { key = GUARD, offer = "fightLost" })
	L.check(ctx, "a25 PET_PROMPTS off: no tile, nothing written, canShow 'off', Shop.Buy prompts as M6 and ignores offer",
		offOffer == nil and next(prof().offers or {}) == nil and Offers.canShow(p, "fightLost") == "off" and why3 == nil and #ctx.prompts == 1 and Offers.stats.bought == nAttr)
	pr = Shop.promptOpen(p); if pr then Shop.promptClosed(p, pr.id, false) end
	workspace:SetAttribute("HFB_Flag_PET_PROMPTS", nil); task.wait(0.3)

elseif ctx.phase == "b" then
	ready()
	local cap = Income.capSeconds(p)
	local T0 = os.time() - 100000
	local function synth(padCash)
		return { leftAt = T0, rebirths = 0, bosses = { { uid = p.UserId .. "-90001", creatureId = "z1_t1", level = 1, spot = 1, padCash = padCash or 0, padStamp = T0 } } }
	end
	local sp = synth(0)
	local rate = Income.rate(sp, sp.bosses[1], 1)
	local c1 = Offline.capInfo(p, synth(0), T0 + cap + 4000, 1, 1)
	L.check(ctx, "b1 cappedS: an empty pad full for (away - cap) = 4,000 s", c1 == 4000, s(c1) .. " cap " .. s(cap))
	local c2 = Offline.capInfo(p, synth(rate * cap / 2), T0 + cap + 4000, 1, 1)
	L.check(ctx, "b2 cappedS: a half-full pad at the leave was full from cap/2 later: cap/2 + 4,000", c2 == math.floor(cap / 2) + 4000, s(c2))
	local two = synth(0)
	table.insert(two.bosses, { uid = p.UserId .. "-90002", creatureId = "z1_t2", level = 1, spot = 2, padCash = 0, padStamp = T0 })
	two.bosses[1].padCash = rate * cap / 2
	local c3 = Offline.capInfo(p, two, T0 + cap + 4000, 1, 1)
	L.check(ctx, "b3 two pads: the least of the two (the true 'every pad was full for')", c3 == 4000, s(c3))
	local c4 = Offline.capInfo(p, synth(0), T0 + cap - 10, 1, 1)
	L.check(ctx, "b4 away less than the cap: no cappedS (nil)", c4 == nil, s(c4))
	-- vaultCash: owners only
	local function totalOf(pp, now)
		local t = 0
		for _, b in ipairs(pp.bosses) do t += math.floor(Income.onPad(pp, b, now, 1, cap) - Income.onPad(pp, b, pp.leftAt, 1, cap)) end
		return t
	end
	local _, v0 = Offline.capInfo(p, synth(0), T0 + cap + 100, 1, totalOf(synth(0), T0 + cap + 100))
	L.passesOff(ctx, { [VAULT] = "on" }); task.wait(0.4)
	local capV = Income.capSeconds(p)
	local cap0 = cap
	cap = capV -- totalOf works out the summary at the owner's cap now
	local now = T0 + capV + 100
	local _, v1 = Offline.capInfo(p, synth(0), now, 1, totalOf(synth(0), now))
	cap = cap0
	local want = rate * 14400
	L.check(ctx, "b5 vaultCash: no pet, none; with the Vault Hamster (+4 h): what the extra hours held (rate x 14,400 s, floored)",
		v0 == nil and v1 ~= nil and math.abs(v1 - want) <= 2 and capV - Config.Pets.BENEFITS.pet_vault.padCap.add > 0, s(v1) .. " want " .. s(want))
	L.passesOff(ctx); task.wait(0.4)
	-- offlineCapped through Offers
	ready()
	Offers.setJoinAtForTest(p, os.clock()) -- the join: the 5-minute rule must not hold the away panel's tile back
	local n0 = Offers.stats.shown.offlineCapped
	L.check(ctx, "b6 offlineCapped: pads full 1,000 s (under OVER_CAP_S 1,800): no tile", Offers.offlineCapped(p, 1000) == nil and Offers.stats.shown.offlineCapped == n0)
	L.check(ctx, "b7 offlineCapped: pads full 4,000 s at the join: the tile, offers.offlineCapped = today",
		Offers.offlineCapped(p, 4000) == "offlineCapped" and prof().offers.offlineCapped == Offers.today())
	L.check(ctx, "b8 the same session again: no second tile", Offers.offlineCapped(p, 9000) == nil)
	-- the real summary path (LeaveAt), when the stand-in has a boss on a spot
	ready()
	Offers.setJoinAtForTest(p, os.clock())
	local placed = 0
	for _, b in ipairs(prof().bosses) do if typeof(b.spot) == "number" then placed += 1 end end
	if placed > 0 then
		L.hook(ctx, "LeaveAt", Income.capSeconds(p) + 4000)
		local rep = L.waitFor(function()
			local r = L.TestHooks.reports.offline
			return r and r.summary and r.summary.offer ~= nil and r
		end, 4)
		local sum = rep and rep.summary
		L.check(ctx, "b9 the real away summary (LeaveAt cap + 4,000 s): payload cappedS >= 4,000 and offer 'offlineCapped'",
			sum ~= nil and typeof(sum.cappedS) == "number" and sum.cappedS >= 3990 and sum.offer == "offlineCapped", sum and s(sum.cappedS))
		Offline.cancel(p)
	else
		L.note(ctx, "b9 skipped: the stand-in has no boss on a spot (the pure rows b1-b8 cover the numbers)")
	end
	-- the flag off: M6's payload
	ready()
	L.hook(ctx, "Flag_PET_PROMPTS", "off"); task.wait(0.3)
	local sOff = Offline.compute(p, synth(0), T0 + cap + 4000)
	L.check(ctx, "b10 PET_PROMPTS off: the summary has no cappedS, vaultCash or offer; Offers.offlineCapped answers nil",
		sOff ~= nil and sOff.cappedS == nil and sOff.vaultCash == nil and sOff.offer == nil and Offers.offlineCapped(p, 9000) == nil)
	workspace:SetAttribute("HFB_Flag_PET_PROMPTS", nil); task.wait(0.3)
	local sOn = Offline.compute(p, synth(0), T0 + cap + 4000)
	L.check(ctx, "b11 PET_PROMPTS on: the same summary carries cappedS 4,000", sOn ~= nil and sOn.cappedS == 4000, sOn and s(sOn.cappedS))
end

-- put the stand-in back
Offers.forceForTest(nil)
Config.Shop.IDS[GUARD] = ids0.guard
Config.Shop.IDS[VAULT] = ids0.vault
clearCarry()
L.passesOff(ctx)
Offers.resetForTest(p)
setOffers(saved.offers)
setLeftAt(saved.leftAt)
Session.mutate(p, function(x: any) x.tutorialDone = saved.tutorialDone; x.tutorialStep = saved.tutorialStep end, Session.claim("Tutorial"))
workspace:SetAttribute("HFB_Flag_PET_PROMPTS", nil)
L.finish(ctx)
