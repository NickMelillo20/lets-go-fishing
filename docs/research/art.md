# Art research: what top Roblox base/pet games do with the 3D world

Scope: world look, bases, pet display, lighting, hub readability. We copy patterns only, never names, art or assets.
Date 2026-12-16, art-rabbit. Sources are fan guides and wikis, so treat the numbers as rough.

## What hits do
- **Each unit gets a stage and a floating tag.** Steal a Brainrot puts every unit on its own stand. A tag above it shows the name, a colored rarity, the mutation and $/s, so you can judge a base at a glance ([allthings.how](https://allthings.how/steal-a-brainrot-the-best-brainrots-and-their-income-per-second-by-rarity/), [sportskeeda](https://www.sportskeeda.com/roblox-news/steal-brainrot-map-guide)).
- **A live "shop window" runs past every base.** A red conveyor parades new units through the middle of the map. Every player sees rare units go by, and that drives the next action ([allthings.how money loop](https://allthings.how/how-the-money-loop-works-in-steal-a-brainrot-belt-base-and-tool-shop/)).
- **The money is physical.** A green collect strip and a cash multiplier sign sit next to each base. Income is a place you walk to, not just a HUD number ([allthings.how money loop](https://allthings.how/how-the-money-loop-works-in-steal-a-brainrot-belt-base-and-tool-shop/)).
- **Mutations are visible surfaces tied to value.** Gold, Diamond and Rainbow each change the look, and each is a known multiplier, so you can read the value from the model ([beebom](https://beebom.com/steal-a-brainrot-mutations-and-traits-list), [sportskeeda](https://www.sportskeeda.com/roblox-news/all-mutations-effects-steal-brainrot)).
- **The base grows where others can see it.** A second floor unlocks with progress, and players build showpiece farms to show off ([sportskeeda 2nd floor](https://www.sportskeeda.com/roblox-news/how-get-second-floor-steal-brainrot), [Grow a Garden](https://tech.yahoo.com/gaming/articles/millions-flocking-grow-virtual-gardens-160456564.html)).
- **Shops sit together in one central hub.** Grow a Garden 2 moved all its shops into one center, after players complained about running across the map in the original ([allthings.how GaG2](https://allthings.how/grow-a-garden-2-every-major-change-in-the-roblox-sequel/)).
- **The spawn has one landmark.** Fisch's start island has a lighthouse over docks and a beach, a strong palette and light mist. You can orient from anywhere ([destructoid](https://www.destructoid.com/fisch-map-with-all-islands-and-npcs/), [DevForum Fisch-style map](https://devforum.roblox.com/t/looking-for-feedback-on-my-fisch-style-map/4834309)).
- **Progression is color-coded by area.** Pet Simulator 99 gives each themed area its own gate and look, so you can see progress in the world ([bloxodes](https://bloxodes.com/wiki/pet-simulator-99/areas)).

## Where we fall short
- **Lighting is murky and over-stacked.** In `src/server/Services/WorldService.luau:361-386`:
  - Ambient is 70,70,80. The playbook wants 130-165, so the shadow sides go dark.
  - `LightingStyle` is never set to Soft.
  - Bloom (Threshold 1.6) and SunRays are both on, and that combination washes out the cartoon colors.
- **Fish tags are short-range.** `src/server/Services/ZooService.luau:125-128` sets `MaxDistance = 45`. Plots are 44 studs deep (`WorldService.luau:17`), so from the road nobody reads your best fish. Nothing marks the top earner, and no fish gets a hero stand.
- **Upgrades do not show on the outside.**
  - `tintWater` (`WorldService.luau:797`) only recolors the water. The user reports they cannot see water or plant upgrades.
  - From the road, an upgraded tank looks almost the same as a starter tank. The rim, trim and banner do not change with the tier.
- **The owner badge is thin.** It shows only an avatar, a name and $/s (`WorldService.luau:613-648`). It has no tank tier, no rarest catch and no title.
- **The spawn has no landmark or focus.**
  - The spawn is a flat yellow SpawnLocation (`WorldService.luau:435`).
  - The 6 plots stand in a 204-stud row behind it (`PLOT_SPACING 34`).
  - The plot road is plain sand, and the only sign is a floating emoji billboard (`:444-454`).
  - Nothing tall reads from spawn or makes a thumbnail.
- **The hub has no "parade."** Catches happen only inside the dive scene. The hub never shows rare animals passing by, which is our version of the conveyor tease.
- **The stalls are generic.** `buildStall` (`WorldService.luau:226`) is a box with a stripe and an emoji billboard. Shop and Upgrades sit apart from each other, at z -20 and z 2.
- **Income is not physical.** No coin pile or collect pad grows at the plot. Coins only tick up in the HUD.
- **Strength to keep:** the prismatic hue cycle with the 80-stud cull (`src/client/AquariumLife.luau:197`) and the shiny sparkles (`src/shared/Visual/AnimalBuilder.luau:553`) already follow the tier rules.

## Top 5 fixes (ranked by impact/effort)
1. **Lighting pass** (S, 0 parts, about 15 lines in `buildMap`): Ambient about 140, LightingStyle Soft, remove SunRays, Bloom Intensity 0.4 and Threshold 0.95, Atmosphere Density 0.35.
2. **Readable tags and a hero fish** (S-M, 1-2 parts per plot):
   - Raise the fish tag MaxDistance from 45 to about 120 and make the $/s text bigger.
   - Add one glowing stand at the tank front that shows the top earner with a big rarity-colored tag.
3. **Tank tiers visible from the road** (M, 3-5 parts per plot, no per-frame work): each tier changes the rim color and neon trim, adds a banner with the tier name, and grows the plants and coral. This fixes the "I don't see it change" complaint.
4. **Spawn landmark and hub plaza** (M, about 15-20 parts):
   - Add a tall lighthouse or arch over the dock with a soft neon beam.
   - Move Shop and Upgrades onto one plaza that faces the plot row.
   - Give the plot road a colored path.
5. **Hub show-tank "parade"** (M-L, 1 glass tank plus about 8 fish, client PivotTo only):
   - Build a big display tank at spawn.
   - Every few minutes, cycle in one region's animals, including a rare one, to tease the catch.
