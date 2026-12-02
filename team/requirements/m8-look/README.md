# M8 look boards: mockups for the M8 planning session
Art-director (`art-m8-looks`), 2026-12-02. **Mockups only: nothing is built, `src/` and `studio/` are untouched, Studio was not used.**
Every picture is a headless Blender render of the game's real voxel models (`tools/blender/bosses/*.json`) and stud parts in the
style guide's colours, composed with Pillow; no image generation (Higgsfield not used: 0 credits). Arial Black stands in for Montserrat
Black on the boards. Outlines and Neon glow are drawn from mask passes to imitate a Roblox Highlight and Neon; what the real materials
look like on a phone is UNVERIFIED until tried in Studio.

| Board | File |
|---|---|
| 1a Rarity: size ladder + 17-spot fit check | `board_1a_rarity_size.png` |
| 1b Rarity: four "cooler" treatments | `board_1b_rarity_treatments.png` |
| 1c Rarity: the recommendation + phone view | `board_1c_rarity_recommended.png` |
| 2 Star bosses: three looks | `board_2_star_bosses.png` |
| 3 Fusion machine: three concepts | `board_3_fusion_machine.png` |
| 4 Bag upgrades: examples | `board_4_bag_upgrades.png` |

FigCraft file: `m8-look.figcraft`, one page per board (built with `figcraft-cli run`; the MCP was not connected). Rebuild:
`blender -b --factory-startup --python tools/blender/concepts_m8/render_<rarity8|plot8|star8|fusion8|bags8>.py`, then
`python tools/blender/concepts_m8/compose8.py`, then `src/build_figcraft.py` + `figcraft-cli run src/script.json --out m8-look.figcraft`.
Raw renders: `renders/`. (`screens/` in this folder is another role's work.)

## 1. Rarity on base platforms (BASE-RARITY-2)
The manager: "more rare bosses should appear larger on the platforms in the base, and also, they should look cooler. I think we should
adjust each model a bit based on its rarity. maybe it shines or something a bit or has different color outlines or something. idk."

**The numbers read from the game.** Spot 8 x 8 x 1, spots 10 studs centre to centre (2 between), cash pad 8 x 3 one stud off the spot,
aisle 24 wide, plot 50 x 92, 17 spots (`pack/base-layout/base-layout.md`, `Config/Base`: `MAX_SPOTS = 17`). **Finding: today every placed
boss is scaled to at most 6 studs** (`Controllers/Base.showPlaced` uses `Config.Carry.MAX_HEIGHT`), so Rare, Epic, Legendary and Mythic
all stand the same height on a base (4 / 5.3 / 6 / 6 / 6 / 6). The style guide says 9 on a spot.

### 1a. Size
| | Common | Uncommon | Rare | Epic | Legendary | Mythic |
|---|---|---|---|---|---|---|
| Today (studs tall) | 4.0 | 5.3 | 6.0 | 6.0 | 6.0 | 6.0 |
| **Ladder 1, recommended** (target) | 4.0 | 5.3 | 6.5 | 7.5 | 8.3 | 9.0 |
| Scale against today | x1.00 | x1.00 | x1.08 | x1.25 | x1.38 | x1.50 |
| Ladder 2, big gap (target) | 3.5 | 4.5 | 5.5 | 7.0 | 8.5 | 10.0 |

- **The width rule (needed with either ladder):** a placed boss is never wider or deeper than 9.5 studs, so neighbours keep 0.5 apart.
  At ladder 1 it holds 6 of the 36 creatures below their tier's height: Ember Drake 7.0 (not 8.3), Tidal Kraken 7.8, Magma Hydra 8.7,
  Molten Gorilla and Nebula Ray 7.2, Comet Hound 6.0. Measured from the model data (`tools/blender/concepts_m8/footprints.json`).
- **Fit:** the largest shown (Star Golem, 9 tall, 8.8 wide) fits the spacing; a full 17-spot base with the widest creature of each tier
  on every spot fits (plan on the board); nothing reaches the aisle. Zone 7 creatures and the 27-spot base (M8b) are not measured.
- Ladder 2 makes Common to Rare smaller than today and breaks the style guide's 9-stud limit.
- Cost: none (a scale at placement). The far-away tier block (`Perf.PLACED`) should take the same size.

### 1b. "Cooler" treatments
| | Treatment | How in Roblox | Phone cost with 136 placed | Verdict |
|---|---|---|---|---|
| A | **Shine**: matte, then glossy (Rare, Epic), then metallic (Legendary, Mythic) | A material/reflectance property per mesh, or one SurfaceAppearance per tier, set at placement | None | Subtle; lost at low graphics levels. A close-up extra, not the carrier. UNVERIFIED in Studio |
| B | **Tier outline** | A Highlight per boss | 255 Highlights per client is the limit today (the old one was 31; `vault/roblox-docs/highlight-limits.md`), a disabled one holds a slot, the first on screen costs up to about 1 ms GPU on mobile. The game already budgets 20 for the black boss outline plus the spot glows | **Cannot be on all 136**, so it cannot carry rarity; outlines would pop on and off. Grey and green vanish on grass; it replaces the black outline on that boss |
| C | **Tier pad that glows**: rim in the tier colour on three sides, Neon from Epic | Colour and material of rim parts that exist | None, at any distance | **Recommended.** It is M7 treatment B plus Neon |
| D | **Top-tier show**: Legendary keeps its 6 aura cubes; Mythic 12 plus a turning ring of cubes and a few sparkles | The existing aura (`Config.BossFx`); 8 Neon parts on one tween; one ParticleEmitter at rate 2 | Small if budgeted as the aura is (own plot always, nearest few elsewhere) | **Recommended** |

None repaints the creature; all keep the voxel and stud look.

### 1c. Recommendation
**Size (ladder 1 + the width rule) + tier pad (C) + shine (A) + top-tier show (D), with the M7 tier plate.** From a phone at the plot
entrance the pads and the size of the near rows are what reads; the back row is 80 studs away and only its pad colour and the Mythic
sparkle show; shine does not read there.

**M7 and M8: one feature.** M7's open pick (A tier plate + B tier rim, `m7-base-rarity.md`) is the same question. Proposal: approve plate
+ rim now so they ship with M7 under `BASE_RARITY`; size, shine and the Mythic show follow in M8 under the same flag. If the manager
prefers M7's C (plinth) it does not combine well with bigger bosses (it raises the tallest ones further).

## 2. Star bosses (`variant = "star"`, double income)
| | Look | Roblox | Note |
|---|---|---|---|
| **A, recommended** | **Star crown**: three star-yellow voxel stars turning over the head; model untouched | 3 small parts, one tween | Works carried, placed, in a fight and as a far block |
| B | **Gold cast**: the creature recoloured gold, glossy; eyes and mouth kept | A second, gold copy of the boss atlas; no extra triangles | Strongest "shiny", but hides the creature's colours and collides with the Titan's yellow tint |
| C | **Star spot**: the spot or fight ring turns star yellow with a star inlay, small stars rise | A colour swap and one emitter | Lost while the boss is carried |

Different from rarity: rarity = six tier colours on pad, plate and size; star = one colour and one shape above the creature, never a size change.

## 3. The fusion machine
| | Concept | For | Against |
|---|---|---|---|
| **A, recommended** | **The Big Squeeze**: a giant glove on a gantry presses three bosses on an anvil; pads 1, 2, 3 in, a gold OUT spot | The game's own verb; a 22-stud landmark; clear in and out | Longest footprint (about 50 x 14) |
| B | **The Fusion Ring**: three corners of a small boxing ring, the fused boss lands in the middle | Reads as boxing; least machinery (about 20 x 20) | In and out share a platform; a second ring beside the planned Huss Boxing Ring |
| C | **The Boss Mixer**: three doors, a glass tank of spinning cubes, a chute out | Clearest "machine" | Nothing says punching; the see-through tank costs most on a phone |

The bigger Chomp Frog is a stand-in: what fusion makes is not specced.

## 4. Bag upgrades (examples; the spec is not written)
The bag keeps its tier look; the upgrade is worn on top: +1 bronze bands, +2 steel bands, straps and caps, +3 gold bands, a crown and a
Neon star. The milestone numbers on the board (100 / 500 / 2,000 perfect bursts) are examples only.

## Open questions for the manager
1. **Size:** ladder 1 (4 / 5.3 / 6.5 / 7.5 / 8.3 / 9), ladder 2, or other numbers? And is the width rule fine (Ember Drake ends at 7.0 tall because of its wings), or may wide creatures overlap their neighbours a little?
2. **Cooler:** the recommended set (glowing tier pad + shine + top-tier show), or do you want the tier outline anyway (then only Legendary and Mythic, own plot, in place of the black outline)?
3. **One feature?** Approve M7's plate + rim now (ships with M7) and add size, shine and the Mythic show in M8 under the same flag?
4. **Should carried bosses and bosses in the zones change too,** or only bosses on a base spot (the boards assume base spots only)?
5. **Star boss:** A, B or C? Is a star-yellow star different enough from the gold Rebirth star on the name board?
6. **Fusion machine:** A, B or C? (What fusion makes, and where it stands in the hub, come with its spec.)
7. **Bag upgrades:** is "worn on top of the bag" the right direction, and three steps?
