# numbers: extreme values and config lists

Ran: `cfg.luau` (config gaps), `probe1.luau` (formatter, niceRound, 1M random values + 15,004 neighbours of round amounts), `probe2.luau` (4,000 random saves through AnimalStats/Progress, hostile values, missing keys), `probe3.luau` (20,000 random Formulas cases, caps against live, board), `playtest_bot` optimal and casual, seeds 1-3 (1.2) and 1-2 (live), with a print when lifetime coins pass 9e18. Existing tests: 153 passed, 0 failed. All scripts are in `players/numbers`.

| Check | Result |
|---|---|
| Buying at a balance equal to the price | 29,953 tries, 0 failures, balance becomes exactly 0 |
| Shown price = charged price | all 177 prices exact in the display; client and server use the same `upgradeCost` |
| Lifetime coins pass the board cap 9e18, 1.2 | optimal 4.8 / 5.2 / 5.1 h, casual 10.4 / 10.6 / 10.3 h |
| Same, live daf2583 | optimal 32.4 / 36.5 h, casual not within 40 h |
| Bot at 14 h (optimal, seed 1) | 96Sx coins, 5.9Qi coins/s |
| Price lists | all rise, all as long as `maxLevel`; 20 regions, 20 ponds, 8 species each; depth and income rise |
| Bag, sell, region and luck rules | 20,000 random cases, 0 violations |

## Findings

### 1. HURTS, confirmed: TOP MONEY stops counting at 9Qi, reached before the game ends
- `src/server/Services/LeaderboardService.luau:67` (`MAX = 9e18`), `:111` (`int` clamps), `:119` (gold is the raw value).
- Reproduce: lifetime coins above 9e18 are all stored as 9e18. `probe3.luau` gives 12 players 1e19 to 3e24 coins: all 10 rows read "9Qi", ordered by userId (`Util/Board.luau:24`), not by money. The best player is not on the board.
- Expected: the richest player is first, with the true amount. Actual: everyone past about hour 5 (fast) or 10 (casual) ties for ever. The Void Rod alone costs 1Sx, 111 times the cap.
- Which tied players the OrderedDataStore returns in its top 10 was not tested (needs Roblox).
- Smallest fix: store `math.floor(math.log10(gold) * 1e13)` for gold and decode it when the page is read. 100,000 random values came back within 1e-10. It needs a NEW store name: raw old values and encoded values cannot share a store. Copy or republish the old ranks, or offline players vanish from the board until they join.
- Live: same code. The live bot gets there at 32-37 h, so heavy live players can reach it too.

### 2. MINOR, confirmed: "1000T", "1000Qa", "1000Qi" just below a round amount
- `src/shared/Util/NumberFormat.luau:39`: the 1e-9 epsilon is applied after the tier is chosen. 999,999,999,999,999 shows "1000T"; 1e21 - 131,072 shows "1000Qi".
- The window is about 1 part in 1e14 below the amount, so players will almost never see it. 1M random values: 0 hits.
- The same epsilon can show a balance as equal to the price while it is a hair short, and the server then refuses (2,499,999,999,999 shows "2.5T").
- Fix: after the floor, if `v >= 1000`, go up one suffix. Live: same file, so same bug.

### 3. MINOR, confirmed, no route found: a NaN balance buys everything
- `src/server/Services/EconomyService.luau:26`: `data.coins < cost` is false for NaN, so the buy passes. I found no input that makes coins NaN; `addReach` already rejects NaN and infinity.
- Fix if wanted: `if not (data.coins >= cost)`. Live: same check.

### 4. MINOR, confirmed: analytics estimates still assume 16 regions
- `src/shared/Util/Funnel.luau:38` onward: `cast = 128` is grade x region x super, now 160; `fish_picked`, `new_index_entry`, `region_pick` and others have the same age. `tests/funnel.spec.luau` checks the sum of these estimates against 8,000, so that test checks old numbers. The estimated sum is 4,840, so I do not expect a real overflow.

## Checked, not a problem
- Income swallowed by a big balance: on 90Sx, 1M/s adds 0, but the bot earns 5.9Qi/s by then. A cheap fish sold at that point also adds nothing visible.
- `NumberFormat.meters` breaks above 9.2e18 m; Reach after 14 h is about 1e9 m.
- "1e+36" appears only from 1e36; the bot has 9.6e22 at 14 h.
- LUCKIEST ANIMAL: the rarest quality roll is about 1 in 1.25e12 before the species odds, below the cap.
- A water or plants level past the last tier errors (`AnimalStats.luau:352`, `:357`), as does a missing `upgrades` key. No 1.2 cap is lower than its live cap and Reconcile fills missing keys, so I found no way to get there.
- Large single steps, for the pacing agents (opinion): water level 4 is 7.5M to 20B (x2,667), plants level 3 600K to 1.5B (x2,500), rod 17 10Qa to 75Qa (x7.5 after a x2 step), income 25 20B to 150B.

## What felt good
Prices are clean at every size, the longest text is 8 characters ("999.99Qa"), and equal-balance buys always work.

## Not tested
Real DataStores, AnalyticsService with amounts above 1e18, how Roblox's player list draws a "Coins/s" of 5e18, and whether text fits on screen.
