# Economy

Single currency: coins. Eggs (fished) are the material. Constants: `src/shared/Config/Economy.luau`. Formulas: `src/shared/Util/Formulas.luau`.

## Formulas
| Name | Formula | Constants |
|---|---|---|
| Upgrade cost | `floor(base * growth^level)` | reel 200/2.6, pens 150/2.8, income 500/2.8 |
| Rods | fixed list in `Economy.rods` | price 0 / 300 / 25K / 2M / 250M / 40B / 8T; luck 1-5.5; train 1-900 |
| Reach | starts 20 m; `+ rod.train x 0.5` per second at the AFK pond | |
| Cast luck | zone luck x rod, capped 15, then x timing grade (1-2) x luck boost (2) x luck charms (1.5, 2) x dive catch tier (1 / 1.3 / 1.7 / 2.3 / 3.2 / 4.5) | `fishing.dive` |
| Shine | Shiny 1/40, Prismatic 1/1000 (x timing grade); no income; first per species +3% / +15% luck forever | `Config/Shines` |
| Milestones | every 5 fish to 20, then 10; coins 200 x 1.6^(k-1), +2% luck each (cap +100%) | `Economy.milestones` |
| Boosts | 2x luck / 2x coins; time stacks | coin potions cost 600 s / 300 s of income (min 400) |
| Quests | coin rewards = 300-600 s of income; login streak 120-900 s or boosts (resets on a missed day) | `Config/Quests` |
| Cast depth | `reach * (0.7 + 0.3 * power)` | power = 1 - u^2, rolled by the server (mostly near full) |
| Egg | deepest `Config/Eggs` entry with `minDepth <= depth` | 0 / 50 / 600 / 6K / 60K / 600K m |
| Luck | `clamp((1 + zoneFrac) * rod.luck, 1, 15)` | zoneFrac = progress through the zone, 0..1; stored per egg |
| Sell | `income * 60` per animal not in a pen | |
| Zone bonus | `x(1 + 0.1 * zonesComplete)` on player income | |
| Sink time | `min(5, 1 + depth/60) * 0.9^reelLevel` s | also the cast cooldown (+0.6 s) |
| Animal income | `species.baseIncome * rarity * mutation * size` | |
| Player income | `sum(pens) * (1 + 0.1 * incomeLevel)` | |
| Accrued | `rate * max(0, now - last)` | |
| Offline | `rate * 0.5 * clamp(now - lastLogout, 0, 8h)` | |

## Faucets and sinks
Faucets: pen income, offline income. Later: quests, index rewards.
Sinks: rods, upgrades. Faucet: selling spares. Post-MVP sinks: recycle duplicates, deeper-zone unlock fees.
## Precision
Luau numbers are doubles: integers exact to 2^53 (~9e15), max ~1.8e308. Soft design cap ~1e33 ("Dc").
Display via `NumberFormat.short` (floors, never rounds up).

## Simulation
`lune run tools/simulate_economy.luau [seed]` plays a greedy always-active player against the real config and RNG,
printing at 5m, 30m, 1h, 5h, 10h, 25h, 50h, 100h and writing `out/economy.csv`.

Targets (hypotheses): Forest by ~1 h, Swamp by ~5 h, Farm index complete ~25 h, full MVP index ~100 h F2P.

### Results: reach + rods (seed 1, 2026-12-15, tuning pass 3)
Player model: 2-min cycles, 40% at the AFK pond while a zone is out of reach, rest fishing; sells drops.
Not modelled: shine income, boosts, quest rewards (all push pacing slightly faster).

| Time | Coins | Income/s | Reach | Best egg | Rod | Species |
|---|---|---|---|---|---|---|
| 5m | 5.2K | 1.35K | 884 m | Reef | Fiberglass | 6/24 |
| 30m | 9.84M | 633K | 14.9K m | Kelp | Carbon | 12/24 |
| 1h | 1.36B | 7.84M | 87.7K m | Abyss | Storm | 16/24 |
| 5h | 120B | 45.9M | 600K m | Trench | Abyssal | 17/24 |
| 100h | 590B | 375M | 600K m | Trench | Leviathan | 20/24 |

First egg of each zone (AFK pond at 0.5 x rod.train m/s): Murky 0.05 h, Reef 0.22 h, Kelp 0.75 h, Abyss 2.0 h, Trench 7.6 h.
The tables above were run at the old training speed; rerun `lune run tools/simulate_economy.luau` for current rows.
The sim only casts at 60-100% power, so it misses shallow species; real players aim low to finish zones.

### Superseded: egg fishing pass 2 (line upgrade)
Upgrades line 100x3.5, rodLuck 300x2.8, reel 200x2.6, pens 100x2.6, income 500x2.6. Species base: Grass 1-2, Murky 6-10, Abyss 60-120.
Player model: nonstop fishing, 2 s overhead per cast, power uniform 0.6-1.0, hatches everything.

| Time | Coins | Income/s | Max depth | Best egg | Species | Best |
|---|---|---|---|---|---|---|
| 5m | 2.06K | 138 | 39 m | Grass | 4/12 | Legendary |
| 30m | 962K | 9.24K | 119 m | Murky | 8/12 | Mythic |
| 1h | 25M | 176K | 186 m | Abyss | 12/12 | Mythic |
| 5h | 190M | 614K | 454 m | Abyss | 12/12 | Secret |
| 100h | 202B | 6.2M | 1110 m | Abyss | 12/12 | Secret |

Read: Murky ~15 min, Abyss ~45 min for a nonstop player. Everything is collected by ~1 h: the demo needs deeper
zones (more eggs past 120 m) to give the line upgrades a reason after that.

### Superseded: splice prototype (pass 1)
Gates 0 / 250K / 50M; bases 1 / 20 / 400; upgrades net 50x2.5, pens 75x2.4, podSpeed 500x2.6, income 250x2.3.

| Time | Coins | Income/s | Biome | Pens | Splices | Best |
|---|---|---|---|---|---|---|
| 5m | 374 | 47 | Farm | 7 | 28 | Epic |
| 30m | 94K | 412 | Farm | 11 | 214 | Mythic |
| 1h | 1.28M | 23.8K | Forest | 16 | 492 | Mythic |
| 5h | 5.33B | 3.07M | MemeSwamp | 24 | 4,025 | Secret |
| 25h | 155B | 10.4M | MemeSwamp | 28 | 22,025 | Secret |
| 100h | 1.21T | 26.6M | MemeSwamp | 31 | 89,525 | Secret |

Read: the sim player catches nonstop with no walking or menus, so real players will be slower; Forest < 1 h and Swamp < 5 h
are about right. After ~10 h growth is flat: there is nothing new to unlock. That is the gap rebirth + more biomes must fill.
Pass 0 (old values) finished all three biomes in 30 min and is superseded.
