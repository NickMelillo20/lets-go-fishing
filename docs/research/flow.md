# Flow research: core loop and first 10 minutes (flow-rabbit, 2026-12-16)

Fan guides disagree on exact numbers; treat timings as approximate. Copy patterns only, never names, art or text.

## What hits do
- **Steal a Brainrot: everything is visible and contested.** A central conveyor sells units to everyone at once. Rares show up on a timer (one guide: Legendary every 5 min, Mythic every 15 min). [allthings](https://allthings.how/steal-a-brainrot-roblox-efficient-stealing-events-and-rebirths), [buffget](https://buffget.com/news/steal-a-brainrot-economy-conveyor-sniping-vs-base-raiding)
- **Steal mechanic = tension.** You walk into an unlocked base and grab a unit. The carrier is slowed, cannot use items, and the owner gets an alert. One hit sends the unit home. [driffle](https://driffle.com/blog/how-to-steal-in-steal-a-brainrot/), [progameguides](https://progameguides.com/guides/complete-steal-a-brainrot-beginners-guide/)
- **Base defense is one button.** A base lock lasts about 30-60 s, then needs a manual re-press, and rebirths lengthen it. The countdown is visible to everyone, so raiders wait at the door and the owner rushes back. [allthings](https://allthings.how/steal-a-brainrot-roblox-efficient-stealing-events-and-rebirths), [games.gg](https://games.gg/roblox/guides/steal-a-brainrot-ultimate-beginners-guide/)
- **Scheduled server-wide events.** Twice weekly "Admin Abuse" runs 30-45 min on all servers, with map effects, income mutations and limited Lucky Blocks. Everyone races for the same spawns. [beebom](https://beebom.com/steal-a-brainrot-admin-events-guide/amp), [driffle](https://driffle.com/blog/steal-a-brainrot-admin-abuse-guide/)
- **Grow a Garden: the world changes while you are away.** Plants and pets grow offline. Shop stock is global and restocks every 5 min (eggs every 30 min). Random weather boosts every garden and adds mutations. [sportskeeda](https://www.sportskeeda.com/roblox-news/why-grow-garden-popular), [beebom](https://beebom.com/grow-a-garden-weather-events), [gamediscover](https://newsletter.gamediscover.co/p/what-grow-a-gardens-89-million-ccu)
- **Fisch: one NPC with one goal.** The starter rod is in hand. The goal is "catch 3 fish", then "earn and buy a rod". [destructoid](https://www.destructoid.com/fisch-roblox-beginners-guide/), [sportskeeda](https://sportskeeda.com/roblox-news/roblox-fisch-a-beginner-s-guide)
- **Common thread:** something new happens every 1-5 min (belt drop, restock, weather). Other players are visible and matter. Bases sit side by side on one map.

## Our loop today
Pond (AFK Reach) -> dock cast (timing meter) -> dive (steer hook) -> reveal -> fade-teleport home -> walk into tank to place -> coins.
- `Objective.luau`: one line, one target. Good (playbook 8).
- `WorldHints.luau`: arrow and chevrons to the target. Good (playbook 9).
- `HoldFish.luau`: auto-teleport home with the carried animal. Good.
- Offline earnings exist (`Economy.offline`, 50%, 8 h cap). The daily streak exists.

## Where we fall short
1. **No other players matter.** Plots are separate and nothing crosses between them: no visit, steal, gift, trade or shared spawn. A full server feels the same as a solo server.
2. **Nothing new happens on a clock.** There is no restock, weather, lucky-waters window or timed rare. After the first catches, every cast is the same roll with no reason to wait "one more cycle".
3. **No shared spectacle.** A rare catch only plays on the catcher's screen. There is no server announcement and no one comes to see the tank.
4. **The first objective makes the player read.** "Follow the YELLOW ARROWS ... press E" is about 9 words. The Fisch/Brainrot pattern is a short verb plus a counter.
5. **The pond gate is a wait, not a choice.** The "AFK at the pond: Reach x/y" step asks the player to stand still in the first 10 min. The hits fill dead time with contested spawns.
6. **The world does not visibly change while away.** Offline coins are a number. There is no grown fish, no new arrival in the tank and no restocked stall to see on join.

## Does stealing fit an aquarium?
Yes, as **"Poach"**: walk into another player's tank area, net one fish and carry it home. `HoldFish` already carries animals, so the reuse cost is low. Fair-play rules:
- **Tank lock:** a lock button on the plot (about 45 s, cooldown visible to all). The owner gets an alert ping plus an arrow to the poacher.
- **The carrier is slow and drops on one hit or splash.** The fish auto-returns to its tank.
- **New-player shield:** no poaching from or by players under 30 min playtime or below region 2.
- **Never lose collection progress.** Index discoveries and luck stay forever. Only the animal moves.
- **The top 1-2 fish by value cannot be poached** ("favorite" pin). The target is the spare middle of the tank, not the prize.
- **Opt-in alternative** if the user wants zero loss: "Borrow" copies 10 min of the fish's income to the poacher, and the owner loses nothing.

## Top 5 fixes (ranked)
1. **Server-wide "Lucky Waters" event:** every 10 min a 2-min window with x2 luck, a visible countdown and a server banner. Reuses the luck multiplier. (S-M, 1 day)
2. **Server catch broadcast plus tank visits:** a banner on Epic+ catches ("X caught a Mythic Kraken!") and a "Visit" button that teleports to that plot. (S, under 1 day)
3. **Poach with tank lock, shields and the fairness rules above:** gives the core social tension and reuses HoldFish carry. (L, 3-4 days)
4. **Timed rare spawn in the dive:** a guaranteed rare fish swims through the dive area every 5 min, shown on the dock board. It gives a reason to cast now, without fake near-misses. (M, 1-2 days)
5. **Shorter first objective and no pond wall in the first 10 min:** "Cast at the dock 0/1", and the region-1 cast works at starting Reach, so the pond is introduced at the first gate. (S, half a day)
