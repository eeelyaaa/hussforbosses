--!nonstrict
-- Controllers/AutoCollectFeedback: what the owner of Auto Collect sees and hears for Base.AutoCollected { amount, spots }
-- (requirements/auto-collect-pass.md, "What the player sees"). Pure logic with injected seams, so a check can drive it with a fake clock.
--   * One "+$N" pop at the cash counter (Counters.popCash with coins = false: no coin flight from the pads), at most one every
--     Config.AutoCollect.FEEDBACK_MIN_S (10 s). The first message pops at once; what arrives inside the window is summed and
--     shown as one pop when the window ends (never lost, never a flood).
--   * The collect sound at most once every SOUND_MIN_S (60 s), through the existing key for a collect (Audio "cash_collect").
--   * No feel burst per tick (Feel's incomeCollect is wired to Base.Collected only, which an auto collect does not send).
-- The numbers come from Config.AutoCollect (written by the server side); until it exists the defaults below match the plan (10 / 60).
local Feedback = {}

local DEFAULT_FEEDBACK_MIN_S, DEFAULT_SOUND_MIN_S = 10, 60

-- deps: { now = () -> number, pop = (amount) -> (), sound = () -> (), delay = (seconds, fn) -> (), feedbackMinS = number?, soundMinS = number? }
function Feedback.new(deps)
	local self = { pops = 0, sounds = 0, pending = 0 }
	local feedbackMin = deps.feedbackMinS or DEFAULT_FEEDBACK_MIN_S
	local soundMin = deps.soundMinS or DEFAULT_SOUND_MIN_S
	local lastPop, lastSound = nil, nil
	local flushScheduled = false

	-- the server's amount is fractional (like Base.Collected's): shown floored, the remainder stays for the next pop; under $1 nothing shows
	local function show(amount: number)
		local n = math.floor(amount)
		if n < 1 then
			return
		end
		local t = deps.now()
		lastPop = t
		self.pending = amount - n
		self.pops += 1
		self.shown = (self.shown or 0) + n
		deps.pop(n)
		if lastSound == nil or t - lastSound >= soundMin then
			lastSound = t
			self.sounds += 1
			deps.sound()
		end
	end

	local function flush()
		flushScheduled = false
		if self.pending >= 1 then
			show(self.pending)
		end
	end

	-- one Base.AutoCollected payload
	function self.onMessage(p)
		if typeof(p) ~= "table" or typeof(p.amount) ~= "number" or p.amount ~= p.amount or p.amount <= 0 then
			return
		end
		self.pending += p.amount
		local t = deps.now()
		if lastPop == nil or t - lastPop >= feedbackMin then
			show(self.pending)
		elseif not flushScheduled then
			flushScheduled = true
			deps.delay(math.max(lastPop + feedbackMin - t, 0), flush)
		end
	end

	return self
end

-- The live instance: real clock, Counters.popCash without coins, Audio "cash_collect". Built on first use; every dependency is looked up when
-- needed and a missing one is skipped (no error).
local live = nil
local function liveInstance()
	if live then
		return live
	end
	local cfg = nil
	pcall(function()
		cfg = require(game:GetService("ReplicatedStorage").Shared.Config).AutoCollect
	end)
	live = Feedback.new({
		now = os.clock,
		feedbackMinS = cfg and cfg.FEEDBACK_MIN_S,
		soundMinS = cfg and cfg.SOUND_MIN_S,
		pop = function(amount)
			local ok, Counters = pcall(function()
				return require(script.Parent.Parent.Ui.Counters)
			end)
			if ok and type(Counters) == "table" and type(Counters.popCash) == "function" then
				pcall(Counters.popCash, amount, nil, false, { pet = "pet_cash", key = "pig" }) -- M7: Penny Pig chip (owners, PET_PROMPTS)
			end
		end,
		sound = function()
			local ok, Audio = pcall(function()
				return require(script.Parent.Audio)
			end)
			if ok and type(Audio) == "table" and type(Audio.play) == "function" then
				pcall(Audio.play, "cash_collect", { own = true })
			end
		end,
		delay = function(s, fn)
			task.delay(s, fn)
		end,
	})
	return live
end

function Feedback.onMessage(p)
	liveInstance().onMessage(p)
end

return Feedback
