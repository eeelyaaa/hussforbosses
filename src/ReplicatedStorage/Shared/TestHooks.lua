--!strict
-- TestHooks: values tests set as Workspace attributes, read only in Studio
-- (vault/patterns/test-hooks-gated-to-studio-and-listed.md). Every hook is named in HOOKS below AND in
-- team/test-hooks.md; a name not on the list errors. A live server warns once if any is set in the place.
--
-- Attribute name on Workspace: "HFB_" .. hook name, e.g. Workspace.HFB_SaveOff = true.
-- Tests set hooks from the play-mode script and clear them afterwards.
--
-- v1 (M1-01, team/requirements/m1-contract.md section L); M2 hooks added by M2-01 (m2-contract.md G). Three kinds:
--   state  : the SERVER applies the value once and clears the attribute (TestHooks.consume / onSet).
--   client : read by the client, never consumed; the test clears it.
--   config : read by whoever needs it while set; the test clears it.
-- This module is a leaf: it requires nothing of ours (Net and Skin require it).
local RunService = game:GetService("RunService")

local PREFIX = "HFB_"

export type Hook = { kind: "state" | "client" | "config", type: string, doc: string }

-- The list. Add a hook here and in team/test-hooks.md in the same change.
local HOOKS: { [string]: Hook } = {
	-- M0
	ForceSkin = { kind = "config", type = "string", doc = "a skin id under ReplicatedStorage.Skins; read once when Shared/Skin is first required (the skin check uses 'stub'). Set it BEFORE play starts" },
	StartAtReviewLine = { kind = "config", type = "boolean", doc = "Studio only: every spawn starts at the boss review line (the review guard script); the manager's switch, not cleared by tests" },
	SaveOff = { kind = "config", type = "boolean", doc = "no DataStore reads or writes; profiles start fresh and are not saved" },
	AgentGuard = { kind = "config", type = "number", doc = "unix expiry; while in the future a join never loads the REAL Players store (temp profile). Armed by DevSync on every studio/checks/ run and by GateRun; cleared at the end of an agent's run (M5 G2, the manager's profile guard)" },

	-- M1 state hooks (server applies, then clears the attribute)
	SetPower = { kind = "state", type = "number", doc = "the test player's Power becomes this" },
	SetCash = { kind = "state", type = "number", doc = "the test player's cash becomes this" },
	SetStrength = { kind = "state", type = "number", doc = "Punch Strength level (1..30)" },
	SetSpeed = { kind = "state", type = "number", doc = "Punch Speed level (1..10); the server re-sends Punch.Schedule" },
	Wipe = { kind = "state", type = "boolean", doc = "true: the test player's session becomes a fresh profile" },
	GrantBoss = { kind = "state", type = "string", doc = "'<creatureId>[,key=value...]': that boss is put on the player's head as if beaten (Carry.State carrying). M2 keys: to=head|crate|<spot 1..17>, level=<1..20>, bought=spin|pack, buyer=<userId> (default the player), uid=<uid>; M4-F10-1: variant=titan" },

	-- M1 config hooks (read while set; the test clears them)
	PadFastBack = { kind = "config", type = "number", doc = "seconds; replaces Config.Zones.ROAM.ANCHOR_BACK_S (the zone anchor roamer is back for that player after a win; Systems/Roam)" },
	LogForce = { kind = "config", type = "string", doc = "'hit' = the log is on the carrier's path now; 'clear' = it never reaches the carrier" },
	ClockOffset = { kind = "config", type = "number", doc = "seconds added to the server's hazard and pad clock (income, pad timers)" },

	-- M1 client hooks (read by the client, never consumed)
	AutoTap = { kind = "client", type = "string", doc = "RETIRING (M3: replaced by AutoRelease; M3-07 removes it once no check sets it). 'perfect' | 'good' | 'miss' | 'mix' | 'busy' | 'early' | 'lag' | 'untimed' | 'mash' (M2: untimed = one tap 0.3 s after landing, outside Good; mash = a tap every 0.1 s): the real client path taps at landing + 0 (Perfect), + 70 ms (Good), not at all (Miss); busy = Good tap then a tap 100 ms into the burst (ignored); early = a tap 0.5 s before landing (ignored) then Good; lag = Good tap then one frame held 0.45 s (beats 2 and 3 fire together); with AutoTap set, standing in a boss ring with no fight presses Huss once a second (starts the fight)" },
	AutoMix = { kind = "client", type = "string", doc = "'perfect,good,miss' percentages for AutoTap = 'mix', e.g. '45,45,10'; for AutoRelease = 'mix' (M3): 'perfect,near,far,tap', e.g. '30,40,20,10'" },
	ForceInput = { kind = "client", type = "string", doc = "'touch' | 'gamepad' | 'keyboard': Input.kind() returns this" },
	FrameCap = { kind = "client", type = "number", doc = "60, 30 or 15: a busy-wait in Heartbeat holds each frame to at least 1/cap s (RenderStepped runs too rarely in a Studio play client)" },
	AutoInteract = { kind = "client", type = "boolean", doc = "true: the client presses interact (E) through Input.fire every 0.6 s (Grab and Place prompts, M1-14)" },
	ReportBeats = { kind = "client", type = "boolean", doc = "true: after each burst the client sends Profile.TestReport 'beats' with BurstClock.log" },

	-- Fight camera tuning (scripter-fightcam, 2026-11-30): read live by Controllers/Fight, a change re-frames at once
	FightCamDist = { kind = "client", type = "number", doc = "multiplier on the fight camera's distance, on top of Config.FightCamera.DIST_MULT (1 = the configured look; 1.2 = 20% further out); read live while a fight runs" },
	FightLook = { kind = "config", type = "string", doc = "'<creatureId>[,titan]' (e.g. 'z1_t1', 'z2_t6', 'z3_t3,titan'): studio/checks/FightLook.lua's play script starts a fight against that boss about 10 s after spawn and keeps one running (HFB_AutoRelease redline counters every attack, Power 1/20 of the boss's, clock 120 s) so the fight camera can be looked at; set by FightLook.lua, cleared by FightLookEnd.lua" },
	FightCamAz = { kind = "client", type = "number", doc = "degrees added to Config.FightCamera.AZ_DEG: swing the fight camera round from the side toward the line behind the player (more = more of the boss's front); read live while a fight runs" },

	-- M2 (M2-01, m2-contract.md section G). Honoured by the task named in team/test-hooks.md.
	-- M2 state hooks
	SetBoughtCash = { kind = "state", type = "number", doc = "boughtCash becomes this (cash is raised to it if lower)" },
	SetRebirths = { kind = "state", type = "number", doc = "rebirth count (0..10); multipliers and spot count follow" },
	SetZonesBeaten = { kind = "state", type = "string", doc = "'1,2,3' (or '' for none): the saved zonesBeaten list" },
	SetTickets = { kind = "state", type = "number", doc = "spinTickets becomes this" },
	LeaveAt = { kind = "state", type = "number", doc = "seconds: the saved leftAt becomes now - n and the join's offline computation runs again (Offline.Summary if >= 60 s)" },
	ForceSave = { kind = "state", type = "boolean", doc = "true: save the test player's profile now; result in TestHooks.reports.save" },
	Leave = { kind = "state", type = "boolean", doc = "true: run the leave path for the test player (carried boss returned, leftAt, final save, lock released); the player stays in the server without a profile until Rejoin" },
	Rejoin = { kind = "state", type = "boolean", doc = "true: load the test player's profile again as a join (lock, migrations, offline)" },
	Shutdown = { kind = "state", type = "boolean", doc = "true: run the BindToClose save-all path without closing; result in TestHooks.reports.shutdown" },
	FakeReceipt = { kind = "state", type = "string", doc = "'<shopKey>[,purchaseId]': a product key calls the one ProcessReceipt handler with a fake receipt (same id twice = granted once); a pass key acts as PromptGamePassPurchaseFinished(true); result in TestHooks.reports.receipt" },

	-- M2 config hooks
	PassOwned = { kind = "config", type = "string", doc = "'<passKey>=on|off[,...]': replaces Roblox's answer for those passes (others ask Roblox, or false at id 0)" },
	PolicyRandom = { kind = "config", type = "string", doc = "ArePaidRandomItemsRestricted: 'on' = restricted, 'off' = not, 'fail' = the call fails (= restricted); '<userId>:on' targets one player, comma-separated" },
	SpinSeed = { kind = "config", type = "number", doc = "seed for the spin's Random (the 100,000-roll test only)" },

	-- M2 client hooks
	AutoPlayer = { kind = "client", type = "string", doc = "'perfect' | 'good' | 'mix' | 'untimed': the TestClient plays the first session by itself at that grade (bag until the nearest beatable boss, fight, carry home, place, collect, upgrade, buy Strength, repeat into zone 2). M3 (M3-04): also 'near' | 'far' | 'tap'; 'good' = 'near' and 'untimed' = 'tap' until M3-07 renames the callers" },

	-- M3 (M3-02, m3-contract.md section H). Honoured by M3-04 (Controllers/TestClient) unless named otherwise.
	AutoRelease = { kind = "client", type = "string", doc = "replaces AutoTap for the release huss: 'perfect' | 'near' | 'far' | 'tap' | 'over' | 'mash' | 'mix' | 'early' | 'double'. The real client path (Input.fire press/release) holds to the middle of the client's perfect zone (perfect), the middle of one near band (near), 0.05 s past the near band (far), 0.05 s (tap), never releases (over: the server's expiry), press+release every 0.1 s (mash), by AutoMix percentages (mix), presses 0.1 s into its own burst (early: refused 'busy' or ignored by the client), or presses twice without a release (double: the second refused 'holding'); M5 G1: 'redline' (in a wind-up, lets go on the first frame at or after strikeAt - AutoMix ms, default 0; presses first when idle) and 'react' (lets go or taps AutoMix ms, default 300, after the wind-up frame), 'perfect' outside a wind-up; with AutoRelease set, standing in a boss ring with no fight presses Huss once a second (starts the fight)" },
	SendLag = { kind = "client", type = "string", doc = "'pressMs,releaseMs': the client waits this long before sending Punch.Press / Punch.Release (simulated latency and jitter between the two; heldS is still the real hold)" },
	-- M3-F4-1 (Controllers/BossFx): auras and attack effects
	FxShow = { kind = "client", type = "string", doc = "'<creatureId>:<what>' on the nearest tracked boss of that creature: what = aura (forces the standing aura for 12 s), windup, impact, lastHeart, enrage, defeat, fightWindup, fightCounter, fightHit, fightUnwind (M5-F-4); M4-F10-3: titanArrive (makes that boss a Titan, sets its Variant, plays the arrival), titanAura (Titan + forced aura 12 s), titanDefeat. BossFx clears it after use; walk/turn/pad1..4/notice/cheer are left for BossMoves" },
	FxQuality = { kind = "client", type = "number", doc = "0..3 pins BossFx's quality level and stops its frame-time governor (clear to release): 3 desktop, 2 mid, 1 phone, 0 off" },
	FxTexture = { kind = "client", type = "string", doc = "'empty' = particle emitters get Texture '' (the empty-texture test), 'square' (or unset) = Skin Effects.square" },
	FxReport = { kind = "client", type = "string", doc = "WRITTEN by BossFx each second in Studio: 'level=..;full=..;lite=..;emitters=..;particles=..;parts=..;tracked=..;frameMs=..'. Read by studio/checks/BossFx.lua; clearAll clears it" },
	-- M3-F2-1 / F3-1 (Controllers/BossMoves)
	MovesReport = { kind = "client", type = "string", doc = "WRITTEN by Controllers/BossMoves each second in Studio while anything animates: 'animated=..;walkers=..;padExtras=..;quality=..;updates=..'. Read by studio/checks/MovesM3.lua; clearAll clears it. BossMoves also honours FxShow (what = walk, turn, pad1..pad4, notice, cheer) and FxQuality (0 counts as 1)" },
	-- M3-F9-5 (Controllers/Pets)
	PetForce = { kind = "client", type = "string", doc = "comma list of Ids.PETS (e.g. 'pet_zoom' or all seven): the LOCAL player shows exactly these, the first 3 follow and the rest stand beside the plot bag, whatever the server says (pure visuals; the on-screen look hook). Clear to go back to the server's list" },
	-- M3-F1-1+F5-1 (Systems/Roam)
	ForceRoam = { kind = "state", type = "string", doc = "'<roamerId>=<creatureId>' (e.g. 'z1_roam1=z3_t2'): that rolling roamer re-rolls into this creature now, at a new spawn point, for every player" },
	RoamLife = { kind = "config", type = "number", doc = "seconds (1..3600); replaces Config.Zones.ROAM.LIFE_S for lives that start after it is set" },
	-- M4-F10-1 (Systems/Events)
	EventStart = { kind = "state", type = "string", doc = "'titan[,zone=Z][,creature=zZ_tT][,now=1]': titanSoon now and the Titan SOON_S later (now=1: at once, no wait); zone defaults to the highest present zonesBeaten, creature to a TIER_ODDS roll; refused while one is coming or up. 'rush[,zone=Z]': a Rare Rush now (an older rush ends first); zone defaults to a random present zonesBeaten zone, else 1" },
	EventStop = { kind = "state", type = "string", doc = "'titan' | 'rush' | 'all': ends it now. titan: a coming one is cancelled; an up one closes and Roam takes it away at once (a running fight still finishes and pays); rush: rushEnd now" },
	EventTimes = { kind = "config", type = "string", doc = "'key=seconds,...' replaces Config.Events timers while set: titanRoll, titanChance (0..1), titanGap, titanSure, titanLife, titanSoon, titanLeaving, rushEvery, rushJitter, rushLife, moreBatch, rushFirst (W5-FIX-A: the first rush after the first arrival; setting rushEvery or rushJitter without it keeps the old first rule, EVERY +/- JITTER). titanLife is read when a Titan spawns; the rest every 0.25 s" },
	-- M3 Feel layer (Controllers/Feel, animator-vfx; requirements/m3-feel.md)
	FeelShow = { kind = "client", type = "string", doc = "an event of Config.Feel.EVENTS (hussThree, hussNear, hussTap, hussOver, bagHit, bagHitBig, bossHit, bossHitPerfect, bossWindup, playerHit, lastHeart, hazardHit, bossDefeated, carryPickup, bossPlaced, incomeCollect, upgradeBought, petEquipped, zoneEntered, refusal, eventAnnounce) or damage | damageCrit | heartBreak | heartbeat | heartbeatOff: Feel plays it once on the fight boss or the nearest boss (else 12 studs ahead of the camera) and clears the attribute" },
	-- M4-F10-2 (Ui/EventBanner)
	EventShow = { kind = "client", type = "string", doc = "'<announceKey>[:<zone>[:<creatureId>[:<seconds>]]]' shows that announcement (titanHere and rushStart also set the local state); 'titan:<zone>:<creatureId>:<seconds>' or 'rush:<zone>:<seconds>' set the state only (the late-join banner); 'clear' ends both. Read once and cleared by Ui/EventBanner; display only" },
	AudioDry = { kind = "client", type = "boolean", doc = "true: Controllers/Audio plays nothing for real: every key request runs its normal voice, group-cap, variation and ducking logic and counts (Audio.counts / dropped / log), but no Sound:Play() is called (M4-05; the check reads the counts because nothing can be heard)" },
	AudioShow = { kind = "client", type = "string", doc = "an M4 sound key (e.g. 'hit_small', 'boss_defeat', 'ui_open'; a bed follows the zone: use ZoneLightForce): Audio plays it once, 2D, and clears the attribute; a key with no wired id plays nothing (M4-05)" },
	FeelOptions = { kind = "client", type = "string", doc = "'shake=on|off,reduced=on|off' (either part alone is fine): Feel.setOptions while set; the test clears it (clearing does not reset the options)" },
	-- 2026-12-01 boss outline experiment (Controllers/BossVisuals)
	BossOutline = { kind = "client", type = "boolean", doc = "true/false: overrides Config.Perf.BOSS_OUTLINE live (the black Highlight outline on the bosses that matter most on screen, at most Config.Perf.OUTLINE_BUDGET); read by BossVisuals every pick (4 a second), so flip it during play for a side-by-side look; the test clears it" },
	-- M3-21 (Controllers/ZoneLighting)
	ZoneLightForce = { kind = "client", type = "number", doc = "0..6: ZoneLighting eases to that zone's lighting row (0 = hub = the base) whatever the avatar's position; clear it to follow the position again" },
	ZoneLightPhone = { kind = "client", type = "boolean", doc = "true applies the phone fallback (DepthOfField off, Bloom and SunRays per Skin.Lighting.phone), false restores what was there; the test clears it" },

	-- M5 (M5-C-1, m5-contract.md section 5). Honoured by the task named in team/test-hooks.md.
	FightAttack = { kind = "config", type = "boolean", doc = "false: the M3/M4 fight rules (no attacks, no Fight.Attack; the stall heart 'stall' and the one-huss heart 'one' from Hard up), for the old checks (CheckLib.begin sets it unless args.fightAttack). Unset or true = the M5 fight-back (Systems/Fight, M5-F-1)" },
	FightWindup = { kind = "config", type = "number", doc = "seconds (0.2..5): every wind-up lasts this long instead of Config.Fight.ATTACK.WINDUP_S x the rebirth factor (Systems/Fight, M5-F-1; the on-screen look uses 2.0)" },
	DailyDay = { kind = "config", type = "number", doc = "a UTC day number: Systems/Rewards treats it as today (floor(os.time()/86400) otherwise), for the 7-day track, the pause and the invite day cap (M5-R-1)" },
	DailyReset = { kind = "state", type = "boolean", doc = "true: the test player's daily track goes back to day 1, never claimed (daily = defaults), with the Rewards claim; works on an in-memory profile too (M5-R-1)" },
	GroupMember = { kind = "config", type = "boolean", doc = "replaces player:IsInGroupAsync at a GroupClaim (Studio only: the real call answers for the Studio account); true = member, false = not yet (M5-R-1)" },
	ReferredBy = { kind = "config", type = "number", doc = "a user id: the join reads it as GetJoinData().ReferredByPlayerId (Studio join data is empty); read on a first ever join only, so set it with TutorialReset (M5-R-1)" },
	TutorialStep = { kind = "state", type = "number", doc = "1..14: the test player's tutorial jumps to that step (tutorialDone false); 0 = not started. Saved only if saving is on (use with SaveOff on the manager's profile) (M5-T-1)" },
	TutorialReset = { kind = "state", type = "boolean", doc = "true: the test player's session becomes a FRESH IN-MEMORY profile that is never saved (tutorial at step 1, every flag clear) and the join path runs again; the saved record is never read or written by it, so the manager's progress is safe (TEAM CALL M5-PL-9). Leaving play ends it (M5-T-1 with Data/Session)" },
	ZoneCardShow = { kind = "client", type = "string", doc = "'<zone>[:first|repeat][:rush][:titan]': Ui/ZoneCard shows that zone's card (first, default) or banner from Config as if Zones.Entered came; read once and cleared; display only (M5-ZC-1)" },
	-- M5 W5-FIX-A (requirements/m5-fight-rules-2.md; Systems/Fight, Systems/Punch)
	FightTimeS = { kind = "config", type = "number", doc = "seconds (3..120): the fight clock's limit instead of Config.Fight.TIME.LIMIT_S, read at each fight start (Systems/Fight; the tutorial fight still has none)" },
	PingOverride = { kind = "config", type = "number", doc = "seconds (0..1): Systems/Punch uses this as the player's measured ping for the SF1 lag allowance instead of the max of GetNetworkPing over 5 s (Studio's SendLag is invisible to GetNetworkPing)" },
	NewcomerFights = { kind = "config", type = "number", doc = "0..3: replaces the saved count of newcomer-ramp fights already started (flags NewcomerFight1..3) at a fight start; 3 = no ramp (FightBack sets it), 0 = the first fight's +0.40 s. Nothing is written while it is set" },
	FunShow = { kind = "client", type = "string", doc = "open|press|gain|spend|bump|bar|numbers|max|badge|attention|burst|rebirth|reveal|celebrate|toast|reduced|upgrade|equip|grant|chip|ring|shop|revealspin: Ui/FunShow plays that one moment of the fun layer and leaves its last frame up for 3 s; display only, no remote (M5-U-1)" },

	-- M6-CT-1 (requirements/m6-contract.md section 5): declared by the contract, honoured by the W1 task named in team/test-hooks.md
	MusicArea = { kind = "client", type = "string", doc = "'hub' | 'lane': ReplicatedFirst/Music.client.lua and Controllers/Audio play that area's music and beds (Config.Audio.AREA) whatever the avatar's zone; clear it to follow the zone again (M6-AU-1)" },
	HitWeight = { kind = "client", type = "number", doc = "1..4: every boss hit on the player (and bossImpact) uses this weight in Shared/Weights.hit instead of the size/rarity/Titan rule, for feel (Controllers/Feel) and sound (Controllers/Audio); the test clears it (M6-FE-1, M6-AU-1)" },
	BagChain = { kind = "client", type = "number", doc = "an int >= 0: the bag chain value Controllers/Feel and Controllers/Audio use for every bag beat while set (Shared/Weights.forcedChain), so a check can read chain 1 and chain 6 without timing bursts; the test clears it (M6-FE-1, M6-AU-1)" },
	Day7Show = { kind = "client", type = "string", doc = "'card' | 'claim': Ui/Rewards opens with the day-7 card as the special (Ids.SPECIAL: name, SPECIAL chip, portrait or the drawn-model fallback); 'claim' also plays the special's reveal on the card. Display only, no remote, nothing granted; read once and cleared (M6-UI-1 draws, M6-D7-1 supplies the card)" },
	-- M6-SAVE-FIX (team/verification/m6-save-fix.md; Data/Store)
	SlowSave = { kind = "config", type = "number", doc = "seconds (0..20): every DataStore write (UpdateAsync, the stand-in memory store too; loads are writes) waits this long before its first try, so a check can hold a leave's final write while a joiner arrives (audit A1). Use only on the stand-in store with AgentGuard armed; the test clears it" },
	-- M6 release art (studio/photo/, team/verification/m6-photo-mode.md): the Studio-only photo helper
	Photo = { kind = "config", type = "string", doc = "base | punch | fight | icon | carry | flythrough | bosses | bagpower | shot (the camera rig: HFB_PhotoShot names the shot): the photo helper (studio/BuildPhotoMode.lua installs it) sets that release-art shot up on the server (HFB_SaveOff must be true) and frames it on the client; changed or cleared in play it switches shots" },
	PhotoVariant = { kind = "config", type = "number", doc = "1 | 2 | 3: the photo helper's camera variant at the start of a shot (keys 1 / 2 / 3 switch it in play)" },
	PhotoSeconds = { kind = "config", type = "number", doc = "4..40: the flythrough shot's length in seconds (default 12; 8, 12 and 16 are tuned)" },
	PhotoTilt = { kind = "config", type = "number", doc = "0..2: how much the photo helper's flythrough tilts (default 1): the bank (roll, 3 to 7 degrees at 1, never over 8) and the downward pitch of the look; 0 = a level camera, 2 = double. Variant 3 is not tilted" },
	PhotoBeat = { kind = "config", type = "number", doc = "0.3..3: seconds each creature is on screen in the bosses shot (default 0.93, two beats of the music at 129.2 bpm)" },
	PhotoHud = { kind = "config", type = "boolean", doc = "true: the photo helper keeps the power and cash counters, the Huss button with its hold bar and the fight overlay on screen in any shot (the tiles, tutorial, toasts, screens and CoreGui stay off)" },
	PhotoShot = { kind = "config", type = "string", doc = "a name from studio/photo/Shots.lua (lane_low, lane_zone1..7, bag_push, boss_orbit, boss_push, boss_spin, carry_follow, base_rise, titan_reveal): the camera-rig shot HFB_Photo = 'shot' plays" },
	PhotoTimeScale = { kind = "config", type = "number", doc = "0.02..4: the camera rig plays the shot at this speed (0.25 = quarter speed for slow capture; default 1). Set before Play" },
	PhotoRot90 = { kind = "config", type = "boolean", doc = "true: the rig rolls the camera 90 degrees clockwise and sets the field of view for a 9:16 picture from a landscape viewport (turn the video 90 degrees clockwise afterwards)" },
	PhotoFrame = { kind = "config", type = "number", doc = "an integer >= 0: frame-step mode. The rig sets the camera to exactly time frame / PhotoFps and holds it; the player attribute HFB_PhotoFrameShown echoes the frame once it is on screen" },
	PhotoFps = { kind = "config", type = "number", doc = "1..240: frames per second for PhotoFrame (default 60)" },
	PhotoBossId = { kind = "config", type = "string", doc = "a boss id such as z3_t6 (default z1_t3): the creature the boss_orbit and boss_push shots film, stood on its lane" },

	-- PTR (requirements/playtime-rewards.md, scripter-playtime 2026-12-01). Flag_<NAME> is a FAMILY (FLAG_HOOK below), one per
	-- Config.Features flag, so it is not listed name by name here.
	PlaytimeSeconds = { kind = "state", type = "number", doc = "0..86400: every real player's playtime seconds TODAY become this (in memory and the profile; gifts at or under it unlock, a State follows) (Systems/PlaytimeRewards)" },
	-- Leaderboards (scripter-leaderboards 2026-12-01; team/verification/leaderboards.md)
	LbWeek = { kind = "config", type = "number", doc = "a week id (floor((unix - 345600) / 604800); this week + 1 = next week): Systems/Leaderboards uses it as the current UTC week (stores, endsAt, the rollover at the next tick while players are in); the test clears it" },
	LbFake = { kind = "config", type = "number", doc = "1..10: every board's top list becomes that many fake rows (userId -1001.., names Tester1.., big power and cash values) at the next refresh; nothing is written. The display's look hook; set HFB_LbRefresh after it, clear both after" },
	LbRefresh = { kind = "state", type = "boolean", doc = "true: Systems/Leaderboards fetches the three top lists now and sends State to every tracked player (instead of waiting up to 120 s)" },
	-- M7 part one (requirements/m7-contract.md section 8; scripter A W1 owns this block, scripter B's two are its contract rows)
	CalendarOffset = { kind = "config", type = "number", doc = "seconds added to the server's calendar clock (os.time(): Boss Hours, Titan Hours, Rush Weekend; Systems/Giant.calNow); Events.State follows (times sent on the real clock), so clients agree. Not the ClockOffset of pads and hazards" },
	GiantForce = { kind = "state", type = "string", doc = "'start[,s=<seconds left>]': a Boss Hour now (ignores the calendar; GIANT and BOSS_HOURS must be on; default s = LIVE_S 600; its hour index is the calendar's inside the event, else the unix hour); 'soon': the 60 s warning now and that forced hour 60 s later; 'stop': the giant leaves now (running fights finish and count) and this hour is not shown again (Systems/Giant)" },
	SetGiant = { kind = "state", type = "string", doc = "'wins=<n>,window=<hour>' | 'window=none': every real player's events.giant becomes { window, wins } ('none' removes the entry), one claimed write; the attributes follow (Systems/Giant)" },
	SetSpecial = { kind = "state", type = "string", doc = "'<specialId>,stars=<0..4>,got=1|0': every real player's specials entry for that id (an Ids.SAVE_SPECIALS id): got=1 sets { got (kept, or now), stars }, got=0 removes it (Schema.track adds it back while one is on the plot or in the crate) (Systems/Giant)" },
	MeterSet = { kind = "state", type = "string", doc = "'count=<n>' | 'full' | 'rest' | 'reset': the server Huss Meter (Systems/Meter, scripter B; flag HUSS_METER)" },
	MeterTarget = { kind = "config", type = "number", doc = "replaces the meter's target for fills that start while it is set (Systems/Meter, scripter B)" },
	-- the animator-vfx's line (verification/m7-giant-feel.md), added by scripter A
	GiantShow = { kind = "client", type = "string", doc = "'arrive' | 'slam' | 'down' | 'keep' | 'getUp' | 'leave' | 'rumble' | 'stars' | 'walk' | 'idle' | 'standIn' | 'standInOff': Controllers/Giant plays that moment on the drawn giant, else on a stand-in rig made 40 studs ahead of the camera (needs the GIANT flag); cleared after use (M7 W1 animator)" },
	-- M7 W2 (requirements/m7-contract.md section 8; scripter D owns this block in W2 and adds each owner's row from the contract)
	ZoneReadyReset = { kind = "state", type = "boolean", doc = "true: clears the test player's ZoneReady<n> flags (Systems/ZoneGoals, scripter C)" },
	UnderdogGap = { kind = "config", type = "number", doc = "seconds; replaces both UNDERDOG banner gaps, per player and per server (0 for checks) (Systems/Underdog, scripter C)" },
	OfferForce = { kind = "config", type = "string", doc = "'fightLost' | 'offlineCapped': that pet tile ignores the time caps (never the owned, price or first-session rules); 'none' (Systems/Offers, scripter C)" },
	OfferReset = { kind = "state", type = "boolean", doc = "true: clears the test player's offers and this session's tile counters (Systems/Offers, scripter C)" },
	Day7Week = { kind = "config", type = "number", doc = "0..999999: daily.weeks as the day-7 rotation reads it (this week's special, next week's; Systems/Rewards.day7Weeks, flag DAY7_ROTATION); a change re-sends Rewards.State and drops the quote (scripter D)" },
	CarryLimit = { kind = "config", type = "number", doc = "1..3: replaces the carry-stack limit for every player (Systems/Carry, flag CARRY_STACK, scripter E)" },
	-- M7.5 W1 (requirements/m7.5-contract.md section 7; scripter A, M75-ZONES, the W1 owner of this file, lands the owners' rows)
	StompForce = { kind = "config", type = "string", doc = "'hit' = every character in hazard 7's band (the stomp) is hit now; 'clear' = the stomp never hits; unset = its timing. Hazard 7 only (LogForce still covers all) (Systems/Hazards, M75-HZ scripter B; flag ZONE7)" },
	-- M7.5 W2 (requirements/m7.5-contract.md section 7; scripter C, M75-PANDA, the W2 owner of this file)
	PandaEvery = { kind = "config", type = "number", doc = "seconds (1..3600): replaces Config.Specials.ROWS.sp_scrap.collectEveryS (45) for the red panda's runner; read at each tick, so a timer already running moves to the new interval (checks use 2) (Systems/RedPanda, M75-PANDA scripter C; flag RED_PANDA)" },
}

-- PTR-0 (W0-FLAGS): the feature-flag family. HFB_Flag_<NAME> = "on" | "off" forces Config.Features.FLAGS[NAME] either way in
-- Studio (Config.Features.on / publish). Any other value counts as unset. A name outside the pattern errors like an unlisted hook.
local FLAG_PREFIX = "Flag_"
local FLAG_HOOK: Hook = { kind = "config", type = "string", doc = "'on' | 'off': forces the feature flag <NAME> (Config.Features) in Studio; the test clears it" }

local TestHooks = {}
-- LOAD-1 (gui-loading): the join loading screen (ReplicatedFirst/Loading.client.lua)
HOOKS.LoadingForce = { kind = "client", type = "string", doc = "'ready' = the loading screen treats the join as ready at once (no handshake signal needed); 'hold' = it never becomes ready, so the hard timeout is what ends it; unset = the real signal (Players.LocalPlayer HFB_ClientReady). Read at the start and live while the screen shows" }
HOOKS.LoadingDelay = { kind = "client", type = "number", doc = "seconds: the loading screen stays up at least this long (to look at it on a device size); the client-ready signal and the HUD are still required after it" }
-- ADMIN-GIFT (scripter-gift, 2026-12-02): Studio only, like every hook; Systems/AdminGift also checks RunService:IsStudio() itself (a seam the check turns off)
HOOKS.AdminAs = { kind = "config", type = "string", doc = "'creator' | 'other': replaces the Config.Admin.CREATORS answer for EVERY player in Systems/AdminGift (act as the creator, or as anyone else); any other value = unset. Read on each Gift call and at the access send; a change re-sends GiftAccess. Nil on Live" }
HOOKS.LoadingTimeout = { kind = "client", type = "number", doc = "seconds: replaces Config.Loading.TIMEOUT_S (the hard limit after which the screen fades anyway with a warning), to test the timeout without waiting 25 s" }

TestHooks.HOOKS = HOOKS
TestHooks.PREFIX = PREFIX

-- Server-side store of what tests and the client reported (Profile.TestReport) and of dropped calls
-- (Net's rate limiter counts into _dropped["Family.Name"]). Studio only in practice.
TestHooks.reports = { _dropped = {} :: { [string]: number } } :: { [string]: any }

TestHooks.FLAG_PREFIX = FLAG_PREFIX

local function check(name: string): Hook
	local h = HOOKS[name]
	if not h and type(name) == "string" and #name <= 48 and string.match(name, "^Flag_[A-Z][A-Z0-9_]*$") then
		h = FLAG_HOOK
	end
	assert(h, "TestHooks: unknown hook " .. tostring(name) .. " (add it to HOOKS and team/test-hooks.md)")
	return h :: Hook
end

-- The HFB_Flag_* attributes set on Workspace now (names without the HFB_ prefix).
local function flagHooksSet(): { string }
	local t = {}
	for attr in pairs(workspace:GetAttributes()) do
		if string.sub(attr, 1, #PREFIX + #FLAG_PREFIX) == PREFIX .. FLAG_PREFIX then
			table.insert(t, string.sub(attr, #PREFIX + 1))
		end
	end
	return t
end

-- The hook's value, or nil (always nil outside Studio).
function TestHooks.get(name: string): any
	check(name)
	if not RunService:IsStudio() then
		return nil
	end
	return workspace:GetAttribute(PREFIX .. name)
end

-- Server, state hooks: the value once, and the attribute cleared. nil when unset or outside Studio.
function TestHooks.consume(name: string): any
	local h = check(name)
	assert(h.kind == "state", "TestHooks.consume: " .. name .. " is not a state hook")
	assert(RunService:IsServer(), "TestHooks.consume is server only")
	if not RunService:IsStudio() then
		return nil
	end
	local v = workspace:GetAttribute(PREFIX .. name)
	if v ~= nil then
		workspace:SetAttribute(PREFIX .. name, nil)
	end
	return v
end

-- Calls fn(value) whenever the hook is set (and once now if it is already set). For state hooks the
-- attribute is consumed (cleared) before fn runs. Studio only: returns nil outside Studio.
function TestHooks.onSet(name: string, fn: (any) -> ()): RBXScriptConnection?
	local h = check(name)
	if not RunService:IsStudio() then
		return nil
	end
	local busy = false
	local function fire()
		if busy then
			return
		end
		local v = workspace:GetAttribute(PREFIX .. name)
		if v == nil then
			return
		end
		busy = true
		if h.kind == "state" then
			workspace:SetAttribute(PREFIX .. name, nil)
		end
		busy = false
		fn(v)
	end
	local conn = workspace:GetAttributeChangedSignal(PREFIX .. name):Connect(fire)
	task.defer(fire)
	return conn
end

-- Server, called once by Main.server.lua after Net.serverInit(): listens to Profile.TestReport
-- (Studio only; max 1 KB; stored in TestHooks.reports[name] and warned). Net is passed in so this module
-- stays a leaf (no require cycle).
function TestHooks.listenReports(Net: any)
	if not RunService:IsStudio() then
		return
	end
	Net.onServerEvent("Profile", "TestReport", function(player: Player, p: any)
		if typeof(p.name) ~= "string" or typeof(p.json) ~= "string" then
			return
		end
		if #p.name > 40 or #p.json > 1024 or p.name == "_dropped" then
			return
		end
		TestHooks.reports[p.name] = { userId = player.UserId, json = p.json, at = workspace:GetServerTimeNow() }
		warn(("[HFB] TestReport %s from %d: %s"):format(p.name, player.UserId, p.json))
	end)
end

-- Called once by Main.server.lua. On a live server, warns about hooks saved into the place by mistake.
function TestHooks.warnIfSetLive()
	if RunService:IsStudio() then
		return
	end
	local set = {}
	for name in pairs(HOOKS) do
		if workspace:GetAttribute(PREFIX .. name) ~= nil then
			table.insert(set, name)
		end
	end
	for _, name in ipairs(flagHooksSet()) do
		table.insert(set, name)
	end
	if #set > 0 then
		warn("TestHooks: set in the place (ignored on a live server): " .. table.concat(set, ", "))
	end
end

-- For tests: clears every listed hook (run at the end of a check).
function TestHooks.clearAll()
	for name in pairs(HOOKS) do
		workspace:SetAttribute(PREFIX .. name, nil)
	end
	for _, name in ipairs(flagHooksSet()) do
		workspace:SetAttribute(PREFIX .. name, nil)
	end
end

return TestHooks
