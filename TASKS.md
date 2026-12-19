# Tasks

## Done
- [x] Egg-fishing demo: dock cast, timing meter, dive, AFK pond, rods, shop, quests (schemas 1-5)
- [x] v2 ocean aquarium (2026-12-16, schema 6): 8 regions and 64 real ocean animals, hook-to-catch (the fish you hook is the fish you get), carry home and place at a spot, capacity upgrade stand, 3-variant Index, milestones, achievements, weekly quests, titles, decorations, hook skin, Settings panel, 60 s saves. Tests 35/35.

- [x] Egg ranks up before it hatches, new Index, Reach and coins bottom left (2026-12-18)
- [x] Progression rework, save v12 (2026-12-19): 0 m start, 50 m first milestone, 17 whole-number rods, 14 slot cap, depths to 400,000 m, weaker playtime gifts. Tests 63/63.
- [x] Clean numbers, Pond Training upgrade, daily rewards week, luck stat, zone progress bar, Index flash and quest "!" fixes (2026-12-19, save v13)

## Now
- [ ] User playtest of the new pacing: rods, slots, plants and water at the times in docs/ECONOMY.md (simulated so far)
- [ ] Claim the 50 m reward by hand in Rewards (only the logic was checked)
- [ ] Check the phone layout on a device
- [ ] Check the Index with unlocked fish, and claim a region reward
- [ ] Test saves: publish the place, enable Studio API access, rejoin and check data persists
- [ ] Create the developer products and game passes on the Creator Dashboard; set `productId` / `gamePassId` in `Config/Shop.luau` (placeholders now)
- [x] Back up the repo: private GitHub repo `lets-go-fishing` (2026-12-19)

## Next
- [ ] First dive at 0 m of Reach: the depth counter stays at 0 m
- [ ] Waits grow after about 2 h 30 (only income levels and the collection are left)
- [ ] Shop menu color does not match the stall; neon tank rims are very bright; CAST buttons flash during the teleport home
- [ ] Inventory actions: lock, favorite
- [ ] More hook skins and decorations
- [ ] Mesh pass: import the Blender fish in `assets/fish`

## Backlog (post-MVP)
Trading, rebirth, traits, weather events, bosses, extra leaderboards, cross-server announcements.
