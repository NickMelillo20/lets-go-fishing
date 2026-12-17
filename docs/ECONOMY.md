# Economy

Single currency: coins. Constants: `src/shared/Config/Economy.luau`. Formulas: `src/shared/Util/Formulas.luau`.

## Formulas
| Name | Formula | Constants |
|---|---|---|
| Upgrade cost | `niceRound(base * growth^level)` (2 significant figures, last digit 0 or 5) | reel 25/2.6 (max 10), income 40/1.85 (max 50, +10% each) |
| Tank capacity | start 3 slots, +1 per upgrade; `niceRound(300 * 1.9^n)`, n = upgrades bought, max 25 (28 slots): 300, 570, 1.1K, 2.1K, 3.9K, 7.4K, 14K, 27K, 51K, 97K ... 1.5B | `upgrades.pens`, `startingPens` |
| Water (tank color) | 8 tiers, `niceRound(1K * 14^n)` (tier 1 at ~5 min, then about one tier per region); tier adds +0.10 / 0.25 / 0.45 / 0.75 / 1.1 / 1.6 / 2.5 to the coin multiplier | `Config/Aquarium.water`, `upgrades.water` |
| Plants | 7 tiers, `niceRound(2.5K * 14^n)` (tier 1 at ~8 min); tier multiplies cast luck by 1.05 / 1.12 / 1.2 / 1.3 / 1.45 / 1.65 | `Config/Aquarium.plants`, `upgrades.plants` |
| Region award | every Normal non-Secret animal of a region found: +2% coins forever; its Secret too: +3% more | `Aquarium.regionBonus` |
| Rods | fixed list in `Economy.rods` (14) | Twig 0, Bamboo 75, Driftwood 400, Fiberglass 1.5K, Seaglass 6K, Carbon 20K, Coral 60K, Tidecaller 150K, Pearl 1.5M, Storm 50M, Abyssal 2B, Kraken 100B, Leviathan 5T, Trident 100T; luck 1-6; train 1 / 1.5 / 2 / 3 / 4 / 5.5 / 7 / 9 / 14 / 30 / 70 / 160 / 400 / 1000 |
| Reach | starts 20 m; `+ rod.train x 1` per second at the AFK pond (a new player gains 1 m/s) | `training.perSecond` |
| Cast depth | `reach * (0.7 + 0.3 * meter)` | meter 0..1 from the timing bar |
| Region | deepest `Config/Eggs` entry with `minDepth <= depth` | 0 / 1K / 11K / 60K / 170K / 1.5M / 8M / 50M m |
| Cast luck | `clamp((1 + zoneFrac) * rod.luck, 1, 15)`, then x plants (1-1.65), x timing grade (1-2) x luck boost (2) x luck charms (1.5, 2) x collection luck | zoneFrac = progress through the region, 0..1 |
| Collection luck | `1 + claimed milestones + claimed achievements` (no per-discovery luck) | `Economy.milestones`, `Config/Quests` |
| Shine | Shiny 1/100 (x3 income), Prismatic 1/1000 (x10 income), both x timing grade | `Config/Shines` |
| Milestones | every 5 unique discoveries (species x variant), forever; hand-claimed; +1% luck each, plus coins (250 / 1K / 5K / 25K / 100K / 500K / 2.5M), titles, a decoration, a hook | `Economy.milestones` |
| Boosts | 2x luck / 2x coins; time stacks | coin potions cost 600 s / 300 s of income (min 400) |
| Quests | coins = 300-600 s of income (daily), up to 3600 s (weekly); coin-earning goals use `goalSeconds` (10 min / 30 min / 5 h of current income, at least the fixed `goal`; `Progress.questTarget`); login streak 120-900 s or boosts; resets on a missed day | `Config/Quests` |
| Sell | `income * 60` per animal not placed and not locked | |
| Sink time | `min(5, 1 + depth/60) * 0.9^reelLevel` s, plus 5 s of aim time; holding S sinks 2.2x faster | `fishing.dive` |
| Animal income | `species.baseIncome * rarity * mutation * size * variant` | Coral Cove: Common 0.2 / 0.3, Uncommon 0.5, Rare 1, Epic 2, Legendary 3.5, Mythic 5 (Prismatic Mythic 50/s), Secret 15. Region multipliers 1 / 2.5 / 7.5 / 30 / 120 / 600 / 3000 / 15000 (x2.5-3 early, x4-5 from region 3). A region's Secret loses to an Epic 3 regions deeper and a Common 4 regions deeper |
| Player income | `sum(placed) * (1 + 0.1 * incomeLevel) * (1 + water.coins + regionAwards)` | `AnimalStats.coinMult` |
| Accrued | `rate * max(0, now - last)` | |
| Offline | `rate * 0.5 * clamp(now - lastLogout, 0, 8h)` | |

## Faucets and sinks
Faucets: placed-animal income, offline income, quests, milestones, achievements, selling spares.
Sinks: rods, reel, income, tank slots (the long-term sink), water and plants (one tier roughly per region, 10-40 min of income each from the mid game on), potions.

## Precision
Luau numbers are doubles: integers exact to 2^53 (~9e15), max ~1.8e308. Soft design cap ~1e33 ("Dc").
Display via `NumberFormat.short` (floors, never rounds up).

## Simulation
`lune run tools/simulate_economy.luau [seed]` plays a greedy always-active player against the real config and RNG, printing every buy in the first hour, rods / water / plants after that, checkpoints at 5, 15, 30, 45, 60 min and 2-200 h (coins held and lifetime earned), and the first-catch and completion time of each region. Writes `out/economy.csv`.

### Results (seeds 1-4, 2026-12-16, v2.3 first-hour loop)
Player model: active nonstop; in each 2-minute cycle fishes first, then trains the last 40% while a region is out of reach; buys the cheapest affordable upgrade (rod, reel, slot, income, water, plants); earns region awards and milestone luck. Region choice (`settings.region`): every 4th cast goes to the shallowest region not yet complete. Prices use `niceRound`. Not modelled: boosts, quest and milestone coins, offline income, shines.

| Time | Coins | Earned | Income/s | Reach | Best region | Rod | Slots | Water / Plants | Species |
|---|---|---|---|---|---|---|---|---|---|
| 5 min | 401 | 4.3K | 28 | 188 m | Coral Cove | Driftwood | 5 | 0 / 0 | 6/64 |
| 15 min | 2.7K | 54K | 142 | 908 m | Coral Cove | Seaglass | 9 | 1 / 1 | 8/64 |
| 30 min | 19K | 315K | 483 | 2.7K m | Kelpwood Forest | Carbon | 12 | 2 / 2 | 13/64 |
| 45 min | 65K | 895K | 942 | 5K m | Kelpwood Forest | Coral | 13 | 2 / 2 | 16/64 |
| 1 h | 1.5K | 1.93M | 1.36K | 8.4K m | Kelpwood Forest | Tidecaller | 15 | 3 / 2 | 16/64 |
| 2 h | 153K | 11M | 4.46K | 22.5K m | Sapphire Reef | Pearl | 18 | 3 / 3 | 24/64 |
| 5 h | 21.9M | 165M | 29.4K | 83K m | Sunken Shipwreck | Pearl | 22 | 4 / 4 | 32/64 |
| 10 h | 352M | 2.16B | 294K | 287K m | Twilight Waters | Storm | 26 | 5 / 5 | 40/64 |
| 25 h | 12B | 57B | 1.62M | 1.59M m | Midnight Trench | Abyssal | 28 | 7 / 6 | 46/64 |
| 100 h | 1.75T | 6.1T | 51.7M | 16.9M m | Abyssal Kingdom | Kraken | 28 | 7 / 6 | 56/64 |
| 200 h | 8.8T | 40T | 142M | 50M m | The Forgotten Deep | Leviathan | 28 | 7 / 6 | 61/64 |

First hour (seed 1): first buy (reel, 25) at 18 s; 28 buys in the first 15 min (one every ~30 s). Rods: Bamboo 0.8 min, Driftwood 2 min, Fiberglass 6.5 min, Seaglass 13 min, Carbon 22 min, Coral 33 min, Tidecaller 47 min, Pearl (1.5M, the first price past 300K) 1.8 h. Lifetime coins pass 1M at 47-60 min across seeds.

First catch per region (seeds 1-4): Kelpwood 14-19 min, Sapphire Reef 1.2-1.35 h, Shipwreck 3.85-4 h, Twilight 7-7.45 h, Midnight Trench 23-24.6 h, Abyssal Kingdom 60-61.6 h, Forgotten Deep 170-177 h.
Targets: region 2 at 15-20 min, about 1M coins earned by 1 h, region 3 at 1-1.3 h, region 5 at 6-8 h, the last at 100 h or more. All met (Kelpwood lands 14 min on one seed).

Read: reach (training x rod) gates each region; rods and water/plants are the coin gates. Prices are cheap in the first hour and steepen from region 3 (Pearl 1.5M, then each rod 25-50x the last). Pacing is a hypothesis until real playtests.
