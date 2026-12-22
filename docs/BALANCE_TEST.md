# Balance test (branch claude/balance-test, never merge into main)

20 regions, last rod 1Sx, no rebirth yet. Studio file: `LetsGoFishing-BALANCE-TEST.rbxlx`. Own save names (`BalanceTest_...`).

- **Rule:** each region has a shopping list: 1 Hook level, 1 pond level, 1 Shiny Polish level, 1 rod (2 in regions 14-20), 3 Aquarium Ads levels, 1 tank slot (to region 17), and water or plants in turns. Prices are shares of what an average player earns in that region.
- **Fish income:** regions 1-2 as in the game, then about x4.4 per region.
- **Aquarium Ads:** 60 levels, each about +5% on top of the last.
- **Shiny Polish (new):** 20 levels, +5% Shiny and Prismatic chance each (x2 at the end).
- **Achievements:** at most 20 s of income in coins; milestones pay no coins.
- **Placeholders:** regions 17-20 use tinted copies of older fish, their eggs and The Dreaming Void's backdrop.
- **Left out:** the save migration test for Aquarium Ads. Before any of this goes live, old saves need a real migration.

Check: `lune run tools/playtest_bot.luau <persona> <seed> 20`.
