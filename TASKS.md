# Tasks

- Published to Roblox 2026-12-21 (overwrote the Lets Go Fishing place, experience 10791152009, Public, ages 16+). Studio publish only; nothing committed to git.

## Done
- [x] Playable demo: cast, dive, egg reveal, carry and place, tank upgrades, Index, quests, daily rewards, milestones, shop
- [x] Launch build UI and systems (2026-12-20/21): Rod Shop (4 new rods, equip any owned rod), rod prices 100 to 10Qa with shown luck x1 to x500, pond sign with 16 levels (Reach no longer from rods), top-10 gold leaderboard with #1 podium, UI overhaul (tap to buy, new cards), Playtime no longer opens by itself, 2x coins playtime gift, tutorial text removed, darker green ground
- [x] Clean numbers, new zone depths (up to 100,000 m), Pond Training, code cleanup (2026-12-19)

## Before launch (user list, 2026-12-20)
- [ ] Art for the Robux items
- [x] Rework upgrade prices: rods, Fishing Hook, Pond Training, income, tank slots, water and plants re-priced cheap early, grind later (pacing v5, 2026-12-20; docs/ECONOMY.md)
- [x] Rework each upgrade on its own (pond sign, Rod Shop)
- [ ] Improve fishing
- [ ] Rewards and Quests overlap: find one clear solution
- [x] Better UI icons (UI overhaul, 2026-12-20)
- [x] Pace of the game (v5, 2026-12-20): something to buy every 30-90 s until minute 25, region 5 at 8 min, region 8 at about 50 min, region 16 at about 8 h 15; 20 tank slots (simulated; needs a real playtest)
- [ ] Fish size matches its tag in the world (Tiny is small, Gigantic takes up space)
- [ ] SELL button for fish in My Fish (user decided yes, 2026-12-20; price set: 1.5 s of the fish's own income, at least 5, `Economy.sell`)
- [x] More Rewards (milestones, achievements) and quest rewards that give flat Reach: on every milestone, 30+ achievements (5 new), playtime gifts, region completion; about a third of Reach by region 8

## Now
- [ ] New animal models are in the game (64, sculpted, they swim). Left: look at them on a phone (frame rate), and tap a fish in the dive on a phone to catch it
- [ ] User playtest of the new pacing: rods, slots, plants and water at the times in docs/ECONOMY.md (simulated so far)
- [x] 4 starter rods between Bamboo and Driftwood (Willow, Reed, Cork, Brass), one every 2-4 min in the first 15 min (2026-12-20)
- [ ] Rod sculpts 18..29 (Willow, Reed, Cork, Brass, Ember..Void) are built (`rods.glb`); import it in Studio and run `tools/pack_rods.luau` so `RodModels.rbxm` has them (until then they borrow an older sculpt, see `RodBuilder` BORROW)
- [ ] Claim the 50 m reward by hand in Rewards (only the logic was checked)
- [ ] Buy a pond level at the pond sign in a live game (only the logic was checked)
- [ ] Re-run `lune run tools/simulate_economy.luau` with the new rod and pond prices and update the times in docs/ECONOMY.md and GAME_DESIGN.md (they are from before 2026-12-20)
- [ ] Check the leaderboard in a live server (needs API access; Studio shows only the players present)
- [ ] Check the phone layout on a device
- [ ] Check the Index with unlocked fish, and claim a region reward
- [ ] Test saves: publish the place, enable Studio API access, rejoin and check data persists
- [x] Developer products and game passes created, ids in `Config/Shop.luau` (2026-12-19)
- [ ] Buy one Robux item in the published game and check the grant is still there after a rejoin

## Before pushing tonight (human)
- [ ] Publish to Roblox (File > Publish; rebuild with rojo first)
- [ ] Set the game pass and developer product ids in `Config/Shop.luau` if any are still test values
- [ ] Check the icon and thumbnails in the Creator Hub
- [ ] Join a live server: buy a rod and a pond level, equip a rod, rejoin and check it stays, see the leaderboard fill, claim a gift
- [ ] Buy one Robux item and check it after a rejoin
- [x] Created in Creator Hub 2026-12-20 and ids pasted into `Config/Shop.luau`: dev products 5 Lucky Boosts 10 R$ (3749200396), Fast Reveal sale 100 R$ (3749200626), 2x Reach sale 99 R$ (3749200768), 10 Prismatic Eggs 999 R$ (3749200926); game pass 2x Reach 199 R$ (2130599699); Fast Reveal pass set to 149 R$. Managed pricing off on the new ones.
- [ ] Decide: 10 Prismatic Eggs is a paid guaranteed-variant item (species still a normal roll); the rule says no paid random items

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
