if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-UPG-3 server half (Systems/Training's forced State on 'stale' / 'cap', the Upgrades.State request, Systems/ClientReady). The client half
-- is checks/UpgradesStaleUi.lua (edit mode). Evidence: team/verification/upgrades-stale-levels.md.
--   EDIT MODE (installs): require(game.ServerStorage.DevSync:Clone()).run("checks/UpgradesStale.lua")
--   PLAY MODE (stand-in profile: HFB_SaveOff and HFB_AgentGuard set in edit mode before Play):
--     require(game.ServerStorage.TmpChecksUpgStale.UpgradesStale)({ phase = "a" })
--   Clean up in edit mode: game.ServerStorage.TmpChecksUpgStale:Destroy()
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

if not RunService:IsRunning() then
	local HttpService = game:GetService("HttpService")
	local BASE = "http://127.0.0.1:34874"
	local old = ServerStorage:FindFirstChild("TmpChecksUpgStale")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "TmpChecksUpgStale"
	for _, name in ipairs({ "CheckLib", "UpgradesStale" }) do
		local src = HttpService:GetAsync(BASE .. "/studio/checks/" .. name .. ".lua", true)
		local m = Instance.new("ModuleScript")
		m.Name = name
		m.Source = "return function(...)\n" .. src .. "\nend\n"
		m.Parent = folder
	end
	folder.Parent = ServerStorage
	-- the stand-in profile (checks/StandIn.lua, as Gate.lua installs it), if not there yet
	local tc = ServerStorage:FindFirstChild("TmpChecks")
	if not (tc and tc:FindFirstChild("StandIn")) then
		if not tc then
			tc = Instance.new("Folder")
			tc.Name = "TmpChecks"
			tc.Parent = ServerStorage
		end
		local m = Instance.new("ModuleScript")
		m.Name = "StandIn"
		m.Source = "return function(...)\n" .. HttpService:GetAsync(BASE .. "/studio/checks/StandIn.lua", true) .. "\nend\n"
		m.Parent = tc
	end
	print("UpgradesStale: installed ServerStorage.TmpChecksUpgStale (CheckLib, UpgradesStale); play call: phase a")
else
	local ARGS = ...
	if type(ARGS) ~= "table" then ARGS = { phase = ARGS } end
	local L = {}
	require(ServerStorage.TmpChecksUpgStale.CheckLib)(L)
	local Config, Session = L.Config, L.Session
	local SSS = game:GetService("ServerScriptService")
	local Training = require(SSS.Systems.Training)
	local Boosts = require(SSS.Systems.Boosts)
	local ClientReady = require(SSS.Systems.ClientReady)
	local T = Config.Training
	local ctx = L.begin("UpgradesStale", ARGS)
	local p = ctx.p
	local CLAIM = Session.claim("Training")
	local RATE0 = T.BUY_RATE
	local function prof() return Session.get(p) end
	local function lv(t) return prof().upgrades[t] end
	local function setLevels(map)
		local ok = Session.mutate(p, function(q) for k, v in pairs(map) do q.upgrades[k] = v end end, CLAIM)
		Boosts.refresh(p)
		task.wait(0.15)
		return ok
	end
	local function fresh()
		L.hook(ctx, "Wipe", true)
		task.wait(0.5)
		workspace:SetAttribute("HFB_Wipe", nil)
		task.wait(0.1)
	end
	-- every Upgrades.State and Profile.Ready the server fires to this player, counted at the remote (a wrapper on Net.fire would miss nothing
	-- either, but the counters are the module's own)
	local function states() return Training.stats.states end

	local ok, err = pcall(function()
		fresh()
		T.BUY_RATE = 1000
		-- the real client sent Profile.Ready when it started, and the server answered it
		local tw = os.clock()
		while (ClientReady.stats.byUser[p.UserId] or 0) < 1 and os.clock() - tw < 15 do task.wait(0.2) end
		L.check(ctx, "the real client sent Profile.Ready after its modules started; the server answered it", (ClientReady.stats.byUser[p.UserId] or 0) >= 1, ClientReady.stats.byUser[p.UserId])
		L.check(ctx, "Profile.Ready and Upgrades.State c2s are passive and rate-limited (1/s) in Net", L.Net.FAMILIES.Profile.Ready.passive == true and L.Net.rateFor("Profile", "Ready") == 1 and L.Net.FAMILIES.Upgrades.State.passive == true and L.Net.rateFor("Upgrades", "State") == 1)

		-- the wife's profile: Steady Hands 3, Carry Speed and Pad Vault at the max, cash to spare
		L.check(ctx, "setup: levels written", setLevels({ focus = 3, carry = T.TRACKS.carry.max, vault = T.TRACKS.vault.max, hearts = 2 }))
		Session.set(p, "cash", 1e15)
		task.wait(0.1)
		Training.sendState(p) -- the panel's state is now "sent": an unchanged state is not sent again (the old trap)
		local s0 = states()
		Training.sendState(p)
		L.check(ctx, "precondition: an unchanged state is not re-sent by sendState(player)", states() == s0)

		-- 'stale' (the client's level table said 1): refused with the server's level, and a whole State follows although nothing changed
		local s1 = states()
		local r1 = Training.buy(p, { track = "focus", expect = 1 })
		L.check(ctx, "a buy from a stale level 1 (server 3) is refused 'stale', nothing bought", r1 == "stale" and lv("focus") == 3, tostring(r1) .. " lv " .. tostring(lv("focus")))
		L.check(ctx, "'stale' forces a whole Upgrades.State (the client had missed one)", states() == s1 + 1, states() - s1)
		local r2 = Training.buy(p, { track = "focus", expect = 3 })
		L.check(ctx, "the next buy from the server's level (expect 3) goes through: focus 4", r2 == nil and lv("focus") == 4, tostring(r2) .. " lv " .. tostring(lv("focus")))
		-- 'cap': a full track the client drew with a buy button
		for _, t in ipairs({ "carry", "vault" }) do
			local sc = states()
			local rc = Training.buy(p, { track = t, expect = 1 })
			L.check(ctx, t .. " at the max: refused 'cap' (before 'stale'), level unchanged, a whole State follows", rc == "cap" and lv(t) == T.TRACKS[t].max and states() == sc + 1, tostring(rc) .. " +" .. (states() - sc))
		end
		-- a 'cash' or 'bad' refusal does not force a State (only the two that mean "your levels are wrong")
		local sb = states()
		Training.buy(p, { track = "nope" })
		L.check(ctx, "'bad' forces no State", states() == sb)

		-- the Upgrades.State request: answered (forced State + Bag.State), then the cooldown holds a second one
		task.wait((Config.Ready.UPGRADES_REQUEST_COOLDOWN_S or 2) + 0.1)
		local sr, bagS = states(), L.Bag.stats.states
		local a1 = Training.requestState(p)
		L.check(ctx, "Upgrades.State request answered: a forced State and a Bag.State", a1 == true and states() == sr + 1 and L.Bag.stats.states == bagS + 1, ("%s +%d bag +%d"):format(tostring(a1), states() - sr, L.Bag.stats.states - bagS))
		local d0 = Training.stats.requestsDropped
		local a2 = Training.requestState(p)
		L.check(ctx, "a second request inside the cooldown is dropped (no State)", a2 == false and states() == sr + 1 and Training.stats.requestsDropped == d0 + 1)

		-- ClientReady: answer now re-sends every registered state (no sender fails), then the cooldown drops a request
		local f0 = 0
		for _, n in pairs(ClientReady.stats.failed) do f0 += n end
		local sa = states()
		local keys = ClientReady.answer(p)
		local f1 = 0
		for _, n in pairs(ClientReady.stats.failed) do f1 += n end
		local want = { "Profile.Changed", "Bag.State", "Upgrades.State", "Punch.Schedule", "Boosts.State", "Pets.State", "Shop.State", "Shop.Prices", "Tutorial.State", "Events.State", "Rewards.State", "PlaytimeRewards.State", "Leaderboards.State", "Base.State", "Base.Crate" }
		local missing = {}
		for _, k in ipairs(want) do
			if not (keys and table.find(keys, k)) then table.insert(missing, k) end
		end
		L.check(ctx, "ClientReady.answer lists every built-in join state", keys ~= nil and #missing == 0, table.concat(missing, ","))
		L.check(ctx, "ClientReady.answer: no sender failed", f1 == f0, f1 - f0)
		L.check(ctx, "ClientReady.answer forces an Upgrades.State although nothing changed", states() == sa + 1, states() - sa)
		local dr0 = ClientReady.stats.dropped
		ClientReady.request(p)
		L.check(ctx, "a Profile.Ready inside the cooldown is dropped", ClientReady.stats.dropped == dr0 + 1)
		task.wait((Config.Ready.COOLDOWN_S or 5) + 0.1)
		local an0 = ClientReady.stats.answers
		local r0 = #ctx.reports
		ClientReady.request(p)
		L.check(ctx, "a Profile.Ready after the cooldown is answered", ClientReady.stats.answers == an0 + 1)
		-- the real client: its Studio-only report on each 'done' carries what the loading screen reads
		local rep = nil
		L.waitFor(function()
			for i = r0 + 1, #ctx.reports do
				if ctx.reports[i].name == "clientReady" then rep = ctx.reports[i].data; return true end
			end
			return false
		end, 5)
		L.check(ctx, "the real client: HFB_ClientReady = true and HFB_ClientReadyProgress = 1 on the LocalPlayer after 'done'", rep ~= nil and rep.ready == true and rep.progress == 1, rep and game:GetService("HttpService"):JSONEncode(rep) or "no report")
		L.check(ctx, "the real client asked once at start (got 'done' without a retry)", rep ~= nil and rep.asks == 1, rep and rep.asks)
		if rep then L.note(ctx, ("client: %s of %s join states had arrived before the resend's begin"):format(tostring(rep.before), tostring(rep.expect))) end
	end)
	if not ok then
		L.check(ctx, "the phase ran to the end", false, err)
	end
	T.BUY_RATE = RATE0
	fresh()
	L.finish(ctx)
end
