# Spender test (small, mid, whale)

Nothing was bought. Every pass and product was put into a private copy of the bot with the effect its real code gives it.

## What I ran
- `spender/tools/playtest_bot.luau <persona> <seeds> <hours> "<second>:<item>*<n>,..."` (my copy). It prints the median over the seeds. `cheapest_first` ran 9 seeds and 14 h, `casual` 5 seeds and 24 h.
- `spender/probe/sat.luau` (does luck change the odds table?), `satlive.luau` (same on daf2583), `egg.luau` and `egg11.luau` (Prismatic Egg odds), `receipt.luau` (the real ShopService.luau with Roblox stubbed), `tools/lure_income.luau`, unit tests (153 passed).
- Noise: medians move by about 0.2-0.3 h. Treat smaller differences as zero.

## Hours to the last rod (free player: region 20 at 7.45 h, last rod at 8.48 h)
| Item, bought in minute 1 unless noted | R$ | Last rod | Saved |
|---|---|---|---|
| 2x Reach (sale / pass) | 49 / 99 | 5.55 h | **2.9 h** (casual: 4.6 h of 16.1 h) |
| Lucky Charm + Golden Charm | 648 | 8.48 h | **0** |
| Luck Potion / Clover 1 h / Clover 3 h | 15 / 49 / 99 | 8.48 h | **0** |
| 5 Super Lucky Casts (sale / normal) | 10 / 99 | not reached in the 8 h sale run / 8.48 h | 0 (still x3 Shiny chance) |
| Coin Bag 1 h, and Starter Bundle | 49 / 79 | both 8.19 h | 0.3 h |
| Coin Chest 3 h, and Big Bundle | 99 / 149 | both 7.71 h | 0.8 h |
| Mega Bundle 6 h | 249 | 7.07 h | 1.4 h |
| Fast Reveal | 100 / 149 | 8.05 h | 0.4 h (assumes 5 s saved per catch) |
| Rainbow / Void / Glitch Lure | 69 / 299 / 499 | 7.77 / 7.70 / 7.30 h | 0.7 / 0.8 / 1.2 h |
| All three lures | 867 | 6.51 h | 2.0 h |
| 10 Prismatic Eggs at minute 1 / 1 h / 5 h | 999 | 8.28 / 7.83 / 7.84 h | 0.2 / 0.65 / 0.65 h |
| 10 Christmas Eggs at minute 1 / 1 h | 799 | 8.31 / 8.16 h | 0.2 / 0.3 h |
| One Reach pack (39 / 99 / 179) | | 8.27 h | 0.2 h; the 179 one at 5 h saves 0.6 h |
| **Mid spender**: both sales, Rainbow Lure, Starter Bundle | 297 | 4.98 h | 3.5 h |
| **Whale A**: nearly every item once, 50 Christmas Eggs | 7,450 | 3.50 h | 5.0 h |
| **Whale B**: 23 Reach Chests, 10 Prismatic Eggs | 5,116 | **0.18 h** | the whole game |
| Whale B with 20 eggs, all passes and lures, Mega Bundle | 8,127 | 0.04 h | the whole game |

## Findings, worst first

### 1. BREAKS (confirmed): paid luck does nothing after about the first hour
- `Genetics.rarityEntries` (`src/shared/Util/Genetics.luau:141`) lifts a rare tier at most to the weight of the tier below, and a common top tier at most x2. A free player's own luck already reaches both limits.
- Test: multiply luck by 3 (both charms) and compare the odds table of every cast. Changed casts, good player: 25% in minutes 0-10, 1% in minutes 10-60, **0% of about 5,000 casts after hour 1**. Player with a poor meter: 64%, 21%, 0%.
- Items hit: Lucky Charm (199), Golden Charm (449, "BEST LUCK"), Lucky Boost, Luck Potion, both Clovers, the luck half of all three bundles, the x5 luck of Super Lucky Casts, the 2x luck of the Christmas reward.
- Paid luck still moves Prismatic Egg odds in regions 3-11 (see 3 for region 11).
- Expected: "x2 Luck, forever" gives visibly better fish. Actual: the luck roll before the hatch shows the charms multiplying, with no effect on the odds.
- The cap itself was the user's call (v11, "paid luck too"). That it makes the charms worth zero is probably not known.
- Live daf2583: same function, same test, same result (0% after 10 minutes for a good player).
- Smallest fix: let charm and boost luck also raise the lure quality roll (tag, Shiny, size) by a small capped factor. Otherwise stop selling luck items.

### 2. BREAKS (confirmed): Reach Chests skip the whole game
- One pack never opens more than one region (scanned 0 to 1.1B m). Nothing limits repeat buying, and each pack is a share of current Reach, so they compound (x1.9 each).
- 23 Reach Chests = 4,117 R$ = region 20 in minute 1. Alone: last rod at 1.09 h. With 10 Prismatic Eggs: everything bought at 11 minutes.
- Code: `Shop.luau` reachPack3 (`share = 0.9`), `Progress.reachPack`, `ShopService.grantItem`. No cooldown.
- Live: same code. 18 chests (3,222 R$) reach 50,000,000 m, its last region.
- Smallest fix: hide the packs while the player has not yet caught a fish in their deepest region, or limit them per day. A paid receipt must still be granted.

### 3. HURTS (confirmed): in region 11 the Prismatic Egg gets worse with more luck
- Region 11 weights are Mythic 14, Secret 24 of 100. Mythic is under the 15% line and gets the full luck x10. Secret is over it and gets at most x2.
- Secret chance per egg: 9.7% at luck 3, 4.0% at 8, 2.2% at 15, 0.4% at 90. One free fish there: 34.8%. Average base income per roll: egg 43.6M, free fish 78.5M (before the egg's Prismatic and x5).
- So a Golden Charm or Luck Potion lowers what a 999 R$ purchase gives. The odds card shows the true numbers, so it is not a wrong display.
- `Genetics.luau:178-207` with `Eggs.luau` region 11. Live has the same weights and result.
- Smallest fix: in `premiumEntries`, give every kept tier the same luck rule, or never let a tier pass the one above it.

### 4. HURTS (confirmed): the egg's "x10 luck, only its rarest tiers" is not true in regions 16-20
- Those regions have two tiers. Both stay in, and luck stops at x2. Egg: Mythic 35.1%, Secret 64.9%. A normal free cast at luck 2 or more: exactly the same.
- Regions 12-15: luck does nothing either, but the Legendary tier is removed.
- Still true: always Prismatic, x5 income, better size and tag. Shown odds equal rolled odds in all 20 regions, because the card and the server use the same function.
- The sentence is in `Shop.luau` (prismaticEggs10 `desc`). The normal tile shows SEE THE ODDS in its place, so few players see it.
- Smallest fix: drop "x10 luck, only its rarest tiers" from the text.

### 5. HURTS (confirmed in the bot): coin-bought luck is dead too, so late rods and plants do not speed anything up
- Never buying plants: region 20 at 7.46 h. Stopping at rod 9 of 29: 7.36 h. Buying everything: 7.45 h.
- Same cause as 1. Rod lures add about 0-6% income (`tools/lure_income.luau`), so the 1Sx rod is a trophy. This touches the "no upgrade type ignored" target.

### 6. HURTS (confirmed by the numbers): bundles cost more than their useful half
- Starter Bundle 79 plays exactly like Coin Bag 49. Big Bundle 149 plays exactly like Coin Chest 99. Follows from 1 and goes away with it.

### 7. MINOR (confirmed by reading): paid boost time runs while the player is offline
- `Progress.grant` stores an end time from `os.time()`. A Mega Bundle buyer who leaves after 1 h loses 5 h. I found no warning in the client.
- Fix: say "real time" on the card, or count play seconds.

### 8. MINOR (confirmed): eggs hatched at once are mostly wasted
- Christmas Egg income is fixed at hatch and a Prismatic Egg uses the deepest region at that moment, so minute-1 eggs are outgrown quickly. Waiting is possible (LATER). The shop does not suggest it.

### 9. MINOR (confirmed): a pass can be missing for one visit
- If Roblox's ownership check fails 3 times at join, or stays "no" about 6 s after a purchase, the pass is off until the next join. `ShopService.luau` `ownsPass`. Nothing is lost for good.
- Fix: ask again every few minutes.

## Purchases lost or granted twice: none found
Real ShopService code with stubs. Granted exactly once in each case: same receipt twice; two calls at the same moment; save fails then retry; save fails, server crashes, retry on the old save; error before or during the grant; player gone or save not loaded. An error after the receipt mark also does not grant twice. Lures come back on rejoin. Two receipts for the same lure charge twice and give one lure, but the shop blocks that and the server logs it for a refund.

## Stacking
- No runaway except Reach packs. Timed coins are x2 and add time, not strength. 2x Reach stacks with 2x/3x boosts and pond pop-ups, which is bounded. All three lures add about 95% income on the first rod and 118% on the last (`lure_income.luau`). CLAUDE.md says "x2 together", so this is close.
- There are no fixed-amount coin packs, so late prices cannot make one worthless.

## What is left for a whale after one hour
- Whale A: region 14, rod 15. Two to three hours of normal play left.
- Whale B: nothing to buy. Coins pile up (4e22 at 1 h, dearest item 1e21). Only the Index is left: 67 entries at 1 h, 182 at 3 h, then no new ones through hour 7 in the one seed I printed.

## What felt good
- 2x Reach at 49-99 R$ is a very strong and honest buy, maybe too cheap: it saves more than all three lures (867 R$).
- Lures are useful all game long. Reach pack cards show the exact metres.

## Not tested
- Real Roblox purchases, Studio, how the cards look, the ProfileStore library itself.
- Fast Reveal's 5 s per catch is my estimate (a common reveal is 6.5-8 s in the config).
- Not in the bot: pond pop-ups, the hourly lake item, Christmas event fish and the 32-fish reward, offline income.
- Whale runs keep the bot's habits (cheapest item first, 40% pond time).
