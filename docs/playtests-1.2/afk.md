# afk: players who go AFK

## What I ran (all in players/afk, headless)
`tools/afk_sim.luau`, a schedule runner on `tools/EconModel.luau` (cheapest-first buying, 40% of time at the pond, 2x pop-ups claimed only while active, rewards claimed only while active, offline = 25% of income for at most 8 h):
- `next 3` / `next 7 20`: same seed up to minute T, then 60 or 20 min active / pond / tank / offline, then 30 min active.
- `skip 7`: 8 h at the pond from minute T (needs an anti-idle macro). Also run on daf2583 (`skip 3`).
- `life 5`: 30 h of clock per schedule. `share 7`: active player, other pond shares. `never 3`: no pond at all.
- `tools/probe.luau`: real Playtime, Formulas and swim config. The rest is reading server and client code. No Studio.

## Whole game, median of 5 seeds
Hands = hours actively playing until the last rod.

| player | region 8 (h) | region 20 (h) | last rod, clock (h) | hands (h) |
|---|---|---|---|---|
| active | 0.48 | 6.57 | 7.5 | 7.5 |
| 30 min play, 10 min away at the pond | 0.48 | 6.09 | 7.33 | 5.5 |
| 30 min play, 10 min away in tank / dock / egg | 0.48 | 8.26 | 9.13 | 6.97 |
| 30 min play, 20 min offline (kicked) | 0.48 | 10.5 | 12 | 7.33 |
| 5 min play + 55 min pond each hour, macro | 1.04 | 10.1 | 14 | 1.17 |
| 5 min play + 20 min pond + 35 min offline (no macro, kicked) | 1.25 | 18.1 | 23 | 1.92 |
| 5 min play + 55 min tank each hour | 4.06 | not in 30 h | not in 30 h (region 15) | - |
| 8 h pond night from minute 5, then active | 1.36 | 13.8 | 14.6 | 6.56 |
| 8 h pond night from hour 1 / hour 3 | 0.48 | 12.8 / 12 | 13.7 / 13 | 5.74 / 5 |
| never trains, plays 30 h / waits for income | never | never | never (region 5) | - |

A 60 min pond break never beat 60 min of play at T = 0 to 360 min. Offline was always the weakest.

8 h night at the pond, 7 seeds (income before, 5 min back, 30 min back):

| from minute | region | income/s | buys in first 5 min back |
|---|---|---|---|
| 0 | 1 -> 6 | 0, 14.4M, 2.39B | 56 |
| 5 | 3 -> 10 | 11.7K, 2.26B, 40.1B | 50 |
| 30 | 8 -> 13 | 42M, 552B, 3.4T | 36 |
| 60 | 10 -> 14 | 1.99B, 2.47T, 12.2T | 26 |
| 240 | 16 -> 20 | 701T, 1.06e17, 6.74e17 | 18 |

Active player by share of time at the pond (7 seeds, last rod): 20% 10.8 h, 40% 7.5 h, 60% 6.2 h, 75% 6.12 h, 90% 6.44 h.

## Findings, worst first

1. **HURTS, confirmed in the model (design call): one pond night skips regions.** Reproduce: `lune run tools/afk_sim.luau skip 7`. After 5 minutes of play, 8 h at the pond goes from region 3 to 10, then about 50 buys in 5 minutes. In 30 min back the median player catches 0 fish in the skipped regions. Cause: Reach only depends on pond seconds, so 8 h passes several depths (`Config/Economy.luau` pond 292-313; `FishingService.luau:569-590`), and `AnimalStats.eggAt` always gives the deepest region. Even the free 1 m/s pond passes 25,000 m (region 6) in 7 h. It needs an anti-idle macro. Live daf2583 has it too: minute 5 goes from region 4 to 10. Smallest fix: stop pond Reach (not reward Reach) at the depth of the region after the deepest one you have caught a fish in.
2. **HURTS, confirmed in the model: standing at the pond is worth more than fishing.** An active player finishes in 6.1 h at 75% pond and 7.5 h at 40%. The 10-min pond walker finishes slightly before the always-active player (7.33 / 7.5 h), with 2 h less play. An hourly 5-min visit plus a macro finishes in 14 h of clock with 1.2 h of play. Not true for AFK alone: every single AFK hour is worse than an active hour. The model gives the active player no lake item or Super Lucky Casts, so the real gap is a little smaller. Same fix as 1, or lower pond Reach. The live version was not compared on this point.
3. **HURTS, code confirmed, kick itself not tested: the game tells you to AFK, then Roblox kicks you after 20 min.** `Objective.luau:24,36` and the pond sign (`WorldService.luau:805`) say AFK. No `Idled` handling or warning exists in src. After the kick there is no Reach, only 25% income. An evening of hourly visits takes 23 h without a macro and 14 h with one: macro users gain most. Smallest fix: a sign line "Roblox disconnects you after 20 min without input". Live has it too (these files are unchanged).
4. **MINOR, confirmed: finished but unclaimed rewards vanish at 00:00 UTC.** Daily quests and playtime gifts reset at midnight UTC, weekly quests on Thursday, with no auto-claim and no message (`QuestService.luau:20-36`, `Util/Playtime.luau:7-12`). Probe: 7 gifts claimable at 23:59, 0 at 00:00:01. An overnight AFK player loses all of them. Achievements and milestones are safe. Smallest fix: pay finished quests in `rollover` before clearing. Live: same code.
5. **MINOR, confirmed by reading: the return is almost silent.** Offline income is one 26 px "info" toast for 3 s, sent while the player is still loading in (`AquariumService.luau:431`, `Toasts.luau:98,109`). Region unlocks reached while AFK are 3 s "good" toasts nobody sees; nothing sums up Reach gained. Smallest fix: send the offline line as "milestone" (44 px, 6 s). Live: same.
6. **MINOR, confirmed: boosts and first-hour offers run while you are away.** Boosts end at a wall-clock time (`Progress.luckBonus/boostMult`, `Progress.luau:44-53,228`), also offline. They start only when claimed, so only boosts already running are lost. The three first-hour Robux offers count every connected second, AFK included (`Offers.luau:8-13`, `AquariumService.luau:459`): one AFK hour at the pond uses them up. Live: same.
7. **Opinion: never using the pond stops the game at region 5.** Reach 17,770 to 21,270 m after 30 h (25,000 needed), about 72 buys. The goal text does point to the pond, so this is a gate, not a bug.

## Dock AFK: checked by reading, no block or leak found
- Meter: casts by itself after 6 s; the server clamps the time (`FishingService.luau:196-197`).
- Open dive: stays open for ever and income goes on. The server drops old fish on each send (286-290), so it holds at most about 11 fish (Hook 0) to 30 (Hook 20). It sends 13,000 to 36,500 small FishSwim messages in 8 h. The client drops fish older than 8 s, so a stalled window does not come back to a pile (`DiveScene.luau:369-374, 884-888`).
- Super Lucky Cast is spent only on a catch (347-350); a kick mid-dive keeps the token.
- The pity counter moves only on a catch, so an ignored pity fish is not lost.
- Egg waiting, KEEP / SELL or carrying the fish: the animal is already in the save (357) before the reveal.
- Every per-player table is cleared on leave (637-647). One idle player does not block another (pcall per player, 297-308).
- Hourly lake item: waits for you, does not stack (missed hours are lost). Lucky Waters: every 10 min, so little is missed.

## What felt good
Short breaks cost little, nothing you own is lost, and playing beats AFK for any single hour.

## Not tested
Studio, the real 20 min kick, real network, the auto-clicker in the real client (a catch sends you home, so a fixed-point clicker should not loop casts: read, not run), Robux perks, Christmas items. The model leaves out the lake item and Super Lucky Casts, and applies a catch when the cast starts.
