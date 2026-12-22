# Economy

Single currency: coins. Constants: `src/shared/Config/Economy.luau`. Formulas: `src/shared/Util/Formulas.luau`.

## Gold tables
Current values, generated from `Config/Economy.luau`. Edit prices there. Both times are simulator medians, explained under Results.

### Income per animal (coins/s, Normal quality, Normal size)
| Region | 1st (cheapest) | 2nd | 3rd | 4th | 5th | 6th | 7th | 8th (rarest) |
|---|---|---|---|---|---|---|---|---|
| Coral Cove | 2 | 3 | 5 | 15 | 20 | 30 | 45 | 100 |
| Kelpwood Forest | 15 | 18 | 25 | 35 | 40 | 60 | 120 | 300 |
| Sapphire Reef | 40 | 45 | 60 | 90 | 100 | 150 | 300 | 750 |
| Sunken Shipwreck | 110 | 135 | 190 | 260 | 300 | 450 | 900 | 2,250 |
| Twilight Waters | 400 | 450 | 600 | 900 | 1,000 | 1,500 | 3,000 | 7,500 |
| Midnight Trench | 1,100 | 1,350 | 1,900 | 2,600 | 3,000 | 4,500 | 9,000 | 22,500 |
| Abyssal Kingdom | 4,000 | 4,500 | 6,000 | 9,000 | 10,000 | 15,000 | 30,000 | 75,000 |
| The Forgotten Deep | 15,000 | 18,000 | 25,000 | 35,000 | 40,000 | 60,000 | 120,000 | 300,000 |
| Magma Rift | 50,000 | 60,000 | 85,000 | 120,000 | 135,000 | 200,000 | 400,000 | 1,000,000 |
| Glacier Depths | 150,000 | 180,000 | 250,000 | 350,000 | 400,000 | 600,000 | 1,200,000 | 3,000,000 |
| Lost Atlantis | 500,000 | 600,000 | 850,000 | 1,200,000 | 1,350,000 | 2,000,000 | 4,000,000 | 10,000,000 |
| Boneyard Abyss | 1,500,000 | 1,800,000 | 2,500,000 | 3,500,000 | 4,000,000 | 6,000,000 | 12,000,000 | 30,000,000 |
| Dragon Trench | 5,000,000 | 6,000,000 | 8,500,000 | 12,000,000 | 13,500,000 | 20,000,000 | 40,000,000 | 100,000,000 |
| Thunder Fjord | 15,000,000 | 18,000,000 | 25,000,000 | 35,000,000 | 40,000,000 | 60,000,000 | 120,000,000 | 300,000,000 |
| Starfall Rift | 50,000,000 | 60,000,000 | 85,000,000 | 120,000,000 | 135,000,000 | 200,000,000 | 400,000,000 | 1,000,000,000 |
| The Dreaming Void | 150,000,000 | 180,000,000 | 250,000,000 | 350,000,000 | 400,000,000 | 600,000,000 | 1,200,000,000 | 3,000,000,000 |

Edit these in `Config/Species.luau` (`baseIncome`). The user set regions 1 and 2 by hand (2026-12-20); regions 3 to 8 copy the shape of region 2. Regions 9 to 16 (roster v5) go on x3.3 then x3 per region, like 4 to 8: region 9 is set by hand, region 10 = region 8 x10, region 11 = region 9 x10, and so on. A region's Secret is still out-earned by the Epic 3 regions deeper and the Common 4 regions deeper (tests/config.spec.luau).

Each fish rolls four things on its own, and the income is multiplied by all of them:
- Tag (`Config/Grades.luau`, every fish has one): Good 1 (40%), Great 1.1 (25%), Super 1.25 (16%), Amazing 1.4 (10%), Unreal 1.6 (5.5%), Insane 1.8 (3%), Godly 2 (0.5%).
- Variant (`Config/Shines.luau`): Shiny 3, Radiant 5, Prismatic 10, Celestial 25, Cosmic 100.
- Size (`Config/Sizes.luau`): Tiny 0.75, Small 0.9, Normal 1, Big 1.2, Huge 1.5, Gigantic 3.
- Mutation (`Config/Mutations.luau`).

With 128 species that is 193,536 different fish.

### Rods (28 to buy)
Prices rebalanced 2026-12-20 (pacing v5): the user's list for Bamboo (100) and the late rods; Willow to Nautilus cheaper. `luck` is the number shown to the player; `real` is what the rolls use (the old x1 to x10 ladder). Rods give no Reach (the pond does). Times are the sim median of seeds 1-3.

| Rod | Price | Luck shown | Real luck | Bought |
|---|---|---|---|---|
| Twig Rod | free | x1 | x1 | start |
| Bamboo Rod | 100 | x5 | x1.1 | under 1 min |
| Willow Rod | 500 | x10 | x1.15 | under 1 min |
| Reed Rod | 2.5K | x15 | x1.2 | under 1 min |
| Cork Rod | 5K | x20 | x1.25 | under 1 min |
| Brass Rod | 10K | x25 | x1.3 | 2 min |
| Driftwood Rod | 25K | x30 | x1.35 | 2 min |
| Fiberglass Rod | 250K | x35 | x1.4 | 5 min |
| Seaglass Rod | 2.5M | x40 | x1.45 | 11 min |
| Carbon Rod | 5M | x45 | x1.5 | 13 min |
| Coral Rod | 7.5M | x50 | x1.75 | 13 min |
| Tidecaller Rod | 10M | x55 | x2 | 14 min |
| Pearl Rod | 5M | x60 | x2.25 | 8 min |
| Riptide Rod | 15M | x65 | x2.5 | 11 min |
| Storm Rod | 100M | x70 | x2.75 | 23 min |
| Nautilus Rod | 1B | x75 | x3 | 43 min |
| Abyssal Rod | 10B | x80 | x3.25 | 1 h 05 |
| Kraken Rod | 100B | x85 | x3.5 | 2 h 27 |
| Maelstrom Rod | 500B | x90 | x4 | 2 h 53 |
| Leviathan Rod | 1T | x95 | x4.5 | 3 h 19 |
| Trident Rod | 5T | x100 | x5 | 4 h 18 |
| Ember Rod | 10T | x150 | x5.5 | 4 h 45 |
| Glacier Rod | 50T | x200 | x6 | 5 h 40 |
| Atlantean Rod | 100T | x250 | x6.5 | 6 h 18 |
| Bone Rod | 250T | x300 | x7 | 6 h 52 |
| Dragonscale Rod | 500T | x350 | x7.5 | 7 h 43 |
| Stormforged Rod | 1Qa | x400 | x8 | 8 h 57 |
| Starlight Rod | 5Qa | x450 | x9 | 11 h 14 |
| Void Rod | 10Qa | x500 | x10 | 14 h 20 |

The 4 starter rods (Willow, Reed, Cork, Brass) fill the gap between Bamboo and Driftwood; rods 22 to 29 (Ember to Void) come after Trident. Rod Shop: rods you own can be equipped in any order (`EquipRod`, save key `rodEquipped`, schema 5).


### Tank slots
The user's list (2026-12-20): 1K, 10K, 50K, 100K, 500K, 1M, 2M, then x10 steps up to 100T (slot 18), 500T (slot 19) and 1Qa (slot 20). 20 slots at most (was 14).

| Slot | Price | Bought (sim median) |
|---|---|---|
| 4 | 1K | under 1 min |
| 5 | 10K | 2 min |
| 6 | 50K | 2 min |
| 7 | 100K | 3 min |
| 8 | 500K | 4 min |
| 9 | 1M | 4 min |
| 10 | 2M | 5 min |
| 11 | 20M | 12 min |
| 12 | 200M | 24 min |
| 13 | 2B | 49 min |
| 14 | 25B | 1 h 38 |
| 15 | 250B | 2 h 43 |
| 16 | 3T | 3 h 52 |
| 17 | 30T | 5 h 21 |
| 18 | 100T | 6 h 24 |
| 19 | 500T | 7 h 57 |
| 20 | 1Qa | 9 h 12 |

### Income upgrade ("Aquarium Ads", +5% each, 100 levels)
Fixed `prices` list, the user's first 20 prices (2026-12-20): 500, 1K, 5K, 10K, 25K, 100K, 500K, 1M, then x2-2.5 per level to 10B at level 20; levels 21-100 grow x1.3 to x1.45 per level (the grind).

| Level | Price | Bought (sim median) |
|---|---|---|
| 1 | 500 | under 1 min |
| 2 | 1K | under 1 min |
| 3 | 5K | under 1 min |
| 4 | 10K | 2 min |
| 5 | 25K | 2 min |
| 6 | 100K | 3 min |
| 7 | 500K | 4 min |
| 8 | 1M | 4 min |
| 9 | 2M | 5 min |
| 10 | 5M | 8 min |
| 11 | 10M | 9 min |
| 12 | 25M | 14 min |
| 13 | 50M | 17 min |
| 14 | 100M | 22 min |
| 15 | 250M | 26 min |
| 16 | 500M | 33 min |
| 17 | 1B | 41 min |
| 18 | 2.5B | 49 min |
| 19 | 5B | 53 min |
| 20 | 10B | 58 min |
| 25 | 40B | 1 h 46 |
| 30 | 150B | 2 h 33 |
| 40 | 2.5T | 3 h 45 |
| 50 | 50T | 5 h 35 |
| 60 | 1Qa | 8 h 40 |
| 70 | 30Qa | 19 h 29 |
| 80 | 850Qa | 101 h 58 |
| 90 | 30Qi | not in 10 h |
| 100 | 1000Qi | not in 10 h |

Level 100 costs 1Sx (1e21). The display uses suffixes (K M B T Qa Qi Sx Sp Oc No Dc).

### Fishing Hook (`reel` in code, 20 levels: fish swim by 5% more often each, new hook color)
| Level | Price | Bought (sim median) |
|---|---|---|
| 1 | 25 | under 1 min |
| 2 | 100 | under 1 min |
| 3 | 500 | under 1 min |
| 4 | 2.5K | under 1 min |
| 5 | 4K | under 1 min |
| 6 | 5K | under 1 min |
| 7 | 15K | 2 min |
| 8 | 30K | 2 min |
| 9 | 2.5M | 9 min |
| 10 | 4M | 11 min |
| 11 | 5M | 12 min |
| 12 | 6.5M | 12 min |
| 13 | 7.5M | 12 min |
| 14 | 5M | 8 min |
| 15 | 15M | 10 min |
| 16 | 25M | 14 min |
| 17 | 75M | 17 min |
| 18 | 400M | 30 min |
| 19 | 1B | 38 min |
| 20 | 2B | 47 min |

### Pond (16 levels, one per region; `Economy.pond`, upgrade id `train`)
Rods no longer give Reach (2026-12-20): the pond level does. Level n is the pond of region n + 1; each level raises Reach per second. Prices are the user's list for levels 1-11 (500, 1K, 10K, 50K, 100K, 1M, 5M, 10M, 50M, 100M, 1B); levels 12-15 are 15B, 150B, 1.5T, 15T (my extension: the user said to keep scaling). Reach per second was lowered so cheap Reach does not open the regions too fast.

| Level | Price | Reach/s | Bought (sim median) |
|---|---|---|---|
| 0 | 0 | 1 | start |
| 1 | 500 | 5 | under 1 min |
| 2 | 1K | 10 | under 1 min |
| 3 | 10K | 15 | 1 min |
| 4 | 50K | 20 | 2 min |
| 5 | 100K | 25 | 3 min |
| 6 | 1M | 30 | 4 min |
| 7 | 5M | 35 | 7 min |
| 8 | 10M | 40 | 9 min |
| 9 | 50M | 45 | 17 min |
| 10 | 100M | 50 | 19 min |
| 11 | 1B | 75 | 36 min |
| 12 | 15B | 150 | 1 h 13 |
| 13 | 150B | 500 | 2 h 30 |
| 14 | 1.5T | 2500 | 3 h 28 |
| 15 | 15T | 8000 | 4 h 52 |

### Water and plants
| Look | Type | Price | Effect (total) | Bought (sim median) |
|---|---|---|---|---|
| Lagoon Blue | Water | 1K | +10% coins | under 1 min |
| Tropical Teal | Water | 5K | +25% coins | under 1 min |
| Seagrass | Plants | 1K | +5% luck | under 1 min |
| Kelp Patch | Plants | 5K | +10% luck | under 1 min |
| Coral Pink | Water | 15K | +50% coins | 2 min |
| Deep Sapphire | Water | 35K | +75% coins | 2 min |
| Twilight Violet | Water | 65K | +100% coins | 2 min |
| Soft Coral | Plants | 15K | +20% luck | 2 min |
| Sea Anemones | Plants | 35K | +30% luck | 2 min |
| Glow Coral Reef | Plants | 65K | +50% luck | 2 min |
| Bioluminescent | Water | 100K | +150% coins | 3 min |
| Ancient Garden | Plants | 100K | +75% luck | 3 min |
| Golden Abyss | Water | 500K | +250% coins | 4 min |

### Rarity mix and chances (luck x1; the user's chart, 2026-12-21)
Each region has 8 animals; the counts are the user's chart (totals C 6, U 8, R 10, E 20, L 33, M 32, S 19). No Mythic before region 5, no Secret before region 8, no Legendary in region 16. Species keep their income: rarities follow income rank inside each region (the best earner is the rarest). Secrets are about their share of the 8 animals, tuned down: count / 8 x 0.8, so 1 Secret = 10% of catches, 2 = 20%, 3 = 30%, 4 = 40% (user call), cheaper Secrets a little more often. The other tiers keep roughly the old per-rank chances (40 / 26.9 / 16 / 9 / 4 / 2.5 / 1.5 / 0.1 %), reshaped so no tier is more common than a cheaper one (Secret excepted). Species weight in `Config/Eggs` = its chance; rarityWeights = the sum per tier.

| Region | C | U | R | E | L | M | S | Tier chances C / U / R / E / L / M / S (%) | Each Secret |
|---|---|---|---|---|---|---|---|---|---|
| 1 CoralCove | 3 | 2 | 1 | 1 | 1 | 0 | 0 | 82.9 / 13 / 2.5 / 1.5 / 0.1 / - / - | - |
| 2 KelpwoodForest | 2 | 2 | 2 | 1 | 1 | 0 | 0 | 66.9 / 25 / 6.5 / 1.5 / 0.1 / - / - | - |
| 3 SapphireReef | 1 | 2 | 2 | 2 | 1 | 0 | 0 | 45 / 37.9 / 13 / 4 / 0.1 / - / - | - |
| 4 SunkenShipwreck | 0 | 1 | 2 | 3 | 2 | 0 | 0 | - / 45 / 38.5 / 14.9 / 1.6 / - / - | - |
| 5 TwilightWaters | 0 | 1 | 1 | 3 | 2 | 1 | 0 | - / 40 / 30 / 25.9 / 4 / 0.1 / - | - |
| 6 MidnightTrench | 0 | 0 | 1 | 3 | 3 | 1 | 0 | - / - / 50 / 42 / 7.9 / 0.1 / - | - |
| 7 AbyssalKingdom | 0 | 0 | 1 | 2 | 4 | 1 | 0 | - / - / 45 / 40 / 14.9 / 0.1 / - | - |
| 8 ForgottenDeep | 0 | 0 | 0 | 2 | 4 | 1 | 1 | - / - / - / 60.2 / 28.4 / 1.4 / 10 | TheForgottenOne 10% (1 in 10) |
| 9 MagmaRift | 0 | 0 | 0 | 1 | 4 | 2 | 1 | - / - / - / 45 / 40 / 5 / 10 | MoltenIfrit 10% (1 in 10) |
| 10 GlacierDepths | 0 | 0 | 0 | 1 | 3 | 3 | 1 | - / - / - / 45 / 40 / 5 / 10 | Ymir 10% (1 in 10) |
| 11 LostAtlantis | 0 | 0 | 0 | 1 | 2 | 3 | 2 | - / - / - / 40 / 34 / 6 / 20 | Scylla 12% (1 in 8), TritonKing 8% (1 in 12) |
| 12 BoneyardAbyss | 0 | 0 | 0 | 0 | 2 | 4 | 2 | - / - / - / - / 50 / 30 / 20 | NecroKraken 12% (1 in 8), ReaperOfTheDeep 8% (1 in 12) |
| 13 DragonTrench | 0 | 0 | 0 | 0 | 2 | 4 | 2 | - / - / - / - / 50 / 30 / 20 | ElderSeaDragon 12% (1 in 8), Bahamut 8% (1 in 12) |
| 14 ThunderFjord | 0 | 0 | 0 | 0 | 1 | 4 | 3 | - / - / - / - / 36 / 34 / 30 | Fenrir 13% (1 in 8), StormRoc 10% (1 in 10), Jormungandr 7% (1 in 14) |
| 15 StarfallRift | 0 | 0 | 0 | 0 | 1 | 4 | 3 | - / - / - / - / 36 / 34 / 30 | StarPegasus 13% (1 in 8), GalaxyWhale 10% (1 in 10), Ryujin 7% (1 in 14) |
| 16 DreamingVoid | 0 | 0 | 0 | 0 | 0 | 4 | 4 | - / - / - / - / - / 60 / 40 | VoidWatcher 13% (1 in 8), ElderKraken 11% (1 in 9), Leviathan 9% (1 in 11), TheDreamer 7% (1 in 14) |

Luck (`Genetics.rarityEntries`): a tier that is at most 15% of a region's catches gets the full luck multiplier; the region's top tier always gets luck, but at most x2 once it is more than 15% (deep Secrets). Bulk tiers get none, so Common never vanishes. A tier is announced to the server only where it is at most 5% of the region's catches (`HatchService`), so deep Secrets (10-40%) are not announced. Regions 1-7 have no Secret: their completion needs their top animal (0.1% in regions 1-3 and 5-7), and they give no Secret award. The first Secret found in a region pays the Secret award once. The odds panel reads the same table.

## Formulas
| Name | Formula | Constants |
|---|---|---|
| Upgrade cost | `niceRound(base * growth^level)` (second digit 0 or 5, the rest 0: 15K, 20K, 250K), or a fixed `prices` list | income: fixed list of 100 prices (25 ... 75T, see table); Fishing Hook fixed, 20 levels: 25, 100, 500, 2.5K, 4K, 5K, 15K, 30K, 2.5M, 4M, 5M, 6.5M, 7.5M, 9.5M (Pacing v7), 15M, 25M, 75M, 400M, 1B, 2B |
| Tank capacity | start 3 slots, +1 per upgrade, at most 20. Fixed prices: 1K, 10K, 50K, 100K, 500K, 1M, 2M, 20M, 200M, 2B, 25B, 250B, 3T, 30T, 100T, 500T, 1Qa | `upgrades.pens.prices`, `startingPens` |
| Water (tank color) | 8 tiers, fixed prices: 1K, 5K, 15K, 35K, 65K, 100K, 500K; tier adds +0.10 / 0.25 / 0.50 / 0.75 / 1 / 1.5 / 2.5 to the coin multiplier | `Config/Aquarium.water`, `upgrades.water.prices` |
| Plants | 7 tiers, fixed prices: 1K, 5K, 15K, 35K, 65K, 100K; tier multiplies cast luck by 1.05 / 1.1 / 1.2 / 1.3 / 1.5 / 1.75 | `Config/Aquarium.plants`, `upgrades.plants.prices` |
| Pond | 16 levels, price and Reach per second per level in `Economy.pond` (table above); region timing is held by these prices | `upgrades.train` |
| Region award | every Normal non-Secret animal of a region found: +2% coins forever and +500 m Reach once; its Secret too (regions 8-16; 1-7 have none): +3% more and +1,000 m Reach once | `Aquarium.regionBonus` |
| Rods | fixed list in `Economy.rods` (29), luck only, no Reach. Prices (user list 2026-12-20): 0, 100, 500, 2.5K, 5K, 10K, 25K, 50K, 100K, 200K, 500K, 1.5M, 5M, 15M, 100M, 1B, 10B, 100B, 500B, 1T, 5T, 10T, 50T, 100T, 250T, 500T, 1Qa, 5Qa, 10Qa. Shown luck x1, then x5 to x95 by 5, then x100 to x500 by 50; `real` (old 1 to 10 ladder) is what rolls use, so odds did not change | `Economy.rods` |
| Reach | starts 0 m; `Economy.pond[level].reach` per second at the AFK pond (a new player gains 1 m/s) | `Economy.pond` |
| Region fished | the one you look at; the deepest unlocked by default | drag or W / S under water |
| Region | deepest `Config/Eggs` entry with `minDepth <= depth` (user's list) | 0 / 250 / 1,000 / 2,500 / 10,000 / 25,000 / 50,000 / 100,000 m |
| Cast luck | `clamp((1 + zoneFrac) * rod.real, 1, 15)` (rod.luck is the bigger number shown), then x plants (1-1.65), x timing grade (1-2) x luck boost (2) x luck charms (1.5, 2) x collection luck | zoneFrac = progress through the region, 0..1 |
| Collection luck | `1 + claimed milestones + claimed achievements` (no per-discovery luck) | `Economy.milestones`, `Config/Quests` |
| Shine | Shiny 1/100 (x3 income), Prismatic 1/1000 (x10 income), both x timing grade | `Config/Shines` |
| Milestones | every 5 unique discoveries (species x variant), forever; hand-claimed; +1% luck each, plus coins (250 / 1K / 5K / 25K / 100K / 500K / 2.5M), titles, a decoration, a hook, and flat Reach on every one (see Flat Reach) | `Economy.milestones` |
| Boosts | 2x luck / 2x coins; time stacks | potions cost Robux only |
| Quests | coin rewards = `coinSeconds` of current income, at least `minCoins` (`Progress.rewardCoins`). Bands: daily 120-180 s (floor 50-100), weekly 600-1200 s (floor 250-500), achievements 120-600 s (floor 50-500), login streak day 1 60 s .. day 7 a 2x coin boost of 600 s plus 2x luck 30 min. A 2x coin boost of s seconds counts as s seconds of income. One-purchase weeklies (upgrade aquarium, buy water/plants) give 2x luck, not gold. Big achievements give luck, titles and decorations. `tests/config.spec.luau` caps each kind. Coin-earning goals use `goalSeconds` (10 min / 30 min / 5 h of current income, at least the fixed `goal`; `Progress.questTarget`); the streak resets on a missed day | `Config/Quests` |
| Time between fish | `2.2 * 0.9^reelLevel` s after a first burst of 4; each takes 8 s to cross | `fishing.swim` |
| Free item (lake floor) | every 3,600 s per player: boost 35% (2x luck, coins or Reach, 10 min), Reach 30% (180 s of training), coins 25% (600 s of income, at least 500), egg 10% (best region, at least Shiny) | `Economy.pickup` |
| Pond minigame | a new one 15 to 21 s after the last | `Economy.training` |
| Animal income | `round(species.baseIncome * rarity * mutation * size)`, at least 1, then `* variant`: always a whole number. Income climbs with rarity inside a region, and each animal earns more than the same rarity one region up (tests check both) | `baseIncome` in `Config/Species.luau`, table above |
| Daily rewards | 7-day week, then it starts over: 2x luck 10 min; coins (5 min of income, at least 500); 2x Reach 15 min; 1 Super Lucky Cast; coins (10 min, at least 1K); 3x Reach 10 min; day 7: 2x luck and Reach 30 min, 2x coins 10 min, 3 Super Lucky Casts | `Quests.streak` |
| Player income | `sum(placed) * (1 + 0.1 * incomeLevel) * (1 + water.coins + regionAwards)` | `AnimalStats.coinMult` |
| Accrued | `rate * max(0, now - last)` | |
| Offline | `rate * 0.25 * clamp(now - max(lastLogout, lastCollect), 0, 8h)`: at most 2 h of income per return | `Economy.offline` |

## Selling fish
`Formulas.sellPrice(income) = max(Economy.sell.min, niceRound(income * Economy.sell.seconds))`, with `sell = { seconds = 1.5, min = 5 }` (user call 2026-12-20: "a little more than its per-second amount"). `income` is the fish's own income (tag, variant, size, mutation), not the player's total. Sold from the hatch (SELL before OK), My Fish, and in bulk with SELL n EXTRA or the sell stand (`SellExcess` = `Formulas.sellAll`: a bag fish when the tank has a fish, it earns less than the weakest tank fish, and the tank is full or a better copy of its species and variant exists; tank fish are never sold in bulk).

Why so small: a fish in the tank earns its sale price back in 1.5 s, so keeping a fish always beats selling it, and selling can never fund progress. It only turns a fish you have no room for into pocket change. In the sim selling earns well under 0.1% of all coins.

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
### Launch check (2026-12-21, after pacing v7, the new rarity mix and the Prismatic Egg)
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
- Weekly quests that need a deep region: `wmythic` (40 Mythic or better) cannot be finished before region 8 (Mythic is 0.1% of catches in regions 5-7, 11.4% Mythic+ from region 8: about 350 catches there); `wlegend` (150 Legendary or better) needs region 7+ to be practical. The weekly pick has no region gate, so a first-week player can get both.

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

### Results (seeds 1-3, medians and range, 2026-12-20, pacing v5)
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

Two players are simulated, because a click now catches any fish on screen. One waits for all 8 fish and clicks the best. The other takes the best of 3. Run either with `lune run tools/simulate_economy.luau <seed> 8` or `3`. The times per purchase are in "Gold tables" above (medians of seeds 1-3). The sim prints `longest wait between buys: minute 1 to 30 X s; after minute 30 Y min` at the end.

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
