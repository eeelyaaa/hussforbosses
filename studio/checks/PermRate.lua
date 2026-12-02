if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- BUG-PERM-1 + NET-RATE-1 (scripter-permrate, 2026-12-01; evidence team/verification/perm-and-rate.md).
--   EDIT MODE (rows E*, then installs the play check): require(game.ServerStorage.DevSync:Clone()).run("checks/PermRate.lua")
--     E1-E4  Audio (dry): a take that failed to load (Audio.markDead) is never picked again: the M1 thud rotation and an M4 key's pool;
--            all takes dead = silence, no error
--     E5-E6  BurstClock: a burst whose avatar clip fails (startJab errors or returns false) still fires all its beats (the thud, the
--            Feel, the counter); the server's Systems never read an animation or a clip marker (source scan)
--     E7-E9  BossPanel's paced send: 20 taps in one frame -> 1 at once, the rest queued at Config.Punch.CLIENT_GAP_S, overflow past
--            CLIENT_QUEUE_MAX; the sends never exceed the server's Boss.Upgrade rate in any 1 s window
--     E10    Fight controller: a non-'ring' refusal holds new starts for Config.Fight.REFUSED_HOLD_S (source + config)
--   PLAY MODE (stand-in profile: HFB_SaveOff and HFB_AgentGuard set in edit mode before Play):
--     require(game.ServerStorage.TmpChecksPermRate.PermRate)({ phase = "a" })
--     P*  the rates; fast legitimate sequences through the REAL limiter (Net.rateOk, real time) are never refused; floods still are
--     A*  Analytics: a run of boss upgrades is coalesced, an economy event refused by the limiter waits and is sent, nothing dropped
--   Clean up in edit mode: game.ServerStorage.TmpChecksPermRate:Destroy()
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

if not RunService:IsRunning() then
	local HttpService = game:GetService("HttpService")
	local RS = game:GetService("ReplicatedStorage")
	local SSS = game:GetService("ServerScriptService")
	local SP = game:GetService("StarterPlayer").StarterPlayerScripts
	local Config = require(RS.Shared.Config)
	local Net = require(RS.Shared.Net)
	local Skin = require(RS.Shared.Skin)
	local pass, fail = 0, 0
	local function check(ok, what, detail)
		if ok then pass += 1 else fail += 1 end
		print(("PermRate: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail ~= nil and (" [" .. tostring(detail) .. "]") or ""))
	end
	local okAll, errAll = pcall(function()
		-- E1-E4 Audio ------------------------------------------------------------------------------------------------------
		local Audio = require(SP.Controllers.Audio)
		table.clear(Audio.dead) -- (a second run in the same edit session starts clean)
		Audio._setup({ dry = true, sounds = { upgrade_buy = { ids = { 111, 222 }, volume = 0.45, group = "Gameplay", space = "2D" } } })
		local u1, u2 = Skin.assetUrl(111) :: string, Skin.assetUrl(222) :: string
		Audio.play("upgrade_buy") -- the pool exists with both takes
		Audio.markDead(u1)
		table.clear(Audio.log)
		task.wait(1.5) -- the first play may hold the take-2 voice for its length
		local takes = {}
		for _ = 1, 20 do
			local s = Audio.play("upgrade_buy")
			if s then takes[s.SoundId] = (takes[s.SoundId] or 0) + 1 end
			task.wait(0.03)
		end
		check((takes[u1] or 0) == 0 and (takes[u2] or 0) > 0, "E1 an M4 key with take 1 dead plays only take 2", ("t1=%d t2=%d"):format(takes[u1] or 0, takes[u2] or 0))
		Audio.markDead(u2)
		local silent0 = Audio.silent.upgrade_buy or 0
		local s3 = Audio.play("upgrade_buy")
		check(s3 == nil and (Audio.silent.upgrade_buy or 0) == silent0 + 1 and not Audio.isWired("upgrade_buy"), "E2 every take dead: the key is silent (as id 0), nothing errors")
		-- the M1 thud: build the M1 sounds (singleHuss builds them), mark take 1 dead, 30 bag beats
		Audio._setup({ dry = true })
		pcall(Audio.singleHuss)
		local thudIds = Skin.Sounds.thud.bag1
		Audio.markDead(Skin.assetUrl(thudIds[1]) :: string)
		table.clear(Audio.thudPicks)
		for i = 1, 30 do
			Audio.onBeat({ n = (i - 1) % 3 + 1, context = "bag", grade = "one", burstId = 9000 + i })
		end
		local p1, p2, p3 = Audio.thudPicks[1] or 0, Audio.thudPicks[2] or 0, Audio.thudPicks[3] or 0
		check(p1 == 0 and p2 + p3 == 30 and p2 > 0 and p3 > 0, "E3 the bag thud with take 1 dead (the live 100565015513028) rotates takes 2 and 3 only", ("%d/%d/%d"):format(p1, p2, p3))
		Audio.markDead(Skin.assetUrl(thudIds[2]) :: string)
		Audio.markDead(Skin.assetUrl(thudIds[3]) :: string)
		local okB = pcall(Audio.onBeat, { n = 1, context = "bag", grade = "three", burstId = 9999 })
		check(okB and (Audio.silent.thud or 0) >= 1, "E4 all three thud takes dead: the beat is silent, nothing errors")
		Audio._setup({ dry = true })

		-- E5-E6 the punch without its clip ---------------------------------------------------------------------------------------
		local BurstClock = require(SP.Controllers.BurstClock)
		local beats = 0
		local off = BurstClock.onBeat(function() beats += 1 end)
		BurstClock.setAudio({ playBurst = function() return nil end, singleHuss = function() return nil end, fadeBurst = function() end })
		BurstClock.setAvatar({ startJab = function() error("Failed to load animation - sanitized ID: 107079293119205") end, cancel = function() end })
		local id1, t1 = BurstClock.start("three", "bag", { seq = 1 })
		BurstClock.step(t1 + 2)
		BurstClock.setAvatar({ startJab = function() return false end, cancel = function() end })
		local id2, t2 = BurstClock.start("three", "bag", { seq = 2 })
		BurstClock.step(t2 + 2)
		off()
		check(id1 ~= nil and id2 ~= nil and beats == 6, "E5 a burst whose jab3 clip errors or is missing still fires all 3 beats (both cases)", beats)
		local bad = {}
		for _, name in ipairs({ "Punch", "Bag", "Fight", "AutoPunch" }) do
			local m = SSS.Systems:FindFirstChild(name)
			local src = m and m.Source or ""
			for _, word in ipairs({ "AnimationTrack", "LoadAnimation", "GetMarkerReachedSignal", "KeyframeReached", "clips" }) do
				if src:find(word, 1, true) then table.insert(bad, name .. ":" .. word) end
			end
		end
		local hold = SP.Controllers:FindFirstChild("Hold")
		local hsrc = hold and hold.Source or ""
		if hsrc:find("MarkerReached", 1, true) or hsrc:find("Avatar", 1, true) then table.insert(bad, "Hold reads the avatar") end
		check(#bad == 0, "E6 the punch's count and Power never read a clip: Systems Punch/Bag/Fight/AutoPunch and Controllers/Hold hold no animation or marker", table.concat(bad, ","))

		-- E7-E9 BossPanel pacing -------------------------------------------------------------------------------------------------
		local BossPanel = require(SP.Ui.BossPanel)
		local sends = {}
		BossPanel._sender = function(f, n, _p) table.insert(sends, { key = f .. "." .. n, at = os.clock() }) end
		BossPanel.pace.sent, BossPanel.pace.queued, BossPanel.pace.overflow = 0, 0, 0
		for _ = 1, 20 do BossPanel.sendPaced("Boss", "Upgrade", { uid = "x" }) end
		local now0 = #sends
		local qmax = Config.Punch.CLIENT_QUEUE_MAX
		task.wait(Config.Punch.CLIENT_GAP_S["Boss.Upgrade"] * (qmax + 1) + 0.2)
		check(now0 == 1 and #sends == 1 + qmax and BossPanel.pace.overflow == 20 - 1 - qmax, ("E7 20 taps in one frame: 1 sent at once, %d queued and sent, %d over the queue not sent"):format(qmax, 20 - 1 - qmax), ("%d now, %d total, %d over"):format(now0, #sends, BossPanel.pace.overflow))
		-- a player tapping at 10 a second for 3 s (faster than the gap): every send lands, and no 1 s window holds more than the server's rate
		table.clear(sends)
		local t0 = os.clock()
		while os.clock() - t0 < 3 do
			BossPanel.sendPaced("Boss", "Upgrade", { uid = "x" })
			task.wait(0.1)
		end
		task.wait(1)
		local worst = 0
		for i = 1, #sends do
			local n = 0
			for j = i, #sends do if sends[j].at - sends[i].at < 1 then n += 1 end end
			worst = math.max(worst, n)
		end
		local lim = Net.rateFor("Boss", "Upgrade")
		check(worst <= lim - 2 and #sends >= 22, ("E8 10 taps a second for 3 s: at most %d sends in any 1 s (server %d), %d sent"):format(worst, lim, #sends), BossPanel.pace.overflow)
		BossPanel._sender = nil
		local panelSrc = SP.Ui.BossPanel.Source
		check(panelSrc:find('sendPaced("Boss", "Upgrade"', 1, true) ~= nil, "E9 the UPGRADE button sends through the pacer")
		local fsrc = SP.Controllers.Fight.Source
		check(type(Config.Fight.REFUSED_HOLD_S) == "number" and Config.Fight.REFUSED_HOLD_S > 0 and 1 / Config.Fight.REFUSED_HOLD_S < Net.rateFor("Fight", "Start")
			and fsrc:find("REFUSED_HOLD_S", 1, true) ~= nil, "E10 Fight: after a refusal the client waits REFUSED_HOLD_S (its send rate stays under Fight.Start's limit)", Config.Fight.REFUSED_HOLD_S)
	end)
	if not okAll then check(false, "the edit rows ran to the end", errAll) end
	print(("PermRate edit TOTAL pass=%d fail=%d"):format(pass, fail))

	-- install the play check
	local BASE = "http://127.0.0.1:34874"
	local old = ServerStorage:FindFirstChild("TmpChecksPermRate")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "TmpChecksPermRate"
	for _, name in ipairs({ "CheckLib", "PermRate" }) do
		local src = HttpService:GetAsync(BASE .. "/studio/checks/" .. name .. ".lua", true)
		local m = Instance.new("ModuleScript")
		m.Name = name
		m.Source = "return function(...)\n" .. src .. "\nend\n"
		m.Parent = folder
	end
	folder.Parent = ServerStorage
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
	print("PermRate: installed ServerStorage.TmpChecksPermRate; play call: require(game.ServerStorage.TmpChecksPermRate.PermRate)({ phase = 'a' })")
else
	local ARGS = ...
	if type(ARGS) ~= "table" then ARGS = { phase = ARGS } end
	local tc = ServerStorage:FindFirstChild("TmpChecks")
	if ARGS.standIn ~= false and tc and tc:FindFirstChild("StandIn") then
		require(tc.StandIn)()
		task.wait(4)
	end
	local L = {}
	require(ServerStorage.TmpChecksPermRate.CheckLib)(L)
	local Config, Net = L.Config, L.Net
	local SSS = game:GetService("ServerScriptService")
	local Analytics = require(SSS.Systems.Analytics)
	local A = Config.Analytics
	local ctx = L.begin("PermRate", ARGS)
	local p = ctx.p

	-- a fresh limiter key per sequence (same per-second limit as the remote): the real client's own sends never mix in
	local seqN = 0
	local function run(family, name, gaps)
		seqN += 1
		local key = ("PermRate%d.%s.%s"):format(seqN, family, name)
		local lim = Net.rateFor(family, name)
		local refused = 0
		for _, g in ipairs(gaps) do
			if g > 0 then task.wait(g) end
			if not Net.rateOk(p, key, lim) then refused += 1 end
		end
		return refused, lim
	end
	local function every(dt, n) local t = {} for i = 1, n do t[i] = if i == 1 then 0 else dt end return t end
	local function burst(n) local t = {} for i = 1, n do t[i] = 0 end return t end

	local ok, err = pcall(function()
		-- P1 the numbers
		L.check(ctx, "P1 rates: Punch.Huss 20, Boss.Upgrade 12, Upgrades.Buy 12, Rewards.InviteReport 8, Fight.Start 5; Config mirror of Huss agrees",
			Net.rateFor("Punch", "Huss") == 20 and Config.Punch.RATE["Punch.Huss"] == 20 and Net.rateFor("Boss", "Upgrade") == 12 and Net.rateFor("Upgrades", "Buy") == 12
			and Net.rateFor("Rewards", "InviteReport") == 8 and Net.rateFor("Fight", "Start") == 5)
		-- P2..P7 fast legitimate play (real time, the real limiter)
		local r = run("Punch", "Huss", every(1 / 18, 54)) -- 9 taps a second (a down and an up each) for 3 s
		L.check(ctx, "P2 HUSS mashed at 9 taps a second for 3 s (18 messages a second): none refused", r == 0, r)
		r = run("Punch", "Huss", burst(8)) -- a two-thumb flurry: 4 taps inside one frame
		L.check(ctx, "P3 4 taps landing in one frame (8 messages): none refused", r == 0, r)
		r = run("Boss", "Upgrade", every(Config.Punch.CLIENT_GAP_S["Boss.Upgrade"], 25)) -- the pacer's rate for 3 s
		L.check(ctx, "P4 UPGRADE held down / mashed through the client pacer for 3 s: none refused", r == 0, r)
		r = run("Boss", "Upgrade", burst(10))
		L.check(ctx, "P5 10 UPGRADE taps arriving in one frame (lag bunching): none refused", r == 0, r)
		r = run("Upgrades", "Buy", every(0.08, 12)) -- nine rows and three repeats inside one second
		L.check(ctx, "P6 12 track buys inside one second (every row, some twice): none refused", r == 0, r)
		r = run("Rewards", "InviteReport", every(0.1, 6)) -- two presses, three stages each
		L.check(ctx, "P7 INVITE pressed twice in one second (6 stage reports): none refused", r == 0, r)
		r = run("Fight", "Start", every(Config.Fight.REFUSED_HOLD_S, 9)) -- tapping on after a fight ends: the client's refused hold
		local r2 = run("Fight", "Start", { 0, Config.Fight.RING_RETRY_S, Config.Fight.REFUSED_HOLD_S, Config.Fight.REFUSED_HOLD_S }) -- walk-in retry then taps
		L.check(ctx, "P8 FIGHT taps right after a fight ends (refused-hold pace, and the walk-in retry): none refused", r == 0 and r2 == 0, ("%d/%d"):format(r, r2))
		-- P9 floods are still cut at the limit
		local rh = run("Punch", "Huss", burst(30))
		local rb = run("Boss", "Upgrade", burst(30))
		local rf = run("Fight", "Start", burst(15))
		L.check(ctx, "P9 floods in one frame are still cut at the limit: Huss 30 -> 10 refused, Upgrade 30 -> 18, Fight.Start 15 -> 10", rh == 10 and rb == 18 and rf == 10, ("%d/%d/%d"):format(rh, rb, rf))
		-- P10 the server's own guards behind the limiter are unchanged (spam does not pay)
		L.check(ctx, "P10 Punch's own timing guard (RATE_TOLERANCE) and Training's accepted-buy cap (BUY_RATE) are still in place",
			type(Config.Punch.RATE_TOLERANCE) == "number" and Config.Punch.RATE_TOLERANCE > 0 and type(Config.Training.BUY_RATE) == "number" and Config.Training.BUY_RATE <= Net.rateFor("Upgrades", "Buy"))

		-- A* Analytics: recorder, live behaviour, a clock the check moves
		local origSender, origLive, origSaveOff, origClock = Analytics.sender, Analytics.testLive, Analytics.testSaveOff, Analytics.clock
		local sent = {}
		local function rec(kind) return function(_pl, ...) table.insert(sent, { kind = kind, args = { ... } }) end end
		local okA, errA = pcall(function()
			Analytics.sender = { onboarding = rec("onboarding"), funnel = rec("funnel"), economy = rec("economy"), custom = rec("custom") }
			Analytics.testLive, Analytics.testSaveOff = true, false
			local clock = os.clock()
			Analytics.clock = function() return clock end
			Analytics.reset(p); Analytics.counts.calls = 0
			local function econ(sku) local out, sum = {}, 0 for _, e in ipairs(sent) do if e.kind == "economy" and e.args[6] == sku then table.insert(out, e); sum += e.args[3] end end return out, sum end
			local d0 = Analytics.counts.dropped
			for i = 1, 60 do Analytics.economy(p, "boss_upgrade", 100, 1e6 - i * 100, { tier = 3 }); clock += 0.1 end
			for i = 1, 10 do Analytics.economy(p, "boss_upgrade", 50, 5e5, { tier = 2 }); clock += 0.1 end
			local first = econ("boss_upgrade")
			L.check(ctx, "A1 70 boss upgrades in 7 s: 2 events at once (the first of each tier), nothing dropped", #first == 2 and Analytics.counts.dropped == d0, ("%d sent, %d dropped"):format(#first, Analytics.counts.dropped - d0))
			clock += (A.ECONOMY_COALESCE_S or 15) + 1
			Analytics.tick()
			local all, sum = econ("boss_upgrade")
			L.check(ctx, "A2 after the window the rest goes out summed: 4 events, total 60x100 + 10x50, ending balance of the last", #all == 4 and sum == 6500 and all[3].args[4] ~= nil, ("%d events, sum %d"):format(#all, sum))
			-- A3 an empty bucket: an economy event waits instead of dropping, and goes when the bucket refills
			Analytics.reset(p); Analytics.counts.calls = 0; table.clear(sent)
			for _ = 1, 200 do Analytics.custom(p, "HazardHit", 1, { zone = 1, carryingTier = 1 }) end
			local d1 = Analytics.counts.dropped
			Analytics.economy(p, "sell_boss", 777, 1000)
			local now1 = #(econ("sell_boss"))
			clock += 10
			Analytics.tick()
			local _, s2 = econ("sell_boss")
			L.check(ctx, "A3 bucket empty: sell_boss is not dropped; it waits and is sent by the tick when the bucket refills", now1 == 0 and s2 == 777 and Analytics.counts.dropped - d1 == 0, ("%d then %d"):format(now1, s2))
			-- A4 the leave sends whatever still waits (past the per-player bucket)
			Analytics.reset(p); Analytics.counts.calls = 0; table.clear(sent)
			for _ = 1, 200 do Analytics.custom(p, "HazardHit", 1, { zone = 1, carryingTier = 1 }) end
			Analytics.economy(p, "pad_collect", 321, 5000)
			Analytics.flushEconomy(p, true)
			local _, s4 = econ("pad_collect")
			L.check(ctx, "A4 at the leave a waiting economy event is sent past the per-player bucket", s4 == 321, s4)
			-- A5 a one-off economy event with room in the bucket still goes out at once (the M5 rows unchanged)
			Analytics.reset(p); Analytics.counts.calls = 0; table.clear(sent)
			Analytics.economy(p, "offline", 50, 60)
			L.check(ctx, "A5 a single economy event with room in the bucket is sent at once", #(econ("offline")) == 1)
		end)
		Analytics.sender, Analytics.testLive, Analytics.testSaveOff, Analytics.clock = origSender, origLive, origSaveOff, origClock
		Analytics.reset(p)
		if not okA then L.check(ctx, "the analytics rows ran to the end", false, errA) end
	end)
	if not ok then L.check(ctx, "the phase ran to the end", false, err) end
	L.finish(ctx)
end
