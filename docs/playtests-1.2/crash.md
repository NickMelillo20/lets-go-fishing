# crash: bad connections and dying servers

Ran the real `src/server` code in the fake server (`crash/sim.luau`). My copy was changed: a crashed server's threads really stop, a DataStore write can land while its answer is lost, forced single failures, and the `server.leave` index bug is fixed. Every multi-player scenario below was run again after that last fix. Scripts: `crash/t*.luau`, `ta2.luau`, `tg3.luau`, `tfix.luau`, `tj.luau`.

## Numbers
| Scenario | Result |
|---|---|
| Leave at 10 moments (meter, cast, swim, pick, hatch, buy, sell, Robux x2, paid egg), rejoin after 0.3 / 1 / 5 s, same or other server, no failures | 60 rejoins, nothing lost or doubled |
| Same, 5 / 20 / 50% DataStore failures | coins rolled back in 1 / 3 / 6 of 60, up to 93 s of play; every case listed was on the same server |
| One failed last save, same server, rejoin within 1 s, last autosave 54 s ago | 54 s, 2 fish and the coins lost |
| 5 min outage, leave during it, rejoin on the same server | 27 of 72 rolled back, up to 302 s, 15 fish, 11 upgrades |
| Same, other server | 0 of 72 |
| Hard crash | 1 to 38 s lost measured (limit is the 60 s save interval); rejoin takes 45.5 s |
| Hard crash, then 0 / 5 / 20 / 50% failures | kicked at the load limit 0 / 0 / 1 / 29 of 40 |
| Clean shutdown, four players, no failures | nothing lost |
| Same account on two servers | old server lets go after 5 s (15 s without messaging); never both loaded; no doubles |
| 720 purchases, 5 / 20 / 50% failures, crashes and leaves between | 0 of 90 players with a wrong count |
| Receipt before load, after leaving, twice at once, on two servers, stores down | never lost, never doubled |
| Fifth player | kicked with a clear text, lock released, no plot taken |
| 300 fast joins/leaves + 300 different players | instances 2625 before and after, threads 10 and 10, no subscriptions or locks left |
| Four players, one virtual hour, 5% failures, 9 reconnects | no rollback, no server errors, largest save 11.6 KB |

## Findings
### 1. BREAKS if published as it is: the build reads test saves (confirmed)
`src/server/Services/DataService.luau:18` uses `BalanceTest_PlayerData_v2`; live daf2583 uses `PlayerData_v2`. Also `LeaderboardService.luau:71,72,86` and `FeedbackService.luau:212`.
- Reproduce: `t10.luau`. A save in the live store is ignored: the player starts from zero, and bought tokens and perks in that save are not seen.
- Expected for 1.2: live players keep their saves. The prefix is deliberate for testing (docs/BALANCE_MIDDLE.md:3), so this is a release step, not a coding error.
- Fix: remove the prefix in those five places before publishing. With the right store a live-shaped save loads whole and gets `upgrades.polish = 0` (`t11.luau`; the save was made by this build with `polish` removed, not by daf2583 itself).
- Live: does not have it.

### 2. HURTS: a rejoin on the same server can roll back everything since the last good save (confirmed)
- Reproduce: `ta2.luau` (one failed write), `tg3.luau` (outage).
- Cause: ProfileStore repeats a failed last save after 1 to 20 s. A rejoin on the same server in that gap loads the old copy, because the lock is still that server's own (`IsThisSession`, ProfileStore `StartSessionAsync`). The repeated save is then refused (`SessionLoadCount` no longer matches, `SaveProfileAsync`). `DataService.load` (line 94) does not wait for it.
- Needs a failing DataStore write, so it is rare on a normal day; in an outage it is common.
- No paid item was lost: an unconfirmed receipt is sent again.
- Fix, in `DataService` (not in Vendor): remember the profile per UserId in `release`, clear it on `OnAfterSave`, and let `load` wait for it inside its 60 s limit. Tried in `tfix.luau`: 27 of 72 became 0 of 72.
- Live: same code, so yes.

### 3. MINOR: 45 s of silence after a server crash (confirmed on the server side)
- The new server waits for the dead one's lock (`SESSION_STEAL = 40`). The server sends nothing meanwhile (0 messages in 71 s in `t7.luau`) and `FishStart` returns silently without data (`FishingService.luau:173`). I found no loading text in the client by search; I did not see the screen.
- With stores down the kick came after 71.5 s, not 60: the limit is only checked between tries.
- Fix: a "Loading your save..." notice when loading takes over 3 s. Live: yes.

### 4. MINOR: a shutdown tells players "Your save was opened on another server" (confirmed in the fake server, suspected on Roblox)
- Cause: BindToClose ends the sessions, and `OnSessionEnd` kicks everyone still in with that text (`DataService.luau`, `OnSessionEnd` in `load`). On Roblox the players may already be disconnected by then.
- Fix: other text, or no kick, when `ProfileStore.IsClosing`. Live: yes.

### 5. MINOR: no warning while saving fails (confirmed by reading)
Players can play through an outage without knowing it is not saved. ProfileStore has `OnCriticalToggle`; nothing uses it. Live: yes.

## What felt good
Robux purchases survived everything. Session locks were released in every clean leave. Offline income did not pay twice after a crash.

## Not tested
- Real Roblox shutdown order, real DataStore throttling and request budgets, real network loss on the client.
- Game pass checks while Roblox answers with errors.
- `LeaderboardService` keeps a few entries of players who left (9 after 307 players): too small to matter in an hour, not followed further.
- Memory in bytes: only table entries, instances, threads and subscriptions were counted.
