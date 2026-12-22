# Middle balance test (branch claude/balance-middle, never merge into main)

The live game at `daf2583` with a balance between live and `claude/balance-test`. Studio file: `LetsGoFishing-MIDDLE-TEST.rbxlx`. Save names start with `BalanceTest_`, so it never touches live saves.

- **From live:** the quick opening (about 35 buys in 10 minutes, first water and plants early), dice lures, rarity balance.
- **From the new balance:** 20 regions, 1Sx last rod, one Hook, pond, Shiny Polish and rod level per region, 60 Aquarium Ads levels, achievements pay at most 20 s of income.
- **Own numbers:** fish income about x4.6 per region from region 3; pond Reach 1, 5, 10, 20, 30, 35, 60, 200, 350, 500, then up to 400,000.

Median of 20 simulated new players (live / new / middle): region 5 at 9 / 16 / 12 min, region 8 at 47 / 48 / 35 min, last rod at 4.8 / 8.8 / 8.6 h, longest wait after hour 5: 228 / 18 / 12 min.

Regions 17-20 have their own 32 fish and eggs (`Blocks/Regions17to20.luau`, `Config/EggLooks`); only their backdrops are still borrowed from The Dreaming Void. The `9 -> 10` save test is left out: old saves need a real migration before any of this goes live.

## Remade fish (test branch)

All 128 fish of regions 1-16 and the 32 Christmas event fish have new block models in the style of regions 17-20 (10-70 boxes each). The six Christmas Egg animals and the Christmas Tree are unchanged. Egg looks, odds, prices and income are unchanged.

## Player tests (2026-12-22)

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

Open, needs a decision (not changed): paid luck does nothing after about the first hour; Reach Chests stack without
limit; rods, Hook and plants barely change the speed; nothing to buy after about 8 h until rebirths.

Before a 1.2 release over live saves: remove the five `BalanceTest_` store names, apply a reviewed version of
`docs/playtests-1.2/migration_11_12.diff` (draft), and shut old servers down when publishing.
