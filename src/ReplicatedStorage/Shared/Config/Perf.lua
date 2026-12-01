-- Perf: the client draw budgets (M3-50, from the M3-41 measurement `team/verification/m3-41-performance.md`: 136 placed bosses were
-- 763k triangles and 196 shadow draw calls against 300k and 120). Read by Controllers/PlacedLod (placed bosses on the base plots) and
-- Controllers/BossVisuals (roamers' shadows). Tests and probes override at runtime, never by editing this file.
return {
	PLACED = {
		-- Other players' placed bosses, by distance from the camera (the player's OWN plot is always drawn in full):
		FULL_MAX = 8, -- at most this many in full detail, nearest first (the rest drop a level)
		FULL_DIST = 70, -- studs; beyond this a boss is not full detail whatever the count
		BODY_MAX = 16, -- the next level: body groups only (Head, FistL, FistR and Sig are not drawn), at most this many
		BODY_DIST = 130, -- studs; beyond this, or past BODY_MAX, a boss is one tier-coloured block the size of the boss
		SHADOW_DIST = 55, -- studs; a placed boss casts a shadow only inside this ...
		SHADOW_MAX = 10, -- ... and only the nearest this many do (about five shadow draw calls each; own plot included)
		STICKY = 8, -- studs of hysteresis, so a boss on a boundary does not flicker between levels
		TICK_S = 0.25, -- seconds between budget passes
		LABEL_DIST = 70, -- M6 N5: the LV / name label over a placed boss is drawn only within this many studs of the camera
	},
	-- Roamers (BossVisuals), studs from the camera: within NEAR every part casts a shadow, up to DIST only the body groups do, beyond none.
	ROAMER_SHADOW_NEAR = 35,
	ROAMER_SHADOW_DIST = 60,
	-- 2026-12-01 boss outline experiment (the manager: "a black outline on all the bosses"): Controllers/BossVisuals gives a Highlight
	-- (fill clear, outline black from Skin.Effects.bossOutline) to the bosses that matter most on screen. Roblox's official docs (2026-12-01):
	-- 255 Highlights per client, a disabled one still holds a slot, the first rendered costs most (up to 1 ms GPU on mobile), the rest little.
	-- The game's own Highlights (the Base glow on the plot's empty spots up to 17, the Arrow, the bag flash) are on top of this budget.
	BOSS_OUTLINE = true, -- the one switch (the test hook HFB_BossOutline flips it live in Studio)
	OUTLINE_BUDGET = 20, -- at most this many bosses outlined at once (the fought and the carried boss always)
	OUTLINE_TICK_S = 0.25, -- seconds between picks (never per frame)
	OUTLINE_STICKY = 12, -- studs of hysteresis: a boss that holds an outline keeps it unless another is this much nearer
	OUTLINE_MIN_HOLD_S = 1.0, -- an outline is held at least this long before a nearer boss may take it
	OUTLINE_MAX_DIST = 220, -- studs from the camera; beyond this no outline (candidates behind the camera rank after those in front)
}
