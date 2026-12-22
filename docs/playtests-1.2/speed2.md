# speed2: competitive players, round 2

FINAL numbers: worktree snapshot of 16:51 on 2026-12-22 (with `Lures.castLuck` exponent 0.7, usual 2.5). The worktree changed again after it (Lures, Genetics); that is not measured.
Everything under "Earlier snapshot" below is from 16:48, before castLuck.
Routes: v4r20.best.json, v4rod.best.json. Raw output: v4.txt, v4b.txt.

## 1 and 2. Best routes (100 seeds, not the search seeds; median, min-max)
| goal | hours | round 1 | pond | dock |
|---|---|---|---|---|
| region 20 | 2.84 (2.12-3.46) | 3.42 | 55% | 43% |
| last rod | 3.71 (2.86-4.79) | 4.21 | 60% | 38% |

## 3. One thing left out, route to region 20 (100 seeds)
| left out | hours | slower |
|---|---|---|
| nothing | 2.84 | - |
| rods | 7.43 | 162% |
| rods one region behind | 3.35 | 18% |
| Hook | 3.40 | 20% |
| plants | 3.53 | 24% |
| polish | 2.90 | 2% (noise) |
| Aquarium Ads | 5.34 | 88% |

## 4. Fixed pond share (minutes in the band, 20 seeds)
| regions | route | 100% | 75% | 40% | 15% | 0% |
|---|---|---|---|---|---|---|
| 1-8 | 22 | 348 | 23 | 27 | 54 | 502 |
| 9-16 | 94 | 1418 (cap, not finished) | 124 | 113 | 167 | 875 |
| 17-19 | 51 | 151 | 65 | 70 | 99 | 275 |

catchReach.share 0.0005: 15% gives 50 / 142 / 78 and 0% gives 194 / 329 / 104.
Average bot that never uses the pond: region 16 not open after 45 h (6 seeds).

## 5. Set back 5 rods as the region opens: minutes until the rod matches (median / max)
| region | best route, 30 seeds | average bot, 20 seeds |
|---|---|---|
| 8 | 1.5 / 2.2 | 2.5 / 4.5 |
| 12 | 5.9 / 8.8 | 12.8 / 61.3 |
| 16 | 25.7 / at least one seed not before the last rod | 23.9 / 64.0 |

Finish times stay within 0.06 h of the normal run. Average bot 5 rods behind from the start until region 8 / 12 / 16: region 20 at 6.45 / 8.30 / 11.28 h instead of 5.91.

## 6. Longest wait per hour (seconds, median, largest in brackets)
| hour | last-rod route, nothing affordable | last-rod route, between buys | average bot |
|---|---|---|---|
| 1 | 96 (249) | 444 (648) | 254 (453) |
| 2 | 111 (240) | 519 (1209) | 296 (462) |
| 3 | 86 (219) | 533 (963) | 362 (672) |
| 4 | 75 (174) | 1034 (2535) | 345 (549) |
| 5 | - | - | 348 (468) |
| 6 | - | - | 434 (603) |
| 7 | - | - | 501 (1203) |
| 8 | - | - | 936 (1263) |

## Config changes tested here
- upgrades.polish.perLevel 0.10 / 0.15 / 0.20: 2.74 / 2.66 / 2.64 h, against 2.90 without polish (skipping costs 6 / 9 / 10%). Average bot at 0.15: 5.72 h.
- catchReach.share 0.0005: route 2.69 h, pond 54%. Average bot 5.75 h.

---
# Earlier snapshot (16:48, before castLuck)

Snapshot: worktree at 16:48 on 2026-12-22 (catchReach.share 0.0002, Hook +4% Reach per level, plants +5 to +40% Reach, `gap` on milestones and region completion).
Tool: players/speed2/tools/s2.luau (1 s model on tools/EconModel.luau), ev.js (summary), band.js (pond share per region band), climb.sh (route search).
Routes: v3r20.best.json (region 20), v3rod.best.json (last rod). Raw output: v3.txt, v3b.txt, rodsim.txt.
Assumptions as in round 1: x2 timing, 11 s cast overhead, 5 s walks, pond pop-ups hit. No Robux, lake item, Super Lucky Casts or Christmas items.
Average bot: cheapest first, 40% pond, x1.5 timing, 18 s cast overhead, no pop-ups.

## 1 and 2. Best routes (100 seeds, not the search seeds; median, min-max)
| goal | hours | round 1 | pond | dock |
|---|---|---|---|---|
| region 20 | 2.67 (2.14-3.23) | 3.42 | 57% | 41% |
| last rod | 3.50 (2.96-4.12) | 4.21 | 60% | 38% |

Shares are of the time before region 20. The search is wider than in round 1 (separate fishing amounts per region band), so part of the gain is a better search: the round 1 settings on the second version took 3.70 h or more.
Older versions: 0.0004 catch share 2.66 / 3.34 h (search score on its own seeds); second version 2.74 / 3.65 h (150 seeds).
Route: after each new region about 1.7 to 2.5 catches per tank slot, then the pond; short casts (4 fish); matching rod first; 2x Reach used at once.

## 3. One thing left out, route to region 20 (100 seeds)
| left out | hours | slower |
|---|---|---|
| nothing | 2.67 | - |
| rods | 6.70 | 151% |
| rods one region behind | 3.16 | 18% |
| Hook | 3.25 | 22% |
| plants | 3.05 | 14% |
| polish | 2.71 | 1.5% (within noise) |
| Aquarium Ads | 4.93 | 85% |

Searching again for a route without each item (second version, 30 seeds) recovered little: rods 6.71 h, behind 3.28, Hook 3.48, plants 3.22, polish 2.81, Ads 4.55, against 2.75.

## 4. Fixed pond share per band, rest of the route unchanged (minutes in the band, 20 seeds)
| regions | route | 100% | 75% | 40% | 15% | 0% |
|---|---|---|---|---|---|---|
| 1-8 | 22 | 348 | 23 | 27 | 55 | 505 |
| 9-16 | 89 | 1418 (cap, not finished) | 118 | 113 | 172 | 873 |
| 17-19 | 48 | 138 | 59 | 66 | 96 | 268 |

75% and 40% are within 17% of each other. Both beat 15% by 45% or more, and 0% and 100% by far.
catchReach.share 0.0005: 15% gives 51 / 140 / 77 min and 0% gives 195 / 330 / 103. At 0.001: 15% gives 46 / 108 / 59 and 0% gives 96 / 147 / 55.
Regions 1-8 at 15% stay about twice as slow at every share tested.
An early version of this test had a bug (long casts ate the pond window, so "40%" was 29%); these numbers are after the fix.

## 5. Five rods behind
Set back 5 rods as the region opens, normal income, minutes until the rod matches again:
| region | best route (30 seeds) median / max | average bot (20 seeds) median / max |
|---|---|---|
| 8 | 1.3 / 3.1 | 1.7 / 3.9 |
| 12 | 6.9 / 17.7 | 10.8 / 20.6 |
| 16 | 15.2 / see below | 26.0 / 56.2 |

Final time moves by less than the noise. One best-route seed at region 16 did not match again before the last rod, but still finished: the largest finish time was 4.12 h.
Average bot that stays 5 rods behind from the start: up to region 8 / 12 / 16 it reaches region 20 in 6.17 / 7.74 / 10.34 h instead of 5.73. Catch-up after that: 0 / 2.8 / 4.4 min median, 23.7 max.
No dead end from rods. Without any rod region 20 still opens (6.70 h on the best route).
The dead ends are the pond extremes: with 0% pond the average bot did not open region 20 in 45 h (second version), and 100% pond in regions 9-16 had not finished in 24 h, because no fish means no coins.

## 6. Longest wait per hour of play (seconds, median over seeds, largest in brackets)
"Nothing" = no upgrade affordable. "Gap" = between two buys, saving on purpose included.
| hour | last-rod route, nothing | last-rod route, gap | average bot (nothing = gap, within 50 s) |
|---|---|---|---|
| 1 | 87 (132) | 453 (633) | 254 (453) |
| 2 | 95 (186) | 756 (1182) | 284 (381) |
| 3 | 84 (204) | 513 (972) | 362 (594) |
| 4 | 63 (123) | 981 (1914) | 350 (492) |
| 5 | - | - | 338 (405) |
| 6 | - | - | 488 (876) |
| 7 | - | - | 591 (1002) |

## Config changes tried
- upgrades.polish.perLevel 0.05 -> 0.10 / 0.15 / 0.20: region 20 at 2.54 / 2.49 / 2.40 h against 2.71 without polish, so skipping it costs 7 / 9 / 13%. Average bot at 0.15: 5.40 h.
- catchReach.share 0.0005: route 2.57 h, pond 56%; 0.001: 2.43 h, pond 45%. Average bot at 0.0005: 5.34 h.
- Second version: rodStep 0.8 / 0.85 makes "one region behind" cost 17% / 7%; rodFloor 0.3 cuts "no rods" from 7.04 to 5.36 h; late rod prices x0.7 / x0.5 move the last rod from 3.61 to 3.46 / 3.32 h; quest gap x2 / x3 change nothing. None of these fixes a miss.

## Side finding
The average bot opens region 20 at 5.73 h here (tools/rod_sim.luau: 5.29 h on the second version, 5 seeds). The goal in ROUND2.md is about 10 h. Both fixes above make it faster. No fix for this was tested.

## Not tested
Studio, a real server, a real player's cast times. tests/run.luau on the second version: 162 pass, 1 fail (sounds, because assets/ was not copied).
