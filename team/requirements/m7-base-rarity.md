# M7: bosses in a base show their rarity
Art-director, 2026-12-02. The manager (2026-12-01): "bosses when in base should somehow show rarity. maybe with a color of something
maybe of the level little indicator to give more rarity to what's in bases". Status: **three treatments; the build uses A + B,
PROVISIONAL, until the manager picks.** The gui-designer builds it (plate: `Controllers/Base.lua` `_levelTag`, `Ui/WorldLabel`); the
builder or the gui-designer the spot rim.

Board: `m7-look/rarity/board_base_rarity.png` (the six approved bosses, one per tier, on real-size spots and cash pads, each treatment
in one row). On the real place: `m7-look/rarity/rarity_A_on_capture.png` (the capture `S4_base_b.png`, today's plates beside the same
frame with tier plates). From across the yard: `m7-look/rarity/row_AB_far.png`. Plate art: `m7-look/rarity/labels/`.

## Said back
A boss on a base spot shows its rarity at a glance, to its owner and to visitors, with the tier colours the rarity reveal and the Sell
row already use (style guide 3, "Rarity tiers": Common `#A9B2BD`, Uncommon `#5DBB2F`, Rare `#2E8BFF`, Epic `#9B4DFF`, Legendary
`#FF9F1A`, Mythic `#FF3D7F`), readable on a phone, and every label world-sized (it shrinks with distance; no constant-size BillboardGui).
The style guide already allows tier colour on "boss name tags" and "the rim of the spot it stands on", and requires the tier written as a
word. Not allowed: rarity as a strip or a dot (never list).

## The three treatments
| | Treatment | What changes | Reads best | Cost |
|---|---|---|---|---|
| **A** | Tier plate (the manager's own idea) | The LV plate over the boss is filled with the tier colour (lip, ink outline, white text with ink outline, as the kit), and a small tab above it carries the tier word | Up close and on a phone: level, name and tier in one place | Smallest: `_levelTag` gets a fill and a tab; it is already world-sized and already seen by visitors within `Config.Perf.PLACED.LABEL_DIST` |
| **B** | Tier spot | The spot's 1-stud rim takes the tier colour while a boss stands on it (studded, like the spot); Legendary and Mythic rims throw a tier cube every second, which is the guide's existing aura rule, not new | From anywhere in the yard and from the path past a base: a base of purple and orange rims reads "rich" at once | Small: the rim parts exist per spot; a colour change on place and remove |
| **C** | Tier plinth | The spot rises in tier-coloured studded steps: Common none, Uncommon and Rare one, Epic and Legendary two, Mythic three (0.75 studs each) | Colour and height both say it, so it also works for colour-blind players | Most: new parts per spot, every boss's rest height changes, the carry-place drop and the cash pad line up again |

**Working default: A + B together** (`m7-look/rarity/row_AB.png`): the plate answers "which level, which tier" up close; the rim answers
"how good is this base" from across the yard. Nothing pulses that did not already.

## Findings from the renders and the capture
1. **Uncommon green beside the cash pad.** In B the Uncommon rim `#5DBB2F` meets the cash-green pad `#2FB341` on the aisle side and the
   two greens merge. Fix (default): leave the rim's aisle-side edge kerb white on every spot (a three-sided rim), so the cash pad always
   has a white line between it and the rim.
2. **Today's plate is see-through and rounded** (`S4_base_b.png`): a translucent grey rounded panel, which the never list rules out ("see-
   through panels"). A fixes it on the way: solid tier fill, square corners, lip, ink outline, as the kit's plates. Owner: gui-designer.
3. **Common's plate is grey on grey.** The Common tier colour is close to the panel grey; with A the Common plate stays readable because
   of its word tab and ink outline, and in B the Common rim stays near today's look. That is fine: Common should look plain.
4. **The capture shows no tier rim yet**, though the style guide already lists it; B builds what the guide says.
5. **Size on a phone.** The plates in the concept are 4.4 studs wide; the capture's plates read on desktop at the yard's width. The
   phone-size look (874 x 402) at the yard's far side is **UNVERIFIED**: the main session checks it once built (on-screen list below).

## Build notes (for the gui-designer, A + B)
- Plate (`_levelTag`): fill = tier colour from the skin (`Tokens`, the same token the reveal and the Sell row read), lip = fill x 0.72,
  ink outline 2 px at the plate's pixel density, text white with ink stroke; a tier-word tab centred on the top edge, same fill, about
  a quarter of the plate's height. The plate stays sized in studs through `WorldLabel`; keep `LABEL_DIST`. The tier is derived from
  the boss id; specials (Champ Roo, the giant, the red panda) use the specials' colour if the skin has one, else the plate stays neutral.
- Rim: on place, the spot's rim parts take the tier colour (three sides; the aisle side stays kerb white); on remove, back to white.
  Legendary and Mythic: the existing aura's rim cube. Both are client-side looks from data every client has, so visitors see them.
- No save change; behind the M7 flag if it ships with other M7 pieces.

## On-screen checks for the main session (once built)
1. Phone 874 x 402, own base, standing at the entrance: every plate's tier word readable; the rims' colours tell the six tiers apart.
2. Same, from the yard's far side and from a neighbour's plot: plates shrink with distance (never grow), rims still read.
3. Desktop 1920 x 1080, the S4 frame: compare with `rarity_A_on_capture.png`.
4. The brightest ground (the hub grass in sun): no plate text lost.
