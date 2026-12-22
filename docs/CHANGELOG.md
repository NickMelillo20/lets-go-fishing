# Changelog

Older entries are in the git history.

## 1.2 (2026-12-22)
- Lucky Waters (2x luck) lasts 5 min every 20 min, was 2 min every 10 min.
- Saves upgrade by themselves (schema 13): Aquarium Ads never pay less than before, awards already earned stay.
- New rarity above Secret: Divine, in regions 17 to 20 only. Mythic / Secret / Divine of the 8 fish: 3 / 4 / 1, 2 / 4 / 2,
  1 / 5 / 2, 0 / 5 / 3. Fish, incomes and prices are the same; the strongest fish of each region got the new rarity.
  In those regions the Divine is the region's bonus fish, so finishing the region needs its Secrets too.
- Shiny Polish has its own icon and is a late game gold sink: 50 levels, 500M to 1Sx. At the last level, with usual luck,
  about 1 in 6 fish is Shiny and 1 in 10 Prismatic. Common Prismatic catches stop being announced.
- Combined with test 22 (luck score, new hooks, friend boost, gift card). The bigger luck totals made fish earn too much,
  so fish income is lower: x0.88 in region 3 down to x0.15 in region 20, regions 1 and 2 unchanged. Simulated time to
  region 20 with the matching rod: 5.05 h (5.3 h before the merge).
- Shiny Polish works on every catch with the new luck totals.
- Luck has no cap: more luck always brings more of a region's best fish. Rare fish are rarer at luck x1.
- The luck charms (Robux) also multiply the chance of the best fish directly: about x2 per cast with the 2x charm.
- Every rod is made for a region. An older rod is slower there (Reach and luck x0.75 per rod behind, never under x0.2).
- Every catch pays Reach. Each Fishing Hook level gives +4% Reach, plants up to +300% luck and +40% Reach.
- 5 daily and 5 weekly quests from bigger pools. Reach quests pay a share of the way to the next region. Regions 9-20 have new achievements for 2, 4 and 6 different animals.
- Fixed: rejoining the same server while a save was failing could load the older save.
- Fixed: a modified client could earn pond Reach between two catches.
- Milestones, gifts, achievements and finished regions pay at least 1 to 2% of the way to the next region.
- Prismatic Egg odds follow the new luck tables.

## Next update (not published yet)
- Playtime gifts are easier to notice: the top bar button fills up pink toward the next gift, then turns green and wiggles. A card with CLAIM pops up when a gift is ready, and the next gift shows when a player opens the Roblox menu, the step before leaving (`GiftCard`).
- The luck roll, the luck number after a hatch and its result line show our gem clover instead of the clover emoji (`LureTile.clover`).
- Luck matters: one luck number (lures x every boost, the total on screen) decides how good the fish is, the same on every rod. A plain catch is plainer, and big totals make something certain, shown in the luck roll: x10 a Super tag, x50 Big, x100 Golden, x1,000 Diamond, x10,000 Huge + Shiny, x100,000 Godly + Radiant, or better (`Config/Lures.sure`).
- Lures roll small numbers most of the time, so a big one stands out: usual total x1 on the Twig Rod (a new player starts at x1 luck) up to x30 on the Void Rod. Jackpots x25 / x100 / x1,000 stay on every rod. Paid lures about +10 / 20 / 35%, x1.6 to x1.9 with all three.
- "1 in X" = how rare the fish is in its region times its lucky parts, each as "this good or better": about 1 in 3 for a plain common, 1 in 222 for the rarest one of region 16. It starts at 1 over the egg and grows with every bounce. Old LUCKIEST ANIMAL records are set again from the animals each player owns, and the board starts empty (`TopOdds_v3`, save schema 12).
- Christmas Egg animals follow your best fish: their coins/s rise with it, also for animals hatched before, and never go down (`AnimalStats.refreshEggs`).
- Analytics: funnels `Actions` (every player action, 10 areas, 1st / 2nd / 5th / 20th time) and `Menus` (opened, then did something). That is 10 funnels, the Roblox maximum.
- Every rod fishes with its own hook: 29 block models in the look of the rod (`Visual/Blocks/Hooks`). The hook follows the cursor (finger or stick) in every direction, swings and turns; the line follows it. The Fishing Hook upgrade colors its ring, glow and line; a Super Lucky Cast turns the hook gold.
- +25% gold while a Roblox friend is in the same server (`FriendService`, `Economy.friends`); one friend is enough, more do not add up. It counts for the tank income while you play, not for offline income or rewards.
- At the end of a hatch your luck total flies into the "1 in X" number and multiplies it to a luck score (🍀, `Progress.luckScore`). The result card keeps the real odds next to it.

## Unreleased (2026-12-22)
- Lures are real dice now: every rod lure can hit x25, x100 or x1,000 (5% together), and Prismatic Eggs roll the lures too (before, their luck was the same number every time). Average income per catch stays within 5%. The luck animation jumps about half as much. The arrow from the spawn to the aquarium is gone.
- Balance (playtest): luck raises a rare tier at most to the share of the tier below it, so Uncommons keep showing up and more luck never means fewer Secrets; Leafy Sea Dragon is more common; Aquarium Ads levels 7-46 give more (same prices, still +500% at the end); most pond levels from 4 up give more Reach per second.
- New drawn icons for the luck roll, the lures, the Reach packs and the Christmas Egg packs (`Config/IconArt`, two sheets), instead of the 3D models. The 10 new Robux products exist on Roblox: 3 lures, 3 Reach packs, 4 Christmas Egg packs.
- The feedback stand stands against the west fence, and the winter music is almost three times louder.
- Index while fishing: an INDEX button (gamepad Y) opens a compact view at the left edge with the animals of the region you fish in, caught and missing, and a count like 5/8. It follows W / S, hides for the catch and the hatch and stays as you left it. A cast now closes any open panel; an open Index goes on as the compact view.
- Christmas road (icy cobbles, candy stripe curb), softer snow light, candy canes no longer flicker, the yellow ball replaces the arrow at the Rod Shop.
- Calm Christmas background music while the event runs (6 Creator Store tracks, `Sounds.music`), quieter during the dive and the egg hatch. The Ambience setting is now called Music and scales both.
- Christmas event until 2026-12-26 12:00 UTC: snowy map with lights, candy canes, snowmen and a big tree; 32 event fish (2 per region) with their own rarity, a fishable Christmas Tree (2x Prismatic chance in your tank), 2x luck and 2x gold forever for all 32.
- Christmas Egg in the shop until the event ends: six egg-only animals with shown odds, 1 / 3 / 10 / 50 eggs. Not for sale until its Roblox products exist.
- Feedback stand, at the west end of the lawn facing the spawn (off every walking route, it opens only right at the box): the first message pays 1 Super Lucky Cast. The owner of the game reads all messages with READ in the same panel (DataStore `Feedback_v1`, one key per UTC day).
- All 128 animals remade as block models (`Visual/Blocks`). They are larger in the tank and in your hands, Huge and Gigantic most.

## 1.1.0 (2026-12-22)
- Egg hatch: a luck roll first (one bobber per real luck source, their exact product), then bigger rank-ups, a held tremble and a typed result. "1 in X" is now the odds of that exact fish at x1 luck (species, tag, variant, mutation, size), so numbers are higher and records compare fairly. Old LUCKIEST ANIMAL records are kept.
- Playtest fixes (2026-12-22): a bouncing yellow ball over every stand where you can afford an upgrade; Quests and Rewards wiggle, glow and say CLAIM!; the tank's water color shows from every side (Glass walls hid it); selling a fish pays 60 s of its income (was 1.5 s).
- Lures: every rod carries 1 to 8 fishing lures that flip and multiply before each hatch and drive tag, shiny, mutation and size (`Config/Lures`). The shown rod luck (x1 to x500) is gone.
- Shop: permanent Rainbow, Void and Glitch lures with an ODDS button, and three Reach packs. Not for sale until their Roblox products exist.
- Rods: effects per rod that grow with the price (`Config/RodFx`), a held pose with idle sway, a flourish on a rod change.
- World: tank fish lean and hover, fish shadows in the AFK pond, lanterns on the dock.
- Sounds: 36 new sounds (`Config/Sounds`, made by `tools/sfx/make_sounds.py`). Built-in stand-ins play until the uploaded ids are filled in.
- Phones: both 2x Reach buttons sit at the bottom right; the "you can upgrade" card is a slim pill that fades after 4 s.
- Analytics: almost every player action is tracked, six new funnels (docs/ANALYTICS.md).

## 1.0.0 (2026-12-21)
- Only Fast Reveal owners can skip the egg hatch. Everyone else sees the full reveal and no "tap to skip" hint.
- Reach hint: after 2.5 min of play, a player who has not trained at the pond gets one small toast per visit (`Economy.pondHint`), never during a dive or hatch.
- Rare fish show up more (user playtest): Legendary 0.1% -> 3-5% in regions 1-3, Mythic 0.1% -> 4-6% in regions 5-7, Secrets 10% -> 12% per species. Index boost: each fish of a region in the player's index (Normal variant) makes the ones still missing there 50% more common, so the last one weighs x4.5 (`Economy.fishing.indexBoost`, `Genetics.indexBoost`; not for the Prismatic Egg, whose shop odds stay exact). The Index shows the player's real chance, marked BOOSTED.
- Fresh start for everyone: saves moved to `PlayerData_v2`, leaderboards to `TopGold_v2`, `TopOdds_v2`, `TopGoldInfo_v2`. The v1 stores are kept, not read.
- Aquarium Ads: 4 more levels (250T, 2Qa, 3.5Qa, 7.5Qa; 47 in total, still +500%) to shorten the waits after hour 4.
- Fish income curve (pacing v10): regions 1-2 unchanged; region 3 x1.16 rising smoothly (x1.55 region 5, x2.4 region 8, x4.3 region 12) to x5 in regions 13-16. New `tools/income_sheet.py` and `docs/FISH_INCOME.xlsx`.
- User price sheet (pacing v9): new prices for Aquarium Ads, Fishing Hook, tank slots, water and plants; Aquarium Ads has 43 bigger levels instead of 100 (still +500% in total, `upgrades.income.totals`); save schema 10 keeps every old Ads bonus or more. One sim run: region 5 at 10 min, region 8 at 1 h 00, region 12 at 3 h 10, region 16 at 7 h 11; longest wait between two buys 118 s in minutes 1-30 and 18.1 min after (old prices: 91 s and 30.3 min).
- `tools/gold_sheet.py import` reads typed prices (25k, 1QA, 1Sx), names the row of any bad price and then writes nothing; `docs/GOLD_PRICES.csv` / `.xlsx` rebuilt.
- Launch docs sync (2026-12-21): save schema 9 (`lost`: animals of an unknown species are parked, restored when the species exists again); `DataSync` is a full snapshot or a partial `{ partial = true, coins, reach, stats, playtime, offers }` (`DataService.markLight` for per-second income and pond ticks); a load that cannot start in 60 s kicks with a rejoin message; no free plot = kick, so the place's Max Players must be 4.
- Catch (2026-12-21): new 2D hook art (`Icons` hook, hookGold, hookGlow, catchBurst, sparkle) and `CatchFx` (whip, flash, hit-stop, burst, "HOOKED!"); gold hook on a Super Lucky Cast. A carried fish is held in both hands at the chest and the rod is hidden (client only).
- Phones: dock buttons scale with `Ui.scaleFactor()`, the rod banner waits while you are on the dock on small screens, toasts sit below the banner (`Toasts.below`).
- Pacing sim 2026-12-21 (median, prices unchanged): region 5 at 10 min, region 8 at 58 min, region 12 at 2 h 56, region 16 at 7 h 10, Void Rod about 9 h 20; 21 bot buys in the first 120 s (v7: 25.5 / 26.5); after hour 4 a few waits of 10-16 min and one of 30-45 min before region 16.
- Shop prices checked against `Config/Shop.luau`: Big Bundle product 3749770891 (149 R$), Fast Reveal 149, 2x Reach 99 (49 first hour), Lucky Boost 5, Super Lucky Cast 25 / 99, first-hour 5 Super Lucky Casts 10 (was 99).
- A reveal is never skipped (user call 2026-12-21): an egg row waits for each answer ("Hatching...", up to 30 s, no second request meanwhile), a tapped fish waits 10 s on the hook instead of 3, and any catch or egg whose answer comes later still gets its full hatch as soon as nothing else is playing (`CastGame` `unshown`). Only leaving the game drops a reveal.
- Dock buttons on phones: CAST, SUPER, HATCH EGG, OPEN NEXT EGG and LATER sit in one frame that shrinks with the screen; on a phone held sideways SUPER and HATCH EGG stand side by side and LATER beside OPEN NEXT EGG, so the stack stays in the lower third.
- Prismatic Egg, QA fixes (2026-12-21): its shop tile has a SEE THE ODDS button that opens a phone-readable card with every rarity tier of your deepest region and its % at your luck, plus the size, tag and mutation chances (`Progress.prismaticEggEntries`, `Genetics.oddsLine`); the egg is offered only where `PolicyService` allows paid random items (player attribute `PaidRandomRestricted`, item flag `paidRandom`; a paid receipt is still always granted). `HatchPrismaticEgg` always answers: a refusal is `FishResult { refused, reason, left }`, and the client never asks twice after silence. The egg is spent after the animal is saved. A hatch voids a running cast meter and `FishCast` respects the server pause. Each egg of a row starts behind the Cover; the dock is tested fresh for each egg; LATER has gamepad B. A catch whose answer came late still hatches instead of reading "got away". Purchase toast: "10 Prismatic Eggs ready to hatch!".
- Game passes (launch audit 2026-12-21): a pass is granted after a purchase prompt only once `UserOwnsGamePassAsync` confirms it (the finished signal alone can be faked), and the ownership check at join retries instead of dropping a paid pass for the session on one failed call.
- Prismatic Eggs buffed and hatched in a row (user 2026-12-21): income bonus x2 -> x5, species rolled at luck x10 among the region's top 3 tiers without its most common tier, bigger sizes and better tags x10, never sold by a full bag (`Economy.prismaticEgg`, `Genetics.premiumEntries` / `luckyEntries`). Buying them fires `PrismaticEggs`: the client goes to the dock and hatches them one by one (OPEN NEXT EGG / LATER), then home with the best one. One save at the end of the row instead of one per egg.
- Shop and fishing (user playtest 2026-12-21): the dive opens with fish already swimming across (the cast's first fish are sent at once, `FishSwim.k`). The first-hour 10 R$ offer is 5 Super Lucky Casts (`superCast5Sale`, was 99; replaces `luckPack5`, save schema 8 moves its one-time flag). Prismatic Egg is its own egg: `HatchPrismaticEgg()` on the dock hatches a Prismatic animal of your deepest region (no more "next catch" arming, `UsePrismaticEgg` removed). Prices: Clover Pile and Coin Chest 99, new Big Bundle (both, 3 h) 149, Mega Bundle 249; bundles lead the shop list.
- Panels (user playtest 2026-12-21): Upgrades and My Aquarium show tall upgrade cards side by side, like the Rod Shop. My Aquarium lost the Catch odds button and the regions-completed box (odds stay in the Index). E / gamepad Y / a MY AQUARIUM button open My Aquarium inside your own tank when there is no fish to place. Quests: the line that explained the day 7 reward is gone; Super Lucky Cast prizes use the shop's art.
- Rarity mix per region follows the user's chart (2026-12-21, table in ECONOMY.md): region 1 has 3 Common, 2 Uncommon, 1 Rare, 1 Epic, 1 Legendary; no Mythic before region 5, no Secret before region 8; region 16 is 4 Mythic and 4 Secret. Species keep ids and incomes; rarities were re-assigned by income rank. Secrets are now common deep: 10% of catches per Secret species. Luck boosts tiers that are at most 15% of a region's catches, plus the top tier at most x2 (was: Rare and up). Server announcements only for tiers at most 5% of the region. Starter boost: Epic+ until the first Epic (was Mythic+ until the first Mythic).

### 2026-12-20/21 launch build
- Early waits cut (pacing v6): income levels 9-100 re-spaced (dense, 5s/10s numbers, level 100 still 1e21), rods 11-27, Hook levels 12-20 and tank slots 8-14 re-priced so something is affordable much sooner. Sim median of seeds 1-3: longest wait 1-10 min 75-98 s (was 66-125), 10-20 min 65-131 s (was 125-136), 20-30 min 57-115 s (was 154-229), 30-60 min 186-265 s (was 292-460), 60-120 min 400-494 s. Goal of 45-60 s not reached: the fixed user prices (pond 5M/10M/50M/100M/1B) are walls while income plateaus between region unlocks. Region 5 at 8-10 min, region 8 at 51-56 min, region 12 at 3.5 h, region 16 at 7.8 h, last rod 12-14 h. Pond Reach table unchanged (not restored).
- Starter boost: until a player has caught a Mythic or Secret, after their first dive about 35% of the swimmers are a real Mythic+ roll (the player still taps; ignoring them is allowed). After the first Mythic+ catch the odds are normal again. `Util/Starter.forcedOrder`, uses `stats.hatches` and `stats.mythicHatches` (no save change).
- Analytics: `AnalyticsService` logs a 19-step onboarding funnel, 30 s `progress_tick`, `session_end`, coin sink/source and region progression events (docs/ANALYTICS.md).
- Rods: 29 rods priced 100 to 10Qa coins. Shown luck is x1 to x500; the real odds (x1 to x10) did not change. Rods no longer give Reach.
- Pond: 16 levels (100 to 400T coins, 1 to 15,000 Reach per second) bought at a sign by the pond, next to the path to the dock (E or tap). Replaces Pond Training.
- Rod Shop: 4 new rods, equip any rod you own (`EquipRod`, save key `rodEquipped`, migration 5).
- Leaderboard: a board with the top 10 players by lifetime gold, and #1 on a podium with their best animal (`LeaderboardTop`, OrderedDataStore `TopGold_v1`).
- Shop: limited "5 Lucky Boosts" pack (10 Robux, first hour of play, once per account; product id still 0, hidden until set). DataSync `offerSecondsLeft`.
- Shop: three limited offers (first hour of play): 5 Lucky Boosts 10 R$, Fast Reveal 100 R$ (pass now 149 R$), 2x Reach 99 R$ (new pass 199 R$: double pond Reach per second). `Shop.offers`, DataSync `offers { [itemId] = seconds }` replaces `offerSecondsLeft`. A limited perk product sets `receipts["perk:<perk>"]` and the player attribute. New: 10 Prismatic Eggs (999 R$, permanent): the next cast keeps a Prismatic catch with x2 income (`animal.bonus`), save key `prismaticEggs`, migration 6, remote `UsePrismaticEgg`.
- UI overhaul: tap to buy, new card styling and icons for Shop, Rod Shop, Upgrades and My Aquarium. The Playtime panel no longer opens by itself, and the white tutorial text is gone.
- Economy pacing v5 (user's exact price lists): tank slots 1K, 10K, 50K, 100K, 500K, 1M, 2M, then x10 steps to 100T (slot 18), 500T, 1Qa: now 20 slots at most (was 14; `upgrades.pens.maxLevel` 17, test updated; nothing else limited it); Aquarium Ads start 500, 1K, 5K, 10K, 25K, 100K, 500K, 1M, x2-2.5 to 10B at level 20, then x1.3-1.45 per level to level 100 (a fixed `prices` list); pond 500, 1K, 10K, 50K, 100K, 1M, 5M, 10M, 50M, 100M, 1B, then 15B, 150B, 1.5T, 15T, with Reach per second lowered to 5 ... 8,000 (was 5 ... 15,000) to hold the region times; water 1K, 5K, 15K, 35K, 65K, 100K, 500K and plants 1K, 5K, 15K, 35K, 65K, 100K; rods Willow 500 ... Nautilus 1B and Fishing Hook levels cheaper (Brass 10K, Riptide 15M, Storm 100M); `tests/invariants.spec.luau` pond check now only needs rising prices and a first level no dearer than the first tank slot. Sim (seeds 1-3, fast player): about 80 buys in 40 min, longest wait before minute 30 is 2.5-3.8 min, region 8 at about 50 min, region 12 at 3 h 40, region 16 at about 8 h 15. `tools/simulate_economy.luau` prints the longest wait before and after minute 30 and the income per second at each buy (timeline CSV).
- The 30-second Playtime gift is 3 minutes of 2x coins.
- Darker green ground.
- Planned next: a 2-day Christmas event (TASKS.md).

### Earlier, unreleased
- 4 new rods between Bamboo and Driftwood: Willow, Reed, Cork and Brass (150K to 2M, x1.15 to x1.3 luck, 6 to 9 m/s at the pond). A new player gets a rod every 2-4 minutes in the first 15 minutes instead of waiting 15 minutes for Driftwood. Region times stay the same.
- 128 animals in 16 regions (roster v5). 32 of the old 64 stay (with better models to come), 32 are replaced by new ones (Piggyfin, Moo Shark, Sea Unicorn, Kelpie, Nine-Tail Fox, Medusa Jelly, Royal Griffin ...), and 64 are new in 8 new regions below 100,000 m: Magma Rift (250,000 m), Glacier Depths (500,000), Lost Atlantis (1M), Boneyard Abyss (2.5M), Dragon Trench (5M), Thunder Fjord (10M), Starfall Rift (25M), The Dreaming Void (50M). 8 new rods after Trident (Ember to Void, up to 15,000 m/s), new depth and region achievements, milestone rewards up to 200 discoveries and 3 new titles. Pacing: region 8 still at about 1 h 45, region 12 at about 4 h, region 16 at about 8 h 30.
- New pacing: a fast player reaches the last region (all 64 fish) at about 2 hours instead of 1. More levels on every upgrade (Fishing Hook 20, Pond Training 10 at +10%, income 100 at +5%) and very cheap first levels: about 25 buys in the first minute, then one every 1-3 minutes. New prices for rods, the Fishing Hook, Pond Training, income, tank slots, water and plants (docs/ECONOMY.md has the times).
- Playing now gives Reach, not only the pond: every milestone, most achievements (5 new ones), three playtime gifts and finishing a region (or its Secret) add flat Reach.
- Weekly quests are week-long goals now (more Shinies, Epics, Legendaries and Mythics, 1 hour at the pond).
- Selling a fish pays a little more than its income per second (at least 5 coins).
- Sell fish: a KEEP / SELL row on the hatch for an extra catch (you stay on the dock after SELL), SELL on each bag fish in My Fish ("SURE?" for a fish that is not extra), SELL n EXTRA in My Fish, and a sell stand on the plaza right of spawn. A "SOLD n FISH" card counts the coins up. Tank fish are never sold in bulk. A gold pill on My Fish shows how many extras you have.
- Fish in the tank show their size: Tiny fish are small and dart, a Gigantic one is about 4x a Normal one and its back rises out of the water.
- Robux items in the Shop have their own pictures instead of emoji.
- Phones: the hatch title sits under the top bar, Super Casts and PLACE / KEEP IN BAG moved off the jump button and My Fish, the dive controls stay out of the notch, the menu goes 2x2 on very short screens, the stats moved off the thumbstick, the panel dim covers the notch, My Fish has a compact layout, and big banners wait until a panel closes. Fish nameplates hide when you stand in the tank.
- Quests and Rewards badges bob until claimed.
- In progress: the world, shops, rods and aquarium remade as Blender models, same look.
- In progress: the player always holds the equipped rod (Blender models); every rod after the first has its own effect, better with each rod.
- New screen layout: Inventory, Settings, Profile and the Playtime gift sit in the top bar beside Roblox's own buttons. Left: Shop, Quests, Index, Rewards. Right: My Fish, a drawer with the fish in your aquarium (PICK UP, EQUIP BEST). Profile shows your rarest fish, total money, time played and fish caught.
- Fishing is new: stop the timing meter for a luck boost, then the hook hangs in the water while fish swim in from the left and right. Tap one and the hook catches it. W / S (D-pad on phones) moves between zones. The hook is a real hook; the Fishing Hook upgrade (was Fast Reel) gives it a new color every level.
- A new zone plays a dive past the old zones down to it.
- The egg hatches on the dock. The screen is covered between scenes, and the egg is gone when the fish shows. The tag climbs to the one the fish really has, one color per tag and no color twice, then a mutation and a big size pop as extras. The number starts higher for a rarer fish: it trembles, pops, gets larger and the number counts up to the real odds. Then the fish jumps out right away, with no silhouettes and no rarity roll. Legendary and up: the lights go down just before it bursts.
- Every fish now has a tag (Good, Great, Super, Amazing, Unreal, Insane, Godly) that changes its income a little (x1 to x2). It is its own roll, separate from Normal / Shiny / Prismatic. New size Big, and Colossal is now Gigantic. 96,768 different fish in all. Old saves are converted (schema 3).
- Odds are always whole numbers ("1 in 3").
- Full aquarium: a fish that earns less than every fish in it cannot be swapped in; it stays in the bag.
- Free item on the floor of the fishing lake, back left corner: swim down and walk over it, every hour: 2x boost, Reach, coins or a Shiny egg from your best zone.
- Mythic 0.48% to 1.5%, Secret 0.02% to 0.1%.
- Luck and coin potions cost Robux, no longer coins.
- AFK pond minigames come every 15 to 21 s.
- The game creator no longer gets the Robux passes for free (Roblox counts creators as owners, which gave x3 luck).
- Lower fish income in every region: the user set regions 1 and 2, regions 3 to 8 follow the same shape.
- 10 thumbnails and 2 icons for the game page and ads, with high-detail animals made for pictures (`docs/THUMBNAILS.md`).
- Dive: click or tap a fish and the hook jumps to it and catches it. Steering still works.
- Hotbar: the fish in your bag, best first (keys 1 to 5). With empty hands in your own tank, E places the next best one.
- New sculpted 3D egg and a new hatch: it bursts out of the ground, ranks up with a slam per quality tier, wobbles open and the top flies off. Each tier pops the screen (a quick zoom), with no camera shake.
- Every quality tier and size now looks different on the fish: Celestial cycles blues, Cosmic purples, Good and Great get a light tint.
- Legendary 1.7% to 2.5%, Mythic 0.29% to 0.48%, Secret 0.01% to 0.02% (Uncommon 17% to 16%). The odds panel shows the new numbers.
- Fix: placing a fish no longer respawns every fish in the tank.
- Fix: the PLACE button at the tank entrance now always places.
- Fix: fish no longer come apart (eyes and tail drifting off) while they hatch.
- Fix: the Index shows what your best animal of that kind really earns (size, quality and mutation included), the same number as in the tank.
- Gold rebalance: most prices are 2.5 to 5 times higher (first three rods unchanged, last rod 10B), and new players no longer get 15x quality luck until their first Shiny. The sure Shiny by catch 6 stays.
- The economy simulator now rolls catches like the server does.
- New 3D models for all 64 animals, sculpted in Blender. They bend as they swim: tails, wings, arms and jellyfish bells.
- Regions at 0 / 250 / 1,000 / 2,500 / 10,000 / 25,000 / 50,000 / 100,000 m, with rod, slot and look prices retuned to match.
- Every shown number is built from 5s and 10s: pond Reach 1, then 5 to 250 m/s, fish income, prices, rewards.
- New upgrade "Pond Training": +20% Reach per second, 5 levels.
- Daily rewards: a 7-day week that starts over, a different prize each day and a day 7 jackpot.
- HUD: luck next to Reach and coins; at the pond a bar shows Reach out of what the next zone needs.
- Fix: clicking a fish in the Index no longer flashes the panel. Fix: the Quests "!" no longer lights up for playtime gifts.
- Cleanup: saves restart at schema 1 (the game was never published, so there were no saves to keep). Removed the old save conversions, batch hatching of leftover eggs, the unused sell remote, the farm prototype models and the old v2 spec and research notes.
