# Tasks

## Now: egg fishing demo
- [x] Pivot from splicing to egg fishing (user call, 2026-12-15)
- [x] Config: Eggs (3 depth zones), 12 species from the part library, fishing economy
- [x] Lake (terrain water) + dock fishing zone
- [x] FishingService: cast -> depth -> egg + luck; HatchService: batch hatch, pity, first hatch Uncommon+
- [x] Client: one-button CAST on the dock, depth gauge, instant hatch with rarity climb, Index, batch reveal grid
- [x] Save migration 1 -> 2 (splice saves -> egg saves), tests 24/24, selene clean
- [x] Economy sim + tuning pass 2
- [x] Genre pass: trained reach, rods, 6 zones, sell, zone bonus, 1-in-X odds (schema 3)
- [x] Studio playtest, fix runtime errors (none found; 6 UX/visual fixes)
- [ ] Test saves: publish the place, enable Studio API access, rejoin and check data persists
- [ ] Rename game (name still says Splice Zoo)
- [x] Shop (coin potions + Robux boosts/bundles), daily quests + login calendar, shiny/prismatic, AFK training
      circle, timed cast with dock-end camera and rod animation, guide arrows (schema 4)
- [x] AFK fishing pond (slower training), separate upgrades stall, luck charm passes, shop open from the start,
      streak resets on a missed day, underwater dive scene, zoo moved next to spawn
- [x] Aimable dive with rarity targets, fish hybrids, aquarium plots, smooth terrain, reveal + UI juice
- [ ] Create the 6 developer products + 2 game passes on the Creator Dashboard; set `productId` / `gamePassId`
      in `Config/Shop.luau`
- [ ] First commit

## Next
- [ ] More species art in Blender (new parts, not just remixes)
- [ ] Inventory actions: lock, favorite, manual pen swap
- [ ] Settings panel (reduced motion, skip hatch, audio)
- [ ] Audio + VFX presets per rarity
- [ ] Index rewards, weekly quests
- [ ] Mesh pass: import FBX parts as MeshParts

## Backlog (post-MVP)
Trading, rebirth, traits, weather events, bosses, extra leaderboards, cross-server announcements.
