if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- SaveFix (M6-SAVE-FIX, data-engineer, 2026-11-29; team/verification/m6-save-fix.md; audit A1, A2, A3). EDIT MODE, headless:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/SaveFix.lua")
-- STAND-IN STORE ONLY: every profile here is a stand-in (user ids -9101..-9301, the in-memory store, never a DataStore), and
-- Config.Data.STORE_BASE is pointed at "SaveFixCheck" for the run (so the AgentGuard, which only guards "Players", does not turn the
-- stand-ins into temp profiles). The manager's profile is never loaded, read or written. Roblox's purchase dialog and price lookup
-- are replaced by stubs (Shop.setPromptFn, Shop.setInfoFn) for the whole run and restored after.
--   A1  the join-during-leave race: 8 plots filled by stand-ins; a ninth joiner with no free plot waits and gets "full"; one stand-in
--       leaves with its final write HELD (Store.failNext x2 -> 1 + 2 s backoff, then the SlowSave hook 2 s); a joiner waiting during
--       that leave owns the freed plot BEFORE the write returns, and the write still saves and releases the lock; the release runs
--       after the leaving hooks and before the write (profile still there, lock still in the record); a leaver still loading frees its
--       plot at once; a joiner who leaves while waiting takes nothing.
--   A2  a stand-in whose profile is not saving (temp, then leaving): Shop.Buy of a product -> 'notSaving', no prompt call; Shop.prompt
--       refuses a product; a pass still prompts; ProcessReceipt answers NotProcessedYet and grants nothing; back to live: granted once.
--   A3  the price cache: a passing lookup (123) is cached (a second read makes no call); a failing lookup is tried PRICE_TRIES times and
--       stays absent (the client keeps the skin's fallback); an answer with no price is not retried; Shop.Prices is in Net with a rate;
--       the client seam (Controllers/Shop._onPrices -> Ui/Shop.price) shows 123 and the skin fallback for the failed key.
-- Expected: 0 FAIL (the summary line prints the count; 32 PASS when every row runs).
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SP = game:GetService("StarterPlayer")
local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s SaveFix %s%s"):format(ok and "PASS" or "FAIL", label, detail ~= nil and (" | " .. tostring(detail)) or ""))
end

local Config = require(RS.Shared.Config)
local Ids = require(RS.Shared.Ids)
local Net = require(RS.Shared.Net)
local Session = require(SSS.Data.Session)
local Store = require(SSS.Data.Store)
local Plots = require(SSS.Systems.Plots)
local Shop = require(SSS.Systems.Shop)
local Receipts = require(SSS.Systems.Receipts)
local T = Session._test
local seam = Plots.seam

local guard = workspace:GetAttribute("HFB_AgentGuard")
check("0a the AgentGuard is armed (the manager's profile cannot load)", type(guard) == "number" and guard > os.time(), guard)
check("0b Studio env and the Studio seams exist", Config.Env == "Studio" and T ~= nil and seam ~= nil and type(T.assignPlot) == "function")
local plotsRoot = workspace:FindFirstChild("Plots")
local allPlots = {}
for _, m in ipairs(plotsRoot and plotsRoot:GetChildren() or {}) do
	if m:IsA("Model") and typeof(m:GetAttribute("PlotId")) == "number" then table.insert(allPlots, m) end
end
local ownedBefore = 0
for _, m in ipairs(allPlots) do if (m:GetAttribute("OwnerUserId") or 0) ~= 0 then ownedBefore += 1 end end
check("0c 8 plots, none owned before the run", #allPlots == 8 and ownedBefore == 0, ("%d plots, %d owned"):format(#allPlots, ownedBefore))
if fail > 0 then
	print(("SaveFix summary: %d PASS, %d FAIL (stopped before any profile: preconditions)"):format(pass, fail))
	error("SaveFix: preconditions failed", 0)
end

-- run-time overrides (restored at the end)
local saved = {
	base = Config.Data.STORE_BASE, wait = Config.Data.PLOT_WAIT_S, poll = Config.Data.PLOT_POLL_S, gap = Config.Data.LOAD_GAP_S,
	takeLock = Config.Data.STUDIO_TAKE_LOCK_ON_JOIN, tries = Config.Shop.PRICE_TRIES, backoff = Config.Shop.PRICE_BACKOFF_S,
}
Config.Data.STORE_BASE = "SaveFixCheck"
Config.Data.PLOT_POLL_S = 0.05
Config.Data.LOAD_GAP_S = 0.5
Config.Shop.PRICE_BACKOFF_S = { 0.05, 0.05, 0.05 }
local stands, fakes = {}, {}
local prompts = {}
Shop.setPromptFn(function(pl, kind, id) table.insert(prompts, { userId = pl.UserId, kind = kind, id = id }) end)

local function lockOf(userId)
	local ok, rec = T.rawRead(userId)
	return ok and type(rec) == "table" and rec.lock ~= nil
end

local ok, err = pcall(function()
	-- ------------------------------------------------------------------------------------------------ A1
	for i = 1, 8 do table.insert(stands, seam.addPlayer(-9100 - i)) end
	local owned = 0
	for _, m in ipairs(allPlots) do if (m:GetAttribute("OwnerUserId") or 0) < 0 then owned += 1 end end
	check("A1.1 8 stand-ins own the 8 plots, each profile live (the stand-in store)", owned == 8 and Session.state(stands[1]) == "live" and Session.isSaving(stands[1]), owned)

	local J0 = { UserId = -9200, Name = "SaveFixFull" }
	table.insert(fakes, J0)
	Config.Data.PLOT_WAIT_S = 0.5
	local t0 = os.clock()
	local st0 = T.assignPlot(J0)
	local dt0 = os.clock() - t0
	check("A1.2 a joiner with no plot free and no leave waits PLOT_WAIT_S, then 'full' (the kick path), owning nothing", st0 == "full" and T.plotOf(J0) == nil and dt0 >= 0.45 and dt0 < 2, ("%s after %.2f s"):format(st0, dt0))

	-- the race: stand 1 leaves with its final write held; a joiner arrives at the same moment
	local leaver = stands[1]
	local leaverPlot = Plots.of(leaver)
	Config.Data.PLOT_WAIT_S = 15
	Store.failNext(Store.key(leaver.UserId), 2) -- the final write's first two tries error: 1 s + 2 s backoff, then it lands
	local J = { UserId = -9201, Name = "SaveFixJoiner" }
	table.insert(fakes, J)
	local leaveStatus, leaveDone, joinStatus, joinAt = nil, nil, nil, nil
	local tr = os.clock()
	task.spawn(function()
		leaveStatus = seam.removePlayer(leaver)
		leaveDone = os.clock()
	end)
	task.spawn(function()
		joinStatus = T.assignPlot(J)
		joinAt = os.clock()
	end)
	local tw = os.clock()
	while (leaveDone == nil or joinAt == nil) and os.clock() - tw < 20 do task.wait(0.05) end
	stands[1] = nil
	check("A1.3 the joiner got a plot ('ok') and it is the leaver's plot, owned by the joiner", joinStatus == "ok" and T.plotOf(J) == leaverPlot and leaverPlot ~= nil and leaverPlot:GetAttribute("OwnerUserId") == J.UserId, ("%s plot=%s owner=%s"):format(tostring(joinStatus), tostring(leaverPlot and leaverPlot.Name), tostring(leaverPlot and leaverPlot:GetAttribute("OwnerUserId"))))
	check("A1.4 the joiner had it BEFORE the leaver's held write returned (no wait on the save)", joinAt ~= nil and leaveDone ~= nil and joinAt < leaveDone and joinAt - tr < 1, ("join at +%.2f s, write done at +%.2f s"):format((joinAt or 0) - tr, (leaveDone or 0) - tr))
	check("A1.5 the write really was held (>= 2.5 s) and still saved; the lock is released in the record", leaveStatus == "saved" and leaveDone ~= nil and leaveDone - tr >= 2.5 and not lockOf(leaver.UserId), ("%s after %.2f s, lock=%s"):format(tostring(leaveStatus), (leaveDone or 0) - tr, tostring(lockOf(leaver.UserId))))

	-- the same race on the SlowSave hook (what the gate's two-client real-play row uses)
	local leaver2 = stands[2]
	local plot2 = Plots.of(leaver2)
	local J2 = { UserId = -9202, Name = "SaveFixJoiner2" }
	table.insert(fakes, J2)
	workspace:SetAttribute("HFB_SlowSave", 2)
	local l2Done, j2At, l2Status, j2Status = nil, nil, nil, nil
	local tr2 = os.clock()
	task.spawn(function() l2Status = seam.removePlayer(leaver2); l2Done = os.clock() end)
	task.spawn(function() j2Status = T.assignPlot(J2); j2At = os.clock() end)
	local tw2 = os.clock()
	while (l2Done == nil or j2At == nil) and os.clock() - tw2 < 20 do task.wait(0.05) end
	workspace:SetAttribute("HFB_SlowSave", nil)
	stands[2] = nil
	check("A1.6 SlowSave 2 s: the joiner owns the freed plot before the slow write returns; the write saves", j2Status == "ok" and T.plotOf(J2) == plot2 and j2At ~= nil and l2Done ~= nil and j2At < l2Done and l2Done - tr2 >= 1.9 and l2Status == "saved", ("join +%.2f s, write +%.2f s, %s"):format((j2At or 0) - tr2, (l2Done or 0) - tr2, tostring(l2Status)))

	-- ordering: the release runs after the leaving hooks and before the final write (a direct leave of a session with no plot)
	local F = Session.standIn(-9150)
	table.insert(fakes, F)
	local at = nil
	local st3 = T.leave(F, "check", function()
		local S = T.session(F)
		at = { prof = Session.get(F) ~= nil, lock = lockOf(F.UserId), leaving = S ~= nil and S.leaving == true, leftAt = (Session.get(F) or {}).leftAt }
	end)
	check("A1.7 release ran once, after the hooks (leaving, leftAt set) and BEFORE the write (profile present, lock still in the record)", at ~= nil and at.prof and at.lock and at.leaving and type(at.leftAt) == "number" and at.leftAt > 0, at and ("prof=%s lock=%s leaving=%s leftAt=%s"):format(tostring(at.prof), tostring(at.lock), tostring(at.leaving), tostring(at.leftAt)) or "release never ran")
	check("A1.8 ... and that leave saved and released the lock", st3 == "saved" and not lockOf(F.UserId), st3)

	-- a leaver whose own load is still running frees its plot at once (the leave then waits for the load, as before)
	local G = { UserId = -9160, Name = "SaveFixLoading", Parent = nil }
	table.insert(fakes, G)
	Store.failNext(Store.key(G.UserId), 2) -- the first load try: 1 s + 2 s backoff before it lands
	task.spawn(function() T.join(G) end)
	task.wait(0.2)
	local loadingAtLeave = Session.state(G)
	local relAt, gDone, gStatus = nil, nil, nil
	local tg = os.clock()
	task.spawn(function()
		gStatus = T.leave(G, "check", function() relAt = os.clock() end)
		gDone = os.clock()
	end)
	local twg = os.clock()
	while gDone == nil and os.clock() - twg < 15 do task.wait(0.05) end
	check("A1.9 a leaver still loading: the release runs at once (< 0.3 s), the leave still ends with its write", loadingAtLeave == "loading" and relAt ~= nil and relAt - tg < 0.3 and gDone ~= nil and (gStatus == "saved" or string.sub(tostring(gStatus), 1, 9) == "notSaving"), ("state=%s release +%.2f s, %s at +%.2f s"):format(tostring(loadingAtLeave), (relAt or 99) - tg, tostring(gStatus), (gDone or 0) - tg))

	-- a joiner who leaves while it waits takes nothing
	local K = { UserId = -9203, Name = "SaveFixGone" }
	table.insert(fakes, K)
	Config.Data.PLOT_WAIT_S = 10
	local kStatus = nil
	task.spawn(function() kStatus = T.assignPlot(K) end)
	task.wait(0.3)
	K.gone = true
	local twk = os.clock()
	while kStatus == nil and os.clock() - twk < 3 do task.wait(0.05) end
	check("A1.10 a joiner gone while waiting returns 'gone' and owns no plot", kStatus == "gone" and T.plotOf(K) == nil, kStatus)

	-- ------------------------------------------------------------------------------------------------ A2
	local P = stands[3]
	local S = T.session(P)
	local p0 = #prompts
	local cash0 = Session.get(P).cash
	S.state, S.saving = "temp", false
	check("A2.0 the stand-in is not saving (temp)", Session.isSaving(P) == false)
	local r1 = Shop.buy(P, { key = "product_cash_small" })
	check("A2.1 Shop.Buy of a cash pack while not saving -> 'notSaving', no prompt", r1 == "notSaving" and #prompts == p0, ("%s prompts+%d"):format(tostring(r1), #prompts - p0))
	local r2 = Shop.buy(P, { key = "product_spin_1" })
	check("A2.2 Shop.Buy of a spin bundle while not saving -> 'notSaving', no prompt", r2 == "notSaving" and #prompts == p0, r2)
	check("A2.3 Shop.prompt itself refuses a product while not saving (any other caller)", Shop.prompt(P, "product_cash_medium") == false and #prompts == p0)
	local passOk = Shop.prompt(P, "pass_2x_cash")
	check("A2.4 a pass still prompts while not saving (Roblox owns it; read on every join)", passOk == true and #prompts == p0 + 1 and prompts[#prompts].kind == "pass", passOk)
	local pr = Shop.promptOpen(P)
	if pr then Shop.promptClosed(P, pr.id, false) end
	local pid = "savefix-" .. tostring(math.random(1e6))
	local rc = { PlayerId = P.UserId, ProductId = Shop.id("product_spin_1"), PurchaseId = pid, CurrencySpent = 0 }
	local t0k = Session.get(P).spinTickets
	local d1 = Receipts.process(rc, { player = P, key = "product_spin_1" })
	check("A2.5 ProcessReceipt on the temp profile -> NotProcessedYet, nothing granted", d1 == Enum.ProductPurchaseDecision.NotProcessedYet and Session.get(P).spinTickets == t0k and not table.find(Session.get(P).purchases, pid), tostring(d1))
	S.state, S.saving, S.leaving = "live", true, true
	local d2 = Receipts.process(rc, { player = P, key = "product_spin_1" })
	local r3 = Shop.buy(P, { key = "product_cash_small" })
	check("A2.6 a leaving profile: NotProcessedYet and Buy 'notSaving'", d2 == Enum.ProductPurchaseDecision.NotProcessedYet and r3 == "notSaving" and #prompts == p0 + 1, ("%s %s"):format(tostring(d2), tostring(r3)))
	S.leaving = false
	local d3 = Receipts.process(rc, { player = P, key = "product_spin_1" })
	local d4 = Receipts.process(rc, { player = P, key = "product_spin_1" })
	check("A2.7 back to live: the same receipt is granted once (tickets +1), again -> PurchaseGranted with nothing more", d3 == Enum.ProductPurchaseDecision.PurchaseGranted and d4 == Enum.ProductPurchaseDecision.PurchaseGranted and Session.get(P).spinTickets == t0k + 1, ("%s %s tickets %d->%d"):format(tostring(d3), tostring(d4), t0k, Session.get(P).spinTickets))
	check("A2.8 cash untouched by the refusals", Session.get(P).cash == cash0)
	check("A2.9 the refusal is counted (Shop.stats.refused.notSaving >= 3)", (Shop.stats.refused.notSaving or 0) >= 3, Shop.stats.refused.notSaving)

	-- ------------------------------------------------------------------------------------------------ A3
	Shop._resetPrices()
	local GOOD, BAD, OFF = "pass_2x_cash", "product_cash_small", "product_cash_medium"
	local calls = { [GOOD] = 0, [BAD] = 0, [OFF] = 0 }
	local byId = { [Shop.id(GOOD)] = GOOD, [Shop.id(BAD)] = BAD, [Shop.id(OFF)] = OFF }
	Shop.setInfoFn(function(kind, id)
		local key = byId[id]
		if key then calls[key] += 1 end
		if key == GOOD then return { PriceInRobux = 123 } end
		if key == OFF then return { PriceInRobux = nil, IsForSale = false } end
		error("stub: lookup failed")
	end)
	check("A3.0 the three test keys have ids", Shop.id(GOOD) > 0 and Shop.id(BAD) > 0 and Shop.id(OFF) > 0)
	local v1 = Shop.readPrice(GOOD)
	local v1b = Shop.readPrice(GOOD)
	check("A3.1 a passing lookup: 123, cached (the second read makes no call)", v1 == 123 and v1b == 123 and calls[GOOD] == 1 and Shop.cachedPrice(GOOD) == 123, ("%s calls=%d"):format(tostring(v1), calls[GOOD]))
	local tb = os.clock()
	local v2 = Shop.readPrice(BAD)
	check("A3.2 a failing lookup: tried PRICE_TRIES times with the backoff, then nil and not cached", v2 == nil and calls[BAD] == Config.Shop.PRICE_TRIES and Shop.cachedPrice(BAD) == nil and os.clock() - tb >= 0.1, ("calls=%d in %.2f s"):format(calls[BAD], os.clock() - tb))
	local v3 = Shop.readPrice(OFF)
	check("A3.3 an answer with no price (off sale): one call, nil", v3 == nil and calls[OFF] == 1)
	local pl = Shop.pricesPayload()
	check("A3.4 the payload holds only the read key", type(pl.prices) == "table" and pl.prices[GOOD] == 123 and pl.prices[BAD] == nil and pl.prices[OFF] == nil)
	local sp = Net.FAMILIES.Shop.Prices
	check("A3.5 Shop.Prices is in Net: both ways, a payload comment, rate 1", sp ~= nil and sp.dir == "both" and type(sp.payload) == "string" and #sp.payload > 10 and Net.rateFor("Shop", "Prices") == 1)
	-- the client seam (edit mode: the modules are required here, no LocalPlayer needed for these two functions)
	local okC, errC = pcall(function()
		local Ctl = require(SP.StarterPlayerScripts.Controllers.Shop)
		local UiShop = require(SP.StarterPlayerScripts.Ui.Shop)
		local N = require(RS.Shared.Skin).Names
		Ctl._onPrices(pl)
		local a, b = UiShop.price(GOOD), UiShop.price(BAD)
		check("A3.6 client: the read price on the button (123); the failed key keeps the skin fallback", a == 123 and b == N.ui.prices[BAD], ("%s / %s (skin %s)"):format(tostring(a), tostring(b), tostring(N.ui.prices[BAD])))
		Ctl._onPrices({ prices = { [GOOD] = -5, nope = 9 } })
		check("A3.7 client: a bad payload value or unknown key is dropped (the fallback shows)", UiShop.price(GOOD) == N.ui.prices[GOOD])
		Ctl._onPrices({ prices = {} })
	end)
	if not okC then check("A3.6 client seam ran", false, tostring(errC)) end
end)
if not ok then check("the check ran to the end", false, tostring(err)) end

-- ---------------------------------------------------------------- cleanup (always)
pcall(function()
	workspace:SetAttribute("HFB_SlowSave", nil)
	for _, st in pairs(stands) do
		local S = T.session(st)
		if S then S.state, S.saving, S.leaving = "live", true, false end
		pcall(seam.removePlayer, st)
	end
	for _, f in ipairs(fakes) do
		pcall(T.releasePlot, f)
		if T.session(f) then pcall(T.leave, f, "cleanup") end
	end
end)
Shop.setPromptFn(nil)
Shop.setInfoFn(nil)
Shop._resetPrices()
Config.Data.STORE_BASE = saved.base
Config.Data.PLOT_WAIT_S, Config.Data.PLOT_POLL_S, Config.Data.LOAD_GAP_S = saved.wait, saved.poll, saved.gap
Config.Data.STUDIO_TAKE_LOCK_ON_JOIN = saved.takeLock
Config.Shop.PRICE_TRIES, Config.Shop.PRICE_BACKOFF_S = saved.tries, saved.backoff
local ownedAfter = 0
for _, m in ipairs(allPlots) do if (m:GetAttribute("OwnerUserId") or 0) ~= 0 then ownedAfter += 1 end end
check("Z every plot free again, SlowSave cleared, the store base back", ownedAfter == 0 and workspace:GetAttribute("HFB_SlowSave") == nil and Config.Data.STORE_BASE == saved.base, ("%d owned, base %s"):format(ownedAfter, tostring(Config.Data.STORE_BASE)))
print(("SaveFix summary: %d PASS, %d FAIL"):format(pass, fail))
