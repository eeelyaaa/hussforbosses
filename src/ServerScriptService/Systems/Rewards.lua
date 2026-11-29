--!strict
-- Systems/Rewards: daily rewards (G10), the group join reward (G11), the invite-a-friend reward (G12).
-- STUB by M5-C-1 (m5-contract.md sections 1, 6); filled by M5-R-1 (W2) to m5-design.md sections 4-5 and
-- vault/roblox-docs/social-rewards-policy.md. Remotes: Net family Rewards. Saves (claim "Rewards"): daily,
-- groupRewarded, referredBy, referralWelcomed, referralDone, invites (m5-contract.md section 0). Boosts through
-- Systems/Boosts.addTimed. Analytics through Systems/Analytics (one call per step).
--
-- What exists now (the API later tasks code against; the stub hooks no remote, so nothing can be claimed yet):
--   Rewards.VALIDATE[name](payload) -> (ok, reason?)   pure shape checks of each c2s payload (type, range, set); the
--                                                    handler still checks state, rate gaps and the quote (R-1)
--   Rewards.today() -> number                        the UTC day number (HFB_DailyDay in Studio)
--   Rewards.cards(profile, incomePerS, highestZone) -> { card x7 }   pure: what each daily card grants NOW (the quote's
--                                                    cards; shown = granted: the claim grants the quoted card)
--   Rewards.claimable(profile, today?) -> boolean    today's card not yet taken (and the tutorial done: D 4.2)
--   Rewards.state(player) -> table?                  the Rewards.State payload (nil until R-1)
--   Rewards.onGranted(fn(player, action, info))      after any grant (Alerts, Feel, Analytics listen; R-1 fires it)
--   Rewards.start()
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ids = require(Shared.Ids)
local Net = require(Shared.Net)
local TestHooks = require(Shared.TestHooks)

local Rewards = {}
Rewards.STUB = true -- R-1 sets false

-- ---------------------------------------------------------------- validators (pure)
Rewards.VALIDATE = {
	Quote = function(_p: any): (boolean, string?)
		return true -- {} (any extra keys ignored)
	end,
	Claim = function(p: any): (boolean, string?)
		if not Net.isShortString(p.quoteKey, 64) or #p.quoteKey == 0 then
			return false, "bad"
		end
		return true
	end,
	GroupClaim = function(_p: any): (boolean, string?)
		return true
	end,
	GroupPromptReport = function(p: any): (boolean, string?)
		if not Net.isOneOf(p.stage, Ids.GROUP_PROMPT_STAGES) then
			return false, "bad"
		end
		if p.stage == "result" and not Net.isOneOf(p.status, Ids.GROUP_PROMPT_STATUS) then
			return false, "bad"
		end
		if p.stage ~= "result" and p.status ~= nil then
			return false, "bad"
		end
		return true
	end,
	InviteReport = function(p: any): (boolean, string?)
		if not Net.isOneOf(p.stage, Ids.INVITE_STAGES) then
			return false, "bad"
		end
		return true
	end,
}

-- ---------------------------------------------------------------- pure helpers (R-1 keeps or replaces them)
function Rewards.today(): number
	local hook = TestHooks.get("DailyDay")
	if typeof(hook) == "number" and hook == hook and hook >= 0 then
		return math.floor(hook)
	end
	return math.floor(os.time() / Config.Rewards.DAY_S)
end

-- Cash for `minutes` of income, at least `min` (D 4.1 / 5.2 / 5.3).
function Rewards.cashFor(incomePerS: number, minutes: number, min: number): number
	local v = (if typeof(incomePerS) == "number" and incomePerS == incomePerS and incomePerS > 0 then incomePerS else 0) * minutes * 60
	return math.floor(math.max(v, min) + 0.5)
end

-- The 7 daily cards at today's values: { kind, cash?, boost?, seconds?, creatureId? }. highestZone = the highest home
-- zone beaten (1 if none): day 7's Epic is Ids.creature(highestZone, 4).
function Rewards.cards(_profile: any, incomePerS: number, highestZone: number?): { any }
	local out = {}
	local zone = math.clamp(math.floor(tonumber(highestZone) or 1), 1, 6)
	for i, row in ipairs(Config.Rewards.DAILY) do
		local c: any = { kind = row.kind, index = i }
		if row.kind == "boost" then
			c.boost, c.seconds = row.boost, row.seconds
		else
			c.cash = Rewards.cashFor(incomePerS, row.minutes, row.min)
		end
		if row.kind == "boss" then
			c.creatureId = Ids.creature(zone, row.tier)
		end
		out[i] = c
	end
	return out
end

function Rewards.claimable(profile: any, today: number?): boolean
	if type(profile) ~= "table" or type(profile.daily) ~= "table" then
		return false
	end
	if profile.tutorialDone ~= true then
		return false -- D 4.2: never before the tutorial ends (its last step opens the screen with day 1 ready)
	end
	return (today or Rewards.today()) > (tonumber(profile.daily.lastDay) or 0)
end

-- ---------------------------------------------------------------- runtime API (filled by R-1)
local granted: { (Player, string, any) -> () } = {}
function Rewards.onGranted(fn: (Player, string, any) -> ())
	table.insert(granted, fn)
end
Rewards._granted = granted -- R-1 fires: for _, fn in ipairs(Rewards._granted) do task.spawn(fn, player, action, info) end

function Rewards.state(_player: Player): any?
	return nil
end

function Rewards.start()
	-- R-1: hook Rewards.Quote / Claim / GroupClaim / GroupPromptReport / InviteReport with Net.onServerEvent, each payload
	-- through Rewards.VALIDATE first; read GetJoinData on a first join (retries); the Referrals inbox loop.
end

return Rewards
