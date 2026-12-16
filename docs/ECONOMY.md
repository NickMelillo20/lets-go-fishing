# Economy

Single currency: coins. Constants: `src/shared/Config/Economy.luau`. Formulas: `src/shared/Util/Formulas.luau`.

## Formulas
| Name | Formula | Constants |
|---|---|---|
| Upgrade cost | `floor(base * growth^level)` | reel 200/2.6 (max 10), income 500/2.8 (max 50, +10% each) |
| Tank capacity | start 3 slots, +1 per upgrade; `round(1500 * 2.4^n)`, n = upgrades bought, max 25 (28 slots). Growth is steeper than 1.65 because income rises x5 per region; slot 25 lands around 23 h | `upgrades.pens`, `startingPens` |
| Water (tank color) | 8 tiers, `round(2M * 7^n)`; tier adds +0.10 / 0.25 / 0.45 / 0.75 / 1.1 / 1.6 / 2.5 to the coin multiplier | `Config/Aquarium.water`, `upgrades.water` |
| Plants | 7 tiers, `round(3M * 7^n)`; tier multiplies cast luck by 1.05 / 1.12 / 1.2 / 1.3 / 1.45 / 1.65 | `Config/Aquarium.plants`, `upgrades.plants` |
| Region award | every Normal non-Secret animal of a region found: +2% coins forever; its Secret too: +3% more | `Aquarium.regionBonus` |
| Rods | fixed list in `Economy.rods` | price 0 / 1.5K / 300K / 30M / 3B / 300B / 20T; luck 1-5.5; train 1-900 |
| Reach | starts 20 m; `+ rod.train x 0.07` per second at the AFK pond | `training.perSecond` |
| Cast depth | `reach * (0.7 + 0.3 * meter)` | meter 0..1 from the timing bar |
| Region | deepest `Config/Eggs` entry with `minDepth <= depth` | 0 / 50 / 300 / 2K / 12K / 80K / 500K / 3M m |
| Cast luck | `clamp((1 + zoneFrac) * rod.luck, 1, 15)`, then x plants (1-1.65), x timing grade (1-2) x luck boost (2) x luck charms (1.5, 2) x collection luck | zoneFrac = progress through the region, 0..1 |
| Collection luck | `1 + sum(discoveries) + claimed milestones + claimed achievements` | Normal +0.25%, Shiny +0.75%, Prismatic +2% per species; rewards in `Config/Milestones`, `Config/Quests` |
| Shine | Shiny 1/100 (x3 income), Prismatic 1/1000 (x10 income), both x timing grade | `Config/Shines` |
| Milestones | by unique discoveries: 5, 10, 15, 20, then every 10; hand-claimed; coins, luck, titles, decorations | `Config/Milestones` |
| Boosts | 2x luck / 2x coins; time stacks | coin potions cost 600 s / 300 s of income (min 400) |
| Quests | coins = 300-600 s of income (daily), up to 3600 s (weekly); login streak 120-900 s or boosts; resets on a missed day | `Config/Quests` |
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
`lune run tools/simulate_economy.luau [seed]` plays a greedy always-active player against the real config and RNG, printing at 5 min, 30 min, 1 h, 5 h, 10 h, 25 h, 50 h and 100 h, and writing `out/economy.csv`.

### Results (seeds 1-3, 2026-12-16, v2 slow-down)
Player model: active nonstop, trains 40% of the time while a region is out of reach, buys the cheapest affordable upgrade (rod, reel, slot, ads, water, plants), earns region awards. Not modelled: boosts, quest and milestone rewards, offline income, shines (all push pacing faster).

| Time | Coins | Income/s | Reach | Best region | Rod | Slots | Water / Plants | Species |
|---|---|---|---|---|---|---|---|---|
| 5 min | 8.46K | 121 | 36 m | Coral Cove | Bamboo | 5 | 0 / 0 | 6/64 |
| 30 min | 1.48M | 10.1K | 198 m | Kelpwood Forest | Fiberglass | 12 | 0 / 0 | 15/64 |
| 1 h | 10.7M | 49.8K | 501 m | Sapphire Reef | Fiberglass | 14 | 2 / 1 | 21/64 |
| 5 h | 1.89B | 2.03M | 9.29K m | Sunken Shipwreck | Storm | 20 | 4 / 4 | 32/64 |
| 10 h | 39.3B | 24.8M | 44.6K m | Twilight Waters | Storm | 23 | 6 / 6 | 40/64 |
| 25 h | 1.73T | 307M | 299K m | Midnight Trench | Abyssal | 28 | 7 / 6 | 48/64 |
| 100 h | 397T | 4.97B | 3M m | The Forgotten Deep | Leviathan | 28 | 7 / 6 | 61/64 |

First catch per region (3 seeds): Kelpwood 0.15-0.18 h, Sapphire Reef 0.65-0.75 h, Shipwreck 2.0-2.1 h, Twilight 5.2-5.4 h, Midnight Trench 14.8-15.0 h, Abyssal Kingdom 31-33 h, Forgotten Deep 65-67 h.
Targets: 10-15 min, 35-50 min, 1.5-2.5 h, 4-6 h, then a long curve (a day or more for the last). All met.

Read: reach (training x rod) gates each region; rods and water/plants are the coin gates. Coral Cove and Kelpwood often stay incomplete because a full-power cast overshoots them once Reach passes the next region (cast depth is at least 70% of Reach), so their region awards need a way to fish shallow. Pacing is a hypothesis until real playtests.
