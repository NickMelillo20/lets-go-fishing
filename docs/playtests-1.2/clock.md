# clock: everything that depends on time

Ran the real server code in the fake server (`sim.luau`) with virtual clocks. Scripts in `players/clock`: t1 (event edges), t2 (streak, gifts, midnight, New Year), t3 (boosts, offline, Lucky Waters, offers), t4 (quest calendar, event incomes), t5 (event chance per region, wrong device clock), t6 (5-day server, 24 h player), t7 (map per start date, event awards), t8 (mythic1 payout), t13 (week change, hourly item). All ended with 0 server errors and 0 warnings.

| Check | Result |
|---|---|
| Event fish before / at start / after end | none / yes / none |
| Event fish on the hook, tapped after the end (3 runs) | kept, counts for the set |
| 32nd fish tapped after the end | 2x reward given |
| 6 Christmas Eggs hatched across the end | 6 animals, 0 lost |
| Christmas Egg receipt after the end | granted; the shop no longer offers it |
| January, new server | egg hatches; 32 found, 2x luck, 2x gold kept; Tree still x2 Prismatic |
| Server started before / during / 0.5 s before the end / after | normal / snow / snow / normal map |
| Streak, Dec 30 to Jan 2 | 1, 2, 3, 4; second claim same day refused; missed day = 1 |
| Gifts | survive a same-day rejoin, no double claim, reset at 00:00 UTC |
| 600 s boost, 5 min offline | 295 s left: boosts run while offline |
| 3 days offline | exactly the 8 h x 25% cap |
| Week change (Thursday 00:00 UTC), online and by rejoin | quests reset, no double claim |
| Hourly item | refused after 30 min and a rejoin, given after the hour |
| Lucky Waters, 1 h | 6 announcements, 720 s active |
| Event fish seen to find all 32 | mean 1,452, p90 1,800 |
| Server up 120 h | memory flat (7-8 MB over start), daily quests roll every day |

## Findings

1. HURTS (only if 1.2 ships before 2026-12-26 12:00 UTC), confirmed: **regions 17-20 have no Christmas fish, but the panel says "Two swim in every region".** 40,000 rolls per region: 2.5-2.8% event fish in regions 1 and 16, 0% in all four new regions (the Tree still comes, 0.4%). The deepest players lose the event at their default depth and are told otherwise. `Config/Christmas.luau` `species` stops at DreamingVoid; text in `client/ChristmasPanel.luau` :104. Smallest fix: "Two swim in each of regions 1 to 16". Do not add fish: that would change the 32 needed. Not in live (16 regions).
2. MINOR, server side confirmed by calculation, real devices not tested: **client timers use the device clock** (`os.time()`): `Hud.luau:731` and `775`, `PlaytimePanel.luau:33`, `QuestPanel.luau` 100, 131, 372, `State.luau:41`. With the same save, a clock 6 min fast shows 538 s of an 898 s boost, so a 5 min boost shows as over. A clock one day off shows no gift to claim, wrong quests (1-2 of 4 right), and a daily reward to claim that the server refuses. The server stays correct. Fix: `workspace:GetServerTimeNow()`, already used by the event code and the Lucky Waters chip. Live has it.
3. MINOR, confirmed: **the first event fish pays "Catch a Mythic" in region 1.** The Christmas rarity has order 8, so one Gingerbread Crab makes epic1, legend1 and mythic1 claimable (`HatchService.luau:240` and the lines above). mythic1 paid 9,000 coins at 450 coins/s, cap 100K. It also counts as the first Epic, which ends the starter boost. About 1 in 40 fish, so most new players get it early; Mythic normally starts in region 5. May be intended. Fix if not: count event fish up to Legendary. Live has the same line.
4. MINOR, confirmed: **the streak resets if the next server's clock is behind.** Claimed just after midnight, then claimed on a server 25 s behind: streak 3 became 1. Needs a claim within the clock difference of midnight, so very rare. `Progress.luau:433`: use `>=` instead of `==`. Live has it.
5. MINOR, by reading: after the end, a player still online keeps the event button, and the panel still says "Catch all 32 before the event ends" next to "The event is over" (`Hud.luau:287`, `ChristmasPanel.luau:95`). After a rejoin the button is gone. Live has it.

No quest, achievement or milestone needs the event. The only event-only award is the 32-fish reward. Event fish do not count as discoveries.

## Opinions, not bugs
- 170 of 365 days have a "discover a new animal" daily; a full Index cannot finish those.
- The week of Dec 24 has "Catch 40 Mythic or better", out of reach for a new player.
- Gifts not claimed by 00:00 UTC (afternoon or evening in the US) are lost.

## Fake server bug (not the game)
`sim.luau` `server.leave`: the leave ran twice (the save release kicks the leaving player), so a second player vanished from `Players:GetPlayers()`. It looked like daily quests stopped rolling. Fixed in the `clock` copy only (guard plus a new `table.find`). Other agents' results with 2+ players on a server after someone leaves should be checked again.

## What felt good
Every event edge favours the player, and nothing owned or paid for is lost.

## Not tested
Client screens, music, snow effects and timers on a real device; the look of the snowy map; Roblox's own 20 min idle kick.
