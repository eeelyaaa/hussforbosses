--!strict
-- brickbrawl / Sounds: asset id per sound slot, and the burst voice's own beat table (F_BEAT_IN_FILE, measured on the uploaded F). Source: sound-direction.md
-- M1-04 (audio-specialist, 2026-11-25): slots from m1-contract F. Every id is 0 until the main session uploads (team/assets.md); 0 = not wired, never a silent default.
-- F_BEAT_IN_FILE is FINAL for M1 (M1-13, 2026-11-25): measured on the UPLOADED F in Studio (studio/checks/Probe.lua, AudioAnalyzer peak per block at
-- PlaybackSpeed 0.1, onset = last sample 20 dB under each loud part's peak): 0.004, 0.237, 0.418. Each is within 20 ms of BEAT + F_LEAD (-6, +14, +7 ms), so B21
-- does not apply and Config.Punch.BEAT is unchanged. Detail: team/verification/m1-13-audio.md. (The local file read 0.007, 0.233, 0.420.)
return {
	-- the burst voice: slot 03 F, f_group1_no_breath.wav, 0.594 s, one Play() per landed burst, PlaybackSpeed never changed
	burstVoice = 127740860120528,
	F_BEAT_IN_FILE = { 0.004, 0.237, 0.418 }, -- seconds into the file at which each of the three loud parts starts (measured on the uploaded asset)
	F_LEAD = 0.010, -- the file's own lead before the first huss (contract F; the local probe reads 0.007)

	-- single husses, strict alternation 02 A then 01 A; 01 A is not levelled (RMS -15.7 against -13.5 dBFS), so it plays x1.25
	singleHuss = { 133382295573645, 87792871818595 }, -- { 02 A a_huss4_full_levelled.wav, 01 A a_huss1.wav }
	singleHuss01Gain = 1.25,

	-- stand-in set (earshot, one bag tier; replaced by the six tier sets later). Three takes, never the same take twice in a row.
	thud = { bag1 = { 100565015513028, 108906304686894, 131000564218509 } },
	swish = 120181524699792, -- soft air swish on a bag Miss (none on a fight Miss)
	sting = 92977560674627, -- Perfect sting (0.40 s)

	-- starting Sound.Volume per use (tuned by the manager's ear; burst group and effects group)
	volumes = { burst = 0.55, thud = 0.5, single = 0.55, sting = 0.4, swish = 0.25 },


	-- M4 sound map (M4-05; team/requirements/m4-sound-map.md): one row per key, in the map's order. ids = the take files in take order
	-- (`<key>_<n>.wav` -> ids[n]); 0 = not uploaded yet = not wired: the Audio controller plays nothing, creates nothing and warns about nothing.
	-- music = { track A, track B } (music_1, music_alt_1). volume = the starting Sound.Volume (tuned by ear); group = the SoundGroup
	-- (HFB_<group>); space = 2D or 3D (rolloff, max voices and variation are Config.Audio). The orchestrator pastes ids from assets.md.
	m4 = {
		perfect_sting = { ids = { 0, 0 }, volume = 0.4, group = "Gameplay", space = "2D" },
		hit_medium = { ids = { 0, 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		boss_defeat = { ids = { 0, 0 }, volume = 0.6, group = "Gameplay", space = "2D" },
		titan_arrive = { ids = { 0 }, volume = 0.6, group = "Events", space = "2D" },
		rush_start = { ids = { 0 }, volume = 0.5, group = "Events", space = "2D" },
		pet_equip = { ids = { 0 }, volume = 0.45, group = "Pets", space = "2D" },
		upgrade_buy = { ids = { 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		ui_press = { ids = { 0 }, volume = 0.3, group = "UI", space = "2D" },
		music = { ids = { 0, 0 }, volume = 0.12, group = "Music", space = "2D" },
		ui_open = { ids = { 0 }, volume = 0.3, group = "UI", space = "2D" },
		ui_close = { ids = { 0 }, volume = 0.3, group = "UI", space = "2D" },
		ui_refuse = { ids = { 0 }, volume = 0.3, group = "UI", space = "2D" },
		ui_toggle = { ids = { 0 }, volume = 0.3, group = "UI", space = "2D" },
		ui_hover = { ids = { 0 }, volume = 0.12, group = "UI", space = "2D" },
		hit_small = { ids = { 0, 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		hit_large = { ids = { 0, 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		brick_thump = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		brick_snap = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		pop_lift = { ids = { 0, 0 }, volume = 0.4, group = "Gameplay", space = "2D" },
		pop_deflate = { ids = { 0 }, volume = 0.4, group = "Gameplay", space = "2D" },
		crate_knock = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		carry_step = { ids = { 0, 0, 0, 0, 0, 0 }, volume = 0.3, group = "Gameplay", space = "3D" },
		hazard_hit = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		heart_lost = { ids = { 0 }, volume = 0.5, group = "Gameplay", space = "2D" },
		heartbeat = { ids = { 0, 0 }, volume = 0.3, group = "Gameplay", space = "2D" },
		fight_start = { ids = { 0 }, volume = 0.5, group = "Gameplay", space = "2D" },
		fight_lost = { ids = { 0 }, volume = 0.5, group = "Gameplay", space = "2D" },
		enrage_roar = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		cash_tick = { ids = { 0, 0, 0 }, volume = 0.25, group = "Gameplay", space = "2D" },
		cash_collect = { ids = { 0 }, volume = 0.5, group = "Gameplay", space = "2D" },
		cash_big = { ids = { 0 }, volume = 0.5, group = "Gameplay", space = "2D" },
		coin_run = { ids = { 0 }, volume = 0.5, group = "Gameplay", space = "2D" },
		pet_chirp = { ids = { 0, 0, 0, 0 }, volume = 0.15, group = "Pets", space = "3D" },
		titan_soon = { ids = { 0 }, volume = 0.4, group = "Events", space = "2D" },
		titan_leaving = { ids = { 0 }, volume = 0.4, group = "Events", space = "2D" },
		rush_end = { ids = { 0 }, volume = 0.4, group = "Events", space = "2D" },
		announce = { ids = { 0 }, volume = 0.4, group = "Events", space = "2D" },
		titan_step = { ids = { 0, 0, 0 }, volume = 0.5, group = "Gameplay", space = "3D" },
		thud_bag2 = { ids = { 0, 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		thud_bag3 = { ids = { 0, 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		thud_bag4 = { ids = { 0, 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		thud_bag5 = { ids = { 0, 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		thud_bag6 = { ids = { 0, 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		step_b1 = { ids = { 0, 0, 0 }, volume = 0.3, group = "Gameplay", space = "3D" },
		step_b2 = { ids = { 0, 0, 0 }, volume = 0.3, group = "Gameplay", space = "3D" },
		step_b3 = { ids = { 0, 0, 0 }, volume = 0.3, group = "Gameplay", space = "3D" },
		step_b4 = { ids = { 0, 0, 0 }, volume = 0.3, group = "Gameplay", space = "3D" },
		step_b5 = { ids = { 0, 0, 0 }, volume = 0.3, group = "Gameplay", space = "3D" },
		step_b6 = { ids = { 0, 0, 0 }, volume = 0.3, group = "Gameplay", space = "3D" },
		step_b7 = { ids = { 0, 0, 0 }, volume = 0.3, group = "Gameplay", space = "3D" },
		windup_b1 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_b2 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_b3 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_b4 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_b5 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_b6 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_b7 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b1 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b2 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b3 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b4 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b5 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b6 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b7 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		voice_z1 = { ids = { 0, 0, 0 }, volume = 0.4, group = "Gameplay", space = "3D" },
		voice_z2 = { ids = { 0, 0, 0 }, volume = 0.4, group = "Gameplay", space = "3D" },
		voice_z3 = { ids = { 0, 0, 0 }, volume = 0.4, group = "Gameplay", space = "3D" },
		voice_z4 = { ids = { 0, 0, 0 }, volume = 0.4, group = "Gameplay", space = "3D" },
		voice_z5 = { ids = { 0, 0, 0 }, volume = 0.4, group = "Gameplay", space = "3D" },
		voice_z6 = { ids = { 0, 0, 0 }, volume = 0.4, group = "Gameplay", space = "3D" },
		element_z1 = { ids = { 0, 0 }, volume = 0.35, group = "Gameplay", space = "3D" },
		element_z2 = { ids = { 0, 0 }, volume = 0.35, group = "Gameplay", space = "3D" },
		element_z3 = { ids = { 0, 0 }, volume = 0.35, group = "Gameplay", space = "3D" },
		element_z4 = { ids = { 0, 0 }, volume = 0.35, group = "Gameplay", space = "3D" },
		element_z5 = { ids = { 0, 0 }, volume = 0.35, group = "Gameplay", space = "3D" },
		element_z6 = { ids = { 0, 0 }, volume = 0.35, group = "Gameplay", space = "3D" },
		bed_hub = { ids = { 0 }, volume = 0.1, group = "Ambience", space = "2D" },
		bed_z1 = { ids = { 0 }, volume = 0.1, group = "Ambience", space = "2D" },
		bed_z2 = { ids = { 0 }, volume = 0.1, group = "Ambience", space = "2D" },
		bed_z3 = { ids = { 0 }, volume = 0.1, group = "Ambience", space = "2D" },
		bed_z4 = { ids = { 0 }, volume = 0.1, group = "Ambience", space = "2D" },
		bed_z5 = { ids = { 0 }, volume = 0.1, group = "Ambience", space = "2D" },
		bed_z6 = { ids = { 0 }, volume = 0.1, group = "Ambience", space = "2D" },
	},
}
