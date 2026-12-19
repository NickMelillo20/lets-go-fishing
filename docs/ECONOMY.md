# Economy

Single currency: coins. Constants: `src/shared/Config/Economy.luau`. Formulas: `src/shared/Util/Formulas.luau`.

## Formulas
| Name | Formula | Constants |
|---|---|---|
| Upgrade cost | `niceRound(base * growth^level)` (second digit 0 or 5, the rest 0: 15K, 20K, 250K) | reel 50/3.6 (max 10: 50 ... 5M), income 2.5K/2.3 (max 50, +10% each) |
| Tank capacity | start 3 slots, +1 per upgrade, at most 14. Fixed prices: 20K, 350K, 1.5M, 10M, 100M, 150M, 200M, 250M, 750M, 3.5B, 7.5B (4th slot ~8 min, 5th ~19 min, 14th ~2.6 h) | `upgrades.pens.prices`, `startingPens` |
| Water (tank color) | 8 tiers, fixed prices: 25K, 650K, 10M, 100M, 200M, 300M, 350M (tier 1 at ~9 min, tier 7 at ~1.7 h); tier adds +0.10 / 0.25 / 0.50 / 0.75 / 1 / 1.5 / 2.5 to the coin multiplier | `Config/Aquarium.water`, `upgrades.water.prices` |
| Plants | 7 tiers, fixed prices: 8K, 300K, 4M, 25M, 150M, 250M (tier 1 at ~5 min, tier 6 at ~1.4 h); tier multiplies cast luck by 1.05 / 1.1 / 1.2 / 1.3 / 1.5 / 1.75 | `Config/Aquarium.plants`, `upgrades.plants.prices` |
| Pond Training | 5 levels, +20% Reach per second each, fixed prices: 100K, 600K, 5M, 20M, 150M (~12 min to ~1 h) | `upgrades.train` |
| Region award | every Normal non-Secret animal of a region found: +2% coins forever; its Secret too: +3% more | `Aquarium.regionBonus` |
| Rods | fixed list in `Economy.rods` (17), Reach 1, then multiples of 5 | Twig 0, Bamboo 100, Driftwood 1K, Fiberglass 8.5K, Seaglass 40K, Carbon 350K, Coral 1.5M, Tidecaller 7.5M, Pearl 25M, Riptide 100M, Storm 150M, Nautilus 200M, Abyssal 300M, Kraken 400M, Maelstrom 900M, Leviathan 3.5B, Trident 6.5B; Reach 1 / 5 / 10 / 15 / 20 / 25 / 30 / 35 / 40 / 50 / 60 / 75 / 100 / 125 / 150 / 200 / 250 m/s; luck x1 / 1.1 / 1.2 / 1.3 / 1.4 / 1.5 / 1.75 / 2 / 2.25 / 2.5 / 2.75 / 3 / 3.25 / 3.5 / 4 / 4.5 / 5 |
| Reach | starts 20 m; `+ rod.train x 1` per second at the AFK pond (a new player gains 1 m/s) | `training.perSecond` |
| Cast depth | `reach * (0.7 + 0.3 * meter)` | meter 0..1 from the timing bar |
| Region | deepest `Config/Eggs` entry with `minDepth <= depth` (user's list, 2026-12-19) | 0 / 250 / 500 / 1,000 / 2,500 / 10,000 / 25,000 / 50,000 m |
| Cast luck | `clamp((1 + zoneFrac) * rod.luck, 1, 15)`, then x plants (1-1.65), x timing grade (1-2) x luck boost (2) x luck charms (1.5, 2) x collection luck | zoneFrac = progress through the region, 0..1 |
| Collection luck | `1 + claimed milestones + claimed achievements` (no per-discovery luck) | `Economy.milestones`, `Config/Quests` |
| Shine | Shiny 1/100 (x3 income), Prismatic 1/1000 (x10 income), both x timing grade | `Config/Shines` |
| Milestones | every 5 unique discoveries (species x variant), forever; hand-claimed; +1% luck each, plus coins (250 / 1K / 5K / 25K / 100K / 500K / 2.5M), titles, a decoration, a hook | `Economy.milestones` |
| Boosts | 2x luck / 2x coins; time stacks | coin potions cost 600 s / 300 s of income (min 400) |
| Quests | coin rewards = `coinSeconds` of current income, at least `minCoins` (`Progress.rewardCoins`). Bands (v2.6): daily 120-180 s (floor 50-100), weekly 600-1200 s (floor 250-500), achievements 120-600 s (floor 50-500), login streak day 1 60 s .. day 7 a 2x coin boost of 600 s plus 2x luck 30 min. A 2x coin boost of s seconds counts as s seconds of income. One-purchase weeklies (upgrade aquarium, buy water/plants) give 2x luck, not gold. Big achievements give luck, titles and decorations. `tests/config.spec.luau` caps each kind. Coin-earning goals use `goalSeconds` (10 min / 30 min / 5 h of current income, at least the fixed `goal`; `Progress.questTarget`); the streak resets on a missed day | `Config/Quests` |
| Sell | `income * 60` per animal not placed and not locked | |
| Sink time | `min(5, 1 + depth/60) * 0.9^reelLevel` s, plus 5 s of aim time; holding S sinks 2.2x faster | `fishing.dive` |
| Animal income | `round(species.baseIncome * rarity * mutation * size)`, at least 1, then `* variant` (Normal 1, Shiny 3, Prismatic 10): always a whole number. `species.baseIncome = income.rarity[r] * income.region[i]`; each region's 2nd Common uses `income.commonSecond` (tests check every species) | `Economy.income`. Coral Cove: Common 1 and 3, Uncommon 7, Rare 12, Epic 20, Legendary 30, Mythic 50 (Prismatic Mythic 500/s), Secret 100. Region: 1 / 2 / 5 / 15 / 50 / 150 / 500 / 2000. A region's Secret loses to an Epic 3 regions deeper and a Common 4 regions deeper |
| Daily rewards | 7-day week, then it starts over: 2x luck 10 min; coins (5 min of income, at least 500); 2x Reach 15 min; 1 Super Lucky Cast; coins (10 min, at least 1K); 3x Reach 10 min; day 7: 2x luck and Reach 30 min, 2x coins 10 min, 3 Super Lucky Casts | `Quests.streak` |
| Player income | `sum(placed) * (1 + 0.1 * incomeLevel) * (1 + water.coins + regionAwards)` | `AnimalStats.coinMult` |
| Accrued | `rate * max(0, now - last)` | |
| Offline | `rate * 0.25 * clamp(now - lastLogout, 0, 8h)`: at most 2 h of income per return (v2.6, was 4 h) | `Economy.offline` |

## Faucets and sinks
Faucets: placed-animal income, offline income, quests, milestones, achievements, selling spares.
Sinks: rods, reel, income, tank slots (the long-term sink), water and plants (one tier roughly per region, about 1 to 10 min of income each), potions.

## Precision
Luau numbers are doubles: integers exact to 2^53 (~9e15), max ~1.8e308. Soft design cap ~1e33 ("Dc").
Display via `NumberFormat.short` (floors, never rounds up). Values under 10 keep decimals ("2.5", "0.25") and a positive value never reads "0" (smallest shown: "0.01").

## Simulation
`lune run tools/simulate_economy.luau [seed]` plays a greedy always-active player against the real config and RNG, printing every buy in the first hour, rods / water / plants after that, checkpoints at 5, 15, 30, 45, 60 min and 2-200 h (coins held and lifetime earned), and the first-catch and completion time of each region. Writes `out/economy.csv`.

### Results (3-hour balance, seeds 1-5, 2026-12-19)
Player model: always active. In each 2-minute cycle the player fishes first, then trains the last 40% while a region is still out of reach. The player buys the cheapest affordable upgrade (rod, reel, slot, income, water, plants) and earns region awards and milestone luck. Every 4th cast goes to the shallowest region that is not complete. One catch takes 22 s plus sink time (meter, on-screen aim, reveal, carry home and place, walk back). One-time Reach rewards (cast-down goals and milestones) are counted. Boosts, daily and weekly Reach, quest and milestone coins, offline income and shines are not modelled, so a real player who uses them should be a little faster.

All numbers below are medians of five seeds.

Regions open (Reach passes the depth, median minute): Kelpwood 2, Sapphire 3, Shipwreck 5, Twilight 10, Midnight 22, Abyssal 37, Forgotten Deep 52. 1M coins earned at 15 min.

Rods (median minute): Bamboo under 1, Driftwood 2, Fiberglass 6, Seaglass 10, Carbon 18, Coral 28, Tidecaller 37, Pearl 48, Riptide 53, Storm 66, Nautilus 73, Abyssal 94, Kraken 104, Maelstrom 118, Leviathan 133, Trident 141.

Every purchase of a run is in `out/timeline_<seed>.csv`. Until about 2 h the next upgrade is usually at most 10 to 15 minutes away.

Targets: the region depths are the user's list, so every region is open at about 52 min. The rods, slots and looks carry the game to about 2.6 h; past 50,000 m, Reach still raises luck in the last region until 100,000 m.

Read: Reach (training x rod) gates each region, and coins gate the rods, water and plants. After hour 3 the remaining goals are collecting and income levels. Pacing is a hypothesis until real playtests.
