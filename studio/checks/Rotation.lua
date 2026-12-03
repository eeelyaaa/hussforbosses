if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Rotation (M7 W2, scripter D, 2026-12-02; m7-spec 2.1, m7-contract sections 3-4, flag DAY7_ROTATION; evidence
-- team/verification/m7-accept7-rotation-flagworld.md). PLAY MODE on the stand-in, installed by checks/W2DInstall.lua:
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.Rotation)({ phase = "a" })
--   R1 part one: the active list is Champ Roo alone (sp_scrap has no skin rows: not in Ids.SPECIALS), State nextSpecial nil (COMING SOON)
--   R2 not owned: 'new', the special to the crate + cash in ONE write, specials entry made
--   R3 owned and held: 'star' (+1 star, no crate entry, a second Roo NEVER granted), pads settled first; the income rises 25%
--   R4 four stars: 'full' = an Epic of the best zone to the crate (card kind 'boss'), stars stay 4
--   R5 sold: 'back' = the special back to the crate with its stars
--   R6 shown = granted: a sale between quote and claim answers 'stale', nothing granted, a new quote says 'back'
--   R7 two entries (sp_scrap put into Ids.SPECIALS for the run, RED_PANDA on): week arithmetic, nextSpecial / nextOwned, HFB_Day7Week;
--      RED_PANDA off drops it again
--   R8 flag off (HFB_Flag_DAY7_ROTATION off): the M6 day 7 exactly (no new card or State field; Roo to the crate even when owned)
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Session, Income, Carry, Ids = L.Config, L.Session, L.Income, L.Carry, L.Ids
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local Rewards = require(SSS.Systems.Rewards)
local T = Rewards._test
local s = L.s
local function j(v) local ok, r = pcall(HttpService.JSONEncode, HttpService, v); return ok and r or tostring(v) end

local ctx = L.begin("Rotation", ARGS)
local p = ctx.p
local onStandIn = Config.Data.STORE_BASE == "GateStandIn" or Session.state(p) == "temp"
if not L.check(ctx, "runs on the stand-in (or temp) profile, never the manager's", onStandIn, "store=" .. tostring(Config.Data.STORE_BASE)) then
	L.finish(ctx)
	return
end
local SP = Ids.SPECIAL
local rw = Session.claim("Rewards")
local tut = Session.claim("Tutorial")
local function prof() return Session.get(p) end
local function count(list, id) local n = 0; for _, b in ipairs(list) do if b.creatureId == id then n += 1 end end; return n end
local D = 40000
local function atDay7(weeks)
	D += 2
	L.hook(ctx, "DailyDay", D)
	Session.mutate(p, function(x) x.daily = { lastDay = D - 1, nextIndex = 7, weeks = weeks } end, rw)
	task.wait(0.05)
end
local function setSpecial(id, v) Session.mutate(p, function(x) x.specials[id] = v end, rw); task.wait(0.05) end
local function setCrate(list) Session.mutate(p, function(x) x.crate = list end); task.wait(0.05) end
-- one claim; counts the writes that touched the track
local function claim()
	local q = Rewards.quote(p)
	local real = Session.mutate
	local writes = 0
	Session.mutate = function(pl, fn, tok)
		return real(pl, function(x)
			local ld = x.daily.lastDay
			fn(x)
			if x.daily.lastDay ~= ld then writes += 1 end
		end, tok)
	end
	local ok, r = pcall(T.claimDaily, p, { quoteKey = q.quoteKey })
	Session.mutate = real
	return (if ok then r else { ok = false, reason = tostring(r) }), q, writes
end

if Carry.get(p) then Carry.lose(p, "check") end
L.hook(ctx, "Wipe", true)
task.wait(0.5)
L.passesOff(ctx)
Session.mutate(p, function(q) q.tutorialDone = true; q.tutorialStep = 14 end, tut)
task.wait(0.1)

-- R1
local active = Rewards.day7Active()
-- M7.5 (M75-PANDA rebase): R1 reads the build as it is. Before the M75-PANDA-JOIN merge sp_scrap is not in Ids.SPECIALS (no skin rows):
-- the list is Champ Roo alone. After it, with RED_PANDA on (Studio), the panda is the second entry and next week (weeks 0 -> 1) is the panda.
local scrapLive = table.find(Ids.SPECIALS, "sp_scrap") ~= nil and Config.Features.on("RED_PANDA")
if scrapLive then
	L.check(ctx, "R1a DAY7_ROTATION on in Studio; sp_scrap joined Ids.SPECIALS and RED_PANDA is on: the active list is { sp_champ, sp_scrap }", Rewards.rotationOn() and j(active) == j({ "sp_champ", "sp_scrap" }), j(active))
	local st = Rewards.state(p)
	L.check(ctx, "R1b State: nextSpecial sp_scrap (the NEXT WEEK card shows the panda), nextOwned false", st and st.nextSpecial == "sp_scrap" and st.nextOwned == false, st and j({ st.nextSpecial, st.nextOwned }))
else
	L.check(ctx, "R1a DAY7_ROTATION on in Studio; the active list is { sp_champ } (sp_scrap has no skin rows: not in Ids.SPECIALS)", Rewards.rotationOn() and j(active) == j({ "sp_champ" }), j(active))
	local st = Rewards.state(p)
	L.check(ctx, "R1b State: nextSpecial nil (the NEXT WEEK card says COMING SOON), nextOwned false (W2 merge: the card draws on nextOwned ~= nil)", st and st.nextSpecial == nil and st.nextOwned == false, st and j({ st.nextSpecial, st.nextOwned }))
end
-- R2..R6 are Champ Roo's rules: they run with the rotation held to Roo alone (RED_PANDA off) so a two-entry list does not move the week
if scrapLive then L.hook(ctx, "Flag_RED_PANDA", "off"); task.wait(0.1) end

-- R2 new
atDay7(0)
local cash0 = prof().cash
local r, q, w = claim()
local c7 = q.cards[7]
L.check(ctx, "R2a card 7: kind special, special sp_champ, give 'new', stars 0, creatureId sp_champ", c7.kind == "special" and c7.special == SP and c7.give == "new" and c7.stars == 0 and c7.creatureId == SP, j(c7))
L.check(ctx, "R2b claim: ok, ONE write, one Champ Roo in the crate, the cash, specials.sp_champ { got, stars 0 }; Result give 'new'",
	r.ok and w == 1 and count(prof().crate, SP) == 1 and prof().cash - cash0 == c7.cash and type(prof().specials[SP]) == "table" and prof().specials[SP].stars == 0 and r.give == "new" and r.uid ~= nil, j(r))

-- R3 star (Roo in the crate), then on a spot
atDay7(1)
cash0 = prof().cash
local crateN = #prof().crate
r, q, w = claim()
c7 = q.cards[7]
L.check(ctx, "R3a owned and in the crate: card give 'star', stars 1", c7.give == "star" and c7.stars == 1 and c7.creatureId == SP, j(c7))
L.check(ctx, "R3b claim: ONE write, stars 1, NO second Roo (crate unchanged), the cash; Result give 'star', no uid",
	r.ok and w == 1 and prof().specials[SP].stars == 1 and #prof().crate == crateN and count(prof().crate, SP) == 1 and prof().cash - cash0 == c7.cash and r.give == "star" and r.uid == nil, j(r))
-- on a spot: pads settle at the old rate, income x1.25 per star
setCrate({})
L.hook(ctx, "GrantBoss", SP .. ",to=1")
task.wait(0.4)
local b1 = prof().bosses[1]
local before = b1 and Income.rate(prof(), b1, 1)
atDay7(2)
r = claim()
local after = prof().bosses[1] and Income.rate(prof(), prof().bosses[1], 1)
L.check(ctx, "R3c on a spot: give 'star', stars 2, still one Roo; its income x1.5 / x1.25 = 1.2 of before", r.ok and r.give == "star" and prof().specials[SP].stars == 2
	and count(prof().bosses, SP) + count(prof().crate, SP) == 1 and before and after and math.abs(after / before - 1.5 / 1.25) < 1e-6, s(before) .. " -> " .. s(after))

-- R4 full
setSpecial(SP, { got = prof().specials[SP].got, stars = 4 })
Session.addZoneBeaten(p, 3)
task.wait(0.1)
atDay7(3)
crateN = #prof().crate
r, q, w = claim()
c7 = q.cards[7]
L.check(ctx, "R4a four stars: card kind 'boss', give 'full', creatureId = the Epic of the best zone (z3_t4), tier 4, stars 4", c7.kind == "boss" and c7.give == "full" and c7.creatureId == "z3_t4" and c7.tier == 4 and c7.stars == 4, j(c7))
local last = prof().crate[#prof().crate]
L.check(ctx, "R4b claim: ONE write, z3_t4 level 1 to the crate (no BOUGHT mark), no Roo, stars stay 4", r.ok and w == 1 and #prof().crate == crateN + 1 and last.creatureId == "z3_t4" and last.level == 1 and last.bought == nil
	and count(prof().crate, SP) == 0 and prof().specials[SP].stars == 4 and r.give == "full", j(r))

-- R5 sold -> back
Session.mutate(p, function(x) local keep = {}; for _, b in ipairs(x.bosses) do if b.creatureId ~= SP then table.insert(keep, b) end end; x.bosses = keep end)
setSpecial(SP, { got = prof().specials[SP].got, stars = 2 })
atDay7(4)
r, q, w = claim()
c7 = q.cards[7]
L.check(ctx, "R5 sold (none held, specials.got set): give 'back' with its 2 stars; the claim puts ONE Roo in the crate, stars still 2",
	c7.give == "back" and c7.stars == 2 and r.ok and w == 1 and count(prof().crate, SP) == 1 and prof().specials[SP].stars == 2 and r.give == "back", j(c7))

-- R6 stale: quoted 'star', then sold before the claim
atDay7(5)
local q6 = Rewards.quote(p)
setCrate({})
local crate6, cash6, ld6 = #prof().crate, prof().cash, prof().daily.lastDay
local r6 = T.claimDaily(p, { quoteKey = q6.quoteKey })
local q6b = Rewards.quote(p)
L.check(ctx, "R6 quoted 'star', the Roo sold before the claim: 'stale', nothing granted (crate, cash, track), the new quote says 'back'",
	q6.cards[7].give == "star" and r6.ok == false and r6.reason == "stale" and #prof().crate == crate6 and prof().cash == cash6 and prof().daily.lastDay == ld6 and q6b.cards[7].give == "back", j(r6))
-- an edited quote in memory is refused too
q6b.cards[7].give = "new"
local r6b = T.claimDaily(p, { quoteKey = q6b.quoteKey })
L.check(ctx, "R6b a quote edited in memory ('back' -> 'new') is refused 'stale'", r6b.ok == false and r6b.reason == "stale")

-- R7 two entries
workspace:SetAttribute("HFB_Flag_RED_PANDA", nil) -- M7.5: R1's hold on Roo alone ends here (no-op before the join merge)
task.wait(0.1)
local hadScrap = table.find(Ids.SPECIALS, "sp_scrap") ~= nil
if not hadScrap then table.insert(Ids.SPECIALS, "sp_scrap") end
local okR7, errR7 = pcall(function()
	L.check(ctx, "R7a RED_PANDA on (Studio) and sp_scrap given skin rows for the run: active = { sp_champ, sp_scrap }", j(Rewards.day7Active()) == j({ "sp_champ", "sp_scrap" }), j(Rewards.day7Active()))
	L.hook(ctx, "Day7Week", 1)
	task.wait(0.1)
	local d1 = Rewards.day7Of(prof(), 1)
	L.hook(ctx, "Day7Week", 2)
	task.wait(0.1)
	local d2 = Rewards.day7Of(prof(), 1)
	L.check(ctx, "R7b week 1 (HFB_Day7Week 1) = sp_scrap, 'new', next sp_champ owned; week 2 = sp_champ, next sp_scrap not owned ('???')",
		d1.special == "sp_scrap" and d1.give == "new" and d1.nextSpecial == "sp_champ" and d1.nextOwned == true and d2.special == SP and d2.nextSpecial == "sp_scrap" and d2.nextOwned == false, j({ d1, d2 }))
	local st2 = Rewards.state(p)
	L.check(ctx, "R7c State: nextSpecial sp_scrap, nextOwned false", st2.nextSpecial == "sp_scrap" and st2.nextOwned == false, j({ st2.nextSpecial, st2.nextOwned }))
	L.hook(ctx, "Day7Week", -5)
	task.wait(0.05)
	local dBad = Rewards.day7Weeks(prof())
	L.hook(ctx, "Flag_RED_PANDA", "off")
	task.wait(0.1)
	L.check(ctx, "R7d a bad HFB_Day7Week (-5) is ignored (daily.weeks read); RED_PANDA off: active { sp_champ } again, nextSpecial nil",
		dBad == prof().daily.weeks and j(Rewards.day7Active()) == j({ "sp_champ" }) and Rewards.day7Of(prof(), 1).nextSpecial == nil, dBad)
	workspace:SetAttribute("HFB_Flag_RED_PANDA", nil)
	workspace:SetAttribute("HFB_Day7Week", nil)
end)
if not hadScrap then table.remove(Ids.SPECIALS, table.find(Ids.SPECIALS, "sp_scrap")) end
L.check(ctx, "R7 ran to the end; Ids.SPECIALS restored", okR7 and (table.find(Ids.SPECIALS, "sp_scrap") ~= nil) == hadScrap, errR7)

-- R8 flag off = M6
L.hook(ctx, "Flag_DAY7_ROTATION", "off")
task.wait(0.2)
setCrate({ { uid = "rot-roo", creatureId = SP, level = 1 } }) -- one Roo held (R6 sold the last)
atDay7(6)
local held = count(prof().crate, SP) + count(prof().bosses, SP)
local st8 = Rewards.state(p)
r, q, w = claim()
c7 = q.cards[7]
L.check(ctx, "R8a off: State has no nextSpecial / nextOwned; card 7 is the M6 card (kind special, sp_champ, no give / special / stars)",
	st8.nextSpecial == nil and st8.nextOwned == nil and c7.kind == "special" and c7.creatureId == SP and c7.give == nil and c7.special == nil and c7.stars == nil, j(c7))
L.check(ctx, "R8b off: the claim is M6 (Roo to the crate even though one is owned: gap G5 open while off); Result has no give",
	held >= 1 and r.ok and count(prof().crate, SP) + count(prof().bosses, SP) == held + 1 and r.give == nil and r.creatureId == SP, j(r))
workspace:SetAttribute("HFB_Flag_DAY7_ROTATION", nil)
task.wait(0.1)

workspace:SetAttribute("HFB_DailyDay", nil)
L.hook(ctx, "Wipe", true)
task.wait(0.5)
L.finish(ctx)
