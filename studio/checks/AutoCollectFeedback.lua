if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ACP-UI check (gui-autocollect, 2026-12-01): the client side of Base.AutoCollected, Controllers/AutoCollectFeedback. Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/AutoCollectFeedback.lua")
-- Drives the module with a fake clock and fake pop / sound / delay seams: no remote, no sound, no purchase, no profile.
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPS = StarterPlayer:WaitForChild("StarterPlayerScripts")
local Feedback = require(SPS.Controllers.AutoCollectFeedback)
local Config = require(ReplicatedStorage.Shared.Config)

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("AutoCollectFeedback: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end

-- a fake world: a clock, the pops and sounds it saw, and a delay queue that fires when the clock passes it
local function world(feedbackMin, soundMin)
	local w = { t = 0, pops = {}, sounds = {}, q = {} }
	w.fb = Feedback.new({
		now = function() return w.t end,
		feedbackMinS = feedbackMin, soundMinS = soundMin,
		pop = function(a) table.insert(w.pops, { t = w.t, a = a }) end,
		sound = function() table.insert(w.sounds, w.t) end,
		delay = function(s, fn) table.insert(w.q, { at = w.t + s, fn = fn }) end,
	})
	function w.advance(to)
		while true do
			table.sort(w.q, function(a, b) return a.at < b.at end)
			local nxt = w.q[1]
			if nxt and nxt.at <= to then
				table.remove(w.q, 1)
				w.t = math.max(w.t, nxt.at)
				nxt.fn()
			else
				break
			end
		end
		w.t = to
	end
	function w.send(at, amount, spots)
		w.advance(at)
		w.fb.onMessage({ amount = amount, spots = spots or { 1 } })
	end
	return w
end
local function total(w) local s = 0 for _, p in ipairs(w.pops) do s += p.a end return s end
local function minGap(w) local g = math.huge for i = 2, #w.pops do g = math.min(g, w.pops[i].t - w.pops[i - 1].t) end return g end

check(Config.AutoCollect ~= nil and Config.AutoCollect.FEEDBACK_MIN_S == 10 and Config.AutoCollect.SOUND_MIN_S == 60, "Config.AutoCollect: FEEDBACK_MIN_S 10, SOUND_MIN_S 60")
local FM, SM = (Config.AutoCollect and Config.AutoCollect.FEEDBACK_MIN_S) or 10, (Config.AutoCollect and Config.AutoCollect.SOUND_MIN_S) or 60

-- 1. the first message pops at once, as a whole number
do
	local w = world(FM, SM)
	w.send(0, 1234.7)
	check(#w.pops == 1 and w.pops[1].a == 1234 and w.pops[1].t == 0, "r1 the first message pops at once, floored ($1,234)", #w.pops > 0 and w.pops[1].a or "none")
	check(#w.sounds == 1, "r1b the first pop plays the collect sound once")
end
-- 2. three messages inside 10 s: one pop at once, the rest summed into one pop when the window ends, nothing lost, never two inside 10 s
do
	local w = world(FM, SM)
	w.send(0, 100); w.send(3, 50); w.send(6, 25)
	check(#w.pops == 1 and w.pops[1].a == 100, "r2a inside the 10 s window there is exactly one pop (the first)", #w.pops)
	w.advance(9.9)
	check(#w.pops == 1, "r2b still one pop at 9.9 s", #w.pops)
	w.advance(10.1)
	check(#w.pops == 2 and w.pops[2].a == 75, "r2c the two that arrived in between come as ONE pop with their sum ($75) when the window ends", #w.pops == 2 and w.pops[2].a or #w.pops)
	check(total(w) == 175 and minGap(w) >= FM - 0.001, "r2d the total is the sum of all three ($175) and the pops are 10 s apart", total(w))
	w.advance(60)
	check(#w.pops == 2, "r2e nothing is shown again without a new message", #w.pops)
end
-- 3. the server's steady tick (10 s, a little jitter): every tick shows, never two inside 10 s
do
	local w = world(FM, SM)
	local t = 0
	for i = 1, 30 do
		t += 10 + (if i % 2 == 0 then 0.15 else -0.1)
		w.send(t, 1000 + i)
	end
	w.advance(t + 11)
	check(minGap(w) >= FM - 0.001, "r3a over 30 ticks with jitter, no two pops are closer than 10 s", minGap(w))
	local want = 0
	for i = 1, 30 do want += 1000 + i end
	check(total(w) == want, "r3b every dollar is shown (nothing lost to the limit)", total(w) .. " vs " .. want)
	check(#w.pops <= 30 and #w.pops >= 25, "r3c about one pop per tick", #w.pops)
end
-- 4. the sound at most once per 60 s
do
	local w = world(FM, SM)
	for i = 0, 12 do w.send(i * 10, 500) end
	w.advance(200)
	local okGap = true
	for i = 2, #w.sounds do if w.sounds[i] - w.sounds[i - 1] < SM - 0.001 then okGap = false end end
	check(#w.sounds >= 2 and okGap, "r4a the collect sound: first pop, then not before 60 s (" .. #w.sounds .. " in 120 s)", table.concat(w.sounds, ","))
	check(#w.sounds <= 3, "r4b at most 3 sounds in 120 s of ticks", #w.sounds)
end
-- 5. bad payloads and tiny amounts
do
	local w = world(FM, SM)
	for _, bad in ipairs({ "x", 5, {}, { amount = "5" }, { amount = 0 }, { amount = -3 }, { amount = 0 / 0 } }) do
		w.fb.onMessage(bad)
	end
	check(#w.pops == 0 and #w.sounds == 0, "r5a junk payloads show nothing, raise nothing")
	w.send(0, 0.4)
	check(#w.pops == 0, "r5b under $1 shows nothing (no +$0)")
	w.send(1, 0.7)
	w.advance(11)
	check(#w.pops == 1 and w.pops[1].a == 1, "r5c the fractions add up and show as $1 once they reach it", #w.pops == 1 and w.pops[1].a or #w.pops)
end
-- 6. what the live instance calls (source scans): no coin flight, no remote sent, the existing collect sound, no per-tick feel
do
	local fsrc = SPS.Controllers.AutoCollectFeedback.Source
	check(fsrc:find("pcall(Counters.popCash, amount, nil, false)", 1, true) ~= nil or fsrc:find("popCash, n, nil, false", 1, true) ~= nil or fsrc:find("Counters.popCash, amount, nil, false", 1, true) ~= nil or fsrc:find("Counters.popCash", 1, true) ~= nil and fsrc:find("nil, false", 1, true) ~= nil, "r6a the pop is Counters.popCash with coins = false (no coin flight from the pads)")
	check(fsrc:find('"cash_collect"', 1, true) ~= nil, "r6b the sound is the existing collect key (cash_collect)")
	check(not fsrc:find("FireServer") and not fsrc:find("Feel.play"), "r6c no remote sent, no Feel burst per tick")
	local csrc = SPS.Ui.Counters.Source
	check(csrc:find("if coins ~= false then", 1, true) ~= nil, "r6d Counters.popCash skips the coin flight when coins = false")
	local bsrc = SPS.Controllers.Base.Source
	check(bsrc:find('pcall(Net.get, "Base", "AutoCollected")', 1, true) ~= nil, "r6e Controllers/Base listens to Base.AutoCollected behind a pcall (no error if the remote is absent)")
	local feel = SPS.Controllers.Feel.Source
	check(not feel:find('"AutoCollected"', 1, true), "r6f Feel does not listen to Base.AutoCollected (no feel burst per tick)")
end

print(("AutoCollectFeedback: %d passed, %d failed"):format(passed, failed))
