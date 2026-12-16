# Testing

## Automated (Lune)
`lune run tests/run.luau` covers config integrity, weighted RNG, odds, pity, luck, formulas, number format, migrations.

## Studio: Phase 1
1. Play: Output shows `[Client] data synced: 0 coins, schema 1`.
2. Command bar (server): `require(game.ServerScriptService.Server.Services.DataService).get(game.Players:GetPlayers()[1]).coins = 500`, stop, Play again: coins 500.
3. Disable API access, Play: player is kicked with the load-failure message (no defaults saved).

## Studio: exploit checklist (each phase adds rows)
| Attack | Expected |
|---|---|
| Fire any remote 100x/s | Excess dropped |
| Wrong arg types / nil / huge numbers | Rejected, logged |
| Splice with DNA you do not own | Rejected |
| Catch from far away | Rejected |
| Leave mid-purchase | Grant recorded once (receipt id) |
| Two servers same player | Second gets the session; first kicks |
