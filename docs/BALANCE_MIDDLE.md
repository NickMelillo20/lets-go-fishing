# Middle balance test (branch claude/balance-middle, never merge into main)

The live game at `daf2583` with a balance between live and `claude/balance-test`. Studio file: `LetsGoFishing-MIDDLE-TEST.rbxlx`. Save names start with `BalanceTest_`, so it never touches live saves.

- **From live:** the quick opening (about 35 buys in 10 minutes, first water and plants early), dice lures, rarity balance.
- **From the new balance:** 20 regions, 1Sx last rod, one Hook, pond, Shiny Polish and rod level per region, 60 Aquarium Ads levels, achievements pay at most 20 s of income.
- **Own numbers:** fish income about x4.6 per region from region 3; pond Reach 1, 5, 10, 20, 30, 35, 60, 200, 350, 500, then up to 400,000.

Median of 20 simulated new players (live / new / middle): region 5 at 9 / 16 / 12 min, region 8 at 47 / 48 / 35 min, last rod at 4.8 / 8.8 / 8.6 h, longest wait after hour 5: 228 / 18 / 12 min.

Regions 17-20 have their own 32 fish and eggs (`Blocks/Regions17to20.luau`, `Config/EggLooks`); only their backdrops are still borrowed from The Dreaming Void. The `9 -> 10` save test is left out: old saves need a real migration before any of this goes live.

## Remade fish (test branch)

All 128 fish of regions 1-16 and the 32 Christmas event fish have new block models in the style of regions 17-20 (10-70 boxes each). The six Christmas Egg animals and the Christmas Tree are unchanged. Egg looks, odds, prices and income are unchanged.
