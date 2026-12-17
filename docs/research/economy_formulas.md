# Economy formula guide (research, not applied)

Goal: numbers a player can feel (1, 3, 7, 12, 20...) with exponential growth underneath, and a first hour that ends near 1M coins. Nothing here is wired into Config yet; design-rabbit applies it.

## Principles from the sources
- Idle cost curve: `cost(k) = base * r^k`, with r about 1.07-1.15 for repeatable buys; bulk cost `b*r^k*(r^n-1)/(r-1)`. Early, income outruns cost; later cost wins and waits grow. Tune r so waits stay short early and stretch late. [Pecorella, Math of Idle Games I](https://www.gamedeveloper.com/design/the-math-of-idle-games-part-i), [II](https://gamedeveloper.com/disciplines/the-math-of-idle-games-part-ii), [GDC 2016 slides](https://www.slideshare.net/slideshow/quest-for-progress-gdc-europe-2016/65405507)
- Multipliers (x2 at milestones) bump the player back up the curve; that is the "doubling" cadence.
- Roblox sims price in tiers, not one curve. Fisch: Training 300, Plastic 900, Carbon 2,000, Midas 55,000 (about x3 early, x25 by tier 4; unofficial). [Fisch rod list](https://techwiser.com/roblox-fisch-fishing-rods-list/), [GameLeap](https://www.gameleap.com/articles/roblox-fisch-all-fishing-rods-locations)
- Pet Simulator 99 World 1 eggs: 90 coins (Area 1) to 45,000 (Area 8), then a new currency. About x2.3 per area, unofficial. [Pet Sim wiki](https://pet-simulator.fandom.com/wiki/Spawn_World_(Pet_Simulator_X)), [PS99 economy](https://rowatcher.com/news/pet-simulator-99-economy-explained-gems-enchants-and-the-true-cost-of-progress)
- No DevForum thread found with hard numbers; the rest below is derived, not quoted.

## 1. Rarity income (coins/s, region 1, Normal variant)
Rule: geometric from Common to Mythic, then round to a "nice" number. Ratio = (Mythic/Common)^(1/steps); 50^(1/5) = 2.2 per tier, so Uncommon-Mythic run about x1.5-2.3 and nothing repeats. Mythic 50 x Prismatic 10 = 500 (the cap). Shiny x3, Prismatic x10 (existing Shines.incomeMult).

| Tier | Common | Common2 | Uncommon | Rare | Epic | Legendary | Mythic | Secret |
|---|---|---|---|---|---|---|---|---|
| Base c/s | 1 | 3 | 7 | 12 | 20 | 30 | 50 | 100 |
| Prismatic x10 | 10 | 30 | 70 | 120 | 200 | 300 | 500 | 1000 |

Set `income.rarity` to these. Secret 100 is 2x Mythic, on top of its tiny odds. Old table (1..6, 20) gave Rare 3 and Legendary 5; that is the "bunch of 1s and 3s" problem.

## 2. Region multiplier
Need: region i Secret < Epic 3 regions deeper (q^3 > 5) and < Common 4 deeper (q^4 > 100, so q > 3.16; this one binds). Use q about 3.3-3.6, rounded:

`region = { 1, 3, 10, 35, 120, 400, 1400, 5000 }` (r5/r1 = 120 > 100; r8/r4 = 143 > 100; r4/r1 = 35, Epic 20*35 = 700 > Secret 100).
Region 8 Mythic Prismatic = 50*5000*10 = 2.5M c/s. Old table ran to 15000 (too wide, q = 4.5). Income stays whole: rarity x region is an integer.

## 3. Cost curves
Use tiers: gentle (r about 1.4) to a bend, then a rising factor. Keep `Formulas.niceRound` (2 sig figs, ends 0/5).

**Slots** (user: first = 300). `cost(1) = 300`, `cost(n+1) = cost(n) * g(n)`, `g(n) = 1.4` for n <= 3, else `min(4, 1.4 + 0.15*(n-3))`. First 20, niced:

| n | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| coins | 300 | 420 | 590 | 820 | 1.3K | 2.2K | 4K | 8K | 17K | 40K |

| n | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 |
|---|---|---|---|---|---|---|---|---|---|---|
| coins | 97K | 250K | 700K | 2M | 6.1M | 20M | 66M | 230M | 840M | 3.2B |

Slots 1-4 cost under 1K total (first minutes); slots 12-13 land at the 1M mark of hour 1. Compute iteratively in Formulas (a loop over n), not a closed form. Config: `pens = { base = 300, early = 1.4, earlyCount = 3, step = 0.15, capGrowth = 4 }`. Cap slots (maxLevel 25) price to about 100B+; ok.

**Rod ladder** (replace `rods[].price`; 17 rods; luck and train curves stay):
`0, 100, 500, 2.5K, 10K, 35K, 100K, 250K | 1M, 2M, 5M, 10M, 25M, 50M, 100M, 500M, 1B`
First 8 stay as now (under 300K, hour 1); the 1-2-5-10 pattern after (x2, x2.5, x2, x2.5...) then x5 at the end. Add 3 rod entries (current list has 14).

**Reel / income / water / plants** (`base*growth^n`): reel 25 at x1.9 (not 2.8, rod-phase cost should not dwarf rods), income 50 at x1.8 early; water/plants gate on region unlocks, not pure growth.

## 4. Pacing rules
- Time to next upgrade: minute 0-5: 5-30 s; minutes 5-30: 30 s-3 min; hour 1-3: 3-20 min; later: hours. Compute `wait = cost / incomePerSec` on every shop item.
- Income doubling cadence: every 2-4 min in hour 1 (slot, rod, catch of a better rarity), every 15-30 min through hour 3, then daily-ish.
- First hour: a new thing every 3-5 min (new rod, new slot tier, a region unlock at about minutes 10, 25, 45) so a goal is always under 5 min away. Target at 60 min: about 1M coins banked or spent, income about 300-600 c/s.
- Reach 1 m/s from minute 0 (matches `training.perSecond`).
- Rewards: round to end in 0 or 5.

## 5. Sim checklist (tools/simulate_economy.luau)
1. Common earns >= 1 c/s everywhere; no species shows 0.
2. Region 1 Legendary >= 30, Mythic Prismatic = 500, Secret = 100 normal.
3. Secret(i) < Common(i+4) and < Epic(i+3) for all i (test exists for the old table; update it).
4. First slot <= 300 and first rod <= 100; each item's wait in the bands above.
5. At 60 min of an average player: about 1M coins, 8 rods owned, 10-13 slots.
6. No price repeats a digit pattern twice in a row; all prices end 0 or 5.
7. Ratio between neighbouring prices is never under 1.3 (no flat doubling) and never over 5 before 250K.
8. Offline earnings and the Income upgrade do not break the 1M-at-60-min target.
9. Update docs/ECONOMY.md and tests/config.spec.luau when Config changes.
