if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-UPG-3 (live v841, the manager: "when my wife clicks upgrade it just says 'cash pack prices have been updated' and doesn't let her purchase"
-- ... "carry speed has a button to upgrade but its full. paid vault too"): the Upgrades panel of a client that MISSED the join's Upgrades.State.
-- Edit mode, studio lock held, after a sync:   require(game.ServerStorage.DevSync:Clone()).run("checks/UpgradesStaleUi.lua")
-- The remotes are replaced by Upgrades._sender, wired to a stand-in server that answers Upgrades.Buy exactly as Systems/Training.buy does
-- (cap first, then 'stale' with the server's level, else ok with level + 1) from its own level table. No profile is touched.
--   A. the bug, reproduced: no State ever reached the panel (every row drawn at level 1); the server never sends a State (the old code's
--      behaviour for an unchanged state). A tap on Steady Hands (server level 3): refused 'stale' -> the toast is the upgrades' line, not the
--      shop's; the next tap buys (expect = 3). Carry Speed and Pad Vault (server: max): a tap -> 'cap' -> the row shows MAX, no buy button.
--   B. the State request: opening the panel with no State sends Upgrades.State {} once (not twice inside the gap); with the server answering
--      it, every row shows the server's level before any tap, and the first tap on every buyable track succeeds.
--   C. a State already in hand: opening sends no request.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Counters = require(Ui.Counters)
local Toasts = require(Ui.Toasts)
local Upgrades = require(Ui.Upgrades)
local Config = require(ReplicatedStorage.Shared.Config)
local Ids = require(ReplicatedStorage.Shared.Ids)
local Skin = require(ReplicatedStorage.Shared.Skin)
local N = Skin.Names

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
		print("UpgradesStaleUi: PASS " .. what)
	else
		failed += 1
		print(("UpgradesStaleUi: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end

local NEW = Ids.UPGRADE_TRACKS_NEW
local T = Config.Training.TRACKS
local srv = {} -- the stand-in server's levels
local answerRequests = false
local sent = {}
local toasts = {}

local function statePayload()
	local levels, nxt = {}, {}
	for _, t in ipairs(NEW) do
		levels[t] = srv[t]
		local c = Config.Training.cost(t, srv[t])
		if c then nxt[t] = c end
	end
	return { levels = levels, next = nxt, hidden = {}, affordable = true }
end

-- Systems/Training.buy's order for the checks that matter here (bad, cap, stale, ok); cash is always enough
local function serverBuy(payload)
	local track, expect = payload.track, payload.expect
	local level = srv[track]
	if level == nil then
		return { track = track, ok = false, reason = "bad" }
	end
	if level >= T[track].max or Config.Training.cost(track, level) == nil then
		return { track = track, ok = false, reason = "cap", level = level }
	end
	if expect ~= nil and expect ~= level then
		return { track = track, ok = false, reason = "stale", level = level }
	end
	srv[track] = level + 1
	return { track = track, ok = true, level = level + 1 }
end

local origShow = Toasts.show
local ok, err = pcall(function()
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" then g:Destroy() end
	end
	pcall(function() Hud.destroy() end)
	Kit.forceMotion(true)
	Hud.build(StarterGui, { viewport = Vector2.new(874, 402), mouse = false })
	Toasts.build(Hud.root())
	Upgrades.build()
	Upgrades._noGamepad = true
	Toasts.show = function(text, kind, life)
		table.insert(toasts, text)
		return origShow(text, kind, life)
	end
	Upgrades._sender = function(family, name, payload)
		table.insert(sent, { family = family, name = name, payload = payload })
		if family == "Upgrades" and name == "Buy" then
			task.defer(Upgrades.onResult, serverBuy(payload))
		elseif family == "Upgrades" and name == "State" and answerRequests then
			task.defer(Upgrades.onState, statePayload())
			task.defer(Upgrades.onBagState, { tier = 1, strengthLevel = 1, speedLevel = 1, nextStrengthCost = Config.Bag.nextStrengthCost(1), nextSpeedCost = Config.Bag.nextSpeedCost(1) }) -- Training.requestState sends Bag.State too
		end
	end
	local function tap(track)
		local r = Upgrades.parts().rows[track]
		assert(r, "no row for " .. track)
		for _, fn in ipairs(r.price.callbacks) do fn() end
	end
	local function lastBuy()
		for i = #sent, 1, -1 do
			if sent[i].family == "Upgrades" and sent[i].name == "Buy" then return sent[i] end
		end
		return nil
	end
	local function settle()
		task.wait(0.7) -- the Result (deferred) and the press lock (0.6 s)
	end
	local function rowMax(track)
		local r = Upgrades.parts().rows[track]
		return r ~= nil and r.maxTag.Visible == true and r.price.root.Visible == false
	end
	local function cashFeed()
		Counters.setCash(1e15)
		Upgrades.onProfile({ cash = 1e15 })
		Upgrades.onBagState({ tier = 1, strengthLevel = 1, speedLevel = 1, nextStrengthCost = Config.Bag.nextStrengthCost(1), nextSpeedCost = Config.Bag.nextSpeedCost(1) })
	end

	-- A. the bug: no State ever, no State answers
	srv = { walk = 4, carry = T.carry.max, focus = 3, hearts = 2, mult = 5, cash = 1, vault = T.vault.max }
	answerRequests = false
	Upgrades._resetAsk()
	cashFeed()
	Upgrades.open()
	task.wait(0.5)
	check(Upgrades.isOpen(), "A: the panel opens with no State")
	check(not rowMax("carry") and not rowMax("vault"), "A: precondition (the bug): Carry Speed and Pad Vault drawn with a buy button before any answer")
	toasts = {}
	tap("focus")
	settle()
	local b1 = lastBuy()
	check(b1 and b1.payload.track == "focus" and b1.payload.expect == 1, "A: the first tap sends the stale level (expect = 1)", b1 and b1.payload.expect)
	check(toasts[#toasts] == N.ui.reasons.upgradeStale, "A: a 'stale' refusal shows the upgrades' line, not the shop's", toasts[#toasts])
	check(toasts[#toasts] ~= N.ui.reasons.stale, "A: the shop's 'Cash pack prices were refreshed.' is not shown")
	check(Upgrades.parts().state.levels.focus == 3, "A: the refusal's level is kept (focus 3)", Upgrades.parts().state.levels.focus)
	tap("focus")
	settle()
	local b2 = lastBuy()
	check(b2 and b2.payload.expect == 3, "A: the second tap buys from the server's level (expect = 3)", b2 and b2.payload.expect)
	check(srv.focus == 4 and Upgrades.parts().state.levels.focus == 4, "A: the buy went through after one extra tap (focus 4)", srv.focus)
	for _, t in ipairs({ "carry", "vault" }) do
		toasts = {}
		tap(t)
		settle()
		check(rowMax(t), "A: " .. t .. " at the server's max: one tap -> the row shows MAX, no buy button")
		local before = #sent
		tap(t)
		settle()
		check(#sent == before, "A: " .. t .. " MAX row: a tap sends nothing")
	end
	for _, t in ipairs({ "walk", "hearts", "mult" }) do
		tap(t)
		settle()
		local lv = srv[t]
		tap(t)
		settle()
		check(srv[t] == lv + 1, ("A: %s bought after at most one stale tap (server %d -> %d)"):format(t, lv, srv[t]))
	end
	Upgrades.close()
	task.wait(0.3)

	-- B. the request: opening with no State asks once; the answer fixes every row before any tap
	srv = { walk = 4, carry = T.carry.max, focus = 3, hearts = 2, mult = 5, cash = 1, vault = T.vault.max }
	answerRequests = true
	Upgrades._resetAsk()
	cashFeed()
	sent = {}
	Upgrades.open()
	task.wait(0.4)
	local reqs = 0
	for _, s in ipairs(sent) do
		if s.family == "Upgrades" and s.name == "State" then reqs += 1 end
	end
	check(reqs == 1, "B: open with no State sends Upgrades.State {} once", reqs)
	Upgrades.close()
	task.wait(0.2)
	Upgrades._resetAsk()
	Upgrades.askState()
	local n0 = Upgrades.asks
	check(Upgrades.askState() == false and Upgrades.asks == n0, "B: a second ask inside the gap is not sent")
	task.wait(0.3)
	Upgrades.open()
	task.wait(0.4)
	check(rowMax("carry") and rowMax("vault"), "B: after the State answer Carry Speed and Pad Vault show MAX before any tap")
	check(Upgrades.parts().state.levels.focus == 3, "B: Steady Hands shows the server's level 3")
	for _, t in ipairs({ "walk", "focus", "hearts", "mult", "cash" }) do
		local lv = srv[t]
		tap(t)
		settle()
		check(srv[t] == lv + 1, ("B: %s: the FIRST tap buys (%d -> %d)"):format(t, lv, srv[t]))
	end
	Upgrades.close()
	task.wait(0.2)

	-- C. a State in hand: no request on open
	sent = {}
	Upgrades.open()
	task.wait(0.3)
	local reqC = 0
	for _, s in ipairs(sent) do
		if s.family == "Upgrades" and s.name == "State" then reqC += 1 end
	end
	check(reqC == 0, "C: with a State in hand, opening sends no request", reqC)
	Upgrades.close()
end)
if not ok then
	check(false, "the check ran to the end", err)
end
Toasts.show = origShow
pcall(function() Upgrades._sender = nil end)
pcall(function() Upgrades.close() end)
pcall(function() Hud.destroy() end)
for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end
Kit.forceMotion(false)
print(("UpgradesStaleUi: %d passed, %d failed"):format(passed, failed))
