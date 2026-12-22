# casual2: relaxed, collector and paying players, round 2

Final numbers are on the refreshed version (catchReach.share 0.0002, Hook +4% Reach per level, weekly flat Reach 500; tests 163 passed). `casual2/v1` holds the first copy. Round-1 rules are in `casual2/old`.
Run from `players/casual2`. Everything is the balance model, not Studio.

## 1. Calendar (12 seeds, median day; round 1 in brackets)
`python tools/agg.py d15 60 12` (d40 30, weekend 120). Each seed now starts in a different calendar week, so quest picks differ (round 1 used one week).
| Region | 15 min | 40 min | weekend |
|---|---|---|---|
| 5 | 2 (2) | 1 (1) | 1 (1) |
| 8 | 4 (4.5) | 2 (2) | 3.5 (4.5) |
| 12 | 8 (10) | 4 (4) | 10 (13.5) |
| 16 | 15 (20) | 7.5 (9) | 19.5 (28.5) |
| 20 | 22.5, 19-28 (32.5) | 11.5, 8-18 (14) | 32, 24-48 (47) |

First copy (old numbers): region 20 on day 23 / 10 / 33.

## 2. Rewards (`python tools/q2.py <variant> <days> 12`, 12 seeds)
Share (%) of the way INTO each region, 15 min player:
| Into region | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Daily | 1.1 | 1.8 | 2.7 | 1.9 | 2.3 | 3.3 | 4.8 | 3.8 | 6.7 | 4.7 | 2.6 | 6.7 |
| Weekly | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Achievements | 8.3 | 19 | 18.7 | 15.6 | 19.3 | 20 | 16.7 | 19 | 20 | 16.7 | 19 | 20 |
| Milestones | 1.1 | 1.4 | 1.0 | 0.3 | 0.4 | 0.3 | 0.1 | 0.1 | 0.1 | 0.1 | 0 | 0 |
| All rewards | 11 | 22 | 23 | 18 | 22 | 24 | 22 | 23 | 27 | 21 | 22 | 27 |

40 min: daily 0.6-4.2, weekly 0, achievements 8-21. Weekend: about the same. These count Reach paid directly, not the extra Reach from 2x boosts.
Turning a kind off completely (boosts included), region 20 day at 15 min / 40 min (normal 22.5 / 11.5): daily 24 / 11, weekly 22.5 / 11, achievements 24.5 / 11.5, milestones 23 / 11.5, playtime gifts 23 / 12, streak 25 / 11. A day of difference is noise.

Weekly Reach is zero because the four quests that pay it (cast 300, catch 400, earn 5 h of income, play 5 h) were never finished before region 20: 0 of 36 runs. "Earn 5 h of income" cannot be done while income still grows. Other weeklies do finish, but a boost claimed at the end of a visit runs out offline.

Still under 1% when earned (regions 8-19, 15 min player):
- Milestones: 286 of 302 claims, median 0.1%.
- Playtime gifts: 193 of 193. Region completion (500 / 1,000 m): 209 of 209.
- Achievements: 124 of 661: catch100, cast100, train15m/30m/1h, slots10, regions4, secret1, income10m; rare10 and mythic1 in regions 4-5. The new find 2/4/6 ones are fine unless found several regions late.
- Daily and weekly gap rewards: none.

Skips: none from region 5 on. Largest claim 10% of a region, best quest day 14%. The most the pools can pay in one day is 5 dailies (18%) plus 4 weeklies (40%), 58%. I did not measure regions 1-4 for this.

At least 3 of 5 dailies per session, before region 20: 15 min 42%, 40 min 82%, weekend 77%. 15 min without idling (first copy): 62%.
Never done in 15 min: cast60, catch40, catch60, dcast100, play30, play45, train (5 min), train10, train20. Rare: earn50k, shiny3 (first copy 9%, 22%).

## 3. Collector (`probes/col.py`, bot seeds 1-5, 24 h; `probes/collect.luau`, `probes/region_time.luau`)
- 160 Normal: 4.1-5.2 h (round 1: 6.9-8.2, same bot rerun). Last rod 5.9 h (8.3).
- Casual bot: 10.3-10.8 h in 3 of 5 seeds (14.2-15.1). The other two stop at 158 and 159: the bot does not go back for a second Secret, a limit of the bot.
- 480 of 480, PERFECT + polish: 120 h (103-140), round 1 129 h (108-149). Luck does not touch Shiny / Prismatic, so this is the same within noise.
- 8 of 8 in one region: 8 casts median, 10 at p90, old and new. The Index boost hides the rarer odds.
- The single best fish of a region, fishing only there: 2-3 casts median, 5-8 at p90 (old 1 and 2-3). With 0.3x luck 3-5, p90 6-9.
- Time from opening to 8/8, completionist: region 5 21 min (9), region 6 17 (13), region 8 6 (3), others equal or faster.
- First Secret, completionist: region 8 6.7 min (3.8), regions 9-10 about 4.5 (3.3), the rest within 1 min. Casual bot: 7-11 min in regions 8-14 (0.6-4.5).
- So it hurts at regions 5 and 8-10 for everybody, and in regions 8-14 for a casual with few fish in view and a random pick. No fix needed in my view.

## 4. Paid luck (`probes/odds2.luau new` exact; `probes/charm.luau`)
Normal luck = median of a free player's casts in that region (`probes/lucks.luau`, 5 seeds) x1.5 meter. Chance per cast that the best tier is among 8 fish:
| Region | luck | none | x1.5 | x2 | both x3 |
|---|---|---|---|---|---|
| 1 | 3.2 | 22 | 24 | 26 | 28 |
| 4 | 8 | 51 | 55 | 57 | 60 |
| 8 | 13 | 25 | 27 | 29 | 31 |
| 12 | 29 | 54 | 58 | 60 | 64 |
| 16 | 28 | 83 | 86 | 88 | 91 |
| 20 | 48 | 87 | 90 | 91 | 93 |

Species income per fish: x1.5 +3-5%, x2 +5-9%, x3 +8-14%.
Time, good player (15 seeds), region 20 / last rod: none 5.29 / 6.57 h, x1.5 5.29 / 6.38, x2 5.20 / 6.46, x3 5.06 / 6.35. Coins earned by 4 h: x1.10, x1.38, x1.65.
Slow player (4 fish, random pick, 9 seeds): none 7.43 / 10.08, x1.5 7.23 / 9.84, x2 7.19 / 9.62, x3 6.88 / 9.23. Coins by 4 h: x0.97, x1.32, x2.60. Coin totals are very noisy.
Round 1: the charms did nothing. Now they work everywhere, but x2 is a small step (+4 points in region 1), not "clearly" better.
Knob tried, `Genetics.LUCK_DOUBLINGS` / `LUCK_CURVE` (now 12 / 0.75), none > x2 in regions 1, 4, 8, 12, 16, 20 (9 seeds for time):
- 9 / 1: 20>24, 50>57, 25>30, 57>66, 86>92, 91>95; free player region 20 at 5.26 h.
- 8 / 1: 21>26, 53>61, 27>34, 62>72, 90>95, 94>98; 5.17 h.
- 12 / 1: weaker for free players, 5.48 h.
The scale would then end at x512 or x256, which stacked paid luck can pass, so luck would have a cap again. Unit tests were not run for these.

## 5. Prismatic Egg (`probes/prem.luau`, exact, same luck for both rules)
Best-tier chance (%), old > new:
1 25>83, 2 20>85, 3 37>77, 4 88>87, 5 28>81, **6 84>76**, **7 86>72**, 8 59>92, 9 49>87, 10 49>80, 11 3>91, 12-13 59>92, 14-15 72>95, 16-20 65>96.
Average species income new / old: region 6 x0.94, region 7 x0.89, region 4 x1.24, all others x1.30 to x4.35. More luck now always helps, also in region 11.
`Genetics.PREMIUM` 0.6 > 0.8: region 6 88%, region 7 85% (old 86%), income x1.05 and x1.01, no region under x1. It needs one line in `tests/genetics.spec.luau` (region 16 Mythic share > 0.15; I used > 0.05). 0.7 passes the test as it is but leaves region 7 at x0.96. Cost: Secrets become 98-99% of eggs in regions 16-20.

## Fixes tested together (copy in `casual2/t2`, 163 tests pass with the one test line changed)
1. Daily goals: cast 15, catch25 15, catch40 20, cast60 20, catch60 30, dcast100 40, discover 2, shiny3 2, train 120 s, train10 180, train20 300, play30 600, play45 1800, earn50k goalSeconds 900, with the texts. 3 of 5: 15 min 91%, 40 min and weekend 100%. Smaller: remove the nine impossible ones from the pool, 86%.
2. Weekly goals: wcast 100, wcatch400 125, wearn goalSeconds 3600, wplay5 5400. Weekly pays 0-3.3% of a region (15 min), 0-6.4% (40 min).
3. `gap = 0.01` next to `reach` on milestones, playtime gifts and achievements (not the ones with stat "reach"). No such claim is under 1% any more.
4. Not in the copy: region completion is paid flat in HatchService.luau:269, so config alone cannot scale it.
Pace with 1-3 and PREMIUM 0.8: region 20 on day 21.5 / 12 / 32, unchanged within noise. Largest claim 10%, best quest day 34%.

## Not tested
Studio, real clicks, time per cast on a phone, the client texts, the Christmas items.
