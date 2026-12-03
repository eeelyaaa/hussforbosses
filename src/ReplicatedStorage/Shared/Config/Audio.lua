--!strict
-- Config.Audio: every number of the client sound layer (M4-05, scripter-sound; team/requirements/m4-sound-map.md). Read by
-- Controllers/Audio and ReplicatedFirst/Music.client.lua only. Ids, volumes, group and 2D/3D of each key are the SKIN's
-- (Skins/<id>/Sounds.lua `m4`); this file holds what is structure: voices, rolloff, variation, priority, ducking, fall-backs.
-- Tests override at runtime (Audio._setup), never by editing this file.
local Audio = {}

-- ---------------------------------------------------------------------------------------------- mix groups
-- SoundGroups under SoundService, named HFB_<name>. Burst and Effects (M1) sit inside Gameplay. Settings: the Music slider drives
-- Music and Ambience, the Effects slider drives every other group (Ui/Settings -> Audio.setVolumes). Priority when two collide
-- (the map): F and the Perfect sting, heart lost and heartbeat, hits, boss voices and attacks, cash and UI, others' sounds and
-- roaming steps, ambience, music: the KEYS rows' `prio` (higher wins).
Audio.GROUPS = { "UI", "Gameplay", "Pets", "Events", "Ambience", "Music" }
Audio.MUSIC_GROUPS = { Music = true, Ambience = true } -- the Music slider
Audio.GROUP_VOICES = { UI = 3, Gameplay = 8 } -- never more at once (the map); a higher `prio` takes over the lowest running voice

-- ---------------------------------------------------------------------------------------------- variation
-- subtle: PlaybackSpeed steps 0.96 / 1.00 / 1.04 (never the same step twice running), +-1 dB. wide (steps, voices, chirps):
-- uniform +-5 %, +-1.5 dB. none: one file, played as it is. (upload-list.md, "Can Roblox pitch / volume variation stand in")
Audio.VARY = {
	subtle = { steps = { 0.96, 1.0, 1.04 }, db = 1 },
	wide = { spread = 0.05, db = 1.5 },
	none = {},
}

-- ---------------------------------------------------------------------------------------------- pitch by tier (sound-direction.md)
Audio.TIER_VOICE = { 1.15, 1.08, 1.0, 0.93, 0.86, 0.80 } -- boss voice PlaybackSpeed, tier 1..6
Audio.TIER_ATTACK = { 1.07, 1.04, 1.0, 0.97, 0.93, 0.90 } -- wind-up / impact PlaybackSpeed, tier 1..6
Audio.BODY_PITCH_STEP = 0.02 -- a body type without its own file plays body type 1's at x1.0 .. x0.9 (type 2 = 1.0, 3 = 0.98 ...)
Audio.STEP_SLOW_TIER = 4 -- tier 4+ bosses step at x0.92
Audio.STEP_SLOW = 0.92

-- ---------------------------------------------------------------------------------------------- the rules the map gives
Audio.STEP_RANGE = 70 -- RETIRED (REL-AUDIO-1: bosses make no walk sound; nothing reads the STEP_* rows any more)
Audio.TITAN_STEP_RANGE = 110
Audio.STEP_PER_BOSS_S = 0.25
Audio.OTHERS_GAIN = 0.45 -- a hit or attack of a fight that is not the player's: x this (the map's 0.20 / 0.45)
Audio.F_VOICE_DUCK = 0.7 -- a boss voice plays x this (-3 dB) while F plays
Audio.REFUSE_GAP_S = 0.5 -- ui_refuse, at most one per
Audio.HOVER_GAP_S = 0.06
Audio.PRESS_DEFER = true -- ui_press waits one frame and is dropped when a result sound played in that frame (a press that also plays a result plays only the result)
Audio.PRESS_RESULT_WINDOW_S = 0.12
Audio.COLLECT_STEP = 0.04 -- cash_collect speed steps up 4 % per pad in a row ...
Audio.COLLECT_RESET_S = 1.5 -- ... and resets after this long
Audio.COLLECT_MAX_STEPS = 8
Audio.CASH_TICK_GREEN_S = 5
Audio.CASH_TICK_DOT_S = 10
Audio.BED_FADE_S = 1.5 -- ambience crossfade on a zone change
Audio.PERFECT_THUD_DB = 2 -- the three thuds of a perfect burst
Audio.BIG_THUD = { speed = 0.90, db = 3 } -- beat 3 of a three
Audio.HEARTBEAT = { period = 0.85, dubGap = 0.18, dubGain = 0.7 }
Audio.LAST_HEART_IMPACT = { db = 2, speed = 0.92, lossAfter = 0.05 }
Audio.SECOND_IMPACT = { speed = 1.10, db = -4 }
Audio.DEFEAT = { hit = 0.45, sting = 0.50, pop = 0.80 } -- seconds after bossDefeated: voice at 0
-- M4-GATE-2 triggers: carry steps, the landing step, the dropped boss that ran out, the crate, the spin ticks, the pet chirp
Audio.CARRY_STEPS = false -- REL-AUD-2 (the manager, 2026-12-01: "there is still that weird walking sound when a user is carrying a boss. I don't know if I like that"): the repeating carry footstep is off; the single landing thud after a jump stays. true brings the steps back.
Audio.CARRY_STEP_S = 0.36 -- between carry steps at walk speed 24 (scaled by 24 / WalkSpeed)
Audio.CARRY_LAND_DB = 3 -- the landing step
Audio.SPIN_TICKS = { { at = 0, speed = 1.3 }, { at = 0.10, speed = 1.2 }, { at = 0.22, speed = 1.1 }, { at = 0.38, speed = 1.0 } } -- ui_press, slowing
Audio.SPIN_REVEAL_DELAY_S = 0.55 -- the reveal's sound waits for the ticks (only when the tick key is wired)
Audio.CHIRP_GAP_S = 20 -- pet_chirp, at most one per
Audio.CHIRP_LOOP_S = 7 -- how often the chirp is tried
Audio.SPIN_SPEED = { 0.9, 1.0, 1.1, 1.2, 1.3, 1.4 } -- the spin reveal's upgrade_buy by the won tier 1..6

-- ---------------------------------------------------------------------------------------------- ducking (Music; Ambience never)
-- name = { mult, hold seconds (nil = until released) }. The lowest running multiplier wins; attack and release in seconds.
Audio.DUCK = {
	fight = { 0.5 }, -- held while a fight runs
	perfect_sting = { 0.5, 0.8 },
	boss_defeat = { 0.5, 1.2 },
	titan_arrive = { 0.5, 2.2 },
	rush_start = { 0.5, 1.2 },
	cash_big = { 0.5, 1.2 },
	spin = { 0.25, 2.5 }, -- the spin's slow-down and reveal
	-- M5 (m5-sound-map.md "rolloff and ducking" column)
	streak_day7 = { 0.5, 1.7 },
	chest_open = { 0.5, 1.0 },
	reward_card = { 0.5, 0.8 },
	tut_done = { 0.5, 1.5 },
	bagboss_defeat = { 0.5, 1.2 },
	-- M7 (m7-sound-map.md): the loud moments take the music down as the Titan's arrival does
	giant_here = { 0.5, 2.2 },
	giant_arrive = { 0.5, 2.0 },
	giant_down = { 0.5, 2.0 },
	giant_win = { 0.5, 1.8 },
	meter_full = { 0.5, 1.4 },
	underdog = { 0.5, 1.4 },
	-- M7.5 (m75-sound-map.md "Ducking"): the moment worth filming plays alone
	rex_collapse = { 0.5, 2.0 },
	gate7_open = { 0.5, 2.0 },
}
Audio.DUCK_ATTACK_S = 0.12
Audio.DUCK_RELEASE_S = 0.6
Audio.DUCKS_AMBIENCE = false -- the map: beds are never ducked

-- ---------------------------------------------------------------------------------------------- music (ReplicatedFirst/Music.client.lua)
Audio.MUSIC_CROSSFADE_S = 2
Audio.MUSIC_FIRST_FADE_S = 1.5

-- ---------------------------------------------------------------------------------------------- loading
-- Tier A (upload-list.md): the keys the preload covers; every other key builds its Sounds on first use and loads then.
Audio.TIER_A = {
	"perfect_sting", "hit_small", "hit_medium", "hit_large", "heart_lost", "fight_start", "fight_lost", "boss_defeat", "pop_lift", "hazard_hit",
	"upgrade_buy", "cash_collect", "cash_tick", "cash_big", "ui_press", "ui_open", "ui_close", "ui_refuse", "pet_equip",
	"brick_thump", "carry_step", "titan_arrive", "rush_start", "announce",
	"voice_z1", "windup_b1", "impact_b1", "bed_hub", "music", -- REL-AUDIO-1: step_b1 left tier A (boss walk sounds removed)
}

-- A key with no wired id falls back as the upload list says (same family only). value = { key, speed multiplier }.
-- Generated rows: thud_bag2..6 -> the M1 thud.bag1 set (Audio code, not a key); voice_z2..6 -> voice_z1; windup_b2..7, impact_b2..7,
-- step_b2..7 -> body type 1 at BODY_PITCH_STEP per type; element_z* -> silence; perfect_sting -> the M1 sting; music -> silence;
-- bed_z1..6 -> bed_hub.
Audio.FALLBACK_VOICE = "voice_z1"
Audio.FALLBACK_BED = "bed_hub"

-- ---------------------------------------------------------------------------------------------- per key
-- len = file length in seconds (the voice is busy that long when TimeLength has not loaded yet); max = voices of this key;
-- vary = a VARY row; prio = collision priority; rolloff = { min, max } studs when the key is heard in space;
-- rolloffOther = the same for a key that is 2D for the player's own fight but 3D at the boss for anyone else's.
Audio.KEYS = {
	perfect_sting = { len = 0.5, max = 1, vary = "none", prio = 100 },
	hit_medium = { len = 0.24, max = 2, vary = "subtle", prio = 80, rolloffOther = { 8, 60 } },
	boss_defeat = { len = 1, max = 1, vary = "none", prio = 70, rolloffOther = { 8, 70 } },
	titan_arrive = { len = 2, max = 1, vary = "none", prio = 70 },
	rush_start = { len = 1, max = 1, vary = "none", prio = 70 },
	pet_equip = { len = 0.8, max = 1, vary = "none", prio = 60 },
	upgrade_buy = { len = 0.8, max = 2, vary = "none", prio = 60 },
	ui_press = { len = 0.2, max = 2, vary = "none", prio = 60 },
	music = { len = 30.04, max = 1, vary = "none", prio = 10 },
	ui_open = { len = 0.4, max = 1, vary = "none", prio = 60 },
	ui_close = { len = 0.35, max = 1, vary = "none", prio = 60 },
	ui_refuse = { len = 0.3, max = 1, vary = "none", prio = 60 },
	ui_toggle = { len = 0.2, max = 1, vary = "none", prio = 60 },
	ui_hover = { len = 0.1, max = 1, vary = "none", prio = 60 },
	hit_small = { len = 0.2, max = 2, vary = "subtle", prio = 80, rolloffOther = { 8, 60 } },
	hit_large = { len = 0.29, max = 2, vary = "subtle", prio = 80, rolloffOther = { 8, 60 } },
	brick_thump = { len = 0.19, max = 2, vary = "subtle", prio = 80, rolloff = { 8, 60 } },
	brick_snap = { len = 0.14, max = 2, vary = "subtle", prio = 80, rolloff = { 8, 60 } },
	pop_lift = { len = 0.29, max = 1, vary = "none", prio = 60 },
	pop_deflate = { len = 0.25, max = 1, vary = "none", prio = 60 },
	crate_knock = { len = 0.25, max = 2, vary = "subtle", prio = 60, rolloff = { 8, 60 } },
	carry_step = { len = 0.3, max = 2, vary = "wide", prio = 40, rolloff = { 6, 45 } },
	hazard_hit = { len = 0.29, max = 1, vary = "subtle", prio = 70 },
	heart_lost = { len = 0.45, max = 1, vary = "none", prio = 90 },
	heartbeat = { len = 0.2, max = 2, vary = "none", prio = 90 },
	fight_start = { len = 0.6, max = 1, vary = "none", prio = 70 },
	fight_lost = { len = 0.9, max = 1, vary = "none", prio = 70 },
	enrage_roar = { len = 0.7, max = 1, vary = "none", prio = 70, rolloff = { 10, 90 } },
	cash_tick = { len = 0.25, max = 1, vary = "subtle", prio = 60 },
	cash_collect = { len = 0.7, max = 1, vary = "none", prio = 60 },
	cash_big = { len = 1.2, max = 1, vary = "none", prio = 60 },
	coin_run = { len = 0.8, max = 1, vary = "none", prio = 60 },
	pet_chirp = { len = 0.3, max = 1, vary = "wide", prio = 60, rolloff = { 6, 40 } },
	titan_soon = { len = 0.8, max = 1, vary = "none", prio = 60 },
	titan_leaving = { len = 0.5, max = 1, vary = "none", prio = 60 },
	rush_end = { len = 0.9, max = 1, vary = "none", prio = 60 },
	announce = { len = 0.6, max = 1, vary = "none", prio = 60 },
	titan_step = { len = 0.33, max = 1, vary = "wide", prio = 60, rolloff = { 12, 110 } },
	thud_bag2 = { len = 0.23, max = 2, vary = "subtle", prio = 80, rolloffOther = { 8, 60 } },
	thud_bag3 = { len = 0.25, max = 2, vary = "subtle", prio = 80, rolloffOther = { 8, 60 } },
	thud_bag4 = { len = 0.25, max = 2, vary = "subtle", prio = 80, rolloffOther = { 8, 60 } },
	thud_bag5 = { len = 0.25, max = 2, vary = "subtle", prio = 80, rolloffOther = { 8, 60 } },
	thud_bag6 = { len = 0.25, max = 2, vary = "subtle", prio = 80, rolloffOther = { 8, 60 } },
	step_b1 = { len = 0.19, max = 4, vary = "wide", prio = 40, rolloff = { 8, 70 } },
	step_b2 = { len = 0.25, max = 4, vary = "wide", prio = 40, rolloff = { 8, 70 } },
	step_b3 = { len = 0.25, max = 4, vary = "wide", prio = 40, rolloff = { 8, 70 } },
	step_b4 = { len = 0.25, max = 4, vary = "wide", prio = 40, rolloff = { 8, 70 } },
	step_b5 = { len = 0.25, max = 4, vary = "wide", prio = 40, rolloff = { 8, 70 } },
	step_b6 = { len = 0.25, max = 4, vary = "wide", prio = 40, rolloff = { 8, 70 } },
	step_b7 = { len = 0.25, max = 4, vary = "wide", prio = 40, rolloff = { 8, 70 } },
	windup_b1 = { len = 0.12, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	windup_b2 = { len = 0.12, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	windup_b3 = { len = 0.12, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	windup_b4 = { len = 0.12, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	windup_b5 = { len = 0.12, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	windup_b6 = { len = 0.12, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	windup_b7 = { len = 0.12, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	impact_b1 = { len = 0.2, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	impact_b2 = { len = 0.2, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	impact_b3 = { len = 0.2, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	impact_b4 = { len = 0.2, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	impact_b5 = { len = 0.2, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	impact_b6 = { len = 0.2, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	impact_b7 = { len = 0.2, max = 3, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	voice_z1 = { len = 0.5, max = 2, vary = "wide", prio = 70, rolloff = { 10, 80 } },
	voice_z2 = { len = 0.5, max = 2, vary = "wide", prio = 70, rolloff = { 10, 80 } },
	voice_z3 = { len = 0.5, max = 2, vary = "wide", prio = 70, rolloff = { 10, 80 } },
	voice_z4 = { len = 0.5, max = 2, vary = "wide", prio = 70, rolloff = { 10, 80 } },
	voice_z5 = { len = 0.5, max = 2, vary = "wide", prio = 70, rolloff = { 10, 80 } },
	voice_z6 = { len = 0.36, max = 2, vary = "wide", prio = 70, rolloff = { 10, 80 } },
	element_z1 = { len = 0.15, max = 2, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	element_z2 = { len = 0.15, max = 2, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	element_z3 = { len = 0.15, max = 2, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	element_z4 = { len = 0.15, max = 2, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	element_z5 = { len = 0.15, max = 2, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	element_z6 = { len = 0.15, max = 2, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	bed_hub = { len = 30, max = 1, vary = "none", prio = 20 },
	bed_z1 = { len = 30, max = 1, vary = "none", prio = 20 },
	bed_z2 = { len = 30, max = 1, vary = "none", prio = 20 },
	bed_z3 = { len = 30, max = 1, vary = "none", prio = 20 },
	bed_z4 = { len = 30, max = 1, vary = "none", prio = 20 },
	bed_z5 = { len = 30, max = 1, vary = "none", prio = 20 },
	bed_z6 = { len = 33.47, max = 1, vary = "none", prio = 20 },
}

-- ---------------------------------------------------------------------------------------------- M5 (M5-S-2, m5-sound-map.md)
-- The 32 M5 keys. Their ids, volume, group and 2D/3D are Skins/<id>/Sounds.lua `m5`; the structure is here. A separate table from KEYS so the M4
-- set stays 83 keys (checks/AudioM4); Controllers/Audio looks a key up in KEYS, then KEYS_M5. Id 0 = silent: no cross-key fall-back for an M5 key
-- (TEAM CALL M5-S2-1: a fall-back would double the M4 cues that BossMoves and Feel still play: windup_b, impact_b, heart_lost).
-- Same columns as KEYS. prio: counter 96 > strike 94 > last heart 93 > heart 92 > the boss's own cues 70 (the map's TEAM CALL 4).
Audio.KEYS_M5 = {
	windup_swing = { len = 1.00, max = 3, vary = "none", prio = 70, rolloff = { 10, 80 } },
	windup_pull = { len = 0.51, max = 3, vary = "none", prio = 70, rolloff = { 10, 80 } },
	windup_heavy = { len = 1.00, max = 3, vary = "none", prio = 70, rolloff = { 10, 80 } },
	windup_flap = { len = 1.00, max = 3, vary = "none", prio = 70, rolloff = { 10, 80 } },
	chain_rattle = { len = 0.90, max = 2, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	counter_sting = { len = 0.50, max = 1, vary = "subtle", prio = 96 },
	strike_hit = { len = 0.35, max = 1, vary = "subtle", prio = 94 },
	heart_break = { len = 0.40, max = 1, vary = "subtle", prio = 92 },
	heart_last = { len = 0.60, max = 1, vary = "none", prio = 93 },
	stagger = { len = 0.71, max = 3, vary = "subtle", prio = 75, rolloff = { 10, 80 } },
	dodge = { len = 0.50, max = 1, vary = "none", prio = 70 },
	chest_shake = { len = 0.50, max = 1, vary = "none", prio = 60 },
	streak_day7 = { len = 1.60, max = 1, vary = "none", prio = 85 },
	chest_open = { len = 0.90, max = 1, vary = "none", prio = 80 },
	group_claim = { len = 0.80, max = 1, vary = "none", prio = 60 },
	invite_reward = { len = 0.80, max = 1, vary = "none", prio = 60 },
	boost_start = { len = 1.10, max = 1, vary = "none", prio = 60 },
	boost_end = { len = 0.50, max = 1, vary = "none", prio = 55 },
	ui_stamp = { len = 0.30, max = 1, vary = "subtle", prio = 60 },
	reward_card = { len = 0.31, max = 1, vary = "none", prio = 80 },
	reveal_sting = { len = 0.48, max = 1, vary = "none", prio = 80 },
	rebirth_sting = { len = 2.50, max = 1, vary = "none", prio = 85 },
	tut_step = { len = 0.20, max = 1, vary = "subtle", prio = 60 },
	tut_done = { len = 1.40, max = 1, vary = "none", prio = 80 },
	zone_first = { len = 1.30, max = 1, vary = "none", prio = 60 },
	zone_repeat = { len = 0.40, max = 1, vary = "none", prio = 55 },
	bagboss_thud = { len = 0.16, max = 2, vary = "subtle", prio = 80, rolloffOther = { 8, 60 } },
	bagboss_defeat = { len = 1.74, max = 1, vary = "none", prio = 85, rolloffOther = { 8, 70 } },
	ui_pop = { len = 0.30, max = 3, vary = "subtle", prio = 60 },
	ui_tab = { len = 0.07, max = 3, vary = "subtle", prio = 60 },
	ui_count = { len = 0.04, max = 2, vary = "subtle", prio = 60 },
	ui_badge = { len = 0.15, max = 1, vary = "subtle", prio = 60 },
}
-- Preloaded with tier A (the fight keys: a riser that loads on its first play would miss its strike). The other M5 keys build on first use.
Audio.TIER_A_M5 = {
	"windup_swing", "windup_pull", "windup_heavy", "windup_flap", "chain_rattle", "counter_sting", "strike_hit", "heart_break", "heart_last", "stagger",
	"bagboss_thud",
}

-- The fight-back wind-up cue (FightEvents 'windup'). Per body type (TEAM CALL 1 of the map); the Bag Brute (z1_t0) plays chain_rattle.
-- align "end": a 1.0 s riser whose END meets strikeAt: PlaybackSpeed = clamp(len / windupS, speedMin, speedMax), start TimePosition =
-- max(0, len - remaining x speed), and the start is delayed by whatever is left over (a 1.4 s wind-up at x0.8 ends 0.15 s early otherwise).
-- align "start": plays at windupAt at x1 (a pull and a rattle are not risers). Tier slowTier+ bosses play x slow.
Audio.WINDUP = {
	byBodyType = { [1] = "windup_swing", [2] = "windup_pull", [3] = "windup_swing", [4] = "windup_heavy", [5] = "windup_swing", [6] = "windup_flap", [7] = "windup_flap" },
	bagBoss = "chain_rattle",
	bagBossCreature = "z1_t0",
	align = { windup_swing = "end", windup_heavy = "end", windup_flap = "end", windup_pull = "start", chain_rattle = "start" },
	speedMin = 0.8,
	speedMax = 1.5,
	slowTier = 4,
	slow = 0.92,
	defaultS = 1.0, -- when an event carries no times
}
Audio.COUNTER_STAGGER_DELAY_S = 0.05 -- the stagger follows the counter sting by this
Audio.STRIKE_GATE_S = 0.34 -- strike_hit + the heart sound: at most one pair per (as the red edge flash)
Audio.REVEAL_STEP = 1.059 -- reveal_sting: speed x this per tier above Rare (one tone step)
Audio.REVEAL_RARE_TIER = 3
Audio.COUNT = { gap = 0.06, max = 6, step = 0.04, idle = 0.5 } -- ui_count / cash tick: >= gap apart, at most max a roll (idle ends a roll), speed +step each
Audio.BADGE_GAP_S = 2 -- ui_badge, at most one per
Audio.TUT_STEP_GAP_S = 0.5 -- tut_step, never two inside
Audio.STACK = { n = 2, window = 0.1 } -- the fun layer: never more than n sounds inside window (m5-fun-ui section 5)
Audio.ZONE_GAP_S = 1.0 -- the zone sting from Zones.Entered and the Kit's zone_card kind: one
Audio.CHEST_RECENT_S = 3 -- a chest sound this recent: boost_start waits BOOST_AFTER_CHEST_S, and a chest_open is day 7 when Rewards.Result said so
Audio.BOOST_AFTER_CHEST_S = 0.6

-- ---------------------------------------------------------------------------------------------- M6 (M6-CT-1, m6-contract.md section 4)
-- Numbers: m6-sound-map.md (AU-0) s1-s5 and m6-design.md s2/s3 (GD-1). Owner from W1: M6-AU-1 (it wires them; nothing reads them
-- before AU-1 lands, so the place sounds as before). Ids, volumes, group and 2D/3D of each key are Skins/<id>/Sounds.lua `m6`.
-- Music and wind by AREA (N2, N9): the hub (zone 0, Audio.setZone / ZoneLighting.onZone) plays music_lobby and NO wind; the lane
-- (any zone >= 1) plays music_lane, crossfaded at the change; lane_wind replaces the wind beds and plays only while the player RUNS.
Audio.AREA = {
	HUB_ZONE = 0, -- Audio.setZone(0) = the hub; 1..6 = the lane and its zones
	MUSIC = { hub = "music_lobby", lane = "music_lane" } :: { [string]: string },
	CROSSFADE_S = 2, -- = MUSIC_CROSSFADE_S; never restarts on respawn, a window, or re-entering the same area
	HUB_BED = false, -- bed_hub silent in the hub (the manager: "no wind" there)
	WIND = {
		key = "lane_wind",
		REPLACES = { "bed_z1", "bed_z2", "bed_z4" }, -- the wind beds; other beds (waves, rumble, drone) keep their level (TEAM CALL M6-PL-6)
		RUN_SPEED = 6, -- studs/s of the root's flat velocity at or over which the player counts as running (TEAM CALL M6-CT1-6: a quarter of Carry.WALK 24)
		FADE_IN_S = 0.6,
		FADE_OUT_S = 1.0, -- when still, in a fight, or carrying and stopped
		DECIDE_S = 0.25, -- the run gate is decided this often (AudioM6's real-play probe samples at the same step)
	},
	-- while a key's id is 0 (not wired): what plays instead (m6-sound-map.md s5 "Fall-backs"); nil = silence
	FALLBACK = {
		music_lobby = "music",
		music_lane = "music",
		lane_wind = { key = "bed_z1", volume = 0.05 },
		hit_weight = { "heart_break", "strike_hit" }, -- today's strike sound
	} :: { [string]: any },
	HIT_WEIGHT1_STRIKE_MULT = 0.8, -- weight 1 also plays strike_hit x this (s5 "Hits")
	BAG_PERFECT_MULT = 1.15, -- bag_hit_chain layers x this on a perfect burst
	BAG_AUTO_MULT = 0.5, -- and x this on an Auto Punch burst (the fatigue rule's -6 dB)
}
-- The M6 keys (same columns as KEYS / KEYS_M5; a separate table so the M4 and M5 sets keep their counts). Lengths are the measured
-- files' (m6-sound-map.md tables; music from the store records). hit_weight<w> rotates its three takes; bag_hit_chain is read BY LAYER
-- (ids[n] = huss n of the burst), never rotated. special_reveal: the day-7 special's claim stinger (m6-design.md s1.3), id 0 until AU-1
-- picks or makes one (silent until then: no cross-key fall-back, as M5).
Audio.KEYS_M6 = {
	music_lobby = { len = 104, max = 1, vary = "none", prio = 10 },
	music_lane = { len = 135, max = 1, vary = "none", prio = 10 },
	lane_wind = { len = 24, max = 1, vary = "none", prio = 20 },
	hit_weight1 = { len = 0.34, max = 1, vary = "subtle", prio = 94, rolloffOther = { 8, 60 } },
	hit_weight2 = { len = 0.55, max = 1, vary = "subtle", prio = 94, rolloffOther = { 8, 60 } },
	hit_weight3 = { len = 0.90, max = 1, vary = "subtle", prio = 94, rolloffOther = { 8, 60 } },
	hit_weight4 = { len = 1.20, max = 1, vary = "subtle", prio = 94, rolloffOther = { 8, 60 } },
	bag_hit_chain = { len = 0.30, max = 3, vary = "none", prio = 80, rolloffOther = { 8, 40 } },
	special_reveal = { len = 1.0, max = 1, vary = "none", prio = 85 },
}
Audio.TIER_A_M6 = { "hit_weight1", "hit_weight2", "hit_weight3", "hit_weight4", "bag_hit_chain" } -- a hit that loads on first play is late

-- ---------------------------------------------------------------------------------------------- M7 part one (audio-m7w2, requirements/m7-sound-map.md)
-- The giant's moments (Feel rows giantRumble .. giantLeave; the arrival and the yawn also hang on BossMoves' arrive / leave moves), the Boss Hour start
-- (Events.Announce giantHere), the giant win (Fight.State giant), the meter (meterFull), UNDERDOG!, ZONE n READY (Profile.Notice zoneReady) and the two
-- calendar starts. Ids, volume, group and 2D/3D are Skins/<id>/Sounds.lua `m7`; every id is 0 until the render is uploaded (assets-src/audio/m7/upload-list.md),
-- and meanwhile FALLBACK plays an ALREADY-UPLOADED group-owned sound at another speed (PROVISIONAL, so the build has sound now and no new id has to load).
-- rolloff = { min, max } studs for a key heard in space (set per play: it also governs a fall-back, which is another key's file).
Audio.KEYS_M7 = {
	giant_rumble = { len = 1.80, max = 1, vary = "none", prio = 60 },
	giant_climb = { len = 1.33, max = 1, vary = "none", prio = 70, rolloff = { 20, 160 } },
	giant_arrive = { len = 2.00, max = 1, vary = "none", prio = 88, rolloff = { 25, 160 } },
	giant_step = { len = 0.27, max = 2, vary = "wide", prio = 60, rolloff = { 12, 80 } },
	giant_slam = { len = 0.42, max = 1, vary = "subtle", prio = 80, rolloff = { 10, 80 } },
	giant_down = { len = 0.93, max = 1, vary = "none", prio = 88, rolloff = { 20, 120 } },
	giant_keep = { len = 1.30, max = 1, vary = "none", prio = 80 },
	giant_yawn = { len = 1.80, max = 1, vary = "none", prio = 60, rolloff = { 20, 120 } },
	giant_leave = { len = 1.16, max = 1, vary = "none", prio = 60, rolloff = { 20, 120 } },
	giant_here = { len = 2.00, max = 1, vary = "none", prio = 70 },
	giant_win = { len = 1.80, max = 1, vary = "none", prio = 88 },
	meter_full = { len = 1.40, max = 1, vary = "none", prio = 75 },
	underdog = { len = 1.40, max = 1, vary = "none", prio = 75 },
	zone_ready = { len = 0.90, max = 1, vary = "none", prio = 60 },
}
-- Preloaded with tier A, but only while the GIANT flag is on (a late climb or landing would miss its moment).
Audio.TIER_A_M7 = { "giant_climb", "giant_arrive", "giant_step", "giant_slam", "giant_down" }
Audio.M7 = {
	-- key -> { key = an uploaded key, speed, gain }: what plays while the key's own id is 0 (nil = silence). PROVISIONAL: the manager's listening page decides.
	FALLBACK = {
		giant_rumble = { key = "chest_shake", speed = 0.5, gain = 1.2 },
		giant_arrive = { key = "hit_weight4", speed = 0.6, gain = 1.0 },
		giant_step = { key = "brick_thump", speed = 0.55, gain = 1.3 },
		giant_slam = { key = "brick_thump", speed = 0.45, gain = 1.6 },
		giant_down = { key = "bagboss_defeat", speed = 0.8, gain = 1.0 },
		giant_keep = { key = "chest_open", speed = 1.0, gain = 1.0 },
		giant_leave = { key = "titan_leaving", speed = 0.7, gain = 1.0 },
		giant_here = { key = "titan_arrive", speed = 0.85, gain = 1.0 },
		giant_win = { key = "streak_day7", speed = 1.0, gain = 1.0 },
		meter_full = { key = "boost_start", speed = 1.0, gain = 1.0 },
		underdog = { key = "reveal_sting", speed = 1.0, gain = 1.0 },
		zone_ready = { key = "invite_reward", speed = 1.15, gain = 1.0 },
	} :: { [string]: any },
	-- the Titan Hour and Rush Weekend starts reuse the uploaded callouts (no new key: a calendar window is not a new kind of event)
	CALENDAR_REUSE = {
		titanHourStart = { key = "titan_soon", speed = 0.9 },
		rushWeekendStart = { key = "rush_start", speed = 1.0 },
	} :: { [string]: any },
	STAR_STEP = 1.059, -- giant_win: speed x this per star above the first (a win with 2..5 stars is a tone step higher each)
	WIN_DELAY_S = 1.2, -- giant_win waits this after Fight.State win: boss_defeat's sting (0.5 s, 1.0 s long) is not stacked on it
	STEP_GAP_S = 0.2, -- giant_step: never two inside (the feet are 0.5 s apart; a double event is one sound)
	-- the flag each key sits behind (Config.Features); a key off here plays nothing
	FLAGS = {
		giant_rumble = "GIANT", giant_climb = "GIANT", giant_arrive = "GIANT", giant_step = "GIANT", giant_slam = "GIANT", giant_down = "GIANT",
		giant_keep = "GIANT", giant_yawn = "GIANT", giant_leave = "GIANT", giant_win = "GIANT", giant_here = "BOSS_HOURS", meter_full = "HUSS_METER",
		underdog = "UNDERDOG", zone_ready = "ZONE_GOALS", titanHourStart = "CALENDAR", rushWeekendStart = "CALENDAR",
	} :: { [string]: string },
}

-- ---------------------------------------------------------------------------------------------- M7.5 (M75-SND, requirements/m75-sound-map.md)
-- Zone 7 (Dino Studs), Big Stomp, the Stampede, Rumble Rex's fall-apart, Spike Stego's rattle, the red panda and bag 7: 15 new keys, 8 reuses
-- (zone_first, zone_repeat, zone_ready, music_lane, lane_wind, hit_weight1..4, the body-type wind-ups and impacts, hazard_hit, cash_collect are
-- unchanged and need no row here). Ids, volume, group and 2D/3D are Skins/<id>/Sounds.lua `m75`; every id is 0 until its render is uploaded
-- (assets-src/audio/m75/upload-list.md), and meanwhile FALLBACK plays an ALREADY-UPLOADED group-owned sound at another speed, or the generated rule
-- of its family (bed_z7 -> bed_hub, voice_z7 -> voice_z1, thud_bag7 -> the M1 thud set, windup_b / impact_b by body type), or silence. An id of 0 or a
-- missing row is the fall-back, never an error and never a request for a sound that cannot load (BUG-PERM-1). PROVISIONAL: the manager's listening page decides.
-- len = the measured file's length; prio / max / rolloff from the map's table (rolloff = { min, max } studs, set per play: it also governs a fall-back).
Audio.KEYS_M75 = {
	bed_z7 = { len = 30, max = 1, vary = "none", prio = 20 },
	gate7_open = { len = 2.0, max = 1, vary = "none", prio = 85, rolloff = { 25, 160 } },
	stomp_warn = { len = 0.90, max = 1, vary = "none", prio = 70, rolloff = { 12, 100 } },
	stomp_foot = { len = 0.31, max = 2, vary = "subtle", prio = 85, rolloff = { 15, 100 } },
	stampede_start = { len = 1.15, max = 1, vary = "none", prio = 70 },
	stampede_loop = { len = 2.40, max = 1, vary = "none", prio = 40 },
	stampede_scatter = { len = 0.68, max = 1, vary = "none", prio = 80 },
	voice_z7 = { len = 0.40, max = 3, vary = "wide", prio = 70, rolloff = { 10, 80 } },
	element_z7 = { len = 0.15, max = 2, vary = "subtle", prio = 70, rolloff = { 10, 80 } },
	sig_rattle = { len = 0.65, max = 1, vary = "none", prio = 55, rolloff = { 10, 80 } },
	rex_collapse = { len = 1.82, max = 1, vary = "none", prio = 88, rolloff = { 20, 120 } },
	panda_scary = { len = 1.26, max = 1, vary = "none", prio = 50, rolloff = { 10, 60 } },
	panda_dash = { len = 0.31, max = 2, vary = "none", prio = 50, rolloff = { 10, 60 } },
	panda_slap = { len = 0.26, max = 1, vary = "none", prio = 70, rolloff = { 10, 60 } },
	thud_bag7 = { len = 0.31, max = 2, vary = "subtle", prio = 80, rolloffOther = { 8, 60 } }, -- as thud_bag2..6
}
-- Preloaded with tier A, but only while ZONE7 is on: the stomp's warning is a riser that must end at the foot, so it cannot load on its first play.
Audio.TIER_A_M75 = { "stomp_warn", "stomp_foot", "stampede_start", "stampede_scatter", "gate7_open" }
Audio.M75 = {
	-- key -> { key = an uploaded key, speed, gain }: what plays while the key's own id is 0 (nil = the family's generated rule, or silence).
	-- No row: bed_z7 (-> bed_hub), voice_z7 (-> voice_z1), thud_bag7 (-> the M1 thud set), element_z7 and stampede_loop (silent).
	FALLBACK = {
		gate7_open = { key = "chest_shake", speed = 0.5, gain = 1.0 },
		stomp_warn = { key = "windup_heavy", speed = 1.1, gain = 1.0 }, -- a 1 s rise at x1.1 = 0.91 s
		stomp_foot = { key = "brick_thump", speed = 0.5, gain = 1.0 },
		stampede_start = { key = "boost_start", speed = 1.1, gain = 1.0 },
		stampede_scatter = { key = "pop_deflate", speed = 1.0, gain = 1.0 },
		sig_rattle = { key = "chain_rattle", speed = 1.3, gain = 1.0 },
		rex_collapse = { key = "bagboss_defeat", speed = 1.0, gain = 1.0 },
		panda_scary = { key = "pet_chirp", speed = 1.4, gain = 1.0 },
		panda_dash = { key = "windup_swing", speed = 1.3, gain = 1.0 },
		panda_slap = { key = "hit_small", speed = 1.2, gain = 1.0 },
	} :: { [string]: any },
	-- the flag each key sits behind (Config.Features); a key off here plays nothing and its preload is skipped
	FLAGS = {
		bed_z7 = "ZONE7", gate7_open = "ZONE7", stomp_warn = "ZONE7", stomp_foot = "ZONE7", stampede_start = "ZONE7", stampede_loop = "ZONE7",
		stampede_scatter = "ZONE7", voice_z7 = "ZONE7", element_z7 = "ZONE7", sig_rattle = "ZONE7", rex_collapse = "ZONE7",
		panda_scary = "RED_PANDA", panda_dash = "RED_PANDA", panda_slap = "RED_PANDA", thud_bag7 = "BAG7",
	} :: { [string]: string },
	ZONE = 7, -- the zone whose bed is bed_z7 and whose player hears the stomp
	-- Big Stomp: read from Controllers/Hazards.stompSnapshot() (the posed state of each print), never a second pattern timer. A state change is
	-- seen within POLL_S; a snapshot older than STALE_S (the hazard is culled by distance) is ignored; a "down" first seen later than LATE_S
	-- after the slam is not played (a join mid-stomp).
	STOMP = { POLL_S = 0.04, STALE_S = 0.25, LATE_S = 0.12 },
	-- the Stampede (Player attributes Stampede / StampedeLostAt): the loop starts LOOP_DELAY_S after stampede_start, and fades out in LOOP_FADE_S
	STAMPEDE = { LOOP_DELAY_S = 0.9, LOOP_FADE_S = 0.15 },
	-- the creatures
	REX = "z7_t6", -- Rumble Rex: rex_collapse on its defeat
	RATTLE = { z7_t4b = true } :: { [string]: boolean }, -- Spike Stego: sig_rattle on the wind-up of its signature attack
	-- the red panda (Player attribute PandaRun = "<spot>:<time>" on its owner). dashS = Config.Specials.ROWS.sp_scrap.dashS (the server collects then).
	-- The slap is at the server's collect; the dash back follows it. The owner's cash_collect is the existing Base.Collected -> Feel incomeCollect.
	PANDA = {
		ATTRIBUTE = "PandaRun",
		DASH_S_DEFAULT = 0.6,
		BACK_AFTER_SLAP_S = 0.25,
		SCARY_MOVES = { bigScary = true, scary = true } :: { [string]: boolean }, -- BossMoves / Feel names the animator may use for Big Scary
		SCARY_GAP_S = 5, -- never two Big Scary sounds of one panda inside this
	},
	GATE = { Y = 14 }, -- gate7_open is 3D at (lane centre X, Y, the old end wall Z = Zones.M5.LANE_END_Z)
}

return Audio
