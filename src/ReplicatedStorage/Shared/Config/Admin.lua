--!strict
-- Config.Admin: the creator's pet gifts (ADMIN-GIFT; the manager, 2026-12-02: "can you make a way for me the creator of the game,
-- eeelya ... to give people pets? maybe a small simple UI or something. give it to them for free basically"). team/decisions.md,
-- "Creator pet gifts". Server: Systems/AdminGift. Client: Ui/AdminGift. Not behind a feature flag: only the ids below can use it.
--
-- The ONE list of who may give pets. The server reads it on every Profile.Gift call (AdminGift.isCreator); the client never decides.
-- In Studio the AdminAs test hook ('creator' | 'other') replaces this answer for checks (TestHooks.get: nil on Live).
local Admin = {}

Admin.CREATORS = {
	28683760, -- eeelya (the manager's account)
} :: { number }

-- Saved as profile.flags[GIFT_FLAG .. petId] = true (TEAM CALL ADMIN-GIFT-1: `flags` is a map every save version keeps as it is, so a
-- server still on older code never drops a gift; kept through rebirth with `flags`). Removing a gift clears the key.
Admin.GIFT_FLAG = "GiftPet_"

-- Profile.Gift c2s: calls per second at the Net front door (token bucket, Net.limitOk), and give / remove actions accepted per second
-- per creator after that (Net.rateOk, a sliding window). A list request is not an action.
Admin.GIFT_RATE = 4
Admin.ACTION_RATE = 3

-- The panel's list: at most this many players (a server is far smaller; a bound on the payload).
Admin.MAX_ROWS = 60

-- Seconds after a creator joins at which Profile.GiftAccess is sent again (a first send can reach the client before its handler).
Admin.RESEND_S = { 4, 10 }

-- Seconds a push of the list to the creators waits so several changes (a join, seven pass answers) send once.
Admin.PUSH_DEBOUNCE_S = 0.5

-- Pending gifts for a UserId not in the server (TEAM CALL ADMIN-GIFT-2): DataStore "HFB_<Config.Env>_" .. PENDING_STORE, key
-- "gift_<UserId>". Applied PENDING_DELAY_S after that player's profile goes live (and saves), then the entry is cleared.
Admin.PENDING_STORE = "PendingGifts"
Admin.PENDING_DELAY_S = 6

return Admin
