# Splice Zoo

Original Roblox animal-collecting simulator (working title). Fish eggs from the deep, hatch ridiculous animals, build a zoo that earns while you are away.

## Play the demo
1. Install [Rokit](https://github.com/rojo-rbx/rokit), then in this folder run `rokit install` (Rojo, Lune, StyLua, Selene).
2. Build the place: `rojo build -o SpliceZoo.rbxlx`, then open `SpliceZoo.rbxlx` in Roblox Studio and press Play.
   - Or live-sync: install the Rojo Studio plugin, run `rojo serve`, connect from an empty Baseplate.
3. Saving: Studio uses a mock store unless you publish the place and enable
   Game Settings > Security > **Studio Access to API Services**.

### Demo loop
- Follow the **yellow arrows** north to the dock. White arrows lead to the fishing pond, the shop, the upgrades stall and your zoo (just south of spawn); a big yellow arrow floats over your current goal.
- Stand by the **AFK fishing pond** (left of the path): your character fishes on its own and **Reach** rises slowly.
- On the **fishing dock** press **CAST** (or **E**): you walk to the end of the dock, the camera swings over the lake and a timing meter bounces. Press again near the top (PERFECT = deepest cast, x2 luck and shiny chance). The rod whips, the bobber splashes, then the screen dives underwater: steer the lure (mouse, A/D or drag) into one of the glowing animals. Each has a rarity tier (Common x1 ... Mythic x4.5) that multiplies your luck for the egg. The egg then hatches, punching up rarity tiers until it locks in.
- Every animal is a fish hybrid (e.g. Moolini Goldfish) and swims around your **aquarium** tank south of spawn.
- Every hatch can be **Shiny** (1 in 40) or **Prismatic** (1 in 1000): the first of each species goes in the Index for permanent luck.
- **SHOP** (stall right of the path, or the tile): permanent luck charms (x1.5 / x2, game passes), Robux boosts and bundles, coin potions. All available from the first second. Free test grants in Studio until pass/product ids are set.
- **RODS & UPGRADES** stall next to spawn (or the Upgrade tile).
- **QUESTS**: 3 daily quests and a 7-day login streak (miss a day = back to Day 1).
- Animals fill the pens on **your plot** (south) and earn coins every second, also offline (50%, 8 h cap).
- Spend coins in **UPGRADES** (better rods = more luck + faster training). **MY ZOO** lists every animal and sells the ones not in pens.

## Checks
- `lune run tests/run.luau` pure-module tests
- `lune run tools/simulate_economy.luau` economy simulation, writes `out/economy.csv`
- `stylua --check src tests tools` and `selene src`

## Art
`tools/blender/build_farm_species.py` (Blender 5.3, headless) builds every species as Head/Body/Legs, exports FBX,
regenerates `src/shared/Config/SpeciesParts.luau` (in-game primitives) and renders `out/previews/farm_hybrids.png`.

See `CLAUDE.md` for layout and rules, `docs/` for design. ProfileStore license: `third_party/`.
