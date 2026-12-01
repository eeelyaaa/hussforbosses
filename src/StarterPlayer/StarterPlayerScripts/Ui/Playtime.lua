--!nonstrict
-- Ui/Playtime (PTR-3, gui-designer): what the client knows about the playtime gifts, in one place, for the three views that show it: the PLAYTIME
-- tab (Ui/Rewards), the countdown chip beside the Rewards slot (Ui/Hud) and, through Config.Alerts, the "!" (Ui/Alerts reads the same State).
-- Requires nothing of the UI (no Hud, no Kit), so every view can require it. Display only: the server owns the seconds, the gifts, the quote
-- and the claim (requirements/playtime-rewards.md sections 2 and 4); nothing here grants or decides anything.
--   Playtime.onState(s)    PlaytimeRewards.State arrived (s2c payload, section 4.2). A payload that is not a table, or says `enabled ~= true`,
--                          leaves the feature OFF for every view: no tab, no chip, no "!". The State never arriving is the same.
--   Playtime.enabled()     the server said the feature is on for this player and sent the gift list
--   Playtime.view()        what to draw now: { enabled, held, active, played, claimable, readyCount, gifts = { { index, at, kind, cash, boost,
--                          seconds, state, remaining } }, next (index of the first locked gift) | nil, nextIn (seconds), allClaimed, dayIn }
--                          The count is derived from the server's State: `seconds` as of the State plus the monotonic clock since it arrived
--                          (only while the server said `active`), never the device's wall clock. A gift the local count has reached but the
--                          server still calls locked shows 1 s left until the server's unlock State arrives (and asks for one, see poll()).
--   Playtime.onChange(fn)  fn() after every State; returns a disconnect function
--   Playtime.poll()        once a second from a view: asks the server for a fresh State when an unlock is overdue (at most one ask per STALE_ASK_S)
--   Playtime.fmt.*         the words for times, in the skin's Names.ui.playtime
--   Playtime.wantTab       "playtime" when the chip was tapped: Ui/Rewards opens on that tab and clears it
--   Playtime.start()       (auto) connects PlaytimeRewards.State; while the family does not exist nothing arrives and every view stays hidden
--   Check seams: Playtime._clock (monotonic seconds, default os.clock), Playtime._fire(family, name, payload) (set by Ui/Rewards), Playtime.reset()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local Config = require(Shared:WaitForChild("Config"))
local Net = require(Shared:WaitForChild("Net"))
local N = Skin.Names

local CFG = Config.UiScreens.PLAYTIME

local Playtime = { AUTO_START = true }
Playtime._clock = os.clock
-- the seam a check (or Ui/Rewards, which routes its own _fire seam here) replaces; the default sends the c2s remote
Playtime._fire = function(family: string, name: string, payload)
	task.spawn(function()
		local ok, remote = pcall(Net.get, family, name)
		if ok and remote then
			remote:FireServer(payload)
		end
	end)
end
Playtime.wantTab = nil

local S = { state = nil, at = 0, subs = {}, lastAsk = -1e9 }

local function now(): number
	return Playtime._clock()
end

local function T(): any
	return N.ui.playtime or {}
end

local function fill(text: string, vals): string
	return (string.gsub(text, "{(%w+)}", function(k)
		local v = vals and vals[k]
		if v == nil then
			return nil
		end
		return tostring(v)
	end))
end

-- ---------------------------------------------------------------- words

local fmt = {}
Playtime.fmt = fmt

-- "3:12" under an hour, "1h 5m" from an hour (the same rule on the chip, the tile and the top line)
function fmt.countdown(sec: number): string
	sec = math.max(0, math.ceil(sec - 1e-6))
	local t = T()
	if sec >= 3600 then
		local h, m = math.floor(sec / 3600), math.floor((sec % 3600) / 60)
		return fill(t.timeHM or "{h}h {m}m", { h = h, m = m })
	end
	return fill(t.timeMS or "{m}:{s}", { m = math.floor(sec / 60), s = string.format("%02d", sec % 60) })
end

-- "12m", "1h 5m": minutes played
function fmt.played(sec: number): string
	sec = math.max(0, math.floor(sec))
	local t = T()
	if sec >= 3600 then
		return fill(t.timeHM or "{h}h {m}m", { h = math.floor(sec / 3600), m = math.floor((sec % 3600) / 60) })
	end
	return fill(t.timeM or "{m}m", { m = math.floor(sec / 60) })
end

function fmt.minutes(seconds: number?): number
	return math.max(1, math.floor((seconds or 0) / 60 + 0.5))
end

-- ---------------------------------------------------------------- state

local function notify()
	for _, fn in ipairs(table.clone(S.subs)) do
		task.spawn(fn)
	end
end

function Playtime.onState(s)
	if typeof(s) ~= "table" then
		return
	end
	if s.enabled ~= true or typeof(s.gifts) ~= "table" or #s.gifts == 0 then
		S.state = { enabled = false } -- the server says off: every view hides
		notify()
		return
	end
	-- a gift row of the wrong shape is dropped with the whole State (the server always sends the 8)
	for _, g in ipairs(s.gifts) do
		if typeof(g) ~= "table" or type(g.index) ~= "number" or type(g.at) ~= "number" or type(g.state) ~= "string" then
			S.state = { enabled = false }
			notify()
			return
		end
	end
	S.state = s
	S.at = now()
	notify()
end

function Playtime.enabled(): boolean
	return S.state ~= nil and S.state.enabled == true
end

function Playtime.state()
	return S.state
end

function Playtime.onChange(fn)
	table.insert(S.subs, fn)
	return function()
		local i = table.find(S.subs, fn)
		if i then
			table.remove(S.subs, i)
		end
	end
end

function Playtime.view()
	local st = S.state
	if not (st and st.enabled == true) then
		return { enabled = false }
	end
	local el = math.max(0, now() - S.at)
	local active = st.active == true
	local played = math.clamp((tonumber(st.seconds) or 0) + (if active then el else 0), 0, 86400)
	local held = st.held == true
	local gifts, ready, nextIdx, claimedN = {}, 0, nil, 0
	for i, g in ipairs(st.gifts) do
		local row = { index = g.index, at = g.at, kind = g.kind, cash = g.cash, boost = g.boost, seconds = g.seconds, state = g.state, big = g.big == true or i == #st.gifts }
		if g.state == "claimed" then
			claimedN += 1
		end
		if held and g.state == "ready" then
			-- the tutorial holds the claim (the clock counts, the server refuses): drawn locked, no countdown, never a green tile
			row.state, row.heldReady = "locked", true
		elseif g.state == "locked" then
			row.remaining = math.max(1, g.at - played) -- reached locally, not yet unlocked by the server: 1 s until its State arrives
			nextIdx = nextIdx or i
		elseif g.state == "ready" then
			ready += 1
		end
		gifts[i] = row
	end
	local nowUnix = (tonumber(st.nowUnix) or 0) + el
	return {
		enabled = true,
		held = held,
		active = active,
		played = played,
		claimable = tonumber(st.claimable) or ready,
		readyCount = ready,
		gifts = gifts,
		next = nextIdx,
		nextIn = if nextIdx then gifts[nextIdx].remaining else nil,
		allClaimed = claimedN == #st.gifts,
		dayIn = if st.nextDayAt then math.max(0, st.nextDayAt - nowUnix) else nil,
		quoteKey = st.quoteKey,
	}
end

function Playtime.request()
	local f = Playtime._fire
	if not f then
		return
	end
	S.lastAsk = now()
	f("PlaytimeRewards", "State", {})
end

-- a view calls this once a second: when the local count has passed the next gift's time for a while and no unlock arrived, ask once
function Playtime.poll()
	local st = S.state
	if not (st and st.enabled == true) then
		return
	end
	local v = Playtime.view()
	if v.next and v.active then
		local g = st.gifts[v.next]
		if g and v.played >= g.at and now() - S.at >= 3 and now() - S.lastAsk >= CFG.STALE_ASK_S then
			Playtime.request()
		end
	end
end

local started = false
function Playtime.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		local ok, remote = pcall(Net.get, "PlaytimeRewards", "State")
		if ok and remote then
			remote.OnClientEvent:Connect(Playtime.onState)
		end
	end)
end

function Playtime.reset()
	S.state, S.at, S.lastAsk = nil, 0, -1e9
	Playtime.wantTab = nil
	notify()
end

return Playtime
