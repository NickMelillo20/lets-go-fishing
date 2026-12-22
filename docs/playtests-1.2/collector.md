# collector: 100% of everything

## What I ran
- `lune run tests/run.luau`: 153 passed.
- `tools/playtest_bot.luau`: completionist and cheapest_first, seeds 1-5, 12 h; completionist seeds 1-3, 24 h; casual seeds 1-3, 24 h.
- My probes in `players/collector/probes/`: `collect.luau` (exact subset DP for the Normal index, exact variant chances over every lure total, 12 simulated full collections per case, 300 simulated Christmas collections through `Util/Christmas.roll`), `odds.luau`, `regions.luau`, `luckpieces.luau`, `funnel.luau`.
- Assumptions of the full-collection times: 15 s per catch (meter, cast, catch beat, reveal, SELL on the dock), 4 fish in view at the start, then one per 0.79 s (Hook 20), Void Rod lures, player always taps a species that still misses the variant. Not measured in Studio. 5 s more or less per catch moves the 129 h by about 37 h.

## Numbers
| Goal | Expected | Compared with rods done (7:51-9:06 h, 10 bot runs) |
|---|---|---|
| Normal index 160/160 ("all", Completionist) | bot 6:57-8:11 h (casual 14:15-14:20) | 27-75 min BEFORE the last rod |
| One region, Normal 8/8, end-game luck | 14-22 fish watched, about 9 catches | bot: 8-21 min after opening for regions 1-6, mostly 1-5 min from region 8 on |
| Whole Normal index, only its own catches | 360 fish, 177 catches, 0.8 h | index boost makes it very quick |
| Shiny set, 160 | 1,763 casts (exact), 8.5 h (sim) PERFECT; 11.3 h GREAT | about as long as the whole game |
| Prismatic set / 480 of 480, PERFECT + max polish | 1 in 164; 26,280 casts (exact); sim 129 h (108-149) | about 14x the game |
| same, GREAT + max polish | 1 in 219; 174 h (154-205) | about 19x |
| same, GREAT, no polish | 1 in 437; 323 h | about 36x |
| same, PERFECT + polish + Christmas Tree | 1 in 82; 63 h (55-73) | about 7x |
| Achievements | 100 in total, 6 really open at 9 h (seed 1): catch5000, catch25k, cast2500, cast20k, train10h, play10h (the bot shows 7 more, see finding 8) | catch25k about 104 h and cast20k about 83 h at 15 s each |
| Milestones | 96 possible (480 / 5); bot has 37-39 at 12 h | after no. 40 (200 found) each pays only +1% luck |
| 32 Christmas fish | exact 1,440 fish, sim median 1,392, p95 1,882: 27 min at Hook 20, 40 min at Hook 10 | needs region 16: 3:42-4:35 h (casual about 7:40) |
| Christmas Tree | 1 in 250 fish: about 3 min at Hook 20 (p95 9 min) | easy |

Christmas is possible before 2026-12-26 12:00 UTC for anyone who can still play about 5 h (casual about 8.5 h). The Tree also halves the Prismatic grind, and it can no longer be caught after the event.

## Findings, worst first

### 1. HURTS, confirmed: luck does nothing in regions 11 to 20, and luck is most of what collecting pays
- `src/shared/Util/Genetics.luau`, `rarityEntries` (`LUCK_SHARE` 0.15, `TOP_LUCK_CAP` 2). From region 11 on, the fish odds are identical at x2, x5 and x40 luck (`probes/odds.luau`). Region 8 stops changing at x4.0, regions 9-10 at x2.9.
- The rod alone gives x2 from Tidecaller on, which the bot holds when it opens region 11 at about 1:30 h. Luck is not used for Shiny, Prismatic, tag, size or mutation: those use the meter grade, Shiny Polish, lures, Super Lucky Cast and the Tree.
- Dead from about 1:30 h of a 9 h game, when fishing the deepest region: the luck of 54 achievements (+285% in total), milestones (+1% each), plants, Lucky Waters, 2x luck boosts, the 2x luck of the Christmas reward, and the paid Lucky Charm (199 R$), Golden Charm (449 R$, tag "BEST LUCK"), Lucky Boost and Luck Potion. They still work when going back to regions 1-10.
- Tried to disprove: the Prismatic Egg uses another function (`premiumEntries`) but gives Mythic 35.1% / Secret 64.9% in region 20 at every luck I tried (10, 40, 400). So the shop line "More luck (a boost, Lucky Waters) moves the rarity odds" (`src/client/ShopPanel.luau:365`) is untrue there.
- The caps are a user decision (CLAUDE.md, v11), so this is about the consequence, above all for the paid items.
- Smallest fix: let luck beyond the useful part raise Shiny / Prismatic chance a little (a small exponent in `shineMult`); it also shortens finding 2. Otherwise say on the paid cards where luck helps.
- Live daf2583: yes, `Genetics.luau` has no diff. There it covers regions 11-16.

### 2. HURTS, confirmed: the only long goal left has no prize
- After the rods, the Shiny and Prismatic index is the one big thing left (about 8.5 h, then about 120 h more). No achievement, title, decoration or index reward exists for a finished Shiny set, Prismatic set or 480/480. The discovery achievements stop at 120 (`Quests.luau:340`), claimed at 2:32 h; the milestone table stops at 200 (`Economy.luau`, `milestones.rewards`), after which only the +1% luck of finding 1 is paid.
- "Completionist" (`Quests.luau:482-489`) needs only the Normal animals and comes before the last rod.
- Smallest fix: config entries only. discoveries 200 / 320 / 400 / 480 with titles, and a per-region Shiny and Prismatic reward worth showing.
- Live: same shape (`all` = 128 Normal, last discovery goal 120).

### 3. HURTS, confirmed by code and bot totals: TOP MONEY board becomes one big tie
- `src/server/Services/LeaderboardService.luau:67` caps at `MAX = 9e18`, applied in `int()` (line 111). Lifetime coins pass that between hour 4 and hour 6 (seed 1: 2.5e18 at 4 h, 1.2e20 at 6 h, 4.3e21 at 8 h). Every player past that point has the same stored value, 9Qi, and the order no longer means anything.
- Smallest fix: store a sortable log value, for example `floor(log10(coins) * 1e15)`, in a new store and convert back for display.
- Live: the same cap exists. I did not measure when live players reach it.

### 4. MINOR, confirmed: flat Reach rewards are worth less than a few seconds
- Daily quest 100 m, weekly quest 1,000 m, region completion 500 m, first Secret 1,000 m. The pond gives 200 m/s at region 8 and 400,000 m/s at region 20: 500 m is 2.5 s, then 0.00125 s. The toast still announces "+500 m Reach" for Edge of the World.
- Milestones 185-200 pay 250,000-500,000 m, about 1 s at the last pond.
- Once region 20 is open, Reach has no use at all, and after the last rod coins have none either. Of the 8 daily reward kinds only the Super Lucky Cast still helps a finished player.
- Smallest fix: pay Reach as seconds of the player's pond rate, as coins already are, and pay finished players in Super Lucky Casts.
- Live: likely, same fixed numbers, less extreme.

### 5. MINOR, confirmed: impossible goals at the very end
- At 480/480 the Rewards panel still lists "Discover 485 animals" and "Discover 490 animals" (`src/client/RewardsPanel.luau`, the `shownAhead < 2 and k < 500` loop). Cap k at `indexTotal() / 5`.
- Daily "Discover a new animal" / "Discover 3 new animals" and weekly "Discover 15 new animals" can never be finished at 480/480. In the Prismatic phase 3 finds take about 2 h and 15 about 10 h. One of the two dailies is in 45% of days, the weekly in 31% of weeks. Skip them when too few entries are left.
- Live: yes, at 384.

### 6. MINOR, confirmed: leftovers of 16 regions
- Finishing region 16 gives titles (Void Diver, Deep Explorer). Casting to or completing region 20 gives none (`Quests.luau:433` and `:466`).
- Regions 9-20 have no completion decoration (`Quests.luau:501-513`; the comment says art is still missing).
- `src/client/PondUpgrade.luau:22`, `DECOR = 15`: the pond has 19 levels, so the last 4 buys add no gem although the comment says one more per level.
- `src/shared/Util/Funnel.luau` `EVENTS` counts regions as 16 (`region_pick`, `fish_got_away`, `cast` 128, `fish_picked` 112, `new_index_entry` 128, `pond_visit` 320). Corrected total is about 5,000 of 8,000, so nothing breaks.
- Old text: comments in `PondUpgrade.luau:3`, `IndexPanel.luau:573` and `:762`, `DiveScene.luau:834`; `docs/GAME_DESIGN.md:45-53` says 128.

### 7. MINOR, confirmed: coin and income achievements end in the first hour
- "1B coins/s" and "Earn 1T" are the last of their kind and fall at 0:59 h; the final income is about 1e17-1e18 coins/s. Nothing marks the next 8 h.

### 8. Test tool, not the game
- `tools/EconModel.luau`, `claimRewards`: `regionAch = r.done and r.secretFound`, so the bot never claims the "Discover every normal animal" award of regions 1-7 (no Secret there), and claims later ones on the first Secret instead of 8/8. The game itself is right (`AnimalStats.achievementProgress`). Effect: 7 x 5% luck and 7 x 20 s of income missing from every bot run, some others early.

## Checked and fine
- Regions 17-20 are in the depth and region achievements, `regions20`, `all` = 160, index total 480, and in the region picker, Objective, HUD and pond sign, which all loop over `Config/Eggs`.
- Every region can be finished; the rarest species has a base share of at least 1.8%.
- Christmas rolls in regions 17-20 have no event fish and fall back to a normal fish. The Tree still comes there.
- The regional coin bonus (+2%, +3% with a Secret) still matters: 20 x 2% + 13 x 3% = +79 points on a base of 350% with the last water, so +23% income.

## What felt good
- The index boost: no Normal hunt ever drags. With no timer you can wait for exactly the fish you need.
- A Shiny about every 11 catches at the end. The event is generous and fair for free players.

## Not tested
- Studio, the real seconds per catch, phone scrolling of 20 regions, paid items in the simulations, Super Lucky Casts in the collection times (x3 Prismatic on that cast), old saves.
- If 1.2 ships after 2026-12-26 12:00 UTC the Christmas numbers do not apply.
