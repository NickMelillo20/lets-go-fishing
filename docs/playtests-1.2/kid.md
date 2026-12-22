# kid: the seven-year-old who does not read

Ran `lune run tools/kid_bot.luau 40 3` in the private copy: one slow child (1.5x action time, 4 fish seen, GOOD meter, 40% of the time at the pond, shop every 15 s) with one bad habit at a time, 40 seeds, 3 h. `EconModel` in the copy also got the real Starter Epic boost, luck only from claimed milestones, and a "worst fish" pick. Free play, no Christmas, no pond pop-ups, no lake item, no walking time.

## Damage per habit (medians at 3 h, worst first)

"Worse" = lifetime coins of the good child divided by theirs. Good child: region 5 at 11 min, region 8 at 36 min, region 14 at 3 h, 6.0e15 coins, 37 buys in 10 min.

| Habit | Region 5 (min) | Region 8 | Region at 3 h | Coins earned | Worse | Longest wait for a buy (min) |
|---|---|---|---|---|---|---|
| Never places, keeps all in bag | 140 | - | 5 | 100 | no income at all | 179 |
| All bad habits at once | - | - | 1 | 1.5e5 | 4e10 x | 123 |
| Fishes region 1 forever | 19 | 116 | 8 | 8.9e7 | 7e7 x | 24 |
| Buys nothing | 103 | - | 5 | 1.5e9 | 4e6 x | 180 |
| Only Hook and Polish | 102 | - | 5 | 1.9e9 | 3e6 x | 73 |
| Only rods | 102 | - | 5 | 2.0e9 | 3e6 x | 102 |
| Never trains, never claims | - | - | 3 | 2.0e9 | 3e6 x | 36 |
| Only tank slots | 84 | - | 5 | 3.9e9 | 1.6e6 x | 74 |
| Never uses the Upgrades stall | 76 | - | 5 | 7.7e9 | 8e5 x | 46 |
| Never trains | 169 | - | 5 | 8.3e9 | 7e5 x | 24 |
| Never upgrades the pond | 70 | - | 5 | 2.6e10 | 2e5 x | 24 |
| No claims, sells half, random fish, 10% pond | 56 | 164 | 8 | 1.5e11 | 4e4 x | 12 |
| Never places, sells every catch | 18 | 70 | 10 | 3.2e11 | 2e4 x | 15 |
| Sells every fish better than the tank | 16 | 69 | 10 | 3.7e11 | 2e4 x | 16 |
| Taps the worst fish | 20 | 61 | 11 | 1.6e13 | 375 x | 10 |
| First hour only at the pond | 61 | 89 | 12 | 1.1e14 | 54 x | 61 |
| Never uses the tank stand | 12 | 40 | 13 | 2.8e14 | 22 x | 10 |
| Never claims anything | 20 | 59 | 12 | 4.5e14 | 13 x | 6 |
| Taps a random fish | 15 | 42 | 13 | 7.6e14 | 8 x | 6 |
| Sells half of all catches | 13 | 41 | 13 | 1.9e15 | 3 x | 6 |
| Sells the best tank fish every 10 min | 11 | 36 | 13 | 3.4e15 | 1.8 x | 6 |
| Always holds the Twig Rod | 11 | 36 | 13 | 4.9e15 | 1.2 x | 6 |
| Never buys a rod | 11 | 36 | 13 | 5.4e15 | 1.1 x | 8 |
| Buys the most expensive thing | 14 | 38 | 13 | 5.8e15 | 1.0 x | 6 |
| 75% / 90% of the time at the pond | 9 / 11 | 27 / 28 | 15 / 14 | 2.0e16 / 1.2e16 | better: 0.3 x / 0.5 x | 8 |

## Softlocks: none found (code reading plus runs)

- 0 coins, 0 fish, 0 placed: a cast costs nothing and needs only the dock (`FishingService.luau:173-203`); the Twig Rod is free and level 0 can never be sold.
- Any normal fish sells for at least 100 coins (`Formulas.sellPrice`, `Economy.sell.min`); a player with an empty tank and 0 income still reached region 10 this way.
- Tank fish cannot be sold directly (`AquariumService.sell` skips them); store, then sell. Selling a good bag fish asks "SURE?" (`FishPanel`).
- No purchase goes below 0 (`EconomyService.luau:26`); every upgrade is a gain, so no buy can trap a player.
- A wrong region is left automatically once, on the first cast after a new region opens (`FishingService.luau:200-204`). Full bag (500) auto-sells and never blocks a catch.
- Closest thing to a lock: fish in the bag, nothing placed, nothing sold = 0 coins/s for as long as the child goes on.

## First 10 minutes without claiming quests: works, slower

First buy at 45 s and longest wait 75 s, the same as with claims. 26 buys instead of 37, region 3 instead of 4, income 9.7K/s instead of 47K/s. The 100 coins of the first quest are not needed.

## Findings

### 1. HURTS, confirmed by code and bot: one unclaimed quest removes the guide arrow for good
- `src/client/Objective.luau:19`: until achievement `first1` is claimed the target is `nil`. Only the target is used (`WorldHints.luau:170`); the sentence "Open QUESTS and claim your 100 coins!" is never shown anywhere. The same `nil` comes from an unclaimed milestone when the tank is full (`:27`) and from not buying the Bamboo Rod (`:21`).
- Reproduce: catch, place, never open Quests. Bot: no arrow for 96% of the first 10 min and 100% of 3 h.
- Cost: a child who goes only where the arrow points (no arrow = keeps fishing) is in region 3 after 3 h; claiming only the first quest does not help (region 3, milestones block it next). With the fix below: region 14.
- Expected: the arrow keeps showing dock or pond. What remains for a non-reader is the red badge on the Quests tile and one text toast about the pond at 150 s.
- Smallest fix: delete the `first1` and milestone branches, and let the rod and slot branches fall through (the yellow balls already mark those stands).
- Live: yes, `Objective.luau` is identical in daf2583.

### 2. HURTS, confirmed: the arrow sends you to the pond and never to the region you just opened
- `Objective.luau:34-39`: once the tank is full, the target is `TrainingPond` for every next region. Nothing points to the dock when a region opens; only a text toast says "Go fish there!".
- Bot: a child who claims everything and follows the arrow makes 34 casts in 3 h (good child 270) and earns 31x less.
- Smallest fix: target `Dock` while `d.stats.bestDepth` is below the deepest open region's `minDepth`. In the bot, fixes 1 and 2 plus three catches per new region cut the loss to 1.6x. Live: yes, same file.

### 3. HURTS, confirmed in the model: rods hardly matter
- Never buying a rod: region 13 against 14 at 3 h, and equal at 9 h (region 20, 1.1e21 against 9.2e20 coins). A better player (10 fish seen, GREAT meter, 30 seeds, 8 h) shows the same: region 19 and 3.6e20 coins with and without rods (`tools/kid_bot10.luau`).
- `tools/lure_income.luau`: the rod's lures move average income from -0.9% (Twig) to about +6% (last rods); `real` x1 to x10 mostly meets the rarity caps.
- The rod is the shiniest thing in the game and has the biggest banner, but a child who saves for rods only is stuck in region 5 for 3 h. Partly a user decision (luck caps, flat lures), so this is a design question. Smallest change: a small income or Reach bonus per rod. Live: not measured.

### 4. MINOR, confirmed in the model: fishing less is better
- 75% of the time at the pond earns 3.3x more than 40%, 90% earns 2x more, because the next region (about x4.6 income) beats more catches here. An idle child is not punished, which is good; a child who loves fishing is. Never training is the harshest single wall that can happen by accident (region 5 at 2 h 49).

### 5. MINOR, code confirmed, rate from a model: "NEW ROD UNLOCKED" is lost for good if the money is spent first
- `AffordPopup.luau:91` marks the level as announced before the card is shown; `:371-374` and `:383-389` drop it when the player is too poor at that moment, and it is never announced again for that level.
- Mostly phones, where a pill waits up to 60 s: about 3 of 13 rods in 3 h. Desktop: 0 in the model, still possible while a panel is open. Smallest fix: `announced[id] = nil` when an item is dropped. Live: yes, same logic.

### 6. MINOR, confirmed by reading
- "Fill your aquarium" always points at the dock (`Objective.luau:25`), also when the bag is full of fish to place. A child who buys only slots gets empty slots and an arrow away from the tank. Fix: point at the own tank when the bag is not empty. Live: yes.
- Water and Plants never get an "affordable" card (`AffordPopup.luau:39-46`); only the yellow ball shows them. Live: yes.
- The "3 UPGRADES READY" card buys all of them on tap (`AffordPopup.luau:132-137`), but each was checked alone: if the sum is too high the child gets red "Need X coins." messages for the rest. Live: yes.

`UpgradeCard.luau` is fine for a non-reader: green or red price, dimmed when too poor, a shake when pressed.

## What felt good
- Selling every catch, tapping at random or buying the most expensive thing never stops the game.
- After a catch you stand in front of your tank with the fish in your arms and one green button.
- Yellow balls over stands need no reading. "SURE?" protects good fish.

## Not tested
Studio or a real screen, walking time, falling or getting stuck on the map, the static ground chevrons (they still show the roads when the arrow is gone), Christmas fish and road, Robux items, offline time. The arrow-following child is a strict model: real children also wander.
