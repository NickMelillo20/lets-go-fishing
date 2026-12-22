# Tasks

- Published to Roblox 2026-12-21 (overwrote the Lets Go Fishing place, experience 10791152009, Public, ages 16+). Studio publish only; nothing committed to git.

## User playtest notes 2026-12-21 (in progress)
- [ ] Dive: fish are visible and walking at once, no 0.5-1 s delay
- [ ] Number font matches the Robux price font
- [ ] Shop icon: no exclamation mark; glossy shine and a wiggle about every 60 s
- [ ] Catch Odds button removed from My Aquarium (and regions completed text)
- [ ] Upgrades (Upgrades stall and My Aquarium) are vertical lists like the Rod Shop
- [ ] Super Lucky Cast x5 as the first-hour offer (10 Robux; regular price shown); same icon in Quests
- [x] Prismatic Egg is its own hatchable egg (a special Prismatic animal from your best zone), colorful galaxy look (galaxy egg, hatched in a row on the dock; SEE THE ODDS and the PolicyService gate done)
- [ ] Shop prices: 2x coins 3 h 99, 2x luck 3 h 99, both 149, 6 h 249; starter bundle highlighted at the top
- [ ] Banner at the top for 10 s when the next rod is affordable
- [ ] E opens My Aquarium
- [ ] Quests tab: 7-day reward explanation text removed
- [ ] Publish the game; set the Roblox product prices

## Done
- [x] Playable demo: cast, dive, egg reveal, carry and place, tank upgrades, Index, quests, daily rewards, milestones, shop
- [x] Launch build UI and systems (2026-12-20/21): Rod Shop (4 new rods, equip any owned rod), rod prices 100 to 10Qa with shown luck x1 to x500, pond sign with 16 levels (Reach no longer from rods), 2 leaderboards by the pond (Top Money, Luckiest Animal; Most Animals removed) with #1 podium, ZooService/ZooPanel renamed AquariumService/InventoryPanel, offline income 25%, bag-full rule (keep a catch if it earns more than the bag's worst fish), rarity chart per region (no Mythic before region 5, no Secret before region 8), UI overhaul (tap to buy, new cards), Playtime no longer opens by itself, 2x coins playtime gift, tutorial text removed, darker green ground
- [x] Clean numbers, new zone depths (up to 100,000 m), Pond Training, code cleanup (2026-12-19)

## Before launch (user list, 2026-12-20)
- [ ] Art for the Robux items
- [x] Rework upgrade prices: rods, Fishing Hook, Pond Training, income, tank slots, water and plants re-priced cheap early, grind later (pacing v5, 2026-12-20; docs/ECONOMY.md)
- [x] Rework each upgrade on its own (pond sign, Rod Shop)
- [ ] Improve fishing
- [ ] Rewards and Quests overlap: find one clear solution
- [x] Better UI icons (UI overhaul, 2026-12-20)
- [x] Pace of the game (v5, 2026-12-20): something to buy every 30-90 s until minute 25, region 5 at 8 min, region 8 at about 50 min, region 16 at about 8 h 15; 20 tank slots (simulated; needs a real playtest). Sim 2026-12-21 (median): region 5 at 10 min, region 8 at 58 min, region 12 at 2 h 56, region 16 at 7 h 10, Void Rod about 9 h 20
- [ ] Fish size matches its tag in the world (Tiny is small, Gigantic takes up space)
- [ ] SELL button for fish in My Fish (user decided yes, 2026-12-20; price set: 1.5 s of the fish's own income, at least 5, `Economy.sell`)
- [x] More Rewards (milestones, achievements) and quest rewards that give flat Reach: on every milestone, 30+ achievements (5 new), playtime gifts, region completion; about a third of Reach by region 8

## Now
- [ ] New animal models are in the game (64, sculpted, they swim). Left: look at them on a phone (frame rate), and tap a fish in the dive on a phone to catch it
- [x] User price sheet applied (2026-12-21, pacing v9): Aquarium Ads 43 levels, new Fishing Hook, tank slot, water and plants prices, save schema 10
- [ ] User playtest of the new pacing: rods, slots, plants and water at the times in docs/ECONOMY.md (simulated so far)
- [x] 4 starter rods between Bamboo and Driftwood (Willow, Reed, Cork, Brass), one every 2-4 min in the first 15 min (2026-12-20)
- [ ] Rod sculpts 18..29 (Willow, Reed, Cork, Brass, Ember..Void) are built (`rods.glb`); import it in Studio and run `tools/pack_rods.luau` so `RodModels.rbxm` has them (until then they borrow an older sculpt, see `RodBuilder` BORROW)
- [ ] Claim the 50 m reward by hand in Rewards (only the logic was checked)
- [ ] Buy a pond level at the pond sign in a live game (only the logic was checked)
- [ ] Re-run `lune run tools/simulate_economy.luau` with the new rod and pond prices and update the times in docs/ECONOMY.md and GAME_DESIGN.md (they are from before 2026-12-20)
- [ ] Check the 2 leaderboards in a live server (needs API access; Studio shows only the players present)
- [ ] Check the phone layout on a device
- [ ] Check the Index with unlocked fish, and claim a region reward
- [ ] Test saves: publish the place, enable Studio API access, rejoin and check data persists
- [x] Developer products and game passes created, ids in `Config/Shop.luau` (2026-12-19)
- [ ] Buy one Robux item in the published game and check the grant is still there after a rejoin

## Before launch (open, 2026-12-21)
- [ ] Set the place's Max Players to 4 in Creator Hub (`PLOT_COUNT`; a fifth player is kicked)
- [x] Upload the pass icons (Creator Hub): all 4 done 2026-12-21, waiting for Roblox moderation
- [x] Own art for `bundle3` and `luckyBoost` (uploaded 2026-12-21; Mega Bundle art re-cut without its grey square)
- [ ] Check the maturity questionnaire (it says 16+ here; a fishing game should be Minimal/Mild; answer paid random items = yes)
- [ ] Live-server test of saves, PolicyService and a real purchase
- [x] Receipts are answered `PurchaseGranted` only after the save holds the receipt mark (`DataService.saveAndWait`); not run on a live server
- [ ] Weekly quests wmythic / wlegend cannot be finished before region 8 / 7 (user: leave)
- [ ] Decide the Prismatic Egg bonus: x5 gives 40-70x a free tank at purchase; design suggests x2-x3

## Before pushing tonight (human)
- [ ] Publish to Roblox (File > Publish; rebuild with rojo first)
- [ ] Set the game pass and developer product ids in `Config/Shop.luau` if any are still test values
- [ ] Check the icon and thumbnails in the Creator Hub
- [ ] Join a live server: buy a rod and a pond level, equip a rod, rejoin and check it stays, see the leaderboards fill, claim a gift
- [ ] Buy one Robux item and check it after a rejoin
- [x] Created in Creator Hub 2026-12-20 and ids pasted into `Config/Shop.luau`: dev products 5 Super Lucky Casts 10 R$ (3749200396, was 5 Lucky Boosts), Fast Reveal sale 100 R$ (3749200626), 2x Reach sale 99 R$ (3749200768), 10 Prismatic Eggs 999 R$ (3749200926); game pass 2x Reach 99 R$ now, was 199 (2130599699); Fast Reveal pass set to 149 R$. Managed pricing off on the new ones.
- [x] 10 Prismatic Eggs is a paid random item (user call 2026-12-21): tier odds on the shop card and PolicyService gate done 2026-12-21 (docs/MONETIZATION.md). Needs a Studio look at the card text and a live check of the policy answer. Was: Decide: 10 Prismatic Eggs is a paid guaranteed-variant item (species still a normal roll); the rule says no paid random items

## Next
- [ ] **First thing next session:** redo the man in every thumbnail so he looks like a real Roblox character (user call 2026-12-19; details in docs/THUMBNAIL_STUDY.md section 7)
- [ ] First dive at 0 m of Reach: the depth counter stays at 0 m
- [ ] Waits grow after about 2 h 30 (only income levels and the collection are left)
- [ ] Shop menu color does not match the stall; neon tank rims are very bright; CAST buttons flash during the teleport home
- [ ] More hook skins and decorations

## Later (agreed with the user 2026-12-19; do not start until the core 3 hours are fully laid out)
- [x] Reach from rewards and quests: amounts reviewed per stage (2026-12-20, docs/ECONOMY.md "Flat Reach")
- [ ] Timed events (for example a timed rare swimmer in the dive)
- [ ] A boost for playing with friends
- [ ] A fish that earns 400B/s: the thumbnail `07_rich_tank` already shows "+400B/S" (the best base income today is 300K/s)
- [ ] Decide what players do after the core 3 hours (rebirth is one idea, not agreed)
- [ ] Christmas event (user, 2026-12-20): lasts 2 days. 10 event fish that can spawn in any region, each with its own rarity, all very rare. Income scales with the player's best fish: the most common event fish earns 1.5x your best fish, the rarest 3x. Catch all 10 and your account gets permanent 2x coins.

## Backlog (post-MVP)
Trading, rebirth, traits, weather events, bosses, extra leaderboards, cross-server announcements.

## Next session (user, 2026-12-21)
- [x] Move the pond upgrade sign (`buildPondSign` in WorldService) diagonally across the pond, back right seen from the path (user call 2026-12-21)
- [ ] (user paused this 2026-12-21) Reset the user's own player data on the live game for a full playtest (user: lemoncookie1651, id 58033611). Destructive: confirm first, back up the save, then delete only that one key (ProfileStore key `Player_58033611`, or an owner-only reset remote). Never reset other players.
