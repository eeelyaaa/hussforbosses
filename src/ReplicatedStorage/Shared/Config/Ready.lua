--!strict
-- Config.Ready: the "client ready, resend" step and the Upgrades State request (REL-UPG-3, scripter-upgstale, 2026-12-01).
-- Server: Systems/ClientReady, Systems/Training. Client: Controllers/ClientReady, Ui/Upgrades. Remotes: Net Profile.Ready, Upgrades.State (c2s).
local Ready = {}

-- Server
Ready.COOLDOWN_S = 5 -- Profile.Ready: at most one answer per player per this many seconds (the client's retries are farther apart)
Ready.JOIN_SETTLE_S = 0.5 -- a Ready that came before the profile was live is answered this long after the join (the join's own sends first)
Ready.UPGRADES_REQUEST_COOLDOWN_S = 2 -- Upgrades.State c2s: at most one forced State answer per player per this many seconds

-- Client
Ready.CLIENT_DELAY_S = 0.25 -- after the last module started: deferred connects land first
Ready.CLIENT_RETRY_S = 8 -- no 'done' after this long: ask again
Ready.CLIENT_TRIES = 4 -- at most this many asks per session (the loading screen has its own timeout)

return Ready
