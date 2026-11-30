# Glove skins and punch effects: ideas (#19)

Game-designer, 2026-11-30. The manager: "yes that's good idea. let's come up with some!" These are ideas for the
manager and the art-director to pick from, not a spec. Planned into M9 (`roadmap.md`). Every name and unlock below
is a **proposal**.

The look is Brick Brawl: gloves built from voxels with square studs, flat colours, hard edges, the voxel builder's
output like the bosses. All original; nothing taken from another game. Two colour rules from the UI: **gold means
Robux**, so gold appears only on paid items; **champion teal** belongs to the specials, so it appears only on
skins earned from them.

How things are earned uses what is saved or planned: `powerBest` (highest Power ever), `zonesBeaten`, `rebirths`,
`stats` (wins, perfects, counters, underdogs, meter fills, giant wins), the Boss Book's pages (M8), events. Skins
change looks only. No skin changes a number.

## Glove skins (15)

| # | Name | What it looks like | How it is got |
|---|---|---|---|
| 1 | Starter Reds | The plain red stud gloves every player has | Default |
| 2 | Meadow Mitts | Grass-green bricks, a daisy stud on each knuckle | Beat a boss in zone 1 through 3 (one skin for the early zones) |
| 3 | Sandstone Fists | Tan blocks with carved lines, a little sand falls on impact | Power milestone: 25,000 Power ever held |
| 4 | Plank Punchers | Ship planks bolted together, rope round the wrist | Finish the Pirate Plates page of the Boss Book |
| 5 | Ice Cubes | Clear blue cubes with white corners, frost on the cuff | Beat a boss in zone 4 |
| 6 | Magma Mitts | Black rock with glowing orange cracks that pulse on a Perfect | Power milestone: 2,500,000 Power ever held |
| 7 | Moon Rocks | Grey cratered blocks, slow floating pebble studs round the wrist | Beat a boss in zone 6 |
| 8 | Bone Knucklers | White bone bricks, a small skull stud on the cuff (zone 7's theme; re-dressed if another theme is picked) | Beat a boss in zone 7 |
| 9 | Giant's Thumbs | Oversized, lumpy, in the giant's colours, twice the width of the others | Event only: three wins against the giant in the first event |
| 10 | Champ Mitts | Champion teal with a white star stud, a tiny belt buckle on the cuff | Own Champ Roo with one star (the second time day 7 gives it) |
| 11 | Underdog Wraps | Scruffy hand wraps of mismatched bricks, one stud missing | Win 10 Underdog fights |
| 12 | Bookworm Bindings | Leather-brown blocks with page-edge stripes and a ribbon | Fill every page of the Boss Book |
| 13 | Reborn Chrome | Mirror-flat silver bricks with one stripe per five rebirths | Rebirth 5 (second stripe at rebirth 10) |
| 14 | Huss Speakers | Each glove is a little speaker box; the cone pumps with every huss | Be present for 25 Huss Meter fills |
| 15 | Gold Bricks | Solid gold studs, a sparkle on Perfect | Paid: a pass or product at the manager's price (the one gold skin, since gold means Robux) |

Spares if the manager wants more to choose from: Bubblegum Blocks (pink, a bubble pops on impact; paid or season),
Circuit Fists (dark blocks with lit traces; boss rush board, top 100 of a week), Cardboard Boxers (hand-drawn brick
pattern on brown boxes; finish a weekly quest chain).

## Punch effects (8)

An effect is what leaves the glove on a burst: the hit spark on the bag or the boss, and a short trail on the three
jabs. Small enough for a phone, never covering the timing ring, off with the reduced-motion setting.

| # | Name | What it looks like | How it is got |
|---|---|---|---|
| 1 | Stud Pop | The default: a few white studs pop off the target | Default |
| 2 | Brick Burst | The hit throws four small bricks in the glove's colour that bounce once | Power milestone: 250,000 Power ever held |
| 3 | Triple Stamp | Each of the three jabs stamps the word HUSS in block letters that fade fast | 1,000 Perfect releases |
| 4 | Counter Flash | A square shockwave ring in white on every countered attack, a thin one on normal hits | Counter 250 attacks |
| 5 | Comet Trail | The jabs leave short blocky streaks, and the third ends in a small star | Finish the Space Baseplate page of the Boss Book |
| 6 | Stomp Rings | Square dust rings spread on the ground under each hit, like a giant's step | Event only: five wins against the giant |
| 7 | Confetti Cannon | Paper squares in the six rarity colours burst on a Perfect | Finish a weekly quest chain four times |
| 8 | Gold Coins | Square gold coins spin off each hit and vanish (looks only; no cash) | Paid, at the manager's price |

## Notes for whoever builds this

- A Locker screen, one place for gloves, effects and boss skins; saved in `owned` and `equipped` (`roadmap.md`
  section 4). Locked items show how to get them, in one line, before they can be got
  (`end-the-first-session-wanting-more.md`, docs).
- Other players see your gloves and effects. That is most of the point: an Underdog Wraps or Giant's Thumbs on
  someone else is the advert for how to earn it.
- Paid skins are plain passes or products with a shown price. Never a random box
  (`vault/roblox-docs/paid-random-items-policy.md`, docs, checked 2026-11-11).
- Event-only skins state the real last day they can be earned. Whether they ever return is the manager's call, made
  once and kept.
- Each new pass or product is a dashboard change the pack did not approve: the manager's yes per item.
- Thresholds above are placeholders until live numbers show how far players really get.
