# Orchestrator look in PLAY MODE after G1, 2026-11-28 23:47 (sync 167 scripts, syntax 0 bad; desktop viewport ~840 x 296)
PASS: zone 1 at the new size reads well; no runway arrows; no gate sign board; rarity chip plates on tags; pets small and beside the avatar; HUD Pets icon and Upgrades "!" badge; a round red studded FIGHT button + key prompt appears in range (zone1-fight-button.jpg).
FAIL (what a player would hit):
1. NO FIGHT STARTED in three tries: the frogs keep walking, so the FIGHT window lasts about a second; one walked straight THROUGH the avatar (zone1-fight-button.jpg). A boss must be easy to engage: it should notice a player in range and stop/turn to face them (or slow right down) for a few seconds, and never path through a player.
2. Tags detached from bosses: a full "Chomp Frog 25" tag hangs at the right edge with no boss under it (zone1-tag-no-boss.jpg), a lone "25" in zone1-tag-over-hud.jpg. Matches G1's "RoamClient drawn 10-20 studs off its path": the label follows the server position while the model is elsewhere (or the reverse). One position for both.
3. Tag still becomes HUGE when a boss is close and off to the side/behind the camera (zone1-huge-tag.jpg: giant clipped letters at the left edge): the near clamp must use screen-space size, not only distance along the view axis.
4. Tags draw over/under the HUD buttons when a boss is at the screen's left (zone1-tag-over-hud.jpg): fade or hide a tag whose screen rect overlaps the HUD stack.
5. The prompt plate says "F HUSS!" while the button says FIGHT: one word (FIGHT) in range of a boss.
6. A frog at the left of zone1-tag-over-hud.jpg lies tilted on its side while walking: check the walk/stagger pose reset on roamers.
NOT SEEN (no fight started): wind-up, counter, strike, hearts, the fun layer in motion, Bag Brute (not wired), the voxel arrow (not wired).
Imported this turn: Bag Brute + voxel arrow (verification/m5-model-import.md). Icons wired (9). PLACE SAVED 23:49.
