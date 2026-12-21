# Changelog

Older entries are in the git history.

## Unreleased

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
