# Fixes from the Wed 2 analytics check (the manager pasted the findings, 2026-12-02)
The manager: "see if any are worth fixing or implementing and include it either on bug fix ready for publish or behind feature flag if worth."
Numbers: `requirements/ad-campaign-1.md`, the Wed 2 row and notes. Data is mostly from BEFORE V963 (live ~07:45 local Dec 2 = the
07:22 save, commit 149dd3c, which includes b799e51's fixes); a later publish followed the 10:07 save (42c70a9).

| Id | Kind | What | Status |
|---|---|---|---|
| NET-RATE-2 | BUG | remoteRate ~97 in 28 d: Punch.Huss 72, Boss.Upgrade 11, Fight.Start 4, InviteReport 4, Upgrades.Buy 3, Shop.Buy 2, Carry.Drop 1. b799e51 raised limits (live since V963). Find why legit play still trips; don't weaken the server's judging | diagnosed (verification/analytics-fixes-diagnosis.md); patch ready, not applied |
| MOVES-TAILED-1 | BUG | client "Moves.tailed:131 attempt to index nil with 'A'" (z4_t1, z4_t2, z4_t4 reach the tailed set): wrong bodyType with the creatureId; likely REL-MODEL-1's neighbour fallback. Confirm closed; Moves.get/warm refuse a mismatch; check row | diagnosed (verification/analytics-fixes-diagnosis.md); patch ready, not applied |
| SND-404 | BUG | server "Failed to load sound: Request asset was not found" x14 since V773: find the id, swap | diagnosed (verification/analytics-fixes-diagnosis.md); patch ready, not applied |
| TUT-ZONE1-2 | CHANGE (yes given) | 14% stop before EnteredZone1; t5 the top tutorial quit. After the trail fix: what else stops a player at t5 (gate, distance, camera, phone)? Smallest change | diagnosing |
| TUT-BAG-1 | CHANGE (yes given) | 10 quit at t1, 9 never reach the bag pad: the first seconds after spawn on a phone | diagnosing |
Diagnosis first (a regression run is in progress; no src edits until it ends), then build, then into the next save.
