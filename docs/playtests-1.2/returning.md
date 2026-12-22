# returning: a live player (daf2583) loads the 1.2 candidate

## What I ran
All in `players/returning`. Saves were made by the real live server on the sim (`mksaves.luau`): the live bot's end state, then 12 real casts, Place Best, egg hatches, passes and product receipts, leave. Nine saves: 4 min, 10 min, 20 min, 1 h, casual 3 h, 3 h, 5 h, 24 h ("finished"), 24 h with 300M Reach. `load.luau` joins them on the new server and compares; `sweep.luau` compares income every 30 s over 60 live bot runs of 4 h; `cont.luau` plays on from each save, live and new, 12 h, 3 seeds; `whale.luau` tests paid egg tanks and mixed servers. The Christmas fish in the saves and the offline gap are set by me, so absolute coins are illustrative.

Known harness limits: "claimable region achievements" come from the bot (it wants the Secret too), and the `AnimalBuilder:502` errors come from the fake (a part without a default Transparency); live shows the same ones.

## Numbers (live > new, no migration > with the draft)
| Save | Income/s | Ads level: bonus multiplier live > new | Reach, regions | Rod | Tank |
|---|---|---|---|---|---|
| 4 min | 44.9K > 92.6K (x2.1) > same | L6: 1.95 > 2.03 | 3.3K, 4 | Driftwood kept | 6/6 |
| 10 min, payer | 1.31M > 2.62M (x2.0) > x2.4 | L9: 2.55 > 2.33 | 16.7K, 5 | Carbon kept | 8/8 |
| 20 min | 2.31M > 6.58M (x2.9) > x3.8 | L13: 4.95 > 3.84 | 35.6K, 6 | Riptide kept | 10/10 |
| 1 h, payer | 1.18B > 2.79B (x2.4) > x3.6 | L21: 10.2 > 7.42 | 169K, 8 | Abyssal kept | 12/12 |
| casual 3 h | 1.21B > 4.58B (x3.8) > x5.5 | L22: 15.7 > 11.0 | 387K, 9 | Maelstrom kept | 13/13 |
| 3 h, payer | 16.7T > 142T (x8.5) > x29 | L32: 21.2 > 19.2 | 31.8M, 15 | Stormforged kept | 18/18 |
| 5 h, payer | 42.4T > 1.24Qa (x29) > x43 | L38: 22.7 > 26.2 | 50.1M, 16 | Void kept | 18/18 |
| 24 h | 418T > 13.6Qa (x33) > x52 | L41: 46.6 > 60.5 | 50.1M, 16 | Void kept | 19/19 |
| 24 h, 300M m | 464T > 12.5Qa (x27) > x52 | L41 | 300M, 16 > 18 | Void kept | 19/19 |

(The multiplier includes water, region bonus and the Christmas reward.)

## Field by field, without a migration
| Field | Result |
|---|---|
| Rod, rodEquipped | Same 29 ids, order and luck: kept. BETTER in value (Void: 10Qa live, 1Sx new). Next rod is far: finding 4 |
| Aquarium Ads (income) | WORSE at levels 7-34 (worst L22: +320% > +195%, x0.70), better from 35, same at 1-4 and better at 5-6 |
| Hook, tank slots | Same effect per level, kept |
| Water, plants | Same effect, kept; now worth far more (last water level 100B > 300Qi) |
| Pond | Same or better at every level (L7 40 > 200, L15 10K > 20K m/s) |
| Shiny Polish | New, starts at 0 (Reconcile adds it): nothing lost |
| Reach, regions | Kept exactly; depths of regions 1-16 unchanged |
| Normal, Shiny, Prismatic Egg fish | None missing; each earns x1.0 (regions 1-2) to x42 (region 16) |
| Christmas fish | BETTER, x1.7 to x40; found list and 2x reward kept |
| Christmas Egg animals (paid) | BROKEN: fixed coins do not grow, finding 2 |
| Prismatic / Christmas Egg tokens, Super Casts, passes, lures, receipts, boosts | Identical |
| Milestones, titles, decorations, luck | Kept, nothing paid twice. Early milestones no longer pay coins |
| Achievements | Claimed stay claimed, no repeat payout. "all" goal 128 > 160; Dreaming Void depth pays 5M m only to new claimers |
| Quests | Base and claimed kept; "earn coins" goal follows the new income, finding 6 |

## Findings
**1. BREAKS, confirmed: store names. Shipped as is, every live player starts from zero.**
Reproduce: the sim's live server writes `PlayerData_v2`; this build reads `BalanceTest_PlayerData_v2`. All places: `src/server/Services/DataService.luau:18` (PlayerData_v2), `FeedbackService.luau:212` (Feedback_v1), `LeaderboardService.luau:71` (TopGold_v2), `:72` (TopOdds_v2), `:86` (TopGoldInfo_v2). No other store or topic. Also mentioned in `docs/BALANCE_MIDDLE.md:3`. Fix: remove the prefix in all five and add a test or build check that fails on `BalanceTest_`. Live: no.

**2. BREAKS, confirmed: paid Christmas Egg animals lose their value.**
`bonus` holds coins/s fixed at hatch (`HatchService.luau:192`), as 100-1,000% of the best fish. Against the player's best normal fish: 2.0x > 0.80x (10 min), 3.0x > 0.70x (1 h), 5.0x > 0.17x (3 h), 2.0x > 0.06x (5 h). A tank with only these animals earns less right after the update: x0.91 at 10 min, x0.73 at 1 h. Fix: scale `bonus` in the migration.

**3. BREAKS, confirmed in config, rare in normal play: Aquarium Ads levels 7-34 pay less.**
`Config/Economy.luau`, `upgrades.income.totals`. In 60 bot runs total income never dropped (minimum x1.00 up to minute 10, x1.07 in 10-15, about x2.6 after an hour) because fish from region 3 on earn more. Only a tank of region 1-2 fish or paid egg animals loses, up to 30%. Fix: map the level. Catching up without the map takes minutes at the new prices.

**4. HURTS, confirmed: the rod shop stands still for returning players.**
Playing on, time to the next rod, live > new: 4 min save 0 > 11-13 min; 10 min save 0 > 33-43 min; 20 min save 5-8 min > 1 h 23-1 h 40; 1 h save 6-9 min > 2 h 06-2 h 16; 3 h save 17-22 min > 2 h 38-2 h 55. Other upgrades fill the time: 21-43 buys in the first 30 min, never more than 18 min between two buys (live: up to 4 h). No migration fix is fair (they own rods worth far more than they paid). Smallest fix: one sentence in the update notes or a one-time message.

**5. BREAKS during rollout, confirmed: schema 11 lets old and new servers share a save.**
A save with pond level 19 and region 17-20 fish loaded on a live daf2583 server: two fish parked (back later), their Index entries deleted for good, and `AnimalStats.trainRate` errors on the missing pond level (`AnimalStats.luau:465`), so the pond gives no Reach. With schema 12 the old server refuses the save, kicks with "out of date" and changes nothing. Fix: schema 12, and shut down all old servers when publishing.

**6. MINOR, confirmed: a finished but unclaimed "earn coins" quest can become unfinished** (5 h save: 100% > 90%), as its goal is seconds of the new income (`Progress.questTarget`). Heals the next day.

**7. MINOR, confirmed: gold leaderboard cap.** `LeaderboardService.luau:67` clamps at 9e18. The 24 h save had 5.5e18 lifetime coins on live and 2.3e19 after one login on the new version (offline pay at the new income). Top players will all tie at the cap. Live nearly has it too. Fix: store a logarithm or a scaled value.

**8. MINOR: "Discover every animal" unclaimed at 128 moves to 160**, and the 5M m for reaching The Dreaming Void skips those who already claimed. Both are in the draft.

## Migration 11 -> 12 (working draft)
Files: `returning/mig/src/server/Data/Migrations.luau`, `Template.luau` (schemaVersion 12), `mig/tests/migrations.spec.luau`; as a patch: `returning/migration_11_12.diff`. Checks: 154 tests pass in `mig`; all nine saves load on the sim with schema 12; schemas 1 to 11 all reach 12; the 9 -> 12 chain loses no Ads bonus at any of the old levels 0-100.

| Field | Rule | Why it is fair |
|---|---|---|
| upgrades.income | First level >= the owned one whose new total is at least the old total (22 > 30, 32 > 34, 38 stays) | Nobody loses a bonus they paid for, nobody loses a level |
| animals and lost: Christmas Egg `bonus` | x (new / old base income) of the player's best normal fish by base income, never below 1 | A paid animal keeps its place against your own fish; no change for region 1-2 players |
| upgrades.polish | 0 | New upgrade, first levels are cheap for them |
| reach | +5,000,000 if `depth50000000` was claimed | New players get it for the same feat |
| achievements.all, titles.Completionist | Granted if all 128 were found | They met the goal as it was |
| rod, rodEquipped, reel, pens, train, water, plants, coins, everything else | Unchanged | Same or better effect |

The old Ads totals and old base incomes are frozen in the file, so later balance changes cannot alter the step. The growth factor uses base income, not size or mutation, so the egg ratio comes out close, not exact (2.00 > 2.29 and 3.00 > 2.88 at worst here).

Before release: restore the 9 -> 10 test with a frozen copy of the old totals; it is replaced by a comment at `tests/migrations.spec.luau:186`.

## What felt good
No fish, rod, region, slot, title or paid token was lost. Finished players get something to buy again: 31-34 buys in the first 30 min (live: 0), region 20 after 1 h 35 to 2 h.

## Not tested
Real DataStores, real live saves, Studio, client screens with an old save, a tank bigger than the bot's (19 of 20 slots), game-pass checks beyond the fake.
