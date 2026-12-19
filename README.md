# Lets Go Fishing

Original Roblox ocean aquarium simulator (working title). Fish real ocean animals from 8 regions, carry each catch home, place it in your own aquarium and earn coins while you are away.

## Play the demo
1. Install [Rokit](https://github.com/rojo-rbx/rokit), then in this folder run `rokit install` (Rojo, Lune, StyLua, Selene).
2. Build the place: `rojo build -o LetsGoFishing.rbxlx`, then open `LetsGoFishing.rbxlx` in Roblox Studio and press Play.
   - Or live-sync: install the Rojo Studio plugin, run `rojo serve`, connect from an empty Baseplate.
3. Saving: Studio uses a mock store unless you publish the place and enable
   Game Settings > Security > **Studio Access to API Services**.

### Demo loop
- Follow the **yellow arrows** north to the dock. White arrows lead to the fishing pond, the shop, the upgrades stall and your aquarium (just south of spawn); a big yellow arrow floats over your current goal.
- Stand by the **AFK fishing pond**: your character fishes on its own and **Reach** rises 1 m/s (faster with better rods). Reach unlocks deeper regions.
- On the **fishing dock** press **CAST** (or **E**): a timing meter bounces. Press again near the top (PERFECT = x2 luck and shiny chance). The screen dives underwater: your hook sinks on its own (hold **S** or the Down arrow, or the on-screen button, to sink faster) and you steer it into one of the glowing animals. Every animal you can see is a real catch, and the one you hook is the one you get.
- A rarity-specific catch reveal plays, then you teleport to your aquarium **holding the animal**. Walk in, aim the floor ring (green = valid) and press **PLACE** (E). It starts earning coins at once.
- Full aquarium: swap out your weakest animal, keep the catch in your inventory, or buy a slot. A catch is never deleted.
- 8 ocean regions, 8 animals each (64): Coral Cove, Kelpwood Forest, Sapphire Reef, Sunken Shipwreck, Twilight Waters, Midnight Trench, Abyssal Kingdom, The Forgotten Deep.
- Every catch can be **Shiny** (1 in 100, x3 income) or **Prismatic** (1 in 1000, x10 income). The **Index** tracks every animal in three variants (Normal, Shiny, Prismatic); every 5 new entries is a milestone worth +1% permanent luck.
- **Rewards**: collection milestones, achievements, titles, aquarium decorations and hook skins. **QUESTS**: daily and weekly quests and a 7-day login streak (miss a day = back to Day 1).
- **SHOP**: permanent luck charms (game passes), Robux boosts and bundles, coin potions. All open from the first second. Free test grants in Studio until pass/product ids are set.
- **UPGRADES** stall (rods, reel, income) and the yellow **Expand** stand in front of your tank (+1 slot, start 3). **Settings**: audio, reduced motion, screen shake, fast reveal.

## Checks
- `lune run tests/run.luau` pure-module tests
- `lune run tools/simulate_economy.luau` economy simulation, writes `out/economy.csv`
- `stylua --check src tests tools` and `selene src`

See `CLAUDE.md` for layout and rules, `docs/` for design (`docs/SPEC_v2_OCEAN_AQUARIUM.md` is the v2 brief). ProfileStore license: `third_party/`.
