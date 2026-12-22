# Economy

Single currency: coins. Constants: `src/shared/Config/Economy.luau`. Formulas: `src/shared/Util/Formulas.luau`.

## Luck, rods and Reach (1.2 test branch, not live)
Replaces the rules further down for a possible 1.2. The live game still uses those. All numbers: `docs/BALANCE_MIDDLE.md`.
- **Luck:** no cap. `Genetics.rarityEntries` moves each tier from `rarityWeights` (luck x1) towards `luckyWeights` (luck x4,096): `w = base^(1-u) * lucky^u`, `u = (log2(luck) / 12)^0.75`. The 15% share rule, the x2 limit for the top tier and `Economy.luck.cap` are gone.
- **Odds at luck x1:** best tier 2.0-2.1% in regions 1-3 and 5-7 (4.3% in region 4), Secrets 1.4% (regions 8-10), 2.9-3.0% (11-13), 4.5% (14-15) and 6.1% (16-20, all four together).
- **Rods:** `real` is gone, each rod has a `region`. `rodFit = max(0.2, 0.75 ^ rods behind)` multiplies cast luck, pond Reach and catch Reach.
- **Cast luck:** `(1 + zoneFrac) * rodFit`, then plants, timing grade, boosts, charms and collection luck as before.
- **Catch Reach:** `gap * 0.0002 * (1 + 4 * tier) * (1 + 0.04 * hookLevel) * rodFit * plants`, at least 1 m. `gap` = metres to the next region, `tier` = 0 for the region's most common tier, 1 for its best (`Economy.catchReach`).
- **Plants:** luck +25 / 50 / 100 / 150 / 200 / 300%, Reach +5 / 10 / 15 / 20 / 30 / 40%. The Hook gives +4% Reach per level, at the pond too.
- **Quests:** 5 daily and 5 weekly. Reach quests pay `gap`: 3% or 4% (daily) or 10% (weekly) of the way to the next region.
- **Prismatic Egg:** starts at `luckyWeights`, then each tier gets x luck^0.6 more than the one below (`Genetics.premiumEntries`).

## Gold tables
Current values. `docs/GOLD_PRICES.xlsx` lists every coin price: edit its yellow Price column (25000, 25K and 1.5Qa all work), then run `python tools/gold_sheet.py import`. To rebuild the sheet from the config: `lune run tools/gold_sheet.luau`, then `python tools/gold_sheet.py export`. Edit in the Price column only: the import stops and writes nothing if a price is blank, unreadable or not higher than the one before it, or if only Price (short) was changed.

### Income per animal (coins/s, Normal quality, Normal size)
| Region | 1st (cheapest) | 2nd | 3rd | 4th | 5th | 6th | 7th | 8th (rarest) |
|---|---|---|---|---|---|---|---|---|
| Coral Cove | 2 | 3 | 5 | 15 | 20 | 30 | 45 | 100 |
| Kelpwood Forest | 12 | 14 | 20 | 30 | 35 | 50 | 95 | 250 |
| Sapphire Reef | 30 | 35 | 45 | 65 | 75 | 110 | 225 | 550 |
| Sunken Shipwreck | 75 | 90 | 130 | 180 | 200 | 300 | 600 | 1,500 |
| Twilight Waters | 250 | 275 | 400 | 550 | 650 | 1,000 | 1,800 | 5,000 |
| Midnight Trench | 650 | 800 | 1,100 | 1,500 | 1,800 | 2,500 | 5,000 | 13,000 |
| Abyssal Kingdom | 2,250 | 2,500 | 3,250 | 5,000 | 5,500 | 8,000 | 16,000 | 42,500 |
| The Forgotten Deep | 7,500 | 9,500 | 13,000 | 18,000 | 20,000 | 30,000 | 65,000 | 150,000 |
| Magma Rift | 22,500 | 27,500 | 42,500 | 60,000 | 65,000 | 90,000 | 180,000 | 500,000 |
| Glacier Depths | 65,000 | 80,000 | 110,000 | 150,000 | 170,000 | 250,000 | 550,000 | 1,300,000 |
| Lost Atlantis | 200,000 | 225,000 | 325,000 | 475,000 | 550,000 | 800,000 | 1,600,000 | 3,750,000 |
| Boneyard Abyss | 550,000 | 700,000 | 950,000 | 1,300,000 | 1,500,000 | 2,250,000 | 4,250,000 | 11,000,000 |
| Dragon Trench | 1,700,000 | 2,000,000 | 3,000,000 | 4,000,000 | 4,750,000 | 7,000,000 | 14,000,000 | 35,000,000 |
| Thunder Fjord | 4,000,000 | 5,000,000 | 7,000,000 | 9,500,000 | 11,000,000 | 16,000,000 | 32,500,000 | 80,000,000 |
| Starfall Rift | 11,000,000 | 13,000,000 | 19,000,000 | 27,500,000 | 30,000,000 | 45,000,000 | 90,000,000 | 225,000,000 |
| The Dreaming Void | 27,500,000 | 32,500,000 | 45,000,000 | 60,000,000 | 70,000,000 | 110,000,000 | 200,000,000 | 550,000,000 |

Edit these in `Config/Species.luau` (`baseIncome`). The user set regions 1 and 2 by hand (2026-12-20). Income curve (user, 2026-12-22): lowered by x0.8 per region after region 1, on top of the older numbers (region 2 x0.8, region 5 x0.41, region 8 x0.21, region 16 x0.035); Christmas fish the same. Spreadsheet: `docs/FISH_INCOME.xlsx`, `python tools/income_sheet.py import`. A region's Secret is still out-earned by the Epic 3 regions deeper and the Common 4 regions deeper (tests/config.spec.luau).

Each fish rolls four things on its own, and the income is multiplied by all of them:
- Tag (`Config/Grades.luau`, every fish has one): Good 1 (40%), Great 1.1 (25%), Super 1.25 (16%), Amazing 1.4 (10%), Unreal 1.6 (5.5%), Insane 1.8 (3%), Godly 2 (0.5%).
- Variant (`Config/Shines.luau`): Shiny 3, Radiant 5, Prismatic 10, Celestial 25, Cosmic 100.
- Size (`Config/Sizes.luau`): Tiny 0.75, Small 0.9, Normal 1, Big 1.2, Huge 1.5, Gigantic 3.
- Mutation (`Config/Mutations.luau`).

With 128 species that is 193,536 different fish.

### Rods (28 to buy)
Prices rebalanced 2026-12-20 (pacing v5): the user's list for Bamboo (100) and the late rods; Willow to Nautilus cheaper. `real` (x1 to x10) drives which fish show up. What the player sees is the rod's lures (`Config/Lures.sets`): every catch rolls them, and their product drives the quality rolls (tag, Shiny / Prismatic, mutation, size). Average income per catch stays within 5% of the tables without lures on every rod. The paid lures (Rainbow, Void, Glitch) add about 10%, 20% and 30%, about x2 together (user call 2026-12-22). Measure: `lune run tools/lure_income.luau`. Rods give no Reach (the pond does).

| Rod | Price | Luck shown | Real luck |
|---|---|---|---|
| Twig Rod | free | x1 | x1 |
| Bamboo Rod | 100 | x5 | x1.1 |
| Willow Rod | 500 | x10 | x1.15 |
| Reed Rod | 2.5K | x15 | x1.2 |
| Cork Rod | 5K | x20 | x1.25 |
| Brass Rod | 10K | x25 | x1.3 |
| Driftwood Rod | 25K | x30 | x1.35 |
| Fiberglass Rod | 250K | x35 | x1.4 |
| Seaglass Rod | 2.5M | x40 | x1.45 |
| Carbon Rod | 5M | x45 | x1.5 |
| Coral Rod | 7.5M | x50 | x1.75 |
| Tidecaller Rod | 10M | x55 | x2 |
| Pearl Rod | 15M | x60 | x2.25 |
| Riptide Rod | 70M | x65 | x2.5 |
| Storm Rod | 600M | x70 | x2.75 |
| Nautilus Rod | 1B | x75 | x3 |
| Abyssal Rod | 10B | x80 | x3.25 |
| Kraken Rod | 100B | x85 | x3.5 |
| Maelstrom Rod | 500B | x90 | x4 |
| Leviathan Rod | 1T | x95 | x4.5 |
| Trident Rod | 5T | x100 | x5 |
| Ember Rod | 10T | x150 | x5.5 |
| Glacier Rod | 50T | x200 | x6 |
| Atlantean Rod | 100T | x250 | x6.5 |
| Bone Rod | 250T | x300 | x7 |
| Dragonscale Rod | 500T | x350 | x7.5 |
| Stormforged Rod | 1Qa | x400 | x8 |
| Starlight Rod | 5Qa | x450 | x9 |
| Void Rod | 10Qa | x500 | x10 |

The 4 starter rods (Willow, Reed, Cork, Brass) fill the gap between Bamboo and Driftwood; rods 22 to 29 (Ember to Void) come after Trident. Rod Shop: rods you own can be equipped in any order (`EquipRod`, save key `rodEquipped`, schema 5).


### Tank slots
The user's price sheet (2026-12-21). 3 slots at the start, 20 at most.

| Slot | Price |
|---|---|
| 4 | 1K |
| 5 | 10K |
| 6 | 100K |
| 7 | 500K |
| 8 | 1M |
| 9 | 10M |
| 10 | 100M |
| 11 | 1B |
| 12 | 10B |
| 13 | 100B |
| 14 | 500B |
| 15 | 1T |
| 16 | 100T |
| 17 | 500T |
| 18 | 1Qa |
| 19 | 1Qi |
| 20 | 1Sx |

### Income upgrade ("Aquarium Ads", 47 levels, +500% in total)
The user's price sheet (2026-12-21) merged 100 levels of +5% into 43 bigger steps; 4 more (250T, 2Qa, 3.5Qa, 7.5Qa) were added the same day to shorten the waits after hour 4. `upgrades.income.prices` is the price of each level, `upgrades.income.totals` the total income bonus after it.

| Level | Price | Total income bonus |
|---|---|---|
| 1 | 500 | +5% |
| 2 | 1K | +10% |
| 3 | 5K | +15% |
| 4 | 10K | +20% |
| 5 | 25K | +25% |
| 6 | 100K | +30% |
| 7 | 500K | +45% |
| 8 | 1M | +55% |
| 9 | 5M | +70% |
| 10 | 15M | +85% |
| 11 | 30M | +100% |
| 12 | 50M | +120% |
| 13 | 100M | +145% |
| 14 | 250M | +155% |
| 15 | 500M | +170% |
| 16 | 750M | +185% |
| 17 | 1B | +215% |
| 18 | 5B | +235% |
| 19 | 10B | +250% |
| 20 | 25B | +265% |
| 21 | 50B | +285% |
| 22 | 100B | +320% |
| 23 | 500B | +330% |
| 24 | 1T | +345% |
| 25 | 5T | +360% |
| 26 | 15T | +370% |
| 27 | 25T | +380% |
| 28 | 50T | +390% |
| 29 | 150T | +400% |
| 30 | 250T | +410% |
| 31 | 500T | +420% |
| 32 | 1Qa | +425% |
| 33 | 2Qa | +430% |
| 34 | 3.5Qa | +435% |
| 35 | 5Qa | +440% |
| 36 | 7.5Qa | +445% |
| 37 | 15Qa | +450% |
| 38 | 50Qa | +455% |
| 39 | 150Qa | +460% |
| 40 | 500Qa | +465% |
| 41 | 1Qi | +470% |
| 42 | 25Qi | +475% |
| 43 | 50Qi | +480% |
| 44 | 95Qi | +485% |
| 45 | 100Qi | +490% |
| 46 | 500Qi | +495% |
| 47 | 1Sx | +500% |

The display uses suffixes (K M B T Qa Qi Sx Sp Oc No Dc).

### Fishing Hook (`reel` in code, 20 levels: fish swim by 5% more often each, new hook color)
The user's price sheet (2026-12-21).

| Level | Price |
|---|---|
| 1 | 1K |
| 2 | 25K |
| 3 | 100K |
| 4 | 1M |
| 5 | 10M |
| 6 | 100M |
| 7 | 500M |
| 8 | 1B |
| 9 | 5B |
| 10 | 25B |
| 11 | 100B |
| 12 | 500B |
| 13 | 1T |
| 14 | 100T |
| 15 | 500T |
| 16 | 1Qa |
| 17 | 100Qa |
| 18 | 1Qi |
| 19 | 10Qi |
| 20 | 100Qi |

### Pond (16 levels, one per region; `Economy.pond`, upgrade id `train`)
Rods no longer give Reach (2026-12-20): the pond level does. Level n is the pond of region n + 1; each level raises Reach per second. Prices are the user's list for levels 1-11 (500, 1K, 10K, 50K, 100K, 1M, 5M, 10M, 50M, 100M, 1B); levels 12-15 are 15B, 150B, 1.5T, 15T (my extension: the user said to keep scaling). Reach per second was lowered so cheap Reach does not open the regions too fast.

| Level | Price | Reach/s |
|---|---|---|
| 0 | 0 | 1 |
| 1 | 500 | 5 |
| 2 | 1K | 10 |
| 3 | 10K | 15 |
| 4 | 50K | 25 |
| 5 | 100K | 30 |
| 6 | 1M | 35 |
| 7 | 5M | 40 |
| 8 | 10M | 45 |
| 9 | 50M | 50 |
| 10 | 100M | 60 |
| 11 | 1B | 75 |
| 12 | 15B | 150 |
| 13 | 150B | 500 |
| 14 | 1.5T | 3000 |
| 15 | 15T | 10000 |

### Water and plants
The user's price sheet (2026-12-21).

| Look | Type | Price | Effect (total) |
|---|---|---|---|
| Lagoon Blue | Water | 1K | +10% coins |
| Seagrass | Plants | 1K | +5% luck |
| Tropical Teal | Water | 50K | +25% coins |
| Kelp Patch | Plants | 50K | +10% luck |
| Coral Pink | Water | 500K | +50% coins |
| Soft Coral | Plants | 500K | +20% luck |
| Deep Sapphire | Water | 5M | +75% coins |
| Sea Anemones | Plants | 5M | +30% luck |
| Twilight Violet | Water | 100M | +100% coins |
| Glow Coral Reef | Plants | 100M | +50% luck |
| Bioluminescent | Water | 1B | +150% coins |
| Ancient Garden | Plants | 1B | +75% luck |
| Golden Abyss | Water | 100B | +250% coins |

### Rarity mix and chances (luck x1; the user's chart, 2026-12-21)
One curve in every region (user, 2026-12-22): each of the 8 fish is clearly rarer than the one before it, from 33% down to 2.5% in region 1 and from 37% down to 0.45% in region 16. Index boost: each fish of a region in the player's index (Normal variant) makes the ones still missing there 50% more common, so the last one weighs x4.5 (`Economy.fishing.indexBoost`, `Genetics.indexBoost`). Simulated (8 fish seen per cast, one catch each): the best fish takes 2 casts in region 1 and 9 in region 16 (median; 16 for the unluckiest 10%), the whole region 8 to 9. The Prismatic Egg has its own table (`Config/PrismaticOdds`: the odds from before this curve), so tuning the sea never changes a paid egg.

Each region has 8 animals; the counts are the user's chart (totals C 6, U 8, R 10, E 20, L 33, M 32, S 19). No Mythic before region 5, no Secret before region 8, no Legendary in region 16. Species keep their income: rarities follow income rank inside each region (the best earner is the rarest). Secrets are about their share of the 8 animals, tuned down: count / 8 x 0.8, so 1 Secret = 10% of catches, 2 = 20%, 3 = 30%, 4 = 40% (user call), cheaper Secrets a little more often. The other tiers keep roughly the old per-rank chances (40 / 26.9 / 16 / 9 / 4 / 2.5 / 1.5 / 0.1 %), reshaped so no tier is more common than a cheaper one (Secret excepted). Species weight in `Config/Eggs` = its chance; rarityWeights = the sum per tier.

| Region | C | U | R | E | L | M | S | Tier chances C / U / R / E / L / M / S (%) | Each fish, cheapest to best (%) |
|---|---|---|---|---|---|---|---|---|---|
| 1 CoralCove | 3 | 2 | 1 | 1 | 1 | 0 | 0 | 71 / 18.1 / 4.9 / 3.5 / 2.5 / - / - | 33 / 22.5 / 15.5 / 10.8 / 7.3 / 4.9 / 3.5 / 2.5 |
| 2 KelpwoodForest | 2 | 2 | 2 | 1 | 1 | 0 | 0 | 56 / 26.3 / 12 / 3.35 / 2.35 / - / - | 33.3 / 22.7 / 15.5 / 10.8 / 7.2 / 4.8 / 3.35 / 2.35 |
| 3 SapphireReef | 1 | 2 | 2 | 2 | 1 | 0 | 0 | 33.5 / 38.5 / 17.9 / 7.85 / 2.25 / - / - | 33.5 / 22.9 / 15.6 / 10.7 / 7.2 / 4.65 / 3.2 / 2.25 |
| 4 SunkenShipwreck | 0 | 1 | 2 | 3 | 2 | 0 | 0 | - / 33.9 / 38.6 / 22.35 / 5.15 / - / - | 33.9 / 23 / 15.6 / 10.7 / 7.1 / 4.55 / 3.05 / 2.1 |
| 5 TwilightWaters | 0 | 1 | 1 | 3 | 2 | 1 | 0 | - / 34.2 / 23.2 / 33.3 / 7.35 / 1.95 / - | 34.2 / 23.2 / 15.7 / 10.6 / 7 / 4.4 / 2.95 / 1.95 |
| 6 MidnightTrench | 0 | 0 | 1 | 3 | 3 | 1 | 0 | - / - / 34.5 / 49.7 / 14 / 1.8 / - | 34.5 / 23.4 / 15.7 / 10.6 / 6.9 / 4.3 / 2.8 / 1.8 |
| 7 AbyssalKingdom | 0 | 0 | 1 | 2 | 4 | 1 | 0 | - / - / 34.65 / 39.4 / 24.25 / 1.7 / - | 34.65 / 23.6 / 15.8 / 10.5 / 6.9 / 4.2 / 2.65 / 1.7 |
| 8 ForgottenDeep | 0 | 0 | 0 | 2 | 4 | 1 | 1 | - / - / - / 58.8 / 37.15 / 2.5 / 1.55 | 35 / 23.8 / 15.8 / 10.5 / 6.8 / 4.05 / 2.5 / 1.55 |
| 9 MagmaRift | 0 | 0 | 0 | 1 | 4 | 2 | 1 | - / - / - / 35.4 / 56.9 / 6.3 / 1.4 | 35.4 / 23.9 / 15.9 / 10.4 / 6.7 / 3.95 / 2.35 / 1.4 |
| 10 GlacierDepths | 0 | 0 | 0 | 1 | 3 | 3 | 1 | - / - / - / 35.75 / 50.4 / 12.6 / 1.25 | 35.75 / 24.1 / 15.9 / 10.4 / 6.6 / 3.8 / 2.2 / 1.25 |
| 11 LostAtlantis | 0 | 0 | 0 | 1 | 2 | 3 | 2 | - / - / - / 35.9 / 40.3 / 20.6 / 3.2 | 35.9 / 24.3 / 16 / 10.3 / 6.6 / 3.7 / 2.05 / 1.15 |
| 12 BoneyardAbyss | 0 | 0 | 0 | 0 | 2 | 4 | 2 | - / - / - / - / 60.7 / 36.4 / 2.9 | 36.2 / 24.5 / 16 / 10.3 / 6.5 / 3.6 / 1.9 / 1 |
| 13 DragonTrench | 0 | 0 | 0 | 0 | 2 | 4 | 2 | - / - / - / - / 61.2 / 36.15 / 2.65 | 36.5 / 24.7 / 16.1 / 10.2 / 6.4 / 3.45 / 1.8 / 0.85 |
| 14 ThunderFjord | 0 | 0 | 0 | 0 | 1 | 4 | 3 | - / - / - / - / 36.9 / 57.4 / 5.7 | 36.9 / 24.8 / 16.1 / 10.2 / 6.3 / 3.35 / 1.65 / 0.7 |
| 15 StarfallRift | 0 | 0 | 0 | 0 | 1 | 4 | 3 | - / - / - / - / 37.1 / 57.6 / 5.3 | 37.1 / 25 / 16.2 / 10.1 / 6.3 / 3.2 / 1.5 / 0.6 |
| 16 DreamingVoid | 0 | 0 | 0 | 0 | 0 | 4 | 4 | - / - / - / - / - / 88.9 / 11.1 | 37.4 / 25.2 / 16.2 / 10.1 / 6.2 / 3.1 / 1.35 / 0.45 |

Luck (`Genetics.rarityEntries`): each tier is lifted by at most x1.35 per tier above the region's most common one (`LUCK_STEP`). Neighbors on the curve are further apart than that, so a rarer fish stays rarer at any luck. The Prismatic Egg has its own rule. A fish is announced to the server only if it is at most 5% of its region's catches by itself (`HatchService`): the top few fish of each region. The first Secret found in a region pays the Secret award once. The odds panel reads the same table.

## Formulas
| Name | Formula | Constants |
|---|---|---|
| Upgrade cost | a fixed `prices` list per upgrade (tables above) | income 47 levels, Fishing Hook 20, tank slots 17, water 7, plants 6 |
| Tank capacity | start 3 slots, +1 per upgrade, at most 20. Fixed prices: 1K, 10K, 50K, 100K, 500K, 1M, 2M, 20M, 200M, 2B, 25B, 250B, 3T, 30T, 100T, 500T, 1Qa | `upgrades.pens.prices`, `startingPens` |
| Water (tank color) | 8 tiers, fixed prices: 1K, 5K, 15K, 35K, 65K, 100K, 500K; tier adds +0.10 / 0.25 / 0.50 / 0.75 / 1 / 1.5 / 2.5 to the coin multiplier | `Config/Aquarium.water`, `upgrades.water.prices` |
| Plants | 7 tiers, fixed prices: 1K, 5K, 15K, 35K, 65K, 100K; tier multiplies cast luck by 1.05 / 1.1 / 1.2 / 1.3 / 1.5 / 1.75 | `Config/Aquarium.plants`, `upgrades.plants.prices` |
| Pond | 16 levels, price and Reach per second per level in `Economy.pond` (table above); region timing is held by these prices | `upgrades.train` |
| Region award | every Normal non-Secret animal of a region found: +2% coins forever and +500 m Reach once; its Secret too (regions 8-16; 1-7 have none): +3% more and +1,000 m Reach once | `Aquarium.regionBonus` |
| Rods | fixed list in `Economy.rods` (29), luck only, no Reach. Prices (user list 2026-12-20): 0, 100, 500, 2.5K, 5K, 10K, 25K, 50K, 100K, 200K, 500K, 1.5M, 5M, 15M, 100M, 1B, 10B, 100B, 500B, 1T, 5T, 10T, 50T, 100T, 250T, 500T, 1Qa, 5Qa, 10Qa. Shown luck x1, then x5 to x95 by 5, then x100 to x500 by 50; `real` (old 1 to 10 ladder) is what rolls use, so odds did not change | `Economy.rods` |
| Reach | starts 0 m; `Economy.pond[level].reach` per second at the AFK pond (a new player gains 1 m/s) | `Economy.pond` |
| Region fished | the one you look at; the deepest unlocked by default | drag or W / S under water |
| Region | deepest `Config/Eggs` entry with `minDepth <= depth` (user's list) | 0 / 250 / 1,000 / 2,500 / 10,000 / 25,000 / 50,000 / 100,000 m |
| Cast luck | `clamp((1 + zoneFrac) * rod.real, 1, 15)`, then x plants (1-1.65), x timing grade (1-2) x luck boost (2) x luck charms (1.5, 2) x collection luck | zoneFrac = progress through the region, 0..1 |
| Collection luck | `1 + claimed milestones + claimed achievements` (no per-discovery luck) | `Economy.milestones`, `Config/Quests` |
| Shine | Shiny 1/100 (x3 income), Prismatic 1/1000 (x10 income), both x timing grade | `Config/Shines` |
| Milestones | every 5 unique discoveries (species x variant), forever; hand-claimed; +1% luck each, plus coins (250 / 1K / 5K / 25K / 100K / 500K / 2.5M), titles, a decoration, a hook, and flat Reach on every one (see Flat Reach) | `Economy.milestones` |
| Boosts | 2x luck / 2x coins; time stacks | potions cost Robux only |
| Quests | coin rewards = `coinSeconds` of current income, at least `minCoins` (`Progress.rewardCoins`). Bands: daily 120-180 s (floor 50-100), weekly 600-1200 s (floor 250-500), achievements 120-600 s (floor 50-500), login streak day 1 60 s .. day 7 a 2x coin boost of 600 s plus 2x luck 30 min. A 2x coin boost of s seconds counts as s seconds of income. One-purchase weeklies (upgrade aquarium, buy water/plants) give 2x luck, not gold. Big achievements give luck, titles and decorations. `tests/config.spec.luau` caps each kind. Coin-earning goals use `goalSeconds` (10 min / 30 min / 5 h of current income, at least the fixed `goal`; `Progress.questTarget`); the streak resets on a missed day | `Config/Quests` |
| Time between fish | `2.2 * 0.95^reelLevel` s after a first burst of 4; each takes 8 s to cross | `fishing.swim` |
| Free item (lake floor) | every 3,600 s per player: boost 35% (2x luck, coins or Reach, 10 min), Reach 30% (180 s of training), coins 25% (600 s of income, at least 500), egg 10% (best region, at least Shiny) | `Economy.pickup` |
| Pond minigame | a new one 15 to 21 s after the last | `Economy.training` |
| Animal income | `round(species.baseIncome * rarity * mutation * size)`, at least 1, then `* variant`: always a whole number. Income climbs with rarity inside a region, and each animal earns more than the same rarity one region up (tests check both) | `baseIncome` in `Config/Species.luau`, table above |
| Daily rewards | 7-day week, then it starts over: 2x luck 10 min; coins (5 min of income, at least 500); 2x Reach 15 min; 1 Super Lucky Cast; coins (10 min, at least 1K); 3x Reach 10 min; day 7: 2x luck and Reach 30 min, 2x coins 10 min, 3 Super Lucky Casts | `Quests.streak` |
| Player income | `sum(placed) * (1 + income.totals[incomeLevel]) * (1 + water.coins + regionAwards)` | `AnimalStats.coinMult` |
| Accrued | `rate * max(0, now - last)` | |
| Offline | `rate * 0.25 * clamp(now - max(lastLogout, lastCollect), 0, 8h)`: at most 2 h of income per return | `Economy.offline` |

## Selling fish
`Formulas.sellPrice(income) = max(Economy.sell.min, niceRound(income * Economy.sell.seconds))`, with `sell = { seconds = 60, min = 100 }` (user call 2026-12-22 after a playtest: 1.5 s felt terrible). `income` is the fish's own income (tag, variant, size, mutation), not the player's total. Sold from the hatch (SELL before OK), My Fish, and in bulk with SELL n EXTRA or the sell stand (`SellExcess` = `Formulas.sellAll`: a bag fish when the tank has a fish, it earns less than the weakest tank fish, and the tank is full or a better copy of its species and variant exists; tank fish are never sold in bulk).

A fish in the tank earns its sale price back in one minute, so keeping a fish still beats selling it. In the sim (4 seeds, 1.5 / 20 / 40 / 80 s) selling stays under 1% of all coins and no region moves by more than about 2 minutes.

## Flat Reach
Every reward kind can carry `reach = <m>`, added to Reach when claimed (`QuestService.give`, `HatchService` for regions). Pond training is still the main source (about two thirds by region 8); rewards make active play count.
| Source | Reach |
|---|---|
| Cast down to a region (achievement) | 10% of its depth: 25 / 100 / 250 / 1,000 / 2,500 / 5,000 m |
| Complete a region / its Secret too | 500 m / 1,000 m (`Aquarium.regionBonus.completeReach`, `secretReach`) |
| Milestones (every 5 discoveries) | 25, 50, 100, 250, 250, 250, 500, 500, 1,000, 1,000 (to 50), 2,500 each to 80, 5,000 each to 100 |
| Early achievements (first catch, first Epic / Legendary / Mythic, 10 catches, 10 Rare, first Shiny, 10 discoveries, first water or plants, 100 and 1K coins/s, 1M earned, first region complete) | 10 to 250 m |
| Mid achievements (100 catches, 100 casts, 5 slot upgrades, 40 discoveries, 6 water / plants, 10K and 100K coins/s, a Secret) | 250 to 1,000 m |
| Late achievements (4 regions complete, 1M coins/s, 1B earned, 10 slot upgrades) | 1,000 m |
| Playtime gifts (10 / 30 / 60 min) | 100 / 500 / 1,000 m |
| Daily quests (2 of the pool) / weekly quests (3 of the pool) | 100 m / 1,000 m (caps in tests) |
| Pond 1 h (achievement) | 2,500 m |

## Faucets and sinks
Faucets: placed-animal income, offline income, quests, milestones, achievements, selling fish (small: see Selling fish).
Sinks: rods, reel, income, tank slots (the long-term sink), water and plants (one tier roughly per region, about 1 to 10 min of income each).

## Precision
Luau numbers are doubles: integers exact to 2^53 (~9e15), max ~1.8e308. Soft design cap ~1e33 ("Dc").
Display via `NumberFormat.short` (floors, never rounds up). Values under 10 keep decimals ("2.5", "0.25") and a positive value never reads "0" (smallest shown: "0.01").

## Simulation
### Pacing v12 (2026-12-22, new spawn curve and lower incomes; current)
Sim median of 24 seeds: region 5 at 9 min, region 8 at 49 min, region 12 at 2 h 56, region 16 at 6 h 12. Buys: 19 in minutes 0-2, 16 in 2-10 (24 with the old incomes, 8 seeds), 22 in 10-30, 14 in 30-60. Longest wait between buys: 1.0 min in minutes 0-10, 2.8 in 10-30, 4.0 in 30-60, 11.5 in hour 2, 17.9 in hours 3-5.

### Pacing v10 (2026-12-21, income curve)
Sim median of 5 seeds: region 8 at 56 min, region 12 at 2 h 28, region 16 at 5 h 55, Void Rod about 5 h 45; longest wait 96-188 s in minutes 1-30, then 19-26 min, around hours 4.5-6.

### Pacing v9 (2026-12-21, user price sheet, before the income curve)
One sim run (seed 1, 8 fish): region 5 at 10 min, region 8 at 1 h 00, region 12 at 3 h 10, region 16 at 7 h 11; longest wait between two buys 118 s in minutes 1-30 and 18.1 min after (old prices: 91 s and 30.3 min). Rods and pond are unchanged; Aquarium Ads, Fishing Hook, tank slots, water and plants follow the user's sheet. The sections below were measured with older prices and are kept as history.

### Launch check (old prices, 2026-12-21, after pacing v7, the new rarity mix and the Prismatic Egg)
`simulate_economy` seeds 1-3 (8 fish / 3 fish) and `playtest_bot` seeds 1-20. This run replaces the region times in the v5 table below.

| Region | First catch, 8 fish: median (range) | 3 fish: median |
|---|---|---|
| Twilight Waters (5) | 10 min (10 to 10) | 10 min |
| Midnight Trench (6) | 22 min (16 to 22) | 20 min |
| Abyssal Kingdom (7) | 30 min (26 to 30) | 30 min |
| The Forgotten Deep (8) | 58 min (54 to 59) | 1 h 00 |
| Magma Rift (9) | 1 h 38 (1 h 38 to 1 h 46) | 1 h 40 |
| Glacier Depths (10) | 2 h 04 (1 h 58 to 2 h 18) | 2 h 06 |
| Lost Atlantis (11) | 2 h 22 (2 h 16 to 2 h 38) | 2 h 26 |
| Boneyard Abyss (12) | 2 h 56 (2 h 54 to 3 h 00) | 3 h 02 |
| Dragon Trench (13) | 3 h 30 (3 h 30 to 3 h 36) | 3 h 28 |
| Thunder Fjord (14) | 4 h 00 (3 h 54 to 4 h 04) | 4 h 04 |
| Starfall Rift (15) | 5 h 14 (5 h 08 to 5 h 16) | 5 h 16 |
| The Dreaming Void (16) | 7 h 10 (7 h 04 to 7 h 12) | 7 h 13 |

- Void Rod (last rod): 9 h 07 to 9 h 34. Every region complete: about 7 h 15.
- Longest wait between two buys: 90-152 s before minute 30. After hour 4 two to five waits per run are 10-16 min, and the last income level before The Dreaming Void takes 30-45 min (the bot's longest: 32-42 min). This breaks the "never much more than 10 min" target; the fix is a cheaper income level 68-72 or one more tank-slot step near 500T (not done, needs a price call).
- Playtest bot, seeds 1-20, median optimal / cheapest_first: region 5 9:21 / 9:39, region 8 54:29 / 59:35, region 12 3:04 / 3:19, region 16 7:10 / 7:31. Buys in minutes 0-2: 21 (v7 baseline 25.5 / 26.5), so the first 120 s are no longer row-for-row the v7 baseline; buys in minutes 2-10: 30.5 / 28.5; longest wait before minute 30: 1:36 / 1:23 (worst seed 2:10). Casual persona (seeds 1-3): region 5 at 22 min, region 8 at about 1 h 55.
- Weekly quests that need a deep region: `wmythic` (40 Mythic or better) cannot be finished before region 8 (Mythic was 0.1% of catches, now 4-6%, in regions 5-7, 11.4% Mythic+ from region 8: about 350 catches there); `wlegend` (150 Legendary or better) needs region 7+ to be practical. The weekly pick has no region gate, so a first-week player can get both.

### Prismatic Egg balance (`Economy.prismaticEgg = { bonus = 5, luck = 10, topTiers = 3, minTiers = 2 }`, 10 eggs for 999 R$)
One egg fish = Prismatic x10, bonus x5, and sizes / tags at luck x10 (mean quality x1.72, a normal catch x1.27), on a species of the region's top tiers. Compared with the sim player's tank (raw income, before upgrades) when they reach the region:

| Deepest region | Tier odds of one egg | One egg fish vs the region's best Normal animal | 10 eggs vs the whole tank |
|---|---|---|---|
| 1 Coral Cove (first minutes) | Rare 61%, Epic 37%, Legendary 2% | x32 | far over x100 (3 slots, a few coins/s) |
| 4 Sunken Shipwreck (5 min) | Rare 7%, Epic 84%, Legendary 9% | x14 | x66 |
| 8 The Forgotten Deep (1 h) | Legendary 4-20%, Mythic 10-12%, Secret 70-84% (luck x1 to x6) | x66-77 | x60-70 |
| 12 Boneyard Abyss (3 h) | Mythic 43%, Secret 57% | x36 | x41 |
| 16 The Dreaming Void (tank of hour 5, before arrival) | Mythic 43%, Secret 57% | x20 | x46 |
| 16, tank after 10 h | same | x20 | x1.3 |

Read: at region 8 one purchase gives the income of a free player at about hour 3 (a 2-hour skip), and the first Secret of the region with its award. Buying again in each new region keeps a payer 40-70 times ahead until the last region; there 20 egg fish are about x2.5 a 10-hour free tank and a long-playing free player passes them (natural Shiny / Prismatic Secrets). Luckiest Animal is not affected (the "1 in X" of an egg uses the egg's own boosted odds and no variant factor). Top Money (lifetime coins) will be led by egg buyers in the first weeks.
The x5 bonus is the user's call (2026-12-21, was x2). Design suggestion (not applied): `bonus = 2`, at most 3 (x16-28 tank at x2 instead of x40-70, still a clear jump), `luck = 10`, `topTiers = 3`, `minTiers = 2` unchanged; shop text "x2 income".
`lune run tools/simulate_economy.luau [seed] [fish the player can reach, default 8]` plays a greedy always-active player against the real config and RNG, printing every buy in the first hour, rods / water / plants after that, checkpoints at 5, 15, 30, 45, 60 min and 2-200 h (coins held and lifetime earned), and the first-catch and completion time of each region. Writes `out/economy.csv`.

### Results (old prices, seeds 1-3, medians and range, 2026-12-20, pacing v5)
Player model: a fast player, always active. In each 2-minute cycle the player fishes first, then trains the last 40% while a region is still out of reach. The player buys the cheapest affordable upgrade. Every 4th cast goes to the shallowest region that is not complete. One catch takes 22 s plus sink time. Rolls match the server: species tied to rarity, quality tiers, sizes, mutations, cast grade, Lucky Waters. Playtime gifts, milestones, achievements and the day's daily and weekly quests are claimed at once, with their flat Reach. On a backfill cast the player taps a species it has not found yet when one swims by. Every fish that does not make the tank is sold. Not counted: pond pop-ups, the hourly lake item, charms and Robux.

Pacing v5 (user lists 2026-12-20: tank slots, Aquarium Ads, pond, water and plants prices are the user's exact numbers, cheap early and a grind later; nothing to wait for before minute 30). The sim's fast player makes about 80 buys in the first 40 minutes (v4: 25 in the first minute, then one every 1-3 min). Longest wait between two buys, 8-fish player, seeds 1-3: minutes 1-10 up to 2 min, minutes 10-20 up to 2.3 min, minutes 20-30 up to 3.8 min (the cheap ladder runs out around minute 22), minutes 30-60 up to 8 min, minutes 60-120 up to 12 min, then 20 min near the last rod. The user's lists put the first income levels at 500 / 1K / 5K, not 25 to 50, so the first minutes are slower than the 25-buys-per-minute opening of v4. Region 8 (100,000 m) at about 50 min (v4: 1 h 42): the user's pond list (500, 1K, 10K, 50K, 100K, 1M ...) makes Reach cheap, so the pond Reach per second was lowered (levels 1-15: 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 75, 150, 500, 2,500, 8,000; was 5 to 15,000) and pond levels 12-15 cost more than the user's last four (15B, 150B, 1.5T, 15T instead of 5B to 100B) to hold region 12 at about 3 h 40 and region 16 at about 8 h 15 (v4: 3 h 52 and 8 h 24). Rods 14 and 15 and Hook levels 16 and 17 were also cheapened to fill minutes 20-30. Flat Reach from rewards is still about a third of Reach by region 8.

Pacing v6 (2026-12-21, cut early waits): only free levers moved (income 9-100, rods 11-27, hook 12-20, slots 8-14, all by a price-ladder optimiser fed with the sim cash curve). Longest wait between buys, seeds 1-3: 1-10 min 75-98 s, 10-20 min 65-131 s, 20-30 min 57-115 s, 30-60 min 186-265 s, 60-120 min 400-494 s. Region 5/8/12/16 at 8-10 min / 51-56 min / 3.5 h / 7.8 h; last rod 12-14 h. Reason the 45-60 s goal is missed: income is a staircase (region unlocks), and the user's fixed pond prices cost more than 50 s of income in minutes 6-11.

Pacing v7 (2026-12-21, user: fewer buys in minutes 2-10, the first 120 s unchanged). Coin lumps after minute 2 made bursts of 10-18 buys in one second, so:
- Reach only, no coins: catch10, rare10, disc10, income1k, income10k, slots5, earn1m, depth1000, depth2500, depth10000 (depth250 and depth25000+ keep 300 s of income).
- Daily quest x2 coin boosts: 600 s and 900 s become 300 s (they ran through minutes 2-15).
- Hook levels 9-13: 2.5M, 4M, 5M, 6.5M, 7.5M (were 75K, 200K, 500K, 2.5M, 4M).
- Rods 7-11: Fiberglass 250K, Seaglass 2.5M, Carbon 5M, Coral 7.5M, Tidecaller 10M (were 50K, 100K, 200K, 500K, 4M). Steps stay within 1.3-10x.
- Not touched: anything bought before 120 s in any seed (hook 1-8, rods 1-6, income 1-8), tank slots, pond, water and plants.

Playtest bot, seeds 1-20, median (optimal / cheapest_first): buys in 0-2 min identical row for row; buys in 2-10 min 38 / 37.5 -> 26 / 25.5 (-32%); median largest one-second burst 10 / 9.5 -> 5 / 5.5; region 5 7:44 / 7:59 -> 8:23 / 9:23; region 8 51:24 / 55:41 -> 53:40 / 57:51; region 12 3:31 / 3:44 -> 3:28 / 3:46; region 16 7:52 -> 7:50 (optimal); longest wait before minute 30 at most 2:18. Check: `python out/playtests/pacing_v7_check.py out/playtests_before_v7 out/playtests`. Bursts over 6 buys remain only when epic1 / legend1 / mythic1 / income100 / depth250 complete after second 120 (they pay seconds of current income and also complete before 120 in other runs, so their Config cannot change); a `maxCoins` cap in `Progress.rewardCoins` would fix them.

Bag cap: `Economy.bag.max = 500` fish outside the tank (saves stay far under 4 MB).

Why rods are cheap after region 7: rods give luck only and the pond level (`Economy.pond`) is the real Reach gate. Weekly quests were made week-long (10 / 25 Shiny, 50 / 150 Legendary-class goals, 1 h at the pond): a new player finished the old ones in 30 minutes and got an hour of 2x Reach.

Two players are simulated, because a click now catches any fish on screen. One waits for all 8 fish and clicks the best. The other takes the best of 3. Run either with `lune run tools/simulate_economy.luau <seed> 8` or `3`. The sim prints `longest wait between buys: minute 1 to 30 X s; after minute 30 Y min` at the end.

| Region | First catch (8 fish) | First catch (3 fish) |
|---|---|---|
| Coral Cove | start | start |
| Kelpwood Forest | 2 min (1 min to 2 min) | 2 min (1 min to 2 min) |
| Sapphire Reef | 2 min (2 min to 2 min) | 2 min (2 min to 2 min) |
| Sunken Shipwreck | 4 min (4 min to 4 min) | 4 min (4 min to 4 min) |
| Twilight Waters | 8 min (8 min to 8 min) | 8 min (8 min to 8 min) |
| Midnight Trench | 18 min (14 min to 20 min) | 18 min (14 min to 18 min) |
| Abyssal Kingdom | 26 min (24 min to 30 min) | 28 min (24 min to 28 min) |
| The Forgotten Deep | 50 min (48 min to 54 min) | 54 min (50 min to 54 min) |
| Magma Rift | 1 h 38 (1 h 30 to 1 h 42) | 1 h 42 (1 h 42 to 1 h 50) |
| Glacier Depths | 2 h 12 (2 h 06 to 2 h 16) | 2 h 30 (2 h 14 to 2 h 36) |
| Lost Atlantis | 2 h 44 (2 h 34 to 2 h 50) | 2 h 52 (2 h 48 to 3 h 10) |
| Boneyard Abyss | 3 h 40 (3 h 32 to 3 h 44) | 4 h 22 (3 h 36 to 4 h 28) |
| Dragon Trench | 4 h 18 (4 h 10 to 4 h 22) | 4 h 58 (4 h 14 to 5 h 06) |
| Thunder Fjord | 5 h 06 (4 h 44 to 5 h 10) | 5 h 52 (5 h 10 to 6 h 02) |
| Starfall Rift | 6 h 20 (5 h 58 to 6 h 24) | 7 h 04 (6 h 22 to 7 h 14) |
| The Dreaming Void | 8 h 16 (7 h 54 to 8 h 20) | 9 h 01 (8 h 18 to 9 h 10) |

Rows 8 to 16 are from the 16-region run. The sim also backfills the deepest region while it is not complete.

1M coins earned in total at about 4 min.

Every purchase of a run is in `out/timeline_<seed>.csv` (with the income per second at the moment of the buy).

Read: Reach (training x rod) gates each region, and coins gate the rods, water and plants. After hour 3 the remaining goals are collecting and income levels. Pacing is a hypothesis until real playtests.
