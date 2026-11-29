--!strict
-- Shared/BoostRead: the client's read of a player's boosts (M3-FC-1; m3-feedback-contract.md section 4). Systems/Boosts
-- writes Player attribute "Boost_<key>" for every key; this reads it, falling back to the key's base before the first
-- publish. Display and client prediction only (the HUD, the Upgrades panel, the Hold bar's zone drawing): the server
-- judges with its own Boosts.get and never reads these attributes.
local Players = game:GetService("Players")

local Config = require(script.Parent.Config)

local BoostRead = {}

function BoostRead.get(key: string, player: Player?): number
	local spec = Config.Boosts.KEYS[key]
	assert(spec, "BoostRead: unknown key " .. tostring(key))
	local p = player or Players.LocalPlayer
	local v = p and p:GetAttribute(Config.Boosts.ATTR_PREFIX .. key)
	if typeof(v) == "number" and v == v and math.abs(v) ~= math.huge then
		return v
	end
	return spec.base(Config)
end

-- fn(value) whenever the key's attribute changes on that player (local player by default). Returns the connection.
function BoostRead.onChanged(key: string, fn: (number) -> (), player: Player?): RBXScriptConnection?
	local p = player or Players.LocalPlayer
	if not p then
		return nil
	end
	return p:GetAttributeChangedSignal(Config.Boosts.ATTR_PREFIX .. key):Connect(function()
		fn(BoostRead.get(key, p))
	end)
end

-- M5-R-1, for the HUD boost chip (RU-1): seconds left of a timed boost from the last Boosts.State payload
-- ({ timed = { [key] = { endsAt, left } }, nowUnix }) at unix time `now` (the client passes
-- workspace:GetServerTimeNow(), which is unix seconds too). 0 when it is not running. Display only.
function BoostRead.timedLeft(state: any, timedKey: string, now: number?): number
	local t = type(state) == "table" and type(state.timed) == "table" and state.timed[timedKey]
	if type(t) ~= "table" or typeof(t.endsAt) ~= "number" then
		return 0
	end
	local at = now or workspace:GetServerTimeNow()
	return math.max(0, math.floor(t.endsAt - at))
end

-- Minutes left rounded up, as the chip shows them ("12 min"); 0 when not running.
function BoostRead.timedMinutes(state: any, timedKey: string, now: number?): number
	return math.ceil(BoostRead.timedLeft(state, timedKey, now) / 60)
end

return BoostRead
