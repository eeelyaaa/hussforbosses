--!strict
-- Systems/Calendar (M7 W1, scripter B, 2026-12-02; contract requirements/m7-contract.md sections 1 and 4, TEAM CALL M7-CT-4): the
-- one c2s fact of the calendar, Profile.Seen { key = 'calendar' } ("the list was opened"), which sets the saved true-only flag
-- flags.CalendarSeen (the chip's "!" goes away). Nothing else lives here: the windows are Shared/Calendar, Events.State is
-- Systems/Events (scripter A).
-- Validation, in order (each answer is silent: Profile.Seen has no reply):
--   'off'    flag CALENDAR is off on the server (nothing written)
--   'bad'    key is not one of KEYS (type, value), or the payload carries anything else
--   'dup'    this player already sent this key this session (later ones dropped; the Net rate is 1 / s on top)
--   'state'  no live profile yet (not marked: the client may send it again later) or the write was refused
--   'already' the saved flag is already true (marked for the session; nothing written)
--   nil      written: one Session.mutate (flags are not a protected field, so no claim)
-- The remote is registered only when Net's contract has Profile.Seen (scripter A's Net line, wave gate); without it start() does
-- nothing and Calendar.stats.remote stays false, so this file never breaks a sync that lacks the line.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config) :: any
local Net = require(Shared.Net) :: any
local Session = require(script.Parent.Parent.Data.Session) :: any

local Calendar = {}

Calendar.FLAG = "CALENDAR"
-- key -> the saved flag it sets (Config.Calendar.SEEN_FLAG is the calendar's)
Calendar.KEYS = { calendar = "CalendarSeen" } :: { [string]: string }

Calendar.stats = { remote = false, written = 0, refused = {} :: { [string]: number } }

local seenThisSession: { [any]: { [string]: boolean } } = {}

local function flagName(key: string): string
	if key == "calendar" and Config.Calendar and type(Config.Calendar.SEEN_FLAG) == "string" then
		return Config.Calendar.SEEN_FLAG
	end
	return Calendar.KEYS[key]
end

local function refuse(why: string): string
	Calendar.stats.refused[why] = (Calendar.stats.refused[why] or 0) + 1
	return why
end

-- The handler (also called by the checks with a stand-in). Returns the refusal reason, or nil when the flag was written.
function Calendar.seen(player: any, payload: any): string?
	if not Config.Features.on(Calendar.FLAG) then
		return refuse("off")
	end
	if type(payload) ~= "table" then
		return refuse("bad")
	end
	for k in pairs(payload) do
		if k ~= "key" then
			return refuse("bad")
		end
	end
	local key = payload.key
	if type(key) ~= "string" or #key > 16 or Calendar.KEYS[key] == nil then
		return refuse("bad")
	end
	local mine = seenThisSession[player]
	if mine and mine[key] then
		return refuse("dup")
	end
	local p = Session.get(player)
	if not p or type(p.flags) ~= "table" then
		return refuse("state")
	end
	local name = flagName(key)
	local function mark()
		local t = seenThisSession[player]
		if not t then
			t = {}
			seenThisSession[player] = t
		end
		t[key] = true
	end
	if p.flags[name] == true then
		mark()
		return refuse("already")
	end
	local ok = Session.mutate(player, function(q: any)
		q.flags[name] = true
	end)
	if not ok then
		return refuse("state")
	end
	mark()
	Calendar.stats.written += 1
	return nil
end

-- Studio checks: forget this session's marks for a player (a stand-in reused across rows).
function Calendar.forget(player: any)
	seenThisSession[player] = nil
end

function Calendar.start()
	Players.PlayerRemoving:Connect(function(player)
		seenThisSession[player] = nil
	end)
	local fam = Net.FAMILIES.Profile
	if not (fam and fam.Seen) then
		-- scripter A's Net line not merged yet: nothing to listen to
		return
	end
	Net.onServerEvent("Profile", "Seen", function(player: Player, payload: any)
		Calendar.seen(player, payload)
	end)
	Calendar.stats.remote = true
end

return Calendar
