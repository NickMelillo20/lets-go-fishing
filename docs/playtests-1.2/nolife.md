# nolife: 15 h a day for a week, never idle

## What I ran (all headless, in `players/nolife`)
- `lune run tools/nolife.luau <seed> 105 <value|cheapest> <overhead s>`: 20 seeds each of value buying with 14 s and with 20 s per cast overhead, and cheapest-first with 14 s (60 runs of 105 played hours). 8 of the value seeds again for 500 h. Summary: `python an.py value14`.
- Player: 8 fish per cast, half PERFECT and half GREAT meter, 40% of the time at the pond while a region is locked, sells the bag every 5 min, claims everything at once. 15 h played a day, 9 h offline at 25% (8 h cap), playtime gifts and streak each day. Once nothing is left to buy, every cast hunts missing Index entries.
- My copy of `EconModel` differs from the original in one rule: the 15 luck cap covers only rod x depth, as in the real game (`AnimalStats.castLuck`, `Progress.luckBonus`). The original caps the whole product. It changes no conclusion here.
- Not modelled: Robux, Christmas, lake item, pond pop-ups, Super Lucky Cast tokens. All of these would only make the end come sooner.
- Unit tests: 153 passed.

## Numbers (20 seeds: min / median / max)
| | value, 14 s | cheapest, 14 s | value, 20 s |
|---|---|---|---|
| Region 20 open (h) | 6.5 / 7.0 / 7.8 | 6.8 / 7.4 / 8.1 | 6.4 / 7.4 / 8.2 |
| Last purchase, all 177 bought (h) | 6.7 / 7.8 / 8.4 | 7.5 / 8.3 / 9.2 | 7.6 / 8.3 / 9.3 |
| Longest wait in hour 3-4 (min) | 4 / 8 / 17 | 5 / 10 / 19 | 5 / 8 / 13 |
| Longest wait in hour 6-7 (min) | 8 / 10 / 13 | 9 / 10 / 13 | 8 / 10 / 17 |

| Value, 14 s, median at | 5 h | 8 h | 10 h | 50 h | 100 h |
|---|---|---|---|---|---|
| Coins held | 4.0e17 | 1.5e21 | 1.5e22 | 4.3e23 | 1.1e24 |
| Income per s | 4.3e15 | 1.8e18 | 1.9e18 | 2.8e18 | 3.1e18 |
| Reach (m) | 2.2e8 | 1.0e9 | 1.0e9 | 1.0e9 | 1.0e9 |
| Index (of 480) | 161 | 198 | 211 | 315 | 410 |

Buys per hour (median): 80.5, 26.5, 15.5, 12.5, 12, 10, 9, 9, then 0 for good.
Last ten buys (seed 1, h 6.9 to 7.7): Stormforged Rod, Ads 57, Ads 58, Hook 20, Polish 20, Water 7, rod 27, Ads 59, Ads 60, Void Rod. The Void Rod was the last buy in all 20 seeds.
Index on 8 seeds: 450 at about 139 h, 470 at about 175 h, all 480 at 173 to 219 h (12 to 15 days at 15 h).

## Findings, worst first

### 1. TOP MONEY board stops working at 9Qi, reached in hour 5 to 6
- HURTS, confirmed by code and numbers; not run against a real DataStore.
- `src/server/Services/LeaderboardService.luau:67` (`MAX = 9e18`) and `int()` at about line 111 clamp lifetime coins, because an OrderedDataStore holds int64. Lifetime coins pass 9e18 at 5 / 5.5 / 6 h (14 s) and 5 / 6 / 7 h (20 s), before region 20.
- Expected: more coins, higher rank. Actual: everyone past that point shows `9Qi`. Ties go to the lower userId (`Util/Board.luau`), and the store returns only 10 of the tied players. At 100 h a player has earned 1.1e24, about 120,000 times the cap.
- This is the only public competition a finished player has.
- Smallest fix: store a sortable log, for example `math.floor(math.log10(coins) * 1e15)`, in a new store name and convert back for display.
- Live `daf2583` has the same clamp, but its last rod costs 1e16, not 1e21, so it bites much later there. I did not simulate live.

### 2. Luck does nothing for which fish you get from region 11 on, about hour 1.3
- HURTS, confirmed. `src/shared/Util/Genetics.luau:138-172` (`LUCK_SHARE`, `TOP_LUCK_CAP = 2`).
- Reproduce: `lune run probe_s.luau`. In regions 11 to 20 the rarity table at luck 2 is identical to luck 1000. In regions 1 to 10 nothing changes past luck 7.
- At the moment region 11 opened, every one of 20 seeds had at least rod x1.75, plants +20% and 12 milestones. That is x2.35 before depth, boosts or the meter, so already past the limit.
- What this makes empty from then on, for the species roll:
  - the "+1% luck forever" of about 70 of the 83 milestones reached in 105 h, and all luck from achievements;
  - the later plant tiers (up to 1.5Qi coins), whose only stat is luck;
  - 2x Luck boosts, Lucky Waters, and the depth bonus;
  - the paid charms: Lucky Charm x1.5 (199 R$) and Golden Charm x2 "BEST LUCK", FOREVER (449 R$). They feed only `Progress.luckBonus`, so they still help Prismatic Eggs, but not normal catches there.
- Still working: rods, through their lures (tag, size, mutation, variant), Shiny Polish, and the meter's shine bonus.
- The tier limit itself is the user's own decision (pacing v11). The part to decide is that the game keeps selling and awarding luck after it stops working, and LuckRoll keeps multiplying it on screen.
- Smallest fix: let luck above the useful amount feed the Shiny / Prismatic chance, at a small rate. That also gives milestones and the Index hunt a purpose. It needs a balance run.
- Live: same constants in `daf2583`, so regions 11 to 16 very likely have it too.

### 3. Nothing to buy after about 8 h; coins and Reach have no use
- HURTS, confirmed. All 177 upgrades are gone at 7.8 h (median). The next 97 h have no purchase at all. At 105 h the pile is about 1,150 Void Rods.
- The user's 10 h target is for an average player, so 8 h for a no-lifer fits it. The gap is what comes after, until rebirths exist.
- What is left: Index 211 to 480, the achievements `cast20k`, `catch25k` and `train10h`, and daily / weekly quests. Quests pay coins, Reach, luck or boosts, and none of these does anything useful by then. Milestones after number 40 (200 finds, about 8 h) give only luck, see finding 2.
- `train10h` needs about 7 more hours at the pond after the last region, when Reach is useless.
- Smallest fix before rebirths: titles or decorations on milestones 50, 60, 70, 80, 90 and 96. Config only (`Economy.milestones.rewards`). The Index hunt has the length for it: number 50 at 25 h, 60 at 45 h, 70 at 66 h, 80 at 90 h, 96 at about 200 h.

### 4. Milestones are not "forever"
- MINOR, confirmed. 160 species x 3 variants = 480 entries, so milestone 96 is the last. With a full Index, Rewards still lists the next two, at 485 and 490 of 480 (`src/client/RewardsPanel.luau`, loop after line 217).
- The daily quests "discover 1" and "discover 3" and the weekly "discover 15" cannot be done by that player either (`Progress.dailyQuests` picks by day only).
- Smallest fix: stop the loop when `at > AnimalStats.indexTotal()`. Reached only after about 200 h, so low priority. Live: same logic likely.

### 5. A player who never sells gets a "BAG FULL: SOLD 1" card on every catch
- MINOR, read in code, not seen on screen. At about 180 catches an hour the bag reaches 500 in roughly 3 h. Then `FishingService.luau:322` fires `SoldFish` with `bagFull` for each catch and `SoldPopup.luau:63` shows it.
- The rule itself is right: the worst bag fish or the new catch goes, never a tank fish, and new Index entries are kept.
- Smallest fix: show the card once per visit, then a small toast.

### 6. Tool only: the bot never claims seven region achievements
- MINOR, confirmed. `tools/EconModel.luau:533` needs a found Secret, but regions 1 to 7 have none. The game needs 8 normal finds (`AnimalStats.achievementProgress`). Every bot run therefore misses 7 x (10 min of income + 5% luck). Real players are slightly faster than the bot.
- Fix: count normal finds, as the game does.

## Asked and fine
- Waits after hour 3: median longest wait per hour is 7 to 10 min, worst single wait 19 min. A run has 1.5 waits over 10 min after hour 3 (median, value, 14 s), 5 at most. No dead hour before the last purchase.
- Big numbers: 1.1e24 shows as `1.1Sp`, suffixes go to `Dc` (1e33), and one second of income still lands exactly enough at that size.
- Save size: 523 of the longest animal records are about 95 KB and a full Index about 18 KB (estimate from made-up records), far under 4 MB.
- Full tank: a better fish replaces the worst one. Income still rises 1.7x from 8 h to 100 h through better rolls.

## What felt good
- Hours 0 to 7 always have a purchase within minutes, and all upgrade types finish within the same hour.
- The Void Rod really is the last buy, a clear finish line.
- The Index hunt is long and steady: about 2 new entries an hour between 20 h and 100 h.

## Not tested
Studio, real DataStores, network load of a full save sync with 500 bag fish, Robux and Christmas items, rebirths (not built), and the real length of a late cast. By the config, the reveal of a region 20 Secret alone is about 13 s, so the 20 s column is the more realistic one.
