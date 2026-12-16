# Economy

Single currency: coins. Constants: `src/shared/Config/Economy.luau`. Formulas: `src/shared/Util/Formulas.luau`.

## Formulas
| Name | Formula | Constants |
|---|---|---|
| Upgrade cost | `floor(base * growth^level)` | reel 200/2.6 (max 10), income 500/2.8 (max 50, +10% each) |
| Tank capacity | start 5 slots, +1 per upgrade; `round(250 * 1.65^n)`, n = upgrades bought, max 25 (30 slots) | `upgrades.pens`, `startingPens` |
| Rods | fixed list in `Economy.rods` | price 0 / 300 / 25K / 2M / 250M / 40B / 8T; luck 1-5.5; train 1-900 |
| Reach | starts 20 m; `+ rod.train x 0.5` per second at the AFK pond | |
| Cast depth | `reach * (0.7 + 0.3 * meter)` | meter 0..1 from the timing bar |
| Region | deepest `Config/Eggs` entry with `minDepth <= depth` | 0 / 50 / 300 / 2K / 12K / 80K / 500K / 3M m |
| Cast luck | `clamp((1 + zoneFrac) * rod.luck, 1, 15)`, then x timing grade (1-2) x luck boost (2) x luck charms (1.5, 2) x collection luck | zoneFrac = progress through the region, 0..1 |
| Collection luck | `1 + sum(discoveries) + claimed milestones + claimed achievements` | Normal +0.25%, Shiny +0.75%, Prismatic +2% per species; rewards in `Config/Milestones`, `Config/Quests` |
| Shine | Shiny 1/100 (x3 income), Prismatic 1/1000 (x10 income), both x timing grade | `Config/Shines` |
| Milestones | by unique discoveries: 5, 10, 15, 20, then every 10; hand-claimed; coins, luck, titles, decorations | `Config/Milestones` |
| Boosts | 2x luck / 2x coins; time stacks | coin potions cost 600 s / 300 s of income (min 400) |
| Quests | coins = 300-600 s of income (daily), up to 3600 s (weekly); login streak 120-900 s or boosts; resets on a missed day | `Config/Quests` |
| Sell | `income * 60` per animal not placed and not locked | |
| Sink time | `min(5, 1 + depth/60) * 0.9^reelLevel` s, plus 5 s of aim time; holding S sinks 2.2x faster | `fishing.dive` |
| Animal income | `species.baseIncome * rarity * mutation * size * variant` | base 1 to 250M |
| Player income | `sum(placed) * (1 + 0.1 * incomeLevel)` | |
| Accrued | `rate * max(0, now - last)` | |
| Offline | `rate * 0.5 * clamp(now - lastLogout, 0, 8h)` | |

## Faucets and sinks
Faucets: placed-animal income, offline income, quests, milestones, achievements, selling spares.
Sinks: rods, reel, income, tank slots (the long-term sink), potions.

## Precision
Luau numbers are doubles: integers exact to 2^53 (~9e15), max ~1.8e308. Soft design cap ~1e33 ("Dc").
Display via `NumberFormat.short` (floors, never rounds up).

## Simulation
`lune run tools/simulate_economy.luau [seed]` plays a greedy always-active player against the real config and RNG, printing at 5 min, 30 min, 1 h, 5 h, 10 h, 25 h, 50 h and 100 h, and writing `out/economy.csv`.

### Results (seed 1, 2026-12-16, v2)
Not modelled: boosts, quest and milestone rewards, offline income (all push pacing faster). The sim only casts at high meter values, so it misses shallow animals.

| Time | Coins | Income/s | Reach | Best region | Rod | Slots | Species |
|---|---|---|---|---|---|---|---|
| 5 min | 2.37K | 472 | 140 m | Kelpwood Forest | Bamboo | 14 | 8/64 |
| 30 min | 7.11M | 150K | 3.72K m | Sunken Shipwreck | Carbon | 27 | 22/64 |
| 1 h | 152M | 1.51M | 21.2K m | Twilight Waters | Storm | 30 | 31/64 |
| 5 h | 217B | 366M | 613K m | Abyssal Kingdom | Abyssal | 30 | 49/64 |
| 10 h | 3.58T | 4.74B | 2.88M m | Abyssal Kingdom | Leviathan | 30 | 50/64 |
| 100 h | 3.52Qa | 26.5B | 3M m | The Forgotten Deep | Leviathan | 30 | 58/64 |

First catch in each region: Coral Cove 0 h, Kelpwood 0.05 h, Sapphire Reef 0.15 h, Shipwreck 0.38 h, Twilight 0.81 h, Midnight Trench 2.05 h, Abyssal Kingdom 4.4 h, Forgotten Deep 10.2 h.

Read: all 30 slots are full by 1 h, so slot spending stops early. Species 58/64 at 100 h means the last Secrets and Mythics are slow, which is intended. Pacing is a hypothesis until real playtests.
