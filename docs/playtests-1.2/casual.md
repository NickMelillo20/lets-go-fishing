# casual: 15 min daily, 40 min daily, weekend only

## What I ran
`casual/tools/casual_sessions.luau <d15|d40|weekend|active15> <seed> <days> [print|json] [offline ratio]` and `python tools/agg.py <variant> <days> <seeds>`. It runs the repo's EconModel on real UTC time, so these follow the server code: offline income (25%, max 8 h), boosts that run out while offline, UTC quest days and weeks with the real picks, login streak with reset, playtime gifts per day, Lucky Waters, Super Lucky Cast tokens, and the lake item in half of the sessions.

Player: 1.5x slower, idle 30%, meter x1.2, picks a random fish of 4, shops every 3 min, buys the cheapest item, 15% of days skipped (weekend: 10%). Weekend = Sat + Sun, 40 min each. `active15` = 15 min, not idle, normal speed. 12 seeds each.

## Numbers (median calendar day, range over 12 seeds)
| | 15 min | 40 min | weekend | 15 min active |
|---|---|---|---|---|
| Region 5 | 2 (2-3) | 1 | 1 | 2 |
| Region 8 | 4.5 (3-6) | 2 (2-3) | 4.5 (2-8) | 3 |
| Region 12 | 10 (8-14) | 4 (3-6) | 13.5 (9-20) | 6 |
| Region 16 | 20 (18-24) | 9 (7-10) | 28.5 (23-41) | 14 |
| Region 20 | 32.5 (28-38) | 14 (12-16) | 47 (38-62) | 22.5 |
| Last purchase | 34.5 | 15 | 52 | - |
| Sessions with no new region (before region 20) | 45% | 8% | 10% | 29% |
| Sessions with no new region and no new species | 19% | 1% | 2% | 14% |
| Sessions with no purchase (before region 20) | 0% | 0% | 0% | 0% |
| Buys per session after day 5 (of these in the first 30 s) | 4.2 (3.4) | 8.2 (5.1) | 8.9 (5.4) | 5.7 (4.6) |
| Share of coins earned offline, lifetime | 82% | 64% over 28 days | 64% | 80% |
| Daily quests done per session, of 4 | 1.8 | 3.2 | 3.2 | 2.7 |
| Boost minutes lost at logout per session | 19 (28 days) | 23 | 20 (28 days) | - |

First session, median: 15 min gives region 4, 28 buys, 15 species. 40 min gives region 6, 52 buys, 31 species.

### 15 min player, per session
| At region | Sessions | Buys (at login) | New species | Nothing new (no region, no species) |
|---|---|---|---|---|
| 1-4 | 1 | 29 (0.5) | 15 | 0% |
| 5-8 | 3.3 | 12.6 (9.8) | 10 | 0% |
| 9-12 | 5.3 | 6.7 (5.4) | 7 | 0% |
| 13-16 | 9.2 | 3.9 (3.1) | 4 | 19% |
| 17-20 | 9.5 | 3.1 (2.6) | 3 | 38% |

Best moment of a typical session: days 1-9 a new region almost every session, later a 1 in 20 to 1 in 38 Mythic or Legendary, or a new rod. Seed 1, day by day: `lune run tools/casual_sessions.luau d15 1 28 print`.

### When they quit (my judgement, not simulated)
- 15 min: about day 15-32 (median about 21), regions 14-18. This is the first pair of sessions in a row with no region and at most 2 new species in total. The longest run without a region is 2-4 sessions.
- 40 min: about day 15, when everything is bought. Before that there is no dull pair of sessions in any seed.
- Weekend: no dull pair before the end. The risk is the five-day gap, because the streak never gets past day 2 and 9 of 13 weekly quests are out of reach.

## Findings

### 1. HURTS, confirmed: flat Reach rewards are worth nothing after about region 8
- Quests `catch25` and `train` pay +100 m. Weeklies `wcatch400`, `wcast` and `wearn` pay +1,000 m. Playtime gifts at 10, 30 and 60 min add 100, 500 and 1,000 m.
- Pond Reach is 200/s at level 7, 500/s at level 9 and 400,000/s at level 19. So "Catch 400 animals" pays 2-5 s of pond time in mid game and under 0.01 s at the end. "Fish at the pond for 5 minutes" pays under 1 s of pond time.
- In the runs, all quest and gift Reach together is 0.1% or less of a session's Reach gain from about region 9 on (seed 1 of each variant).
- Where: `src/shared/Config/Quests.luau:529-554` (the comment says "useful at every stage of the game"), `src/shared/Config/Economy.luau:480-488`.
- Expected: a reward that scales. Actual: a fixed number.
- Smallest fix: pay seconds of pond training, as the lake item already does (`trainSeconds = 180`, `FishingService.onClaimPickup`), with the present number as the minimum.
- Live daf2583: has the same quest tables. Weaker there, because its regions stop at 50M m.

### 2. HURTS, confirmed: a 15 min player cannot finish most weekly quests and many daily ones
- 15 min casual, 28 days: `cast`, `cast60`, `catch25`, `catch40`, `train`, `train10`, `play30` 0% done, `earn50k` 2%. Ten of 13 weeklies 0%. All 4 dailies done in 2-3% of sessions.
- `active15` still never finishes `cast60`, `play30`, `train10` (`earn50k` 1%) or six of the weeklies. `play30` cannot be done in one 15 min visit by anybody.
- Weekend player: 9 of 13 weeklies are 0% over 100 days (2 x 40 min).
- `wtrain` (1 h at the pond) and `wupgrade` (25 Shiny) are 0% for every variant.
- Which quests are hard depends on my 40% pond share and slow casts. The 30 min one does not.
- Where: `Quests.luau:14-173`, `dailyCount` / `weeklyCount` at 566-567.
- Smallest fix: always include at least two short dailies in the pick, and lower the weekly goals to about 80-100 min of play.
- Live daf2583: identical pools (diffed).

### 3. HURTS, confirmed: boosts run out while the player is offline
- `boosts` store an `os.time()` end (`src/server/Data/Template.luau:30`, `Progress.grant` `src/shared/Game/Progress.luau:221-231`). About 19-23 boost minutes per session are lost at logout.
- Worst case: "Play for 15 minutes" pays 5 min of 2x coins at the exact moment a 15 min player leaves. A 1 h weekly boost loses at least 45 min for them. The day 7 streak prize (30 min luck and Reach) loses half.
- Keeping the claim for tomorrow does not work: daily quests and gifts are wiped at the UTC day change (`QuestService.luau:20-27`, `Playtime.luau:7-12`). Weekly ones can wait until the week ends.
- Smallest fix: on load, move each boost's end by the time away (`now - lastLogout`). Check this against Robux boosts and against the exploit view (hoarding) first.
- Live daf2583: same `Progress.grant` code.

### 4. HURTS, confirmed: nothing to do after the last rod
- 40 min a day: region 20 on day 14, last purchase on day 15. From then on: zero buys, zero new species, 0-3 Index variants per session, for as long as I ran it (200 days).
- This matches the "about 10 h" target (8.0-8.7 h played), so it is a design limit, not a balance error. It does mean a regular player is finished in two weeks.
- Smallest fix: one endless coin sink. That is a user decision.

### 5. MINOR, confirmed: streak days are UTC days, so a daily evening player can lose the streak
- `Progress.dailyNext` (`Progress.luau:431-437`) with UTC-5 times: play Mon 18:00, Tue 18:00, Wed 18:00, Thu 19:30 gives streak 1, 2, 3, then 1. The Friday 18:00 visit gets no reward at all. They came every day.
- The reset itself is the user's rule. The day border is not.
- Smallest fix: keep the streak if the last claim is under 48 h old (needs a claim time in the save), or allow a one-day gap.

### 6. MINOR, confirmed in code, not seen on screen: the best comeback reward is hardly shown
- Offline income is 82% of a 15 min player's coins and pays for about 3 of their 4 buys. It is announced by one white `info` toast that stays 3 s, the smallest kind (`AquariumService.luau:429-432`, `Toasts.luau` `Toasts.show`), sent while the client is still joining. The login streak reward is not announced: it waits behind the "!" badge in Quests.
- Suspected: many players miss the toast during loading.
- Smallest fix: `kind = "milestone"` (6 s, large, with sound), or a small welcome card.

### 7. Opinion: from region 13 a 15 min visit is over after 30 seconds
- 3 of 4 buys happen at login. After day 5, 32% of the 15 min sessions (18% for `active15`) have no purchase after that first burst; the median longest wait inside a session is 12 min of 15.
- Without offline income it would be worse overall: region 20 on day 47 instead of 32.5. Keep it.

## Does coming back feel rewarded?
Yes until about region 12: every login buys 5-10 upgrades and most visits open a region. After that the coins still come (3 buys at login), but the quest and gift layer adds almost nothing (findings 1-3).

## What felt good
- First session: region 4 and about 28 buys in 15 min.
- Before region 20 no session in any variant had zero purchases.
- A skipped day costs no coins or Reach, only the streak and that day's offline income (capped at 8 h).
- A weekend player keeps up: 40 min per visit always gives several species and mostly a region.

## Not tested
Studio, real UI, phones, Christmas items, Robux, pond pop-ups, the 10% egg result of the lake item, saved position in the world (the save template has no position field; only the chosen fishing region is kept, `settings.region`). Buying order is always cheapest first. "When they quit" is a rule of thumb, not data.
