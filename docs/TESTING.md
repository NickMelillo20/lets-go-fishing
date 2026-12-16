# Testing

## Automated (Lune)
`lune run tests/run.luau` (35 tests) covers config integrity (8 regions x 8 animals, rarity slots, variant odds and income, cosmetics and achievements), weighted RNG, odds, pity, luck, formulas, number format and migrations (including 5 -> 6).

## Studio: data
1. Play: Output shows `[Client] data synced`.
2. Command bar (server): `require(game.ServerScriptService.Server.Services.DataService).get(game.Players:GetPlayers()[1]).coins = 500`, stop, Play again: coins 500.
3. Disable API access, Play: player is kicked with the load-failure message (no defaults saved).

## Studio: v2 playtest
1. Cast from the dock, dive: hold S and the hook sinks faster. Every visible fish is catchable.
2. Catch: rarity reveal plays, you teleport home holding the animal, the ring is green in your tank, PLACE puts it there and coins tick.
3. Fill the tank (5 slots at start): the next catch offers swap, keep in inventory, or buy a slot. Nothing is lost. Leave mid-carry and rejoin: the animal is in the inventory.
4. Expand stand: price follows `round(250 * 1.65^n)`; slot count and the burst update.
5. Index shows 3 variants per animal; a new discovery adds luck. Rewards: claim a milestone, an achievement, equip a title and the Golden Hook.
6. Settings (audio, reduced motion, screen shake, fast reveal) persist after rejoin.
7. Load an old schema 5 save: hybrids become ocean animals, nothing lost.

## Studio: exploit checklist
| Attack | Expected |
|---|---|
| Fire any remote 100x/s | Excess dropped |
| Wrong arg types / nil / huge numbers | Rejected, logged |
| Place an animal you do not own | Rejected |
| Place outside your own aquarium, or far from the plot | Rejected |
| FishPick with a bad index, or earlier than the swimmer could arrive | Rejected |
| Claim a milestone or achievement twice, or one not reached | Rejected |
| Leave mid-purchase | Grant recorded once (receipt id) |
| Two servers same player | Second gets the session; first kicks |
