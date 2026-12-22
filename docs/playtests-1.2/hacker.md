# Hacker (modified client) report

Version tested: 1.2 candidate, real `src/server` code on the fake server (`sim.luau`). All files are in `players/hacker`.
One fix to my copy of the fake: a Part's default Transparency was nil and raised a false server error.

## What I ran
| Script | What | Result |
|---|---|---|
| `p1.luau` | every remote with 16 odd argument sets: before the save loaded, after it, and with no character; NaN positions; free shop items; faked pass signal; fishing steps out of order; expired fish; replays; another player's uids | nothing gained, 0 server errors |
| `p5.luau` | 50 claims in one tick, 3 rounds, every claim type | each reward paid once |
| `fuzz.luau` | 1.25 million random calls, 28 runs, 2 attackers + 1 victim, 13,800 batches, invariants after each batch, random leave and rejoin | 0 real failures, 0 server errors (one early alarm was my own bound; corrected and that seed rerun clean) |
| `p4.luau` | flood at the full rate | about 10 ms CPU per second on this PC in the fake (idle 0.4) |
| `p2.luau`, `p7.luau` | teleport bot against an honest player | see finding 1 |

Invariants: coins change = earned - spent, earnings inside the income + sale bound, no negative or NaN, one owner per uid, tank and bag limits, rod and region owned, Reach only with a cause, receipts unchanged, victim unchanged, save has only storable values.

## Findings

### 1. HURTS, confirmed: a teleporting bot trains at the pond and fishes at the same time
`FishingService.luau` `trainPlayer` pays every second for wherever the character stands at that tick, `onPick` accepts a fish in the same instant as the cast (before the 1.4 s cast animation), and nothing checks how the character moved.
Bot: dock, FishStart, 0.6 s, FishCast (always PERFECT), FishPick at once, teleport to the pond until `busyUntil` (3.4 s) is over, repeat.
In 30 min: 890 catches per hour (honest pace 428) and pond Reach in 85% of all seconds.

Same greedy buyer, time to reach region (minutes; about 2 runs each, 1 for the middle row):

| | r8 | r12 | r16 | r20 |
|---|---|---|---|---|
| honest (1 min pond, 1 min fishing) | 23 | 83-85 | 221-225 | 395-397 |
| honest catch pace, but teleports to the pond after each catch | 20 | 64 | 162 | 294 |
| full bot | 14-15 | 40-45 | 116-121 | 218-220 |

These times come from my simple buyer and a fixed time split. Use the ratio, not the minutes.
Expected: one place at a time. Smallest fix: pay pond Reach only after 3 seconds in a row inside the pond. Tried in `hacker/fix`: full bot 370 min, honest 403 min. It also delays honest players by 3 s per visit.
Live daf2583: yes, the same code.

### 2. MINOR, confirmed: income quests can be claimed at once by emptying the tank (no cheat client needed)
`Progress.luau:388` `questTarget` uses the income of the tank right now. Put every fish in the bag, income is 0, and the goal falls to its minimum. Store fish, claim, PLACE BEST: "Earn 5 hours of income" was claimed in 7 s at region 16 (`p8.luau`). Also "Earn 10 minutes" and "Earn 30 minutes".
Smallest fix: take the income of the best possible tank (`AnimalStats.bestPens`) for the goal.
Live: yes, same function and goals (rewards differ).

### 3. MINOR, confirmed: feedback cooldown is skipped by leaving right after sending
`FeedbackService.luau:76-103` writes `feedbackAt` only after the filter and DataStore calls. Send, leave within about 0.2 s, rejoin: 6 of 6 messages were stored in 66 s and no cooldown was saved. A day's list holds 5,000 messages and drops the oldest, so one bot could push out all real feedback in about 15 h at that pace. No extra Super Lucky Cast is gained.
Smallest fix: set `feedbackAt` before the first yield, and put the old value back when sending fails.
Live: yes, same logic.

### 4. MINOR, confirmed: spam that costs a little server work
- SetSetting 10 times per second sends the whole save 4 times per second: 265 KB/s as JSON with 516 fish, to the spammer only (`DataService.luau:304`).
- Store / Place / PlaceBest at the full rate creates about 490 instances per second, which are sent to every player (`AquariumService.refreshVisuals` rebuilds all decorations on each call).
- Bad arguments write about 50 warnings per second to the server log (`Net.luau:50`).
Smallest fix: skip the decoration rebuild when the owned set did not change. The effect on real clients is not measured.

### 5. MINOR, confirmed, probably by design: hopping regions shows many more event fish
Every region keeps its own stream of fish. Changing region twice a second shows 8 times as many event fish and Christmas Trees as staying (8 per second of input: up to 14 times). A normal player with W / S can do it too. It gives no extra fish of the deepest region.

## What felt good
Uids, prices, unlocks, claims, shop items and receipts held everywhere. A fish that swam away, a locked region, another player's fish and a rod you do not own are all refused. Unloaded saves are safe.

## Not tested
Real Roblox networking and physics, real DataStore limits, ProcessReceipt races, DataStore outages, two servers at once, cheats that only change the client's own screen. The fuzz did not cover the owner's feedback reading with an owner account.
