--!strict
-- Config/Loading (LOAD-1, gui-loading 2026-12-01): the numbers of the join loading screen (ReplicatedFirst/Loading.client.lua). Seconds and design px.
-- Colours are Tokens names, words are Skin.Names.loading, the icon is Skin.Icons: nothing else lives here.
return {
	-- The screen leaves when the client says it is ready (Players.LocalPlayer attribute READY_ATTR == true, set by the join handshake) AND the HUD exists.
	-- Set NEEDS_HANDSHAKE to false while the handshake is not shipped: ready then means only "the HUD exists" (the screen never waits for a signal that never comes).
	NEEDS_HANDSHAKE = true,
	READY_ATTR = "HFB_ClientReady",
	PROGRESS_ATTR = "HFB_ClientReadyProgress", -- optional number 0..1
	HUD_GUI = "HussHud", -- the HUD's ScreenGui name in PlayerGui (Ui/Hud.build)
	MIN_SHOW_S = 0.6, -- never a flash: shown at least this long
	TIMEOUT_S = 25, -- hard limit: after it the screen fades anyway and a warning is logged (a player is never trapped)
	SLOW_S = 8, -- the "still loading" line appears
	FADE_S = 0.45,
	PRELOAD_ICONS = 16, -- how many of the skin's icons are preloaded (the HUD's first ones); light on purpose
	PRELOAD_TIMEOUT_S = 6, -- the preload never holds the bar longer than this
	DISPLAY_ORDER = 1000, -- above every other ScreenGui
	BAR_W = 420, BAR_H = 26, GLOVE = 96, TITLE = 44, LINE = 22, -- design px in the 874 x 402 frame
	BOB_PX = 6, BOB_S = 0.7, -- the glove's bob (off in reduced motion)
	BAR_CATCHUP = 1.6, -- bar fraction per second it may move toward its target (eases, never jumps back)
}
