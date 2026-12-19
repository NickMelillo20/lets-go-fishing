# Economy

Single currency: coins. Constants: `src/shared/Config/Economy.luau`. Formulas: `src/shared/Util/Formulas.luau`.

## Formulas
| Name | Formula | Constants |
|---|---|---|
| Upgrade cost | `niceRound(base * growth^level)` (2 significant figures, last digit 0 or 5) | reel 25/2.6 (max 10: 25 ... 140K), income 1.5K/3.5 (max 50, +10% each) |
| Tank capacity | start 3 slots, +1 per upgrade; `Formulas.slotCost`: 300, then x1.4 per step for 3 steps, then the step grows +0.15 per slot up to x4. Max 25 (28 slots): 300, 420, 590, 820, 1.3K, 2.2K, 4K, 8K, 17K, 40K, 97K, 250K, 700K, 2M, 6.1M, 20M ... 3.2T | `upgrades.pens` (base, early, earlyGrowth, ramp, maxGrowth), `startingPens` |
| Water (tank color) | 8 tiers, `niceRound(15K * 12^n)` (tier 1 at ~13 min, then about one tier per region); tier adds +0.10 / 0.25 / 0.45 / 0.75 / 1.1 / 1.6 / 2.5 to the coin multiplier | `Config/Aquarium.water`, `upgrades.water` |
| Plants | 7 tiers, `niceRound(10K * 15^n)` (tier 1 at ~12 min); tier multiplies cast luck by 1.05 / 1.12 / 1.2 / 1.3 / 1.45 / 1.65 | `Config/Aquarium.plants`, `upgrades.plants` |
| Region award | every Normal non-Secret animal of a region found: +2% coins forever; its Secret too: +3% more | `Aquarium.regionBonus` |
| Rods | fixed list in `Economy.rods` (17); old saves keep their level index, so a save past Pearl lands on the rod now at that index | Twig 0, Bamboo 100, Driftwood 500, Fiberglass 2.5K, Seaglass 10K, Carbon 35K, Coral 100K, Tidecaller 250K, Pearl 1M, Riptide 2M, Storm 5M, Nautilus 10M, Abyssal 25M, Kraken 50M, Maelstrom 100M, Leviathan 500M, Trident 1B; luck 1 ... 5 (about x1.1 per rod); train 1 / 1.5 / 2 / 3 / 4 / 5.5 / 7 / 9 / 13 / 19 / 28 / 40 / 60 / 90 / 135 / 200 / 300 |
| Reach | starts 20 m; `+ rod.train x 1` per second at the AFK pond (a new player gains 1 m/s) | `training.perSecond` |
| Cast depth | `reach * (0.7 + 0.3 * meter)` | meter 0..1 from the timing bar |
| Region | deepest `Config/Eggs` entry with `minDepth <= depth` | 0 / 500 / 2,500 / 6,000 / 12,000 / 22,000 / 35,000 / 50,000 m |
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
Sinks: rods, reel, income, tank slots (the long-term sink), water and plants (one tier roughly per region, 10-40 min of income each from the mid game on), potions.

## Precision
Luau numbers are doubles: integers exact to 2^53 (~9e15), max ~1.8e308. Soft design cap ~1e33 ("Dc").
Display via `NumberFormat.short` (floors, never rounds up). Values under 10 keep decimals ("2.5", "0.25") and a positive value never reads "0" (smallest shown: "0.01").

## Simulation
`lune run tools/simulate_economy.luau [seed]` plays a greedy always-active player against the real config and RNG, printing every buy in the first hour, rods / water / plants after that, checkpoints at 5, 15, 30, 45, 60 min and 2-200 h (coins held and lifetime earned), and the first-catch and completion time of each region. Writes `out/economy.csv`.

### Results after the depth rework (seeds 1-3, 2026-12-18)

First catch per region: Kelpwood 16 min, Sapphire Reef 1.1 h, Shipwreck 2.3 h, Twilight 4.0 h, Midnight Trench 6.5 h, Abyssal 9.2 h, Forgotten Deep 12.5 h. 1M earned at 38 min. The sim counts one-time Reach rewards; daily and weekly Reach and 2x Reach boosts make a real player a little faster. The older table below is from before this change (its Reach and region columns no longer apply).

### Results (seeds 1-3, 2026-12-16, v2.5 spread income, 17 rods, ramped slots)
Player model: active nonstop; in each 2-minute cycle fishes first, then trains the last 40% while a region is out of reach; buys the cheapest affordable upgrade (rod, reel, slot, income, water, plants); earns region awards and milestone luck. Region choice (`settings.region`): every 4th cast goes to the shallowest region not yet complete. One catch takes 20 s plus sink time (meter, 8 s on-screen aim, reveal, carry home and place, walk back); before v2.5 the sim assumed 2 s, which ran about 3x too many catches. Not modelled: boosts, quest and milestone coins, offline income, shines.

| Time | Coins held | Earned | Income/s | Reach | Best region | Rod | Slots |
|---|---|---|---|---|---|---|---|
| 5 min | 860 | 5.4K | 48 | 175 m | Coral Cove | Driftwood | 7 |
| 15 min | 820 | 93K | 174 | 943 m | Coral Cove | Seaglass | 12 |
| 30 min | 11K | 429K | 575 | 2.8K m | Kelpwood Forest | Carbon | 14 |
| 45 min | 83K | 1.55M | 1.6K | 5.1K m | Kelpwood Forest | Tidecaller | 14 |
| 1 h | 341K | 3.5M | 2.5K | 8.6K m | Kelpwood Forest | Tidecaller | 16 |
| 2 h | 2.3M | 23M | 11K | 34K m | Sapphire Reef | Storm | 17 |
| 5 h | 140M | 661M | 150K | 328K m | Sunken Shipwreck | Maelstrom | 20 |
| 10 h | 2.9B | 8.6B | 851K | 1.8M m | Twilight Waters | Trident | 22 |
| 25 h | 50B | 264B | 9.8M | 8.3M m | Midnight Trench | Trident | 25 |
| 100 h | 2.9T | 11T | 74M | 41M m | Abyssal Kingdom | Trident | 28 |
| 200 h | 1.1T | 52T | 141M | 50M m | The Forgotten Deep | Trident | 28 |

First hour (seed 1): first buy (reel, 25) at 24 s; a buy every 0.3-3 min up to 47 min, then about every 5 min. Rods: Bamboo 1.1 min, Driftwood 3.6, Fiberglass 6.2, Seaglass 10.7, Carbon 21, Coral 32, Tidecaller 44, Pearl (1M, the first 7-digit price) 64 min. Slot 13 (700K) at 52 min. Lifetime coins pass 1M at 38-40 min across seeds.

First catch per region (seeds 1-3): Kelpwood 14-17 min, Sapphire Reef 1.17-1.25 h, Shipwreck 2.7-2.8 h, Twilight 6.2-6.4 h, Midnight Trench 12.7-13.3 h, Abyssal Kingdom 40.5-41 h, Forgotten Deep 122-125 h.
Targets: first buy under 30 s, region 2 at 15-20 min, about 1M coins earned by 1 h, region 3 at 1-1.3 h, region 5 at 6-8 h, the last at 100 h or more. Met, except lifetime 1M lands at about 40 min (Kelpwood x3 income); the first 1M price (Pearl rod) lands at about 1 h. Every rod is owned by about 8.5 h: late game spends on slots, water and plants.

Read: reach (training x rod) gates each region; rods and water/plants are the coin gates. Prices are cheap in the first hour and steepen from region 3. Pacing is a hypothesis until real playtests.
