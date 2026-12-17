# Economy

Single currency: coins. Constants: `src/shared/Config/Economy.luau`. Formulas: `src/shared/Util/Formulas.luau`.

## Formulas
| Name | Formula | Constants |
|---|---|---|
| Upgrade cost | `niceRound(base * growth^level)` (2 significant figures, last digit 0 or 5) | reel 25/2.8 (max 10), income 50/2.1 (max 50, +10% each) |
| Tank capacity | start 3 slots, +1 per upgrade; `niceRound(300 * 2^n)`, n = upgrades bought, max 25 (28 slots): 300, 600, 1.2K, 2.4K, 4.8K, 9.6K, 19K, 38K, 77K, 150K ... 10B | `upgrades.pens`, `startingPens` |
| Water (tank color) | 8 tiers, `niceRound(2K * 15^n)` (tier 1 at ~5 min, then about one tier per region); tier adds +0.10 / 0.25 / 0.45 / 0.75 / 1.1 / 1.6 / 2.5 to the coin multiplier | `Config/Aquarium.water`, `upgrades.water` |
| Plants | 7 tiers, `niceRound(5K * 15^n)` (tier 1 at ~8 min); tier multiplies cast luck by 1.05 / 1.12 / 1.2 / 1.3 / 1.45 / 1.65 | `Config/Aquarium.plants`, `upgrades.plants` |
| Region award | every Normal non-Secret animal of a region found: +2% coins forever; its Secret too: +3% more | `Aquarium.regionBonus` |
| Rods | fixed list in `Economy.rods` (14) | Twig 0, Bamboo 100, Driftwood 600, Fiberglass 2.5K, Seaglass 10K, Carbon 35K, Coral 100K, Tidecaller 250K, Pearl 2M, Storm 50M, Abyssal 4B, Kraken 200B, Leviathan 10T, Trident 200T; luck 1-6; train 1 / 1.5 / 2 / 3 / 4 / 5.5 / 7 / 9 / 14 / 30 / 70 / 160 / 400 / 1000 |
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
| Animal income | `round(species.baseIncome * rarity * mutation * size)`, at least 1, then `* variant` (Normal 1, Shiny 3, Prismatic 10): always a whole number. `species.baseIncome = income.rarity[r] * income.region[i]` (tests check every species) | `Economy.income`. Rarity: Common 1, Uncommon 2, Rare 3, Epic 4, Legendary 5, Mythic 6 (Prismatic Mythic 60/s in Coral Cove), Secret 20. Region: 1 / 2 / 6 / 25 / 120 / 600 / 3000 / 15000. A region's Secret loses to an Epic 3 regions deeper and a Common 4 regions deeper |
| Player income | `sum(placed) * (1 + 0.1 * incomeLevel) * (1 + water.coins + regionAwards)` | `AnimalStats.coinMult` |
| Accrued | `rate * max(0, now - last)` | |
| Offline | `rate * 0.5 * clamp(now - lastLogout, 0, 8h)` | |

## Faucets and sinks
Faucets: placed-animal income, offline income, quests, milestones, achievements, selling spares.
Sinks: rods, reel, income, tank slots (the long-term sink), water and plants (one tier roughly per region, 10-40 min of income each from the mid game on), potions.

## Precision
Luau numbers are doubles: integers exact to 2^53 (~9e15), max ~1.8e308. Soft design cap ~1e33 ("Dc").
Display via `NumberFormat.short` (floors, never rounds up). Values under 10 keep decimals ("2.5", "0.25") and a positive value never reads "0" (smallest shown: "0.01").

## Simulation
`lune run tools/simulate_economy.luau [seed]` plays a greedy always-active player against the real config and RNG, printing every buy in the first hour, rods / water / plants after that, checkpoints at 5, 15, 30, 45, 60 min and 2-200 h (coins held and lifetime earned), and the first-catch and completion time of each region. Writes `out/economy.csv`.

### Results (seeds 1-3, 2026-12-16, v2.4 whole-number income)
Player model: active nonstop; in each 2-minute cycle fishes first, then trains the last 40% while a region is out of reach; buys the cheapest affordable upgrade (rod, reel, slot, income, water, plants); earns region awards and milestone luck. Region choice (`settings.region`): every 4th cast goes to the shallowest region not yet complete. Prices use `niceRound`. Not modelled: boosts, quest and milestone coins, offline income, shines.

| Time | Coins | Earned | Income/s | Reach | Best region | Rod | Slots | Water / Plants | Species |
|---|---|---|---|---|---|---|---|---|---|
| 5 min | 1.4K | 10K | 49 | 195 m | Coral Cove | Driftwood | 6 | 1 / 0 | 6/64 |
| 15 min | 8.9K | 84K | 182 | 915 m | Coral Cove | Seaglass | 9 | 1 / 1 | 8/64 |
| 30 min | 41K | 406K | 546 | 2.7K m | Kelpwood Forest | Carbon | 11 | 2 / 2 | 13/64 |
| 45 min | 156K | 1.02M | 918 | 4.8K m | Kelpwood Forest | Coral | 13 | 2 / 2 | 16/64 |
| 1 h | 114K | 1.98M | 1.12K | 8K m | Kelpwood Forest | Tidecaller | 14 | 2 / 2 | 16/64 |
| 2 h | 610K | 10.6M | 4.14K | 21K m | Sapphire Reef | Pearl | 16 | 3 / 3 | 24/64 |
| 5 h | 20M | 149M | 27.7K | 82K m | Sunken Shipwreck | Pearl | 20 | 4 / 4 | 32/64 |
| 10 h | 573M | 2.18B | 335K | 283K m | Twilight Waters | Storm | 24 | 5 / 5 | 40/64 |
| 25 h | 14B | 57B | 1.38M | 1.42M m | Twilight Waters | Abyssal | 28 | 6 / 6 | 40/64 |
| 100 h | 2.75T | 7T | 62M | 16M m | Abyssal Kingdom | Kraken | 28 | 7 / 6 | 56/64 |
| 200 h | 17.9T | 46T | 160M | 50M m | The Forgotten Deep | Leviathan | 28 | 7 / 6 | 59/64 |

First hour (seed 1): first buy (reel, 25) at 12 s; 27 buys in the first 15 min. Rods: Bamboo 0.4 min, Driftwood 1.8 min, Fiberglass 6 min, Seaglass 13 min, Carbon 23 min, Coral 38 min, Tidecaller 50 min, Pearl (2M, the first price past 300K) 2 h. Lifetime coins pass 1M at 45-55 min across seeds.

First catch per region (seeds 1-3): Kelpwood 14-16 min, Sapphire Reef 1.23-1.3 h, Shipwreck 3.9-4 h, Twilight 7-7.5 h, Midnight Trench 24.8-26.7 h, Abyssal Kingdom 63-65 h, Forgotten Deep 191-200 h.
Targets: first buy under 30 s, region 2 at 15-20 min, about 1M coins earned by 1 h, region 3 at 1-1.3 h, region 5 at 6-8 h, the last at 100 h or more. All met (Kelpwood lands 14 min on one seed).

Read: reach (training x rod) gates each region; rods and water/plants are the coin gates. Prices are cheap in the first hour and steepen from region 3 (Pearl 2M, then each rod 25-50x the last). Pacing is a hypothesis until real playtests.
