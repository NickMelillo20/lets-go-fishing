# crash, round 2
- Fix in the worktree: `src/server/Services/DataService.luau` (`closing`, `load`, `release`). `load` waits, inside its 60 s limit, for the player's last save on this server. After 60 s the existing kick applies and nothing is loaded or written.
- If a different copy comes back (an older save in flight, or another server took the session), the wait ends 25 s later: longer than ProfileStore's longest retry pause (20 s). This branch was not forced in a test.
- `ta2`, `tg3`: one failed last save 0 of 3 rolled back (was 2 of 3); 5 min outage 0 of 72 on the same server (was 27 of 72), 0 of 72 on another server.
- `t5`, `t6`, `t7`, `tj` again with the new rules: hard crash at most 38 s lost, 45.5 s load; never loaded on two servers; 720 purchases, no wrong count; 600 joins and leaves without leaks; one hour with four players, 8 rejoins, no rollback, no server errors.
- `t12`: catch Reach and `gap` quests at four depths, leave at once or 1.5 s later, same / other server, with and without a failed save, and a crash. See the numbers in crash/t12.out.
- After a crash the claim, its Reach and the fish go back together or stay together.
