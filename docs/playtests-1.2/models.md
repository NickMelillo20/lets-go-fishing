# models: the player who stares at the fish

All 199 block models (160 region fish, 32 Christmas fish, 6 Christmas Egg animals, the tree). Headless. The real `Swim.luau` ran in Lune at 16 phases, power 1.1 (the tank's maximum). "Live" = `daf2583` (167 models), same scripts. Scripts and pictures: `players/models/work/`.

| | live (167) | new (199) |
|---|---|---|
| boxes per fish (same species) | 45.0 | 56.4 |
| 80 fish in 4 tanks, average | 3,601 | 4,510 (+25%) |
| 80 fish, 20 heaviest species x4 | 4,688 | 5,308 |
| end-game tanks (live r13-16, new r17-20) | 4,065 | 4,403 |
| fish where a part opens a gap > 0.1 stud in the swim | 65 (39%) | 104 (52%) |
| same, gap > 0.2 | 49 | 75 |
| Index card cuts off > 10% of the fish (1.3 wide view) | 27 (16%) | 53 (27%) |
| bag picture cuts > 2% / dive cuts > 2% | 16 / 20 | 25 / 26 |
| visible flicker > 0.1 sq stud (not counting undersides) | 21 (13%) | 43 (22%) |
| Big fish that stick out of the water (same 167 species) | 27 | 60 |
| Big fish that cannot change depth (same 167) | 48 | 92 |

Gaps are in studs at model scale; in the tank they grow with the fish (Gigantic about x3 to x4).

## Findings

### 1. HURTS, confirmed: glowing tips and small faces stay behind when the limb flaps
`src/shared/Visual/Swim.luau`, `attachBlocks`: only boxes named `Fin` with |x| > 35% of the half width flap. `Glow` and `Eye` boxes on that limb do not. 63 fish (live 38) have a still box fixed only to flapping boxes; 34 (live 20) open more than 0.1.
Worst: Scylla yellow toes 0.80 off the tentacle, KrakenSquid 0.71, RagnarokBull horn tips 0.68, Ymir 0.61, ApocalypseYak horn tips 0.58, MedusaJelly snake eyes 0.57 off the heads, BrainJelly feet 0.53, FrostSerpent 0.50. Seen in `work/a.png`, `b.png`, `d.png`.

### 2. HURTS, confirmed: all side boxes of one side share one hinge
Same function (`inner[side]`). Antlers, helmet wings, ears, flags, books and feet turn round the one innermost box, so they leave the body.
Worst: Ryujin antler tips 0.78, Valkyrie helmet wing 0.76, LeafySeaDragon leaves 0.67, ElderSeaDragon's book splits in two halves (contact point slides 2.0), Moofish ears 0.56, Plesiosaur flippers 0.55.

### 3. HURTS, confirmed: the tail wave pulls apart fans and arcs that stand behind the body
`bend`: shift grows with t squared from each box's own centre z. RuneRaven 1.18 (loose stones and wing), VoidWatcher eye arc 0.66 and its hood box slides 2.3, StormRoc 0.60, PollyParrot 0.55, PeacockFish 0.49 (eye spots leave the feathers).

**Smallest fix for 1 and 2, tried offline (`work/fix.py`, matches the real Swim to 0.00001):** flap whole groups. Join touching non-Body boxes, hinge each group at its own innermost box, do not flap a group that spans both sides. Gap > 0.1 falls from 104 to 40 fish, > 0.2 from 75 to 29. Only adding `Glow` to the name check is NOT a fix: it gives 119. Finding 3 stays; those models need fewer separate boxes behind z = 0.

### 4. HURTS, confirmed by projection: Index cards cut fish off
`src/client/IndexPanel.luau:112` sets field of view 29; `AnimalPreview.luau` picks its distance for 40, and new models are more cube-shaped. 151 of 199 lose > 2%, 53 lose > 10%: AncientWhale 29%, Piggyfin 28%, PhantomGalleonWhale 26%, Pupfish 24%, CrystalKraken 23%, PenguinFish 21%, SunbeamGiraffe 20%.
Fix, tried: aim at the bounding box middle and set the distance from the model's radius (`radius * 0.92 / sin(fov / 2)`): 0 fish lose > 2%. Aiming at the middle alone does not help. The Index view is assumed 1.3 times as wide as high.

### 5. MINOR, confirmed: Big fish poke out of the water and swim at one height
`AquariumLife.luau` swim box; `Config/Sizes` gives Big `breach = 0`. New models are taller (median 5.5 against 4.5 studs, same species). Big: 71 of 199 come over the water, 106 have no depth range. Worst: TheForgottenOne 8.0, PhantomGalleonWhale 7.0, AncientWhale 5.9 studs over. At Normal five do: TheForgottenOne 2.0, PhantomGalleonWhale 1.3, AncientWhale 0.6, EclipseSerpent 0.4, AzureReefDragon 0.3.
Fix: also limit the height of sizes with `breach = 0` to the water depth (12.4) minus 2.

### 6. MINOR, confirmed: Gigantic is less special
`MAX_LEN = 25` caps 170 of 199 Gigantic fish. Gigantic against Normal: median 3.0x (live 3.2x, promised about 3.5x), under 2.5x for 32 fish, 1.8x for TheForgottenOne. 12 species are the same size at Huge and Gigantic (live 10): PhantomGalleonWhale, AzureReefDragon, TheForgottenOne, AncientWhale, BlueWhale, Megalodon, EclipseSerpent, ColossalSquid, Ymir, IceNarwhal, Leviathan, FrostLeviathan.
Fix: lower `tank` for Huge on long species, or accept.

### 7. MINOR, confirmed geometry, flicker itself not seen: overlapping coplanar faces
ApocalypseDragon 1.48 sq studs (10 pairs), SeaGoat 1.26, GeodeTurtle 1.20, SeaWyvern 0.97, Sleipnir 0.82, Quetzalcoatl 0.78 (live 0.50), ElectricRay 0.68, AzureReefDragon 0.66, BlazeRooster 0.60, Parrotfish 0.58. Fix: move one box of each pair by 0.02; pairs are printed by `work/flick2.py`.

### 8. MINOR, confirmed, live has it too: glass and sand
Swim box uses half the longest side from the pivot, but the tail sweeps and pivots are off centre (GalaxyWhale 1.55, TinselDragon 1.41, NorthStarWhale 1.32 studs in z). At the edge, turned to the wall: Normal 6 fish touch or pass the glass (max 0.64), Big 24 (2.0), Huge 57 (4.5), Gigantic 112 (6.6; live 88 of 167, max 8.0). Nose-down on the sand: Normal 23 dip in, max 1.2 (FrostLeviathan). These are worst cases, not how often it happens. Fix: use the largest corner distance from the pivot for the margin.

### 9. MINOR: egg colours
All 199 have an egg. Colours fit (median colour distance 7). Off: Catfish (fish is half blue, no blue on the egg), TritonKing (blue shell; fish is gold and pink), Valkyrie (no dark blue), BilgeRat (no barrel brown), Cluckfish (no blue), TheForgottenOne (no dark purple). Fix: one colour each in `Config/EggLooks`.

## What felt good
- The named props hold. Donut, chimney, both carousels: no gap (HippocampusFoal 0.08). Bell shell 0. Barbell, tub, barrel, sleigh and reindeer: 0.25 or less. The donut bends like wings; it looks soft, not broken. The ice block and the portal ring stay whole.
- Hatch and carry centre on the bounding box, so off-centre models are fine there. Held size is fixed by `HoldFish` (3 / 5.5 / 9 studs). Held Gigantic fish reach 6.8 studs over the chest (live 6.1), so they cover the view ahead; that size is set on purpose.
- Tiny and Small never touch glass or leave the water.
- Dive scene: no fish loses more than 10% of its picture.

## Not tested
Studio or a real device: frame rate, real flicker, lights, Prismatic and mutation looks, camera collision while carrying. How often a fish really reaches the glass. Loose parts at rest (36 fish, for example halos) look intended and are not counted as gaps.
