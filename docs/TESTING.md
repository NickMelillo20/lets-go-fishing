# Testing

## Automated (Lune)
`lune run tests/run.luau` covers config integrity (16 regions x 8 animals, rarity slots, variant odds and income, cosmetics and achievements), weighted RNG, odds, pity, luck, formulas, number format and save versions.

`python tools/gold_sheet.py check` tests the price sheet reader. After a price change: `python tools/gold_sheet.py import` on a fresh export must leave `Economy.luau` unchanged.

## Studio: data
1. Play: Output shows `[Client] data synced`.
2. Command bar (server): `require(game.ServerScriptService.Server.Services.DataService).get(game.Players:GetPlayers()[1]).coins = 500`, stop, Play again: coins 500.
3. Disable API access, Play: player is kicked with the load-failure message (no defaults saved).

## Studio: playtest
1. Cast from the dock: tap a fish to catch it, drag or press W to see older regions, STOP leaves. The map must never show between the dive, the hatch and home.
2. Catch: the egg lands on the dock with its odds, the tag climbs to the fish's real one, extras pop, the number counts up to the real odds and the caught fish jumps out (no rarity banner, no silhouette); you teleport home holding the animal in your hands, the ring is green in your tank, PLACE puts it there and coins tick.
3. Fill the tank (3 slots at start): the next catch offers swap, keep in inventory, or buy a slot. Nothing is lost. Leave mid-carry and rejoin: the animal is in the inventory.
4. Expand stand: price follows `Economy.upgrades.pens`; slot count and the burst update.
5. Index shows 3 variants per animal; every 5 new entries is a milestone (+1% luck, flat Reach). Rewards: claim a milestone, an achievement, equip a title and the Golden Hook.
6. Settings (audio, reduced motion, screen shake, fast reveal) persist after rejoin.
7. Hatch SELL: a new species shows no KEEP / SELL row. A weaker copy (or a worse fish with a full tank) shows KEEP and SELL with the My Fish price, and the stage waits, also with Fast Reveal. SELL: coins up, fish gone, you stay on the dock with CAST up. KEEP or a tap elsewhere: old flow home. Gamepad A keeps, X sells.
8. My Fish: each bag fish has SELL (green = extra, one tap; orange = asks "SURE?" for 3 s). SELL n EXTRA and the sell stand (walk onto the plaza right of spawn, no prompt) sell exactly the extras and show the "SOLD n FISH" card; with none, a "No excess fish to sell." toast. A carried fish sold this way vanishes with no splash. The gold pill on My Fish matches the extra count.
9. Flat Reach: claim a milestone, an achievement or a playtime gift with `reach`: Reach jumps and the toast says "+ <m> Reach". Finish a region: +500 m; regions 1-7 have no Secret (and no Mythic before region 5), from region 8 its Secret adds +1,000 m.
10. Tank sizes: a Tiny fish is small and darts; a Huge or Gigantic one is much bigger, its back pokes above the rim, it never clips the glass, and its label sits above it. Standing in the tank hides the nameplates.
11. Eggs: hatch an animal egg (cube egg that looks like the animal; the top lifts off), a Prismatic Egg (galaxy) and a Christmas Egg.
12. Music (during the event): Christmas tracks crossfade, get quieter in a dive and a hatch, and the Music setting turns them down or off. Output shows no `[Music]` warning.
13. Christmas road: covers the routes to the dock, pond, stalls, sell stand and tanks; no dirt path shows through. A server started after the event has the old green map and dirt paths.
14. Feedback stand: at the west end of the lawn, off the walking routes; walking up to the box opens the feedback panel.
15. Rod Shop: no guide arrow; a yellow ball bounces over it only while a rod is affordable.
16. Aquarium circle: while holding a fish, walking into the white circle in your own plot opens My Aquarium.
17. Phone: four players with full tanks. The game stays smooth and the buttons stay usable.
11. Leaderboards: 2 low boards by the pond (Top Money, Luckiest Animal; no Most Animals) list the top players and #1 stands on the podium with their best animal (Studio without API access shows the players in the server). Rod Shop: equip an owned rod, rejoin, it stays equipped. Pond sign: buy a level, Reach per second rises. Playtime panel never opens by itself.
12. Shop: every Robux item shows its picture, not an emoji (known reuse: Big Bundle shows the Starter Bundle art, Lucky Boost the Lucky Clover art).
13. Prismatic Egg: the card shows "Odds in <region>" for your deepest region and is missing for an account where paid random items are restricted. Buy 10 (Studio): the open panel closes, you stand on the dock and the eggs hatch one after another; each fish is Prismatic, from your deepest region, never its most common tier; the counter drops by one per hatch; leave after 3 and rejoin: 7 are left. With a full bag the egg fish is kept.
14. Phones (Device Simulator: iPhone SE 667x375, iPhone 14 844x390, Galaxy A06 800x360, iPad): nothing under the notch or the top bar, buttons at least 44 px, no text cut. Check the hatch KEEP / SELL row and the reveal title, Super Casts and PLACE / KEEP IN BAG clear of the jump button and My Fish, the 2x2 menu on the A06, the stats clear of the thumbstick, the My Fish compact list, the SOLD card, and that big banners wait until a panel closes.

## Studio: exploit checklist
| Attack | Expected |
|---|---|
| Fire any remote 100x/s | Excess dropped |
| Wrong arg types / nil / huge numbers | Rejected, logged |
| Place an animal you do not own | Rejected |
| Place outside your own aquarium, or far from the plot | Rejected |
| FishPick with a bad index, or earlier than the swimmer could arrive | Rejected |
| Claim a milestone or achievement twice, or one not reached | Rejected |
| SellFish with a tank fish, an unknown uid or another player's uid | Ignored |
| SellExcess spam, or SellExcess from far from the sell stand | 1 s cooldown; out of range ignored |
| Leave mid-purchase | Grant recorded once (receipt id) |
| HatchPrismaticEgg with 0 eggs, off the dock, during a cast, or 20x/s | Refused; at most one hatch per `Economy.prismaticEgg.gap` s; an error keeps the paid egg |
| Two servers same player | Second gets the session; first kicks |
