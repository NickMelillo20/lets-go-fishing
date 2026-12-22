# Middle balance test (branch claude/balance-middle)

> Combined with test 22 on branch `claude/combined` (test 23). Fish income there is x0.88 (region 3) to x0.15 (region 20)
> of the numbers below, because the new luck totals make better fish. Save names still start with `BalanceTest_`.

The live game at `daf2583` with a balance between live and `claude/balance-test`. Studio file: `LetsGoFishing-MIDDLE-TEST.rbxlx`. Save names start with `BalanceTest_`, so it never touches live saves.

- **From live:** the quick opening (about 35 buys in 10 minutes, first water and plants early), dice lures.
- **From the new balance:** 20 regions, 1Sx last rod, one Hook, pond, Shiny Polish and rod level per region, 60 Aquarium Ads levels, achievements pay at most 20 s of income.
- **Own numbers:** fish income about x4.6 per region from region 3; pond Reach 1, 5, 10, 20, 30, 35, 60, 200, 350, 500, then up to 400,000.

Median of 20 simulated new players (live / new / middle): region 5 at 9 / 16 / 12 min, region 8 at 47 / 48 / 35 min, last rod at 4.8 / 8.8 / 8.6 h, longest wait after hour 5: 228 / 18 / 12 min.

Regions 17-20 have their own 32 fish and eggs (`Blocks/Regions17to20.luau`, `Config/EggLooks`); only their backdrops are still borrowed from The Dreaming Void. The `9 -> 10` save test is left out: old saves need a real migration before any of this goes live.

## Remade fish (test branch)

All 128 fish of regions 1-16 and the 32 Christmas event fish have new block models in the style of regions 17-20 (10-70 boxes each). The six Christmas Egg animals and the Christmas Tree are unchanged. Egg looks, odds, prices and income are unchanged.

## Luck, rods and rewards (2026-12-22)

User asks: rods, Hook and plants should matter more, and paid luck should always do something. Numbers below are from
the config and `lune run tools/rod_sim.luau 9 22`.

### Rules
- **Luck has no cap.** Each region has two odds lists in `Config/Eggs`: `rarityWeights` (luck x1) and `luckyWeights`
  (the far end, x4,096). Luck moves the odds from the first towards the second, so more luck always helps. The first
  doublings do the most.
- **Every rod is made for a region.** With an older rod than the newest one made for the region, luck and Reach are
  x0.75 for each rod you are behind, never under x0.2. Slower, never locked. A newer rod gives no extra beyond x1;
  its better lures still count. Luck uses the region you fish in; pond Reach uses your deepest region.
- **Every catch pays Reach:** 0.02% of the way to the next region for the most common tier, up to 0.1% for the best
  tier, at least 1 m. Times rod, Hook, plants, the 2x Reach pass and Reach boosts.
- **Fishing Hook:** still 5% less time between fish per level, and now +4% Reach per level, at the pond and per catch (+80% at level 20).
- Pond numbers are unchanged (user: "leave it").

Chance of the best tier per fish (before the Index boost):

| Region | Luck x1 | x2 | x10 | x100 |
|---|---|---|---|---|
| 1 Coral Cove (Legendary) | 2.0% | 2.7% | 4.0% | 6.3% |
| 8 The Forgotten Deep (Secret) | 1.4% | 2.0% | 3.3% | 5.6% |
| 12 Boneyard Abyss (Secret) | 3.0% | 4.3% | 7.1% | 12.2% |
| 16 (Secret; 17-20 now mix in Divine, see `Config/Eggs`) | 6.1% | 9.0% | 15.3% | 26.6% |

### Region of every rod

| Region | Rods | Region | Rods |
|---|---|---|---|
| 1 | Twig | 11 | Tidecaller |
| 2 | Bamboo | 12 | Pearl |
| 3 | Willow | 13 | Riptide |
| 4 | Reed | 14 | Storm |
| 5 | Cork, Brass | 15 | Nautilus |
| 6 | Driftwood | 16 | Abyssal, Kraken |
| 7 | Fiberglass | 17 | Maelstrom, Leviathan |
| 8 | Seaglass | 18 | Trident, Ember |
| 9 | Carbon | 19 | Glacier, Atlantean, Bone |
| 10 | Coral | 20 | Dragonscale, Stormforged, Starlight, Void |

Where a region has several rods, the last one is the full match.

### Paid luck charms

User, 2026-12-22: the 2x charm should turn 25% into 50%. On top of their share of the luck total, the charms multiply the
odds of the region's best tier (`paid` in `Genetics.rarityEntries`), always under `luckyWeights`. Chance per cast that the
best tier swims by (8 fish, normal luck of a free player there):

| Region | No charm | x1.5 | x2 | Both (x3) |
|---|---|---|---|---|
| 1 | 22% | 34% | 43% | 55% |
| 4 | 51% | 69% | 78% | 86% |
| 8 | 25% | 38% | 49% | 59% |
| 12 | 54% | 71% | 82% | 86% |
| 16 | 83% | 94% | 98% | 99% |
| 20 | 87% | 96% | 98% | 99% |

### Plants

Reach counts at the pond and on every catch.

| Plants | Luck before | Luck now | Reach now |
|---|---|---|---|
| Seagrass | +5% | +25% | +5% |
| Kelp Patch | +10% | +50% | +10% |
| Soft Coral | +20% | +100% | +15% |
| Sea Anemones | +30% | +150% | +20% |
| Glow Coral Reef | +50% | +200% | +30% |
| Ancient Garden | +75% | +300% | +40% |

### Quests
- 5 daily and 5 weekly quests (was 4 and 4), from bigger pools. Goals are small enough that a player with 15 minutes a day
  can finish 3 of 5 daily quests on most days, and weekly quests in a normal week (cast 100, catch 125, play 90 min).
- Reach quests pay a share of the way to the next region: daily 3% or 4% (at least 100 m), weekly 10% (at least 500 m).
- Milestones, playtime gifts and achievements that pay Reach give at least 1% of the way to the next region, a finished
  region or its Secret at least 2%. Before, most of them were worth nothing in deep regions.
- Regions 9-20: new achievements for 2, 4 and 6 different normal animals. They pay flat Reach, about 2%, 3% and 5% of
  the way to the next region.

### Before and after

Median simulated time to open a region (free player, 40% of the time at the pond). Before = 3 seeds, after = 9 seeds.

| Player | Region 5 | Region 8 | Region 12 | Region 16 | Region 20 |
|---|---|---|---|---|---|
| Before, matching rod | 9.7 min | 33 min | 1.82 h | 4.25 h | 7.49 h |
| Before, one region behind | | | | | 7.50 h |
| Before, no rods | | | | | 7.53 h |
| After, matching rod | 9.7 min | 29.8 min | 1.60 h | 3.12 h | 5.03 h |
| After, one region behind | 11.6 min | 39.2 min | 1.83 h | 3.35 h | 6.29 h |
| After, no rods | 15.9 min | 69.9 min | 3.46 h | 8.29 h | 13.66 h |
| After, no Hook | 9.8 min | 33.3 min | 1.83 h | 3.59 h | 6.23 h |
| After, no plants | 9.7 min | 31.6 min | 1.80 h | 3.33 h | 5.90 h |
| After, both luck charms (x3) | 9.5 min | 29.8 min | 1.63 h | 3.06 h | 4.95 h |

Compared with the matching player at region 20: one region behind takes 25% longer, no rods x2.7, no Hook 24%,
no plants 17%. The matching player makes 37 buys in the first 10 minutes, waits at most 8.2 min for a buy before
region 20 and has the last rod at 6.39 h.

Watch:
- Players who never stop reach region 20 sooner than before (5.03 h, was 7.49 h). The simulated casual player takes 9.8 to 10.6 h (goal: about 10 h), the fastest one 4.2 to 4.9 h.
- Paid luck gives better fish, not much speed: both charms open region 20 about 10% sooner (7 seeds).
- Opening region 17 or 19 puts a player two rods or more behind for a moment, so pond Reach drops until the next rod.

## Player tests (2026-12-22)

Played before the luck, rod and reward changes above, so these times are older.

Agents played this version as different players, on the balancing model and on a fake server that runs the real
server code. Full reports: `docs/playtests-1.2/`. Not covered: Studio, real phones, real purchases, real DataStores.

| Player | Region 20 | Last rod |
|---|---|---|
| Best route found (speedrun) | 3.4 h | 4.2 h |
| Free player, no breaks | 7.0-7.5 h | 7.8-8.5 h |
| 40 min a day | day 14 | |
| 15 min a day | about day 32 | |

Fixed on this branch:
- Top Money board: coins past 9Qi all tied (also in live). Now stored by logarithm above that; old rows still count.
- Pond Reach needs 3 seconds in a row in the circle (those seconds are paid), so a teleporting client can't fish and
  train at once.
- Income quests use the best possible tank, so emptying the tank does not finish them.
- Feedback cooldown can't be skipped by leaving.
- Limbs swim as one piece (glowing tips no longer drift off wings).
- Index pictures show the whole animal. Guide arrow is no longer blocked by a reward, and points to the dock in a new
  region.
- Text: Shiny Polish number, Christmas "first 16 regions", no "Discover 485" row.

Decided or fixed since:
- Reach Chests stack without limit: accepted by the user (2026-12-22), not a bug.
- Paid luck did nothing after about the first hour: fixed, luck has no cap (see "Luck, rods and rewards").
- Rods, Hook and plants barely changed the speed: fixed, same section.

Open, needs a decision: nothing to buy after the last upgrades until rebirths.

Done for the 1.2 release: the real store names are back and saves upgrade in step 12 -> 13. Old note: apply a reviewed version of
`docs/playtests-1.2/migration_11_12.diff` (draft), and shut old servers down when publishing.

### Shiny Polish, the late game gold sink

User, 2026-12-22: 50 levels to sink gold into; at the end Shiny in 1 of 5 to 8 fish and Prismatic in 1 of 10 to 12, because
rebirths (later) will pay gems for them. Prices 500M (about region 8) to 1Sx, about 6Sx in total. Each level adds 1% Shiny
and Prismatic chance, and the Prismatic kinds another 14% on top: x1.5 and x12 at level 50. The design branch had x6 and x48;
with the luck totals of test 22 that gave 1 in 3 for both.
