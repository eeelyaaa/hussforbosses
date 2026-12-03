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
		perfect_sting = { ids = { 119305121482932, 0 }, volume = 0.4, group = "Gameplay", space = "2D" },
		hit_medium = { ids = { 89071751147163, 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		boss_defeat = { ids = { 84071918054298, 0 }, volume = 0.6, group = "Gameplay", space = "2D" },
		titan_arrive = { ids = { 125794108527184 }, volume = 0.6, group = "Events", space = "2D" },
		rush_start = { ids = { 83182481738431 }, volume = 0.5, group = "Events", space = "2D" },
		pet_equip = { ids = { 136082531750263 }, volume = 0.45, group = "Pets", space = "2D" },
		upgrade_buy = { ids = { 125579696577432 }, volume = 0.45, group = "Gameplay", space = "2D" },
		ui_press = { ids = { 81934109244857 }, volume = 0.3, group = "UI", space = "2D" },
		music = { ids = { 0, 0 }, volume = 0.12, group = "Music", space = "2D" },
		ui_open = { ids = { 85369734431988 }, volume = 0.3, group = "UI", space = "2D" },
		ui_close = { ids = { 125790563049576 }, volume = 0.3, group = "UI", space = "2D" },
		ui_refuse = { ids = { 110414808019913 }, volume = 0.3, group = "UI", space = "2D" },
		ui_toggle = { ids = { 140540135426554 }, volume = 0.3, group = "UI", space = "2D" },
		ui_hover = { ids = { 119648573180024 }, volume = 0.12, group = "UI", space = "2D" },
		hit_small = { ids = { 99826381498558, 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		hit_large = { ids = { 129967830095813, 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		brick_thump = { ids = { 123666326152912, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		brick_snap = { ids = { 113144802462890, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		pop_lift = { ids = { 106268678305677, 0 }, volume = 0.4, group = "Gameplay", space = "2D" },
		pop_deflate = { ids = { 98127888560341 }, volume = 0.4, group = "Gameplay", space = "2D" },
		crate_knock = { ids = { 91424893577015, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		carry_step = { ids = { 123586504068023, 0, 0, 0, 0, 0 }, volume = 0.3, group = "Gameplay", space = "3D" },
		hazard_hit = { ids = { 140097614664275, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
		heart_lost = { ids = { 80741075047686 }, volume = 0.5, group = "Gameplay", space = "2D" },
		heartbeat = { ids = { 136249719598141, 82155616477136 }, volume = 0.3, group = "Gameplay", space = "2D" },
		fight_start = { ids = { 85493863688259 }, volume = 0.5, group = "Gameplay", space = "2D" },
		fight_lost = { ids = { 92441557593681 }, volume = 0.5, group = "Gameplay", space = "2D" },
		enrage_roar = { ids = { 108829831629670, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		cash_tick = { ids = { 110055581044366, 0, 0 }, volume = 0.25, group = "Gameplay", space = "2D" },
		cash_collect = { ids = { 132940986460221 }, volume = 0.5, group = "Gameplay", space = "2D" },
		cash_big = { ids = { 71821988422384 }, volume = 0.5, group = "Gameplay", space = "2D" },
		coin_run = { ids = { 72735259752098 }, volume = 0.5, group = "Gameplay", space = "2D" },
		pet_chirp = { ids = { 135246277662015, 0, 0, 0 }, volume = 0.15, group = "Pets", space = "3D" },
		titan_soon = { ids = { 130271242218797 }, volume = 0.4, group = "Events", space = "2D" },
		titan_leaving = { ids = { 88323822515684 }, volume = 0.4, group = "Events", space = "2D" },
		rush_end = { ids = { 106773007828511 }, volume = 0.4, group = "Events", space = "2D" },
		announce = { ids = { 109369507011133 }, volume = 0.4, group = "Events", space = "2D" },
		-- REL-AUDIO-1 (the manager, 2026-11-30: "i don't like the walking sound of the bosses. let's just remove it."): the boss walk
		-- keys are retired: ids 0, nothing plays them (Controllers/Audio onMove "walk" returns) and nothing preloads them. The uploads
		-- (titan_step 72512124092588, step_b1 90090231629007, step_b2 98158422461394) are marked unused in team/assets.md.
		titan_step = { ids = { 0, 0, 0 }, volume = 0.5, group = "Gameplay", space = "3D" },
		thud_bag2 = { ids = { 99278071812466, 0, 0 }, volume = 0.45, group = "Gameplay", space = "2D" },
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
		windup_b1 = { ids = { 79892769391297, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_b2 = { ids = { 133332164867494, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_b3 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_b4 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_b5 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_b6 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_b7 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b1 = { ids = { 133554568354816, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b2 = { ids = { 133327231075141, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b3 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b4 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b5 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b6 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		impact_b7 = { ids = { 0, 0 }, volume = 0.45, group = "Gameplay", space = "3D" },
		voice_z1 = { ids = { 127872389155410, 0, 0 }, volume = 0.4, group = "Gameplay", space = "3D" },
		voice_z2 = { ids = { 97014618743804, 0, 0 }, volume = 0.4, group = "Gameplay", space = "3D" },
		voice_z3 = { ids = { 129263485800494, 0, 0 }, volume = 0.4, group = "Gameplay", space = "3D" },
		voice_z4 = { ids = { 100035429662391, 0, 0 }, volume = 0.4, group = "Gameplay", space = "3D" },
		voice_z5 = { ids = { 79271676377791, 0, 0 }, volume = 0.4, group = "Gameplay", space = "3D" },
		voice_z6 = { ids = { 135267603971269, 0, 0 }, volume = 0.4, group = "Gameplay", space = "3D" },
		element_z1 = { ids = { 0, 0 }, volume = 0.35, group = "Gameplay", space = "3D" },
		element_z2 = { ids = { 0, 0 }, volume = 0.35, group = "Gameplay", space = "3D" },
		element_z3 = { ids = { 0, 0 }, volume = 0.35, group = "Gameplay", space = "3D" },
		element_z4 = { ids = { 0, 0 }, volume = 0.35, group = "Gameplay", space = "3D" },
		element_z5 = { ids = { 0, 0 }, volume = 0.35, group = "Gameplay", space = "3D" },
		element_z6 = { ids = { 0, 0 }, volume = 0.35, group = "Gameplay", space = "3D" },
		bed_hub = { ids = { 84512244113727 }, volume = 0.1, group = "Ambience", space = "2D" },
		bed_z1 = { ids = { 136562055887312 }, volume = 0.1, group = "Ambience", space = "2D" },
		bed_z2 = { ids = { 134139499394078 }, volume = 0.1, group = "Ambience", space = "2D" },
		bed_z3 = { ids = { 118433130725133 }, volume = 0.1, group = "Ambience", space = "2D" },
		bed_z4 = { ids = { 106093889723311 }, volume = 0.1, group = "Ambience", space = "2D" },
		bed_z5 = { ids = { 101002906632877 }, volume = 0.1, group = "Ambience", space = "2D" },
		bed_z6 = { ids = { 92455796200750 }, volume = 0.1, group = "Ambience", space = "2D" },
	},
	-- M5 sound map (M5-S-1 / M5-S-2; team/requirements/m5-sound-map.md): the 32 keys of the fight-back, rewards, tutorial, zone card, bag boss and
	-- the fun layer, same row shape as `m4` (a separate table so the M4 set stays 83 keys). ids = the take files in take order
	-- (assets-src/audio/m5/final/<key>_<n>.wav -> ids[n]); 0 = not uploaded yet = silent: Controllers/Audio plays nothing, makes nothing, warns of nothing.
	m5 = {
		windup_swing = { ids = { 101440895296554 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_pull = { ids = { 73377547572136 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_heavy = { ids = { 86773201285299 }, volume = 0.45, group = "Gameplay", space = "3D" },
		windup_flap = { ids = { 111488099882235 }, volume = 0.45, group = "Gameplay", space = "3D" },
		chain_rattle = { ids = { 80455625679753, 80878116862205 }, volume = 0.40, group = "Gameplay", space = "3D" },
		counter_sting = { ids = { 98184469612584, 95078309197298 }, volume = 0.55, group = "Gameplay", space = "2D" },
		strike_hit = { ids = { 101771723513091, 107455607694353 }, volume = 0.50, group = "Gameplay", space = "2D" },
		heart_break = { ids = { 79319785708219, 84319692017309 }, volume = 0.45, group = "Gameplay", space = "2D" },
		heart_last = { ids = { 120071010070320 }, volume = 0.50, group = "Gameplay", space = "2D" },
		stagger = { ids = { 98372111094094, 138276293489543 }, volume = 0.45, group = "Gameplay", space = "3D" },
		dodge = { ids = { 110095573307527 }, volume = 0.35, group = "Gameplay", space = "2D" },
		chest_shake = { ids = { 131902062895271 }, volume = 0.35, group = "UI", space = "2D" },
		streak_day7 = { ids = { 125900589131326 }, volume = 0.60, group = "Gameplay", space = "2D" },
		chest_open = { ids = { 77343785252703 }, volume = 0.50, group = "Gameplay", space = "2D" },
		group_claim = { ids = { 77995687584586 }, volume = 0.45, group = "Gameplay", space = "2D" },
		invite_reward = { ids = { 81829352990980 }, volume = 0.45, group = "Gameplay", space = "2D" },
		boost_start = { ids = { 83967498066981 }, volume = 0.40, group = "Gameplay", space = "2D" },
		boost_end = { ids = { 104942899693469 }, volume = 0.30, group = "Gameplay", space = "2D" },
		ui_stamp = { ids = { 107384215150074 }, volume = 0.35, group = "UI", space = "2D" },
		reward_card = { ids = { 94460181946180 }, volume = 0.40, group = "Gameplay", space = "2D" },
		reveal_sting = { ids = { 125394734917664 }, volume = 0.50, group = "Gameplay", space = "2D" },
		rebirth_sting = { ids = { 91251738469053 }, volume = 0.60, group = "Gameplay", space = "2D" },
		tut_step = { ids = { 107158063041972 }, volume = 0.35, group = "UI", space = "2D" },
		tut_done = { ids = { 86138299125037 }, volume = 0.55, group = "Gameplay", space = "2D" },
		zone_first = { ids = { 102868997347663 }, volume = 0.45, group = "Events", space = "2D" },
		zone_repeat = { ids = { 87223302898724 }, volume = 0.30, group = "Events", space = "2D" },
		bagboss_thud = { ids = { 121593076764338, 86020834435517, 99594616171228 }, volume = 0.45, group = "Gameplay", space = "2D" },
		bagboss_defeat = { ids = { 70546438753019 }, volume = 0.60, group = "Gameplay", space = "2D" },
		ui_pop = { ids = { 136350250170348 }, volume = 0.25, group = "UI", space = "2D" },
		ui_tab = { ids = { 131570275344840 }, volume = 0.25, group = "UI", space = "2D" },
		ui_count = { ids = { 131676942664785 }, volume = 0.20, group = "UI", space = "2D" },
		ui_badge = { ids = { 114092587621944 }, volume = 0.20, group = "UI", space = "2D" },
	},
	-- M6 sound map (M6-AU-0 / M6-CT-1; team/requirements/m6-sound-map.md s5): music by area, the soft lane wind, the boss-hit weights and
	-- the bag chain. Same row shape as `m5` (a separate table so the M4 / M5 sets keep their counts). Ids: team/verification/m6-uploads-1.md
	-- (16 effect files, group 432262304, 2026-11-29). The two music ids are FREE CREATOR STORE tracks (APMOfficial, "The Box"),
	-- referenced, never uploaded (blocker 4: "use whatever is free on roblox"); G1 load-tests them in place. hit_weight<w>: three takes,
	-- rotated. bag_hit_chain: ids[n] = huss n of the burst (read by layer, not rotated), layerVolumes[n] its Volume. special_reveal: 0 =
	-- not made yet (silent). Wired by M6-AU-1; Controllers/Audio looks a key up in KEYS, KEYS_M5, then KEYS_M6.
	m6 = {
		music_lobby = { ids = { 9046515443 }, volume = 0.12, group = "Music", space = "2D", store = true }, -- Just A Normal Day Underscore B (APM, The Box)
		music_lane = { ids = { 9046513297 }, volume = 0.13, group = "Music", space = "2D", store = true }, -- In A Pickle Underscore C (APM, The Box)
		lane_wind = { ids = { 86760244798184 }, volume = 0.06, group = "Ambience", space = "2D" },
		hit_weight1 = { ids = { 108043831409515, 120654594959011, 139899600195512 }, volume = 0.40, group = "Gameplay", space = "2D" },
		hit_weight2 = { ids = { 94409629935880, 120658514484149, 118854092675410 }, volume = 0.50, group = "Gameplay", space = "2D" },
		hit_weight3 = { ids = { 96781158821119, 95883602865410, 129846864026202 }, volume = 0.62, group = "Gameplay", space = "2D" },
		hit_weight4 = { ids = { 83127183919271, 117772399810671, 110554468048862 }, volume = 0.78, group = "Gameplay", space = "2D" },
		bag_hit_chain = { ids = { 90410054972884, 108417269428608, 122126008990610 }, volume = 0.48, layerVolumes = { 0.30, 0.38, 0.48 }, group = "Gameplay", space = "2D" },
		special_reveal = { ids = { 0 }, volume = 0.55, group = "Gameplay", space = "2D" },
	},
	-- M7 part one (audio-m7w2; requirements/m7-sound-map.md): the renders are in assets-src/audio/m7/final (upload-list.md); every id is 0 until uploaded, and Config.Audio.M7.FALLBACK plays an uploaded sound meanwhile (PROVISIONAL). Volumes are starting values for the manager's ear.
	m7 = {
		giant_rumble = { ids = { 116686036642954 }, volume = 0.45, group = "Events", space = "2D" },
		giant_climb = { ids = { 98433326058729 }, volume = 0.50, group = "Gameplay", space = "3D" },
		giant_arrive = { ids = { 93374724585668 }, volume = 0.80, group = "Gameplay", space = "3D" },
		giant_step = { ids = { 105257822119617, 93956307396497, 94223489184074, 95633522782166 }, volume = 0.55, group = "Gameplay", space = "3D" },
		giant_slam = { ids = { 132958843287326 }, volume = 0.65, group = "Gameplay", space = "3D" },
		giant_down = { ids = { 87384175540151 }, volume = 0.75, group = "Gameplay", space = "3D" },
		giant_keep = { ids = { 73417315368376 }, volume = 0.50, group = "Gameplay", space = "2D" },
		giant_yawn = { ids = { 98324661928469 }, volume = 0.45, group = "Gameplay", space = "3D" },
		giant_leave = { ids = { 85524868926432 }, volume = 0.50, group = "Gameplay", space = "3D" },
		giant_here = { ids = { 108766059417631 }, volume = 0.55, group = "Events", space = "2D" },
		giant_win = { ids = { 84811287723393 }, volume = 0.60, group = "Gameplay", space = "2D" },
		meter_full = { ids = { 138293386268105 }, volume = 0.50, group = "Events", space = "2D" },
		underdog = { ids = { 78422806158378 }, volume = 0.50, group = "Events", space = "2D" },
		zone_ready = { ids = { 90609803122432 }, volume = 0.40, group = "Events", space = "2D" },
	},
	-- M7.5 (M75-SND; requirements/m75-sound-map.md): zone 7's bed and gate, Big Stomp, the Stampede, the zone 7 voice / element / Spike Stego's rattle, Rumble Rex's fall-apart,
	-- the red panda and bag 7's thud. Every id is 0 until its render is uploaded (assets-src/audio/m75/upload-list.md: paste the id of take n into ids[n]); 0 = not wired, and
	-- Config.Audio.M75.FALLBACK (or the family's generated rule) plays an uploaded sound meanwhile (PROVISIONAL). Volumes are starting values for the manager's ear.
	m75 = {
		bed_z7 = { ids = { 122150646327458 }, volume = 0.1, group = "Ambience", space = "2D" },
		gate7_open = { ids = { 86880223004469 }, volume = 0.7, group = "Gameplay", space = "3D" },
		stomp_warn = { ids = { 73945346250986 }, volume = 0.4, group = "Gameplay", space = "3D" },
		stomp_foot = { ids = { 137228503258599, 116137003697370 }, volume = 0.6, group = "Gameplay", space = "3D" },
		stampede_start = { ids = { 139583911436427 }, volume = 0.45, group = "Gameplay", space = "2D" },
		stampede_loop = { ids = { 118729939963614 }, volume = 0.12, group = "Gameplay", space = "2D" },
		stampede_scatter = { ids = { 102482344408023 }, volume = 0.45, group = "Gameplay", space = "2D" },
		voice_z7 = { ids = { 117698910932960, 97537485624131, 76100821721904 }, volume = 0.4, group = "Gameplay", space = "3D" },
		element_z7 = { ids = { 79163442550383, 100616797425690 }, volume = 0.35, group = "Gameplay", space = "3D" },
		sig_rattle = { ids = { 125725940849744 }, volume = 0.4, group = "Gameplay", space = "3D" },
		rex_collapse = { ids = { 134687035482228 }, volume = 0.7, group = "Gameplay", space = "3D" },
		panda_scary = { ids = { 102466653117389 }, volume = 0.4, group = "Gameplay", space = "3D" },
		panda_dash = { ids = { 108117925356414 }, volume = 0.35, group = "Gameplay", space = "3D" },
		panda_slap = { ids = { 108900844679840 }, volume = 0.45, group = "Gameplay", space = "3D" },
		thud_bag7 = { ids = { 118078196295882, 129831276171615 }, volume = 0.45, group = "Gameplay", space = "2D" },
	},
}
