# Economy

Single currency: coins. Constants: `src/shared/Config/Economy.luau`. Formulas: `src/shared/Util/Formulas.luau`.

## Formulas
| Name | Formula | Constants |
|---|---|---|
| Upgrade cost | `niceRound(base * growth^level)` (2 significant figures, last digit 0 or 5) | reel 25/2.6 (max 10: 25 ... 140K), income 1.5K/3.5 (max 50, +10% each) |
| Tank capacity | start 3 slots, +1 per upgrade; `Formulas.slotCost`: 300, then x1.4 per step for 3 steps, then the step grows +0.15 per slot up to x4. Max 25 (28 slots): 300, 420, 590, 820, 1.3K, 2.2K, 4K, 8K, 17K, 40K, 97K, 250K, 700K, 2M, 6.1M, 20M ... 3.2T | `upgrades.pens` (base, early, earlyGrowth, ramp, maxGrowth), `startingPens` |
| Water (tank color) | 8 tiers, `niceRound(15K * 8.5^n)`: 15K, 130K, 1.1M, 9.2M, 78M, 670M, 5.7B (tier 1 at ~15 min, tier 7 at ~3.5 h); tier adds +0.10 / 0.25 / 0.45 / 0.75 / 1.1 / 1.6 / 2.5 to the coin multiplier | `Config/Aquarium.water`, `upgrades.water` |
| Plants | 7 tiers, `niceRound(10K * 11^n)`: 10K, 110K, 1.2M, 13M, 150M, 1.6B (tier 1 at ~13 min, tier 6 at ~2.9 h); tier multiplies cast luck by 1.05 / 1.12 / 1.2 / 1.3 / 1.45 / 1.65 | `Config/Aquarium.plants`, `upgrades.plants` |
| Region award | every Normal non-Secret animal of a region found: +2% coins forever; its Secret too: +3% more | `Aquarium.regionBonus` |
| Rods | fixed list in `Economy.rods` (17); old saves keep their level index, so a save past Pearl lands on the rod now at that index | Twig 0, Bamboo 100, Driftwood 500, Fiberglass 2.5K, Seaglass 10K, Carbon 35K, Coral 100K, Tidecaller 250K, Pearl 1M, Riptide 2M, Storm 5M, Nautilus 10M, Abyssal 25M, Kraken 50M, Maelstrom 100M, Leviathan 500M, Trident 1B; luck 1 ... 5 (about x1.1 per rod); train (m/s) 1 / 1.5 / 2 / 2.5 / 3 / 4 / 5 / 6.5 / 8 / 10.5 / 14 / 17 / 22 / 28 / 35 / 45 / 60 |
| Reach | starts 20 m; `+ rod.train x 1` per second at the AFK pond (a new player gains 1 m/s) | `training.perSecond` |
| Cast depth | `reach * (0.7 + 0.3 * meter)` | meter 0..1 from the timing bar |
| Region | deepest `Config/Eggs` entry with `minDepth <= depth` | 0 / 500 / 1,750 / 4,000 / 7,500 / 15,000 / 28,000 / 50,000 m |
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

### Results (3-hour balance, seeds 1-3, 2026-12-18)
Player model: always active. In each 2-minute cycle the player fishes first, then trains the last 40% while a region is still out of reach. The player buys the cheapest affordable upgrade (rod, reel, slot, income, water, plants) and earns region awards and milestone luck. Every 4th cast goes to the shallowest region that is not complete. One catch takes 22 s plus sink time (meter, on-screen aim, reveal, carry home and place, walk back). One-time Reach rewards (cast-down goals and milestones) are counted. Boosts, daily and weekly Reach, quest and milestone coins, offline income and shines are not modelled, so a real player who uses them should be a little faster.

All numbers below are the median of the three seeds. The best region is the deepest one fished so far.

| Time | Coins held | Earned | Income/s | Reach | Best region | Rod | Slots |
|---|---|---|---|---|---|---|---|
| 5 min | 1K | 6.8K | 78 | 181 m | Coral Cove | Driftwood | 8 |
| 15 min | 14K | 79K | 189 | 881 m | Kelpwood Forest | Seaglass | 11 |
| 30 min | 31K | 329K | 439 | 2,475 m | Sapphire Reef | Carbon | 13 |
| 45 min | 378K | 2.1M | 3K | 4,754 m | Sunken Shipwreck | Tidecaller | 15 |
| 1 h | 373K | 6.6M | 5.9K | 7,466 m | Sunken Shipwreck | Pearl | 16 |
| 2 h | 26M | 366M | 430K | 36,550 m | Abyssal Kingdom | Kraken | 20 |
| 3 h | 2.1B | 9.5B | 4.8M | 50,320 m | The Forgotten Deep | Trident | 22 |
| 5 h | 11B | 84B | 13M | 50,330 m | The Forgotten Deep | Trident | 24 |
| 10 h | 190B | 632B | 42M | 50,720 m | The Forgotten Deep | Trident | 26 |
| 25 h | 2.1T | 4.3T | 104M | 51,720 m | The Forgotten Deep | Trident | 27 |
| 100 h | 5T | 52T | 232M | 51,720 m | The Forgotten Deep | Trident | 28 |

| Region | First reached (median) | Range over seeds |
|---|---|---|
| Kelpwood Forest | 10.0 min | 10.0 to 12.0 min |
| Sapphire Reef | 26.4 min | 22.0 to 28.4 min |
| Sunken Shipwreck | 44.4 min | 40.0 to 44.8 min |
| Twilight Waters | 62.0 min | 58.8 to 62.4 min |
| Midnight Trench | 86.0 min | 84.0 to 86.8 min |
| Abyssal Kingdom | 112.4 min | 110.4 to 114.0 min |
| The Forgotten Deep | 148.5 min | 138.2 to 152.3 min |

Rods (median minute): Bamboo 0.7, Driftwood 3.4, Fiberglass 6.0, Seaglass 12.0, Carbon 21.8, Coral 32.5, Tidecaller 39.7, Pearl 53.6, Riptide 64.7, Storm 76.1, Nautilus 91.6, Abyssal 98.4, Kraken 106.5, Maelstrom 123.4, Leviathan 145.8, Trident 164.7 (range 157.3 to 183.9). Lifetime coins pass 1M at 36.8 min. The last plants tier lands at about 2.9 h and the last water tier at about 3.5 h.

Targets: region 5 (the halfway point) at 45 to 60 min, and the main loop (every region reached and every rod bought) done by about hour 3. Region 5 lands at about 1 h, the late edge of its target. The last rod lands at 2.6 to 3.1 h.

Read: Reach (training x rod) gates each region, and coins gate the rods, water and plants. After hour 3 the remaining goals are collecting and the last tank slots. Completing every region takes 22 to 29 h. Pacing is a hypothesis until real playtests.
