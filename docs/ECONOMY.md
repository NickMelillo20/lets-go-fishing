# Economy

Single currency: coins. Constants: `src/shared/Config/Economy.luau`. Formulas: `src/shared/Util/Formulas.luau`.

## Formulas
| Name | Formula | Constants |
|---|---|---|
| Upgrade cost | `niceRound(base * growth^level)` (2 significant figures, last digit 0 or 5) | reel 25/2.6 (max 10: 25 ... 140K), income 1.5K/3.5 (max 50, +10% each) |
| Tank capacity | start 3 slots, +1 per upgrade, at most 14. Fixed prices: 3.4K, 40K, 120K, 300K, 900K, 2.5M, 9M, 40M, 110M, 400M, 1.5B (4th slot ~7 min, 5th ~19 min, 14th ~2.4 h) | `upgrades.pens.prices`, `startingPens` |
| Water (tank color) | 8 tiers, fixed prices: 4.2K, 60K, 310K, 1.2M, 5.5M, 25M, 60M (tier 1 at ~8 min, tier 7 at ~1.6 h); tier adds +0.10 / 0.25 / 0.45 / 0.75 / 1.1 / 1.6 / 2.5 to the coin multiplier | `Config/Aquarium.water`, `upgrades.water.prices` |
| Plants | 7 tiers, fixed prices: 3K, 33K, 170K, 750K, 2.7M, 7.5M (tier 1 at ~5 min, tier 6 at ~1.3 h); tier multiplies cast luck by 1.05 / 1.12 / 1.2 / 1.3 / 1.45 / 1.65 | `Config/Aquarium.plants`, `upgrades.plants.prices` |
| Region award | every Normal non-Secret animal of a region found: +2% coins forever; its Secret too: +3% more | `Aquarium.regionBonus` |
| Rods | fixed list in `Economy.rods` (17), whole-number Reach | Twig 0, Bamboo 100, Driftwood 1K, Fiberglass 3.5K, Seaglass 8K, Carbon 40K, Coral 100K, Tidecaller 250K, Pearl 650K, Riptide 1.2M, Storm 3M, Nautilus 8M, Abyssal 27M, Kraken 75M, Maelstrom 200M, Leviathan 700M, Trident 2B; Reach 1 / 2 / 4 / 7 / 12 / 18 / 26 / 38 / 55 / 80 / 115 / 160 / 220 / 300 / 400 / 520 / 700 m/s |
| Reach | starts 20 m; `+ rod.train x 1` per second at the AFK pond (a new player gains 1 m/s) | `training.perSecond` |
| Cast depth | `reach * (0.7 + 0.3 * meter)` | meter 0..1 from the timing bar |
| Region | deepest `Config/Eggs` entry with `minDepth <= depth` | 0 / 1,000 / 4,500 / 13,000 / 35,000 / 90,000 / 200,000 / 400,000 m |
| Cast luck | `clamp((1 + zoneFrac) * rod.luck, 1, 15)`, then x plants (1-1.65), x timing grade (1-2) x luck boost (2) x luck charms (1.5, 2) x collection luck | zoneFrac = progress through the region, 0..1 |
| Collection luck | `1 + claimed milestones + claimed achievements` (no per-discovery luck) | `Economy.milestones`, `Config/Quests` |
| Shine | Shiny 1/100 (x3 income), Prismatic 1/1000 (x10 income), both x timing grade | `Config/Shines` |
| Milestones | every 5 unique discoveries (species x variant), forever; hand-claimed; +1% luck each, plus coins (250 / 1K / 5K / 25K / 100K / 500K / 2.5M), titles, a decoration, a hook | `Economy.milestones` |
| Boosts | 2x luck / 2x coins; time stacks | coin potions cost 600 s / 300 s of income (min 400) |
| Quests | coin rewards = `coinSeconds` of current income, at least `minCoins` (`Progress.rewardCoins`). Bands (v2.6): daily 120-180 s (floor 50-100), weekly 600-1200 s (floor 250-500), achievements 120-600 s (floor 50-500), login streak day 1 60 s .. day 7 a 2x coin boost of 600 s plus 2x luck 30 min. A 2x coin boost of s seconds counts as s seconds of income. One-purchase weeklies (upgrade aquarium, buy water/plants) give 2x luck, not gold. Big achievements give luck, titles and decorations. `tests/config.spec.luau` caps each kind. Coin-earning goals use `goalSeconds` (10 min / 30 min / 5 h of current income, at least the fixed `goal`; `Progress.questTarget`); the streak resets on a missed day | `Config/Quests` |
| Sell | `income * 60` per animal not placed and not locked | |
| Sink time | `min(5, 1 + depth/60) * 0.9^reelLevel` s, plus 5 s of aim time; holding S sinks 2.2x faster | `fishing.dive` |
| Animal income | `round(species.baseIncome * rarity * mutation * size)`, at least 1, then `* variant` (Normal 1, Shiny 3, Prismatic 10): always a whole number. `species.baseIncome = income.rarity[r] * income.region[i]`; each region's 2nd Common uses `income.commonSecond` (tests check every species) | `Economy.income`. Coral Cove: Common 1 and 3, Uncommon 7, Rare 12, Epic 20, Legendary 30, Mythic 50 (Prismatic Mythic 500/s), Secret 100. Region: 1 / 3 / 10 / 35 / 120 / 400 / 1400 / 5000. A region's Secret loses to an Epic 3 regions deeper and a Common 4 regions deeper |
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

Regions open (Reach passes the depth, median minute): Kelpwood 10, Sapphire 20, Shipwreck 35, Twilight 55, Midnight 78, Abyssal 104, Forgotten Deep 125. 1M coins earned at 33 min.

Rods (median minute): Bamboo 1, Driftwood 3, Fiberglass 7, Seaglass 10, Carbon 17, Coral 28, Tidecaller 38, Pearl 47, Riptide 59, Storm 68, Nautilus 87, Abyssal 93, Kraken 103, Maelstrom 121, Leviathan 135, Trident 153.

Every purchase of a run is in `out/timeline_<seed>.csv`. Before the last region the next upgrade is usually at most 10 minutes away.

Targets: region 5 (the halfway point) at 45 to 60 min, and the main loop (every region reached and every rod bought) done by about hour 3. Region 5 lands at about 55 min and the last rod at 2.2 to 3.1 h.

Read: Reach (training x rod) gates each region, and coins gate the rods, water and plants. After hour 3 the remaining goals are collecting and income levels. Pacing is a hypothesis until real playtests.
