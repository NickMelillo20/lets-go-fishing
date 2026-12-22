# speedrunner

## What I ran
- Baselines: `tools/playtest_bot.luau` personas, seeds 101-112, 11 h (`basel.sh`).
- My own runner, `tools/speed.luau`, on the same EconModel. It adds a cost-plus-payback buyer and an adaptive cast / pond plan, and charges 5 s per pond-dock walk. Training never overlaps a cast (the built-in bot allows that for free).
- Hill climb over 17 settings: about 3,000 settings tried for region 8, about 460 for region 20, about 420 for the last rod, 4 seeds each. Results below are on seeds the search never saw (101+).
- Usage: `lune run tools/speed.luau eval r20 c_r20_1.json 40 [key=value]`; rod: `c_rod_2.json`; region 8: `r8_3.json`.

## Numbers (median hours, min-max)
| Player | Region 8 | Region 20 | Last rod | Seeds |
|---|---|---|---|---|
| bot `optimal` | 0.46 (0.39-0.58) | 7.44 (7.06-7.89) | 8.36 (7.97-8.89) | 12 |
| bot `speedrunner` | 0.42 (0.40-0.56) | 7.25 (6.66-7.76) | 7.92 (7.32-8.55) | 12 |
| bot `afk_pond` (70% pond) | 0.41 | 6.34 | 7.23 | 12 |
| bot, 80% pond, value buying (added persona `pond80`) | 0.39 | 5.65 | 6.81 | 12 |
| **best route** | **0.28 (0.23-0.38)** | **3.42 (2.99-3.93)** | **4.21 (3.84-4.84)** | 40 |
| same route, `optimal` hands (14 s cast, GREAT, 8 fish), no pond pop-ups | 0.34 | 4.18 | 5.08 | 40 / 12 / 12 |
| same, and boosts claimed at once | - | 4.44 | 5.34 | 12 |

Each column is a separate route, tuned for that goal. The best route also claims the pond 2x pop-ups (about +26% pond Reach), which the built-in bot does not model.

## Best route
1. To region 8 (17 min): about 10 catches in total. One or two casts per region, then the pond until the next region opens. No extra tank slot, rod or Polish needed.
2. From region 8: on opening a region, cast until about one tank of fish has been caught there (0.8-1 x tank slots), watch only 6 fish, then stand at the pond without a break. If the next region is under 5 min away, go to the pond first.
3. Buy by time to afford + price / income gain: Aquarium Ads, tank slots, water, pond.
4. Never go back to finish old regions (`backfill=4` costs 0.24 h to region 20 and 0.47 h to the last rod).
5. Last rod: stop Ads at level 55 and buy only rods after that.

## Findings

### 1. HURTS, confirmed: the end comes in about half the time of the bots used for balancing
- Region 20 in 47% of the `speedrunner` bot's time (3.42 / 7.25 h), last rod in 53%, region 8 in 67%. With `optimal`'s slower hands, no pop-ups and no held boosts it is still 60% / 64%.
- Not one exploit: it is the sum of "pond once the tank is refreshed", no backfill, payback buying and pop-ups. Casting after the tank is refreshed is nearly worthless, and the bots spend 60% of their time on it (`trainShare = 0.4`, tools/playtest_bot.luau DEFAULT). Changing only the bot's pond share and buying to `pond80` already saves about 1.8 h.
- So the 8.6 h in docs/BALANCE_MIDDLE.md is a player who fishes too much, not a fast player. The 10 h target is for an average player, so this is a wide gap between players rather than a broken target.
- Live daf2583 has it too: region 16 in 2.38 h against 4.68 h (`optimal`), last rod 2.61 h against 4.61 h, 12 seeds, settings not re-tuned for live.
- Smallest fix, if unwanted: make time at the dock pay Reach (a small amount per catch, scaled to the pond level), so fishing and pond are not rivals. Otherwise use a `pond80`-like bot as the fast end when balancing.

### 2. HURTS (boring), confirmed: the fastest route is mostly standing still
- Seed 101 to region 20: 129 of 186 min at the pond (69%), 199 catches; 15 min of pond in the 19 min between regions 13 and 14.
- Pond time is also what buys progress best, so good play and dull play are the same thing. Live: likely the same (finding 1).

### 3. HURTS, confirmed: Hook, Shiny Polish, plants and early rods can be ignored
Median hours when an upgrade is never bought (40 seeds; slots, Ads and water 12 seeds, against 3.45 / 4.27):

| Skipped | Region 20 (3.42) | Last rod (4.21) |
|---|---|---|
| Fishing Hook | 3.45 | 4.40 |
| Shiny Polish | 3.53 | 4.45 |
| Rods (last rod: bought only at the end) | 3.43 | 4.32 |
| Hook + Polish + rods | 3.61 | 4.65 |
| Plants | never bought by the best route | never bought |
| Tank slots | 4.99 | 6.53 |
| Aquarium Ads | 5.36 | 9.25 |
| Water | 4.22 | 5.67 |

- Without the pond, region 8 was not reached in 2 h. To region 8, skipping rods, Hook, Polish, plants and slots together costs nothing (0.28 h both ways).
- One skipped type costs 0-6%, which is close to seed noise; all three cost 6-10%. This misses the "no single type of upgrade ignored" target for a player who optimises.
- Smallest fix: a stronger effect per level on Hook and Polish. Cheaper prices alone would not make them matter.
- Hook, plants and rods exist on live too (not tested one by one there); live has no Polish.

### 4. MINOR, confirmed: Ads levels 56-60 never pay back before the last rod
- They cost 9.75e20 together, 65% of all 28 rods (1.5e21), src/shared/Config/Economy.luau `upgrades.income.prices`. The best route stops at 55; the bots buy all 60. Fine as an end-of-game coin sink, but the "buy next" advice should not push them before the Void Rod.

### 5. MINOR, confirmed: regions 2-4 can be passed with about one catch
- Seed 101: region 4 opens after 2 catches, region 8 after 9. Early pond levels are cheap next to one Epic fish's income. Those regions' content is skipped by a fast player.

## Tried, no use
- Selling as main income: under 0.1% of lifetime coins; never selling changes nothing (3.46 h). A sale pays 60 s of base income without tank multipliers.
- Rod rush: 3.71-4.07 h to region 20 (worse). Pond rush with almost no fishing (`cf=0.1`): 5.33 h (much worse). Pond levels before all else: 3.78 h.
- Holding boost claims for later: 3.45 against 3.41 h, noise. No timing exploit.
- Flat Reach: about 8-17% of Reach from region 5 on, most of it depth achievements. Claim at once; it cannot be farmed.
- Reaching the end in minutes: not found.

## What felt good
- Tank slots, Ads, water and pond all matter, and extremes (all pond, all rods, all fishing) lose to a mix.
- No wall and no money loop in any route.

## Not tested
- A real server: this is a 1 s model. Cast time 11 s is an estimate; at 7 s region 20 is 3.28 h, at 20 s with 15 s walks 3.96 h.
- Hourly lake item, Super Lucky Casts, offline income (8 h away = 2 h of income), quests claimed on both sides of midnight UTC, Robux, Christmas items.
- The search is a hill climb: a faster route may exist.
