# Economy

Single currency: coins. Constants: `src/shared/Config/Economy.luau`. Formulas: `src/shared/Util/Formulas.luau`.

## Formulas
| Name | Formula | Constants |
|---|---|---|
| Upgrade cost | `floor(base * growth^level)` | reel 200/2.6 (max 10), income 500/2.8 (max 50, +10% each) |
| Tank capacity | start 3 slots, +1 per upgrade; `round(1500 * 2.4^n)`, n = upgrades bought, max 25 (28 slots). Growth is steeper than 1.65 because income rises x5 per region; slot 25 lands around 23 h | `upgrades.pens`, `startingPens` |
| Water (tank color) | 8 tiers, `round(40K * 13^n)` (tier 1 at ~10 min, then roughly one tier per region); tier adds +0.10 / 0.25 / 0.45 / 0.75 / 1.1 / 1.6 / 2.5 to the coin multiplier | `Config/Aquarium.water`, `upgrades.water` |
| Plants | 7 tiers, `round(150K * 13^n)` (tier 1 at ~15 min); tier multiplies cast luck by 1.05 / 1.12 / 1.2 / 1.3 / 1.45 / 1.65 | `Config/Aquarium.plants`, `upgrades.plants` |
| Region award | every Normal non-Secret animal of a region found: +2% coins forever; its Secret too: +3% more | `Aquarium.regionBonus` |
| Rods | fixed list in `Economy.rods` | price 0 / 1.5K / 300K / 50M / 5B / 300B / 20T; luck 1-5.5; train 1 / 1.5 / 5 / 17 / 70 / 250 / 580 |
| Reach | starts 20 m; `+ rod.train x 0.03` per second at the AFK pond | `training.perSecond` |
| Cast depth | `reach * (0.7 + 0.3 * meter)` | meter 0..1 from the timing bar |
| Region | deepest `Config/Eggs` entry with `minDepth <= depth` | 0 / 50 / 300 / 2K / 12K / 80K / 500K / 3M m |
| Cast luck | `clamp((1 + zoneFrac) * rod.luck, 1, 15)`, then x plants (1-1.65), x timing grade (1-2) x luck boost (2) x luck charms (1.5, 2) x collection luck | zoneFrac = progress through the region, 0..1 |
| Collection luck | `1 + sum(discoveries) + claimed milestones + claimed achievements` | Normal +0.25%, Shiny +0.75%, Prismatic +2% per species; rewards in `Config/Milestones`, `Config/Quests` |
| Shine | Shiny 1/100 (x3 income), Prismatic 1/1000 (x10 income), both x timing grade | `Config/Shines` |
| Milestones | by unique discoveries: 5, 10, 15, 20, then every 10; hand-claimed; coins, luck, titles, decorations | `Config/Milestones` |
| Boosts | 2x luck / 2x coins; time stacks | coin potions cost 600 s / 300 s of income (min 400) |
| Quests | coins = 300-600 s of income (daily), up to 3600 s (weekly); coin-earning goals use `goalSeconds` (10 min / 30 min / 5 h of current income, at least the fixed `goal`; `Progress.questTarget`); login streak 120-900 s or boosts; resets on a missed day | `Config/Quests` |
| Sell | `income * 60` per animal not placed and not locked | |
| Sink time | `min(5, 1 + depth/60) * 0.9^reelLevel` s, plus 5 s of aim time; holding S sinks 2.2x faster | `fishing.dive` |
| Animal income | `species.baseIncome * rarity * mutation * size * variant` | base 1 to 15.6M. Per region: Common 1 / 1.5, Uncommon 3, Rare 6, Epic 12, Legendary 25, Mythic 60, Secret 200; x5 per region. A region's Secret (200) loses to an Epic 3 regions deeper (1500) and to a Common 4 regions deeper (625), even at Colossal size (600) |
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
`lune run tools/simulate_economy.luau [seed]` plays a greedy always-active player against the real config and RNG, printing every buy in the first 30 min, rods / water / plants after that, checkpoints from 5 min to 200 h, and the first-catch and completion time of each region. Writes `out/economy.csv`.

### Results (seeds 1-4, 2026-12-16, v2.2 slow-down)
Player model: active nonstop, trains 40% of the time while a region is out of reach, buys the cheapest affordable upgrade (rod, reel, slot, income, water, plants), earns region awards. Region choice (`settings.region`): every 4th cast goes to the shallowest region not yet complete. Not modelled: boosts, quest and milestone rewards, offline income, shines (all push pacing faster).

| Time | Coins | Income/s | Reach | Best region | Rod | Slots | Water / Plants | Species |
|---|---|---|---|---|---|---|---|---|
| 5 min | 8.46K | 121 | 25 m | Coral Cove | Bamboo | 5 | 0 / 0 | 6/64 |
| 30 min | 349K | 2.95K | 63 m | Kelpwood Forest | Fiberglass | 10 | 1 / 1 | 13/64 |
| 1 h | 4.32M | 16.2K | 171 m | Kelpwood Forest | Fiberglass | 13 | 2 / 2 | 16/64 |
| 2 h | 9.54M | 87K | 387 m | Sapphire Reef | Fiberglass | 15 | 3 / 3 | 24/64 |
| 5 h | 786M | 737K | 2.52K m | Sunken Shipwreck | Carbon | 19 | 4 / 4 | 32/64 |
| 10 h | 7.27B | 3.72M | 10.9K m | Sunken Shipwreck | Storm | 22 | 5 / 5 | 32/64 |
| 25 h | 506B | 90.6M | 97.8K m | Midnight Trench | Abyssal | 26 | 7 / 6 | 48/64 |
| 100 h | 176T | 2.49B | 1.54M m | Abyssal Kingdom | Leviathan | 28 | 7 / 6 | 56/64 |
| 200 h | 1.08Qa | 6.9B | 3M m | The Forgotten Deep | Leviathan | 28 | 7 / 6 | 61/64 |

Early game (seed 1): first buy (reel) at 1 min, then something every 1-3 min; Bamboo Rod 2 min, water tier 1 at 10 min, plants tier 1 at 15 min, Fiberglass Rod 24 min.

First catch per region (seeds 1-4): Kelpwood 23-29 min, Sapphire Reef 1.55-1.71 h, Shipwreck 4.25-4.36 h, Twilight 9.4-10.4 h, Midnight Trench 21.9-23.9 h, Abyssal Kingdom 57.7-59.5 h, Forgotten Deep 157.5-159.3 h.
Completion (all non-Secret animals, with region choice): Coral Cove 0.2-0.4 h, Kelpwood 0.55-1.2 h, Sapphire 1.95-2.45 h, Shipwreck 4.65-5.2 h, Twilight 9.6-11.3 h, Midnight 21.8-24.4 h, Abyssal 59-61 h, Forgotten Deep 195 h or later.
Targets: region 2 at 25-35 min, 3 at 1.5-2 h, 4 at 4-5 h, 5 at 9-12 h, the last at 150 h or more. All met (Kelpwood lands 23 min on one seed).

Read: reach (training x rod) gates each region; rods and water/plants are the coin gates. Picking a region lets the player finish shallow regions for their awards. Pacing is a hypothesis until real playtests.
